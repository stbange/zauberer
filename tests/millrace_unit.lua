-- SPDX-License-Identifier: MIT
local L,M,F=Overland,Millrace,FieldMagic
local values={}
local archive={read=function(k) return values[k] end,write=function(k,v) values[k]=v;return true end}
local s=Campaign.birth(493,"research","comfort",archive,GreatTower.version)
local law=F.law(s,"mercy_of_the_millrace")
local E=FieldMagicExpansion
assert(M.enabled(s.world) and E.available(s,law)=="field_millrace_bank")
local mark=M.points(s.world)[1]
L.enter(s);L.place(s,mark[2]-5,mark[3])
assert(E.available(s,law)=="field_millrace_bank" and F.apply(s,law).value==0)
L.place(s,mark[2],mark[3])
assert(not E.available(s,law) and F.apply(s,law).value==2000)
assert(E.available(s,law)=="field_millrace_active")
assert(M.deadline(s)==600)
Campaign.spend(s,287)
local from,to,left,total=M.read(s)
assert(from+to==6000 and to==total and to==956 and left==313)
assert(Campaign.persist(s,archive));s=assert(Campaign.resume(archive))
assert(M.check(s)=="field_millrace_active" and M.deadline(s)==600)
Campaign.spend(s,313)
local source,meadow,waiting,diverted=M.read(s)
assert(source==4000 and meadow==2000 and waiting==0 and diverted==2000 and not M.deadline(s))
for _=1,2 do assert(F.apply(s,law).value==2000);Campaign.spend(s,600) end
assert(E.available(s,law)=="field_millrace_dry")
local first,second=M.read(s);assert(first==0 and second==6000)
s.world.landscape.version=2
local original=F.apply(s,law)
assert(original.value==2000 and s.tower.experiments.flow.upstream==4000)
