-- Normal inspect, walking, map and command controls exercise the tower.
local T=GreatTower

local function route(floor)
    prepare_floor(floor)
    assert(ui.run.tower.floor==floor and ui.mode=="walk")
end

local function exercise()
    choose(-1)
    label("vow.research.token")
    label("price.comfort.name")
    label("do.vow_tower")
    local s=assert(ui.run)
    assert(T.inside(s) and s.tower.floor==T.bedroom and T.height(s)==0)
    walk(.9,2);walk(.9,0);walk(0,0)
    walk_flight(1,false)
    assert(s.tower.floor==T.bedroom-1 and T.height(s)==-8)
    route(T.kitchen)
    walk(-1.8,-.66);inspect(-3.2,-.7,"hearth");label("do.wood");label("do.light");choose(-2)
    walk(-.9,2.20);inspect(-2.6,2.25,"pantry");label("do.grain");label("do.wait");label("do.wait")
    label("do.eat");label("do.drink")
    assert(s.life.meal and s.life.lit)
    choose(-2)
    route(2)
    walk(0,-2.58);inspect(0,-4,"well_hoist")
    label("do.hoist_fill");label("do.hoist_double")
    for _=1,8 do label("do.hoist_haul") end
    choose(-2);route(T.kitchen)
    walk(0,-2.58);inspect(0,-4,"well_hoist")
    label("do.hoist_empty");label("do.tower_water_pump")
    assert(s.tower.waterworks.bath==.5 and s.tower.waterworks.kitchen==.5)
    choose(-2);route(5)
    local bath=assert(TowerRooms.find(s,"bath_room"))
    walk(bath.x-bath.nx*.95,bath.z-bath.nz*.95)
    inspect(bath.x,bath.z,bath.id);label("do.open_room_door");choose(-2)
    for _=1,30 do tick() end
    walk(bath.x+bath.nx*.48,bath.z+bath.nz*.48)
    assert(TowerRooms.contains(bath,s.x,s.z))
    inspect(.30,-5,"wash")
    label("do.bath_pipe_cold");label("do.bath_pipe_hot");label("do.bath_wash")
    assert(s.tower.bath.waste==.5 and s.tower.waterworks.bath==0)
    choose(-2)
    walk(bath.x-bath.nx*.95,bath.z-bath.nz*.95)
    route(T.foot);assert(T.height(s)==-104)
    route(1);assert(T.height(s)==-113)
    route(#T.floors);assert(T.height(s)==6)
    assert(ui.flush())
    game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The full tower walk is incomplete") end
