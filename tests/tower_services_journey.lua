-- SPDX-License-Identifier: MIT
local T=GreatTower

local function route(i)
    choose(-8);label("loc.tower_index");label("floor."..T.floors[i][1])
    assert(ui.mode=="walk" and ui.run.tower.floor==i)
end

local function exercise()
    local s=assert(ui.run)
    local water=s.tower.waterworks
    local still=water.still
    if services_phase=="close" then
        route(2)
        walk(0,-2.58);inspect(0,-4,"well_hoist")
        label("do.hoist_fill")
        for _=1,4 do label("do.hoist_haul") end
        choose(-2);route(T.kitchen)
        walk(0,-2.58);inspect(0,-4,"well_hoist");label("do.hoist_empty");choose(-2)
        route(T.stillhouse)
        walk(-2.1,1.5);walk(-2.3,-2.8);walk(-2.95,-3.16);inspect(-4,-4,"wash_bench")
        label("do.tower_still_drain");label("do.tower_still_pump");label("do.tower_still_valve")
        assert(still.pipe and still.pipe.kg==.5 and not still.pipe.eta and still.pipe.remaining==42)
        assert(still.raised==.5 and still.kg==0 and water.kitchen==.5 and water.bath==0)
        label("do.wait");assert(still.pipe.remaining==42)
    else
        assert(still.pipe and still.pipe.remaining==42 and not still.open)
        inspect(-4,-4,"wash_bench")
        label("do.tower_still_valve");label("do.wait")
        assert(not still.pipe and still.kg==.5 and water.kitchen==.5 and water.bath==0)
        label("do.tower_still_draw");assert(still.used==.25 and s.lab.coolant.mass==.25)
        choose(-2);walk(-1.75,-2.38);walk(-1.75,-.69);inspect(-3.2,-.7,"lab_fire")
        label("do.wood");label("do.light")
        local flue=s.tower.furnace.flue
        local vented,spilled=flue.vented,flue.spilled
        label("do.tower_flue");label("do.wait")
        assert(flue.air>0 and flue.spilled-spilled>flue.vented-vented)
        local hazy=flue.air
        label("do.tower_flue");label("do.wait")
        assert(flue.air<hazy and s.tower.bedfire.flue.vented==0)
        choose(-2);route(#T.floors)
        walk(-2.7,2.45);walk(-4,2.23);inspect(-4,3.7,"roof_flues")
        assert(ui.view().body:find(Words["floor.stillhouse"],1,true))
        assert(eng.save.write("tower_services",Codec.json({kg=still.kg,raised=still.raised,used=still.used,
            work=math.floor(still.work*100+.5),waste=still.waste,vented=math.floor(flue.vented*100+.5)})))
    end
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The tower services journey is incomplete") end
