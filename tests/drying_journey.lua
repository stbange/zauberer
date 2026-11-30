-- SPDX-License-Identifier: MIT
local T,R,H=GreatTower,TowerRooms,Herbs

local function exercise()
    if drying_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,T.version)
        T.arrive(s,T.herbarium)
        local room=assert(R.find(s,"drying"))
        s.x,s.z=room.x-room.nx*1.2,room.z-room.nz*1.2
        H.store(s,"silverfrond","fine","bank",2)
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local room=assert(R.find(s,"drying"))
    if drying_phase=="dry" then
        assert(not T.at_station(s,"drying") and R.position(s,room)==0)
        inspect(room.x,room.z,room.id);label("do.open_room_door")
        while R.position(s,room)<.99 do tick() end
        choose(-2)
        walk(room.x+room.nx*1.3,room.z+room.nz*1.3)
        assert(R.contains(room,s.x,s.z))
        inspect(4,-4,"drying");label("do.drying_load")
        assert(H.sample(s).count==1 and s.works.drying.sample.dry_g==4)
        label("do.drying_open")
        label("do.drying_weigh")
        label("do.drying_wait")
        assert(ui.view().body:find(Words["drying.vent_open"],1,true))
        local sample=s.works.drying.sample
        assert(sample.water_g<7 and sample.water_g>5)
        assert(eng.save.write("drying_midpoint",Codec.save({water=sample.water_g,x=s.x,z=s.z})))
    else
        local middle=assert(Codec.load(eng.save.read("drying_midpoint")))
        local rack=s.works.drying
        assert(s.x==middle.x and s.z==middle.z and rack.sample.water_g==middle.water and rack.vent)
        inspect(4,-4,"drying");label("do.drying_wait")
        local water=rack.sample.water_g
        assert(water<middle.water-1 and rack.sample.dry_g==4)
        label("do.drying_weigh");label("do.drying_collect")
        local piece=H.sample(s)
        assert(not rack.sample and #s.works.samples==2 and piece.origin=="bank" and piece.grade=="fine")
        assert(piece.water_g<=water and piece.dry_g==4)
        label("do.drying_shut")
        label("do.drying_load");assert(rack.sample.water_g<=piece.water_g and #s.works.samples==1)
        label("do.drying_collect");assert(H.sample(s).water_g<=piece.water_g)
        assert(eng.save.write("drying_witness",Codec.json({dry=piece.dry_g,moisture=math.floor(piece.water_g*1000+.5),
            source=piece.origin,count=#s.works.samples})))
    end
    assert(ui.flush())
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The specimen trial is incomplete") end
