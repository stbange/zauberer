local function fresh()
    local s=Campaign.birth(42,"research","comfort",{read=function() end})
    s.x,s.z=Household.x,Household.z
    s.life.room=15;s.life.hydration=.42;s.life.nutrition=.40;s.stock.water=2
    return s,s.works.serving
end
local function close(a,b) assert(math.abs(a-b)<.000001,tostring(a).." vs "..tostring(b)) end
local s,d=fresh()
local function take(id,value,result) local msg=Household.act(s,id,value);assert(msg==result,tostring(msg)) end
take("wind_server",nil,"bare_stand");take("arm_server",nil,"bare_stand")
take("hand_serve","porridge","stand_empty");take("hand_serve","?", "stand_empty")
take("fill_crock",nil,"cold_crock");take("fit_server",nil,"no_impression")
s.works.glyph=Workshop.law(s,"sustain").sign;s.stock.binder=0;take("fit_server",nil,"empty")
s.stock.binder=3;take("fit_server",nil,"server_fitted");assert(d.mounted=="clay")
local before=s.life.charge;take("wind_server",nil,"server_wound");close(d.charge,480);close(before-s.life.charge,480)
take("wind_server",nil,"no_charge")
s.stock.water=0;take("fill_carafe",nil,"empty");s.stock.water=2
for i=1,3 do take("fill_carafe",nil,"carafe_filled") end
take("fill_carafe",nil,"carafe_full");close(s.stock.water,1.4);close(d.water,.6)
s.life.pot=Life.water(.25,84);s.life.cooked=true;s.life.oats=true
local thermal=s.life.pot.energy;take("fill_crock",nil,"crock_filled");take("fill_crock",nil,"crock_full")
close(s.life.pot.energy,thermal*.13/.25);assert(not s.life.cooked and not s.life.meal)
local duplicate=Codec.load(Codec.save(s));local man=duplicate.works.serving
local hydration,nutrition=s.life.hydration,s.life.nutrition
assert(Household.act(duplicate,"hand_serve","water")=="serving_read")
assert(Household.act(duplicate,"hand_serve","porridge")=="serving_read")
take("arm_server",nil,"contact_set");s.outside=true
Campaign.spend(s,90);assert(d.charge==480 and d.water>.59)
s.outside=false;s.x=2;Campaign.spend(s,70);close(d.charge,480)
s.x=Household.x;Campaign.spend(s,11);close(d.charge,436);close(d.elapsed,11)
local files={};local disk={read=function(k)return files[k] end,write=function(k,v)files[k]=v;return true end}
assert(Campaign.persist(s,disk));s=assert(Campaign.resume(disk));d=s.works.serving
Campaign.spend(s,49);Campaign.spend(duplicate,220)
close(s.life.hydration,duplicate.life.hydration);close(s.life.nutrition,duplicate.life.nutrition)
close(s.life.hydration,hydration+.22-220/96000);close(s.life.nutrition,nutrition+.25-220/150000)
close(d.water,.4);close(d.porridge,0);close(d.charge,240);assert(d.wear==6);assert(s.life.meal)
assert(d.last.by=="ward" and man.last.by=="hand" and d.last.grams==120 and d.last.joules==120)
assert(Notebook.reading(d.last,function(k)return assert(Words[k]) end):find("120",1,true))
Campaign.spend(s,3);assert(d.cycle=="water")
s.outside=true;Campaign.spend(s,10);close(d.elapsed,0);assert(not d.cycle);close(d.charge,228)
s.outside=false;Campaign.spend(s,6);take("hand_serve","water","serving_read")
assert(not d.cycle);take("arm_server",nil,"contact_set");assert(not d.armed)
s.life.cooked=true;s.life.oats=true;s.life.pot=Life.water(.25,85);take("fill_crock",nil,"crock_filled")
d.age=43200;d.armed=true;d.water=0;s.life.nutrition=.3;assert(Household.before(s));Household.elapse(s,1);close(d.porridge,0);assert(not d.cycle)
d.wear=0;assert(not Household.before(s));d.wear=1;d.charge=2;assert(not Household.before(s));d.charge=480;assert(not Household.before(s))
-- A simultaneous pact and a lift pay separate costs, including the stroke on the final second.
local p=fresh();p.stock.water=0
local w=p.works;w.keeper_clock=30;w.contract=30;w.term="water";w.pump=true;w.cell=100;w.hourglass=30
local energy=p.life.charge;Workshop.elapse(p,30);close(p.stock.water,.50);close(w.cell,100-.25*9.81*8/.4)
close(p.life.charge,energy-360);close(w.contract,0);close(w.keeper_clock,0);close(w.hourglass,0)
w.serving=nil;w.keeper_clock=nil;w.contract=300;w.hourglass=13;Household.install(w);close(w.keeper_clock,13);close(w.hourglass,0)
-- The cook can prepare the tower pot during a journey. Eating requires the mage to be home.
p.outside=true;w.term="meal";w.attendance=true;p.life.nutrition=.4;p.life.cooked=true;p.life.oats=true;p.life.pot=Life.water(.25,85)
Workshop.before(p);assert(p.life.cooked and not p.life.meal);p.outside=false;Workshop.before(p);assert(p.life.meal and w.daily_meals==1)
