-- SPDX-License-Identifier: MIT
local L,T=Overland,GreatTower

local function place(s,x,z)
    L.place(s,x,z);s.outside=true
    if ui.run==s then ui.x,ui.z=s.x,s.z end
    assert(Campaign.persist(s,eng.save))
end

local function office(s,id,kind)
    local site=L.site(s.world,id)
    return L.building(site,Wards.at(site,kind))
end

local function arrive(s,id,kind)
    place(s,L.building_point(office(s,id,kind),0,L.hall.half_depth+1.4))
end

local function copy(s,id,kind,action)
    walk_door(office(s,id,kind),true)
    walk_overland(L.room_point(s,0,-1.6))
    local x,z=L.room_point(s,0,-3)
    inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,"land_ward_"..kind)
    label(action)
end

local function exercise()
    if recovery_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,T.version)
        s.life.seconds=12600;s.life.coat=true;s.field.coat=true
        FieldMagic.state(s).people.copyist={health=0}
        local parish=L.site(s.world,"parish")
        place(s,parish.x,parish.z+1.1)
        return
    end
    local s=assert(ui.run)
    local proof=s.civil.proof
    assert(not Civilization.copyist_present(s) and not proof.copy and not proof.silt and not proof.beam)
    if recovery_phase=="notice" then
        local home=L.site(s.world,"parish")
        inspect(home.x-s.land.cx*L.chunk,home.z-s.land.cz*L.chunk,"land_parish")
        assert(ui.view().body:find(Words["history.copyist_away"],1,true))
        for _,choice in ipairs(ui.view().options) do assert(choice~=Words["do.history_copy"]) end
        label("loc.history_evidence")
        for _,name in ipairs({"port_tide","province_stone"}) do
            assert(ui.view().body:find(Words["history.source."..name],1,true))
        end
    elseif recovery_phase=="approach_quay" then arrive(s,"port","quay")
    elseif recovery_phase=="quay" then copy(s,"port","quay","do.history_tide")
    elseif recovery_phase=="approach_stone" then
        assert(proof.port_tide);arrive(s,"province","court")
    elseif recovery_phase=="stone" then copy(s,"province","court","do.history_stone")
    elseif recovery_phase=="approach_tower" then
        assert(proof.port_tide and proof.province_stone)
        s.outside=false
        T.arrive(s,T.measures)
        s.x,s.z=2.62,2;ui.x,ui.z=s.x,s.z
        assert(Campaign.persist(s,eng.save))
    else
        inspect(4,2,"calorimeter");label("do.history_compare")
        local result=s.civil.reproduction
        assert(result.sources[1]=="port_tide" and result.sources[2]=="province_stone")
        assert(proof.port_tide.root~=proof.province_stone.root and proof.port_tide.calendar~=proof.province_stone.calendar)
        label("do.fulfil");assert(s.field.won and ui.mode=="victory")
        label("do.continue");assert(ui.mode=="walk" and T.inside(s))
        assert(eng.save.write("recovery_witness",Codec.json({year=result.year,port=proof.port_tide.root,
            province=proof.province_stone.root,vow=s.civil.vow_complete.vow})))
    end
    assert(ui.flush())
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The independent history search is incomplete") end
