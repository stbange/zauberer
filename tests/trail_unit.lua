local bytes={}
local store={read=function(k)return bytes[k]end,write=function(k,v)bytes[k]=v;return true end}
local s=Campaign.birth(3141,"research","comfort",store)
local f=s.field;s.life.meal=true
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-7),a.." / "..b) end
local function act(id,v,expected,limit)
    local result,seconds=Campaign.act(s,id,v,limit);assert(result==expected,result.." / "..expected);return seconds
end
act("scout","lost","route_closed");act("observe_staff",nil,"route_closed");act("road_wait",nil,"not_ready")
act("scout","magic","need_half_flask");act("pack_food",nil,"packed_food");act("pack_water",nil,"packed_water")
local duration=Trail.duration(s,"magic",.5);local original=Atlas.load(s)
act("scout","magic","cairn_reached",100)
assert(f.kind=="road" and f.passage and not f.visited.magic);near(f.route_cost,100)
near(Atlas.load(s),original-.18);near(f.open_cake,.08);near(f.packed_water,.15)
assert(Campaign.persist(s,store));s=Campaign.resume(store);f=s.field
assert(s.pending and f.passage and f.route_cost==100)
assert(Atlas.trip(s,"magic",false)=="route_closed")
Campaign.continue(s,duration);assert(not s.pending and not f.passage);near(f.route_cost,duration)
assert(f.last_leg.event=="cairn_reached" and not f.last_leg.dead and not f.visited.magic)
assert(Atlas.trip(s,"hell",true)=="route_closed");act("scout","magic","route_closed")
s.life.seconds=12*3600;act("observe_staff",nil,"no_staff_shadow")
s.life.seconds=5*3600;act("observe_staff",nil,"trail_forecast")
local predicted=f.sun_forecast;assert(predicted and predicted.axis=="magic")
local water,food=f.packed_water,s.stock.grain
act("onward",nil,"frontier_reached")
assert(f.visited.magic and f.last_leg.forecast==predicted.altitude)
near(f.packed_water,water-.1);near(f.open_cake,0);near(f.last_leg.water_g,100);near(f.last_leg.food_g,80)
near(f.last_leg.altitude,predicted.altitude,.02)
act("valley",nil,"road_home");near(f.last_leg.water_g,50);assert(f.trace[#f.trace].axis=="magic")
f.open_cake=.08;act("unpack",nil,"unpacked");near(s.stock.oatcake_kg,.08);near(f.open_cake,0)
act("pack_food",nil,"packed_food");near(f.open_cake,.08);near(s.stock.oatcake_kg,0);assert(s.stock.grain==food)
act("unpack",nil,"unpacked");local initial=s.life.nutrition
act("eat_cake",nil,"ration_eaten");near(s.life.nutrition,math.min(1,initial+.09)-90/150000)
act("eat_cake",nil,"empty")
for _,entry in ipairs(s.notes) do assert(type(Notebook.reading(entry,function(k)return assert(Words[k],k)end))=="string") end
-- A life lost between measured mileposts retains the actual distance and travel time.
s.life.exposure=.9999;s.life.injury=0;s.life.room=-9;f.packed_water=.35;s.life.seconds=86400*4
act("scout","mundane","cairn_reached");assert(s.life.dead and f.last_leg.dead and f.last_leg.distance<f.last_leg.km)
assert(f.last_leg.elapsed<f.last_leg.duration and f.last_leg.distance>0)
assert(Campaign.persist(s,store) and Campaign.resume(store).life.dead)
assert(s.life.field_temperature and s.life.field_temperature<3)
