-- SPDX-License-Identifier: MIT
TowerHouse={}
local H,T=TowerHouse,GreatTower
local transfer,solar=10,17
local closing={transfer=300,solar=420}
local still_capacity,still_flow,still_stroke=1.5,60,.5

local function rate(fire,open,banked)
    return (fire.draft and open or banked)*Life.flue_factor(fire)
end

local function fire_end(fire,time,open,banked)
    return fire.lit and time+fire.fuel/rate(fire,open,banked) or math.huge
end

function H.flue_rate(fire)
    if not fire.lit then return 0 end
    return (fire.draft and 1 or .32)*Life.flue_factor(fire)*(fire.flue.open and .98 or .20)
end

function H.install(s,morning)
    if morning then
        local body=morning.life
        body.charge=s.life.charge
        s.life,s.stock=body,morning.stock
    end
    if not s.tower then return end
    s.tower.furnace=s.tower.furnace or {fuel=0,draft=true,lit=false}
    s.tower.furnace.room=s.tower.furnace.room or 7
    s.tower.freight=s.tower.freight or {reserve_j=18000,worked_j=0,trips=0}
    s.tower.waterworks=s.tower.waterworks or {kitchen=0,bath=0,valve=true,work=0,raised=0}
    s.tower.waterworks.rinse=s.tower.waterworks.rinse or 0
    local service=s.tower.waterworks
    service.still=service.still or {kg=0,open=true,work=0,raised=0,used=0,waste=0}
    s.tower.household=s.tower.household or {purse=24+s.world.seed%8,wages=0,trays=0}
    local b=s.life
    if not s.tower.bedfire then
        local opening=morning and morning.tower
        if opening then s.tower.latches=opening.latches end
        s.tower.bedfire={fuel=b.fuel,lit=b.lit,draft=b.draft,room=b.room,shutters=false,
            flue=opening and b.flue}
        if opening then b.flue=nil end
        s.tower.bath={cold=0,hot=0,waste=0,energy=0}
        b.fuel,b.lit,b.room=0,false,1
    end
    local bath=s.tower.bath
    bath.energy=bath.energy or Life.water(bath.cold,4).energy+Life.water(bath.hot,44).energy
    for _,outlet in ipairs(T.flues) do
        local fire=T.fire(s,outlet[1])
        fire.flue=fire.flue or {open=true,vented=0,spilled=0,air=0}
    end
end

function H.temperature(s,floor)
    if not floor and (s.tower.flight or s.tower.route) then return 5+(s.life.room-5)*.05 end
    floor=floor or s.tower.floor
    if floor==T.bedroom then return s.tower.bedfire.room end
    if floor==T.kitchen then return s.life.room end
    if floor==T.stillhouse then return s.tower.furnace.room end
    if floor==#T.floors then return s.life.outdoor end
    local base=floor<T.foot and 6 or 7
    return base+(s.life.room-base)/(8+math.abs(floor-T.kitchen)*4)
end

function H.before(s)
    if T.inside(s) then
        s.life.stair_air=H.temperature(s)
    end
    if not s.tower then return end
    local d=s.tower.delivery
    local household=s.tower.household
    local time=s.life.seconds
    local due=d and not d.blocked and d.ends or math.huge
    local rain=s.tower.waterworks.rain
    if rain then due=math.min(due,rain.eta) end
    local pipe=s.tower.waterworks.still.pipe
    if pipe and pipe.eta then due=math.min(due,pipe.eta) end
    local firing=s.tower.furnace.flue.firing
    if firing then due=math.min(due,time+firing.remaining) end
    due=math.min(due,fire_end(s.tower.bedfire,time,.00034,.00011),
        fire_end(s.tower.furnace,time,.000052,.000018))
    local worker=household.worker
    if worker then
        if worker.arrives>time then due=math.min(due,worker.arrives) end
        if worker.leaves>time then due=math.min(due,worker.leaves) end
    end
    local job=household.job
    if job and job.prepare and job.prepare>time then due=math.min(due,job.prepare) end
    due=math.min(due,TowerRepairs.next(s))
    if due<math.huge then return math.max(.001,due-time) end
end

local function reserve_leg(s,delivery)
    if delivery.paid==delivery.shelf then return true end
    local freight=s.tower.freight
    local rise=delivery.shelf=="transfer" and T.base(transfer)-T.base(T.kitchen) or T.base(solar)-T.base(transfer)
    local joules=(delivery.kg+4.8)*9.81*rise/.74
    if freight.reserve_j<joules then return false end
    freight.reserve_j=freight.reserve_j-joules
    freight.worked_j=freight.worked_j+joules
    delivery.paid=delivery.shelf
    return true
