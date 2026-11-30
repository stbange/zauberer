-- SPDX-License-Identifier: MIT
local T,M,B=GreatTower,FieldMagic,Bailiff

local function orders()
    for _=1,6 do
        if ui.mode=="walk" then break end
        choose(-2)
    end
    assert(ui.mode=="walk")
    choose(-3);label("loc.field_journal");label("loc.field_orders")
end

local function invoke_bailiff(s)
    choose(-3);label("loc.field_journal");label("field.school.demons")
    label("do.nextpage");label("do.nextpage");label("field.effect.bailiff_of_borrowed_keys")
    local law=M.law(s,"bailiff_of_borrowed_keys")
    label("loc.field_ring")
    local p=M.state(s)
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
    choose(-2);label("loc.spell")
    for _,kind in ipairs(law.order) do label("class."..kind);label("part."..law[kind]) end
    label("do.cast")
    assert(p.last and p.last.id==law.id and p.last.value==1,ui.notice)
    for _=1,6 do
        if ui.mode=="walk" then break end
        choose(-2)
    end
    assert(ui.mode=="walk")
end

local function exercise()
    if key_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,T.version)
        T.arrive(s,10)
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local near=T.door(10,1,false)
    local far=T.door(9,1,true)
    local function step_away(metres) walk(near.x-near.nx*metres,near.z-near.nz*metres) end
    if key_phase=="hold" then
        walk_floor(near.x-near.nx*1.3,near.z-near.nz*1.3)
        inspect(near.x,near.z,near.id);label("do.bar_stair_door")
        while T.door_fraction(s,near)>0 do tick() end
        choose(-2)
        invoke_bailiff(s)
        assert(B.holds(s,near) and not T.door_barred(s,near) and not T.door_barred(s,far))
        while T.door_fraction(s,near)<.95 do tick() end
        step_away(.20)
        assert(T.doorway_occupied(s,near))
        orders();label("field.return_key")
        assert(B.loan(s).returning and not T.door_barred(s,near))
        assert(ui.flush());assert(eng.save.write("borrowed_key_pose",Codec.save({x=s.x,z=s.z})))
    else
        local pose=assert(Codec.load(eng.save.read("borrowed_key_pose")))
        assert(s.x==pose.x and s.z==pose.z and B.loan(s).returning)
        assert(T.doorway_occupied(s,near) and not T.door_barred(s,near) and M.state(s).servant)
        step_away(1.6);tick()
        assert(not B.loan(s) and not M.state(s).servant and T.door_barred(s,near))
        orders()
        assert(ui.view().body:find(string.format(Words["field.key_returned"],Words["loc."..near.id]),1,true))
        assert(not T.door_barred(s,far) and ui.flush())
        assert(eng.save.write("bailiff_witness",Codec.json(s.tower.experiments.key_receipt)))
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The borrowed key journey did not finish") end
