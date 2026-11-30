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

local function tower_clue()
    choose(-1);label("vow.research.token");label("price.comfort.name");label("do.vow_tower")
    prepare_floor(13)
    walk(1.85,2);walk(1.85,-2.65);walk(.9,-2.65);inspect(0,-4,"folio")
end

local function parish_bank(s)
    prepare_floor(GreatTower.foot)
    walk(0,16);walk_gate(true)
    prepare_settlement("parish")
    local bank=Overland.poi(s,"specimen")
    walk(ui.x,ui.z+4.5)
    walk(bank.x+1.38,ui.z);walk(bank.x+1.38,bank.z+.8)
    return bank
end

local function flight_orders()
    choose(-3);label("loc.field_journal");label("loc.field_orders")
end

local function carpet_trial()
    local L,magic=Overland,FieldMagic
    if field_stage=="carpet_setup" then
        -- Set the approach and recipe once so the journey can measure flight and recovery.
        local s=Campaign.birth(493,"research","comfort",eng.save,GreatTower.version)
        L.enter(s);L.place(s,unpack(Ford.banks(s.world)[1]))
        assert(Campaign.act(s,"field_magic.copy","artifacts1")=="field_copied")
        assert(Campaign.act(s,"field_magic.copy","artifacts2")=="field_copied")
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local p=magic.state(s)
    local x,z=Ford.site(s.world)
    if field_stage=="carpet_launch" then
        choose(-3);label("loc.field_journal");label("field.school.artifacts");label("do.nextpage")
        label("field.effect.flying_carpet")
        local recipe=field_body(4)
        label("loc.spell")
        for _,row in ipairs(recipe) do choose_text(row[1]);choose_text(row[2]) end
        label("do.cast")
        assert(p.servant and p.servant.profile=="carpet")
        flight_orders();label("field.order.carry")
        assert(p.servant.logs==1)
        local bx,bz=L.position(s)
        label("field.order.mount")
        assert(ui.mode=="walk" and magic.height(s)>0 and magic.height(s)<.25)
        local wx,wz=L.position(s)
        assert(wx==bx and wz==bz)
        choose(-3)
        local height,seconds=magic.height(s),s.life.seconds
        for _=1,20 do tick() end
        assert(magic.height(s)==height and s.life.seconds==seconds)
        choose(-2)
        walk_overland(x,z)
        tick()
        wx,wz=L.position(s)
        assert(L.water(s.world,wx,wz) and magic.height(s)==1.5)
        assert(ui.flush())
        local receipt={x=wx,z=wz,yaw=ui.yaw,height=magic.height(s),wood=s.stock.wood}
        assert(eng.save.write("carpet_checkpoint",Codec.save(receipt)))
    else
        local receipt=assert(Codec.load(eng.save.read("carpet_checkpoint")))
        local wx,wz=L.position(s)
        assert(wx==receipt.x and wz==receipt.z and ui.yaw==receipt.yaw and magic.height(s)==receipt.height)
        assert(p.servant.riding and p.servant.logs==1 and s.stock.wood==receipt.wood)
        local time=s.life.seconds
        for _=1,75 do tick() end
        assert(s.life.seconds>time and magic.height(s)==receipt.height)
        local eastern=Ford.banks(s.world)[2]
        walk_overland(unpack(eastern));tick()
        wx,wz=L.position(s)
        assert(not L.water(s.world,wx,wz))
        flight_orders();label("field.order.return")
        assert(ui.mode=="walk" and magic.height(s)>1.25 and magic.height(s)<receipt.height)
        while magic.height(s)>0 do tick() end
        local lx,lz=L.position(s)
        assert(lx==wx and lz==wz and not p.servant.riding and p.servant.logs==0 and s.stock.wood==receipt.wood+1)

        flight_orders();label("field.order.mount")
        walk_overland(x,z);tick()
        wx,wz=L.position(s)
        flight_orders();label("field.touchdown")
        assert(ui.mode=="walk" and magic.height(s)>0)
        while magic.height(s)>0 do tick() end
        lx,lz=L.position(s)
        assert(lx==wx and lz==wz and Ford.immersed(s))
        walk_overland(unpack(eastern))
        for _=1,24 do tick() end
        assert(not Ford.immersed(s) and not s.life.dead and ui.flush())
    end
end

local function exercise()
    if field_stage and field_stage:sub(1,7)=="carpet_" then
        carpet_trial()
    elseif field_stage=="resume" then
        local s=assert(ui.run)
        assert(s.discoveries.field_fireball and FieldMagic.state(s).people.fox.health==68)
        sheet();field_body(4)
    else
        if field_tower then tower_clue()
        else
            for _,i in ipairs({-1,1,1}) do assert(ui.choose(i));tick() end
            label("do.vow")
            walk(.95,0);walk(1.92,-.35);at_bench();label("loc.folio")
        end
        local s=assert(ui.run)
        copy_fire()
        sheet();field_body(2)
        while ui.mode~="walk" do choose(-2) end
        local bank
        if field_tower then bank=parish_bank(s)
        else
            visit_glassmaker();choose(-2)
            local keeper=TowerArt.landmarks.custodian
            walk(.1,keeper.z+.8);walk(-.5,-40);walk(-.5,-56)
            bank=TowerArt.landmarks.specimen
            walk(bank.x,bank.z+.5)
        end
        inspect(bank.x,bank.z,"specimen");copy_fire();choose(-2)
        local x,z=FieldMagic.habitat(s)
        -- Give the stone target enough room to keep its claws off the mage.
        if not field_tower then walk(bank.x+0.45,bank.z+.6) end
        face(x,z)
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
