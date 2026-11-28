local function birth()
    return Campaign.birth(42,"research","comfort",{read=function()end})
end
local function near(a,b) assert(math.abs(a-b)<1e-5,tostring(a).." / "..b) end
local function cast(s)
    local law=s.world.laws[1]
    s.spell={}
    for i,key in ipairs(law.order) do s.spell[i]={class=key,value=law[key]} end
    assert(Practice.cast(s,true,1)=="cast_ok")
end
local s=birth()
local p=s.priority
assert(Priority.act(s,"unrelated")==nil and Priority.act(s,"calorimeter_fill",50)=="not_ready")
assert(Priority.act(s,"priority_file")=="not_ready")
local stock=s.stock.water
s.stock.water=0;assert(Priority.act(s,"calorimeter_fill",100)=="empty");s.stock.water=stock
assert(Campaign.act(s,"calorimeter_fill",100)=="calorimeter_filled")
near(p.rinse_kg,.25);near(p.rinse_j,Life.water(.25,20).energy)
local old_serial=p.sample.serial
assert(Campaign.act(s,"calorimeter_fill",100)=="calorimeter_filled")
Priority.observe(s,{serial=old_serial},0);assert(not p.shots.small)
cast(s);Campaign.spend(s,2);assert(p.sample and not p.shots.small)
local restored=Codec.load(Codec.save(s))
Campaign.spend(restored,3);assert(not restored.priority.sample)
Campaign.spend(s,3);near(s.priority.shots.small.joules,1000)
near(restored.priority.shots.small.final,4+1000/418)
s.outside=true
assert(Priority.act(s,"calorimeter_fill",250)=="not_ready")
assert(Priority.act(s,"priority_file")=="priority_more")
assert(Priority.act(s,"priority_collect")=="priority_no_prize")
s.outside=false
assert(Campaign.act(s,"calorimeter_fill",250)=="calorimeter_filled")
cast(s);Campaign.spend(s,5)
near(p.rinse_kg,.45);near(s.stock.water,stock-.45)
near(p.shots.large.final,4+1000/1045)
local notek=s.notes[#s.notes]
assert(Notebook.reading(notek,function(k)return assert(Words[k],k) end):find("1000.0 J",1,true))
s.outside=true
local j=p.shots.large.joules;p.shots.large.joules=995
assert(Priority.act(s,"priority_file")=="priority_more");p.shots.large.joules=j
local supply=s.stock.binder
assert(Campaign.act(s,"priority_file",nil,5)=="priority_received" and p.due and not p.filed)
local after=Codec.load(Codec.save(s))
Campaign.continue(s,85);Campaign.continue(after,85)
assert(p.first==0 and p.filed==after.priority.filed)
assert(Priority.act(s,"priority_file")=="priority_already")
assert(Campaign.act(s,"priority_collect")=="priority_paid" and s.stock.binder==supply+1)
assert(Campaign.act(s,"priority_collect")=="priority_no_prize")

local lag=birth()
local first=lag.opponents[1]
first.supplies=0
Priority.rival(lag,first,1,10800)
assert(not lag.priority.crews[first.id].shots.small)
first.supplies=4
Priority.rival(lag,first,1,lag.priority.opened)
assert(first.supplies==4)
for i=1,3 do Priority.rival(lag,first,i,i*10800) end
assert(first.supplies==3 and lag.priority.first==first.id and lag.priority.first_at==32400)
assert(not Priority.headline(lag,function(k)return Words[k] end,
    function(k,...)return string.format(Words[k],...)end):find("blank",1,true))
lag.outside=true;lag.priority.shots=Codec.load(Codec.save(p.shots));lag.life.seconds=32500
assert(Campaign.act(lag,"priority_file")=="priority_received")
assert(lag.priority.first==first.id and Priority.act(lag,"priority_collect")=="priority_no_prize")
assert(lag.priority.crews[first.id].binder==1 and lag.priority.collected)

local tie=birth()
tie.life.seconds=32400;tie.priority.shots=Codec.load(Codec.save(p.shots));tie.priority.due=32400
Atlas.advance(tie,32400)
assert(tie.priority.first==0 and tie.priority.first_at==32400)
local later=tie.opponents[2]
local supplies=later.supplies
Priority.rival(tie,later,1,40000);Priority.rival(tie,later,2,42000)
Priority.rival(tie,later,2,44000);Priority.rival(tie,later,3,45000)
assert(tie.priority.crews[later.id].filed and later.supplies==supplies)

local ui={run=s}
local menus={}
local t=function(key)return assert(Words[key],key) end
local fmt=function(key,...)return string.format(t(key),...) end
Priority.attach(menus,ui,t,fmt,function(...)return {...}end)
local _,body,opts=menus.calorimeter();assert(#opts==2 and body:find("250 g",1,true))
local _,board,actions=menus.priority_board();assert(#actions==2 and board:find("winter tower",1,true))
local legacy=birth();legacy.priority=nil;legacy.life.seconds=72000
Priority.install(legacy);Priority.install(legacy);assert(legacy.priority.opened==72000)
