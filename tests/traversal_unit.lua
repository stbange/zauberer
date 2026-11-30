-- SPDX-License-Identifier: MIT
local T,L=GreatTower,Overland
local entries={}
local store={read=function(k)return entries[k] end,write=function(k,v)entries[k]=v;return true end}
local s=Campaign.birth(493,"research","comfort",store,T.version)
local function move(x,z)
    if not Stride.walk(s,s.x,s.z,x,z) then return false end
    s.x,s.z=x,z
    return true
end
local function near(a,b) assert(math.abs(a-b)<1e-6,tostring(a).." ~= "..tostring(b)) end

T.arrive(s,T.stillhouse)
local partition=T.partitions(s)[1]
local px,pz=(partition.x+partition.xx)*.5,(partition.z+partition.zz)*.5
local nx,nz=(partition.zz-partition.z)*.3,(partition.x-partition.xx)*.3
assert(not T.lean_clear(s,px+nx,pz+nz,px-nx,pz-nz))
assert(not T.lean_clear(s,0,0,2,0) and T.lean_clear(s,0,0,.6,0))
T.arrive(s,T.bedroom)

for lane=1,2 do
    local d=T.door(T.bedroom,lane,false)
    s.x,s.z,s.yaw=d.x-d.nx*.12,d.z-d.nz*.12,47
    s.tower.doors[T.door_key(d)]=true
    assert(not move(d.x+d.nx*.08,d.z+d.nz*.08))
    s.tower.doors[T.door_key(d)]=false
    assert(move(d.x+d.nx*.08,d.z+d.nz*.08))
    assert(s.tower.flight.lane==lane and s.tower.floor==T.bedroom)
    near(s.yaw,47)
    local f=T.flight(d.lower,lane)
    assert(not move(0,0))
    for i=60,1,-1 do
        assert(move(T.point(f,i/61)))
        near(T.height(s),T.stair_height(d.lower,f,i/61))
    end
    local landing=T.door(d.lower,lane,true)
    assert(move(landing.x-landing.nx*.08,landing.z-landing.nz*.08))
    assert(not s.tower.flight and s.tower.floor==d.lower and s.tower.seen[d.lower])
    assert(move(landing.x+landing.nx*.08,landing.z+landing.nz*.08))
    for i=1,60 do assert(move(T.point(f,i/61))) end
    assert(move(d.x-d.nx*.08,d.z-d.nz*.08))
    assert(not s.tower.flight and s.tower.floor==T.bedroom)
end

local first=T.door(T.bedroom,1,false)
local second=T.door(T.bedroom,2,false)
assert(T.next_door(s,T.foot).lane==1)
s.tower.doors[T.door_key(first)]=true
assert(T.next_door(s,T.foot).lane==2)
s.tower.doors[T.door_key(second)]=true
assert(not T.next_door(s,T.foot))
s.tower.doors[T.door_key(first)],s.tower.doors[T.door_key(second)]=nil,nil
assert(not T.next_door(s,T.bedroom))

local opposite=T.door(first.lower,first.lane,true)
s.x,s.z=first.x,first.z
assert(T.bar(s,first.id)=="hall_occupied")
s.x,s.z=first.x-first.nx*1.2,first.z-first.nz*1.2
assert(T.bar(s,first.id)=="tower_barred" and T.door_barred(s,first) and not T.door_barred(s,opposite))
assert(T.advance_doors(s,.17) and T.door_fraction(s,first)<1 and T.door_fraction(s,first)>0)
local latch_position=T.door_fraction(s,first)
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
near(T.door_fraction(s,first),latch_position)
assert(T.advance_doors(s,.5) and T.door_fraction(s,first)==0)
T.arrive(s,first.lower)
s.x,s.z=opposite.x-opposite.nx*.11,opposite.z-opposite.nz*.11
assert(move(opposite.x+opposite.nx*.12,opposite.z+opposite.nz*.12))
for i=1,29 do assert(move(T.point(T.flight(first.lower,1),i/30))) end
assert(move(T.point(T.flight(first.lower,1),.99)))
assert(not move(first.x-first.nx*.09,first.z-first.nz*.09))
assert(T.bar(s,"tower_landing")=="tower_unbarred")
assert(T.advance_doors(s,.15) and not move(first.x-first.nx*.09,first.z-first.nz*.09))
assert(T.advance_doors(s,.4) and move(first.x-first.nx*.09,first.z-first.nz*.09))
assert(s.tower.floor==T.bedroom and not s.tower.flight)

T.arrive(s,T.hall)
local f=T.gallery_stair
s.x,s.z=T.point(f,-.01)
assert(move(T.point(f,.01)))
assert(s.tower.gallery_step)
assert(not move(0,0))
for i=1,30 do
    assert(move(T.point(f,i/31)))
    near(T.height(s),T.stair_height(T.hall,f,i/31))
end
assert(move(T.point(f,1.01)))
assert(s.tower.gallery and not s.tower.gallery_step)
near(T.height(s),T.base(T.hall)+6)
assert(move(T.point(f,.99)))
for i=30,1,-1 do assert(move(T.point(f,i/31))) end
assert(move(T.point(f,-.01)))
assert(not s.tower.gallery and not s.tower.gallery_step)
near(T.height(s),T.base(T.hall))

