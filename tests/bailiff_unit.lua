-- SPDX-License-Identifier: MIT
local T,M,B=GreatTower,FieldMagic,Bailiff
local saves={}
local store={read=function(k) return saves[k] end,write=function(k,v) saves[k]=v;return true end}
local s=Campaign.birth(493,"research","comfort",store,T.version)
local law=M.law(s,"bailiff_of_borrowed_keys")
local door=T.door(10,1,true)
local other=T.door(11,1,false)
T.arrive(s,10)
assert(FieldMagicExpansion.available(s,law)=="field_key_need_door")
s.x,s.z=door.x-door.nx,door.z-door.nz
T.set_bar(s,door,true)
assert(not FieldMagicExpansion.available(s,law))
assert(M.apply(s,law).value==1 and M.state(s).servant.profile=="keykeeper")
local loan=assert(B.loan(s))
assert(B.door(loan)==door and B.holds(s,door) and not B.holds(s,other))
assert(not T.door_barred(s,door) and not T.door_barred(s,other))
assert(FieldMagicExpansion.available(s,law)=="field_key_busy")
assert(FieldMagicExpansion.available(s,M.law(s,"flying_carpet"))=="field_key_busy")
assert(T.bar(s,door.id)=="field_key_borrowed")
assert(M.order(s,"strike")=="field_order_refused")
local t=M.state(s).servant
local x,z=t.x,t.z
T.arrive(s,T.forge)
assert(M.order(s,"return")=="field_key_away")
Campaign.spend(s,16);assert(t.x==x and t.z==z)
T.arrive(s,10);s.x,s.z=door.x,door.z
assert(M.order(s,"return")=="field_key_return_blocked" and loan.returning)
Campaign.spend(s,4);assert(B.loan(s)==loan and not T.door_barred(s,door))
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
assert(B.loan(s).returning and not T.door_barred(s,door))
s.x,s.z=door.x-door.nx,door.z-door.nz
Campaign.spend(s,1)
local m=s.tower.experiments
assert(not B.loan(s) and m.key_receipt.blocked and T.door_barred(s,door) and not M.state(s).servant)
assert(M.apply(s,law).value==1)
local deadline=B.loan(s).expires
Campaign.spend(s,deadline-s.life.seconds+2)
assert(m.key_receipt.returned==deadline and T.door_barred(s,door) and not T.door_barred(s,other))
assert(M.apply(s,law).value==1)
assert(M.order(s,"dismiss")=="field_key_returned" and not B.loan(s))
