-- SPDX-License-Identifier: MIT
local s={x=.95,z=2.55,yaw=0,field={kind="valley"}}
local function cast(x,y,z,dx,dy,dz) return Stride.landing(s,x,y,z,dx,dy,dz) end
local hit=assert(cast(0,1.5,0,0,-1,-1))
assert(math.abs(hit.x-.95)<.0001 and math.abs(hit.z-1.05)<.0001 and hit.y==0)
assert(not cast(0,1,0,0,0,0) and not cast(0,1,0,0,0,-1) and not cast(0,0,0,0,-1,-1))
assert(not cast(0,1,0,0,-1,0) and not cast(0,1,0,0,-1,-4.2))
assert(not cast(0,1,0,0,-.11,-1))
s.x,s.z=.9,1;assert(TowerArt.walkable(-.6,1,false,.18));assert(not cast(0,1.5,0,-1,-1,0))
s.yaw=90;s.x,s.z=1,0;hit=assert(cast(.4,1.1,0,0,-1,-1));assert(math.abs(hit.z+.4)<1e-6)
s.yaw=0;s.x,s.z=-5,-12.5;s.outside=true;assert(cast(0,1.5,0,0,-1,-1.5))
s.x=-3.5;assert(not cast(0,1.5,0,0,-1,-1.5))
s.outside=false;s.stair={angle=.85};s.x,s.z=Stair.point(.85)
local tx,tz=Stair.point(1.22)
hit=assert(cast(0,1.28,0,tx-s.x,Stair.floor(1.22)-Stair.floor(.85)-1.28,tz-s.z))
assert(math.abs(hit.x-tx)<.002 and math.abs(hit.y-Stair.floor(1.22))<.002 and s.stair.angle==.85)
assert(not cast(-s.x,1,-s.z,0,-1,-1))
assert(not cast(0,1,0,-s.x*.5,-1,-s.z*.5))
s.stair=nil;s.field.kind="realm";assert(not Stride.clear(s,0,0))
