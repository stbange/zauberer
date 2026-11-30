-- SPDX-License-Identifier: MIT
local L=Overland
local x,z=-27010.875952736274,-114683.748739530638
local day=595

local function exercise()
    if water_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,GreatTower.version)
        L.enter(s);L.place(s,x,z)
        s.life.seconds=(day-s.world.orbit.epoch)*86400-2
        s.civil.day=math.floor(s.life.seconds/86400)
        s.life.coat=true;s.field.coat=true
        tick()
        Atlas.advance(s,0);Civilization.advance(s)
        tick()
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local wx,wz=L.position(s)
    assert(math.abs(wx-x)<.00001 and math.abs(wz-z)<.00001)
    if water_phase=="rise" then
        assert(not L.wet(s,x,z))
        choose(-8)
        assert(ui.view().body:find("daily precipitation",1,true))
        label("loc.land_routes");label("do.land_drop")
        assert(L.water_day(s)==day and L.wet(s,x,z) and s.land.flooded and s.land.swimming)
        assert(ui.x==s.x and ui.z==s.z and ui.flush())
    else
        assert(s.land.flooded and s.land.swimming and not s.life.dead)
        assert(ui.view().notice==Words["msg.region_flooded"])
        walk_overland(x+4,z+1.4)
        assert(not s.land.flooded and not s.land.swimming and not L.wet(s,L.position(s)))
        assert(ui.flush())
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The flood journey did not finish") end
