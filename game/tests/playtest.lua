-- Run using the same movement, look and choice inputs as the game client.
-- Only assertions and instrument readings inspect state.
local ui=Interface
local task,frame,stage
local function step() coroutine.yield() end
local function choice(index)
    assert(ui.choose(index), stage.." invalid choice "..index.." in "..ui.mode)
    step()
    while ui.run and ui.run.pending do step() end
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
local function labelled(key)
    local label=assert(Words[key],key)
    for i,v in ipairs(ui.view().options) do if v==label then choice(i);return end end
    error(stage.." missing visible choice "..label.." in "..ui.mode)
end

local function compare_batches(s)
    stage="compare controlled distillations"
    local proper=s.batch.yield
    back()
    if s.stock.binder<2 then
        local m=TowerArt.landmarks
        walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");labelled("loc.satchel");labelled("do.coat");back()
        inspect(0,3.78,"door");labelled("do.depart")
        walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
        walk(.1,m.custodian.z+.8);walk(-.5,-40);walk(-.5,-56);walk(m.specimen.x,m.specimen.z)
        inspect(m.specimen.x,m.specimen.z,"specimen");labelled("do.gather");back()
        walk(-.5,-56);walk(-.5,-40);walk(.1,m.custodian.z+.8);walk(.1,-24.4)
        walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
        inspect(m.entrance.x,m.entrance.z,"entrance");choice(1);walk(-1.3,2.7)
    end
    walk(-1.35,-.25);inspect(-3.2,-.7,"hearth");labelled("do.wood");labelled("do.wood");labelled("do.light");back()
    walk(1.92,-.35);inspect(3.04,-1.3,"bench")
    labelled("loc.workshop");labelled("loc.tools");labelled("do.wheel");labelled("do.wheel");back();back()
    labelled("loc.alchemy")
    local law=s.world.laws[2]
    for trial=1,2 do
        labelled("do.clean");labelled("loc.thermal");labelled("do.ice_jacket");back()
        for i=1,2 do
            local material=law.order[trial==2 and 3-i or i]
            choice(1)
            for j,v in ipairs(World.materials) do if material==v then choice(j*2-(trial==1 and 1 or 0));break end end
        end
        choice(2);choice(4);choice(5);choice(4);choice(5+law.fraction)
        for i=1,law.turns do choice(8) end
        labelled("loc.thermal");labelled("do.heat_measure");assert(s.batch.stage==3 and s.batch.target_yield,ui.notice)
        back();choice(9);assert(ui.notice==Words["msg.clouded"] and s.batch.yield<proper,ui.notice)
        if trial==1 then assert(s.batch.grade==0) else assert(s.batch.order[1]~=law.order[1]) end
    end
    choice(-3);labelled("loc.compare");local page=ui.view().body
    assert(page:find(Words["loc.alchemy"],1,true) and page:find("kJ",1,true))
    back();back();inspect(3.04,-1.3,"bench")
end

