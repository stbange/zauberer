-- Normal player inputs in an unpacked native or WebAssembly game.
local ui=Interface
local task,frame
local function tick() coroutine.yield() end
local function choose(i)
    assert(ui.choose(i),i.." in "..ui.mode);tick()
    while ui.run and ui.run.pending do tick() end
end
local function label(key)
    local text=assert(Words[key],key)
    for i,option in ipairs(ui.view().options) do if option==text then choose(i);return end end
    error("Missing "..text.." in "..ui.mode)
end
local function face(x,z) ui.look(ui.yaw-math.deg(math.atan2(ui.x-x,ui.z-z)),0) end
local function walk(x,z)
    local start=frame
    while (ui.x-x)^2+(ui.z-z)^2>.075^2 do
        assert(frame-start<900,"Path blocked");face(x,z);eng.input.inject("up",true);tick()
    end
    eng.input.inject("up",false)
end
local function at_bench()
    face(3.04,-1.3);choose(-1);assert(ui.mode=="bench")
end
local function reading()
    local page=ui.view().body
    local lm=assert(tonumber(page:match("Light output (%d+) lm")),page)
    local lx=assert(tonumber(page:match("contribution ([%d%.]+) lx")),page)
    return lm,lx
end
local function record(data)
    assert(eng.save.write("lamp_result",Codec.json(data)))
    game.state.playtest_done=true
end
local function fresh()
    choose(-1);choose(1);choose(1);label("do.vow")
    walk(-1.25,2);walk(-1.3,-.1);walk(1.95,-.15);at_bench()
    label("loc.folio");label("loc.lamp_card")
    local slip=ui.view().body
    assert(tonumber(slip:match("short light of (%d+) lumens"))==expected_flash,slip)
    local known={word=World.words,gesture=World.gestures,focus=World.patterns,ingredient={"moonmica"}}
    local steps={}
    for class,values in pairs(known) do for _,v in ipairs(values) do
        local pos=slip:find(Words["class."..class].." · "..Words["part."..v],1,true)
        if pos then steps[#steps+1]={pos=pos,class=class,value=v} end
    end end
    table.sort(steps,function(a,b)return a.pos<b.pos end);assert(#steps==4)
    choose(-2);assert(ui.mode=="folio");choose(-2);at_bench()
    label("loc.lamplighter");for i=1,3 do label("do.mica_tray") end
    label("do.lamp_shutter")
    local function cast()
        label("do.cast_lamp");local clock=ui.run.life.seconds
        for _,item in ipairs(steps) do label("class."..item.class);label("part."..item.value) end
        assert(ui.run.life.seconds==clock);label("do.cast")
    end
    cast();assert(ui.notice==Words["msg.sight"],ui.notice);choose(-2);assert(ui.mode=="lamplighter")
    label("do.lamp_shutter");cast();assert(ui.notice==Words["msg.lamp_flash"],ui.notice);choose(-2)
    local lumens,one=reading();assert(lumens==expected_flash)
    label("do.lamp_meter");local _,two=reading();assert(math.abs(one-4*two)<.035)
    label("do.mica_seat");label("loc.lamp_marks")
    for _,g in ipairs(World.glyphs) do
        if slip:find("index against "..Words["part."..g],1,true) then label("part."..g);break end
    end
    choose(-2)
    local art=slip:find("treatment was "..Words["discipline.rune"],1,true) and "rune" or "enchant"
    label(art=="rune" and "do.lamp_enchant" or "do.lamp_rune");assert(ui.notice==Words["msg.no_impression"])
    label(art=="rune" and "do.lamp_rune" or "do.lamp_enchant");assert(ui.notice==Words["msg.lamp_reading"])
    local steady=reading();assert(steady==96)
    label("do.lamp_carry");assert(ui.run.packs.lamplighter.carried)
    choose(-3);label("do.save")
    record({flash=lumens,reading=steady,lux_at_one=one,lux_at_two=two,art=art,id=ui.run.id})
end
local function resume()
    assert(ui.run and ui.run.discoveries.lamp_reading and ui.run.packs.lamplighter.carried)
    at_bench()
    if lamp_stage=="absent" then
        for _,option in ipairs(ui.view().options) do assert(option~=Words["loc.lamplighter"]) end
        label("loc.folio");assert(ui.view().body:find(Words["folio.body"],1,true))
        choose(-3);label("do.save")
        record({id=ui.run.id,dormant=true})
    else
        label("loc.lamplighter");local lm=reading();assert(lm==96)
        label("loc.lamp_card");local flash=assert(tonumber(ui.view().body:match("short light of (%d+) lumens")))
        assert(flash==expected_flash);choose(-2);assert(ui.mode=="lamplighter")
        record({id=ui.run.id,reading=lm,flash=flash})
    end
end
function playtest_frame(f)
    frame=f
    if not task then task=coroutine.create(lamp_stage=="fresh" and fresh or resume) end
    local ok,err=coroutine.resume(task);assert(ok,err)
end
function playtest_verify()assert(game.state.playtest_done,"Unfinished lamp trial") end
