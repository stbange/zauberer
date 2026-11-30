-- SPDX-License-Identifier: MIT
local T,L=GreatTower,Overland

local function outward()
    local room=assert(ui.morning)
    assert(not ui.run and not room.world and T.inside(room))
    local eye,eye_height,eye_z,pocket=eng.camera.get()
    choose(-1);label("vow.research.token");label("price.comfort.name")
    assert(ui.view().options[1]==Words["do.vow_tower"])
    choose(1)
    local s=ui.run
    assert(s.tower.floor==T.bedroom)
    local ax,ay,az,ap=eng.camera.get()
    assert(ax==eye and ay==eye_height and az==eye_z and ap==pocket)
    assert(s.tower.variants[T.bedroom]==room.tower.variants[T.bedroom])
    local seconds,x,z=s.life.seconds,ui.x,ui.z
    choose(-8);label("loc.tower_index");label("floor.entrance")
    assert(s.life.seconds==seconds and ui.x==x and ui.z==z and s.tower.floor==T.bedroom)
    assert(ui.view().notice:find(Words["floor.entrance"],1,true))
    walk(.95,2);walk(.95,0);walk(0,0)
    local bedroom_door=T.door(T.bedroom,1,false)
    local lower_door=T.door(T.bedroom-1,1,true)
    walk_floor(bedroom_door.x-bedroom_door.nx*1.25,bedroom_door.z-bedroom_door.nz*1.25)
    assert(T.door_barred(s,bedroom_door))
    open_stair(bedroom_door,false)
    inspect(bedroom_door.x,bedroom_door.z,bedroom_door.id)
    label("do.bar_stair_door")
    assert(T.door_barred(s,bedroom_door) and not T.door_barred(s,lower_door))
    while T.door_fraction(s,bedroom_door)>0 do tick() end
    label("do.open_stair_door")
    assert(T.door_fraction(s,bedroom_door)>0 and T.door_fraction(s,bedroom_door)<.3)
    while T.door_fraction(s,bedroom_door)<.95 do tick() end
    choose(-2)
    for floor=T.bedroom,T.foot+1,-1 do walk_flight(floor%2+1,false) end
    assert(T.height(s)==-104)
    walk_floor(0,16)
    inspect(0,17,"tower_gate");label("loc.satchel");label("do.coat");choose(-2)
    if ui.mode~="walk" then choose(-2) end
    walk_gate(true)
    tick()
    seconds,x,z=s.life.seconds,ui.x,ui.z
    choose(-8);label("loc.land_routes");label("loc.land_parish")
    assert(s.life.seconds==seconds and ui.x==x and ui.z==z)
    assert(ui.view().notice:find(Words["loc.land_parish"],1,true))
    local road=s.world.landscape.road
    for i=2,#road do walk_overland(unpack(road[i])) end
    local parish=L.site(s.world,"parish")
    local hall=L.parish_hall(s.world)
    local door=hall.z+L.hall.half_depth
    walk_overland(parish.x,door+1.4)
    walk_overland(hall.x,door+1.4)
    local dx,dz=L.position(s)
    inspect(ui.x+hall.x-dx,ui.z+door-dz,"parish_hall_door")
    label("do.open_hall")
    walk_overland(hall.x,door-1.2)
    assert(s.land.room=="parish" and s.land.physical and s.trip==1)
    assert(ui.flush())
    local x,z=L.position(s)
    assert(eng.save.write("walked_to_parish",Codec.save({x=x,z=z,yaw=ui.yaw,pitch=ui.pitch})))
end

local function homeward()
    local s=assert(ui.run)
    local hall=L.parish_hall(s.world)
    local door=hall.z+L.hall.half_depth
    local road=s.world.landscape.road
    local arrival=assert(Codec.load(eng.save.read("walked_to_parish")))
    local x,z=L.position(s)
    assert(s.land.room=="parish" and s.land.physical and s.trip==1)
    assert(x==arrival.x and z==arrival.z and ui.yaw==arrival.yaw and ui.pitch==arrival.pitch)
    walk_overland(hall.x,door+1.4)
    assert(not s.land.room and not s.land.physical)
    walk_overland(hall.x-10,door+1.4)
    walk_overland(unpack(road[#road]))
    for i=#road-1,2,-1 do walk_overland(unpack(road[i])) end
    walk_overland(0,T.gate.z+1.5)
    walk_gate(false)
    for floor=T.foot,T.bedroom-1 do walk_flight(floor%2+1,true) end
    assert(s.tower.floor==T.bedroom and T.height(s)==0 and s.trip==1 and not s.life.dead)
    assert(ui.flush())
end

function playtest_frame(f)
    advance(function()
        if continuous_phase=="home" then homeward() else outward() end
        game.state.playtest_done=true
    end,f)
end
function playtest_verify()
    assert(game.state.playtest_done,"Continuous journey did not finish at "..ui.mode.." "..ui.x..","..ui.z)
end
