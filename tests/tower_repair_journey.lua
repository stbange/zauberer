-- SPDX-License-Identifier: MIT
local T=GreatTower

local function route(i)
    choose(-8);label("loc.tower_index");label("floor."..T.floors[i][1])
    assert(ui.mode=="walk" and ui.run.tower.floor==i)
end

local function exercise()
    if repair_phase=="hire" then
        choose(-1);label("vow.research.token");label("price.comfort.name");label("do.vow_tower")
        local s=ui.run
        route(T.forge)
        walk(2.7,2);inspect(4,2,"fabricate")
        label("loc.inscribe");label("part."..Workshop.law(s,"drive").sign);label("do.build_drive")
        assert(s.works.part=="drive" and s.works.linkage,ui.notice)
        while ui.mode~="walk" do choose(-2) end
        walk(1.68,-1.15);inspect(3.04,-1.3,"workshop");label("loc.tools");label("do.linkage")
        assert(not s.works.linkage,ui.notice)
        while ui.mode~="walk" do choose(-2) end
        route(T.foot)
        walk(0,-2.6);inspect(0,-4,"petition")
        local before=s.stock.binder
        label("do.tower_hire_fitter");label("do.tower_order_repair")
        local house=s.tower.household
        assert(house.fitter.wage==7 and house.repair.stage=="ordered" and s.stock.binder==before-1,ui.notice)
    else
        local s=assert(ui.run)
        local house=s.tower.household
        local job=assert(house.repair)
        assert(job.stage=="ordered" and job.filler==1 and not s.works.linkage)
        local binder=s.stock.binder
        route(T.forge)
        walk(0,-2.65);inspect(0,-4,"fitter_book")
        for _=1,20 do
            if job.stage=="complete" then break end
            label("do.wait")
        end
        assert(job.stage=="complete" and s.works.linkage and s.stock.binder==binder and house.repairs==1,ui.view().body)
        assert(ui.view().body:find(Words["tower.fitter_job.complete"],1,true))
        local note=s.notes[#s.notes]
        assert(note.kind=="tower_fitter_receipt" and note.value=="drive")
        assert(eng.save.write("forge_repair",Codec.json({wages=house.wages,count=house.repairs,person=house.fitter.name,
            cycles=job.cycles,part=job.part,elapsed=math.ceil(job.closed-job.prepare)})))
    end
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The forge repair journey is incomplete") end