end

local function resume(s,d,time)
    if d.shelf=="solar" and s.tower.freight_barred then d.stop="bar";return false end
    if not reserve_leg(s,d) then d.stop="reserve";return false end
    d.ends=time+(d.remaining or closing[d.shelf])
    d.blocked,d.stop=false,nil
    return true
end

local function stop(s,d,reason)
    d.remaining=math.max(1,d.ends-s.life.seconds)
    d.blocked,d.stop=true,reason
end

local function load_tray(s)
    local h=s.tower
    if h.delivery or h.breakfast then return "tower_tray_busy",0 end
    if not Life.ladle(s.life) then return "cold_crock",0 end
    h.parcel_serial=(h.parcel_serial or 0)+1
    h.delivery={id=h.parcel_serial,kg=.12,shelf="transfer",blocked=true,remaining=closing.transfer}
    resume(s,h.delivery,s.life.seconds)
    return "tower_tray_loaded",20
end

local function prepare_meal(s)
    local h,b,stock=s.tower,s.life,s.stock
    if b.oats or b.cooked then return "pot" end
    if stock.grain<1 then return "grain" end
    if not b.lit and Life.flue_factor(b)<1 then return "chimney" end
    if not b.lit and ((b.fuel<.15 and stock.wood<1) or stock.tinder<1) then return "fuel" end
    if b.pot.mass<.20 and stock.water<.25 then return "water" end
    if b.pot.mass<.20 then
        local jug=Life.water(.25,4)
        stock.water=stock.water-jug.mass
        b.pot.mass,b.pot.energy=b.pot.mass+jug.mass,b.pot.energy+jug.energy
    end
    if not b.lit then
        b.draft=true
        if b.fuel<.15 then Life.fire(b,stock,"wood") end
        Life.fire(b,stock,"light")
    end
    stock.grain=stock.grain-1
    b.oats,b.cooking=true,0
end

function H.worker(s)
    local worker=s.tower.household.worker
    if not worker or s.life.seconds>=worker.leaves then return nil,"ended" end
    return worker,s.life.seconds<worker.arrives and "road" or "kitchen"
end

local function staff(s)
    local h=s.tower
    local job=h.household.job
    if not job or (job.stage~="ordered" and job.stage~="cooking") then return end
    local _,where=H.worker(s)
    if where=="road" then return end
    if where=="ended" then job.stage,job.reason="held","shift";return end
    if job.stage=="ordered" and s.life.seconds>=job.prepare then
        job.reason=prepare_meal(s)
        job.stage=job.reason and "held" or "cooking"
    elseif job.stage=="cooking" then
        if s.life.cooked and load_tray(s)=="tower_tray_loaded" then
            job.stage,job.tray="freight",h.delivery.id
        elseif not s.life.oats or not s.life.lit and s.life.ritual_seconds<=0 and not s.life.cooked then
            job.stage,job.reason="held","hearth"
        end
    end
end

function H.cage_height(s,leg)
    local h=s.tower
    local a,b=leg=="transfer" and T.kitchen or transfer,leg=="transfer" and transfer or solar
    local d=h.delivery
    if not d or d.shelf~=leg then return T.base(h.breakfast and b or a) end
    local left=d.blocked and (d.remaining or closing[leg]) or d.ends-s.life.seconds
    local fraction=math.max(0,math.min(1,1-left/closing[leg]))
    return T.base(a)+(T.base(b)-T.base(a))*fraction
end

function H.bath_temperature(s)
    local bath=s.tower.bath
    local total=bath.hot+bath.cold
    return total>0 and Life.temperature({mass=total,energy=bath.energy}) or 4
end

function H.freight_help(s,servant)
    local d=s.tower and s.tower.delivery
    if not d or d.carrier or d.shelf~="solar" or d.kg>servant.strength*2 then return false end
    d.carrier=servant.id
    servant.order="guard"
    servant.fuel=servant.fuel-12
    return true
end

function H.discard_jacket(s)
    if not s.tower then return end
    local still=s.tower.waterworks.still
    still.waste=still.waste+s.lab.coolant.mass
end

function H.prime_still(s)
    local still=s.tower.waterworks.still
    if still.primer or still.pipe or not still.open or s.works.well<.10 then return 0 end
    s.works.well=s.works.well-.10
    still.primer=.10
    return .10
end

