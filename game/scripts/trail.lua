-- Travel time is in seconds, distances in kilometres, provisions in kilograms.
Trail={}
local L=Overland
local route_world,frontiers

function Trail.frontiers(w)
    if route_world==w then return frontiers end
    local parish=L.site(w,"parish")
    local origin={parish.x,parish.z}
    local fork={parish.x,parish.z-72}
    local paths={}
    for i,axis in ipairs(Atlas.axes) do
        local heading=math.rad(-83+(i-1)*33+(L.hash(w.seed,778,i,0)%13-6))
        local dx,dz=math.sin(heading),-math.cos(heading)
        local metres=w.sites[axis].km*1000
        local function at(distance,side)
            local d=distance-72
            return {fork[1]+dx*d-dz*(side or 0),fork[2]+dz*d+dx*(side or 0)}
        end
        local midpoint,gate=at(metres/2),at(metres)
        paths[i]={axis=axis,station=at(metres/2,1.95),gate=gate,entry=at(metres-26),record=at(metres-7,2.6),
            dx=dx,dz=dz,points={origin,fork,midpoint,gate},metres=metres}
    end
    route_world,frontiers=w,paths
    return paths
end

function Trail.frontier(w,axis)
    for _,route in ipairs(Trail.frontiers(w)) do if route.axis==axis then return route end end
end

function Trail.near(s,marker,reach)
    if not L.active(s) or not s.tower or s.land.room then return end
    local x,z=L.position(s)
    for _,route in ipairs(Trail.frontiers(s.world)) do
        local point=route[marker]
        if (x-point[1])^2+(z-point[2])^2<reach^2 then return route end
    end
end

function Trail.direction(s,axis,scouting,returning)
    local route=Trail.frontier(s.world,axis)
    local points=route.points
    local last=scouting and 3 or #points
    local x,z=L.position(s)
    local goal=points[returning and 1 or last]
    if (x-goal[1])^2+(z-goal[2])^2<3^2 then return goal[1],goal[2],0 end
    local best,tx,tz,remaining
    local walked=0
    local length=route.metres*(scouting and .5 or 1)
    for i=1,last-1 do
        local a,b=points[i],points[i+1]
        local dx,dz=b[1]-a[1],b[2]-a[2]
        local leg=math.sqrt(dx*dx+dz*dz)
        local p=math.max(0,math.min(1,((x-a[1])*dx+(z-a[2])*dz)/(leg*leg)))
        local px,pz=a[1]+p*dx,a[2]+p*dz
        local offset=(x-px)^2+(z-pz)^2
        local covered=walked+p*leg
        local cost=math.sqrt(offset)+(returning and covered or length-covered)
        if not best or offset<best+(returning and -.002 or .002) then
            best,remaining=offset,cost
            local onward=returning and a or b
            if offset>25 then tx,tz=px,pz else tx,tz=onward[1],onward[2] end
        end
        walked=walked+leg
    end
    if math.sqrt(best)>350 then
        local hx,hz,to_parish=L.direction(s,"parish")
        return hx,hz,to_parish+(returning and 0 or length)
    end
    return tx,tz,remaining
end

function Trail.duration(s,axis,portion)
    local site=s.world.sites[axis]
    local metres=site.km*1000*portion
    local resistance=(1-site.influence[2]*.08)*(1+Atlas.load(s)*.045)
    local seconds=math.floor(metres*resistance/(Life.trail_speed(s.life)*FieldMagic.speed(s)))
    return s.manuscript.maps[axis] and math.floor(seconds*.90) or seconds
end

local function provision(s,portion)
    local f,b=s.field,s.life
    local water=math.min(f.packed_water,.2*portion)
    f.packed_water=math.max(0,f.packed_water-water)
    b.hydration=math.min(1,b.hydration+water*.80)
    local ration=.16*portion
    local opened=f.open_cake or 0
    if opened<ration and f.packed_food>0 then
        f.packed_food=f.packed_food-1;opened=opened+.16
    end
    local food=math.min(ration,opened)
    f.open_cake=opened-food;Life.ration(b,food)
    return water,food
