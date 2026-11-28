-- The distant parish is a committed journey and remains so after restarting.
local values={}
local profile={read=function(k)return values[k] end,write=function(k,v)values[k]=v;return true end}
local s=Campaign.birth(42,"rescue","comfort",profile)
local distance=s.world.distance.village
assert(distance==Parish.distance(s.world.seed) and distance>=2600 and distance<=3400)
local function close(x,y) assert(math.abs(x-y)<.001) end
local started=s.life.seconds
local eta,stairs=Parish.duration(s,"village")
assert(eta-stairs>1800 and Parish.tower_height>100)
local msg,seconds=Campaign.act(s,"parish_travel","village",900)
assert(msg=="parish_travel" and seconds==eta and s.outside and s.trip==1)
assert(s.pending.remaining==eta-900 and s.parish_journey.metres==distance)
assert(Campaign.persist(s,profile))
s=assert(Campaign.resume(profile))
assert(s.world.distance.village==distance and s.pending.remaining==eta-900)
while s.pending do Campaign.continue(s,900) end
close(s.life.seconds-started,eta)
assert(s.outside and s.z==5.9 and not s.parish_journey)
assert(Scriptorium.bell_distance(s.world)>distance and Scriptorium.bell_distance(s.world)<4000)
assert(Circle.distance(s)>2000)
local entry=assert(Notebook.recent(s,1,profile))
assert(entry.kind=="parish_travel" and entry.value=="village" and entry.metres==distance)
assert(Notebook.reading(entry,function(key)return Words[key]end):find("parish",1,true))

local no_trip,spent=Campaign.act(s,"parish_travel","village")
assert(no_trip=="route_closed" and spent==0)
s.field.logs=2;s.carrying_condenser=true
local before_return=s.life.seconds
local coming_back=Parish.duration(s,"tower")
assert(Campaign.act(s,"parish_travel","tower")=="parish_travel")
close(s.life.seconds-before_return,coming_back)
assert(not s.outside and not s.carrying_condenser and s.field.logs==0 and s.z==2.95)

s.world.distance={village=42,bank=76}
Scriptorium.law(s).reach_m=90
assert(Campaign.persist(s,profile))
s=assert(Campaign.resume(profile));assert(s.world.distance.village==distance and s.world.distance.bank==distance+43)
assert(Scriptorium.law(s).reach_m==4000)
s.outside=true
assert(Campaign.act(s,"parish_travel","cistern")=="parish_travel")
assert(s.stair and s.stair.from_yard and not s.outside and s.stair.angle>Stair.turn-.2)

local doomed=Campaign.birth(66,"defend","favour",profile)
doomed.life.hydration=.007
assert(Campaign.act(doomed,"parish_travel","village",900)=="parish_travel")
assert(doomed.life.dead and not doomed.pending and not doomed.parish_journey)
assert(Campaign.persist(doomed,profile) and Campaign.resume(profile).life.dead)