local function still_service(s,id)
    local tank=s.tower.waterworks
    local still=tank.still
    if id=="tower_still_pump" then
        if not still.open then return "tower_still_closed",0 end
        if still.pipe then return "tower_still_in_pipe",0 end
        local primer=still.primer or 0
        local kg=math.min(still_stroke-primer,tank.kitchen,still_capacity-still.kg-primer)
        if kg<=0 then return "tower_still_empty_or_full",0 end
        tank.kitchen=tank.kitchen-kg
        kg,still.primer=kg+primer,nil
        still.raised=still.raised+kg
        still.work=still.work+kg*9.81*(T.base(T.stillhouse)-T.base(T.kitchen))/.72
        still.pipe={kg=kg,eta=s.life.seconds+(primer>0 and 36 or still_flow)}
        return "tower_still_pumped",18
    elseif id=="tower_still_valve" then
        local pipe=still.pipe
        still.open=not still.open
        if pipe then
            if still.open then pipe.eta,pipe.remaining=s.life.seconds+pipe.remaining,nil
            else pipe.remaining,pipe.eta=math.max(0,pipe.eta-s.life.seconds),nil end
        end
        return still.open and "tower_still_opened" or "tower_still_closed",4
    elseif id=="tower_still_draw" then
        if not s.tools.condenser then return "missing_tool",0 end
        local jacket=s.lab.coolant
        local kg=math.min(.25,still.kg,1.15-jacket.mass)
        if kg<=0 then return "tower_still_empty_or_full",0 end
        local addition=Life.water(kg,4)
        jacket.mass,jacket.energy=jacket.mass+kg,jacket.energy+addition.energy
        still.kg,still.used=still.kg-kg,still.used+kg
        return "tower_still_drawn",12
    elseif id=="tower_still_drain" then
        if not s.tools.condenser then return "missing_tool",0 end
        if s.lab.coolant.mass<=0 then return "empty",0 end
        H.discard_jacket(s)
        s.lab.coolant=Life.water(0,4)
        return "tower_still_drained",25
    end
end

local function warm_room(fire,ambient,burned,dt,conductance,efficiency)
    local balance=ambient+burned*16000000*efficiency/(conductance*dt)
    fire.room=balance+(fire.room-balance)*math.exp(-conductance*dt/120000)
end

function H.advance(s,dt)
    local h=s.tower
    if not h then return end
    local bath=h.bath
    local filled=bath.cold+bath.hot
    if filled>0 then
        local door=TowerRooms.find(s,"bath_room",5)
        local opening=TowerRooms.position(s,door)
        local conductance=1.4+1.7*opening
        bath.energy=Life.exchange_liquid(filled,bath.energy,H.temperature(s,5),conductance,dt)
    end
    local fire=h.bedfire
    local burned=fire.lit and math.min(fire.fuel,rate(fire,.00034,.00011)*dt) or 0
    fire.fuel=math.max(0,fire.fuel-burned)
    Life.flue_step(fire,burned,dt)
    if fire.fuel<.000001 then fire.lit=false end
    warm_room(fire,s.life.outdoor,burned,dt,fire.shutters and 9 or 38,.32)
    local furnace=h.furnace
    burned=0
    if furnace.lit then
        burned=math.min(furnace.fuel,rate(furnace,.000052,.000018)*dt)
        furnace.fuel=furnace.fuel-burned
        if furnace.fuel<.000001 then furnace.lit=false end
    end
    local firing=furnace.flue.firing
    if firing then
        local elapsed=math.min(dt,firing.remaining)
        local fuel=elapsed/firing.remaining*firing.fuel
        burned=burned+fuel
        firing.fuel,firing.remaining=firing.fuel-fuel,firing.remaining-elapsed
        if firing.remaining<=.00001 then furnace.flue.firing=nil end
    end
    Life.flue_step(furnace,burned,dt)
    warm_room(furnace,7,burned,dt,32,.14)
    local service=h.waterworks
    local still=service.still
    if still.pipe and still.pipe.eta and s.life.seconds>=still.pipe.eta-.00001 then
        still.kg=still.kg+still.pipe.kg
        still.pipe=nil
    end
    local rain=service.rain
    if rain and s.life.seconds>=rain.eta-.00001 then
        local retained=math.min(rain.kg,2.5-service.rinse)
        service.rinse=service.rinse+retained
        h.bath.waste=h.bath.waste+rain.kg-retained
        service.rain=nil
    end
    local delivery=h.delivery
    if delivery and delivery.carrier then
        local attendant=FieldMagic.state(s).servant
        if not attendant or attendant.id~=delivery.carrier then
            if not delivery.blocked then stop(s,delivery,"carrier") end
            delivery.carrier=nil
        end
    end
    if delivery and not delivery.blocked and s.life.seconds>=delivery.ends-.00001 then
        if delivery.shelf=="transfer" then
            delivery.shelf="solar"
            delivery.remaining=closing.solar
            delivery.blocked=true
            resume(s,delivery,delivery.ends)
        else
            h.breakfast=delivery
            h.delivery=nil
            h.freight.trips=h.freight.trips+1
            FieldMagicExpansion.delivered(s,delivery)
            local job=h.household.job
            if job and job.tray==delivery.id then
                job.stage="received"
                h.household.trays=h.household.trays+1
            end
        end
    end
    staff(s)
    TowerRepairs.advance(s)
