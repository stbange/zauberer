-- SPDX-License-Identifier: MIT
-- Discover both halves of a procedure in the world and use normal casting choices.
local function copy_fire()
    label("field.clues")
    label("field.school.fire")
    choose(-2)
end

local function field_body(parts)
    local rows={}
    for n,category,part in ui.view().body:gmatch("(%d+)%. ([^\n]+) · ([^\n]+)") do
        rows[tonumber(n)]={category,part}
    end
    assert(#rows==parts,ui.view().body)
    return rows
end

local function sheet()
    choose(-3);label("loc.field_journal");label("field.school.fire");label("field.effect.fireball")
    assert(ui.mode=="field_detail")
end

local function choose_text(text)
    for i,option in ipairs(ui.view().options) do if option==text then choose(i);return end end
    error("Missing displayed choice: "..text)
end

local function exercise()
    if field_stage=="resume" then
        local s=assert(ui.run)
        assert(s.discoveries.field_fireball and FieldMagic.state(s).people.fox.health==68)
        sheet();field_body(4)
    else
        for _,i in ipairs({-1,1,1,1}) do assert(ui.choose(i));tick() end
        local s=assert(ui.run)
        walk(.95,0);walk(1.92,-.35);at_bench();label("loc.folio");copy_fire()
        sheet();field_body(2)
        while ui.mode~="walk" do choose(-2) end
        visit_glassmaker();choose(-2)
        local keeper=TowerArt.landmarks.custodian
        walk(.1,keeper.z+.8);walk(-.5,-40);walk(-.5,-56)
        local bank=TowerArt.landmarks.specimen
        walk(bank.x,bank.z+.5);inspect(bank.x,bank.z,"specimen");copy_fire();choose(-2)
        local x,z=FieldMagic.habitat(s)
        -- Give the stone target enough room to keep its claws off the mage.
        walk(bank.x+0.45,bank.z+.6);face(x,z)
        local at=s.life.seconds;sheet();local ordered=field_body(4)
        label("loc.spell")
        for _,row in ipairs(ordered) do choose_text(row[1]);choose_text(row[2]) end
        assert(s.life.seconds==at,"Composition moved the campaign clock")
        label("do.cast")
        local p=FieldMagic.state(s)
        assert(p.last and p.last.id=="fireball" and p.last.aim=="fox" and p.last.targets==1,ui.view().body)
        assert(p.people.fox.health==68 and p.incidents==0 and s.life.seconds==at+5)
        assert(ui.flush())
        assert(eng.save.write("field_magic_witness",Codec.json({seed=s.world.seed,law=p.last.id,targets=p.last.targets,
            integrity=p.people.fox.health,seconds=s.life.seconds-at,learned=ordered})))
    end
    game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Field magic discovery unfinished") end
