local function near(a,b) assert(math.abs(a-b)<.000001) end
local store={read=function()end,write=function()return true end}
local s=Campaign.birth(42,"rescue","comfort",store)
local function result(a,v) return (Stair.act(s,a,v)) end
assert(result("wood")==nil and result("hoist_haul")=="hoist_far")
local x,z=Stair.enter(s,false)
near(Stair.step(.10,x,z,.18),.10)
assert(Stair.step(.1,Stair.x,Stair.z,.18)==nil and Stair.step(.1,Stair.x+4,Stair.z,.18)==nil)
local function point_at(a,b) local px,pz=Stair.point(b);return Stair.step(a,px,pz,.18) end
assert(point_at(0,-.02)==nil and point_at(Stair.turn,Stair.turn+.02)==nil)
near(point_at(Stair.turn-.1,Stair.turn-.02),Stair.turn-.02)
near(point_at(.1,0),0)
assert(Stair.floor(0)==0 and Stair.floor(Stair.turn)==-8)
near(Stair.floor(math.pi),-4)
s.stair.angle=math.pi
assert(Stair.landmarks(s)[1][1]=="way_altar" and result("hoist_fill")=="hoist_far")
s.stair.angle=1.1;assert(#Stair.landmarks(s)==0)
Stair.enter(s,true);assert(s.stair.from_yard and #Stair.landmarks(s)==2)
assert(result("hoist_missing")==nil and result("hoist_rig",3)=="hoist_rigged")
assert(result("hoist_empty")=="hoist_above" and result("hoist_lower")=="hoist_stop")
s.works.well=.32;assert(result("hoist_fill")=="hoist_filled" and s.works.well==0)
near(s.hoist.water,.32);assert(result("hoist_fill")=="hoist_empty")
s.works.well=1.5;assert(result("hoist_fill")=="hoist_filled")
near(s.hoist.water,1);near(s.works.well,.82)
s.life.injury=3000
assert(result("hoist_haul")=="hoist_wrist")
assert(result("hoist_rig",2)=="hoist_rigged")
local h=s.hoist;near(Stair.force(h),8.8872765625)
assert(result("hoist_haul")=="hoist_raised" and h.height==1)
assert(result("hoist_rig",1)=="hoist_slack" and result("hoist_fill")=="hoist_below")
for i=2,8 do assert(result("hoist_haul")=="hoist_raised") end
assert(result("hoist_haul")=="hoist_stop");near(h.rope,16);near(h.work,(1+.45)*9.80665*8/.8)
Stair.enter(s,false);assert(result("hoist_fill")=="hoist_below")
s.stock.water=2.75;assert(result("hoist_empty")=="hoist_poured");near(h.water,.75)
assert(result("hoist_empty")=="hoist_empty");s.stock.water=1
assert(result("hoist_empty")=="hoist_poured");near(s.stock.water,1.75);near(h.delivered,1)
for i=1,8 do assert(result("hoist_lower")=="hoist_lowered") end
Stair.enter(s,true);assert(result("hoist_rig",1)=="hoist_rigged" and h.falls==1)
h.work=0;h.rope=0;s.works.well=1;s.life.injury=0;Stair.act(s,"hoist_fill")
for i=1,4 do Stair.act(s,"hoist_haul") end
near(h.height,8);near(h.rope,8);near(h.work,(1+.45)*9.80665*8/.8)
s.hoist=nil;Stair.install(s);near(s.hoist.height,0)
local again=s.hoist;Stair.install(s);assert(s.hoist==again)
s.life.room=18;s.life.outdoor=-9;Stair.enter(s,false);local upper=Stair.temperature(s)
Stair.enter(s,true);local lower=Stair.temperature(s);assert(lower>0 and lower<upper and upper<18)
s.x,s.z=Household.x,Household.z;s.works.serving.water=.2;s.life.hydration=.45
assert(Household.act(s,"hand_serve","water")~="serving_read" and s.works.serving.water==.2)
s.yaw=0;assert(not Practice.target(s,{x=s.x,y=1,z=s.z-.1}));near(Circle.distance(s),math.sqrt((s.x+3.2)^2+(s.z+.7)^2+64))
Workshop.before(s);near(s.life.stair_air,Stair.temperature(s));s.stair=nil;Workshop.before(s);assert(s.life.stair_air==nil)
