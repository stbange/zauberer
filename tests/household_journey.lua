-- Read the signed kitchen drawing, then compare the two ways to serve one real breakfast.
local function pantry()
    walk(-1.65,1.98);inspect(-2.6,2.25,"pantry")
end
local function stand() pantry();label("loc.serving") end
local function bench()
    walk(.95,-.15);walk(1.92,-.35);inspect(3.04,-1.3,"bench")
end
local function prepare(s)
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    local m=TowerArt.landmarks;local k=m.custodian
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    walk(.1,k.z+.8);walk(k.x,k.z+.8);inspect(k.x,k.z,"custodian");label("do.trade")
    label("loc.patternbook");local paper=ui.view().body;local clues={}
    for _,g in ipairs(World.glyphs) do
        local word=Words["part."..g]
        if paper:find(string.format(Words["stand.papers"],word),1,true) then clues.seal=g end
        if paper:find("A witness set the boundary with "..word..".",1,true) then clues.boundary=g end
    end
    for i=1,4 do if paper:find(Words["spirit."..i],1,true) then clues.spirit=i end end
    assert(clues.seal and clues.boundary and clues.spirit);label("do.read_name")
    assert(eng.save.write("kitchen_drawing",Codec.save(clues)));choose(-2);choose(-2)
    walk(.1,k.z+.8);walk(-.5,-40);walk(-.5,-56);walk(m.specimen.x,m.specimen.z)
    inspect(m.specimen.x,m.specimen.z,"specimen");label("do.gather");choose(-2)
    walk(-.5,-56);walk(-.5,-40);walk(.1,k.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7)
    walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9);inspect(m.entrance.x,m.entrance.z,"entrance");choose(1)
    walk(.95,2.65);bench();label("loc.workshop");label("loc.fabricate");label("loc.inscribe")
    label("part."..clues.seal);label("do.fit_server");assert(s.discoveries.sustain)
    choose(-2);choose(-2);choose(-2);walk(.95,-.15);walk(-1.42,-.58);inspect(-3.2,-.7,"hearth")
    label("do.wood");label("do.wood");if not s.life.draft then label("do.draft") end
    if not s.life.lit then label("do.light") end;assert(s.life.lit);choose(-2)
    walk(-1.43,-.1);pantry();label("do.water");label("do.grain")
    for i=1,6 do if s.life.cooked then break end;label("do.wait") end
    assert(s.life.cooked and s.life.pot.mass>=.12,"Failed to cook the weighed portion")
    label("loc.serving");label("do.fill_carafe");label("do.fill_crock");label("do.wind_server")
    local d=s.works.serving
    assert(s.life.hydration<.75 and s.life.nutrition<.70 and d.charge==480 and d.porridge==.12 and d.water==.2,
        string.format("Hydration %.3f nutrition %.3f spring %.1f crock %.3f",s.life.hydration,s.life.nutrition,d.charge,d.porridge))
end
local function compare(s)
    local d=s.works.serving;stand()
    if kitchen_stage=="engage" then
        label("do.arm_server");label("do.watch_server");assert(d.elapsed==12 and d.charge==432)
        return
    elseif kitchen_stage=="hand" then
        label("do.hand_cup");label("do.hand_bowl");label("do.arm_server")
    else
        assert(d.cycle and d.elapsed==12 and d.charge==432)
        for i=1,5 do label("do.watch_server") end
    end
    assert(d.water<.00001 and d.porridge==0 and d.armed);local reading=d.last
    local dose={}
    for i=1,Notebook.count(s) do
        local entry=Notebook.recent(s,i,eng.save)
        if entry.kind=="serving_read" then
            dose[entry.value]={grams=entry.grams,joules=entry.joules,gain=math.floor((entry.after-entry.before)*10000+.5)}
            if dose.water and dose.porridge then break end
        end
    end
    assert(dose.water and dose.porridge);label("do.wait");assert(d.last==reading)
    label("do.hand_bowl");assert(ui.notice==Words["msg.stand_empty"])
    local h,n,stock=s.life.hydration,s.life.nutrition,s.stock.water
    choose(-2);label("do.drink");assert(ui.notice==Words["msg.drunk"] and math.abs(stock-s.stock.water-.2)<.00001)
    local out={id=s.id,dose=dose,water_ppm=math.floor(h*1e6+.5),food_ppm=math.floor(n*1e6+.5),spring_j=d.charge,
        wear=d.wear,water_g=math.floor(d.water_total*1000+.5),porridge_g=math.floor(d.porridge_total*1000+.5),
        clock=math.floor(s.life.seconds+.5),manual_return_g=math.floor((stock-s.stock.water)*1000+.5)}
    assert(eng.save.write("serving_trial",Codec.json(out)))
end
local function keeper(s)
    local clue=assert(Codec.load(eng.save.read("kitchen_drawing")))
    walk(-1.43,-.1);bench();label("loc.workshop");label("loc.summon");label("loc.spirits")
    label("spirit."..clue.spirit);label("loc.boundaries");label("part."..clue.boundary);label("do.offer_meal")
    label("do.invite");local previous=s.works.daily_meals;local grain=s.stock.grain
    label("do.agree");assert(s.works.contract>0);choose(-2);choose(-2);choose(-2)
    walk(.95,-.15);walk(-1.43,-.1);pantry()
    for i=1,8 do if s.works.daily_meals>previous then break end;label("do.wait") end
    assert(s.works.daily_meals>previous and not s.life.dead,"Cook failed to serve a real portion")
    local out={meals=s.works.daily_meals-previous,grain=grain-s.stock.grain,contract_active=s.works.contract>0,
        stored_portion_g=math.floor(s.works.serving.porridge*1000+.5)}
    assert(eng.save.write("cook_trial",Codec.json(out)))
end
local function exercise()
    local s=assert(ui.run)
    if kitchen_stage=="prepare" then prepare(s) elseif kitchen_stage=="keeper" then keeper(s) else compare(s) end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Unfinished kitchen trial") end
