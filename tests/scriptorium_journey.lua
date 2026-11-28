-- Follow the winter-bank lane, trade a witnessed heat trial, and signal the lender across the parish.
local function snapshot(name)
    if not scribe_images then return end
    assert(ui.flush());local s=ui.run
    local bytes=assert(eng.save.read(s.rev%2==0 and "living_b" or "living_a"))
    assert(eng.save.write("copyhouse_"..name,bytes))
end
local function select_text(text)
    for i,row in ipairs(ui.view().options) do if row==text then choose(i);return end end
    error(text.." absent from "..ui.mode)
end
local function depart()
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    local k=TowerArt.landmarks.custodian;walk(.1,k.z+.8);walk(k.x,k.z+.8)
end
local function kiln(hours)
    local k=TowerArt.landmarks.custodian
    inspect(k.x,k.z,"custodian");label("loc.delegation")
    for i=1,hours do label("do.watch") end
    choose(-2);choose(-2);walk(.1,k.z+.8)
end
local function visit()
    local h=ui.run.world.copyhouse;local p=TowerArt.landmarks.scriptorium
    walk(-.5,-40);walk(-.5,-59.8);walk(h.x,-59.8);walk(h.x,h.z+.63)
    inspect(p.x,p.z,"scriptorium")
end
local function from_desk()
    local h=ui.run.world.copyhouse
    choose(-2);walk(h.x,-59.8);walk(-.5,-59.8);walk(-.5,-40);walk(.1,-24.4)
    walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
    inspect(0,5.9,"entrance");choose(1)
    walk(.95,2.65);walk(.95,-.25);walk(.45,-2.65)
    inspect(0,-3.75,"window");label("loc.monochord")
end
local function leaf()
    label("loc.chord_leaf")
    local text=ui.view().body
    local value={hz=assert(tonumber(text:match("tone of ([%d%.]+) Hz")),text)}
    value.art=text:find("Cut the sign",1,true) and "rune" or "enchant"
    local first=value.art=="rune" and World.glyphs or World.words
    for _,v in ipairs(first) do if text:find((value.art=="rune" and "sign " or "Speak ")..Words["part."..v],1,true) then value.first=v end end
    if value.art=="rune" then
        for b=1,4 do if text:find("towards "..Words["bearing."..b],1,true) then value.second=b end end
    else
        for _,v in ipairs(World.patterns) do if text:find("pattern "..Words["part."..v],1,true) then value.second=v end end
    end
    assert(value.first and value.second,text);choose(-2);return value
end
local function borrow()
    local s=ui.run
    depart();kiln(3);visit();assert(Scriptorium.original(s))
    snapshot("occupied")
    local binder=s.stock.binder
    label("do.scribe_share");local evidence=leaf();assert(eng.save.write("copyist_leaf",Codec.save(evidence)))
    label("do.scribe_copy");assert(s.copied.register)
    label("do.scribe_borrow");label("do.scribe_borrow")
    assert(s.scriptorium.where=="pack" and s.stock.binder==binder-1)
    local weight=Scriptorium.weight(s);assert(math.abs(weight-.62)<1e-7)
    from_desk();label("do.chord_mount");assert(Scriptorium.weight(s)==0)
    choose(-2);choose(-2);assert(ui.flush())
end
local function working(art,first,second)
    label(art=="rune" and "do.star_rune" or "do.star_enchant")
    label("loc.chord_first");label("part."..first)
    label("loc.chord_second");label((art=="rune" and "bearing." or "part.")..second)
end
local function tune()
    local s=ui.run;local c=s.scriptorium;local data=assert(Codec.load(eng.save.read("copyist_leaf")))
    label("loc.chord_work")
    if data.art=="rune" then working("enchant","kindle","ring") else working("rune","source",1) end
    label("do.chord_strike");assert(not c.signal and c.rings==0)
    working(data.art,data.first,data.second);choose(-2)
    local match=false
    for _,mm in ipairs({240,320,400,480}) do
        label("loc.chord_length");select_text(string.format(Words["chord.length"],mm))
        for ratio=1,3 do
            label("loc.chord_lever");select_text(string.format(Words["chord.lever"],ratio))
            label("do.chord_compare")
            if mm==240 and ratio==1 then snapshot("short") end
            local text=ui.view().body
            local measured=assert(tonumber(text:match("Last pluck ([%d%.]+) Hz")),text)
            local beats=assert(tonumber(text:match("([%d%.]+) beats/s")),text)
            if math.abs(measured-data.hz)<.002 and beats<.002 then match=true;break end
        end
        if match then break end
    end
    assert(match);snapshot("mounted");label("loc.chord_work");label("do.chord_strike")
    assert(c.rings==1 and c.signal and c.signal.received)
    choose(-2);choose(-2);choose(-2);assert(ui.flush())
end
local function exercise()
    local s=ui.run;local c=s.scriptorium
    if scribe_leg=="borrow" then borrow()
    else
        inspect(0,-3.75,"window");label("loc.monochord")
        if scribe_leg=="tune" then tune()
        else
            assert(c.signal and c.signal.received);label("do.chord_listen")
            assert(c.rings==1 and c.replies==1 and c.last.reply)
            choose(-2);choose(-2);depart();kiln(3);visit()
            assert(not Scriptorium.resident(s) and table.concat(ui.view().options," / ")==Words["field.clues"])
            snapshot("empty")
            from_desk();label("loc.chord_work");label("do.chord_strike");choose(-2);label("do.chord_listen")
            assert(c.rings==2 and c.replies==1 and not c.last.reply)
            local hz=c.acoustic.frequency;label("do.chord_pack");choose(-2);choose(-2)
            depart();kiln(6);visit();assert(Scriptorium.resident(s))
            local binder=s.stock.binder;label("do.scribe_return");label("do.scribe_return")
            assert(s.stock.binder==binder+1 and c.deposit==0 and c.where=="desk")
            local result={id=s.id,art=Scriptorium.law(s).art,owner=s.opponents[1].id,
                bank=s.world.copyhouse.x<0 and "west" or "east",rings=c.rings,replies=c.replies,
                frequency_millihertz=math.floor(hz*1000+.5),wire_mm=c.length,lever=c.lever,pledge_returned=s.stock.binder-binder,
                copied=s.copied.register,carried_grams=620,final_grams=math.floor(Scriptorium.weight(s)*1000+.5)}
            assert(eng.save.write("copyist_outcome",Codec.json(result)))
        end
    end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The copyist's parish circuit is incomplete") end
