-- Trace a physical parish deed from its lender to a separated donor ink, a named stone and back.
local function photograph(name)
    if not ink_images then return end
    local s=ui.run;assert(ui.flush())
    assert(eng.save.write("ink_image_"..name,eng.save.read(s.rev%2==0 and "living_b" or "living_a")))
end
local function leaving()
    walk(.95,.42);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    walk(.1,TowerArt.landmarks.custodian.z+.8);walk(-.5,-40);walk(-.5,-59.8)
end
local function copying_house()
    local h=ui.run.world.copyhouse;local p=TowerArt.landmarks.scriptorium
    walk(h.x,-59.8);walk(h.x,h.z+.63);inspect(p.x,p.z,"scriptorium");label("loc.ink_parcel")
end
local function cabinet()
    local h=ui.run.world.copyhouse
    choose(-2);choose(-2);walk(h.x,-59.8);walk(-.5,-59.8);walk(-.5,-40);walk(.1,-24.4)
    walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
    inspect(0,5.9,"entrance");choose(1)
    walk(.95,2.65);walk(.95,.46);walk(2.54,.46);inspect(3.26,.46,"inkbench")
end
local function read_clues()
    local text=ui.view().body
    return {solvent=text:find(Words["ink.solvent.brine"],1,true) and "brine" or "water",
        art=text:find("alchemical wash",1,true) and "alchemy" or "rune",turns=assert(tonumber(text:match("tally on the margin is (%d+)")),text)}
end
local function borrow()
    local s=ui.run;local j=s.ink
    leaving();copying_house()
    local c=read_clues();c.binder=s.stock.binder;c.water=s.stock.water;c.inventory=Atlas.load(s)
    label("do.ink_loan");label("do.ink_loan")
    assert(s.stock.binder==c.binder-1 and math.abs(Atlas.load(s)-c.inventory-.085)<1e-6)
    cabinet();label("do.ink_mount");assert(j.where=="bench" and math.abs(Atlas.load(s)-c.inventory)<1e-6)
    label("loc.ink_book");assert(ui.view().body:find("one third",1,true));choose(-2)
    label("loc.ink_stripboard");label("do.ink_strip");label("do.ink_spot");label("loc.ink_settings")
    label("ink.solvent."..c.solvent);choose(5);choose(-2);label("do.ink_dip")
    assert(j.run.phase=="washed" and j.waste==2)
    label("do.ink_strip");label("do.ink_spot");label("loc.ink_settings");choose(3);choose(-2);label("do.ink_dip")
    label("do.ink_wait");local before=j.run.wick
    for i=1,64 do tick() end
    assert(j.run.wick==before and j.run.phase=="wet")
    c.wick=before;c.salt=j.salt_g
    assert(eng.save.write("ink_clues",Codec.save(c)));assert(ui.flush())
end
local function uncover()
    local s=ui.run;local j=s.ink;local c=assert(Codec.load(eng.save.read("ink_clues")))
    assert(j.run.phase=="wet" and math.abs(c.wick-j.run.wick)<1e-7)
    inspect(3.26,.46,"inkbench");label("loc.ink_stripboard")
    for i=1,4 do label("do.ink_wait") end
    label("do.ink_stop");label("do.ink_read")
    local n=j.last;assert(n and n.front>=28 and n.front<85)
    local text=ui.view().body;local frac=assert(tonumber(text:match("Migration ratios ([%d%.]+)")),text)
    local long=frac>(c.solvent=="brine" and 1/3 or .5)
    c.band=long and "blue" or "amber";c.sign=long and "return" or "gate"
    c.front=n.front;c.blue=n.blue;c.amber=n.amber;photograph("strip")
    choose(-2);label("loc.ink_developer")
    if c.art=="alchemy" then
        label("ink.dye."..c.band);label("do.ink_elute")
        for i=1,c.turns do label("do.ink_rock") end
    else
        label("loc.ink_plate");label("part."..c.sign)
    end
    label("ink.art."..c.art);label("do.ink_reveal");assert(Inkbench.visible(s))
    label("loc.vellum");local deed=ui.view().body
    for i,shape in ipairs(Inkbench.carvings) do
        if deed:find("stone marked with a "..Words["ink.carving."..shape],1,true) then c.index=i end
    end
    assert(c.index,deed);photograph("revealed");label("do.ink_copy")
    local signed=j.deed_note;assert(signed and deed:find(Words["person."..signed.person],1,true))
    assert(deed:find(Words["faction."..signed.faction],1,true) and deed:find(tostring(signed.year),1,true))
    choose(-2);choose(-2);label("loc.ink_stripboard")
    for i=1,10 do label("do.ink_wait") end
    assert(not Inkbench.visible(s));choose(-2);label("loc.vellum");photograph("faded")
    assert(ui.view().body:find(Words["ink.blank_deed"],1,true))
    choose(-2);label("do.ink_pack");choose(-2);assert(ui.mode=="walk")
    assert(eng.save.write("ink_clues",Codec.save(c)));assert(ui.flush())
end
local function retrieve()
    local s=ui.run;local j=s.ink;local c=assert(Codec.load(eng.save.read("ink_clues")))
    leaving()
    local x,z=Inkbench.marker(s,c.index);local h=s.world.copyhouse
    walk(x,-59.8);inspect(x,z,"ink_stone_"..c.index);photograph("stone");label("do.ink_lift")
    assert(j.lifts==1 and ui.view().body==Words["ink.box"]);photograph("cache")
    label("do.ink_search");label("do.ink_search")
    assert(j.lens=="pack" and math.abs(Inkbench.weight(s)-.195)<.000001 and s.stock.binder==c.binder+1)
    choose(-2);copying_house();label("do.ink_return");label("do.ink_return");assert(s.stock.binder==c.binder+2 and j.pledge==0)
    cabinet();label("do.ink_loupe");assert(j.lens=="bench" and Inkbench.weight(s)==0);label("loc.ink_stripboard")
    label("loc.ink_glass");choose(2);photograph("lens");choose(-2)
    local left=j.run.blue+j.run.amber+(j.extract and j.extract.mg or 0)
    assert(math.abs(j.issued-j.waste-j.spent-left)<.000001)
    local row={id=s.id,art=c.art,solvent=c.solvent,cut=c.band,sign=c.sign,donor_mg=j.issued,
        washed_mg=j.waste,used_micromg=math.floor(j.spent*1000+.5),retained_micromg=math.floor(left*1000+.5),
        water_grams=math.floor((c.water-s.stock.water)*1000+.5),front_mm=c.front,blue_mm=c.blue,amber_mm=c.amber,
        carving=j.deed_note.carving,year=j.deed_note.year,witness=j.deed_note.person,faction=j.deed_note.faction,
        deposits=j.pledge,binder_found=s.stock.binder-c.binder,magnification_tenths=25,cap_lifts=j.lifts,glass_grams=110}
    assert(eng.save.write("ink_result",Codec.json(row)))
end
local function exercise()
    if ink_leg=="borrow" then borrow() elseif ink_leg=="uncover" then uncover() else retrieve() end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The parish deed has not completed its circuit") end

