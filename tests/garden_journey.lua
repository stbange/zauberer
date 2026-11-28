-- Split two fronds cut from one winter-bank plant, seal one, and compare both supports after the night.
local function to_bench()
    walk(.95,0);walk(1.92,-.35);inspect(3.04,-1.3,"bench")
end
local function to_bed()
    walk(.95,0);walk(.95,2.53);inspect(2.45,2.30,"bed")
end
local function to_sill()
    walk(.95,-.25);walk(.45,-2.65);inspect(0,-3.75,"window")
end
local function to_pantry()
    walk(.95,-.1);walk(-1.43,-.1);walk(-1.65,1.98);inspect(-2.6,2.25,"pantry")
end
local function from_pantry()
    choose(-2);walk(-1.43,-.1);walk(.95,-.1)
end
local function collect()
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    local m=TowerArt.landmarks;local k=m.custodian
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    walk(.1,k.z+.8);walk(k.x,k.z+.8);inspect(k.x,k.z,"custodian");label("do.trade")
    for i=1,5 do label("do.woodlot") end
    label("loc.patternbook");local paper=ui.view().body
    local clues={}
    for _,glyph in ipairs(World.glyphs) do
        local sign=Words["part."..glyph]
        if paper:find(string.format(Words["garden.papers"],sign),1,true) then clues.film=glyph end
        for _,art in ipairs({"rune","enchant"}) do
            if paper:find(sign.." worked by "..Words["discipline."..art],1,true) then clues.press=glyph;clues.art=art end
        end
    end
    assert(clues.press and clues.film and clues.art);assert(eng.save.write("plant_papers",Codec.save(clues)))
    choose(-2);choose(-2);walk(.1,k.z+.8);walk(-.5,-40);walk(-.5,-56);walk(m.specimen.x,m.specimen.z)
    inspect(m.specimen.x,m.specimen.z,"specimen");label("do.divide_rhizome");choose(-2)
    walk(-.5,-56);walk(-.5,-40);walk(.1,k.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7)
    walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9);inspect(m.entrance.x,m.entrance.z,"entrance");choose(1)
end
local function inscribe(glyph)
    label("loc.workshop");label("loc.fabricate");label("loc.inscribe");label("part."..glyph)
    assert(ui.mode=="fabricate")
end
local function warm_day(s,day)
    to_sill();if s.life.shutters then label("do.shutters") end
    choose(-2);walk(.95,-.25)
    to_pantry();label("do.drink");label("do.drink");from_pantry()
    walk(.95,2.65);inspect(0,3.78,"door");label("loc.satchel")
    label("do.pack_food");label("do.pack_food");label("do.unpack");choose(-2)
    to_pantry();label("do.eat_cake");label("do.eat_cake");from_pantry()
    visit_glassmaker();label("do.trade")
    for i=1,math.min(5,Atlas.woodlot(s)) do label("do.woodlot") end
    return_from_glassmaker();walk(.95,2.65)
    if day==1 then to_bench();label("do.charge");label("do.charge");choose(-2) end
    walk(.95,-.15);walk(-1.40,-.58);inspect(-3.2,-.7,"hearth")
    while s.stock.wood>0 do label("do.wood") end
    if not s.life.draft then label("do.draft") end
    label("do.light")
    for i=1,9 do label("do.wait") end
    label("do.draft");choose(-2);walk(.95,-.25);to_sill()
