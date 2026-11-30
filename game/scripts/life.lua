-- MIT. Energy is measured in J, mass in kg, temperatures in degrees Celsius.
Life = {}
local specific_heat, latent_fusion, latent_vapour = 4180, 334000, 2256000
local ice_heat, room_capacity, pot_conductance = 2100, 120000, 1.2
local dehydration_time, hunger_time = 96000, 150000
local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end

function Life.water(kg, degrees)
    local enthalpy=degrees<0 and ice_heat*degrees or latent_fusion+specific_heat*degrees
    return {mass=kg, energy=kg*enthalpy, escaped=0}
end

function Life.add_snow(pot,kg,degrees)
    pot.mass=pot.mass+kg
    pot.energy=pot.energy+kg*ice_heat*math.min(0,degrees)
end

function Life.temperature(pot)
    if pot.mass <= 0 then return 0 end
    if pot.energy<0 then return pot.energy/(pot.mass*ice_heat) end
    return clamp((pot.energy / pot.mass - latent_fusion) / specific_heat, 0, 100)
end

function Life.exchange_liquid(kg, energy, ambient, conductance, seconds)
    -- Exact heat exchange over an interval with a fixed air temperature.
    local equilibrium = kg * (latent_fusion + specific_heat * ambient)
    local decay = math.exp(-conductance * seconds / (kg * specific_heat))
    return equilibrium + (energy - equilibrium) * decay
end

function Life.liquid(pot)
    return clamp(pot.energy / latent_fusion, 0, pot.mass)
end

function Life.heat(pot, joules)
    if pot.mass <= 0 then return end
    pot.energy = pot.energy + joules
    local boiling = latent_fusion + 100 * specific_heat
    local lost = clamp((pot.energy - pot.mass * boiling) / latent_vapour, 0, pot.mass)
    pot.escaped = pot.escaped + lost
    pot.mass = pot.mass - lost
    if lost > 0 then pot.energy = pot.mass * boiling end
end

function Life.start()
    return {seconds=0, room=1, outdoor=-9, fuel=0, lit=false, draft=true,
        pot=Life.water(0.25, 4), oats=false, cooked=false, meal=false, cooking=0,
        hydration=0.72, nutrition=0.60, exposure=0, injury=0, dead=false,
        ritual_seconds=0, charge=0, rival_seconds=0}
end

function Life.flue_factor(fire)
    return fire.flue and not fire.flue.open and .32 or 1
end

function Life.flue_step(fire,burned,dt)
    local flue=fire.flue
    if not flue then return end
    local draft=flue.open and .98 or .20
    local total=6*burned
    local spilled=total*(1-draft)
    local loss=dt/(flue.open and 85 or 420)
    local decay=math.exp(-loss)
    flue.vented=flue.vented+total*draft
    flue.spilled=flue.spilled+spilled
    -- Constant emission and ventilation over the step. Lingering smoke can
    -- clear between firings and survives unloading the room or saving here.
    flue.air=flue.air*decay+spilled*(1-decay)/loss
end

function Life.fire(body,stock,action)
    if action=="wood" then
        if not Practice.take(stock,"wood",1) then return "empty",0 end
        body.fuel=body.fuel+.6
        return "wood_added",20
    elseif action=="light" then
        if body.lit then return "already_lit",0 end
        if body.fuel<=0 then return "need_wood",0 end
        if not body.draft then return "need_draft",0 end
        if Life.flue_factor(body)<1 then return "tower_flue_light",0 end
        if not Practice.take(stock,"tinder",1) then return "empty",0 end
        body.lit=true
        return "new_flame",25
    elseif action=="draft" then
        body.draft=not body.draft
        return body.draft and "draft_open" or "draft_shut",4
    end
    return "not_ready",0
end

function Life.injure(body,kind,seconds)
    if body.injury<seconds then
        body.injury=seconds;body.wound=kind;body.support=0
    end
end

function Life.supported(body)
    return body.injury>0 and (body.support or 0)>0
end

function Life.trail_speed(body)
    if body.injury<=0 then return 1.35 end
    return Life.supported(body) and 1.12 or .85
end

function Life.dress(body,stock)
    if body.injury<=0 then return "unhurt",0 end
    if Life.supported(body) then return "dressing_sound",0 end
    if (stock.linen or 0)<1 or stock.water<.1 then return "dressing_short",0 end
    stock.linen=stock.linen-1;stock.water=stock.water-.1
    body.support=21600
    return "dressed",180
end

function Life.conductance(body) return body.shutters and 9 or 38 end

function Life.ration(body,mass)
    body.nutrition=math.min(1,body.nutrition+mass*(.18/.16))
end

function Life.drink(body,mass)
    body.hydration=math.min(1,body.hydration+mass*1.1)
end

function Life.drink_pot(body)
    local pot=body.pot
    if body.oats or body.cooked then return "pot_is_meal",0 end
    local cup=.1
    if Life.liquid(pot)+1e-12<cup then return "pot_short",0 end
    local temperature=Life.temperature(pot)
    if temperature>60 then return "pot_steams",0 end
    -- A dipped cup takes liquid and its enthalpy. The floating ice stays in the pot.
    pot.mass=math.max(0,pot.mass-cup)
    pot.energy=pot.mass>0 and math.max(0,pot.energy-cup*(latent_fusion+specific_heat*temperature)) or 0
    Life.drink(body,cup)
    return "pot_drunk",30
