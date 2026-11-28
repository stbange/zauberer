local values={}
local store={read=function(k)return values[k]end,write=function(k,v)values[k]=v;return true end}
local s=Campaign.birth(187,"research","comfort",store)
local w,b=s.works,s.life
local function act(id,msg) local got=Campaign.act(s,id);assert(got==msg,got.." / "..msg) end
local function close(a,b) assert(math.abs(a-b)<1e-7,a.." vs "..b) end
act("dress","unhurt");close(Life.trail_speed(b),1.35)
Life.injure(b,"strain",43200);close(Life.trail_speed(b),.85)
s.stock.water=.08;local linen=s.stock.linen
act("dress","dressing_short");assert(s.stock.linen==linen);s.stock.water=.3;s.stock.linen=0
act("dress","dressing_short");close(s.stock.water,.3)
s.stock.linen=linen;act("dress","dressed");act("dress","dressing_sound");assert(s.stock.linen==linen-1)
close(Atlas.capacity(s),2.7);close(Life.trail_speed(b),1.12);assert(Life.supported(b))
Life.injure(b,"scald",172800);assert(not Life.supported(b) and b.wound=="scald")
Life.injure(b,"strain",43200);assert(b.wound=="scald")
s.stock.water=1.6;b.support=15
act("prime","unsteady_pour");close(s.batch.water,.19);close(s.batch.spill,.01);assert(not Life.supported(b))
act("clean","cleaned");act("prime","unsteady_pour");close(s.batch.water,.18);close(s.batch.spill,.02)
act("clamp","clamp_fitted");act("clean","cleaned");act("prime","poured")
close(s.batch.water,.2);close(s.batch.spill,0);act("clamp","clamp_free")
b.injury=1;b.wound="strain";b.room=16;Campaign.spend(s,2)
assert(b.injury==0 and b.wound==nil and not Life.supported(b))
assert(Campaign.persist(s,store));local old=Campaign.resume(store);old.stock.linen=nil;Workshop.install(old)
assert(old.stock.linen==2);old.stock.linen=0;Workshop.install(old);assert(old.stock.linen==0)
for _,note in ipairs(s.notes) do assert(type(Notebook.reading(note,function(k)return assert(Words[k],k)end))=="string") end
