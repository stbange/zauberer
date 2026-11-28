-- SPDX-License-Identifier: MIT
TowerHouse={}
local H,T=TowerHouse,GreatTower

function H.install(s,morning)
    if morning then
        local body=morning.life
        body.charge=s.life.charge
        s.life,s.stock=body,morning.stock
    end
    if not s.tower then return end
    s.tower.furnace=s.tower.furnace or {fuel=0,draft=true,lit=false}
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
        if s.tower.delivery and not s.tower.delivery.blocked then
            return math.max(.001,s.tower.delivery.ends-s.life.seconds)
        end
    end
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
    if delivery and not delivery.blocked and s.life.seconds>=delivery.ends-.00001 then
        if delivery.shelf=="transfer" then
            delivery.shelf="solar"
            delivery.ends=delivery.ends+420
            delivery.blocked=h.freight_barred or false
        else
            h.breakfast=delivery
            h.delivery=nil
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
    elseif id=="tower_wash" and h.floor==5 then
        local bath=h.bath
        if value=="cold" or value=="hot" then
            if bath.cold+bath.hot>=12 then return "tower_bath_full",0 end
            if not Practice.take(s.stock,"water",.25) then return "empty",0 end
            if value=="hot" then
                if b.charge<41800 then s.stock.water=s.stock.water+.25;return "no_charge",0 end
                b.charge=b.charge-41800
            end
            bath[value]=bath[value]+.25
            return "tower_bath_filled",22
        end
        if bath.cold+bath.hot<.5 then return "tower_bath_short",0 end
        bath.waste=bath.waste+bath.cold+bath.hot
        bath.cold,bath.hot=0,0
        return "tower_washed",150
    elseif id=="tower_load_tray" and h.floor==T.kitchen then
        if h.delivery or h.breakfast then return "tower_tray_busy",0 end
        if not Life.ladle(b) then return "cold_crock",0 end
        h.parcel_serial=(h.parcel_serial or 0)+1
        h.delivery={id=h.parcel_serial,kg=.12,shelf="transfer",ends=b.seconds+300,blocked=false}
        return "tower_tray_loaded",20
    elseif id=="tower_freight" and h.floor==10 then
        local brake=h.experiments and h.experiments.brake
        if brake and brake.expires>b.seconds then return "tower_brake_held",0 end
        h.freight_barred=not h.freight_barred
        if h.delivery and h.delivery.shelf=="solar" then
            local d=h.delivery
            if d.blocked then d.ends=b.seconds+(d.remaining or 420)
            else d.remaining=math.max(1,d.ends-b.seconds) end
            d.blocked=h.freight_barred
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
