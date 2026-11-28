local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-6),tostring(a).." / "..b) end
local function mage(seed) return Campaign.birth(seed,"research","comfort",{read=function()end}) end
local function call(s,id,v,expected) local msg,seconds=Observatory.act(s,id,v);assert(msg==expected,tostring(msg).." / "..expected);return seconds end
local alt,az=Observatory.horizontal(0,-90,0);near(alt,0);near(az,90)
alt,az=Observatory.horizontal(51,0,10);near(alt,49);near(az,180)
alt,az=Observatory.horizontal(51,180,90);near(alt,51);near(az,0)
local cases={}
for seed=1,32 do
    local s=mage(seed)
    local l=s.world.laws[s.world.alidade_law]
    cases[l.art]=s;assert(l.target=="star_alidade" and World.index(s.world.laws))
end
assert(cases.rune and cases.enchant)
local older=mage(9);local earlier=older.world.laws[older.world.alidade_law]
earlier.reference=nil;earlier.star=1;earlier.turn_s=nil;earlier.family="drive";Observatory.install(older);assert(Observatory.star(older).name=="warden")
local rune=cases.rune.world.laws[cases.rune.world.alidade_law]
local enchanted=cases.enchant.world.laws[cases.enchant.world.alidade_law]
assert(World.signature(rune)==World.signature(enchanted))
local variant=Codec.load(Codec.save(rune));variant.turn_s=nil;variant.turn_ms=86164090.5
assert(World.signature(variant)==World.signature(rune));variant.turn_ms=86400000
assert(World.signature(variant)~=World.signature(rune));variant.turn_ms=86164090.5;variant.sense="east"
assert(World.signature(variant)~=World.signature(rune));variant.turn_ms=0;assert(not pcall(World.signature,variant))
local old_star=Observatory.star(cases.rune)
for _,source in ipairs(Observatory.stars) do assert(source~=old_star) end
local function calibrate(s)
    s.life.seconds=16*3600;s.life.shutters=false
    local v=Observatory.sight(s);assert(v.dark and v.alt>0)
    s.scope.hour=v.hour;s.scope.dec=Observatory.star(s).dec
    call(s,"star_observe",nil,"star_centered");return s.notes[#s.notes]
end
local t=function(k)return assert(Words[k],k) end
local fmt=function(k,...)return string.format(t(k),...) end
for art,s in pairs(cases) do
    local w,a=s.world,s.scope;local l=w.laws[w.alidade_law]
    local count=#w.laws;Observatory.extend(w);assert(#w.laws==count)
    local first=Observatory.sidereal(w,0)
    near(Observatory.sidereal(w,Observatory.sidereal_day),first)
    near((Observatory.sidereal(w,86400)-first)%24,.0657098,.000002)
    assert(Observatory.act(s,"unrelated")==nil)
    call(s,"star_fit",nil,"star_no_reference");call(s,"star_engage",nil,"star_unavailable")
    s.life.shutters=true;call(s,"star_observe",nil,"star_shutter")
    s.life.seconds=5*3600;s.life.shutters=false;call(s,"star_observe",nil,"star_day")
    call(s,"star_hour",2,"not_ready");call(s,"star_hour",-1,"star_turned");near(a.hour,359)
    call(s,"star_dec",-10,"star_turned");a.dec=90;call(s,"star_dec",1,"star_turned");near(a.dec,90)
    call(s,"star_art","xyz","not_ready")
    s.life.seconds=16*3600;call(s,"star_observe",nil,"star_miss")
    local note=calibrate(s)
    assert(Notebook.reading(note,t):find(t("star."..note.value),1,true))
    call(s,"star_fit",nil,"star_unfinished")
    call(s,"star_art",art=="rune" and "enchant" or "rune","star_plate_ready")
    if a.art=="enchant" then call(s,"star_second","ring","star_word_first") end
    call(s,"star_first",a.art=="rune" and l.sign or l.word,"star_set")
    call(s,"star_second",a.art=="rune" and l.bearing or l.focus,"star_set")
    call(s,"star_fit",nil,"star_inert");assert(s.stock.binder==1 and not a.fitted)
    assert(#Notebook.reading(s.notes[#s.notes],t)>5)
    call(s,"star_art",art,"star_plate_ready");call(s,"star_first","wrong","not_ready")
    call(s,"star_first",art=="rune" and l.sign or l.word,"star_set")
    call(s,"star_second",art=="rune" and l.bearing or l.focus,"star_set")
    s.stock.binder=0;call(s,"star_fit",nil,"empty");s.stock.binder=1
    call(s,"star_fit",nil,"star_fitted");call(s,"star_fit",nil,"star_fitted")
    assert(a.fitted and s.discoveries.sidereal and s.stock.binder==0)
    s.life.charge=1;call(s,"star_engage",nil,"no_charge");s.life.charge=2500
    local ready=s.life.seconds;call(s,"star_engage",nil,"star_tracking");near(s.life.charge,1420)
    call(s,"star_hour",1,"star_clutched");call(s,"star_engage",nil,"star_unavailable")
    s.life.seconds=ready+10;near(Observatory.travel(s),0)
    s.life.seconds=ready+30+1800
    near((Observatory.hour(s)-a.hour)%360,1800*360/86164.0905)
    near(Observatory.sight(s).error,Observatory.sight(Codec.load(Codec.save(s))).error)
    call(s,"star_release",nil,"star_released");near(a.spent_j,90);near(s.life.charge,2410)
    call(s,"star_release",nil,"not_ready")
    local start_hour=a.hour;call(s,"star_engage",nil,"star_tracking")
    s.life.seconds=s.life.seconds+30+21600+40;Observatory.settle(s)
    assert(not a.start);near(a.spent_j,1170);near((a.hour-start_hour)%360,21600*360/Observatory.sidereal_day)
    call(s,"star_wait",nil,"star_waited")
    s.outside=true;call(s,"star_observe",nil,"not_ready");s.outside=false
    local unchanged=Codec.save(a);Observatory.install(s);assert(Codec.save(a)==unchanged)
    local modes={};local last
    local function btn(name,fn)return {name=name,fn=fn}end
    local function action(id,_,val)return btn(id,function()Observatory.act(s,id,val)end)end
    ObservatoryUI.attach(modes,{run=s},t,fmt,function(id)return btn(id,function()last=id end) end,action,btn,function(id)last=id end,
        function(id,v)Observatory.act(s,id,v) end)
    for _,id in ipairs({"star_sight","star_hour","star_dec","star_chart","clockwork","star_first","star_second","star_drawing"}) do
        local title,body,options=modes[id]();assert(#title>1 and #body>1)
        if id=="star_hour" or id=="star_dec" or id=="star_first" or id=="star_second" then options[1].fn() end
    end
    assert(last=="clockwork")
    local h=Observatory.hour(s);call(s,"star_engage",nil,"star_tracking")
    local _,description=modes.star_sight();assert(description:find("Drive engaged",1,true))
    s.life.shutters=true;_,description=modes.star_sight();assert(description:find("blocks",1,true))
    s.life.shutters=false;s.life.seconds=5*3600;_,description=modes.star_sight();assert(description:find("against this sky",1,true))
    a.start=nil;calibrate(s);_,description=modes.star_sight();assert(description:find("Toward the pole",1,true))
    assert(h>=0)
end
