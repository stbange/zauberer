-- SPDX-License-Identifier: MIT
local T,L=Traditions,Overland
local rules={}
local function translate(key) return assert(Words[key],key) end
for seed=1,64 do
    local w=World.generate(seed,"research","comfort",GreatTower.version)
    local r=T.records(w)
    local history=w.civilization
    assert(r.port.cult.god~=r.parish.cult.god and r.port.cult.form~=r.parish.cult.form)
    assert(r.parish.cult.founded<r.parish.year and r.port.cult.founded<r.port.year)
    assert(r.order.year>history.epoch and r.order.year<r.province.split)
    assert(r.province.split<=r.province.year and r.province.year<history.year)
    assert(T.passages(w,"parish")[3][2]==T.passages(w,"province")[3][2])
    assert(T.passages(w,"order")[2][4]==T.passages(w,"parish")[3][2])
    for _,id in ipairs(T.sources) do
        assert(r[id].root==id and r[id].year<history.year)
        assert(#Notebook.passages(T.passages(w,id),translate)>105)
    end
    rules[r.province.rule]=true
end
assert(rules[1] and rules[2] and rules[3])

local values={}
local store={read=function(k) return values[k] end,write=function(k,v) values[k]=v;return true end}
local s=Campaign.birth(493,"research","comfort",store,GreatTower.version)
local function archive()
    s.outside=false;s.tower.floor=14;s.x,s.z=-4,1.1
end
assert(not T.at_record(s) and not T.at_archive(s))
assert(Campaign.act(s,"faith_compare")=="history_out_of_reach")
archive()
assert(Campaign.act(s,"faith_compare")=="faith_need_records")
local function at_town(id,ward)
    local site=L.site(s.world,id)
    local building=L.building(site,ward and Wards.at(site,ward))
    s.outside=true
    L.place(s,L.building_point(building,0,-1.6))
    s.land.room,s.land.ward,s.land.physical=id,ward,true
end
at_town("port","quay")
assert(Campaign.act(s,"faith_copy","port")=="history_out_of_reach")
at_town("parish")
assert(Campaign.act(s,"faith_copy","province")=="history_out_of_reach")
assert(Campaign.act(s,"faith_copy","parish")=="faith_copied")
assert(Campaign.act(s,"faith_copy","parish")=="history_already")
at_town("port","chapel")
assert(Campaign.act(s,"faith_copy","port")=="faith_copied")
at_town("province","chapel")
assert(Campaign.act(s,"faith_copy","province")=="faith_copied")
local record=RealmArt.points.record
RealmArt.points.record={x=150,z=-183}
s.field.kind,s.field.axis="realm","order"
s.x,s.z=150,-180
assert(Campaign.act(s,"faith_copy","order")=="history_out_of_reach")
s.z=-182
assert(Campaign.act(s,"faith_copy","order")=="faith_copied")
RealmArt.points.record=record
s.field.kind,s.field.axis="valley",""
archive()
assert(Campaign.act(s,"faith_compare")=="faith_compared")
assert(Campaign.act(s,"faith_compare")=="history_already")
local notes=Codec.save(s.civil.traditions)
s.world.civilization.tradition_version=nil
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store))
assert(s.world.civilization.tradition_version==T.version and Codec.save(s.civil.traditions)==notes)
s.world.landscape.version=2
assert(not T.enabled(s.world) and not T.at_archive(s))
