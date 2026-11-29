-- SPDX-License-Identifier: MIT
-- An expedition through the generated gate, landscape and market.
local T,L=GreatTower,Overland

local function route(floor)
    choose(-8);label("loc.tower_index");label("floor."..T.floors[floor][1])
    assert(ui.mode=="walk" and ui.run.tower.floor==floor)
end

local function road(destination)
    choose(-8);label("loc.land_routes");label("loc.land_"..destination)
    assert(ui.mode=="walk")
end

local function walk_world(x,z)
    local start=frame
    while true do
        local wx,wz=L.position(ui.run)
        if (wx-x)^2+(wz-z)^2<.075^2 then break end
        assert(frame-start<4500,"The overland road is blocked")
        face(ui.x+x-wx,ui.z+z-wz)
        eng.input.inject("up",true);tick()
    end
    eng.input.inject("up",false)
end

local function exercise()
    if overland_phase=="return" then
        local s=assert(ui.run)
        assert(s.civil.proof.silt and s.civil.proof.beam and s.land_parcel)
        assert(s.land.room=="market" and ui.mode=="walk")
        local point=L.site(s.world,"market")
        local x,z=point.x-s.land.cx*L.chunk,point.z-s.land.cz*L.chunk
        walk(x,z+3.3);inspect(x,z+4,"land_hall_exit");label("do.land_hall_exit")
        road("gate")
        assert(s.land_receipt.surveyed and s.land_receipt.metres>=s.world.distance.sight)
        local receipt=s.land_receipt
        walk_world(s.land_parcel.x,s.land_parcel.z+.6)
        local px,pz=s.land_parcel.x-s.land.cx*L.chunk,s.land_parcel.z-s.land.cz*L.chunk
        inspect(px,pz,"land_parcel");label("do.land_pickup");choose(-2)
        assert(not s.land_parcel)
        walk_world(0,21.8)
        inspect(0,21.5,"land_gate");label("do.land_enter")
        route(8)
        walk(2.7,2);inspect(4,2,"calorimeter");label("do.history_compare")
        assert(s.civil.reproduced and not s.life.dead)
        label("do.fulfil");assert(s.field.won and s.civil.vow_complete and ui.mode=="victory")
        local result={seed=s.world.seed,parish=s.world.landscape.places[1],epoch=s.world.civilization.epoch,
            lifetime=math.floor(s.life.seconds+.5),evidence=s.civil.proof,foot=T.base(T.foot),road=receipt}
        assert(eng.save.write("expansion_witness",Codec.json(result)))
    else
        choose(-1);label("vow.research.token");label("price.comfort.name");label("do.vow_tower")
        local s=ui.run
        route(1);walk(0,-2.55);inspect(0,-4,"seep");label("do.history_silt");choose(-2)
        route(T.foot);walk(0,16);inspect(0,17,"tower_gate")
        label("loc.satchel");label("do.coat");choose(-2);inspect(0,17,"tower_gate")
        label("do.land_walk")
        walk_world(0,72)
        assert(s.land.cz==1)
        choose(-8);label("loc.land_routes");label("do.land_drop");choose(-2)
        road("market")
        assert(s.land_receipt.surveyed)
        choose(-1);assert(ui.mode=="land_market")
        label("do.history_beam")
        choose(-2)
        local site=L.site(s.world,"market")
        local ward=Wards.at(site,"granary")
        local dx,dz=ward.x-site.x,ward.z-site.z
        local distance=math.sqrt(dx*dx+dz*dz)
        walk_world(ward.x-dx/distance,ward.z-dz/distance)
        inspect(ward.x-s.land.cx*L.chunk,ward.z-s.land.cz*L.chunk,"land_ward_granary")
        label("do.land_ward")
        assert(s.land.ward=="granary")
        local wx,wz=ward.x-s.land.cx*L.chunk,ward.z-s.land.cz*L.chunk
        walk(wx,wz-1.7);inspect(wx,wz-3,"land_ward_granary")
        label("do.history_grain_petition")
        assert(ui.view().notice==Words["msg.history_grain_enough"])
        choose(-2);walk(wx,wz+3.1);inspect(wx,wz+4,"land_hall_exit");label("do.land_hall_exit")
        walk_world(site.x,site.z+1)
        inspect(site.x-s.land.cx*L.chunk,site.z-s.land.cz*L.chunk,"land_market")
        label("do.land_hall");assert(s.land.room=="market")
    end
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The generated expedition is incomplete") end
