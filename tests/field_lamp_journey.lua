-- Read the lamplighter's own marks, then repeat them on two sides of the tower door.
local function open_lamp()
    choose(-3);label("loc.field_lamp")
    assert(ui.mode=="field_lamp")
end

local function read_marks()
    at_bench();label("loc.lamplighter");label("loc.lamp_card")
    local text=ui.view().body
    local marks={}
    for _,class in ipairs(World.classes) do
        local choices=class=="ingredient" and {"moonmica"} or Packs.components(ui.run,class)
        for _,id in ipairs(choices) do
            local pos=text:find(Words["class."..class].." · "..Words["part."..id],1,true)
            if pos then marks[#marks+1]={pos=pos,class=class,id=id} end
        end
    end
    table.sort(marks,function(a,b) return a.pos<b.pos end);assert(#marks==4)
    assert(eng.save.write("field_lamp_marks",Codec.save(marks)))
    choose(-2)
    return marks
end

local function cast(marks,expected,joules)
    local s=ui.run;local p=s.packs.lamplighter
    local before,bench_charge,mica,clock=p.charge,s.life.charge,s.stock.moonmica,s.life.seconds
    label("do.cast_lamp");assert(ui.view().body:find(Words.visible,1,true),ui.view().body)
    for _,mark in ipairs(marks) do label("class."..mark.class);label("part."..mark.id) end
    assert(clock==s.life.seconds)
    label("do.cast");assert(ui.notice==Words["msg."..expected],ui.notice)
    assert(s.life.seconds-clock==5 and mica-s.stock.moonmica==1)
    assert(before-p.charge==joules and s.life.charge==bench_charge and s.notes[#s.notes].origin=="field_lamp")
    choose(-2);assert(ui.mode=="field_lamp")
end

local function stage(name)
    assert(ui.flush())
    local s=ui.run
    local slot=s.rev%2==0 and "living_b" or "living_a"
    assert(eng.save.write("field_lamp_"..name,assert(eng.save.read(slot))))
end

local function exercise()
    local s=ui.run;local p=s.packs.lamplighter
    if field_lamp_leg=="stair" then
        local marks=read_marks()
        for i=1,3 do label("do.mica_tray") end
        local available=s.life.charge
        label("do.lamp_charge");assert(available-s.life.charge==360 and p.charge==360)
        label("do.lamp_carry");choose(-2);choose(-2)
        walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.stair_down")
        for i=1,12 do walk(Stair.point(i*Stair.turn/24)) end
        ui.look(0,ui.pitch+38);tick();stage("unlit")
        assert(s.stair and math.abs(Stair.floor(s.stair.angle)+4)<.06)
        open_lamp();assert(ui.view().body:find("360 / 360 J · 60.0 V",1,true))
        cast(marks,"lamp_flash",180)
        assert(ui.view().body:find("180 / 360 J · 42.4 V",1,true) and p.remaining==25)
        stage("lit")
    elseif field_lamp_leg=="yard" then
        assert(s.stair and p.carried and p.charge==180 and p.remaining==25)
        local marks=assert(Codec.load(eng.save.read("field_lamp_marks")))
        choose(-3)
        local journal=ui.view().body
        assert(journal:find(Words["loc.stair"],1,true) and journal:find("360 J → 180 J",1,true),journal)
        choose(-2)
        for i=13,24 do walk(Stair.point(math.min(Stair.turn-.1,i*Stair.turn/24))) end
        inspect(Stair.x,Stair.z+3.68,"lower_stair");label("do.stair_yard")
        assert(s.outside and not s.stair)
        ui.look(0,ui.pitch+38);tick();open_lamp()
        cast(marks,"lamp_flash",180);assert(p.charge==0 and p.remaining==25)
        label("do.lamp_watch");assert(ui.view().body:find("Light output 0 lm",1,true))
        cast(marks,"no_charge",0)
        local notes,readings={},{}
        for _,entry in ipairs(s.notes) do
            if entry.origin=="field_lamp" then
                notes[#notes+1]=entry.kind
                local row=entry.readings[1]
                readings[#readings+1]={place=row[2],cm=math.floor(row[3]*100+.5),sight=row[4],before_j=row[5],after_j=row[6]}
            end
        end
        assert(#notes==3)
        choose(-3);journal=ui.view().body
        assert(journal:find(Words["place."..s.world.village],1,true) and journal:find("0 J → 0 J",1,true),journal)
        local evidence={trials=notes,measurements=readings,cell_j=p.charge,stock=s.stock.moonmica,cast_seconds=5,
            lamp_grams=math.floor(Packs.by_id.lamplighter.carried_kg*1000+.5),readings_j={360,180,0}}
        assert(eng.save.write("field_lamp_outcome",Codec.json(evidence)))
    else
        assert(s.outside and p.charge==0 and p.carried)
        local time=s.life.seconds
        choose(-3)
        local pages=ui.view().body
        while not pages:find("360 J → 180 J",1,true) do
            label("do.nextpage");pages=pages.."\n"..ui.view().body
        end
        assert(pages:find("180 J → 0 J",1,true) and pages:find("0 J → 0 J",1,true),pages)
        assert(pages:find(Words["loc.stair"],1,true) and pages:find(Words["place."..s.world.village],1,true))
        assert(s.life.seconds==time)
    end
    game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The lantern has yet to reach the winter yard") end
