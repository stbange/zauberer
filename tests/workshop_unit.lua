local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-8),a.." differs from "..b) end
local function equal(a,b) assert(a==b,tostring(a).." differs from "..tostring(b)) end
local function fresh(seed)
    return Campaign.birth(seed or 9,"research","comfort",{read=function()end})
end
local noon=Sky.position(45,80,12)
near(noon.altitude,45);near(noon.shadow,1);near(noon.azimuth,180)
near(noon.sunrise,6);near(noon.sunset,18)
assert(not Sky.position(45,80,0).shadow)
local s=fresh();local w,b=s.works,s.life
assert(Sky.read(s.world,7*86400).phase~=Sky.read(s.world,0).phase)
local n=#s.world.laws;CraftCatalog.extend(s.world);equal(#s.world.laws,n)
assert(not Workshop.law(s,"missing"))
local function act(id,value,want)
    local message=Campaign.act(s,id,value)
    equal(message,want)
end
local function guard() b.hydration=1;b.nutrition=1;b.exposure=0 end
act("reap",nil,"immature");act("plant",nil,"planted");act("plant",nil,"not_ready")
act("bed_pick",nil,"bed_picked");act("plant",nil,"planted");act("irrigate",nil,"watered")
act("shade",nil,"shade_set")
local noon_s=5*3600;b.seconds=noon_s;b.room=20
Workshop.elapse(s,600);assert(w.beds[1].stress>0 and w.beds[2].growth>0)
local shaded=w.beds[2].growth;act("shade",nil,"shade_set");b.seconds=noon_s
Workshop.elapse(s,600);assert(w.beds[2].growth>4*shaded)
w.beds[2].growth=109;w.beds[2].wet_h=25;act("reap",nil,"fine_crop");assert(#w.samples==1)
act("bed_pick",nil,"bed_picked");w.beds[1].growth=109;w.beds[1].wet_h=25;w.beds[1].stress=5000;act("reap",nil,"common_crop")
s.stock.water=0;act("irrigate",nil,"empty")
local press=Workshop.law(s,"preserve")
act("press","invalid","no_impression");w.glyph=press.sign;local voucher=Herbs.sample(s);voucher.age=180000;act("press",press.art,"spoiled")
voucher.age=15;b.charge=0;act("press",press.art,"no_charge");b.charge=1350000;act("press",press.art,"sealed")
local age=voucher.age;Workshop.elapse(s,100);equal(voucher.age,age);voucher.sealed=20;b.room=22;Workshop.elapse(s,80);near(voucher.age-age,60*2^(.7))
w.samples={};act("press",press.art,"no_specimen")
act("substrate","copper","prepared");act("glyph","?", "scribed");act("assemble","drive","no_impression")
act("glyph",Workshop.law(s,"drive").sign,"scribed");s.stock.binder=0;act("assemble","drive","empty")
s.stock.binder=8;act("assemble","drive","fitted");equal(w.wear,CraftCatalog.substrates.copper.cycles)
local old=b.charge;act("cell",nil,"cell_charged");near(old-b.charge,w.cell);act("cell",nil,"no_charge")
act("hand_bellows",nil,"bellows_working");local manual=b.airflow
w.stroke_seconds=0;act("drive",nil,"bellows_working");equal(b.airflow,manual)
act("linkage",nil,"link_set");equal(b.airflow,0);act("hand_bellows",nil,"unlinked");act("drive",nil,"unlinked")
act("wheel",nil,"unlinked");act("pump",nil,"unlinked");act("repair",nil,"repaired")
s.stock.binder=0;act("repair",nil,"empty");s.stock.binder=6
w.cell=0;act("drive",nil,"no_charge");w.cell=2;w.drive_seconds=100;Workshop.elapse(s,5);equal(w.drive_seconds,0)
w.cell=0;act("cell",nil,"cell_charged");s.stock.water=1
local sources=s.stock.water+w.well;act("wheel",nil,"water_lifted");near(s.stock.water,1.25)
near(s.stock.water+w.well,sources+12/43200)
s.stock.water=3;act("wheel",nil,"locked");s.stock.water=1
act("glyph",Workshop.law(s,"lift").sign,"scribed");act("assemble","lift","fitted");act("pump",nil,"pump_set")
local delivered=w.delivered;local charge=w.cell;Campaign.spend(s,65)
assert(w.delivered>delivered and w.cell<charge);w.cell=1;w.hourglass=60;Workshop.elapse(s,1);assert(not w.pump)
act("thermostat",nil,"need_anchor");s.tools.anchor=true;act("thermostat",nil,"thermostat_set")
b.room=1;b.fuel=0;b.lit=false;b.ritual_seconds=600;b.charge=3e6;s.stock.wood=4
Campaign.spend(s,30);assert(b.lit and b.fuel>.5 and s.stock.wood==3);b.room=18;Workshop.before(s);assert(not b.draft)
act("cutoff",nil,"cutoff_set");equal(w.cutoff,16);act("cutoff",nil,"cutoff_set");equal(w.cutoff,8)
act("thermostat",nil,"thermostat_set");b.lit=false;b.fuel=0
act("invite",nil,"no_answer");act("agree",nil,"no_answer")
act("read_name",nil,"name_copied");act("address",s.world.spirit,"address_set");act("invite",nil,"open_boundary")
local sign=Workshop.law(s,"invite").sign;act("boundary",sign,"boundary_set")
s.stock.grain=0;act("invite",nil,"no_offering");s.stock.grain=4
act("term","water","terms_set");act("invite",nil,"answered");act("agree",nil,"pact_signed")
act("invite",nil,"pact_exists");local contract=w.contract;Campaign.spend(s,90)
assert(w.contract<contract and w.contract>0);act("boundary","changed","boundary_set");equal(w.contract,0)
act("boundary",sign,"boundary_set");act("term","meal","terms_set");act("invite",nil,"answered")
act("agree",nil,"pact_signed");w.attendance=true;b.pot=Life.water(0,0);s.stock.water=1
b.oats=false;b.cooked=false;s.stock.grain=4;b.nutrition=.5;Workshop.before(s)
assert(b.pot.mass>.2 and b.oats);b.cooked=true;Workshop.before(s);equal(w.daily_meals,1);assert(b.nutrition>=.75)
b.charge=2;Workshop.elapse(s,5);equal(w.contract,0);act("dismiss",nil,"dismissed")
b.pot=Life.water(.3,70);act("lift_pot",nil,"wrist");assert(b.injury>0)
b.pot=Life.water(.3,20);act("lift_pot",nil,"pot_safe");act("not_an_action",nil,"not_ready")
-- Recover legacy checkpoints missing all workshop keys.
local scratch={};local store={read=function(k)return scratch[k] end,write=function(k,v)scratch[k]=v;return true end}
s.works=nil;s.world.orbit=nil;s.version=1;assert(Campaign.persist(s,store));s=Campaign.resume(store)
assert(s.works and s.world.orbit and s.version==2)
local next_run=Campaign.birth(s.world.seed,"research","comfort",store);assert(next_run.world.seed~=s.world.seed)
local dawn=Sky.read(s.world,0)
assert(Notebook.reading({kind="sky_read",value="24.1,200.5,11.3"},function(k)return Words[k] end):find("24.1",1,true))
-- The regulator uses finite logs, can run out, and can be taken off by hand.
local home=fresh(40);home.tools.anchor=true;home.works.autoheat=true;home.life.hydration=1;home.life.nutrition=1
home.life.ritual_seconds=21600;home.life.charge=5e6;home.stock.wood=3;home.stock.tinder=4
Campaign.spend(home,21600);assert(home.stock.wood<3 and home.life.ritual_seconds==0)
local poor=fresh(40);poor.tools.anchor=true;poor.works.autoheat=true;poor.stock.wood=0;poor.life.charge=0
Campaign.spend(poor,1800);assert(not poor.life.lit and poor.life.room<home.works.cutoff)

-- Persist whole leaves without losing an observation across retries or a newer recovery slot.
local book=fresh(999);local files={}
local disk={read=function(k)return files[k] end,write=function(k,v)files[k]=v;return true end}
for n=1,180 do Practice.note(book,"observation",tostring(n)) end
assert(not Campaign.persist(book,{read=disk.read,write=function()return false end}))
assert(Campaign.persist(book,disk));assert(#book.volumes==7 and Notebook.count(book)==180)
book=Campaign.resume(disk);assert(#book.notes==12)
for n=1,180 do equal(Notebook.recent(book,n,disk).value,tostring(181-n)) end
assert(not Notebook.recent(book,181,disk))
local first=files.living_a;Practice.note(book,"observation","181");assert(Campaign.persist(book,disk))
files.living_recovery=files.living_b;files.living_b="damaged";equal(Campaign.resume(disk).rev,2)
files.living_recovery=first;equal(Campaign.resume(disk).rev,1)
local data=Codec.save(12);equal(data:sub(3,10),"03630114")
