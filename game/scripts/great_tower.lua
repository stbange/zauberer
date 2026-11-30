-- SPDX-License-Identifier: MIT
-- Elevations are metres above the gate. The engine's local zero is the bedroom.
GreatTower = {version=1, foot=3, kitchen=4, stillhouse=6, forge=7, measures=8, hall=9, archive=14, herbarium=15, bedroom=18}
local T=GreatTower
T.floors={
    {"foundation",-9,20,{{"seep",0,-4,"spring"},{"outfall",4,2,"barrel"}}},
    {"cistern",-3,20,{{"well_hoist",0,-4,"windlass"},{"winter_store",4,2,"barrel"}}},
    {"entrance",0,20,{{"tower_gate",0,17,"gate"},{"petition",0,-4,"desk"},{"receiving",4,2,"crate"}}},
    {"kitchen",5,20,{{"hearth",-3.2,-.7,"hearth"},{"pantry",-2.6,2.25,"wide_table"},{"well_hoist",0,-4,"windlass"},
        {"serving",3.25,-1.3,"serving"},{"kitchen_table",2.4,2.4,"table"},{"kitchen_cage",8.56,-2.78,"lower_cage"}}},
    {"bath",10,20,{{"wash",.30,-5,"tub"},{"infirmary",4,2,"bed"},{"linen",4,-4,"chest"},
        {"privy",-4,2.46,"privy_seat"},{"privy_screen",-4,1.90,"screen"}}},
    {"stillhouse",15,19,{{"bench",3.04,-1.3,"still"},{"alchemy",2.7,-2.2},{"measure",2.86,-.53},
        {"inkbench",3.26,.46,"ink"},{"receiver_store",0,-4,"rack"},{"wash_bench",-4,-4,"tub"},
        {"lab_fire",-3.2,-.7,"hearth"}}},
    {"forge",21,19,{{"workshop",3.04,-1.3,"workbench"},{"fabricate",4,2,"anvil"},{"proof",-4,-4,"workbench"},
        {"fitter_book",0,-4,"desk"}}},
    {"measures",27,19,{{"measure",3.04,-1.3,"still"},{"calorimeter",4,2,"table"},{"proof",-4,-4,"proof_bench"},{"monochord",0,-4,"table"}}},
    {"ritual",33,18,{{"floor_circle",0,0},{"slate",1.77,-2.62},{"chalk_store",0,13.1,"chest"}}},
    {"pacts",45,18,{{"summon",3.04,-1.3,"pact"},{"boundaries",0,-4,"table"},{"guest_cell",4,2,"bed"},
        {"freight",8.56,-2.78,"lower_cage"},{"upper_cage",10.65,-2.78,"upper_cage"}}},
    {"runes",52,16.5,{{"fabricate",3.04,-1.3,"workbench"},{"plate",0,-4,"table"},{"tools",4,2,"rack"}}},
    {"casting",59,16.5,{{"spell",3.04,-1.3,"still"},{"practice_screen",2.76,-.72},{"field_scope",0,-4,"table"}}},
    {"library",66,15,{{"folio",0,-4,"shelf"},{"library_table",0,0,"wide_table"},{"circulation",4,2,"desk"},
        {"plate",3.04,-1.3,"workbench"}}},
    {"archive",73,15,{{"chronicle",0,-4,"shelf"},{"oratory",4,-4,"altar"},{"parlour",4,2,"table"},{"record_desk",-4,2,"desk"}}},
    {"herbarium",80,14,{{"herbarium",0,-4,"garden"},{"drawers",4,2,"rack"},{"drying",4,-4,"drying_rack"}}},
    {"clockroom",88,14,{{"armillary",0,-4,"sight"},{"star_sight",4,-4,"table"},{"clockwork",4,2,"workbench"}}},
    {"solar",96,13,{{"day_desk",0,-4,"desk"},{"guest",4,2,"bed"},{"breakfast_shelf",4,-4,"bell_shelf"},
        {"solar_cage",10.65,-2.78,"upper_cage"}}},
    {"bedroom",104,12,{{"case",0,1,"keepsake"},{"bed",2.45,2.3,"bed"},
        {"hearth",-3.2,-.7,"hearth"},{"window",0,-9.5,"window"},{"ewer",4,2,"table"}}},
    {"crown",110,12,{{"roof_sight",0,-4,"sight"},{"roof_rain",4,2,"barrel"},
        {"roof_flues",-4,3.7,"flue_bank"},{"carpet_landing",0,0}}},
}
T.flues={{T.kitchen,-5.3,3.7},{T.stillhouse,-4,3.7},{T.bedroom,-2.7,3.7}}

