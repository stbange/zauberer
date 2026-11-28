-- Normal input used by repeatable field trials.
local ui=Interface
local frame,task
local function tick() coroutine.yield() end
local function choose(i)
    assert(ui.choose(i),tostring(i).." in "..ui.mode);tick()
    while ui.run and ui.run.pending do tick() end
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

local function at_bench()
    while ui.mode~="bench" and ui.mode~="walk" do choose(-2) end
    if ui.mode=="walk" then inspect(3.04,-1.3,"bench") end
end
local function visit_glassmaker()
    while ui.mode~="walk" do choose(-2) end
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    local k=TowerArt.landmarks.custodian
    walk(.1,k.z+.8);walk(k.x,k.z+.8);inspect(k.x,k.z,"custodian")
end

local function return_from_glassmaker()
    while ui.mode~="walk" do choose(-2) end
    local k=TowerArt.landmarks.custodian
    walk(.1,k.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
    inspect(0,5.9,"entrance");choose(1)
end

local function read_sheet(key)
    at_bench();label(key)
    local paper=ui.view().body
    local options={word=World.words,gesture=World.gestures,focus=World.patterns,ingredient=World.materials}
    local found={}
    for class,values in pairs(options) do
        for _,id in ipairs(values) do
            local pos=paper:find(Words["class."..class].." · "..Words["part."..id],1,true)
            if pos then found[#found+1]={pos=pos,class=class,id=id} end
        end
    end
    table.sort(found,function(a,b)return a.pos<b.pos end);assert(#found==2,paper)
    return found
end
