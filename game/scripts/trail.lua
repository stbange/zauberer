-- Travel time is in seconds, distances in kilometres, provisions in kilograms.
Trail={}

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
    if f.kind~="road" then return "route_closed",0 end
    local seconds=120
    local reading=Sky.read(s.world,s.life.seconds)
    if not reading.shadow then return "no_staff_shadow",0 end
    local time=s.life.seconds+seconds+Trail.duration(s,f.axis,.5)
    local forecast={axis=f.axis,time=time,altitude=Sky.read(s.world,time).altitude}
    f.sun_forecast=forecast
    local record=Practice.note(s,"trail_forecast",f.axis)
    record.shadow=reading.shadow;record.altitude=forecast.altitude;record.hour=Sky.read(s.world,time).hour
    return "trail_forecast",seconds
end
