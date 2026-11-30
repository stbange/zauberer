-- Normal input used by repeatable field trials.
local ui=Interface
local frame,task
local function tick() coroutine.yield() end
local function choose(i)
    assert(ui.choose(i),tostring(i).." in "..ui.mode);tick()
    while ui.run and ui.run.pending do tick() end
end
local function label(key)
    local wanted=assert(Words[key],key)
    for i,v in ipairs(ui.view().options) do if v==wanted then choose(i);return end end
    error("Missing "..key.." in "..ui.mode)
end

local function perform_field_working(id)
    local s=assert(ui.run)
    local law=assert(FieldMagic.law(s,id))
    local p=FieldMagic.state(s)
    choose(-3);label("loc.field_journal");label("field.school."..law.school)
    for _=1,5 do
        for i,text in ipairs(ui.view().options) do
            if text==Words["field.effect."..id] then choose(i);break end
        end
        if ui.mode=="field_detail" then break end
        label("do.nextpage")
    end
    assert(ui.mode=="field_detail")
    if law.sockets then
        label("loc.field_ring")
        for i,glyph in ipairs(law.sockets) do
            for _=1,3 do
                if p.ring and p.ring.sockets[i]==glyph then break end
                choose(i)
            end
            assert(p.ring.sockets[i]==glyph)
        end
        for _=1,3 do
            if p.ring.facing==law.facing then break end
            choose(4)
        end
        assert(p.ring.facing==law.facing)
        choose(-2)
    end
    label("loc.spell")
    for _,kind in ipairs(law.order) do label("class."..kind);label("part."..law[kind]) end
    label("do.cast")
    assert(p.last and p.last.id==law.id,ui.notice)
    for _=1,6 do
        if ui.mode=="walk" then break end
        choose(-2)
    end
    assert(ui.mode=="walk")
    return p.last
end
local function face(x,z) ui.look(ui.yaw-math.deg(math.atan2(ui.x-x,ui.z-z)),0) end
local function walk(x,z)
    local start=frame
    while (ui.x-x)^2+(ui.z-z)^2>.075^2 do
        assert(frame-start<850,"Blocked on the way to "..x..","..z);face(x,z);eng.input.inject("up",true);tick()
    end
    eng.input.inject("up",false)
end
local function inspect(x,z,expected)
    face(x,z);choose(-1);assert(ui.mode==expected,"Expected "..expected..", opened "..ui.mode)
end

local function walk_overland(x,z)
    local start=frame
    local ox,oz=Overland.position(ui.run)
    local limit=900+math.sqrt((x-ox)^2+(z-oz)^2)*50
    local last_move=frame
    while (x-ox)^2+(z-oz)^2>.075^2 do
        assert(frame-start<limit and frame-last_move<120,
            "Blocked on the road to "..x..","..z.." at "..ox..","..oz)
        assert(ui.mode=="walk","Stopped on the road in "..ui.mode)
        face(ui.x+x-ox,ui.z+z-oz)
        eng.input.inject("up",true);tick()
        local xx,zz=Overland.position(ui.run)
        if xx~=ox or zz~=oz then last_move=frame end
        ox,oz=xx,zz
    end
    eng.input.inject("up",false)
end

local function walk_gate(outward)
    local s,g=ui.run,GreatTower.gate
    if not s.tower.gate then
        if outward then inspect(0,17,"tower_gate") else inspect(0,g.z,"land_gate") end
        label("do.open_gate")
    end
    while not GreatTower.gate_open(s) do tick() end
    walk(0,g.z+(outward and 1.5 or -1.5))
    assert(outward and Overland.active(s) or not outward and GreatTower.inside(s))
end

local function walk_door(building,enter)
    local L,s=Overland,ui.run
    local edge=L.hall.half_depth
    local offset=enter and 1.3 or -1.3
    if enter then
        local side,front=L.building_coords(building,L.position(s))
        if front<edge+offset and math.abs(side)>L.hall.half_width+.25 then
            walk_overland(L.building_point(building,side,edge+offset))
        end
    end
    walk_overland(L.building_point(building,0,edge+offset))
    local _,open=L.door_position(s,building)
    if not open then
        local x,z=L.building_point(building,0,edge)
        inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,L.door_label(building))
        label(building.ward and "do.open_ward" or "do.open_hall")
    end
    while L.door_position(s,building)<.87 do tick() end
    walk_overland(L.building_point(building,0,edge-offset))
    if enter then
        assert(s.land.physical and s.land.room==building.site and s.land.ward==building.ward)
    else assert(not s.land.room and not s.land.ward and not s.land.physical) end
