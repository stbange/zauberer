-- SPDX-License-Identifier: MIT
local L,P=Overland,Polities

local function exercise()
    if polity_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,GreatTower.version)
        L.enter(s)
        local port=L.site(s.world,"port")
        L.place(s,port.x,port.z)
        s.life.seconds=12600;s.life.coat=true;s.field.coat=true
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    if polity_phase=="quay" then
        local site=L.site(s.world,"port")
        local building=L.building(site,Wards.at(site,"quay"))
        assert(not P.known_seat(s))
        walk_door(building,true)
        walk_overland(L.room_point(s,0,-1.6))
        local x,z=L.room_point(s,0,-3)
        inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,"land_ward_quay")
        label("do.history_copy_roll")
        local seat=assert(P.known_seat(s))
        assert(seat.road and s.civil.rolls.quays.root=="compact")
        label("loc.history_polities")
        assert(ui.view().body:find(Words["history.place."..seat.name],1,true))
        choose(-8);label("loc.land_routes")
        local name=string.format(Words["polity.seat"],Words["history.place."..seat.name])
        for i,v in ipairs(ui.view().options) do if v==name then choose(i);break end end
        assert(ui.land_destination.id==seat.id and ui.land_destination.exit.id==building.id)
        walk_door(building,false)
        local path=assert(ui.land_destination.survey)
        assert(path[#path][1]==seat.x and path[#path][2]==seat.z)
        assert(L.on_road(s.world,unpack(path[3])))
        assert(ui.flush())
    elseif polity_phase=="approach" then
        -- A later stage starts on the imperial approach. The copies stay in the same campaign.
        local seat=assert(P.known_seat(s))
        L.place(s,seat.x,math.max(seat.road[2],seat.z-82))
        assert(Campaign.persist(s,eng.save))
    else
        local seat=assert(P.known_seat(s))
        assert(s.civil.rolls.quays and not s.civil.rolls.empire)
        walk_overland(seat.x,seat.z+6.8)
        walk_door(L.building(seat),true)
        walk_overland(L.room_point(s,0,-1.6))
        local x,z=L.room_point(s,0,-3)
        inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,"land_remote")
        label("do.history_copy_roll");label("loc.history_polities")
        assert(ui.view().body:find(Words["loc.roll_empire"],1,true))
        local history=P.government(s.world)
        local copied=s.civil.rolls.empire
        assert(copied.dated==history.empire.since and copied.at>s.civil.rolls.quays.at)
        assert(ui.flush())
        assert(eng.save.write("polity_witness",Codec.json({seat=seat.id,founding=copied.dated,
            compact=s.civil.rolls.quays.dated,source=s.civil.rolls.quays.root})))
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The charter copy is incomplete") end
