-- SPDX-License-Identifier: MIT
-- A surveyed reach of the parish stream with a separate phase and load ledger.
Ford={}
local F,L=Ford,Overland
local half_channel,half_width=9,1.8
local area=4*half_channel*half_width
local density,body_kg=917,72
local latent=Life.water(1,0).energy
local swimming_depth=1.25

function F.site(w)
    local parish=L.site(w,"parish")
    local z=parish.z+89
    local x=L.river_x(w,z)
    return x,z,.25+L.hash(w.seed,761,0,0)%57/100
end

function F.banks(w)
    local x,z=F.site(w)
    return {{x-11.2,z},{x+11.2,z}}
end

function F.near(s)
    if not L.active(s) or s.land.room then return false end
    local x,z=L.position(s)
    for _,bank in ipairs(F.banks(s.world)) do
        if (x-bank[1])^2+(z-bank[2])^2<3.2^2 then return true end
    end
    return false
end

function F.ice(s)
    local marks=s.tower and s.tower.experiments
    return marks and marks.ford_ice
end

local function thickness(ice)
    return ice and 1000*ice.solid/(area*density) or 0
end

function F.read(s)
    local _,_,current=F.site(s.world)
    local ice=F.ice(s)
    local mm=thickness(ice)
    -- Freshwater plate estimate with a narrow-flow safety margin.
    local limit=mm>=100 and .77*(1-.58*current)*(mm/10)^2 or 0
    return current,mm,limit,body_kg+Atlas.load(s),
        ice and math.max(0,ice.expires-s.life.seconds) or 0
end

function F.freeze(s,law,marks)
    if not F.near(s) or F.ice(s) and F.ice(s).expires>s.life.seconds then return 0 end
    local _,_,current=F.site(s.world)
    local air=Sky.air(s.world,s.life.seconds)
    local water=math.max(.6,1.6+air*.07)
    local joules=law.magnitude*1000
    local kg=joules/Life.water(1,water).energy
    marks.ford_ice={initial=kg,solid=kg,melted=0,drift=0,extracted_j=joules,
        start=s.life.seconds,expires=s.life.seconds+law.duration_s,
        melt_rate=area*(35*current*water+12*math.max(0,air))/latent,
        drift_rate=area*.028*current}
    return thickness(marks.ford_ice)
end

function F.on_sheet(s,x,z)
    local _,centre=F.site(s.world)
    return math.abs(z-centre)<half_width and math.abs(x-L.river_x(s.world,z))<half_channel
end

function F.supports(s,x,z,margin)
    local ice=F.ice(s)
    if not ice or s.life.seconds>=ice.expires then return false end
    local _,centre=F.site(s.world)
    if math.abs(z-centre)+margin>=half_width then return false end
    local _,_,limit,load=F.read(s)
    return math.abs(x-L.river_x(s.world,z))<half_channel and limit>=load
end

function F.wadable(s,z)
    local _,centre=F.site(s.world)
    return s.land.wading~=nil and (s.land.swimming or math.abs(z-centre)<4.5)
end

function F.depth(s,x,z)
    if not s.land.wading then return 0 end
    if s.land.swimming then return swimming_depth*s.land.wading end
    local bank=math.min(1,math.abs(x-L.river_x(s.world,z))/half_channel)
    return 1.05*(1-bank*bank)*s.land.wading
end

function F.immersed(s)
    if L.active(s) then return s.land.wading~=nil end
    return s and s.swimming~=nil
end

function F.legacy_depth(s) return swimming_depth*(s.swimming or 0) end

function F.splash(s,flooding)
    if FieldMagic.crosses_water(s) then return false end
    if L.active(s) then
        local x,z=L.position(s)
        if s.land.room or not L.wet(s,x,z) or F.supports(s,x,z,.18) then return false end
        s.land.wading,s.land.swimming,s.land.flooded=0,true,flooding or nil
    elseif s.outside and not s.stair and s.field.kind=="valley" and TowerArt.stream(s.x,s.z,0) then
        s.swimming=0
    else return false end
    s.life.exposure=math.min(1,s.life.exposure+.06)
    Practice.note(s,flooding and "region_flooded" or "field_water_landing")
    return true
end

function F.rising(s,day)
    if not L.active(s) or s.land.room or s.land.wading or s.life.dead or FieldMagic.height(s)>0 then return end
    if L.water_day(s)==day then return end
    local x,z=L.position(s)
    if x*x+z*z>15000^2 and not L.water(s.world,x,z,false,day) then F.splash(s,true) end
end

local function immersion(progress,dt,in_water)
    if in_water then return math.min(1,progress+dt*3.4) end
    local next_progress=progress-dt*3.4
    return next_progress>0 and next_progress or nil
end

function F.wade(s,dt)
    if L.active(s) and s.land.wading then
        local x,z=L.position(s)
        local old=s.land.wading
        s.land.wading=immersion(old,dt,L.wet(s,x,z) and not FieldMagic.crosses_water(s))
        if not s.land.wading then s.land.swimming,s.land.flooded=nil,nil end
        return s.land.wading~=old
    elseif s and s.swimming then
        local old=s.swimming
        s.swimming=immersion(old,dt,TowerArt.stream(s.x,s.z,0))
        return s.swimming~=old
    end
end

function F.advance(s,ice)
    local now=s.life.seconds
    local elapsed=math.min(now,ice.expires)-ice.start
    ice.melted=math.min(ice.initial,ice.melt_rate*elapsed)
    local remainder=ice.initial-ice.melted
    ice.drift=now>=ice.expires and remainder or math.min(remainder,ice.drift_rate*elapsed)
    ice.solid=remainder-ice.drift
    if not L.active(s) or s.land.room or s.land.wading or FieldMagic.crosses_water(s) then return end
    local x,z=L.position(s)
    if F.on_sheet(s,x,z) and not F.supports(s,x,z,.18) and L.wet(s,x,z) then
        s.land.wading=0
        Life.injure(s.life,"strain",1200)
        s.life.exposure=math.min(1,s.life.exposure+.06)
        Practice.note(s,"ford_break","ice")
    end
end
