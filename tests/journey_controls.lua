-- Normal input used by repeatable field trials.
local ui=Interface
local frame,task
local function tick() coroutine.yield() end
local function choose(i)
    assert(ui.choose(i),tostring(i).." in "..ui.mode);tick()
    while ui.run.pending do tick() end
end
local function label(key)
    local wanted=assert(Words[key],key)
    for i,v in ipairs(ui.view().options) do if v==wanted then choose(i);return end end
    error("Missing "..key.." in "..ui.mode)
end
local function face(x,z) ui.look(ui.yaw-math.deg(math.atan2(ui.x-x,ui.z-z)),0) end
local function walk(x,z)
    local start=frame
    while (ui.x-x)^2+(ui.z-z)^2>.075^2 do
        assert(frame-start<850,"Blocked on the way to "..x..","..z);face(x,z);eng.input.inject("up",true);tick()
    end
    eng.input.inject("up",false)
end
local function inspect(x,z,expected)
    face(x,z);choose(-1);assert(ui.mode==expected,"Expected "..expected..", opened "..ui.mode)
end
local function advance(exercise,f)
    frame=f
    if not task then task=coroutine.create(exercise) end
    local ok,err=coroutine.resume(task);assert(ok,err)
end
