-- Run using the same movement, look and choice inputs as the game client.
-- Only assertions and instrument readings inspect state.
local ui=Interface
local task,frame,stage
local function step() coroutine.yield() end
local function choice(index)
    assert(ui.choose(index), stage.." invalid choice "..index.." in "..ui.mode)
    step()
end
local function face(x,z)
    local target=math.deg(math.atan2(ui.x-x,ui.z-z))
    ui.look(ui.yaw-target,0)
end
local function walk(x,z)
    local start=frame
    while (ui.x-x)^2+(ui.z-z)^2>.075^2 do
        assert(frame-start<900,stage.." blocked at "..ui.x..","..ui.z.." toward "..x..","..z)
        face(x,z); eng.input.inject("up",true); step()
    end
    eng.input.inject("up",false)
end
local function inspect(x,z,expected)
    face(x,z); choice(-1); assert(ui.mode==expected,stage.." expected "..expected.." at "..ui.x..","..ui.z..", got "..ui.mode)
end
local function adjacent(x,z) walk(x,z) end

local alternatives={word=World.words,gesture=World.gestures,focus=World.patterns,ingredient=World.materials}
local function read_pair(page)
    local entries={}
    for class,known in pairs(alternatives) do
        for i,v in ipairs(known) do
            local p=page:find(Words["part."..v],1,true)
            if p then entries[#entries+1]={p=p,class=class,index=i} end
        end
    end
    table.sort(entries,function(a,b)return a.p<b.p end)
    assert(#entries==2,stage.." did not find two components on the page")
    return entries
end
local function component(entry)
    for i,class in ipairs(World.classes) do if class==entry.class then choice(i);break end end
    choice(entry.index)
end
local function back() choice(-2) end
local function journey()
    stage="keepsake"
    assert(not ui.run and ui.mode=="walk")
    choice(-1);choice(1);choice(1);choice(1)
    local s=assert(ui.run);assert(s.world and s.life.room<4 and not s.life.lit)
    stage="hearth"
    adjacent(-1.25,2);adjacent(-1.4,-.58);inspect(-3.2,-.7,"hearth")
    choice(2);assert(ui.notice==Words["msg.need_wood"]);choice(1);choice(2);back()
    stage="breakfast"
    adjacent(-1.65,1.98);inspect(-2.6,2.25,"pantry")
    choice(1);choice(3);choice(4);choice(4);choice(5);choice(6)
    assert(s.life.meal and s.life.room>1 and s.life.lit);back()
    stage="book and plate"
    adjacent(-1.3,-.1);adjacent(1.95,-.15);inspect(3.04,-1.3,"bench")
    choice(5);local first=read_pair(ui.snapshot());back()
    inspect(3.04,-1.3,"bench");choice(4);local last=read_pair(ui.snapshot());back()
    choice(1);local elapsed=s.life.seconds
    component(first[2]);component(first[1]);component(last[1]);component(last[2])
    assert(s.life.seconds==elapsed);choice(1);assert(not s.discoveries.cast)
    component(first[1]);component(first[2]);component(last[1]);component(last[2]);choice(1)
    assert(s.discoveries.cast and Life.temperature(s.kettle)>20.5)
    back();back()
    stage="walk to village"
    adjacent(.95,0);adjacent(.95,2.65);inspect(0,3.78,"door");choice(1)
    local m=TowerArt.landmarks
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    walk(.1,m.custodian.z+.8);walk(m.custodian.x,m.custodian.z+.8)
    inspect(m.custodian.x,m.custodian.z,"custodian");choice(1);assert(s.tools.condenser);choice(2)
    local register=ui.snapshot()
    local l=s.world.laws[2]
    assert(register:find(Words["part."..l.order[1]],1,true));back();choice(3);back()
    stage="specimen and return"
    walk(.1,m.custodian.z+.8);walk(-.5,-40);walk(-.5,-56);walk(m.specimen.x,m.specimen.z)
    inspect(m.specimen.x,m.specimen.z,"specimen");choice(1);assert(s.last_harvest==1);back()
    walk(-.5,-56);walk(-.5,-40);walk(.1,m.custodian.z+.8);walk(.1,-24.4)
    walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
    inspect(m.entrance.x,m.entrance.z,"entrance");choice(1);assert(not s.outside)
    stage="still and receivers"
    walk(-1.3,2.7);walk(-1.4,-.58);inspect(-3.2,-.7,"hearth");choice(1);choice(2);back()
    walk(1.92,-.35);inspect(3.04,-1.3,"bench");choice(2);choice(3)
    for _,material in ipairs(l.order) do
        choice(1)
        for i,v in ipairs(World.materials) do if material==v then choice(i*2);break end end
    end
    choice(2);choice(4);choice(5);choice(4);choice(5+l.fraction)
    for _=1,l.turns do choice(8) end
    choice(9);assert(s.discoveries.alchemy,stage.." "..ui.notice);back();choice(8)
    assert(s.tools.anchor and s.life.meal and not s.life.dead)
    choice(-3);assert(ui.mode=="journal" and #s.notes>=3)
    game.state.playtest_done=true
end

function playtest_frame(f)
    frame=f
    if not task then task=coroutine.create(journey) end
    local ok,err=coroutine.resume(task)
    assert(ok,stage and stage..": "..tostring(err) or tostring(err))
end
function playtest_verify()
    assert(game.state.playtest_done,"Unfinished journey at "..tostring(stage).." after "..tostring(frame).." frames")
end
