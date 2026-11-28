-- SPDX-License-Identifier: MIT
-- Walk from the bench to the aisle, winter yard or middle of the spiral.
local function exercise()
    if stride_stage~="read" then
        while ui.mode~="walk" do choose(-2) end
        walk(.95,0);walk(.95,2.55)
        if stride_stage=="yard" then
            inspect(0,3.78,"door");label("do.depart");walk(-6.6,5.9);walk(-6.6,4.6)
        elseif stride_stage=="stair" then
            inspect(0,3.78,"door");label("do.stair_down")
            for i=1,6 do walk(Stair.point(i*Stair.turn/24)) end
        end
        ui.look(ui.yaw,ui.pitch);tick()
        choose(-3);label("do.save")
    end
    local s=assert(ui.run)
    assert(eng.save.write("stride_pose",Codec.json({x=s.x,z=s.z,y=Practice.floor_height(s,s.x,s.z),yaw=s.yaw,seconds=s.life.seconds,rev=s.rev})))
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done) end
