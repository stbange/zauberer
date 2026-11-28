-- Learn from the two people who left the procedure. Only their visible captions drive the casting sequence.
local function pick(text)
    for i,label_text in ipairs(ui.view().options) do if label_text==text then choose(i);return end end
    error("Missing "..text.." in "..ui.mode)
end
local function exit_panel()
    while ui.mode~="walk" do choose(-2) end
end
local function entries(clues)
    local body=ui.view().body
    for index,kind,value in body:gmatch("Mark (%d) · ([^\n·]+) · ([^\n]+)") do
        assert(not clues[tonumber(index)]);clues[tonumber(index)]={kind,value}
    end
    return body
end
local function village()
    exit_panel();walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    local k=TowerArt.landmarks.custodian;walk(.1,k.z+.8);walk(k.x,k.z+.8)
    inspect(k.x,k.z,"custodian");label("loc.glass_lesson")
end
local function window()
    exit_panel();local k=TowerArt.landmarks.custodian
    walk(.1,k.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
    inspect(0,5.9,"entrance");choose(1);walk(.95,2.65);walk(.95,-.25);walk(.45,-2.65)
    inspect(0,-3.75,"window");label("loc.glasswright")
end
local function photo(name)
    if glass_images then
        assert(ui.flush());local r=ui.run.rev
        assert(eng.save.write("glass_image_"..name,eng.save.read(r%2==0 and "living_b" or "living_a")))
    end
end
local function add(entry,wrong)
    pick(entry[1]);local text=entry[2]
    if wrong then
        for _,opt in ipairs(ui.view().options) do if opt~=text then text=opt;break end end
    end
    pick(text);assert(ui.mode=="spell")
end
local function learn()
    local s=ui.run;local clues={}
    inspect(3.04,-1.3,"bench");label("loc.spell");label("class.word")
    assert(#ui.view().options==3);choose(-2);choose(-2);label("loc.folio");label("loc.glass_leaf")
    local now=s.life.seconds;entries(clues);for _=1,16 do tick() end;assert(s.life.seconds==now)
    label("do.glass_leaf");assert(s.life.seconds-now==75)
    village();local guild=entries(clues);assert(#clues==4)
    local seal
    for _,art in ipairs({"rune","enchant"}) do
        for _,sign in ipairs(World.glyphs) do
            if guild:find(Words["discipline."..art].." on the "..Words["part."..sign],1,true) then seal={art=art,sign=sign} end
        end
    end
    assert(seal,guild);now=s.life.seconds;label("do.glass_lesson");assert(s.life.seconds-now==120 and s.stock.clearspar==3)
    window();label("do.glass_light");photo("clear")
    label("do.glass_cast");local before=s.life.seconds
    local wrong_step=clues[1][1]==Words["class.ingredient"] and 2 or 1
    for i,entry in ipairs(clues) do add(entry,i==wrong_step) end
    assert(s.life.seconds==before);label("do.cast");assert(s.stock.clearspar==2 and not s.discoveries.glass_breath)
    for i=1,2 do add(clues[i]) end
    assert(eng.save.write("glass_clues",Codec.save({order=clues,seal=seal})));assert(ui.flush())
end
local function scale()
    local body=ui.view().body
    return tonumber(body:match("Clear glass ([%d%.]+) lx")),tonumber(body:match("Maker’s inset ([%d%.]+) lx"))
end
local function find_null()
    label("loc.glass_angles")
    local found
    for deg=0,165,15 do
        pick(string.format(Words["glass.degree"],deg));local left,right=scale()
        if right<.1 and left>10 then found=deg;break end
    end
    assert(found,ui.view().body);choose(-2);return found
end
local function measure()
    local s=ui.run;local c=Codec.load(eng.save.read("glass_clues"))
    assert(s.packs.glasswright.leaf and s.packs.glasswright.lesson and #s.spell==2)
    inspect(0,-3.75,"window");label("loc.glasswright");label("do.glass_cast")
    local before=s.life.seconds
    for i=3,4 do add(c.order[i]) end
    for _=1,32 do tick() end;assert(s.life.seconds==before);photo("composed")
    local charge=s.life.charge;label("do.cast")
    assert(s.discoveries.glass_breath and s.stock.clearspar==1 and math.abs(charge-s.life.charge-120)<1e-6)
    choose(-2);local short=find_null();photo("short")
    label("do.glass_trace");assert(s.packs.glasswright.rubbing and ui.view().body:find("Your rubbing",1,true))
    label("do.glass_record");for _=1,3 do label("do.glass_watch") end
    local clear,inset=scale();assert(clear==inset and clear>10);photo("faded")
    label("loc.glass_mount");label("part."..c.seal.sign);label(c.seal.art=="rune" and "do.glass_incise" or "do.glass_enchant")
    choose(-2);local long=find_null();assert(short~=long);photo("long")
    local binder=s.stock.binder;village();label("do.glass_deliver");assert(s.stock.binder==binder+2 and s.packs.glasswright.paid)
    local row={order=c.order,short_null_deg=short,long_null_deg=long,art=c.seal.art,
        seal=s.packs.glasswright.rubbing.device,binder=s.stock.binder-binder,remaining_spar=s.stock.clearspar}
    assert(eng.save.write("glass_result",Codec.json(row)))
end
local function exercise()
    if glass_leg=="learn" then learn() else measure() end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Unfinished glasswright visit") end
