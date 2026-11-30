-- SPDX-License-Identifier: MIT
local L,W=Overland,Watershed
local regions={{0,-1},{1,0},{0,1},{-1,0}}
local world=World.generate(493,"research","comfort",GreatTower.version)
local _,winter=W.measure(67,1e8,52)
local _,summer=W.measure(-67,1e8,52)
assert(winter.snow>summer.snow and winter.rain>summer.rain)
assert(W.day(world,86400)-W.day(world,86399)==1)
for _,day in ipairs({52,110,239,595}) do
    local retained=0
    for rx=-3,3 do for rz=-3,3 do
        local basin=L.water_balance(world,rx,rz,day)
        local season=basin.season
        assert(season.rain==season.runoff+season.evaporation+season.snow_change and season.runoff>=0)
        assert(basin.rain+basin.incoming==basin.outgoing+basin.terminal+basin.soil)
        local incoming=0
        for _,d in ipairs(regions) do
            local x,z=rx+d[1],rz+d[2]
            local out=L.region_at(world,x,z).outlet
            if out and out.x==rx and out.z==rz then incoming=incoming+L.water_balance(world,x,z,day).outgoing end
        end
        assert(basin.incoming==incoming)
        retained=retained+season.snow
    end end
    assert(retained>0)
end

local values={}
local save={read=function(k) return values[k] end,write=function(k,v) values[k]=v;return true end}
local s=Campaign.birth(493,"research","comfort",save,GreatTower.version)
local x,z=-27010.875952736274,-114683.748739530638
local date=595
L.enter(s);L.place(s,x,z)
s.life.seconds=(date-s.world.orbit.epoch)*86400-2
s.civil.day=math.floor(s.life.seconds/86400)
s.life.coat=true;s.field.coat=true
Atlas.advance(s,0);Civilization.advance(s)
assert(L.water_day(s)==date-1 and not L.wet(s,x,z))
assert(L.water(s.world,x,z,false,date))
local y=L.ground(s.world,x,z)
local old=Codec.load(Codec.save(s.world));old.landscape.version=2
assert(L.ground(old,x,z)>y and L.water_day({world=old,life=s.life})==nil)
local check_x,check_z=L.position(s)
Campaign.spend(s,5)
assert(s.land.flooded and s.land.swimming and s.life.exposure>0 and not s.life.dead)
assert(check_x==L.position(s) and select(2,L.position(s))==check_z)
assert(Campaign.persist(s,save));s=assert(Campaign.resume(save))
assert(s.land.flooded and s.land.swimming and L.water_day(s)==date)
L.place(s,x+20,z)
s.land.flooded,s.land.swimming,s.land.wading=true,true,1
assert(Ford.wade(s,1) and not s.land.flooded and not s.land.swimming)