end

function Trail.walk(s,axis,returning,stop,cross)
    local f,site=s.field,s.world.sites[axis]
    if not site or f.passage then return "route_closed",0 end
    local midpoint=f.kind=="road"
    if stop and (returning or f.kind~="valley") then return "route_closed",0 end
    if returning then
        if not (f.kind=="frontier" or midpoint) or f.axis~=axis then return "route_closed",0 end
    elseif f.kind~="valley" and not (midpoint and f.axis==axis) then return "route_closed",0 end
    local portion=(stop or midpoint) and .5 or 1
    if not returning and f.packed_water+1e-8<.2*portion then return portion<1 and "need_half_flask" or "need_pack",0 end
    local seconds=Trail.duration(s,axis,portion)
    local water,food=provision(s,portion)
    local danger=Atlas.danger(s,axis)
    if stop or (midpoint and returning) then danger=danger-site.baseline+1+math.floor(site.km/4) end
    local guarded=false
    if danger>=3 and (not f.coat or Sky.read(s.world,s.life.seconds).altitude < -6) then
        guarded=Waypact.protect(s,axis,site.km*1000*portion,seconds) or FieldMagic.protect(s,"strain")
        if not guarded then Life.injure(s.life,"strain",43200) end
    end
    local destination=returning and "valley" or stop and "road" or "frontier"
    local event=returning and "road_home" or stop and "cairn_reached" or "frontier_reached"
    local prediction=f.sun_forecast
    f.passage={axis=axis,event=event,destination=destination,km=site.km*portion,
        duration=seconds,elapsed=0,water_g=water*1000,food_g=food*1000,started=s.life.seconds,guarded=guarded or nil}
    if midpoint and not returning and prediction and prediction.axis==axis then
        f.passage.forecast=prediction.altitude;f.passage.forecast_time=prediction.time
    end
    f.sun_forecast=nil;cross(s,destination,destination~="valley" and axis or nil)
    return event,seconds
end

function Trail.advance(s,dt)
    local f=s.field;local p=f.passage
    if not p then return end
    local actual=math.min(dt,p.duration-p.elapsed)
    p.elapsed=p.elapsed+actual;f.route_cost=f.route_cost+actual
    if p.elapsed+.0001<p.duration and not s.life.dead then return end
    p.distance=p.km*p.elapsed/p.duration
    p.altitude=Sky.read(s.world,s.life.seconds).altitude
    p.ended=s.life.seconds;p.dead=s.life.dead
    if p.destination=="frontier" and not p.dead then f.visited[p.axis]=true end
    local note=Atlas.log(s,p.dead and "lost_on_road" or p.event,p.axis,p.axis)
    note.metres=math.floor(p.distance*1000+.5);note.minutes=p.elapsed/60
    note.water_g=p.water_g;note.food_g=p.food_g
    note.altitude=p.altitude;note.forecast=p.forecast
    if p.destination=="valley" then s.life.field_temperature=nil end
    f.last_leg=p;f.passage=nil
end

function Trail.observe(s)
    local f=s.field
    local station=Trail.near(s,"station",2.16)
    local axis=station and station.axis or f.kind=="road" and f.axis
    if not axis then return "route_closed",0 end
    local seconds=120
    local sky=station and L.sky_world(s) or s.world
    local reading=Sky.read(sky,s.life.seconds)
    if not reading.shadow then return "no_staff_shadow",0 end
    local time=s.life.seconds+seconds+Trail.duration(s,axis,.5)
    if station then sky=L.sky_world(s,unpack(station.gate)) end
    local forecast={axis=axis,time=time,altitude=Sky.read(sky,time).altitude}
    f.sun_forecast=forecast
    local record=Practice.note(s,"trail_forecast",axis)
    record.shadow=reading.shadow;record.altitude=forecast.altitude;record.hour=Sky.read(sky,time).hour
    return "trail_forecast",seconds
end