local fittings={hearth={.54,.87},shelf={1.5,.24},rack={1.5,.24},still={.53,1.25},
    sight={.61,.36},windlass={.85,.40},tub={.87,.87},barrel={.57,.57},spring={.57,.57},
    bed={.66,1.01},chest={.59,.35},crate={.59,.35},keepsake={.48,.33},screen={.96,.1},privy_seat={.48,.36},
    anvil={.42,.30},wide_table={1.43,.38},table={.74,.38},desk={.74,.38},workbench={.74,.38},
    pact={.74,.38},garden={.74,.38},serving={.74,.38},ink={.74,.38},drying_rack={.74,.38},bell_shelf={.74,.38},
    proof_bench={.74,.38},altar={.74,.38},
    lower_cage={.73,.65},upper_cage={.73,.65},flue_bank={1.95,.60}}
T.ritual_scale=.0238

local tau=2*math.pi
local run=math.rad(151)
local lane_width=1.6
local plans={}
local flights,doors,endpoints={},{},{}
local bedroom_variant=3
local function polar(r,a) return r*math.sin(a),-r*math.cos(a) end
T.gate={z=20,approach=17,width=3.5,height=3.76}
T.gallery_stair={r=14.45,a=math.rad(60),run=math.rad(30),lo=13.87,hi=15.03,count=30,dy=6}
function T.gallery_foot() return T.point(T.gallery_stair,0) end

function T.install(s)
    if s.world.tower_version~=T.version or s.tower then return end
    local pick=World.stream(s.world.seed,701)
    local variants={}
    for i=1,#T.floors do variants[i]=pick(5) end
    variants[T.bedroom]=bedroom_variant
    s.tower={floor=T.bedroom,variants=variants,doors={},seen={[T.bedroom]=true},stations={},room_plan=TowerRooms.version}
end

function T.inside(s)
    return s and s.tower and not s.outside and not s.stair and s.field.kind=="valley"
end

function T.level(s) return T.floors[s.tower.floor] end
function T.base(i) return T.floors[i][2]-Parish.tower_height end

function T.at_station(s,id)
    if not T.inside(s) or s.tower.flight or FieldMagic.height(s)>0 then return false end
    for _,node in ipairs(T.level(s)[4]) do
        if node[1]==id then
            local x,z=node[2],node[3]
            return (s.x-x)^2+(s.z-z)^2<2.16^2 and TowerRooms.visible(s,s.x,s.z,x,z,id)
        end
    end
    return false
end
function T.fire(s,i)
    if i==T.kitchen then return s.life end
    if i==T.bedroom then return s.tower.bedfire end
    if i==T.stillhouse then return s.tower.furnace end
end

function T.visible_fire(s)
    local flight=s.tower.flight
    local i=s.tower.floor
    if flight then
        local t=flight.t
        if t>.18 and t<.82 then return end
        local door,index=T.landing(s)
        if T.door_fraction(s,door)<.45 then return end
        i=index
    end
    local fire=T.fire(s,i)
    if fire and fire.lit then return i end
end

function T.inner(i)
    return T.floors[i][3]-(T.floors[i][3]>=18 and 2 or 1.55)
end

function T.clearance(s)
    local i=s.tower.floor
    local above=T.floors[i+1]
    return above and math.max(0,above[2]-T.floors[i][2]-2) or 8
end

function T.can_fly(s)
    return T.inside(s) and not s.tower.flight and not s.tower.gallery and not s.tower.gallery_step and T.clearance(s)>=3
end

-- The opposite stair keeps the same width, slope and endpoint rules.
function T.flight(i,lane)
    local key=i*2+lane
    if flights[key] then return flights[key] end
    local r=math.min(T.inner(i),T.inner(i+1))-1.15
    local a=math.rad(20)+(lane==2 and math.pi or 0)
    local dy=T.base(i+1)-T.base(i)
    local arc=r*run
    local flight={r=r,a=a,dy=dy,run=run,arc=arc,length=math.sqrt(arc*arc+dy*dy),
        lo=r-lane_width/2,hi=r+lane_width/2,count=math.ceil(dy/.18)}
    flights[key]=flight
    return flight
end