end

-- Follow the clear annulus between the inner and outer radial partitions.
local function walk_floor(x,z)
    local a=math.atan2(ui.x,-ui.z)
    local b=math.atan2(x,-z)
    local r=8.15
    local delta=(b-a+math.pi)%(2*math.pi)-math.pi
    local n=math.max(1,math.ceil(math.abs(delta)/.22))
    for i=0,n do
        local angle=a+delta*i/n
        walk(r*math.sin(angle),-r*math.cos(angle))
    end
    walk(x,z)
end

local function open_stair(door,landing)
    local T,s=GreatTower,ui.run
    if T.door_barred(s,door) then
        inspect(door.x,door.z,landing and "tower_landing" or door.id)
        label("do.open_stair_door")
        while T.door_fraction(s,door)<.95 do tick() end
        choose(-2)
    end
end

local function walk_flight(lane,up)
    local T,s=GreatTower,ui.run
    local floor=s.tower.floor
    local d=assert(T.door(floor,lane,up))
    walk_floor(d.x-d.nx*1.3,d.z-d.nz*1.3)
    open_stair(d,false)
    local f=T.flight(d.lower,lane)
    for i=1,32 do
        local t=i/33
        walk(T.point(f,up and t or 1-t))
        assert(s.tower.flight and s.tower.flight.lower==d.lower and s.tower.flight.lane==lane)
    end
    local exit=assert(T.door(floor+(up and 1 or -1),lane,not up))
    open_stair(exit,true)
    walk(exit.x-exit.nx*.85,exit.z-exit.nz*.85)
    assert(not s.tower.flight and s.tower.floor==floor+(up and 1 or -1))
end

-- The continuous journey tests the full traversal. Set the floor for fixtures
-- that measure a workshop or historical outcome and need a fixed starting clock.
local function prepare_floor(floor)
    while ui.mode~="walk" do choose(-2) end
    local T,s=GreatTower,ui.run
    if s.tower.floor==floor then return end
    if floor==#T.floors and s.tower.floor<T.bedroom and T.lane_barred(s,T.bedroom,1) and T.lane_barred(s,T.bedroom,2) then
        prepare_floor(T.bedroom)
    end
    if not T.next_door(s,floor) then
        local door=T.door(s.tower.floor,1,floor>s.tower.floor)
        walk_floor(door.x-door.nx*1.3,door.z-door.nz*1.3)
        open_stair(door,false)
    end
    local event=Campaign.act(s,"tower_route",floor,60)
    assert(event=="tower_travel",event)
    while s.pending do tick() end
    assert(ui.mode=="walk" and s.tower.floor==floor)
end

local function prepare_settlement(site)
    while ui.mode~="walk" do choose(-2) end
    local s=ui.run
    local event=Campaign.act(s,"land_travel",site,1)
    assert(event=="land_travel",event)
    while s.pending do tick() end
    assert(ui.mode=="walk" and Overland.active(s))
end

local function advance(exercise,f)
    frame=f
    if not task then task=coroutine.create(exercise) end
    local ok,err=coroutine.resume(task);assert(ok,err)
end

local function at_bench()
    while ui.mode~="bench" and ui.mode~="walk" do choose(-2) end
    if ui.mode=="walk" then inspect(3.04,-1.3,"bench") end
end
local function visit_glassmaker()
    while ui.mode~="walk" do choose(-2) end
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    local k=TowerArt.landmarks.custodian
    walk(.1,k.z+.8);walk(k.x,k.z+.8);inspect(k.x,k.z,"custodian")
end

local function return_from_glassmaker()
    while ui.mode~="walk" do choose(-2) end
    local k=TowerArt.landmarks.custodian
    walk(.1,k.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
    inspect(0,5.9,"entrance");choose(1)
end

local function read_sheet(key)
    at_bench();label(key)
    local paper=ui.view().body
    local options={word=World.words,gesture=World.gestures,focus=World.patterns,ingredient=World.materials}
    local found={}
    for class,values in pairs(options) do
        for _,id in ipairs(values) do
            local pos=paper:find(Words["class."..class].." · "..Words["part."..id],1,true)
            if pos then found[#found+1]={pos=pos,class=class,id=id} end
        end
    end
    table.sort(found,function(a,b)return a.pos<b.pos end);assert(#found==2,paper)
    return found
end
