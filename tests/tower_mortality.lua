-- SPDX-License-Identifier: MIT
-- Death persists across launches. A new vow creates another world.
local function first_vow()
    choose(-1);label("vow.research.token");label("price.comfort.name");label("do.vow_tower")
end

local function exercise()
    if mortality_leg=="die" then
        first_vow()
        local s=ui.run
        walk(1.14,2.35);inspect(2.45,2.3,"bed")
        for _=1,4 do
            if s.life.dead then break end
            label("do.sleep")
        end
        assert(s.life.dead and ui.mode=="death")
        assert(eng.save.read("ended_"..s.id)=="ended")
    else
        local previous=assert(ui.run)
        assert(previous.life.dead and ui.mode=="death")
        local dead=previous.world.seed
        label("do.rebegin");assert(not ui.run and ui.mode=="walk")
        first_vow()
        local s=ui.run
        assert(s.id~=previous.id and s.world.seed~=dead and not s.life.dead)
        assert(s.world.landscape and s.tower.floor==GreatTower.bedroom)
        assert(eng.save.read("ended_"..previous.id)=="ended")
        assert(eng.save.write("tower_mortality",Codec.json({ended=dead,fresh=s.world.seed})))
    end
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The campaign transition was incomplete") end
