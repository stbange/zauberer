local function near(a,b,eps) assert(math.abs(a-b)<(eps or 1e-7),a.." vs "..b) end
local function fresh() return Campaign.birth(58,"research","comfort",{read=function()end}) end
local s=fresh()
local w,b,law=s.works,s.life,s.world.laws[3]
local function act(action,expect)
    local m,n=Campaign.act(s,action);assert(m==expect,m.." vs "..expect);return n
end
local allotment=Atlas.woodlot(s);assert(s.field.woodlot==nil)
act("woodlot","empty");s.outside=true;s.life.injury=1200
near(Atlas.capacity(s),2.2);s.life.support=30;near(Atlas.capacity(s),2.7);s.life.support=0
for i=1,3 do act("woodlot","wood_packed") end
act("woodlot","pack_full");near(Atlas.load(s),1.8);near(Atlas.woodlot(s),allotment-3)
local logs=s.stock.wood;Atlas.unload_wood(s);near(s.stock.wood,logs+3);near(Atlas.load(s),0)
s.field.woodlot=0;act("woodlot","empty");s.outside=false;s.life.injury=0;near(Atlas.capacity(s),3)
local outside=Sky.air(s.world,0)
assert(outside<0 and Sky.air(s.world,8*3600)>outside and Sky.air(s.world,180*86400)>outside+15)
local base=s.world.elevation;s.world.elevation=base+500;near(Sky.air(s.world,0),outside-3.25);s.world.elevation=base
for _,closed in ipairs({false,true}) do
    local air=Life.start();air.shutters=closed;air.room=20;air.pot=Life.water(0,0)
    local ua=closed and 9 or 38;near(Life.conductance(air),ua)
    Life.spend(air,3600,false);near(air.room,-9+29*math.exp(-ua*3600/120000))
end
-- The room starts in equilibrium with outdoors, so its only net exchange on
-- this single step is with the pot. Escaped steam carries its full enthalpy.
local function thermal_step(room,pot)
    local body=Life.start();body.room=room;body.outdoor=room;body.pot=pot
    local initial=pot.energy
    Life.spend(body,60,false)
    near(pot.energy-initial+pot.escaped*(334000+418000+2256000)+(body.room-room)*120000,0,1e-6)
    return Life.temperature(pot),Life.liquid(pot)
end
local ice=Life.water(.25,-10)
local handful=Life.water(0,0);Life.add_snow(handful,.25,-10);near(handful.energy,ice.energy)
Life.add_snow(handful,.25,2);near(handful.mass,.5);near(handful.energy,ice.energy)
local temp,water=thermal_step(20,ice)
assert(temp>-10 and temp<0 and water==0)
Life.heat(ice,-ice.energy)
temp,water=thermal_step(20,ice);assert(temp==0 and water>.004 and water<.005)
temp,water=thermal_step(-20,Life.water(.25,0));assert(temp==0 and water<.25)
temp,water=thermal_step(20,Life.water(.25,4));assert(temp>4 and temp<20 and water==.25)
temp,water=thermal_step(-20,Life.water(.0001,4));assert(temp<0 and water==0)
local steam=Life.water(.0001,100);thermal_step(110,steam);near(steam.mass,0);near(steam.escaped,.0001)
local kitchen=fresh();local pot=kitchen.life.pot
kitchen.outside=true;assert(Campaign.act(kitchen,"drink_pot")=="not_ready");kitchen.outside=false
kitchen.stair={};assert(Campaign.act(kitchen,"drink_pot")=="not_ready");kitchen.stair=nil
kitchen.life.oats=true;assert(Campaign.act(kitchen,"drink_pot")=="pot_is_meal");kitchen.life.oats=false
pot.energy=0;assert(Campaign.act(kitchen,"drink_pot")=="pot_short")
pot.energy=.25*(334000+100*4180);assert(Campaign.act(kitchen,"drink_pot")=="pot_steams")
pot.energy=.15*334000;local hydration=kitchen.life.hydration
local message,cost=Life.drink_pot(kitchen.life);assert(message=="pot_drunk" and cost==30)
near(kitchen.life.hydration,hydration+.11);near(pot.mass,.15);near(pot.energy,.05*334000)
kitchen.life.pot=Life.water(.1,20);assert(Campaign.act(kitchen,"drink_pot")=="pot_drunk")
near(kitchen.life.pot.mass,0);near(kitchen.life.pot.energy,0)
local source=Life.start();source.charge=525;source.ritual_watts=250;source.ritual_seconds=5
Life.spend(source,7,false);near(source.charge,0);near(source.ritual_seconds,0);near(source.hearth_j,525)
source.charge=2000;source.ritual_seconds=3;source.bypass=true;Life.spend(source,4,false)
near(source.ritual_seconds,0);near(source.charge,2000);near(source.hearth_j,525)
act("heat_source","need_heat_law");act("prime_clock","need_heat_law")
s.tools.anchor=true;s.discoveries.circle=true;act("prime_clock","arc_1")
s.circle={unpack(law.sockets)};s.facing=law.facing;s.slate.hand=law.geometry.hand;s.slate.arrows={unpack(law.geometry.arrows)}
for i=1,3 do s.slate.radii[i]=law.geometry.radius end
s.stock.chalk=0;act("prime_clock","empty");s.stock.chalk=3
act("shutters","shutters_closed");act("shutters","shutters_open");act("shutters","shutters_closed")
act("prime_clock","clock_primed");act("prime_clock","clock_primed");act("prime_clock","clock_full")
local quantity=law.watts*law.duration_s
b.room=5;b.charge=quantity-1
act("heat_source","source_changed");act("thermostat","thermostat_set")
Campaign.spend(s,60);near(w.delay,0);near(b.ritual_seconds,0)
b.charge=quantity+1000;local start=b.charge
Campaign.spend(s,1199);near(w.delay,1);near(b.ritual_seconds,0);near(b.charge,start)
Campaign.spend(s,1);near(b.ritual_seconds,law.duration_s);Campaign.spend(s,18)
near(start-b.charge,law.watts*18);near(b.hearth_j,law.watts*18)
b.room=20;Campaign.spend(s,30);near(start-b.charge,law.watts*18);assert(b.bypass)
b.ritual_seconds=0;b.room=5;b.charge=quantity
Campaign.spend(s,10);assert(w.delay>0);act("thermostat","thermostat_set");near(w.delay,0);assert(not b.bypass)
act("heat_source","source_changed");assert(w.heat_source=="wood")
local n=b.seconds;act("dusk","waited");assert(b.seconds>n)
b.hydration=1;b.nutrition=1;b.exposure=0;local before=b.seconds
act("sleep","slept");local note=s.notes[#s.notes];assert(note.kind=="night_reading" and not w.night)
assert(note.hours>0 and note.low<=note.high and b.seconds>before)
assert(Notebook.reading(note,function(k)return assert(Words[k],k)end):find("Charge drawn",1,true))
Workshop.end_night(s);assert(s.notes[#s.notes]==note)
s.field.kind="frontier";s.field.axis="hell";Workshop.before(s)
near(b.field_temperature,b.outdoor+3+Atlas.site(s).influence[1]*3)
