-- SPDX-License-Identifier: MIT
-- Wait at the actual quarry and witness a rival bind a carrier.
local function exercise()
    choose(-1);label("vow.research.token");label("price.comfort.name");label("do.vow_tower")
    choose(-8);label("loc.tower_index");label("floor.entrance")
    walk(0,16);inspect(0,17,"tower_gate");label("do.depart")
    local s=ui.run
    local job=s.civil.rival
    local bank=Overland.poi(s,"specimen")
    walk(bank.x+1.38,ui.z);walk(bank.x+1.38,bank.z+.8)
    inspect(bank.x,bank.z,"specimen")
    local departure=false
    for _=1,60 do
        if job.stage=="bound" then break end
        label("do.history_watch_quarry")
        if job.stage=="journey" then
            local x,z=Civilization.rival_pose(s)
            departure=x~=nil and z~=nil
        end
    end
    assert(departure and job.stage=="bound" and job.cargo==1 and job.energy<2400)
    label("do.history_rival")
    local witness=assert(s.civil.witnesses.fox,ui.notice)
    assert(witness.working=="animate_a_stone_fox" and witness.cargo==1)
    label("do.history_rival");assert(ui.notice==Words["msg.history_already"])
    for _=1,12 do
        if job.stage=="rest" then break end
        label("do.history_watch_quarry")
    end
    assert(job.delivered==1 and job.cargo==0)
    local result={mage=witness.mage,seconds=math.floor(witness.seconds+.5),work=witness.working,
        cargo=job.delivered,energy=job.energy}
    assert(eng.save.write("quarry_witness",Codec.json(result)))
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The quarry witness is incomplete") end