end

function H.act(s,id,value)
    if not T.inside(s) then return end
    local h,b=s.tower,s.life
    if id=="tower_route" then return T.route(s,value) end
    if id=="tower_bar" then return T.bar(s,value) end
    if id=="tower_room_door" then return TowerRooms.toggle(s,value) end
    if id=="tower_gallery" then return T.climb_gallery(s) end
    if id=="tower_cross" then
        if T.cross(s,value) then return "tower_crossed",4 end
        return "tower_route_closed",0
    end
    if id=="tower_fire" and h.floor==T.bedroom and not h.flight then
        return Life.fire(h.bedfire,s.stock,value)
    end
    if id=="tower_lab_fire" and h.floor==T.stillhouse and not h.flight then return Life.fire(h.furnace,s.stock,value) end
    if id=="tower_shutters" and h.floor==T.bedroom then
        h.bedfire.shutters=not h.bedfire.shutters
        return h.bedfire.shutters and "shutters_closed" or "shutters_open",4
    end
    if h.flight then return end
    if id=="tower_hire_fitter" or id=="tower_order_repair" or id=="tower_cancel_repair" then
        return TowerRepairs.act(s,id)
    elseif id=="tower_flue" then
        local fire=T.fire(s,h.floor)
        if not fire then return "not_ready",0 end
        fire.flue.open=not fire.flue.open
        return fire.flue.open and "tower_flue_opened" or "tower_flue_closed",4
    elseif h.floor==T.stillhouse and id:sub(1,12)=="tower_still_" then
        return still_service(s,id)
    elseif id=="tower_hire_cook" and h.floor==T.foot then
        local house=h.household
        if H.worker(s) then return "tower_staff_on_shift",0 end
        local wage=5
        if house.purse<wage then return "tower_staff_no_pay",0 end
        local parish=Overland.site(s.world,"parish")
        local number=1+s.world.seed%parish.households
        local household=Civilization.household(s.world,parish,number)
        local fitter=TowerRepairs.worker(s)
        if fitter and household.id==fitter.home then household=Civilization.household(s.world,parish,1+number%parish.households) end
        local length=assert(Overland.road_distance(s.world,"gate","parish"))
        local arrives=b.seconds+math.ceil(length/1.08)+105
        house.purse,house.wages=house.purse-wage,house.wages+wage
        house.worker={name=household.name,home=household.id,arrives=arrives,leaves=arrives+28800,wage=wage}
        return "tower_staff_hired",60
    elseif id=="tower_order_breakfast" and (h.floor==T.foot or h.floor==T.kitchen) then
        local house=h.household
        local worker=H.worker(s)
        if not worker then return "tower_staff_away",0 end
        local job=house.job
        if h.delivery or h.breakfast or job and (job.stage=="ordered" or job.stage=="cooking") then
            return "tower_tray_busy",0
        end
        house.job={stage="ordered",prepare=math.max(worker.arrives,b.seconds)+45}
        return "tower_staff_ordered",12
    elseif id=="tower_drain" and h.floor==1 then
        local kg=h.bath.waste+h.waterworks.still.waste
        if kg<.02 then return "tower_dry_outfall",0 end
        h.bath.waste,h.waterworks.still.waste=0,0
        h.outflow=(h.outflow or 0)+kg
        return "tower_drained",30
    elseif id=="tower_water_draw" and h.floor==T.kitchen then
        local tank=h.waterworks
        local kg=math.min(.25,tank.kitchen,3-s.stock.water)
        if kg<=0 then return "hoist_empty",0 end
        tank.kitchen=tank.kitchen-kg
        s.stock.water=s.stock.water+kg
        return "poured",12
    elseif id=="tower_water_pump" and h.floor==T.kitchen then
        local tank=h.waterworks
        if not tank.valve then return "tower_pipe_closed",0 end
        local kg=math.min(.5,tank.kitchen,2.5-tank.bath)
        if kg<=0 then return "hoist_empty",0 end
        tank.kitchen,tank.bath=tank.kitchen-kg,tank.bath+kg
        tank.raised=tank.raised+kg
        tank.work=tank.work+kg*9.81*(T.base(5)-T.base(T.kitchen))/.72
        return "tower_pipe_pumped",18
    elseif id=="tower_water_valve" and h.floor==5 then
        local tank=h.waterworks
        tank.valve=not tank.valve
        return tank.valve and "tower_pipe_opened" or "tower_pipe_closed",4
    elseif id=="tower_send_rinse" and h.floor==#T.floors then
        local tank=h.waterworks
        if tank.rain then return "tower_rain_in_pipe",0 end
        local kg=math.min(.25,h.roof_water or 0)
        if kg<.02 then return "empty",0 end
        h.roof_water=h.roof_water-kg
        local descent=T.base(h.floor)-T.base(5)
        tank.rain={kg=kg,eta=b.seconds+descent}
        return "tower_rain_sent",5
    elseif id=="tower_wash" and h.floor==5 then
        local bath=h.bath
        if value=="cold" or value=="hot" or value=="pipe_cold" or value=="pipe_hot" or value=="rain" then
            local tank=h.waterworks
            local source,key,temperature=s.stock,"water",value
            if value=="pipe_cold" or value=="pipe_hot" then
                if not tank.valve then return "tower_pipe_closed",0 end
                source,key,temperature=tank,"bath",value:sub(6)
            elseif value=="rain" then
                source,key,temperature=tank,"rinse","cold"
            end
            if bath.cold+bath.hot>=12 then return "tower_bath_full",0 end
            if temperature=="hot" and b.charge<41800 then return "no_charge",0 end
            if not Practice.take(source,key,.25) then return "empty",0 end
            if temperature=="hot" then b.charge=b.charge-41800 end
            bath[temperature]=bath[temperature]+.25
            bath.energy=bath.energy+Life.water(.25,temperature=="hot" and 44 or 4).energy
            return "tower_bath_filled",22
        end
        if bath.cold+bath.hot<.5 then return "tower_bath_short",0 end
        local temperature=H.bath_temperature(s)
        if temperature>42 then return "tower_bath_hot",0 end
        bath.waste=bath.waste+bath.cold+bath.hot
        bath.cold,bath.hot,bath.energy=0,0,0
        return "tower_washed",150
    elseif id=="tower_load_tray" and h.floor==T.kitchen then
        return load_tray(s)
    elseif id=="tower_freight_wind" and (h.floor==T.kitchen or h.floor==transfer) then
        if h.freight.reserve_j>=22000 then return "tower_freight_full",0 end
        h.freight.reserve_j=math.min(22000,h.freight.reserve_j+6000)
        local d=h.delivery
        if d and d.blocked and d.stop=="reserve" then resume(s,d,b.seconds+120) end
        return "tower_freight_wound",120
    elseif id=="tower_freight_resume" and h.floor==transfer then
        local d=h.delivery
        if not d or not d.blocked or not resume(s,d,b.seconds) then return "tower_freight_held",0 end
        return "tower_freight_resumed",5
    elseif id=="tower_freight" and h.floor==transfer then
        local brake=h.experiments and h.experiments.brake
        if brake and brake.expires>b.seconds then return "tower_brake_held",0 end
        h.freight_barred=not h.freight_barred
        if h.delivery and h.delivery.shelf=="solar" then
            local d=h.delivery
            if not h.freight_barred then resume(s,d,b.seconds)
            elseif not d.blocked then stop(s,d,"bar") end
        end
        return h.freight_barred and "tower_barred" or "tower_unbarred",5
    elseif id=="tower_eat_tray" and h.floor==17 then
        if not h.breakfast then return "tower_tray_empty",0 end
        Life.eat_porridge(b,h.breakfast.kg)
        h.last_delivered=h.breakfast.id
        h.breakfast=nil
        return "eaten",180
    elseif id=="tower_ewer" and h.floor==T.bedroom then
        if not Practice.take(s.stock,"water",.2) then return "empty",0 end
        Life.drink(b,.2)
        return "drunk",30
    elseif id=="tower_roof_water" and h.floor==#T.floors then
        if (h.roof_water or 0)<.02 then return "empty",0 end
        local amount=math.min(h.roof_water,.25)
        h.roof_water=h.roof_water-amount
        s.stock.water=s.stock.water+amount
        return "poured",12
    elseif id=="tower_book" and h.floor==13 then
        if value=="take" and not h.folio_carried then
            h.folio_carried=true
            return "tower_book_taken",15
        elseif value=="return" and h.folio_carried then
            h.folio_carried=nil
            return "tower_book_returned",15
        end
        return "not_ready",0
    end
end
