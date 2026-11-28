local function near(x,y,e) assert(math.abs(x-y)<(e or 1e-7),tostring(x).." / "..tostring(y)) end
local function mage(seed) return Campaign.birth(seed,"research","comfort",{read=function()end}) end
local function t(key) return assert(Words[key],key) end
local function expect(s,id,v,result)
    local msg,seconds=Scriptorium.act(s,id,v);assert(msg==result,tostring(msg).." / "..tostring(result));return seconds
end
local arts,sides={},{};
for seed=1,36 do
    local s=mage(seed);local l=Scriptorium.law(s)
    local n=#s.world.laws;Scriptorium.extend(s.world);assert(#s.world.laws==n)
    assert(s.opponents[1].id==s.world.rival and Scriptorium.bell_distance(s.world)<l.reach_m)
    arts[l.art]=s;sides[s.world.copyhouse.x<0 and "west" or "east"]=true
end
assert(arts.rune and arts.enchant and sides.west and sides.east)
local seen={}
for _,length in ipairs(Scriptorium.lengths) do for _,arm in ipairs(Scriptorium.levers) do
    local f=Scriptorium.pitch(length,arm);assert(not seen[f]);seen[f]=true
    near(Scriptorium.pitch(length*2,arm),f/2)
    near(Scriptorium.pitch(length,4*arm),f*2)
end end
near(Scriptorium.pitch(480,3),159.8072,.002)
local function exercise(s)
    local c,l=s.scriptorium,Scriptorium.law(s)
    local equivalent=Codec.load(Codec.save(l));equivalent.frequency_hz=nil;equivalent.frequency_millihertz=math.floor(l.frequency_hz*1000+.5)
    assert(World.signature(l)==World.signature(equivalent));equivalent.frequency_millihertz=equivalent.frequency_millihertz+1
    assert(World.signature(l)~=World.signature(equivalent));equivalent.frequency_millihertz=0;assert(not pcall(World.signature,equivalent))
    local before=#s.notes
    assert(Scriptorium.act(s,"irrelevant")==nil);expect(s,"scribe_borrow",nil,"not_ready")
    expect(s,"chord_mount",nil,"scribe_bring");expect(s,"chord_pack",nil,"scribe_bring");expect(s,"chord_pluck",nil,"chord_no_string")
    s.outside=true;expect(s,"chord_pluck",nil,"not_ready")
    expect(s,"scribe_copy",nil,"scribe_no_original");s.manuscript.owner=s.opponents[1].id
    expect(s,"scribe_copy",nil,"scribe_needs_trial");expect(s,"scribe_share",nil,"scribe_needs_trial")
    s.priority.shots.small={joules=88};expect(s,"scribe_share",nil,"scribe_needs_trial")
    s.priority.shots.small={joules=s.world.laws[1].watts*s.world.laws[1].duration_s}
    expect(s,"scribe_share",nil,"scribe_exchanged");assert(#s.notes==before+1)
    assert(Notebook.reading(s.notes[#s.notes],t):find("Hz",1,true));expect(s,"scribe_share",nil,"already_copied")
    expect(s,"scribe_copy",nil,"quotation");assert(s.notes[#s.notes].origin=="scriptorium")
    expect(s,"scribe_copy",nil,"already_copied");expect(s,"scribe_unknown",nil,"not_ready");expect(s,"scribe_return",nil,"scribe_bring")
    s.field.kind="realm";expect(s,"scribe_borrow",nil,"not_ready");s.field.kind="valley"
    local binder=s.stock.binder;s.stock.binder=0;expect(s,"scribe_borrow",nil,"empty");s.stock.binder=binder
    s.field.logs=5;expect(s,"scribe_borrow",nil,"pack_full");s.field.logs=0
    expect(s,"scribe_borrow",nil,"scribe_borrowed");assert(c.deposit==1 and s.stock.binder==binder-1);near(Atlas.load(s),.62)
    expect(s,"scribe_borrow",nil,"scribe_lent");s.outside=false;expect(s,"chord_mount",nil,"chord_mounted");near(Atlas.load(s),0)
    expect(s,"chord_length",17,"not_ready");expect(s,"chord_lever",0,"not_ready")
    expect(s,"chord_length",l.reference.length,"chord_adjusted");expect(s,"chord_lever",l.reference.lever,"chord_adjusted")
    expect(s,"chord_pluck",nil,"chord_heard");assert(not c.acoustic.beats and Notebook.reading(s.notes[#s.notes],t):find("Hz"))
    expect(s,"chord_compare",nil,"chord_compared");near(c.acoustic.beats,0,.001)
    assert(Notebook.reading(s.notes[#s.notes],t):find("beats/s"));expect(s,"chord_strike",nil,"chord_unmarked")
    expect(s,"chord_art",l.art,"chord_prepared");expect(s,"chord_second","", "chord_order")
    expect(s,"chord_first","absent","not_ready")
    local first=l.art=="enchant" and l.word or l.sign;local second=l.art=="enchant" and l.focus or l.bearing
    expect(s,"chord_first",first,"chord_adjusted");expect(s,"chord_second",second,"chord_adjusted")
    local energy=s.life.charge;s.life.charge=0;expect(s,"chord_strike",nil,"no_charge");s.life.charge=energy
    local reach=l.reach_m
    l.reach_m=1;expect(s,"chord_strike",nil,"chord_out_of_reach");l.reach_m=reach
    expect(s,"chord_length",l.reference.length==240 and 320 or 240,"chord_adjusted")
    expect(s,"chord_strike",nil,"chord_muted");c.length=l.reference.length
    local q=s.life.charge;expect(s,"chord_strike",nil,"chord_sent");near(q-s.life.charge,.48)
    expect(s,"chord_strike",nil,"chord_listening");Scriptorium.advance(s);assert(c.rings==0)
    s.life.seconds=c.signal.arrival;Scriptorium.advance(s);assert(c.rings==1 and c.replies==0)
    s.life.seconds=s.life.seconds+45;Scriptorium.advance(s);assert(c.replies==1 and c.last.reply and not c.signal)
    assert(Notebook.reading(s.notes[#s.notes],t):find(t("rival."..s.opponents[1].id),1,true))
    expect(s,"chord_listen",nil,"chord_listened")
    s.life.seconds=21600-10;expect(s,"chord_strike",nil,"chord_sent")
    s.life.seconds=21600+44;Scriptorium.advance(s);assert(not c.last.reply and c.replies==1 and c.rings==2)
    s.field.logs=5;expect(s,"chord_pack",nil,"pack_full");s.field.logs=0;expect(s,"chord_pack",nil,"chord_packed")
    s.outside=true;expect(s,"scribe_return",nil,"scribe_away")
    s.life.seconds=12*3600;expect(s,"scribe_return",nil,"scribe_returned");assert(s.stock.binder==binder and c.deposit==0)
    expect(s,"scribe_return",nil,"scribe_bring");near(Atlas.load(s),0)
end
exercise(arts.rune);exercise(arts.enchant)