local function perform_circle(s,manuscript)
    stage="read the ritual tracing"
    local pins={}
    for _,glyph in ipairs(World.glyphs) do
        for _,arrow in ipairs({"in","out"}) do
            local writing=Words["part."..glyph].." · "..Words["slate."..arrow]
            local position=manuscript:find(writing,1,true)
            if position then pins[#pins+1]={position=position,glyph=glyph,arrow=arrow} end
        end
    end
    table.sort(pins,function(a,b)return a.position<b.position end)
    local radius=tonumber(manuscript:match("(%d+) mm from the centre"))
    assert(#pins==3 and radius,"The glassmaker's tracing lacks a dimension or direction")
    labelled("loc.circle")
    -- Leave the second socket wrong behind a break in the first strip.
    for i,pin in ipairs(pins) do choice(i);labelled("part."..(i==2 and pins[1].glyph or pin.glyph)) end
    for i=1,4 do
        local required=string.format(Words["slate.compass"],Words["bearing."..i])
        if manuscript:find(required,1,true) then
            while not ui.view().options[4]:find(Words["bearing."..i],1,true) do choice(4) end
        end
    end
    labelled("loc.slate")
    if manuscript:find(Words["slate.ccw"],1,true) then labelled("do.slate_mirror") end
    for i,pin in ipairs(pins) do
        choice(i)
        if pin.arrow=="in" then labelled("do.slate_reverse") end
        if radius~=400 then labelled(radius<400 and "do.slate_inner" or "do.slate_outer") end
        if i==1 then labelled("do.slate_join") end
        back()
    end
    local function trial(result,marks,strips)
        local before,charge,chalk=s.life.seconds,s.life.charge,s.stock.chalk
        labelled("do.ritual")
        assert(ui.notice==Words["msg."..result],ui.notice)
        local note=Notebook.recent(s,1,eng.save)
        local reading=string.format(Words["slate.impression"],marks,strips)
        assert(note.kind==result and ui.view().body:find(reading,1,true))
        assert(Notebook.reading(note,function(k)return assert(Words[k],k) end):find(reading,1,true))
        if result=="ritual_ok" then
            assert(math.abs(s.life.seconds-before-1200)<.001 and s.stock.chalk==chalk-1 and s.life.charge==charge)
        else
            assert(math.abs(s.life.seconds-before-60)<.001 and s.stock.chalk==chalk and s.life.charge==charge-60)
        end
        if test_slate_export then
            local slot=s.rev%2==0 and "living_b" or "living_a"
            assert(eng.save.write("slate_"..result,assert(eng.save.read(slot))))
        end
    end
    back();trial("open_arc_1",1,0)
    labelled("loc.slate");choice(1);labelled("do.slate_join");back();back()
    trial("arc_2",1,1)
    choice(2);labelled("part."..pins[2].glyph)
    trial("ritual_ok",3,3)
    assert(s.discoveries.circle and s.life.ritual_seconds==s.world.laws[3].duration_s,ui.notice)
end

local function approach(id,menu)
    local p=RealmArt.points[id]
    walk(150,ui.z);walk(150,p.z);walk(p.x,p.z);inspect(p.x,p.z,menu)
end

local function return_to_bank(s)
    labelled("do.leave_realm");approach("entrance","r_entry");labelled("do.valley")
    stage="return to the bank";assert(s.field.kind=="valley" and not s.life.dead,stage)
end

local function escort(s)
    stage="escort through the return stairs"
    while s.field.level>0 do
        approach("entrance","r_entry")
        local previous=s.field.level
        labelled("do.ascend");assert(s.field.level==previous-1 and ui.mode=="walk")
    end
    approach("entrance","r_entry");return_to_bank(s)
end

local function expedition(s,axis)
    stage="crossing "..axis
    local m=TowerArt.landmarks
    inspect(m.specimen.x,m.specimen.z,"specimen");labelled("loc.routes")
    for i,v in ipairs(Atlas.axes) do if v==axis then choice(i);break end end
    assert(s.field.kind=="frontier",stage.." "..ui.notice)
    approach("record","r_record");labelled("do.inspect_sky");local field_page=ui.view().body;back()
    approach("threshold","r_gate")
    if axis=="heaven" then labelled("do.offer")
    elseif axis=="order" then
        labelled("loc.gate_signs")
        for _,sign in ipairs(World.glyphs) do if field_page:find(Words["part."..sign],1,true) then labelled("part."..sign);break end end
        for i=1,4 do if field_page:find(Words["bearing."..s.field.bearing],1,true) then break end;labelled("do.gate_turn") end
    elseif axis=="chaos" then
        for i=1,4 do if field_page:find(Words["bearing."..s.field.bearing],1,true) then break end;labelled("do.gate_turn") end
    elseif axis=="mundane" then labelled("do.hand_release") end
    labelled("do.enter_gate");assert(s.field.kind=="realm",axis.." gate: "..ui.notice)
    approach("record","r_record");labelled("do.inspect_sky");labelled("do.take_proof");back()
    assert(s.field.evidence[axis]);approach("threshold","r_gate")
    if axis=="hell" and s.world.vow=="rescue" then
        for i=1,3 do
            labelled("do.descend");assert(s.field.level==i and ui.mode=="walk",ui.notice)
            if i==2 then
                approach("threshold","r_gate");labelled("do.descend");assert(ui.notice==Words["msg.need_imprint"]);back()
                approach("record","r_record");local page=ui.view()
                for j,glyph in ipairs(World.glyphs) do
                    local mark=string.format(Words["passage.impression"],Words["part."..glyph])
                    if page.body:find(mark,1,true) then
                        choice(j%3+1);assert(ui.notice==Words["msg.wrong_imprint"])
                        choice(j);assert(s.field.imprint);break
                    end
                end
                back()
            end
            approach("threshold","r_gate")
        end
        labelled("loc.travellers");local pass=ui.view().body
        for i=1,4 do
            if pass:find(Words["kin."..i],1,true) then
                labelled("kin."..(i%4+1));assert(ui.notice==Words["msg.stranger"])
                labelled("kin."..i);break
            end
        end
        assert(s.field.companion);choice(-3);labelled("do.save");back()
        if test_rescue_leg=="lower" then game.state.playtest_done=true;step() end
        escort(s)
    else return_to_bank(s) end
end

local function follow_loan(s,m)
    stage="follow the rival's manuscript"
    labelled("loc.delegation")
    for hour=1,3 do labelled("do.watch") end
    back();labelled("loc.register")
    local trail=ui.view().body
    assert(trail:find(Words["rival."..s.manuscript.owner],1,true) and Archive.owner(s))
    if test_rival=="fee" then
        local binder=s.stock.binder;labelled("do.clerk_copy")
        assert(s.manuscript.fee==1 and s.stock.binder==binder-1);back()
    else
        assert(trail:find(Words["loc.bridge"],1,true),trail)
        back();back();walk(.1,m.custodian.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-16.5)
        inspect(m.bridge.x,m.bridge.z,"bridge");labelled("loc.shelf");labelled("do.rubbing")
        assert(s.manuscript.source=="bridge" and s.manuscript.fee==0)
        back();back()
        walk(-5,-20.3);walk(.1,-24.4);walk(.1,m.custodian.z+.8);walk(m.custodian.x,m.custodian.z+.8)
        inspect(m.custodian.x,m.custodian.z,"custodian")
    end
    assert(not Archive.owner(s) and s.manuscript.rubbing)
end

local function outward(s)
    stage="return to the village council"
    local m=TowerArt.landmarks
    back();walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");labelled("do.depart")
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    walk(.1,m.custodian.z+.8);walk(m.custodian.x,m.custodian.z+.8)
    inspect(m.custodian.x,m.custodian.z,"custodian");labelled("do.trade");labelled("loc.delegation");labelled("do.petition");back();back()
    walk(.1,m.custodian.z+.8);walk(-.5,-40);walk(-.5,-56);walk(m.specimen.x,m.specimen.z)
    inspect(m.specimen.x,m.specimen.z,"specimen");labelled("loc.satchel");labelled("do.coat")
    for i=1,4 do labelled("do.pack_water") end
    labelled("do.pack_food");labelled("do.pack_food");back()
    local routes={rescue={"hell"},research={"magic","chaos"},rule={"order","mundane"},defend={"heaven","hell"}}
    for _,axis in ipairs(routes[s.world.vow]) do expedition(s,axis) end
end

local function witness(s)
    local m=TowerArt.landmarks
    stage="vow evidence and witness"
    walk(-.5,-56);walk(-.5,-40);walk(.1,m.custodian.z+.8);walk(m.custodian.x,m.custodian.z+.8)
    inspect(m.custodian.x,m.custodian.z,"custodian");labelled("loc.delegation")
    if s.world.vow=="rule" then labelled("do.council");for i=1,3 do labelled("do.watch") end;labelled("do.council")
    elseif s.world.vow=="research" then labelled("do.until_prediction");labelled("do.reproduce")
    elseif s.world.vow=="defend" then labelled("do.ward");labelled("do.watch") end
    labelled("do.fulfil");assert(s.field.won and ui.mode=="victory",stage.." "..ui.notice);labelled("do.continue")
    -- Continue the victorious campaign in the original tower.
    walk(.1,m.custodian.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
    inspect(m.entrance.x,m.entrance.z,"entrance");choice(1);assert(not s.outside and s.field.won and not s.life.dead)
end

local function journey()
    if test_rescue_leg=="home" then
        stage="resume beside the freed traveller"
        local s=assert(ui.run)
        assert(s.world.vow=="rescue" and s.field.level==3 and s.field.depth==3 and s.field.imprint and s.field.companion)
        assert(ui.view().place==Words["passage.3"] and RealmArt.ground(ui.x,ui.z)<-18)
        escort(s);witness(s);game.state.playtest_done=true;return
    end
    local s=ui.run
    if test_morning_leg=="resume" then
        stage="resume the unfinished spell"
        assert(s and #s.spell==2 and not s.discoveries.cast and s.life.meal)
    else
        stage="keepsake"
        assert(not s and ui.mode=="walk")
        choice(-1)
        local vow_index=1
        for i,name in ipairs(World.vows) do if name==test_vow then vow_index=i end end
        choice(vow_index);choice(1);labelled("do.vow")
        s=assert(ui.run);assert(s.world and s.life.room<4 and not s.life.lit)
        if test_morning_leg then
            stage="look out above the new village"
            walk(.95,2);walk(.95,-.25);walk(.45,-2.65);inspect(0,-3.75,"window")
            assert(ui.view().title==Words["place."..s.world.village]);labelled("do.observe")
            local note=Notebook.recent(s,1,eng.save)
            assert(note.kind=="observation" and note.value==tostring(s.world.village))
            back();walk(.95,-.25);walk(.95,2)
        end
        stage="hearth"
        adjacent(-1.25,2);adjacent(-1.4,-.58);inspect(-3.2,-.7,"hearth")
        choice(2);assert(ui.notice==Words["msg.need_wood"]);choice(1);choice(2);back()
        stage="breakfast"
        adjacent(-1.65,1.98);inspect(-2.6,2.25,"pantry")
        choice(1);choice(3);choice(4);choice(4);choice(5);choice(6)
        assert(s.life.meal and s.life.room>1 and s.life.lit);back()
        adjacent(-1.3,-.1);adjacent(1.95,-.15)
    end
    stage="book and plate"
    inspect(3.04,-1.3,"bench")
    if test_stop_at_bench then
        choice(-3);labelled("do.save");game.state.playtest_done=true;return
    end
    choice(5);local first=read_pair(ui.snapshot());back()
    inspect(3.04,-1.3,"bench");choice(4);local last=read_pair(ui.snapshot());back()
    choice(1);local elapsed=s.life.seconds
    if test_morning_leg~="resume" then
        component(first[2]);component(first[1]);component(last[1]);component(last[2])
        assert(s.life.seconds==elapsed);choice(1);assert(not s.discoveries.cast)
        component(first[1]);component(first[2])
        if test_morning_leg then
            local note=Notebook.recent(s,1,eng.save);assert(note.kind=="miss_1" and #s.spell==2)
            assert(eng.save.write("morning_page",Codec.save({id=s.id,temperature=Life.temperature(s.kettle),
                second=s.life.seconds,charge=s.life.charge,first=s.spell,failed=note.value})))
            choice(-3);labelled("do.save");game.state.playtest_done=true;return
        end
    end
    component(last[1]);component(last[2]);choice(1)
    assert(s.discoveries.cast and Life.temperature(s.kettle)>20.5)
    if test_morning_leg=="resume" then
        local before=assert(Codec.load(eng.save.read("morning_page")))
        local note=Notebook.recent(s,1,eng.save);local failed=Notebook.recent(s,2,eng.save)
        assert(before.id==s.id and failed.value==before.failed and note.kind=="cast_ok")
        assert(before.first[1].value~=nil and before.first[2].value~=nil and s.life.seconds==before.second+5)
        local q=before.charge-s.life.charge
        assert(math.abs(Life.temperature(s.kettle)-before.temperature-q/(s.kettle.mass*4180))<.000001)
        assert(eng.save.write("winter_morning",Codec.json({id=s.id,village=s.world.village,meal=s.life.meal,
            hydration_ppm=math.floor(s.life.hydration*1e6+.5),charge_j=q,body_centi_c=math.floor(s.life.room*100+.5),
            kettle_milli_c=math.floor(Life.temperature(s.kettle)*1000+.5),paused_components=2,failed=failed.kind,observed=note.kind})))
        game.state.playtest_done=true;return
    end
    back();back()
    stage="walk to village"
    adjacent(.95,0);adjacent(.95,2.65);inspect(0,3.78,"door");choice(1)
    local m=TowerArt.landmarks
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    walk(.1,m.custodian.z+.8);walk(m.custodian.x,m.custodian.z+.8)
    inspect(m.custodian.x,m.custodian.z,"custodian")
    if test_rival then follow_loan(s,m) end
    choice(1);assert(s.tools.condenser);choice(2)
    local register=ui.view().body
    labelled("do.quote");assert(s.copied.register)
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
    if test_vow then
        if test_vow=="research" then
            back();walk(.9,-.5);walk(.45,-2.65);inspect(0,-3.75,"window");labelled("loc.armillary");labelled("do.predict");back();back()
            walk(1.92,-.35);inspect(3.04,-1.3,"bench")
        end
        outward(s);witness(s)
    else compare_batches(s);perform_circle(s,register);choice(-3);assert(ui.mode=="journal" and Notebook.count(s)>=3) end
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
