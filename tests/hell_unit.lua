-- SPDX-License-Identifier: MIT
local slots={}
local store={read=function(k)return slots[k] end,write=function(k,v)slots[k]=v;return true end}
local s=Campaign.birth(493,"rescue","comfort",store,GreatTower.version)
Overland.enter(s)
s.field.kind,s.field.axis="realm","hell"
s.field.evidence.hell,s.tools.anchor=true,true
s.field.hell={open={}}
local function move(x,z)
    if not Stride.walk(s,s.x,s.z,x,z) then return false end
    s.x,s.z=x,z
    return true
end
local p=Hell.passage(0)
s.x,s.z,s.yaw,s.pitch=Hell.x,p.upper+.15,27,-11
assert(not move(Hell.x,p.upper-.15))
local charge=s.life.charge
assert(Campaign.act(s,"descend")=="hell_stair_ready" and s.life.charge==charge-6000)
assert(Campaign.act(s,"descend")=="hell_stair_ready" and s.life.charge==charge-6000)
assert(not move(Hell.x+2,p.upper-.15))
assert(move(Hell.x,p.upper-.15) and Hell.on_stair(s))
assert(not move(Hell.x+2,p.upper-.25))
assert(Stride.clear(s,Hell.x,p.upper-.3) and not Stride.clear(s,Hell.x+2,p.upper-.3))
assert(Atlas.leave(s)=="route_closed")
assert(move(Hell.x,(p.upper+p.lower)*.5))
local height=Practice.floor_height(s,s.x,s.z)
assert(height<p.high and height>p.low)
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
assert(Hell.on_stair(s) and s.field.level==0 and s.yaw==27 and s.pitch==-11)
assert(Practice.floor_height(s,s.x,s.z)==height)
assert(move(Hell.x,p.lower-.15))
assert(s.field.level==1 and s.field.depth==1 and not Hell.on_stair(s))
assert(move(Hell.x,p.lower+.15) and Hell.on_stair(s))
assert(move(Hell.x,p.upper+.15) and s.field.level==0 and not Hell.on_stair(s))

local old=Campaign.birth(72,"rescue","comfort",store,GreatTower.version)
Overland.enter(old)
old.field.kind,old.field.axis,old.field.level,old.field.depth="realm","hell",2,2
old.x,old.z=150,-182
assert(Campaign.persist(old,store));old=assert(Campaign.resume(store))
assert(Hell.active(old) and Hell.open(old,0) and Hell.open(old,1) and not Hell.open(old,2))
assert(old.z==Hell.centre(2)-2)
