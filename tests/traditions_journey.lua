-- SPDX-License-Identifier: MIT
local L,T=Overland,Traditions

local function building_at(w,id)
    local site=L.site(w,id)
    return L.building(site,id~="parish" and Wards.at(site,"chapel") or nil)
end

local function arrive(s,id)
    local building=building_at(s.world,id)
    L.place(s,L.building_point(building,0,L.hall.half_depth+1.4))
    s.outside=true
    if ui.run==s then ui.x,ui.z=s.x,s.z end
    assert(Campaign.persist(s,eng.save))
end

local function read(s,id)
    local building=building_at(s.world,id)
    assert(not T.read(s,id))
    walk_door(building,true)
    walk_overland(L.room_point(s,0,-1.6))
    local x,z=L.room_point(s,0,-3)
    inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,id=="parish" and "land_parish" or "land_ward_chapel")
    label("faith.copy."..id)
    assert(T.read(s,id).root==id)
    label("loc.history_beliefs")
    local body=ui.view().body
    assert(body:find(Words["faith.source."..id],1,true))
    if id=="port" then
        local records=T.records(s.world)
        assert(body:find(Words["history.person."..records.port.cult.god],1,true))
        assert(body:find(Words["history.person."..records.parish.cult.god],1,true))
    end
    assert(ui.flush())
end

local function exercise()
    if faith_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,GreatTower.version)
        s.life.seconds=12600;s.life.coat=true;s.field.coat=true
        arrive(s,"parish")
        return
    end
    local s=assert(ui.run)
    -- Each region starts with a saved approach. The door, reading and archival comparison use normal input.
    if faith_phase=="approach_port" then
        assert(T.read(s,"parish"));arrive(s,"port")
    elseif faith_phase=="approach_province" then
        assert(T.read(s,"port"));arrive(s,"province")
    elseif faith_phase=="approach_archive" then
        assert(T.read(s,"province"))
        s.outside=false;s.tower.floor=14;s.x,s.z=-4,.2
        ui.x,ui.z=s.x,s.z
        assert(Campaign.persist(s,eng.save))
    elseif faith_phase=="archive" then
        walk(-4,1.1);inspect(-4,2,"record_desk")
        label("do.faith_compare");label("loc.history_chronicle");label("loc.history_beliefs")
        local inference=assert(T.read(s,"comparison"))
        assert(ui.view().body:find(string.format(Words["faith.conclusion"],inference.year),1,true))
        local parish,port,province=T.read(s,"parish"),T.read(s,"port"),T.read(s,"province")
        assert(inference.at>province.at and province.at>port.at and port.at>parish.at)
        assert(eng.save.write("faith_witness",Codec.json({split=inference.year,parish=parish.root,
            port=port.root,province=province.root})))
        assert(ui.flush())
    else read(s,faith_phase) end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The creation accounts are incomplete") end
