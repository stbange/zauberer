-- SPDX-License-Identifier: MIT
local L,M=Overland,Millrace

local function exercise()
    if flow_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,GreatTower.version)
        local mark=M.points(s.world)[1]
        local side=mark[2]>L.river_x(s.world,mark[3]) and 1 or -1
        L.enter(s);L.place(s,mark[2]+side,mark[3]+.2)
        s.life.seconds=12600;s.life.coat=true;s.field.coat=true
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local points=M.points(s.world)
    local function examine(point)
        inspect(point[2]-s.land.cx*L.chunk,point[3]-s.land.cz*L.chunk,point[1])
    end
    local source,meadow,job=M.read(s)
    if flow_phase=="first" then
        assert(source==6000 and meadow==0 and job==0)
        assert(perform_field_working("mercy_of_the_millrace").value==2000)
        examine(points[1]);label("do.wait")
        local half_from,half_to=M.read(s)
        assert(half_from==5000 and half_to==1000 and ui.flush())
    else
        assert(source==5000 and meadow==1000 and job==300)
        examine(points[1]);label("do.wait");choose(-2)
        local side=points[1][2]>L.river_x(s.world,points[1][3]) and 1 or -1
        for i=2,3 do
            local point=points[i]
            walk_overland(point[2]+side*1.57,point[3])
            examine(point)
            local text=ui.view().body
            assert(text:find(i==2 and "4.000" or "2.000",1,true),text)
            choose(-2)
        end
        local left,filled,remaining,diverted=M.read(s)
        assert(left+filled==6000 and remaining==0 and diverted==2000 and ui.flush())
        assert(eng.save.write("millrace_witness",Codec.json({upstream=left,meadow=filled,diverted=diverted})))
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The millrace trial did not finish") end
