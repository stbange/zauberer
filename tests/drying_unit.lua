-- SPDX-License-Identifier: MIT
local T,H,R=GreatTower,Herbs,TowerRooms
local files={}
local store={read=function(k) return files[k] end,write=function(k,v) files[k]=v;return true end}
local s=Campaign.birth(493,"research","comfort",store,T.version)
assert(H.act(s,"drying_load")=="drying_reach")
T.arrive(s,T.herbarium)
for variant=1,5 do
    s.tower.variants[T.herbarium]=variant
    local room=assert(R.find(s,"drying"))
    assert(R.contains(room,4,-4) and not R.contains(room,0,-4))
    s.x,s.z=room.x-room.nx*.8,room.z-room.nz*.8
    assert(not T.at_station(s,"drying"))
end
s.x,s.z=3.05,-3.18
assert(T.at_station(s,"drying") and not T.at_station(s,"nonexistent"))
assert(H.act(s,"drying_load")=="no_specimen")
assert(H.act(s,"drying_collect")=="drying_empty")
local batch=H.store(s,"silverfrond","fine","bank",2)
batch.sealed=10
assert(H.act(s,"drying_load")=="drying_sealed")
batch.sealed=0
local _,closed_air=H.drying_air(s)
assert(H.act(s,"drying_load")=="drying_loaded" and batch.count==1)
local rack=s.works.drying
local piece=rack.sample
assert(piece.water_g==8 and piece.dry_g==4 and piece.origin=="bank" and piece.born==batch.born)
assert(H.act(s,"drying_load")=="drying_occupied")
H.elapse(s,1800)
local first=piece.water_g
assert(math.abs(8-first-closed_air/2)<.000001)
assert(H.act(s,"drying_vent")=="drying_open")
local _,open_air=H.drying_air(s)
assert(open_air>closed_air*5)
local copy=Codec.load(Codec.save(s))
H.elapse(copy,900);H.elapse(copy,900);H.elapse(s,1800)
assert(math.abs(copy.works.drying.sample.water_g-piece.water_g)<.00000001)
assert(math.abs(copy.works.drying.sample.age-piece.age)<.00000001)
assert(math.abs(first-piece.water_g-open_air/2)<.000001)
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
piece=s.works.drying.sample
assert(H.act(s,"drying_weigh")=="drying_weighed")
local note=s.notes[#s.notes]
assert(note.tag=="observation" and note.passages[1][4]==piece.water_g)
local message,wait=H.act(s,"drying_wait")
assert(message=="drying_waited" and wait==1800)
H.elapse(s,8*3600)
assert(piece.water_g==.32 and piece.dry_g==4)
local in_rack=piece.age
H.elapse(s,60)
assert(piece.water_g==.32 and piece.age>in_rack)
for _=1,7 do assert(H.store(s,"emberseed","common","garden",1)) end
assert(H.act(s,"drying_collect")=="drawers_full" and s.works.drying.sample==piece)
H.act(s,"compost")
assert(H.act(s,"drying_collect")=="drying_collected" and H.sample(s)==piece and not s.works.drying.sample)
assert(H.act(s,"drying_vent")=="drying_closed")
assert(H.act(s,"drying_load")=="drying_loaded" and s.works.drying.sample.water_g==.32)