function T.point(f,p,offset)
    return polar(f.r+(offset or 0),f.a+p*f.run)
end

function T.stair_height(i,f,p)
    local tread=math.floor(p*f.count+1e-7)/f.count
    return T.base(i)+tread*f.dy
end

function T.height(s,x,z)
    local tower=s.tower
    if tower.gallery_step then
        local f=T.gallery_stair
        local p=x and T.stair_position(f,x,z,tower.gallery_step,0)
        return T.stair_height(T.hall,f,p or tower.gallery_step)
    end
    local flight=tower.flight
    if tower.gallery then return T.base(T.hall)+6 end
    if not flight then return T.base(tower.floor) end
    local f=T.flight(flight.lower,flight.lane)
    local p=x and T.stair_position(f,x,z,flight.t,0)
    return T.stair_height(flight.lower,f,p or flight.t)
end

function T.stair_position(f,x,z,old,margin)
    local r2=x*x+z*z
    if r2<(f.lo+margin)^2 or r2>(f.hi-margin)^2 then return end
    local a=math.atan2(x,-z)-f.a
    local delta=(a-old*f.run+math.pi)%tau-math.pi
    local p=old+delta/f.run
    if p>=-1e-8 and p<=1+1e-8 then return math.min(1,math.max(0,p)) end
end

