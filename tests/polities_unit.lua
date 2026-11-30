-- SPDX-License-Identifier: MIT
local L,P=Overland,Polities
for seed=1,64 do
    local w=World.generate(seed,"rule","comfort",GreatTower.version)
    local h=w.civilization
    local p=P.government(w)
    assert(p.version==1 and p.levy>=5 and p.levy<=13)
    assert(L.site(w,p.kingdom.seat) and L.site(w,p.league.seat) and L.site(w,p.empire.seat))
    for _,tag in ipairs({"kingdom","empire","league"}) do
        local country=p[tag]
        local first=country.reigns[1]
        assert(first.began==country.since and first.appointment=="founding" and not first.predecessor)
        for i,ruler in ipairs(country.reigns) do
            assert(ruler.born+16<=ruler.began and ruler.began<h.year)
            local prior=country.reigns[i-1]
            if prior then assert(prior.ended==ruler.began and prior.id==ruler.predecessor) end
            if ruler.parent then assert(ruler.parent==prior.id and ruler.born>=prior.born+17) end
        end
        assert(not country.reigns[4].ended)
    end
    for _,name in ipairs(P.rolls) do
        local d=p.documents[name]
        assert(L.site(w,d.site) and d.dated<=d.written and d.written<h.year)
        if d.source then assert(d.dated==p.compact.dated and d.written>p.compact.written) end
        assert(#Notebook.passages(P.passages(w,name),function(k) return assert(Words[k],k) end)>90)
    end
end

local values={}
local save={read=function(k) return values[k] end,write=function(k,v) values[k]=v;return true end}
local s=Campaign.birth(493,"rule","comfort",save,GreatTower.version)
assert(not P.known_seat(s) and not P.at_desk(s))
assert(Campaign.act(s,"history_copy_roll","quays")=="history_out_of_reach")
local function desk(mage,id)
    local document=P.government(mage.world).documents[id]
    local site=assert(L.site(mage.world,document.site))
    local b=L.building(site,Wards.at(site,document.ward))
    mage.outside=true
    L.place(mage,L.building_point(b,0,-2.7))
    mage.land.physical,mage.land.room,mage.land.ward=true,site.id,document.ward
end
desk(s,"quays")
assert(P.at_desk(s)=="quays" and not P.known_seat(s))
assert(Campaign.act(s,"history_copy_roll","empire")=="history_out_of_reach")
assert(Campaign.act(s,"history_copy_roll","quays")=="history_roll_copied")
assert(P.known_seat(s).id==P.government(s.world).empire.seat)
assert(Campaign.act(s,"history_copy_roll","quays")=="history_already")
desk(s,"province")
assert(Campaign.act(s,"history_copy_roll","province")=="history_roll_copied")
assert(s.civil.rolls.province.root==s.civil.rolls.quays.root)
local last=Codec.save(s.civil.rolls)
assert(Campaign.persist(s,save));s=assert(Campaign.resume(save))
assert(Codec.save(s.civil.rolls)==last)
desk(s,"empire")
assert(Campaign.act(s,"history_copy_roll","empire")=="history_roll_copied")

-- A preview with the earlier charter chronology can derive the supplementary rolls.
local h=s.world.civilization
for i,event in ipairs(h.chronicle) do if event.id=="port_grant" then table.remove(h.chronicle,i);break end end
h.version=1
local legacy=P.government(s.world)
assert(legacy.league.cause=="settlement" and legacy.compact.cause=="settlement")
