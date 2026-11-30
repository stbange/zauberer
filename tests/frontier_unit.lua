-- SPDX-License-Identifier: MIT
local L,A=Overland,Atlas
local files={}
local store={read=function(key)return files[key] end,write=function(key,value)files[key]=value;return true end}
local s=Campaign.birth(493,"rule","comfort",store,GreatTower.version)
L.enter(s)
local function near(a,b) assert(math.abs(a-b)<1e-6,tostring(a).." ~= "..tostring(b)) end

for i,axis in ipairs(A.axes) do
    local route=Trail.frontier(s.world,axis)
    assert(Trail.frontiers(s.world)[i]==route)
    local length=0
    for j=2,#route.points do
        local a,b=route.points[j-1],route.points[j]
        length=length+math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
        assert(L.on_road(s.world,(a[1]+b[1])/2,(a[2]+b[2])/2))
    end
    near(length,s.world.sites[axis].km*1000)
end
local route=Trail.frontier(s.world,"mundane")
local h=route.points[1]
L.place(s,h[1],h[2])
local x,z,metres=Trail.direction(s,route.axis,true)
near(x,route.points[2][1]);near(z,route.points[2][2]);near(metres,route.metres/2)
L.place(s,unpack(route.points[3]))
x,z,metres=Trail.direction(s,route.axis,true)
near(x,route.points[3][1]);near(z,route.points[3][2]);assert(metres==0)
assert(not A.walk_frontier(s) and Trail.near(s,"station",2.16)==route)
s.life.seconds=12600
assert(Campaign.act(s,"observe_staff")=="trail_forecast")
assert(s.field.sun_forecast.axis==route.axis and s.field.sun_forecast.time>s.life.seconds)

L.place(s,unpack(route.entry))
local bx,bz=L.position(s)
assert(A.walk_frontier(s) and s.field.walkable and s.field.visited.mundane)
assert(not A.walk_frontier(s) and A.enter(s)=="route_closed")
x,z=L.position(s);near(x,bx);near(z,bz)

local gate=route.gate
L.place(s,gate[1]-route.dx*1.35,gate[2]-route.dz*1.35)
local wx,wz=L.position(s)
local ox,oz=L.position(s,0,0)
assert(not L.clear(s,gate[1]-route.dz*1.62-ox,gate[2]+route.dx*1.62-oz,.18))
assert(A.enter(s)=="gate_mundane" and s.field.kind=="frontier")
assert(Campaign.act(s,"hand_release")=="hand_release")
s.yaw,s.pitch=62,-9
assert(A.enter(s)=="realm_entered" and not L.active(s))
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
assert(A.leave(s)=="frontier_return" and L.active(s) and s.field.axis==route.axis)
x,z=L.position(s);near(x,wx);near(z,wz);assert(s.yaw==62 and s.pitch==-9)
local tx,tz,distance=Trail.direction(s,route.axis,false,true)
near(tx,route.points[3][1]);near(tz,route.points[3][2]);near(distance,route.metres-1.35)
L.place(s,gate[1]-route.dx*46,gate[2]-route.dz*46)
assert(A.walk_frontier(s) and s.field.kind=="valley" and not s.field.walkable)

local time=s.life.seconds
s.field.kind,s.field.axis="road",route.axis
s.field.passage={event="cairn_reached"};s.pending={message="cairn_reached",remaining=300,total=800}
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
x,z=L.position(s);near(x,route.points[3][1]);near(z,route.points[3][2]);near(s.life.seconds,time)
assert(s.field.kind=="valley" and not s.field.passage and not s.pending)
s.field.kind,s.field.axis,s.field.glyph="frontier",route.axis,"gate"
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
x,z=L.position(s);near(x,route.entry[1]);near(z,route.entry[2])
assert(s.field.walkable and s.field.glyph=="gate")
s.field.kind,s.field.walkable="realm",nil
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
assert(s.field.portal_return and A.leave(s)=="frontier_return")
x,z=L.position(s);near(x,gate[1]-route.dx*1.3);near(z,gate[2]-route.dz*1.3)
