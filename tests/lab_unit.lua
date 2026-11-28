local function equal(a,b) assert(a==b,tostring(a).." != "..tostring(b)) end
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-7),a.." != "..b) end
local function tr(k) return assert(Words[k],k) end
local function stock()
    local data={}
    return {read=function(k)return data[k] end,write=function(k,v)data[k]=v;return true end}
end
local store=stock()
local function run(seed)
    local s=Campaign.birth(seed or 712,"research","comfort",store)
    s.tools.condenser=true;s.connected=true;s.life.lit=true;s.life.fuel=2
    return s
end
local p,t=Lab.atmosphere(0);near(p,101.325,.001);near(t,100,.02)
local p2,t2=Lab.atmosphere(1000);assert(p2<p and t2<t and t2>95)
local thermal=run()
local vap,cond,bt,seconds=Lab.transfer(thermal,.25,.05,20)
local _,boil=Lab.atmosphere(thermal.world.elevation)
near(bt,boil);near(vap,.05);near(cond,.05)
near(thermal.batch.energy,.25*4180*(boil-20)+.05*2256000)
near(thermal.batch.wood*16000000*.40,thermal.batch.energy)
equal(seconds,math.ceil(thermal.batch.energy/1500))
equal(Lab.transfer(thermal,0,0,20),0)
thermal.life.fuel=.001;local before=thermal.batch.energy
local v,c,h=Lab.transfer(thermal,.25,.05,20)
equal(v,0);equal(c,0);assert(h>20 and h<boil);near(thermal.batch.energy-before,6400)
near(thermal.life.fuel,0);assert(Lab.flame(thermal)=="flame_set");equal(thermal.lab.setting,3)
Lab.flame(thermal);Lab.flame(thermal);equal(thermal.lab.setting,2)

local function assemble(s,high,reverse,pour)
    local order=s.world.laws[2].order
    equal(Campaign.act(s,"prime"),pour or "poured")
    for i=1,2 do
        local key=order[reverse and 3-i or i]
        equal(Campaign.act(s,"sample",{material=key,high=high}),"weighed")
    end
    equal(Campaign.act(s,"collect"),"early_cut");Campaign.act(s,"swap")
    equal(Campaign.act(s,"collect"),"late_cut")
    local law=s.world.laws[2]
    equal(Campaign.act(s,"mix",law.fraction),"mixed")
    for i=1,law.turns do Campaign.act(s,"shake") end
end
local a,b=run(),run()
assemble(a,true,false);assemble(b,true,false)
equal(Campaign.act(a,"redistil"),"blue_ring")
equal(Campaign.act(b,"heat_measure"),"heating")
equal(Campaign.act(b,"shake"),"not_ready")
assert(b.batch.stage==3 and b.batch.target_yield>0 and b.batch.second_temp>1)
assert(Campaign.persist(b,store));b=assert(Campaign.resume(store))
equal(Campaign.act(b,"redistil"),"blue_ring")
near(a.batch.yield,b.batch.yield);near(a.batch.energy,b.batch.energy);near(a.batch.spill,b.batch.spill)
near(a.batch.residue+a.batch.collected[1]+a.batch.collected[2]+a.batch.yield+a.batch.spill,a.batch.mass+.005)
assert(a.notes[#a.notes].tag=="trial" and Notebook.title(a.notes[#a.notes],tr):find("Trial",1,true))
local entry=a.notes[#a.notes];assert(Notebook.reading(entry,tr):find("kJ",1,true))
local older={kind=entry.kind,value=entry.value};assert(not Notebook.reading(older,tr):find("kJ",1,true))
local low,reverse=run(),run()
assemble(low,false,false);assemble(reverse,true,true)
equal(Campaign.act(low,"redistil"),"clouded");equal(Campaign.act(reverse,"redistil"),"clouded")
assert(a.batch.yield>low.batch.yield and a.batch.yield>reverse.batch.yield)
-- Reproduction is independent of whether the original source has been found.
local wounded=run();Life.injure(wounded.life,"strain",43200);assemble(wounded,true,false,"unsteady_pour")
equal(Campaign.act(wounded,"redistil"),"blue_ring");assert(wounded.batch.yield<a.batch.yield)
local batch=wounded.batch
near(batch.yield+batch.spill+batch.residue+batch.collected[1]+batch.collected[2],batch.mass+batch.hand_spill+.005)
local old=a.batch;Campaign.act(a,"clean");a.life.lit=true;a.life.fuel=2;Campaign.act(a,"ice_jacket")
assemble(a,true,false);equal(Campaign.act(a,"redistil"),"blue_ring")
equal(a.experiments[2].tag,"confirmation");equal(#a.experiments,2)
assert(old~=a.batch)

local hot=run();hot.lab.coolant=Life.water(1.15,62);hot.stock.water=3
local order=hot.world.laws[2].order
for _,key in ipairs(order) do Campaign.act(hot,"sample",{material=key,high=true}) end
Campaign.act(hot,"prime");hot.life.fuel=.001
equal(Campaign.act(hot,"collect"),"heat_lost")
hot.life.fuel=1;hot.life.lit=true
equal(Campaign.act(hot,"heat_measure"),"heating")
equal(Campaign.act(hot,"collect"),"warm_jacket")
near(hot.batch.spill,.06);near(hot.batch.collected[1],0)
equal(Campaign.act(hot,"decant"),"empty_receiver")
hot.tools.condenser=false;equal(Campaign.act(hot,"ice_jacket"),"missing_tool")
hot.tools.condenser=true;equal(Campaign.act(hot,"ice_jacket"),"jacket_packed")
Campaign.act(hot,"swap");equal(Campaign.act(hot,"collect"),"late_cut")
equal(Campaign.act(hot,"decant"),"decanted");near(hot.batch.spill,.07);near(hot.batch.collected[2],.08)
Campaign.act(hot,"mix",2);hot.tools.condenser=false;equal(Campaign.act(hot,"redistil"),"missing_tool")
hot.tools.condenser=true;hot.connected=false;equal(Campaign.act(hot,"redistil"),"disconnected")
hot.connected=true;hot.life.lit=true;hot.life.fuel=.0001;equal(Campaign.act(hot,"redistil"),"heat_lost")

local sources=run();sources.stock.emberseed_fine=1
Lab.receive(sources,"emberseed_fine",2,"garden");Lab.receive(sources,"emberseed_fine",1,"garden")
Lab.receive(sources,"emberseed_fine",1,"frontier.magic")
equal(Lab.material(sources,"emberseed_fine"),"tower")
for i=1,3 do equal(Lab.material(sources,"emberseed_fine"),"garden") end
equal(Lab.material(sources,"emberseed_fine"),"frontier.magic")
equal(Lab.material(sources,"emberseed_fine"),nil)
for _,id in ipairs({"folio","plate","register"}) do
    equal(Campaign.act(sources,"quote",id),"quotation")
    local note=sources.notes[#sources.notes];assert(Notebook.title(note,tr):find("Quotation",1,true))
    local writing=Notebook.reading(note,tr);assert(#writing>30)
    if id=="register" then
        local diagram=sources.world.laws[3].geometry;diagram.radius=900
        equal(Notebook.reading(note,tr),writing)
    end
    equal(Campaign.act(sources,"quote",id),"already_copied")
end
equal(Campaign.act(sources,"quote","unknown"),"not_ready")
sources.batch.energy=nil;sources.batch.lots=nil;sources.batch.stage=1;Lab.install(sources)
near(sources.batch.vapour,.3*sources.batch.water)
