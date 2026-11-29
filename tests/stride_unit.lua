-- SPDX-License-Identifier: MIT
local s={x=.95,z=2.55,yaw=0,field={kind="valley"}}
assert(Stride.walk(s,s.x,s.z,.95,1.05))
assert(not Stride.walk(s,s.x,s.z,100,100))
s.stair={angle=.85};s.x,s.z=Stair.point(.85)
local x,z=Stair.point(1.22)
assert(Stride.walk(s,s.x,s.z,x,z))
assert(math.abs(s.stair.angle-1.22)<1e-9)
assert(not Stride.walk(s,x,z,0,0))
s.stair=nil;s.field.kind="realm"
assert(not Stride.clear(s,0,0))
