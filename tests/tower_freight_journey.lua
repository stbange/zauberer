-- SPDX-License-Identifier: MIT
-- Load a real breakfast, leave it behind a closed bar and resume after reload.
local T=GreatTower

local function floor(i)
    prepare_floor(i)
    assert(ui.run.tower.floor==i and ui.mode=="walk")
end

local function transfer()
    walk(0,-2.78);walk(7.17,-2.78);inspect(8.56,-2.78,"freight")
end

local function staffed()
    choose(-1);label("vow.research.token");label("price.comfort.name");label("do.vow_tower")
    local s=ui.run
    floor(T.foot)
    walk(0,-2.6);inspect(0,-4,"petition")
    local house=s.tower.household
    local purse=house.purse
    label("do.tower_hire_cook");label("do.tower_order_breakfast")
    assert(house.purse==purse-5 and house.job.stage=="ordered")
    choose(-2);floor(10);transfer();label("do.tower_freight")
    for _=1,45 do
        if s.tower.delivery and s.tower.delivery.blocked then break end
        label("do.wait")
    end
    assert(house.wages==5 and house.job.stage=="freight")
    local tray=s.tower.delivery
    assert(tray.id==house.job.tray and tray.stop=="bar" and s.stock.grain==2)
    label("do.tower_freight");choose(-2);floor(17)
    walk(0,-2.8);walk(3.2,-2.8);inspect(4,-4,"breakfast_shelf")
    for _=1,3 do if not s.tower.breakfast then label("do.wait") end end
    assert(house.job.stage=="received" and house.trays==1 and s.tower.breakfast.id==tray.id)
    label("do.tower_eat_tray")
    assert(s.life.meal and not s.tower.breakfast)
    assert(eng.save.write("staffed_breakfast",Codec.json({id=tray.id,wages=house.wages,grain=s.stock.grain,
        received=house.trays,amount=s.tower.freight.trips})))
end

local function exercise()
    if freight_phase=="staff" then
        staffed()
    elseif freight_phase=="out" then
        choose(-1);label("vow.research.token");label("price.comfort.name");label("do.vow_tower")
        floor(10);transfer();label("do.tower_freight");choose(-2)
        floor(T.kitchen)
        walk(-1.8,-.66);inspect(-3.2,-.7,"hearth");label("do.wood");label("do.light");choose(-2)
        walk(-.9,2.20);inspect(-2.6,2.25,"pantry");label("do.grain");label("do.wait");label("do.wait")
        assert(ui.run.life.cooked);choose(-2)
        walk(1.22,2.4);inspect(2.4,2.4,"kitchen_table");label("do.tower_load_tray")
        floor(10);transfer();label("do.wait");choose(-2)
        local tray=ui.run.tower.delivery
        assert(tray and tray.id==1 and tray.shelf=="solar" and tray.blocked and tray.stop=="bar",ui.notice)
        assert(TowerHouse.cage_height(ui.run,"solar")==T.base(10))
        assert(perform_field_working("porters_return_bell").value==tray.id)
        assert(ui.run.tower.experiments.return_bell.parcel==tray.id)
    else
        local s=assert(ui.run)
        local tray=assert(s.tower.delivery)
        local spell=s.tower.experiments
        assert(tray.blocked and tray.stop=="bar" and tray.id==1 and not s.tower.breakfast)
        assert(spell.return_bell.parcel==tray.id and not spell.bell_receipt)
        inspect(8.56,-2.78,"freight");label("do.tower_freight")
        assert(not tray.blocked and tray.paid=="solar")
        label("do.wait")
        local midway=TowerHouse.cage_height(s,"solar")
        assert(midway>T.base(10) and midway<T.base(17))
        assert(not spell.bell_receipt)
        choose(-2);floor(17)
        walk(0,-2.8);walk(3.2,-2.8);inspect(4,-4,"breakfast_shelf")
        if not s.tower.breakfast then label("do.wait") end
        assert(s.tower.breakfast.id==tray.id and not s.tower.delivery)
        local tag=spell.bell_receipt
        assert(tag.parcel==tray.id and tag.grams==120 and not spell.return_bell and spell.bell_rung==tray.id)
        assert(ui.view().body:find(string.format(Words["tower.bell_receipt"],tray.id,120,(tag.delivered-tag.tied)/60),1,true))
        label("do.tower_eat_tray");assert(not s.tower.breakfast and s.life.meal)
        label("do.tower_eat_tray");assert(ui.notice==Words["msg.tower_tray_empty"])
        local rig=s.tower.freight
        local result={id=tray.id,trips=rig.trips,worked=math.floor(rig.worked_j+.5),height=T.base(17)+104,bell=tag.parcel}
        assert(eng.save.write("tower_freight",Codec.json(result)))
    end
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The covered breakfast journey is incomplete") end
