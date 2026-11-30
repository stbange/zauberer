-- SPDX-License-Identifier: MIT
local L,C=Overland,Civilization

local function place(s,x,z)
    L.place(s,x,z)
    s.outside=true
    if ui.run==s then ui.x,ui.z=s.x,s.z end
    assert(Campaign.persist(s,eng.save))
end

local function court(s,id)
    local site=L.site(s.world,id)
    return L.building(site,Wards.at(site,"court"))
end

local function approach(s,id)
    place(s,L.building_point(court(s,id),0,L.hall.half_depth+1.4))
end

local function open_book(s,id)
    walk_door(court(s,id),true)
    walk_overland(L.room_point(s,0,-1.6))
    local x,z=L.room_point(s,0,-3)
    inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,"land_ward_court")
    label("loc.history_grain_book")
end

local function find(key,...)
    local text=string.format(Words[key],...)
    assert(ui.view().body:find(text,1,true),text)
end

local function exercise()
    if harvest_phase=="setup" then
        local s=Campaign.birth(493,"rule","comfort",eng.save,GreatTower.version)
        s.life.seconds=12600;s.life.coat=true;s.field.coat=true
        local stock=s.civil.supply.province
        stock.food=2*stock.use+360
        approach(s,"capital")
        return
    end
    local s=assert(ui.run)
    local cargo=s.civil.cargo
    if harvest_phase=="dispatch" then
        open_book(s,"capital");label("do.history_credit")
        assert(s.civil.cargo.kg==240)
        find("history.grain_debit",87);find("history.grain_unpaid",87)
    elseif harvest_phase=="approach_wagon" then
        s.life.seconds=cargo.loaded+1450
        local x,z,yaw=C.wagon_pose(s)
        local angle=math.rad(yaw)
        place(s,x+1.35*math.cos(angle),z-1.35*math.sin(angle))
    elseif harvest_phase=="wagon" then
        local x,z=C.wagon_pose(s)
        assert(L.on_road(s.world,x,z))
        inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,"land_wagon")
        find("history.wagon_board",cargo.id,cargo.kg,Words["history.place."..L.site(s.world,"province").name],
            Words["history.place."..L.site(s.world,"capital").name])
        local seconds=s.life.seconds
        for _=1,15 do tick() end
        assert(s.life.seconds==seconds and C.wagon_pose(s)==x)
    elseif harvest_phase=="approach_seller" or harvest_phase=="approach_receipt" then
        approach(s,"province")
    elseif harvest_phase=="seller" then
        open_book(s,"province")
        find("history.grain_credit",cargo.price);find("history.grain_unpaid",cargo.price)
    elseif harvest_phase=="approach_receiver" then
        s.life.seconds=cargo.eta-20
        approach(s,"capital")
    elseif harvest_phase=="receive" then
        open_book(s,"capital")
        assert(cargo and not cargo.paid and s.civil.supply.capital.imports==0)
        label("do.wait")
        assert(not s.civil.cargo and s.civil.supply.capital.imports==cargo.kg and #s.civil.receipts==1)
        local receipt=s.civil.receipts[1]
        find("history.grain_received",receipt.day+1);find("history.grain_unpaid",cargo.price)
        local crown,court=s.civil.supply.capital,s.civil.supply.province
        local purse,credit=crown.credit,court.credit
        label("do.history_settle")
        assert(crown.credit==purse-cargo.price and court.credit==credit+cargo.price and receipt.paid_at)
        find("history.grain_paid",cargo.price)
    else
        open_book(s,"province")
        local receipt=s.civil.receipts[1]
        find("history.grain_credit",0);find("history.grain_paid",receipt.price)
        assert(receipt.id==1 and #s.civil.receipts==1 and receipt.paid_at>=receipt.arrived)
        assert(eng.save.write("grain_witness",Codec.json({id=receipt.id,mass=receipt.kg,
            price=receipt.price,owed=s.civil.debts,arrival=receipt.arrived,paid=receipt.paid_at})))
    end
    assert(ui.flush())
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The grain accounts did not settle") end
