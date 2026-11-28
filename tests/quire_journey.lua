-- Bring a living research journal to the last observation before its first binding.
local function prepare()
    local s=ui.run
    walk(.95,-.25);walk(.45,-2.65);inspect(0,-3.75,"window")
    while #s.notes<32 do label("do.observe") end
    assert(#s.notes==32 and not s.life.dead and #(s.volumes or {})==0)
    choose(-2);assert(ui.flush());game.state.playtest_done=true
end
function playtest_frame(f) advance(prepare,f) end
function playtest_verify() assert(game.state.playtest_done,"The observation journal is not ready") end