-- Subdivisions use the same segments for movement queries and masonry.
function T.partitions(s,index)
    local floor=index or s.tower.floor
    if floor==T.hall or floor==#T.floors then return {} end
    local variant=s.tower.variants[floor]
    local key=floor*5+variant
    if plans[key] then return plans[key] end
    local inner,outer=6,T.inner(floor)
    local phase=(variant-3)*.055
    local result={}
    local rooms=TowerRooms.rooms(s,floor)
    for j=0,3 do
        local a=phase+math.pi/4+j*math.pi/2
        local occupied=false
        for _,room in ipairs(rooms) do
            if TowerRooms.bearing(room,a) then occupied=true;break end
        end
        for _,ends in ipairs({{inner,inner+1},{inner+3.4,outer-1.2}}) do
            if ends[1]>inner or not occupied then
                local x,z=polar(ends[1],a)
                local xx,zz=polar(ends[2],a)
                result[#result+1]={x=x,z=z,xx=xx,zz=zz}
            end
        end
    end
    for _,room in ipairs(rooms) do
        for _,w in ipairs(room.walls) do result[#result+1]=w end
    end
    plans[key]=result
    return result
end

local function distance2(x,z,a,b)
    return (x-a)^2+(z-b)^2
end

function T.screen_opaque(s,viewer_z)
    local m=s.tower.experiments
    local screen=m and m.screen
    return screen and s.tower.floor==screen.floor and s.life.seconds<screen.expires and viewer_z<2
end

function T.gate_clear(x,z,margin)
    return math.abs(x)<T.gate.width*.5-margin and z>T.gate.approach
end

function T.gate_open(s)
    local tower=s.tower
    return tower and (tower.gate_fraction or (tower.gate and 1 or 0))>=.88
end

function T.gate_wall(x,z,xx,zz,draw)
    local half=T.gate.width*.5
    if math.min(z,zz)<=0 or math.min(x,xx)>=half or math.max(x,xx)<=-half then return false end
    local dx,dz=xx-x,zz-z
    local a,b=(-half-x)/dx,(half-x)/dx
    local first,last=math.max(0,math.min(a,b)),math.min(1,math.max(a,b))
    local ax,az=x+dx*first,z+dz*first
    local bx,bz=x+dx*last,z+dz*last
    if first>0 then draw(x,z,ax,az,false) end
    draw(ax,az,bx,bz,true)
    if last<1 then draw(bx,bz,xx,zz,false) end
    return true
end

local function walls_clear(s,floor,x,z,margin)
    if x*x+z*z>(T.inner(floor)-margin)^2 then return false end
    for _,w in ipairs(T.partitions(s,floor)) do
        local dx,dz=w.xx-w.x,w.zz-w.z
        local p=math.max(0,math.min(1,((x-w.x)*dx+(z-w.z)*dz)/(dx*dx+dz*dz)))
        if distance2(x,z,w.x+dx*p,w.z+dz*p)<(.13+margin)^2 then return false end
    end
    for _,room in ipairs(TowerRooms.rooms(s,floor)) do
        if TowerRooms.blocked(s,room,x,z,margin) then return false end
    end
    return true
end

function T.lean_clear(s,x,z,xx,zz)
    if distance2(x,z,xx,zz)>1.25^2 then return false end
    for i=1,8 do
        local part=i/8
        if not walls_clear(s,s.tower.floor,x+(xx-x)*part,z+(zz-z)*part,.055) then return false end
    end
    return true
end

local function room_clear(s,floor,x,z,margin,view_from_z)
    if floor==T.foot and T.gate_clear(x,z,margin) then
        return z<=T.gate.z-(T.gate_open(s) and 0 or margin)
    end
    if not walls_clear(s,floor,x,z,margin) then return false end
    for _,node in ipairs(T.floors[floor][4]) do
        local shape=fittings[node[4]]
        local pass_screen=node[4]=="screen" and view_from_z and not T.screen_opaque(s,view_from_z)
        if shape and not pass_screen and math.abs(x-node[2])<shape[1]+margin and math.abs(z-node[3])<shape[2]+margin then
            return false
        end
    end
    return true
end

local function gallery_clear(x,z,margin)
    local r2=x*x+z*z
    if r2<=(13.24+margin)^2 or r2>=(15.90-margin)^2 or x<margin then return false end
    local a=math.atan2(x,-z)
    local f=T.gallery_stair
    return a<f.a or a>=f.a+f.run or r2<(13.75-margin)^2 or r2>(15.15+margin)^2
end

function T.clear(s,x,z,position,margin,view_from_z)
    local tower=s.tower
    if tower.gallery_step then return T.stair_position(T.gallery_stair,x,z,tower.gallery_step,margin)~=nil end
    if tower.gallery then return gallery_clear(x,z,margin) end
    local flight=tower.flight
    if flight then
        local p=T.stair_position(T.flight(flight.lower,flight.lane),x,z,position or flight.t,margin)
        return p~=nil,p
    end
    return room_clear(s,tower.floor,x,z,margin,view_from_z)
end

function T.circle_nodes(s)
    local nodes=Circle.nodes(s)
    for _,node in ipairs(nodes) do node.x,node.z=node.x*T.ritual_scale,node.z*T.ritual_scale end
    return nodes
end

function T.chalk_edge(s)
    local nearest,offset,best=nil,nil,2.16^2
    local pins=T.circle_nodes(s)
    for i,from in ipairs(pins) do
        local to=pins[i%3+1]
        local dx,dz=to.x-from.x,to.z-from.z
        local length=math.sqrt(dx*dx+dz*dz)
        local along=math.max(0,math.min(length,((s.x-from.x)*dx+(s.z-from.z)*dz)/length))
        local distance=distance2(s.x,s.z,from.x+dx*along/length,from.z+dz*along/length)
        if distance<best then nearest,offset,best=i,along,distance end
    end
    return nearest,offset
end

function T.chalk_step(s,x,z,xx,zz)
    if not T.inside(s) or s.tower.floor~=T.hall or s.tower.flight or s.tower.gallery or s.tower.gallery_step
        or FieldMagic.height(s)>.25 or s.slate.impression~=6 or (x==xx and z==zz) then return end
    local pins=T.circle_nodes(s)
    local guard=s.tower.experiments and s.tower.experiments.chalk
    for i,from in ipairs(pins) do
        local to=pins[i%3+1]
        local dx,dz=to.x-from.x,to.z-from.z
        local a=(x-from.x)*dz-(z-from.z)*dx
        local b=(xx-from.x)*dz-(zz-from.z)*dx
        if s.slate.joins[i] and a*b<=0 and math.abs(a)>.000001 then
            local cross=a/(a-b)
            local length=math.sqrt(dx*dx+dz*dz)
            local metres=((x+(xx-x)*cross-from.x)*dx+(z+(zz-z)*cross-from.z)*dz)/length
            if metres>.12 and metres<length-.12 then
                if guard and guard.remaining>0 and guard.edge==i and s.life.seconds<guard.expires
                    and math.abs(metres-guard.offset)<=.5 then
                    guard.remaining=0
                    return "tower_chalk_protected"
                end
                s.slate.joins[i]=false
                s.slate.impression=false
                s.life.ritual_seconds=0
                return "tower_chalk_scuffed"
            end
        end
    end
end

function T.door(i,lane,up)
    local lower=up and i or i-1
    if lower<1 or lower>=#T.floors then return end
    local t=up and 0 or 1
    local key=(lower*2+lane)*2+t
    if endpoints[key] then return endpoints[key] end
    local f=T.flight(lower,lane)
    local x,z=T.point(f,t)
    local a=f.a+f.run*t
    local sign=up and 1 or -1
    local door={x=x,z=z,nx=sign*math.cos(a),nz=sign*math.sin(a),lower=lower,lane=lane,t=t,
        id="tower_stair_"..lane..(up and "_up" or "_down")}
    endpoints[key]=door
    return door
end

function T.doors(i)
    if doors[i] then return doors[i] end
    local list={}
    for lane=1,2 do
        for _,up in ipairs({true,false}) do
            local door=T.door(i,lane,up)
            if door then list[#list+1]=door end
        end
    end
    doors[i]=list
    return list
end

function T.landing(s)
    local f=s.tower.flight
    local lower=f.t<.5
    local index=f.lower+(lower and 0 or 1)
    return T.door(index,f.lane,lower),index
end

function T.door_key(d) return d.lower.."_"..d.lane end

local function latch_key(d)
    return T.door_key(d)..(d.t==0 and "_lower" or "_upper")
end

-- The bedchamber exists before the campaign has a seed or a world history.
function T.opening_room(fire)
    local closed={}
    for _,door in ipairs(T.doors(T.bedroom)) do closed[latch_key(door)]={barred=true,fraction=0} end
    return {floor=T.bedroom,variants={[T.bedroom]=bedroom_variant},doors={},latches=closed,bedfire=fire}
end

local function latch(s,d)
    local latches=s.tower.latches
    return latches and latches[latch_key(d)]
end

function T.door_barred(s,d)
    local record=latch(s,d)
    if record then return record.barred end
    return s.tower.doors[T.door_key(d)] or false
end

function T.door_fraction(s,d)
    local record=latch(s,d)
    if record then return record.fraction end
    return T.door_barred(s,d) and 0 or 1
end

function T.lane_barred(s,lower,lane)
    if not s.tower.latches then return s.tower.doors[lower.."_"..lane] or false end
    return T.door_barred(s,T.door(lower,lane,true)) or T.door_barred(s,T.door(lower+1,lane,false))
end

function T.doorway_occupied(s,door)
    if not T.inside(s) then return false end
    local flight=s.tower.flight
    local beside=flight and flight.lower==door.lower and flight.lane==door.lane
        or not flight and s.tower.floor==door.lower+door.t
    if not beside then return false end
    local dx,dz=s.x-door.x,s.z-door.z
    return math.abs(dx*door.nx+dz*door.nz)<.55 and math.abs(dx*door.nz-dz*door.nx)<1, true
end

function T.set_bar(s,door,barred)
    local tower=s.tower
    local fraction=T.door_fraction(s,door)
    tower.latches=tower.latches or {}
    tower.latches[latch_key(door)]={barred=barred,fraction=fraction}
end

function T.bar(s,id)
    local door
    if s.tower.flight then
        if id=="tower_landing" then door=T.landing(s) end
    else
        for _,d in ipairs(T.doors(s.tower.floor)) do
            if d.id==id then door=d;break end
        end
    end
    if not door or distance2(s.x,s.z,door.x,door.z)>2.16^2 then return "tower_route_closed",0 end
    if Bailiff.holds(s,door) then return "field_key_borrowed",0 end
    local closing=not T.door_barred(s,door)
    if closing and T.doorway_occupied(s,door) then return "hall_occupied",0 end
    T.set_bar(s,door,closing)
    return closing and "tower_barred" or "tower_unbarred",4
end

function T.advance_doors(s,dt)
    if not s or not s.tower then return end
    local changed=TowerRooms.advance(s,dt)
    for _,door in pairs(s.tower.latches or {}) do
        local target=door.barred and 0 or 1
        if target~=door.fraction then
            local change=door.fraction+(door.barred and -1 or 1)*dt*2.35
            door.fraction=math.max(0,math.min(1,change))
            changed=true
        end
    end
    return changed
end

local function passes_door(s,door)
    return not T.door_barred(s,door) and T.door_fraction(s,door)>=.95
end

-- A door occupies the same plane in the room and stair. Test where the body
-- actually crosses that plane, then keep the candidate position on its far side.
local function threshold(x,z,xx,zz,cx,cz,nx,nz,width)
    local a=(x-cx)*nx+(z-cz)*nz
    local b=(xx-cx)*nx+(zz-cz)*nz
    if a<=0 and b>0 then
        local t=-a/(b-a)
        local dx,dz=x+(xx-x)*t-cx,z+(zz-z)*t-cz
        return math.abs(dx*nz-dz*nx)<width
    end
    return false
end

local function gallery_walk(s,x,z,xx,zz,margin)
    local tower,f=s.tower,T.gallery_stair
    local current=tower.gallery_step
    local upstairs=current and current>.5 or not current and tower.gallery
    local end_t=upstairs and 1 or 0
    local cx,cz=T.point(f,end_t)
    local a=f.a+f.run*end_t
    local sign=upstairs and -1 or 1
    local nx,nz=math.cos(a)*sign,math.sin(a)*sign
    if current then
        local p=T.stair_position(f,xx,zz,current,margin)
        if p then tower.gallery_step=p;return true end
        if threshold(x,z,xx,zz,cx,cz,-nx,-nz,.58-margin) then
            if upstairs then
                if not gallery_clear(xx,zz,margin) then return false end
            elseif not room_clear(s,T.hall,xx,zz,margin) then return false end
            tower.gallery_step,tower.gallery=nil,upstairs or nil
            return true
        end
        return false
    end
    if threshold(x,z,xx,zz,cx,cz,nx,nz,.58-margin) then
        if FieldMagic.height(s)>0 then return false end
        local p=T.stair_position(f,xx,zz,end_t,margin)
        if not p then return false end
        tower.gallery_step,tower.gallery=p,nil
        return true
    end
end

function T.walk(s,x,z,xx,zz,margin)
    local tower=s.tower
    local flight=tower.flight
    if flight then
        local p=T.stair_position(T.flight(flight.lower,flight.lane),xx,zz,flight.t,margin)
        if p then flight.t=p;return true end
        local lower=flight.t<.5
        local floor=flight.lower+(lower and 0 or 1)
        local d=T.door(floor,flight.lane,lower)
        if passes_door(s,d) and threshold(x,z,xx,zz,d.x,d.z,-d.nx,-d.nz,.76-margin)
            and room_clear(s,floor,xx,zz,margin) then
            tower.floor,tower.flight=floor,nil
            tower.seen[floor]=true
            return true
        end
        return false
    end
    if tower.floor==T.hall then
        local walked=gallery_walk(s,x,z,xx,zz,margin)
        if walked~=nil then return walked end
        if tower.gallery then return gallery_clear(xx,zz,margin) end
    end
    for _,d in ipairs(T.doors(tower.floor)) do
        if distance2(x,z,d.x,d.z)<1.1^2 and threshold(x,z,xx,zz,d.x,d.z,d.nx,d.nz,.76-margin) then
            if not passes_door(s,d) or FieldMagic.height(s)>0 then return false end
            local p=T.stair_position(T.flight(d.lower,d.lane),xx,zz,d.t,margin)
            if not p then return false end
            tower.flight={lower=d.lower,lane=d.lane,t=p}
            return true
        end
    end
    return room_clear(s,tower.floor,xx,zz,margin)
end

function T.landmarks(s)
    local tower=s.tower
    if tower.gallery then return {{"gallery_stair",14.45,0}} end
    if tower.gallery_step then return {} end
    local f=tower.flight
    if f then
        local shape=T.flight(f.lower,f.lane)
        local x,z=T.point(shape,f.t<.5 and 0 or 1)
        return {{"tower_landing",x,z}}
    end
    local list={}
    for _,node in ipairs(T.level(s)[4]) do list[#list+1]=node end
    if tower.floor==T.hall then
        for i,node in ipairs(T.circle_nodes(s)) do list[#list+1]={"tower_pin_"..i,node.x,node.z} end
        local x,z=T.gallery_foot()
        list[#list+1]={"gallery_stair",x,z}
    end
    for _,d in ipairs(T.doors(tower.floor)) do list[#list+1]={d.id,d.x,d.z} end
    for _,room in ipairs(TowerRooms.rooms(s)) do list[#list+1]={room.id,room.x,room.z} end
    return list
end

function T.next_door(s,destination)
    local tower=s.tower
    local f=tower.flight
    if f then
        local lower=destination<=f.lower
        return T.door(f.lower+(lower and 0 or 1),f.lane,lower),false
    end
    if destination==tower.floor then return end
    local up=destination>tower.floor
    for lane=1,2 do
        local d=T.door(tower.floor,lane,up)
        if d and not T.lane_barred(s,d.lower,lane) then return d,up end
    end
end

function T.cross(s,id)
    local tower=s.tower
    local f=tower.flight
    if f then
        if id~="tower_landing" or (f.t>.035 and f.t<.965) then return false end
        if T.door_barred(s,T.landing(s)) then return false end
        tower.floor=f.lower+(f.t>=.965 and 1 or 0)
        tower.flight=nil
        tower.seen[tower.floor]=true
    else
        local found
        for _,d in ipairs(T.doors(tower.floor)) do
            if d.id==id and distance2(s.x,s.z,d.x,d.z)<=2.16^2 then found=d;break end
        end
        if not found or T.door_barred(s,found) then return false end
        tower.flight={lower=found.lower,lane=found.lane,t=found.t}
        f=tower.flight
    end
    local p=tower.flight and f.t or (f.t<.5 and 0 or 1)
    local shape=T.flight(f.lower,f.lane)
    s.x,s.z=T.point(shape,p)
    local heading=tower.flight and (p==0 and -90 or 90) or 180
    s.yaw=heading-math.deg(shape.a+p*run)
    s.pitch=-3
    return true
end

function T.walk_seconds(s,metres)
    return metres*(1+Atlas.load(s)*.045)/Life.trail_speed(s.life)
end

function T.route(s,destination)
    local tower=s.tower
    if tower.flight or tower.gallery or tower.gallery_step or type(destination)~="number" or not T.floors[destination] or destination==tower.floor then
        return "tower_route_closed",0
    end
    local step=destination>tower.floor and 1 or -1
    local metres,legs=0,{}
    local x,z=s.x,s.z
    for i=tower.floor,destination-step,step do
        local low=math.min(i,i+step)
        local lane=T.lane_barred(s,low,1) and 2 or 1
        if T.lane_barred(s,low,lane) then return "tower_route_closed",0 end
        local f=T.flight(low,lane)
        local start=step==1 and 0 or 1
        local ax,az=T.point(f,start)
        -- Walk through the central passage to the next stair threshold.
        local approach=math.sqrt(x*x+z*z)+math.sqrt(ax*ax+az*az)
        legs[#legs+1]={lower=low,lane=lane,from=i,direction=step,from_m=metres,approach=approach,length=f.length}
        metres=metres+approach+f.length
        x,z=T.point(f,1-start)
    end
    local seconds=math.ceil(T.walk_seconds(s,metres+math.sqrt(x*x+z*z)+4.1))
    tower.route={floor=destination,metres=metres,seconds=seconds,legs=legs}
    return "tower_travel",seconds
end

function T.arrive(s,destination)
    local tower=s.tower
    tower.floor=destination
    tower.flight,tower.gallery,tower.gallery_step=nil,nil,nil
    tower.seen[destination]=true
    s.x,s.z,s.yaw,s.pitch=0,4.1,0,-3
end

function T.finish(s)
    local destination=s.tower.route.floor
    s.tower.route=nil
    if not s.life.dead then T.arrive(s,destination) end
end

function T.climb_gallery(s)
    local tower=s.tower
    if tower.floor~=T.hall or tower.flight then return "tower_route_closed",0 end
    local x,z=T.gallery_foot()
    local fx,fz=tower.gallery and 14.45 or x,tower.gallery and 0 or z
    if (s.x-fx)^2+(s.z-fz)^2>2.16^2 then return "tower_route_closed",0 end
    tower.gallery=not tower.gallery
    s.x,s.z=tower.gallery and 14.45 or x,tower.gallery and 0 or z
    s.yaw,s.pitch=90,-8
    return "tower_crossed",math.ceil(T.walk_seconds(s,10))
end

function T.interrupt(s)
    local route=s.tower.route
    local pending=s.pending
    local passed=route.metres*(1-pending.remaining/pending.total)
    for _,leg in ipairs(route.legs) do
        if passed<=leg.from_m+leg.approach+leg.length then
            T.arrive(s,leg.from)
            if passed>leg.from_m+leg.approach then
                local phase=(passed-leg.from_m-leg.approach)/leg.length
                if leg.direction<0 then phase=1-phase end
                local lane=leg.lane or 1
                s.tower.flight={lower=leg.lower,lane=lane,t=phase}
                local f=T.flight(leg.lower,lane)
                s.x,s.z=T.point(f,phase)
            end
            break
        end
    end
    s.tower.route,s.pending=nil,nil
end