end
local function tend_crop(s,w)
    local left,right=w.beds[1],w.beds[2]
    for day=1,2 do
        warm_day(s,day)
        label("loc.herbarium");label("do.irrigate");label("do.bed_pick");label("do.irrigate")
        if w.bed~=1 then label("do.bed_pick") end
        for i=1,10 do
            if left.growth>=CraftCatalog.herbs.silverfrond.threshold then break end
            label("do.tend_hour");assert(not s.life.dead)
            if left.moisture<.10 then label("do.irrigate") end
        end
        if left.growth>=CraftCatalog.herbs.silverfrond.threshold or day==2 then break end
        choose(-2);label("do.shutters");choose(-2)
        to_pantry();for i=1,3 do label("do.drink") end;from_pantry()
        visit_glassmaker();label("do.trade");return_from_glassmaker()
        walk(.95,2.65);walk(.95,-.15);walk(-1.40,-.58);inspect(-3.2,-.7,"hearth")
        while s.stock.wood>0 do label("do.wood") end
        if not s.life.draft then label("do.draft") end
        label("do.light");label("do.draft");choose(-2);walk(.95,-.15)
        to_bed();label("do.sunrise");assert(not s.life.dead);choose(-2)
    end
    assert(left.growth>=CraftCatalog.herbs.silverfrond.threshold,
        string.format("Growth %.2f/%.2f, root %.1f, clock %.2f, fuel %.2f, moisture %.2f, stress %.2f, wet %.2f",
            left.growth,right.growth,left.root_c,Sky.read(s.world,s.life.seconds).hour,s.life.fuel,left.moisture,left.stress,left.wet_h))
    local growth,shade=left.growth,right.growth;label("do.reap");local sample=Herbs.sample(s)
    local observed_grade=(left.stress<3600 and left.frost_h<.5) and "fine" or "common"
    assert(sample.origin=="garden" and sample.grade==observed_grade and growth>shade*2,
        string.format("%s/%s expected %s after %.2f h frost and %.2f h stress",sample.origin,sample.grade,observed_grade,left.frost_h,left.stress/3600))
    choose(-2);choose(-2);walk(.95,-.25);to_bench()
    label("loc.workshop");label("loc.fabricate");label("loc.plates");label("do.plate_pick");label("do.coat_plate");label("do.test_plates")
    local reading=w.plate_reading
    assert(reading.a_grade==observed_grade and reading.b_grade=="bare" and reading.a>reading.b+.9)
    assert(eng.save.write("garden_crop",Codec.json({id=s.id,origin=w.plates[1].origin,
        sun_degree_deci=math.floor(growth*10+.5),shade_degree_deci=math.floor(shade*10+.5),
        frost_minutes=math.floor(left.frost_h*60+.5),stress_minutes=math.floor(left.stress/60+.5),
        grade=reading.a_grade,film_mv=math.floor(reading.a*1000+.5),bare_mv=math.floor(reading.b*1000+.5)})))
end

local function exercise()
    local s,w=ui.run,ui.run.works
    if garden_stage=="plant" then
        collect();walk(.95,2.65);to_bench()
        local clues=assert(Codec.load(eng.save.read("plant_papers")))
        while s.stock.wood>0 do label("do.charge") end
        inscribe(clues.press);choose(-2);label("loc.herbarium")
        label("do.silverfrond");label("do.irrigate");label("do.irrigate");label("do.irrigate")
        label("do.bed_pick");label("do.silverfrond");label("do.irrigate");label("do.irrigate");label("do.irrigate");label("do.shade")
        label("loc.drawers");label("do.split_sample");label("do.press_"..clues.art)
        assert(ui.notice==Words["msg.sealed"] and Herbs.sample(s).sealed>85000);choose(-2);choose(-2);choose(-2)
        to_pantry();label("do.drink");from_pantry();to_bench();label("loc.workshop");label("loc.controller")
        label("do.shutters");label("do.heat_source");label("do.prime_clock");label("do.prime_clock");label("do.thermostat")
        choose(-2);choose(-2);to_bed()
        local sun=Sky.read(s.world,s.life.seconds)
        if sun.hour<sun.sunset then label("do.dusk") end
        label("do.sunrise");assert(not s.life.dead,"The gardener died before morning")
    elseif garden_stage=="grow" then tend_crop(s,w)
    else
        local clues=assert(Codec.load(eng.save.read("plant_papers")))
        local protected=Herbs.sample(s);assert(protected and protected.species=="silverfrond")
        local loss=w.samples[w.drawer-1];assert(loss and loss.born==protected.born and loss.origin==protected.origin)
        assert(Herbs.vitality(protected)>.65 and Herbs.vitality(loss)<.25)
        to_bench();inscribe(clues.film);label("loc.plates");label("do.coat_plate");label("do.plate_pick")
        assert(Herbs.sample(s)==loss);label("do.coat_plate");label("do.test_plates")
        local reading=w.plate_reading;assert(reading and reading.a>reading.b+.6 and reading.a_live>reading.b_live)
        assert(ui.view().body:find("5.00 V",1,true))
        local result={id=s.id,protected_mv=math.floor(reading.a*1000+.5),open_mv=math.floor(reading.b*1000+.5),
            fresh_pct=math.floor(100*reading.a_live+.5),open_pct=math.floor(100*reading.b_live+.5),
            protected_origin=w.plates[1].origin,open_origin=w.plates[2].origin}
        assert(eng.save.write("garden_trial",Codec.json(result)))
    end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Unfinished silverfrond trial") end