end

function Life.ladle(body)
    if not body.cooked or body.pot.mass<.12 then return false end
    local fraction=(body.pot.mass-.12)/body.pot.mass
    body.pot.mass=body.pot.mass-.12; body.pot.energy=body.pot.energy*fraction
    body.oats=false;body.cooked=false;body.cooking=0
    return true
end

function Life.eat_porridge(body,mass)
    body.meal=true;body.nutrition=math.min(1,body.nutrition+mass*(.25/.12))
end

function Life.serve(body)
    if Life.ladle(body) then Life.eat_porridge(body,.12) end
end

local function burn_rate(body)
    return (body.draft and 0.00034 or 0.00011)*(1+0.25*(body.airflow or 0))*Life.flue_factor(body)
end

local function exchange_pot(body,dt)
    local pot=body.pot
    if pot.mass<=0 then return end
    -- q = G dt (T_room_final - T_pot_final). The room gives up exactly q.
    -- Eliminating its final temperature gives this effective heat capacity in J/K.
    local coupling=1/(1/(pot_conductance*dt)+1/room_capacity)
    local available=pot.energy+coupling*body.room
    local melted=pot.mass*latent_fusion
    local temperature=0
    if available<0 then
        temperature=available/(pot.mass*ice_heat+coupling)
    elseif available>melted then
        temperature=math.min(100,(available-melted)/(pot.mass*specific_heat+coupling))
    end
    local q=coupling*(body.room-temperature)
    local to_vapour=pot.mass*(latent_fusion+100*specific_heat+latent_vapour)-pot.energy
    q=math.min(q,to_vapour)
    Life.heat(pot,q)
    body.room=body.room-q/room_capacity
end

local function interval(body, dt, burning, outside, magical)
    if dt <= 0 then return end
    local rate = burn_rate(body)
    local power = burning and (rate * 16000000 * 0.32) or 0
    local magic_power=magical and (body.ritual_watts or 200) or 0
    local burned=burning and rate*dt or 0
    body.fuel=math.max(0,body.fuel-burned)
    Life.flue_step(body,burned,dt)
    body.ritual_seconds=math.max(0,body.ritual_seconds-dt)
    if magical then body.charge=math.max(0,body.charge-magic_power*dt) end
    local conductance=Life.conductance(body)
    local admitted=magic_power+(body.field_magic_coal or 0)
    local equilibrium=body.outdoor+(power*.82+admitted)/conductance
    body.room=equilibrium+(body.room-equilibrium)*math.exp(-conductance*dt/room_capacity)
    body.hearth_j=(body.hearth_j or 0)+admitted*dt
    Life.heat(body.pot,power*.18*dt)
    exchange_pot(body,dt)
    if body.oats and Life.temperature(body.pot) >= 80 then
        body.cooking = body.cooking + dt
        if body.cooking >= 45 then body.cooked = true end
    end
    body.hydration = math.max(0, body.hydration - dt / dehydration_time)
    body.nutrition = math.max(0, body.nutrition - dt / hunger_time)
    local ambient = outside and ((body.field_temperature or body.outdoor)+(body.coat and 6 or 0)) or body.room
    if body.stair_air then ambient=body.stair_air+(body.coat and 6 or 0) end
    if (body.shelter_seconds or 0)>0 then
        ambient=15;body.shelter_seconds=math.max(0,body.shelter_seconds-dt)
    end
    ambient=ambient+(body.field_magic_warmth or 0)
    local cold = ambient < 3 and ((3 - ambient) / 12) or -0.9
    body.exposure = clamp(body.exposure + cold * dt / 25000, 0, 1)
    if body.injury > 0 and ambient > 6 and body.hydration > 0 then
        body.injury = math.max(0, body.injury - dt)
    end
    if (body.support or 0)>0 then body.support=math.max(0,body.support-dt) end
    if body.injury==0 then body.wound=nil;body.support=nil end
    body.seconds = body.seconds + dt
    body.rival_seconds = body.rival_seconds + dt
    if body.hydration <= 0 or body.nutrition <= 0 or body.exposure >= 1 then body.dead = true end
end

function Life.spend(body, seconds, outside, before, after)
    local remaining = math.max(0, seconds)
    while remaining > 0.00001 and not body.dead do
        local event=before and before()
        local burning = body.lit and body.fuel > 0.000001
        local active=body.ritual_seconds>.0001
        local magical=active and not body.bypass and body.charge>=.1
        local vital=math.min(body.hydration*dehydration_time,body.nutrition*hunger_time)
        local dt=math.min(remaining,60,event or 60,vital)
        if active then dt=math.min(dt,body.ritual_seconds) end
        if burning then dt = math.min(dt, body.fuel / burn_rate(body)) end
        if magical then dt = math.min(dt, body.ritual_seconds, body.charge / (body.ritual_watts or 200)) end
        interval(body, dt, burning, outside, magical)
        if dt==vital then body.dead=true end
        if after then after(dt) end
        if body.fuel <= 0.000001 then body.lit = false end
        remaining = remaining - dt
    end
end
