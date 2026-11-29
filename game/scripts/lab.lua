-- A water-based still with a finite fuel charge and an ice-water condenser jacket.
Lab={cut_end={[0]=0,.30,.75}}
local cp,latent,wood=4180,2256000,16000000
local power={850,1500,2200}
local efficiency={.34,.40,.36}

function Lab.atmosphere(elevation)
    local pressure=101.325*(1-0.0000225577*elevation)^5.2559
    -- Antoine coefficients for water. Pressure is in mmHg and temperature in degrees Celsius.
    local boiling=1730.63/(8.07131-math.log(pressure*7.5006168)/math.log(10))-233.426
    return pressure,boiling
end

function Lab.conditions(s)
    local pressure,boil=Lab.atmosphere(s.world.elevation)
    local change=FieldMagic.value(s,"pressure")
    if change==0 then return pressure,boil end
    pressure=pressure+change
    return pressure,1730.63/(8.07131-math.log(pressure*7.5006168)/math.log(10))-233.426
end

function Lab.install(s)
    s.world.elevation=s.world.elevation or (75+World.stream(s.world.seed,107)(560))
    s.lab=s.lab or {setting=2,coolant={mass=1.15,energy=0,escaped=0}}
    if s.world.tower_version==GreatTower.version then
        s.lab.joints=s.lab.joints or {inlet=true,outlet=true,inlet_loss=0,outlet_loss=0}
    end
    Proof.install(s);Handling.install(s);s.lots=s.lots or {}
    local b=s.batch
    b.lots=b.lots or {}
    if not b.late_kg then
        b.late_kg={}
        for r=1,2 do
            if b.collected[r]==0 then b.cuts[r]=0 end
            -- Older saves identify pure cuts. A previously pooled glass has no measured split.
            if b.cuts[r]==3 then b.late_kg[r]=false
            else b.late_kg[r]=b.cuts[r]==2 and b.collected[r] or 0 end
        end
    end
    if not b.energy then
        b.energy=0;b.wood=0;b.temp=math.max(0,math.min(30,s.life.room))
        b.vapour=b.water*Lab.cut_end[math.min(b.stage,2)]
        b.second_vapour=0;b.second_received=0
    end
end

function Lab.receive(s,key,count,origin)
    local list=s.lots[key] or {}
    if #list==0 or list[#list].origin~=origin then list[#list+1]={origin=origin,count=0} end
    list[#list].count=list[#list].count+count
    s.lots[key]=list;s.stock[key]=(s.stock[key] or 0)+count
end

function Lab.material(s,key)
    if not Practice.take(s.stock,key,1) then return nil end
    local list=s.lots[key] or {}
    local tracked=0
    for _,lot in ipairs(list) do tracked=tracked+lot.count end
    if tracked<=s.stock[key] then return "tower" end
    local first=list[1];local origin=first.origin
    first.count=first.count-1
    if first.count==0 then table.remove(list,1) end
    return origin
end

function Lab.flame(s)
    s.lab.setting=s.lab.setting%3+1
    return "flame_set",4
end

function Lab.ice(s)
    if not s.tools.condenser then return "missing_tool",0 end
    -- Drain the old jacket and refill it with a measured mass of snow.
    TowerHouse.discard_jacket(s)
    s.lab.coolant={mass=1.15,energy=0,escaped=0}
    return "jacket_packed",180
end

function Lab.fire(s)
    return s.tower and s.tower.furnace or s.life
end

function Lab.joint(s,id)
    if not GreatTower.inside(s) or s.tower.floor~=GreatTower.stillhouse or s.tower.flight
        or id~="inlet" and id~="outlet" then return "not_ready",0 end
    if not s.tools.condenser then return "missing_tool",0 end
    local joints=s.lab.joints
    joints[id]=not joints[id]
    return joints[id] and "tower_joint_seated" or "tower_joint_loosened",5
end

local function leak(s,id,kg)
    if kg<=0 then return end
    local joints=s.lab.joints
    local loss=id.."_loss"
    joints[loss]=joints[loss]+kg
    local marks=s.tower.experiments
    local collar=marks and marks.collar
    if collar and collar.instrument and not collar.joint and s.life.seconds<collar.expires then
        collar.joint,collar.blue,collar.wetted=id,true,s.life.seconds
    end
end

function Lab.transfer(s,liquid_mass,wanted,temp,limit_s)
    local _,boil=Lab.conditions(s)
    local sensible=math.max(0,boil-temp)*liquid_mass*cp
    local need=sensible+wanted*latent
    local setting=s.lab.setting
    local fire=Lab.fire(s)
    local watts=power[setting]*Life.flue_factor(fire)
    local available=math.min(need,fire.fuel*wood*efficiency[setting],limit_s and watts*limit_s or need)
    local used=available/(wood*efficiency[setting])
    local seconds=math.ceil(available/watts)
    fire.fuel=math.max(0,fire.fuel-used)
    if fire.flue and used>0 then fire.flue.firing={fuel=used,remaining=seconds} end
    local b=s.batch
    b.wood=b.wood+used;b.energy=b.energy+available
    local heated=liquid_mass>0 and math.min(boil,temp+available/(cp*liquid_mass)) or temp
    local vapour=math.min(wanted,math.max(0,(available-sensible)/latent))
    local jacket=s.lab.coolant
    local capacity=math.max(0,jacket.mass*(334000+cp*62)-jacket.energy)
    local joints=s.lab.joints
    local outside=joints and not joints.inlet and .17*vapour or 0
    local recovered=math.min(vapour-outside,capacity/latent)
    Life.heat(jacket,recovered*latent)
    local drip=joints and not joints.outlet and .12*recovered or 0
    if joints then
        leak(s,"inlet",outside)
        leak(s,"outlet",drip)
        s.tower.waterworks.still.waste=s.tower.waterworks.still.waste+drip
    end
    recovered=recovered-drip
    return vapour,recovered,heated,seconds,outside+drip
end

function Lab.draw(b,r,kg,sink)
    local total=b.collected[r]
    if total-kg<1e-12 then kg=total end
    Proof.remove(b,r,kg,sink)
    local remaining=total-kg
    if remaining==0 then b.cuts[r]=0;b.late_kg[r]=0
    elseif b.late_kg[r] then b.late_kg[r]=b.late_kg[r]*remaining/total end
    b.collected[r]=remaining
    return kg
end

function Lab.waste(s)
    local b=s.batch;local r=b.receiver
    if b.collected[r]<=0 then return "empty_receiver",0 end
    local lost=Lab.draw(b,r,math.min(.010,b.collected[r]),"waste")
    b.spill=b.spill+lost
    return "decanted",8
end
