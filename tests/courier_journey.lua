-- SPDX-License-Identifier: MIT
local L,C=Overland,Civilization

local function place(s,x,z)
    L.place(s,x,z)
    s.outside=true
    if ui.run==s then ui.x,ui.z=s.x,s.z end
    assert(Campaign.persist(s,eng.save))
end

local function doorway(s,id,office)
    local site=L.site(s.world,id)
    return L.building(site,office and Wards.at(site,office))
end

local function prepare(s,id,office)
    place(s,L.building_point(doorway(s,id,office),0,L.hall.half_depth+1.3))
end

local function desk(s,id,office)
    walk_door(doorway(s,id,office),true)
    walk_overland(L.room_point(s,0,-1.6))
    local x,z=L.room_point(s,0,-3)
    inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,office and "land_ward_"..office or "land_"..id)
end

local function text(key,...)
    local line=string.format(Words[key],...)
    assert(ui.view().body:find(line,1,true),line)
end

local function receipts(s)
    local count=0
    for _,note in ipairs(s.notes) do if note.kind=="history_courier_arrived" then count=count+1 end end
    return count
end

local function exercise()
    if courier_phase=="setup" then
        local s=Campaign.birth(493,"rule","comfort",eng.save,GreatTower.version)
        s.life.seconds=13500
        s.life.coat=true;s.field.coat=true
        prepare(s,"market")
        return
    end
    local s=assert(ui.run)
    local courier=s.civil.courier
    if courier_phase=="legacy" then
        assert(s.world.seed==493 and s.world.vow=="rule" and courier.source=="beam")
        assert(courier.from=="market" and courier.to=="capital" and not courier.court_door)
        assert(math.abs(courier.dispatch-13596.537157799)<1e-7 and math.abs(courier.eta-33787.537157799)<1e-7)
        assert(courier.messenger==15 and courier.recipient==12 and receipts(s)==0)
    elseif courier_phase=="legacy_receipt" then
        assert(not courier and s.civil.testimony.source=="beam" and receipts(s)==1)
        assert(math.abs(s.civil.testimony.arrived-33787.537157799)<1e-7)
        Civilization.advance(s)
        assert(receipts(s)==1)
    elseif courier_phase=="legacy_rollback" then
        local market=L.site(s.world,"market")
        local credit=s.civil.supply.market.credit
        assert(not courier and not s.civil.testimony and credit==market.households*3)
        assert(s.land.room=="market" and s.civil.proof.beam)
        local x,z=L.room_point(s,0,-3)
        inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,"land_market")
        label("do.history_courier")
        assert(s.civil.courier.court_door and s.civil.supply.market.credit==credit-18 and receipts(s)==0)
    elseif courier_phase=="dispatch" then
        desk(s,"market")
        label("do.history_beam")
        local credit=s.civil.supply.market.credit
        label("do.history_courier")
        courier=assert(s.civil.courier)
        assert(courier.source=="beam" and not s.civil.testimony and s.civil.supply.market.credit==credit-18)
        assert(courier.eta-courier.dispatch>L.road_distance(s.world,"market","capital")/1.14)
    elseif courier_phase=="approach_messenger" then
        s.life.seconds=math.floor((courier.dispatch+courier.eta)/2)
        local x,z,yaw=C.courier_pose(s)
        local angle=math.rad(yaw)
        place(s,x+1.5*math.cos(angle),z-1.5*math.sin(angle))
        assert(eng.save.write("courier_pose",Codec.save({x=x,z=z,messenger=courier.messenger})))
    elseif courier_phase=="messenger" then
        local x,z=C.courier_pose(s)
        local pose=assert(Codec.load(eng.save.read("courier_pose")))
        assert(x==pose.x and z==pose.z and courier.messenger==pose.messenger and L.on_road(s.world,x,z))
        inspect(x-s.land.cx*L.chunk,z-s.land.cz*L.chunk,"land_courier")
        local person=function(id) return C.person_name(id,function(key) return Words[key] end) end
        local court=C.site_name(s.world,L.site(s.world,"capital"),function(key) return Words[key] end)
        text("history.courier_case",person(courier.messenger),courier.year,Words["history.source.beam"],court)
        local now=s.life.seconds
        for _=1,20 do tick() end
        assert(s.life.seconds==now and C.courier_pose(s)==x)
    elseif courier_phase=="approach_court" then
        s.life.seconds=courier.eta-155
        prepare(s,"capital","court")
    else
        desk(s,"capital","court")
        assert(s.civil.courier and not s.civil.testimony)
        for _=1,6 do
            if s.civil.testimony then break end
            label("do.wait")
        end
        local receipt=assert(s.civil.testimony)
        assert(receipt.arrived==courier.eta and receipt.recipient==Wards.at(L.site(s.world,"capital"),"court").keeper)
        text("history.courier_receipt",receipt.year,Words["history.source.beam"])
        local found=receipts(s)
        assert(found==1 and not s.civil.courier)
        assert(eng.save.write("courier_witness",Codec.json({count=found,year=receipt.year,
            elapsed=receipt.arrived-receipt.dispatch,messenger=receipt.messenger,recipient=receipt.recipient})))
    end
    assert(ui.flush())
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end

function playtest_verify() assert(game.state.playtest_done,"The sealed dispatch did not reach the court") end
