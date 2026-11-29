-- SPDX-License-Identifier: MIT
TowerHouse={}
local H,T=TowerHouse,GreatTower
local transfer,solar=10,17
local closing={transfer=300,solar=420}

function H.install(s,morning)
    if morning then
        local body=morning.life
        body.charge=s.life.charge
        s.life,s.stock=body,morning.stock
    end
    if not s.tower then return end
    s.tower.furnace=s.tower.furnace or {fuel=0,draft=true,lit=false}
    s.tower.freight=s.tower.freight or {reserve_j=18000,worked_j=0,trips=0}
    s.tower.waterworks=s.tower.waterworks or {kitchen=0,bath=0,valve=true,work=0,raised=0}
    if s.tower.bedfire then return end
    local b=s.life
    s.tower.bedfire={fuel=b.fuel,lit=b.lit,draft=b.draft,room=b.room,shutters=false}
    s.tower.bath={cold=0,hot=0,waste=0}
    b.fuel,b.lit,b.room=0,false,1
end

function H.temperature(s)
    local floor=s.tower.floor
    if s.tower.flight or s.tower.route then return 5+(s.life.room-5)*.05 end
    if floor==T.bedroom then return s.tower.bedfire.room end
    if floor==T.kitchen then return s.life.room end
    if floor==#T.floors then return s.life.outdoor end
    local base=floor<T.foot and 6 or 7
    return base+(s.life.room-base)/(8+math.abs(floor-T.kitchen)*4)
end

function H.before(s)
    if T.inside(s) then
        s.life.stair_air=H.temperature(s)
    end
    local d=s.tower and s.tower.delivery
    if d and not d.blocked then return math.max(.001,d.ends-s.life.seconds) end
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
    return total>0 and (4*bath.cold+44*bath.hot)/total or 4
end

function H.freight_help(s,servant)
    local d=s.tower and s.tower.delivery
    if not d or d.carrier or d.shelf~="solar" or d.kg>servant.strength*2 then return false end
    d.carrier=servant.id
    servant.order="guard"
    servant.fuel=servant.fuel-12
    return true
end

function H.advance(s,dt)
    local h=s.tower
    if not h then return end
    local fire=h.bedfire
    local rate=fire.draft and .00034 or .00011
    local burned=fire.lit and math.min(fire.fuel,rate*dt) or 0
    fire.fuel=math.max(0,fire.fuel-burned)
    if fire.fuel<.000001 then fire.lit=false end
    local sink=fire.shutters and 9 or 38
    local balance=s.life.outdoor+burned*16000000*.32/(sink*dt)
    fire.room=balance+(fire.room-balance)*math.exp(-sink*dt/120000)
    local furnace=h.furnace
    if furnace.lit then
        furnace.fuel=math.max(0,furnace.fuel-(furnace.draft and .000052 or .000018)*dt)
        if furnace.fuel<.000001 then furnace.lit=false end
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
        end
    end
end

function H.act(s,id,value)
    if not T.inside(s) then return end
    local h,b=s.tower,s.life
    if id=="tower_route" then return T.route(s,value) end
    if id=="tower_gallery" then return T.climb_gallery(s) end
    if id=="tower_cross" then
        if T.cross(s,value) then return "tower_crossed",4 end
        return "tower_route_closed",0
    end
    if id=="tower_fire" and h.floor==T.bedroom and not h.flight then
        return Life.fire(h.bedfire,s.stock,value)
    end
    if id=="tower_lab_fire" and h.floor==6 and not h.flight then return Life.fire(h.furnace,s.stock,value) end
    if id=="tower_shutters" and h.floor==T.bedroom then
        h.bedfire.shutters=not h.bedfire.shutters
        return h.bedfire.shutters and "shutters_closed" or "shutters_open",4
    end
    if h.flight then return end
    if id=="tower_bar" then
        for _,d in ipairs(T.doors(h.floor)) do
            if d.id==value and (s.x-d.x)^2+(s.z-d.z)^2<=2.16^2 then
                local key=T.door_key(d)
                h.doors[key]=not h.doors[key]
                h.door_revision=(h.door_revision or 0)+1
                return h.doors[key] and "tower_barred" or "tower_unbarred",4
            end
        end
    elseif id=="tower_drain" and h.floor==1 then
        local kg=h.bath.waste
        if kg<.02 then return "tower_dry_outfall",0 end
        h.bath.waste=0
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
    elseif id=="tower_wash" and h.floor==5 then
        local bath=h.bath
        if value=="cold" or value=="hot" or value=="pipe_cold" or value=="pipe_hot" then
            local tank=h.waterworks
            local source,key,temperature=s.stock,"water",value
            if value=="pipe_cold" or value=="pipe_hot" then
                if not tank.valve then return "tower_pipe_closed",0 end
                source,key,temperature=tank,"bath",value:sub(6)
            end
            if bath.cold+bath.hot>=12 then return "tower_bath_full",0 end
            if temperature=="hot" and b.charge<41800 then return "no_charge",0 end
            if not Practice.take(source,key,.25) then return "empty",0 end
            if temperature=="hot" then b.charge=b.charge-41800 end
            bath[temperature]=bath[temperature]+.25
            return "tower_bath_filled",22
        end
        if bath.cold+bath.hot<.5 then return "tower_bath_short",0 end
        local temperature=H.bath_temperature(s)
        if temperature>42 then return "tower_bath_hot",0 end
        bath.waste=bath.waste+bath.cold+bath.hot
        bath.cold,bath.hot=0,0
        return "tower_washed",150
    elseif id=="tower_load_tray" and h.floor==T.kitchen then
        if h.delivery or h.breakfast then return "tower_tray_busy",0 end
        if not Life.ladle(b) then return "cold_crock",0 end
        h.parcel_serial=(h.parcel_serial or 0)+1
        h.delivery={id=h.parcel_serial,kg=.12,shelf="transfer",blocked=true,remaining=closing.transfer}
        resume(s,h.delivery,b.seconds)
        return "tower_tray_loaded",20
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
