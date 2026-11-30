-- SPDX-License-Identifier: MIT
local T,R=GreatTower,TowerRooms

local function seat(s,floor,name)
    T.arrive(s,floor)
    local room=assert(R.find(s,name))
    s.x,s.z=room.x-room.nx*1.15,room.z-room.nz*1.15
    if ui.run==s then ui.x,ui.z=s.x,s.z end
    assert(Campaign.persist(s,eng.save))
end

local function swing(room,open)
    inspect(room.x,room.z,room.id)
    label(open and "do.open_room_door" or "do.close_room_door")
    local fraction=open and 1 or 0
    for _=1,90 do
        if R.position(ui.run,room)==fraction then choose(-2);return end
        tick()
    end
    error("The side room door never reached its stop")
end

local function step(room,distance,offset)
    offset=offset or 0
    walk(room.x+room.nx*distance+room.tx*offset,room.z+room.nz*distance+room.tz*offset)
end

local function exercise()
    if bay_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,T.version)
        s.lab.proof.where="bench"
        s.batch.collected[1]=.05
        s.batch.tracer={receivers={1,0}}
        seat(s,T.measures,"optical_bay")
        return
    end
    local s=assert(ui.run)
    if bay_phase=="blank" then
        local room=assert(R.find(s,"optical_bay"))
        assert(not T.at_station(s,"proof"))
        swing(room,true);step(room,.75);step(room,.84,1.11);swing(room,false)
        walk(-3.16,-3.10);inspect(-4,-4,"proof")
        label("do.proof_read");label("do.proof_first");label("do.proof_read")
        assert(s.lab.proof.last.reading==398 and s.lab.proof.blank_stray==0)
    elseif bay_phase=="ambient" then
        local room=assert(R.find(s,"optical_bay"))
        assert(R.position(s,room)==0 and s.lab.proof.last.reading==398)
        step(room,.84,1.11);swing(room,true)
        walk(-3.16,-3.10);inspect(-4,-4,"proof");label("do.proof_read")
        assert(s.lab.proof.last.reading>=443 and s.lab.proof.blank_stray==0)
        assert(eng.save.write("bay_measure",Codec.save(s.lab.proof.last.reading)))
    elseif bay_phase=="approach_oratory" then
        seat(s,T.archive,"oratory")
    else
        local room=assert(R.find(s,"oratory"))
        swing(room,true);step(room,1.28)
        inspect(4,-4,"oratory")
        local before=s.stock.water
        label("do.history_offering")
        local note=s.notes[#s.notes]
        assert(note.origin=="oratory" and note.kind=="history_offered" and math.abs(s.stock.water-before+.1)<.000001)
        assert(eng.save.write("bay_witness",Codec.json({closed=398,open=assert(Codec.load(eng.save.read("bay_measure"))),
            dedication=s.civil.answer.god,source=note.origin})))
    end
    assert(ui.flush())
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The optical and oratory visits are incomplete") end
