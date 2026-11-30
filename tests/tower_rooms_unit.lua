-- SPDX-License-Identifier: MIT
local T,R=GreatTower,TowerRooms
local records={}
local store={read=function(k) return records[k] end,write=function(k,v) records[k]=v;return true end}
local s=Campaign.birth(493,"research","comfort",store,T.version)

for _,index in ipairs({5,10,17}) do
    T.arrive(s,index)
    for variant=1,5 do
        s.tower.variants[index]=variant
        local r=assert(R.plan(s))
        assert(R.contains(r,4,2) and not R.contains(r,0,0))
        local marker=R.light_marker(r,.625)
        local code=math.floor(marker)-1024
        assert(math.floor(code/512)==R.layouts[index].half and math.abs(code%512-r.width*100)<.00001)
        assert((marker-math.floor(marker))*2==.625)
        assert(R.bearing(r,r.angle) and not R.bearing(r,r.angle+math.pi))
        local near_x,near_z=r.x-r.nx*.91,r.z-r.nz*.91
        s.x,s.z=near_x,near_z
        assert(not T.clear(s,r.x,r.z,nil,.22))
        assert(not R.visible(s,near_x,near_z,4,2,r.name))
        assert(R.visible(s,near_x,near_z,r.x,r.z,r.id))
        assert(R.toggle(s,"wrong_door")=="tower_route_closed")
        assert(R.toggle(s,r.id)=="room_door_opening")
        assert(R.advance(s,.13) and R.position(s,r)>0 and R.position(s,r)<.5)
        assert(R.advance(s,1) and R.position(s,r)==1)
        assert(T.clear(s,r.x,r.z,nil,.22) and R.visible(s,near_x,near_z,4,2,r.name))
        s.x,s.z=r.x,r.z
        assert(R.toggle(s,r.id)=="room_door_clear")
        s.x,s.z=near_x,near_z
        assert(R.toggle(s,r.id)=="room_door_closing")
        s.x,s.z=r.x,r.z
        assert(not R.advance(s,1) and R.position(s,r)==1)
        s.x,s.z=near_x,near_z
        assert(R.advance(s,1) and R.position(s,r)==0)
    end
end

T.arrive(s,5)
local room=assert(R.plan(s))
s.tower.room_plan,s.tower.room_doors=nil,nil
s.x,s.z=room.x,room.z
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
assert(s.tower.room_plan==R.version and R.position(s,room)==1 and s.x==room.x and s.z==room.z)
local wall=room.walls[1]
s.x,s.z=(wall.x+wall.xx)/2,(wall.z+wall.zz)/2
local ox,oz=s.x,s.z
s.tower.room_plan=nil
R.restore(s)
assert(T.clear(s,s.x,s.z,nil,.22) and (s.x-ox)^2+(s.z-oz)^2<.56^2)
