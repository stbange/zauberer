local function mage()
    return Campaign.birth(91,"research","comfort",{read=function()end})
end
local s=mage();local law=s.world.laws[3];local g=law.geometry
s.tools.anchor=true;s.circle={unpack(law.sockets)};s.facing=law.facing
s.slate.hand=g.hand;s.slate.arrows={unpack(g.arrows)}
for i=1,3 do s.slate.radii[i]=g.radius end
assert(not Circle.check(s,law))
local original=Circle.side(Circle.nodes(s)[1],Circle.nodes(s)[2])
Circle.edit(s,"slate_x",20);Circle.edit(s,"slate_z",-20)
assert(not Circle.check(s,law) and math.abs(Circle.side(Circle.nodes(s)[1],Circle.nodes(s)[2])-original)<1e-8)
g.compass=false
for i=1,4 do Circle.edit(s,"slate_turn");assert(not Circle.check(s,law)) end
g.compass=true;Circle.edit(s,"slate_turn");assert(Circle.check(s,law)=="bearing");s.facing=law.facing
Circle.edit(s,"slate_mirror");assert(Circle.check(s,law)=="mirror");Circle.edit(s,"slate_mirror")
for i=1,3 do
    Circle.edit(s,"slate_reverse",i);assert(Circle.check(s,law)=="direction_"..i);Circle.edit(s,"slate_reverse",i)
    Circle.edit(s,"slate_join",i);assert(Circle.check(s,law)=="open_arc_"..i);Circle.edit(s,"slate_join",i)
    Circle.edit(s,"slate_outer",i);assert(Circle.check(s,law)=="spacing");Circle.edit(s,"slate_inner",i)
end
for i=1,20 do Circle.edit(s,"slate_x",20);Circle.edit(s,"slate_z",-20) end
assert(s.slate.x==80 and s.slate.z==-80 and not Circle.check(s,law))
assert(Circle.edit(s,"slate_unknown",2)=="not_ready" and Circle.edit(s,"slate_join",7)=="not_ready")
local legacylaw={sockets=law.sockets,facing=law.facing}
assert(not Circle.check(s,legacylaw))
local oldgeometry=law.geometry;law.geometry=nil
assert(Notebook.circle_clue(s,function(k)return assert(Words[k])end):find(Words["bearing."..law.facing],1,true))
law.geometry=oldgeometry
s.outside=true;s.x=-.5;s.z=-56
assert(Circle.distance(s)>50 and Circle.distance(s)<70)
local charge=s.life.charge
assert(Campaign.act(s,"ritual",nil,300)=="ritual_ok" and s.pending and s.life.ritual_seconds==0)
while s.pending do Campaign.continue(s,300) end
assert(s.life.ritual_seconds==law.duration_s and s.life.charge==charge)
Campaign.spend(s,20);assert(s.life.charge==charge-law.watts*20)
s.field.kind="frontier";s.field.axis="order"
assert(Circle.distance(s)>1000 and Campaign.act(s,"ritual")=="anchor_range")
local sight=mage()
sight.x,sight.z,sight.yaw=2,-.85,-90
local visible,distance=Practice.target(sight);assert(visible and distance>1 and distance<1.3)
sight.pitch=80;assert(not Practice.target(sight))
sight.pitch=-32;assert(Practice.target(sight))
sight.pitch=0;sight.yaw=-12;assert(not Practice.target(sight))
-- A lettered rim can intersect the edge of the lens while its centre falls beyond it.
SpellView={horizontal=1,vertical=1,near=.08}
sight.x,sight.z,sight.yaw=0,0,0
local rim={x=1.02,y=1.62,z=-1,radius=.02}
assert(Practice.target(sight,rim));rim.radius=0;assert(not Practice.target(sight,rim))
rim.x,rim.z=0,.01;assert(not Practice.target(sight,rim))
local open={-1,0,0,2};local closed={-1,0,0,-2}
SpellView={x=0,y=1.62,z=0,eyes={closed,open}};rim.x,rim.z=1,-1
local seen,metres=Practice.target(sight,rim);assert(seen and math.abs(metres-math.sqrt(2))<.00001)
SpellView.eyes={open,closed};assert(Practice.target(sight,rim))
SpellView.eyes={closed,closed};assert(not Practice.target(sight,rim))
SpellView={untracked=true};local ok,_,reason=Practice.target(sight,rim);assert(not ok and reason=="sight.tracking")
SpellView=nil;sight.x,sight.z,sight.pitch=2,-.85,-4
sight.yaw=90;assert(not Practice.target(sight))
sight.yaw=-90;sight.covered=true;assert(not Practice.target(sight))
sight.covered=false;sight.outside=true;assert(not Practice.target(sight))
sight.outside=false;sight.x=-9
local spell=sight.world.laws[1]
for i,class in ipairs(spell.order) do sight.spell[i]={class=class,value=spell[class]} end
assert(Campaign.act(sight,"cast")=="sight" and not sight.pulse)
local rel,absolute=false,false
for seed=1,100 do if Circle.design(seed).compass then absolute=true else rel=true end end
assert(rel and absolute)
