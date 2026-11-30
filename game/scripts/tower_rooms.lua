-- SPDX-License-Identifier: MIT
TowerRooms={version=4}
local R=TowerRooms
R.layouts={
    [5]={{name="infirmary",bearing=117,half=26,width=1.55},
         {name="bath_room",bearing=0,half=27,width=1.58},
         {name="privy",bearing=244,half=25,width=1.42}},
    [8]={{name="optical_bay",bearing=315,half=28,width=1.44,dark=true}},
    [10]={{name="guest_cell",bearing=117,half=23,width=1.38}},
    [14]={{name="oratory",bearing=45,half=26,width=1.48},
          {name="parlour",bearing=117,half=24,width=1.48}},
    [15]={{name="drying",bearing=45,half=29,width=1.52}},
    [17]={{name="guest",bearing=117,half=25,width=1.36}},
}
local plans={}
local empty={}
local height=2.29
local thickness=.13

local function build(definition,variation,slot)
    local angle=math.rad(definition.bearing+(variation-3)*2)
    local half=math.rad(definition.half)
    local nx,nz=math.sin(angle),-math.cos(angle)
    local tx,tz=-nz,nx
    local width=definition.width
    local inner=2.88
    local front=inner*math.cos(half)
    local side=inner*math.sin(half)
    local x,z=nx*front,nz*front
    local outer=6.7
    local plan={name=definition.name,id=definition.name.."_door",angle=angle,half=half,spread=math.tan(half),
        front=front,outer=outer,x=x,z=z,nx=nx,nz=nz,tx=tx,tz=tz,width=width,height=height,
        dark=definition.dark,slot=slot,walls={}}
    for _,sign in ipairs({-1,1}) do
        local start_x,start_z=x+sign*side*tx,z+sign*side*tz
        plan.walls[#plan.walls+1]={x=start_x,z=start_z,xx=start_x/inner*outer,zz=start_z/inner*outer}
        plan.walls[#plan.walls+1]={x=start_x,z=start_z,xx=x+sign*width/2*tx,zz=z+sign*width/2*tz}
    end
    for i=0,5 do
        local a,b=angle+half*(i/3-1),angle+half*((i+1)/3-1)
        plan.walls[#plan.walls+1]={x=outer*math.sin(a),z=-outer*math.cos(a),
            xx=outer*math.sin(b),zz=-outer*math.cos(b)}
    end
    return plan
end

function R.rooms(s,index)
    local floor=index or s.tower.floor
    local definitions=R.layouts[floor]
    if not definitions then return empty end
    local variation=s.tower.variants[floor]
    local key=floor*5+variation
    if not plans[key] then
        local list={}
        for i,definition in ipairs(definitions) do list[i]=build(definition,variation,i) end
        plans[key]=list
    end
    return plans[key]
end

function R.find(s,name,index)
    for _,room in ipairs(R.rooms(s,index)) do
        if room.name==name or room.id==name then return room end
    end
end

function R.bearing(room,angle)
    return math.abs((angle-room.angle+math.pi)%(2*math.pi)-math.pi)<=room.half
end

function R.contains(room,x,z)
    local depth=x*room.nx+z*room.nz
    return depth>room.front and x*x+z*z<room.outer^2 and math.abs(x*room.tx+z*room.tz)<depth*room.spread
end

function R.position(s,room)
    local record=s.tower.room_doors and s.tower.room_doors[room.id]
    return record and record.fraction or 0,record and record.open or false
end

function R.light_marker(room,fraction)
    -- The shader reads angle in degrees and width in centimetres from the point light's unused direction.
    local angle=math.floor(math.deg(room.half)+.5)
    local width=math.floor(room.width*100+.5)
    return 1024+angle*512+width+fraction*.5
end

function R.leaf(room,fraction)
    local angle=fraction*math.pi/2
    local x,z=room.x-room.tx*room.width/2,room.z-room.tz*room.width/2
    local along=room.width*math.cos(angle)
    local inward=room.width*math.sin(angle)
    return x,z,x+room.tx*along+room.nx*inward,z+room.tz*along+room.nz*inward
end

local function close_to(px,pz,x,z,xx,zz,radius)
    local dx,dz=xx-x,zz-z
    local k=math.max(0,math.min(1,((px-x)*dx+(pz-z)*dz)/(dx*dx+dz*dz)))
    return (px-x-k*dx)^2+(pz-z-k*dz)^2<radius^2
end

local function touches_leaf(room,fraction,x,z,margin)
    local ax,az,bx,bz=R.leaf(room,fraction)
    return close_to(x,z,ax,az,bx,bz,margin+.055)
end

function R.blocked(s,room,x,z,margin)
    return touches_leaf(room,R.position(s,room),x,z,margin)
end

local function hits_room(s,room,x,z,margin)
    if R.blocked(s,room,x,z,margin) then return true end
    for _,w in ipairs(room.walls) do
        if close_to(x,z,w.x,w.z,w.xx,w.zz,thickness+margin) then return true end
    end
    return false
end

function R.visible(s,x,z,xx,zz,door)
    if s.tower.flight then return true end
    local dx,dz=xx-x,zz-z
    local d=math.sqrt(dx*dx+dz*dz)
    for _,room in ipairs(R.rooms(s)) do
        local limit=door==room.id and math.max(0,d-.29) or d
        for distance=.11,limit,.11 do
            if hits_room(s,room,x+dx*distance/d,z+dz*distance/d,.02) then return false end
        end
    end
    return true
end

function R.toggle(s,id)
    local room=R.find(s,id)
    if not room or room.id~=id or s.tower.flight or (s.x-room.x)^2+(s.z-room.z)^2>=2.16^2
        or not R.visible(s,s.x,s.z,room.x,room.z,id) then
        return "tower_route_closed",0
    end
    local fraction,open=R.position(s,room)
    local finish=open and 0 or 1
    for i=0,12 do
        if touches_leaf(room,fraction+(finish-fraction)*i/12,s.x,s.z,.26) then return "room_door_clear",0 end
    end
    s.tower.room_doors=s.tower.room_doors or {}
    s.tower.room_doors[id]={open=not open,fraction=fraction}
    return open and "room_door_closing" or "room_door_opening",1
end

function R.advance(s,dt)
    local changed=false
    local nearby=GreatTower.inside(s) and not s.tower.flight
    for id,door in pairs(s.tower.room_doors or {}) do
        local target=door.open and 1 or 0
        if target~=door.fraction then
            local next_fraction=math.max(0,math.min(1,door.fraction+(door.open and 1 or -1)*dt*2.35))
            local room=nearby and R.find(s,id)
            if not room or not touches_leaf(room,next_fraction,s.x,s.z,.22) then
                door.fraction=next_fraction
                changed=true
            end
        end
    end
    return changed
end

function R.restore(s)
    local tower=s.tower
    if not tower or tower.room_plan==R.version then return end
    tower.room_plan=R.version
    if not GreatTower.inside(s) or tower.flight then return end
    local margin=.22
    for _,room in ipairs(R.rooms(s)) do
        if hits_room(s,room,s.x,s.z,margin) then
            if R.blocked(s,room,s.x,s.z,margin) then
                -- Older saves could stand in the new doorway.
                tower.room_doors=tower.room_doors or {}
                tower.room_doors[room.id]={open=true,fraction=1}
            end
            if not hits_room(s,room,s.x,s.z,margin) then return end
            for i=1,8 do
                for j=0,15 do
                    local angle=j*math.pi/8
                    local x,z=s.x+math.cos(angle)*i*.1,s.z+math.sin(angle)*i*.1
                    if GreatTower.clear(s,x,z,nil,margin) then s.x,s.z=x,z;return end
                end
            end
        end
    end
end
