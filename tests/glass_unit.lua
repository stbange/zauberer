local g=assert(Packs.by_id.glasswright)
local function near(x,y) assert(math.abs(x-y)<1e-7,tostring(x).." is not "..tostring(y)) end
local function catalog(key) return assert(Words[key],key) end
local function birth(seed) return Campaign.birth(seed,"research","comfort",{read=function()end}) end
local s=birth(615544448);local p=s.packs.glasswright
local a=Packs.law(s,g.id,"breath");local b=Packs.law(s,g.id,"seal")
local function act(name,value,expected)
    local msg,seconds=Campaign.act(s,"glasswright."..name,value);assert(msg==expected,msg.." / "..expected)
    return seconds
end
local function inside() s.outside=false;s.x,s.z,s.yaw=g.point.x,-2.7,0 end
local function outside() s.outside=true;s.trip=s.trip+1 end
local function compose()
    s.spell={}
    for _,class in ipairs(a.order) do s.spell[#s.spell+1]={class=class,value=a[class]} end
end
-- Director's axes repeat every half-turn. Changing the light source or the cost of the spell does not change its effect.
local alias=Codec.load(Codec.save(a));alias.axis_deg=a.axis_deg-180;alias.draw_watts=8
assert(World.signature(alias)==World.signature(a));alias.rotation_mdeg=nil;alias.axis_deg=alias.axis_deg+15
assert(World.signature(alias)~=World.signature(a));alias.rotation_mdeg=1
assert(not pcall(World.signature,alias));alias.axis_deg=.0003;alias.rotation_mdeg=nil;assert(not pcall(World.signature,alias))
local shapes,arts,rotations={},{},{}
for seed=1,70 do
    local t=birth(seed);local short=Packs.law(t,g.id,"breath");local long=Packs.law(t,g.id,"seal")
    shapes[long.device]=true;arts[long.art]=true;rotations[short.rotation_mdeg]=true
    assert((short.rotation_mdeg+long.rotation_mdeg)%180000==0 and World.index(t.world.laws))
end
assert(shapes.sheaf and shapes.fish and shapes.crown and arts.rune and arts.enchant and rotations[135000] and rotations[45000])
assert(not g.component(s,"gesture") and #Packs.components(s,"focus")==3)
inside();act("lesson",nil,"not_ready");outside();act("leaf",nil,"not_ready");act("quarry",nil,"empty")
act("deliver",nil,"glass_no_proof");act("turn",0,"not_ready");act("lesson",nil,"glass_lesson");act("lesson",nil,"already_copied")
assert(s.stock.clearspar==3 and s.lots.clearspar[1].origin=="glass.gift" and #g.component(s,"gesture")==3)
assert(#Packs.components(s,"gesture")==6 and g.component(s,"ingredient")=="clearspar")
act("quarry",nil,"empty");outside();act("quarry",nil,"glass_quarried");assert(s.stock.clearspar==5)
inside();near(act("leaf",nil,"glass_leaf"),75);act("leaf",nil,"already_copied")
assert(#Packs.components(s,"focus")==6 and #Packs.components(s,"word")==6 and not g.component(s,"socket"))
assert(Notebook.reading(s.notes[#s.notes],catalog):find(Words["part."..a.focus],1,true))
-- External packs can interleave an existing choice with more than one new choice.
local many={"unweave","kindle"}
for i=1,60 do many[#many+1]="fixture"..i end
Packs.register({id="glass_test",component=function()return many end})
local words=Packs.components(s,"word");assert(#words==66 and words[66]=="fixture60" and words[4]=="unweave")
Packs.ordered[#Packs.ordered]=nil;Packs.by_id.glass_test=nil
local store={data={}}
function store.read(k)return store.data[k]end
function store.write(k,v)store.data[k]=v;return true end
assert(Campaign.persist(s,store));local copy=Campaign.resume(store)
assert(copy.packs.glasswright~=p and #Packs.components(copy,"word")==6 and #Packs.components(copy,"gesture")==6)
s.life.seconds=5*3600;s.life.shutters=false;local daylight,left,right=g.read(s,p)
assert(daylight>10);near(daylight,left);near(left,right)
s.life.shutters=true;near(g.read(s,p),0);act("trace",nil,"glass_dark")
s.stock.tinder=0;act("light",nil,"empty");s.stock.tinder=2;act("light",nil,"glass_lit");act("light",nil,"already_lit")
local source=g.read(s,p);near(source,50);act("turn",45,"glass_turned");local _,ref,dev=g.read(s,p);near(ref,25);near(dev,25)
act("trace",nil,"glass_no_null");act("turn",180,"not_ready");act("turn","45","not_ready");act("turn",13,"not_ready")
act("cast",nil,"incomplete");act("screen",nil,"glass_closed");assert(not g.target(s));near(g.read(s,p),0)
compose();act("cast",nil,"sight");act("screen",nil,"glass_open")
compose();s.life.charge=119;act("cast",nil,"no_charge");near(s.life.charge,119)
s.life.charge=1000;compose();act("cast",nil,"glass_breath");near(s.life.charge,880);near(g.axis(s,p),45)
act("turn",135,"glass_turned");_,ref,dev=g.read(s,p);near(ref,25);near(dev,0)
act("record",nil,"glass_recorded");assert(Notebook.reading(s.notes[#s.notes],catalog):find("25.0 lx",1,true))
act("trace",nil,"glass_traced");assert(p.rubbing.device=="crown" and p.rubbing.angle==135)
assert(Notebook.reading(s.notes[#s.notes],catalog):find(Words["glass.device.crown"],1,true));act("trace",nil,"already_copied")
act("watch",nil,"glass_watched");Campaign.spend(s,10);near(g.axis(s,p),0);_,ref,dev=g.read(s,p);near(ref,dev)
act("mount","rune","glass_blank");act("mark","incorrect","not_ready");act("mark",b.sign,"scribed")
s.stock.binder=0;act("mount",b.art,"empty");s.stock.binder=4
act("mount",b.art=="rune" and "enchant" or "rune","no_impression")
s.life.charge=359;act("mount",b.art,"no_charge");s.life.charge=500
near(act("mount",b.art,"glass_seal"),45);near(s.life.charge,140);near(g.axis(s,p),135)
act("turn",45,"glass_turned");_,ref,dev=g.read(s,p);near(ref,25);near(dev,0)
Campaign.spend(s,180);near(g.axis(s,p),0);Campaign.spend(s,901);near(g.read(s,p),0)
p.tapers=0;act("light",nil,"empty");act("undefined",nil,"not_ready")
outside();local old=s.stock.binder;act("deliver",nil,"glass_paid");near(s.stock.binder,old+2);near(p.tapers,1)
act("deliver",nil,"glass_no_proof")
-- Read the same archived lesson when its pack is dormant.
local active=Packs.by_id[g.id];Packs.by_id[g.id]=nil
assert(Notebook.reading(s.notes[1],catalog):find(Words["part."..a.gesture],1,true))
Packs.by_id[g.id]=active
