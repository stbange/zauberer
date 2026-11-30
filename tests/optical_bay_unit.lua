-- SPDX-License-Identifier: MIT
local T,R=GreatTower,TowerRooms
local files={}
local store={read=function(k) return files[k] end,write=function(k,v) files[k]=v;return true end}
local s=Campaign.birth(493,"research","comfort",store,T.version)
T.arrive(s,T.measures)
s.lab.proof.where="bench"
s.batch.collected[1]=.05
s.batch.tracer={receivers={1,0}}
assert(Proof.act(s,"proof_read")=="proof_reach")
s.x,s.z=-3.13,-3.15
assert(Proof.act(s,"proof_read")=="proof_reading")
local p=s.lab.proof
assert(p.last.reading==1000 and p.blank_stray==0)
assert(Proof.act(s,"proof_move",1)=="proof_moved")
assert(Proof.act(s,"proof_read")=="proof_reading")
local true_reading=p.last.reading
assert(true_reading==398 and s.notes[#s.notes].passages[1][2]==0)
local room=assert(R.find(s,"optical_bay"))
assert(room.dark and R.contains(room,-4,-4))
s.x,s.z=room.x+room.nx*.81+room.tx*1.1,room.z+room.nz*.81+room.tz*1.1
assert(R.toggle(s,room.id)=="room_door_opening" and R.advance(s,1))
s.x,s.z=-3.13,-3.15
assert(Proof.act(s,"proof_read")=="proof_reading" and p.last.reading>=443)
local dawn=p.last.reading
s.life.seconds=5*3600
assert(Proof.act(s,"proof_read")=="proof_reading" and p.last.reading>dawn)
assert(Proof.act(s,"proof_move",0)=="proof_moved")
assert(Proof.act(s,"proof_read")=="proof_reading" and p.last.reading==1000 and p.blank_stray>=.045)
local reference=p.blank_stray
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
assert(s.lab.proof.blank_stray==reference and R.position(s,room)==1)
