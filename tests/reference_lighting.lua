-- Prepare the three light states with normal movement, fuel and clock controls.
local function hearth()
    walk(-1.42,-.57);inspect(-3.2,-.7,"hearth")
end
local function bed()
    walk(.95,-.2);walk(.95,2.53);inspect(2.45,2.3,"bed")
end
local function exercise()
    local s,b=ui.run,ui.run.life
    if light_stage=="daylight" then
        walk(.95,-.2);hearth();label("do.wood")
        if not b.lit then label("do.light") end
        if b.draft then label("do.draft") end
        choose(-2);bed()
        while Sky.read(s.world,b.seconds).hour<12 do label("do.wait");assert(not b.dead) end
    elseif light_stage=="firelit" then
        walk(.95,-.25);walk(.45,-2.65);inspect(0,-3.75,"window")
        if not b.shutters then label("do.shutters") end
        choose(-2);bed();label("do.dusk");assert(not b.dead)
        choose(-2);walk(.95,-.2);hearth()
        if not b.draft then label("do.draft") end
        label("do.wood");if not b.lit then label("do.light") end;assert(b.lit)
    else
        inspect(-3.2,-.7,"hearth")
        for i=1,80 do if not b.lit then break end;label("do.wait") end
        assert(not b.lit and b.fuel<.00001 and not b.dead)
    end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Unfinished lighting preparation") end