T.arrive(s,T.foot)
local g=T.gate
s.x,s.z,s.yaw=.33,g.z-.3,29
assert(not move(.33,g.z+.03))
assert(Campaign.act(s,"operate_gate")=="gate_opening")
L.advance_gate(s,.3)
assert(not move(.33,g.z+.03))
L.advance_gate(s,.5)
assert(move(.33,g.z+.03))
assert(L.active(s) and s.trip==1 and s.yaw==29)
near(L.height(s,s.x,s.z),T.base(T.foot))
assert(L.operate_gate(s)=="gate_occupied")
assert(Campaign.persist(s,store))
s=assert(Campaign.resume(store))
assert(L.active(s) and s.yaw==29 and s.trip==1)
assert(move(.33,g.z-.03))
assert(T.inside(s) and s.tower.floor==T.foot and s.trip==1 and s.yaw==29)
assert(move(.33,g.z-1.1))
assert(Campaign.act(s,"operate_gate")=="gate_closing")
L.advance_gate(s,1)
assert(not move(.33,g.z+.02))
assert(L.operate_gate(s)=="gate_opening")
L.advance_gate(s,1)
assert(move(.33,g.z+.3))
assert(move(.33,g.z+1))
assert(L.operate_gate(s)=="gate_closing")
L.advance_gate(s,1)
assert(not move(.33,g.z-.05))
L.place(s,256,g.z)
assert(L.operate_gate(s)=="route_closed")
assert(L.step_gate(s,0,g.z+.1,0,g.z-.1,.18)==nil)

local hall=L.parish_hall(s.world)
L.place(s,hall.x,hall.z+L.hall.half_depth+.3)
local x,z=s.x,s.z
assert(not move(x,z-.4))
assert(Campaign.act(s,"operate_hall")=="hall_opened")
Overland.advance_doors(s,.5)
assert(move(x,z-.4))
assert(s.land.room=="parish" and s.land.physical and s.yaw==29)
assert(L.hall_door(s)=="hall_occupied")
assert(move(x,z))
assert(not s.land.room and not s.land.physical)
assert(move(x,z+.8))
assert(L.hall_door(s)=="hall_closed")

local parish=L.site(s.world,"parish")
L.place(s,parish.x+.5,parish.z+1)
s.land.room="parish"
s.parish_door_open=true
assert(Campaign.persist(s,store))
s=assert(Campaign.resume(store))
local wx,wz=L.position(s)
near(wx,hall.x+.5);near(wz,hall.z+1)
assert(s.land.room=="parish" and s.land.physical)
assert(not s.parish_door_open and L.door_position(s,hall)==1)

local capital=L.site(s.world,"capital")
local ward=Wards.at(capital,"court")
local house=L.building(capital,ward)
local plane=L.hall.half_depth
local hx,hz=L.building_point(house,0,plane+.32)
L.place(s,hx,hz)
s.yaw=37
x,z=L.building_point(house,0,plane-.19)
x,z=x-s.land.cx*L.chunk,z-s.land.cz*L.chunk
assert(L.near_door(s,1).id==house.id and not move(x,z))
assert(L.hall_door(s)=="hall_opened")
assert(L.advance_doors(s,.1) and not move(x,z))
local partial=L.door_position(s,house)
assert(partial>0 and partial<.87 and Campaign.persist(s,store))
s=assert(Campaign.resume(store))
near(L.door_position(s,house),partial)
local outside_height=L.height(s,s.x,s.z)
assert(L.advance_doors(s,.4) and move(x,z))
assert(s.land.room==capital.id and s.land.ward==ward.kind and s.land.physical and s.yaw==37)
near(L.height(s,s.x,s.z),outside_height)
local desk_x,desk_z=L.room_point(s,0,-3)
local side,front=L.building_coords(house,desk_x,desk_z)
near(side,0);near(front,-3)
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
assert(s.land.room==capital.id and s.land.ward==ward.kind and s.yaw==37 and s.x==x and s.z==z)
assert(move(hx-s.land.cx*L.chunk,hz-s.land.cz*L.chunk))
assert(not s.land.room and not s.land.ward and not s.land.physical)

T.arrive(s,T.bedroom)
s.outside,s.land=false,nil
local route=s.world.landscape.road
s.world.landscape.road={{0,17},route[6],route[7],route[8]}
s.world.landscape.gate_road=nil
assert(Campaign.act(s,"tower_route",T.foot,30)=="tower_travel" and s.pending)
local spent=s.life.seconds
assert(Campaign.persist(s,store))
s=assert(Campaign.resume(store))
assert(not s.pending and not s.tower.route and s.tower.floor==T.bedroom and s.world.landscape.gate_road)
near(spent,s.life.seconds)

s.outside=true
L.place(s,0,63.5)
local mark=assert(FieldMagic.law(s,"recall_the_last_footstep"))
local recall=assert(FieldMagic.law(s,"return_to_the_mark"))
assert(FieldMagic.apply(s,mark).value==mark.duration_s)
L.place(s,0,192.75)
assert(FieldMagic.apply(s,recall).value==0)
L.place(s,0,64.25)
assert(s.land.cz==1)
assert(FieldMagic.apply(s,recall).value==1)
local mx,mz=L.position(s)
near(mx,0);near(mz,63.5)
assert(L.rebase(s) and s.land.cz==0 and not FieldMagic.state(s).mark)

local road=s.world.landscape.road
L.place(s,0,T.gate.z+1)
local gx,gz,distance=L.direction(s,"parish")
near(gx,road[2][1]);near(gz,road[2][2])
assert(distance>2500 and distance<3400)
L.place(s,37,T.gate.z)
gx,gz,distance=L.direction(s,"parish")
assert(gx and gz and distance>2500)
L.place(s,0,T.gate.z+1)
assert(select(3,L.direction(s,"gate"))==0)
assert(not L.direction(s,"unknown"))

local width=0
assert(T.gate_wall(-3,g.z,3,g.z,function(x,_,xx,_,header)
    if header then width=xx-x end
end))
near(width,g.width)
assert(not T.gate_wall(-3,-g.z,3,-g.z,function()error("north wall has no gate") end))
