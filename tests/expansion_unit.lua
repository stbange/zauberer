-- SPDX-License-Identifier: MIT
local T,L,C,M=GreatTower,Overland,Civilization,FieldMagic
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function near(a,b) assert(math.abs(a-b)<.000001,tostring(a).." ~= "..tostring(b)) end
local function store()
    local records={}
    return {read=function(k) return records[k] end,write=function(k,v) records[k]=v;return true end,records=records}
end
local layouts,events,biomes={},{},{}
for seed=1,64 do
    for _,vow in ipairs(World.vows) do
        local w=World.generate(seed,vow,"comfort",T.version)
        if seed%8==0 then eq(Codec.save(w),Codec.save(World.generate(seed,vow,"comfort",T.version))) end
        local d=w.distance
        assert(d.sight>=2600 and d.sight<=d.village and d.village<=3400)
        local home=L.site(w,"parish")
        assert(home and home.households>=20 and home.households<=60)
        for _,site in ipairs(w.landscape.places) do
            assert(L.on_road(w,site.x,site.z))
            assert(not L.water(w,site.x,site.z))
            local d=L.road_distance(w,"gate",site.id)
            assert(d>0 and d==L.road_distance(w,site.id,"gate"))
            if site.wards then
                local doors=0
                for _,ward in ipairs(site.wards) do
                    assert(L.on_road(w,ward.x,ward.z) and not L.water(w,ward.x,ward.z))
                    assert(Words["open.land_ward_"..ward.kind])
                    doors=doors+ward.lots
                end
                eq(doors,site.households)
                local last=L.plot(w,site,site.households)
                assert((last.x-site.x)^2+(last.z-site.z)^2<185^2)
            end
        end
        layouts[home.style]=true
        local plot=L.plot(w,home,3)
        eq(Codec.save(plot),Codec.save(L.plot(w,home,3)))
        eq(L.ground(w,plot.x,plot.z),L.ground(w,plot.x,plot.z))
        assert(not L.site(w,"unmapped"))
        local h=w.civilization
        assert(#h.contacts==6 and h.cults[1].form~=h.cults[2].form)
        assert(h.cults[1].god~=h.cults[2].god)
        local years={}
        for _,e in ipairs(h.chronicle) do
            assert(e.year<h.year and (not e.cause or years[e.cause]<e.year))
            assert(not e.second or years[e.second]<e.year)
            years[e.id]=e.year
        end
        local timeline=h.records
        for _,d in pairs(timeline.documents) do
            assert(d.written>=d.dated and d.dated>=timeline.epochs[d.calendar] and d.written<h.year)
            if d.source then
                local origin=timeline.documents[d.source]
                assert(origin.written<d.written and origin.dated==d.dated)
            end
        end
        events[h.event]=true
        for i=-3,3 do
            local x,z=i*887000,seed*251000
            biomes[L.biome(w,x,z)]=true
            local r=L.region_at(w,math.floor(x/L.region),math.floor(z/L.region))
            if r.outlet then assert(r.outlet.rank<r.rank) end
            local lat,east=L.sky(w,x,z);assert(math.abs(lat)<=72 and east>=0 and east<24)
        end
        local a,b=L.edge(w,-2,3,-1,3),L.edge(w,-1,3,-2,3)
        eq(a[1],b[1]);eq(a[2],b[2])
        local c,d=L.edge(w,-2,3,-2,4),L.edge(w,-2,4,-2,3)
        eq(c[1],d[1]);eq(c[2],d[2])
    end
end
assert(layouts.ferry and layouts.roadside and layouts.hamlets)
assert(events.river and events.ash and events.tide and events.canal)
local coast=World.generate(733,"research","comfort",T.version)
local tidal,dry=false,false
for x=-51000,51000,1379 do
    if L.biome(coast,x,27200)=="coast" then
        if L.water(coast,x,27200) then tidal=true
        elseif L.ground(coast,x,27200)>-Parish.tower_height-10 then dry=true end
    end
end
assert(tidal and dry)
local terminal
for x=-4,4 do for z=-4,4 do
    local flow=L.water_balance(coast,x,z)
    eq(flow.rain+flow.incoming,flow.outgoing+flow.soil+flow.terminal)
    local incoming=0
    for _,offset in ipairs({{0,-1},{1,0},{0,1},{-1,0}}) do
        local peerx,peerz=x+offset[1],z+offset[2]
        local peer=L.region_at(coast,peerx,peerz)
        if peer.outlet and peer.outlet.x==x and peer.outlet.z==z then
            incoming=incoming+L.water_balance(coast,peerx,peerz).outgoing
        end
    end
    eq(flow.incoming,incoming)
    if flow.sink=="lake" then
        terminal=terminal or {x=x,z=z,amount=flow.terminal}
        assert(flow.outgoing==0 and flow.terminal>0)
    end
end end
assert(terminal and terminal.amount>0)
eq(L.water_balance(coast,terminal.x,terminal.z).terminal,terminal.amount)

local function mage(seed,save)
    return Campaign.birth(seed or 731,"research","comfort",save or store(),T.version)
end
local function outside(s,id)
    local site=L.site(s.world,id)
    s.outside=true
    L.place(s,site.x,site.z)
end
local function inside(s,i)
    s.outside,s.land=false,nil
    T.arrive(s,i)
end

do
    local archive=store()
    local s=mage(493,archive)
    inside(s,T.forge)
    eq(Campaign.act(s,"tower_hire_fitter"),"not_ready")
    eq(Campaign.act(s,"tower_order_repair"),"tower_fitter_away")
    inside(s,T.foot)
    local ledger=s.tower.household
    local purse=ledger.purse
    ledger.purse=6;eq(Campaign.act(s,"tower_hire_fitter"),"tower_fitter_no_pay");ledger.purse=purse
    eq(Campaign.act(s,"tower_hire_fitter"),"tower_fitter_hired")
    eq(Campaign.act(s,"tower_hire_fitter"),"tower_fitter_on_shift")
    eq(ledger.purse,purse-7);eq(ledger.wages,7)
    eq(Campaign.act(s,"tower_order_repair"),"tower_fitter_no_fault")
    local w=s.works
    s.stock.binder=3
    w.glyph=Workshop.law(s,"drive").sign
    eq(Campaign.act(s,"assemble","drive"),"fitted")
    eq(Campaign.act(s,"linkage"),"link_set")
    local binder=s.stock.binder
    s.stock.binder=0;eq(Campaign.act(s,"tower_order_repair"),"empty");s.stock.binder=binder
    for lane=1,2 do
        local door=T.door(T.foot,lane,true)
        s.x,s.z=door.x-door.nx*.89,door.z-door.nz*.89
        eq(Campaign.act(s,"tower_bar",door.id),"tower_barred")
    end
    eq(Campaign.act(s,"tower_order_repair"),"tower_fitter_ordered")
    eq(Campaign.act(s,"tower_order_repair"),"tower_fitter_busy")
    Campaign.spend(s,ledger.repair.prepare-s.life.seconds+1)
    eq(ledger.repair.reason,"stairs");eq(ledger.repair.filler,1);eq(s.stock.binder,binder-1)
    assert(not w.linkage and not ledger.fitter.entered)
    eq(Campaign.act(s,"tower_bar","tower_stair_2_up"),"tower_unbarred")
    eq(ledger.repair.stage,"working");assert(ledger.fitter.entered)
    assert(Campaign.persist(s,archive));s=assert(Campaign.resume(archive))
    ledger=s.tower.household;w=s.works
    local job=ledger.repair
    Campaign.spend(s,job.finish-s.life.seconds-1)
    eq(job.stage,"working");assert(not w.linkage)
    Campaign.spend(s,1)
    eq(job.stage,"complete");eq(job.closed,job.finish);eq(job.filler,0);eq(ledger.repairs,1)
    eq(s.stock.binder,binder-1);assert(w.linkage)
    local note=s.notes[#s.notes]
    eq(note.kind,"tower_fitter_receipt")
    local end_time,notes=s.life.seconds,Notebook.count(s)
    local write=archive.write
    archive.write=function(key,bytes) return write(key,key=="living_b" and bytes:sub(1,-12) or bytes) end
    local kept,message=Campaign.persist(s,archive)
    eq(kept,false);eq(message,"save_error")
    archive.write=write
    s=assert(Campaign.resume(archive));ledger=s.tower.household;w=s.works;job=ledger.repair
    assert(job.stage=="working" and not ledger.repairs)
    Campaign.spend(s,end_time-s.life.seconds)
    eq(job.stage,"complete");eq(Notebook.count(s),notes);eq(s.stock.binder,binder-1)
    eq(Codec.save(s.notes[#s.notes]),Codec.save(note));note=s.notes[#s.notes]
    assert(Campaign.persist(s,archive))
    Campaign.spend(s,90);eq(s.notes[#s.notes],note);eq(ledger.repairs,1)
    eq(Campaign.act(s,"tower_cancel_repair"),"not_ready")

    eq(Campaign.act(s,"linkage"),"link_set")
    eq(Campaign.act(s,"tower_order_repair"),"tower_fitter_ordered")
    eq(Campaign.act(s,"tower_cancel_repair"),"tower_fitter_cancelled")
    eq(s.stock.binder,binder-1);eq(ledger.repair.reason,"withdrawn")
    eq(Campaign.act(s,"tower_order_repair"),"tower_fitter_ordered")
    s.stock.binder=s.stock.binder+1
    eq(Campaign.act(s,"repair"),"repaired")
    eq(ledger.repair.reason,"changed");eq(s.stock.binder,binder-1)

    eq(Campaign.act(s,"cell"),"cell_charged")
    eq(Campaign.act(s,"drive"),"bellows_working")
    eq(Campaign.act(s,"tower_order_repair"),"tower_fitter_ordered")
    Campaign.spend(s,45)
    eq(ledger.repair.reason,"running");eq(ledger.repair.stage,"ordered")
    Campaign.spend(s,math.min(w.drive_seconds,w.cell/8))
    eq(ledger.repair.stage,"working");near(ledger.repair.finish-s.life.seconds,180)
    Campaign.spend(s,180);eq(ledger.repair.stage,"complete");eq(ledger.repairs,2)

    s.stock.binder=1
    eq(Campaign.act(s,"linkage"),"link_set")
    s.life.seconds=ledger.fitter.leaves-1
    eq(Campaign.act(s,"tower_order_repair"),"tower_fitter_ordered")
    eq(ledger.repair.reason,"shift");eq(s.stock.binder,1)
end

do
    local archive=store()
    local house=mage(51,archive)
    inside(house,T.stillhouse)
    local water=house.tower.waterworks
    local pump=water.still
    eq(Campaign.act(house,"tower_still_draw"),"missing_tool")
    eq(Campaign.act(house,"tower_still_drain"),"missing_tool")
    eq(Campaign.act(house,"tower_still_pump"),"tower_still_empty_or_full")
    water.kitchen,house.tools.condenser=1,true
    assert(Campaign.persist(house,archive))
    eq(Campaign.act(house,"tower_still_pump"),"tower_still_pumped")
    local write=archive.write
    archive.write=function(key,bytes)
        return write(key,key=="living_b" and bytes:sub(1,-14) or bytes)
    end
    local success,reason=Campaign.persist(house,archive)
    assert(not success and reason=="save_error")
    archive.write=write
    house=assert(Campaign.resume(archive));water=house.tower.waterworks;pump=water.still
    assert(water.kitchen==1 and pump.raised==0 and not pump.pipe)
    eq(Campaign.act(house,"tower_still_pump"),"tower_still_pumped")
    eq(Campaign.act(house,"tower_still_pump"),"tower_still_in_pipe")
    eq(Campaign.act(house,"tower_still_valve"),"tower_still_closed")
    eq(pump.pipe.remaining,42)
    near(pump.raised,.5);near(pump.work,.5*9.81*10/.72)
    local work=pump.work
    eq(Campaign.act(house,"tower_still_pump"),"tower_still_closed")
    assert(Campaign.persist(house,archive))
    house=assert(Campaign.resume(archive));water=house.tower.waterworks;pump=water.still
    Campaign.spend(house,80);eq(pump.pipe.remaining,42);eq(pump.kg,0)
    eq(Campaign.act(house,"tower_still_valve"),"tower_still_opened")
    Campaign.spend(house,37);assert(pump.pipe and pump.kg==0)
    Campaign.spend(house,1);eq(pump.pipe,nil);eq(pump.kg,.5);near(pump.work,work)
    eq(Campaign.act(house,"tower_still_draw"),"tower_still_empty_or_full")
    eq(Campaign.act(house,"tower_still_drain"),"tower_still_drained")
    eq(Campaign.act(house,"tower_still_drain"),"empty")
    eq(Campaign.act(house,"tower_still_draw"),"tower_still_drawn")
    near(Life.temperature(house.lab.coolant),4)
    near(pump.kg+house.lab.coolant.mass+water.kitchen,1)
    near(pump.waste,1.15)
    inside(house,1)
    eq(Campaign.act(house,"tower_drain"),"tower_drained")
    eq(pump.waste,0);near(house.tower.outflow,1.15)
end

do
    local archive=store()
    local s=mage(73,archive)
    inside(s,T.stillhouse)
    local fire=s.tower.furnace
    eq(Campaign.act(s,"tower_lab_fire","wood"),"wood_added")
    eq(Campaign.act(s,"tower_flue"),"tower_flue_closed")
    eq(Campaign.act(s,"tower_lab_fire","light"),"tower_flue_light")
    eq(TowerHouse.flue_rate(fire),0)
    eq(Campaign.act(s,"tower_flue"),"tower_flue_opened")
    eq(Campaign.act(s,"tower_lab_fire","light"),"new_flame")
    assert(TowerHouse.flue_rate(fire)>.9)
    eq(Campaign.act(s,"tower_flue"),"tower_flue_closed")
    assert(TowerHouse.flue_rate(fire)<.1)
    s.tools.condenser,s.connected=true,true
    s.batch.water,s.batch.mass,s.batch.order=.25,.25,{"salt","ash"}
    local mass_before=fire.fuel
    local smoke_before=fire.flue.vented+fire.flue.spilled
    local message,seconds=Campaign.act(s,"collect")
    eq(message,"early_cut")
    assert(seconds>400 and fire.flue.firing==nil and fire.room>7)
    near(fire.flue.vented+fire.flue.spilled-smoke_before,6*(mass_before-fire.fuel))
    assert(s.tower.bedfire.flue.vented==0 and s.life.flue.vented==0)

    local other=mage(73,archive)
    inside(other,T.stillhouse)
    for _,action in ipairs({{"tower_lab_fire","wood"},{"tower_flue"},{"tower_flue"},
        {"tower_lab_fire","light"},{"tower_flue"}}) do Campaign.act(other,action[1],action[2]) end
    other.tools.condenser,other.connected=true,true
    other.batch.water,other.batch.mass,other.batch.order=.25,.25,{"salt","ash"}
    eq(Campaign.act(other,"collect",nil,77),message)
    assert(other.pending and other.tower.furnace.flue.firing)
    assert(Campaign.persist(other,archive));other=assert(Campaign.resume(archive))
    while other.pending do Campaign.continue(other,31) end
    near(other.life.seconds,s.life.seconds);near(other.batch.energy,s.batch.energy)
    near(other.lab.coolant.energy,s.lab.coolant.energy);near(other.batch.collected[1],s.batch.collected[1])
    local endfire=other.tower.furnace
    assert(endfire.flue.firing==nil)
    near(endfire.fuel,fire.fuel);near(endfire.flue.vented,fire.flue.vented)
    near(endfire.flue.spilled,fire.flue.spilled);near(endfire.flue.air,fire.flue.air)
    near(endfire.room,fire.room)
    inside(other,T.hall);eq(Campaign.act(other,"tower_flue"),"not_ready")
end

local save=store()
local s=mage(117,save)
inside(s,T.foot)
eq(Campaign.act(s,"land_walk"),"land_departed")
assert(L.active(s))
assert(not L.clear(s,0,0,.18))
local gate=L.landmarks(s)[1]
assert(gate[1]=="land_gate")
local before=s.stock.wood
eq(Campaign.act(s,"land_parcel",true),"land_drop")
eq(Campaign.act(s,"land_parcel",true),"land_parcel_unavailable")
eq(s.stock.wood,before-1)
local x,z=L.position(s)
L.place(s,-16777217.875,134217984.5)
local distant=L.remote(s)
assert(distant and L.site(s.world,distant.id).x==distant.x)
assert(type(L.temperature(s))=="number")
local u,v=L.position(s)
near(u,-16777217.875);near(v,134217984.5)
assert(L.danger(s)>100 and math.abs(s.x)<64 and math.abs(s.z)<64)
assert(not L.rebase(s))
s.x=s.x+128
assert(L.rebase(s))
near(select(1,L.position(s)),u+128)
eq(Campaign.act(s,"land_parcel",false),"land_parcel_unavailable")
eq(Campaign.act(s,"land_enter"),"route_closed")
assert(Campaign.persist(s,save))
s=Campaign.resume(save);assert(s.land_parcel and L.active(s))
L.place(s,x,z)
eq(Campaign.act(s,"land_parcel",false),"land_pickup")
eq(s.stock.wood,before)
eq(Campaign.act(s,"land_enter"),"land_arrived")
eq(s.tower.floor,T.foot)
eq(Campaign.act(s,"parish_travel","village",900),"parish_travel")
while s.pending do Campaign.continue(s,900) end
assert(L.active(s))
near(L.position(s),L.site(s.world,"parish").x)

inside(s,1)
eq(Campaign.act(s,"history_evidence","beam"),"history_out_of_reach")
eq(Campaign.act(s,"history_evidence","silt"),"history_read")
eq(Campaign.act(s,"history_evidence","silt"),"history_already")
inside(s,8);eq(Campaign.act(s,"history_compare"),"history_need_witness")
outside(s,"market");eq(Campaign.act(s,"history_evidence","beam"),"history_read")
eq(Campaign.act(s,"land_hall","market"),"land_room")
assert(s.land.room=="market" and not L.clear(s,s.x+8,s.z,.18))
eq(Campaign.act(s,"land_travel","parish"),"route_closed")
eq(Campaign.act(s,"land_hall",false),"land_room")
outside(s,"parish");eq(Campaign.act(s,"history_evidence","copy"),"history_read")
eq(s.civil.proof.beam.year-s.civil.proof.copy.year,9)
inside(s,8)
eq(Campaign.act(s,"history_compare"),"history_reproduced")
eq(Campaign.act(s,"history_compare"),"history_already")
outside(s,"capital")
eq(Campaign.act(s,"history_evidence","palace"),"history_read")
eq(Campaign.act(s,"history_petition"),"history_petitioned")
eq(Campaign.act(s,"history_petition"),"history_already")
local exports=s.civil.supply.province.exports
eq(Campaign.act(s,"history_dispatch",{from="province",paid=false}),"history_dispatched")
eq(Campaign.act(s,"history_dispatch",{from="parish",paid=true}),"history_wagon_busy")
local cargo=s.civil.cargo
assert(cargo.kg>0 and s.civil.debts==cargo.price)
eq(s.civil.supply.province.exports,exports+cargo.kg)
local owed,receivable,shipped,arrived,invoices=C.grain_book(s,"province")
eq(owed,0);eq(receivable,cargo.price);eq(shipped,exports+cargo.kg);eq(arrived,0);eq(invoices[1],cargo)
local path,metres=L.road_path(s.world,"province","capital")
eq(metres,L.road_distance(s.world,"province","capital"))
assert(path[1][1]==L.site(s.world,"province").x and path[#path][1]==L.site(s.world,"capital").x)
assert(not L.road_path(s.world,"province","fictional"))
local wx,wz=C.wagon_pose(s)
assert(L.on_road(s.world,wx,wz))
assert(Campaign.persist(s,save));s=Campaign.resume(save)
eq(s.civil.cargo.id,cargo.id)
local persisted_x,persisted_z=C.wagon_pose(s)
near(wx,persisted_x);near(wz,persisted_z)
s.life.seconds=cargo.eta
C.advance(s);C.advance(s)
eq(s.civil.supply.capital.imports,cargo.kg)
eq(#s.civil.receipts,1)
eq(s.civil.receipts[1].arrived,cargo.eta)
eq(Campaign.act(s,"history_settle"),"history_settled")
eq(s.civil.debts,0)
assert(s.civil.receipts[1].paid_at>=cargo.eta)
eq(select(2,C.grain_book(s,"province")),0)
s.civil.supply.parish.food=0
eq(Campaign.act(s,"history_dispatch",{from="parish",paid=true}),"history_refused")
s.civil.supply.parish.food=s.civil.supply.parish.use*5
s.civil.supply.capital.credit=0
eq(Campaign.act(s,"history_dispatch",{from="parish",paid=true}),"history_no_credit")
s.civil.supply.capital.credit=1000
eq(Campaign.act(s,"history_dispatch",{from="parish",paid=true}),"history_dispatched")
assert(C.summary(s,function(k)return assert(Words[k],k)end):find("Year",1,true))
eq(Campaign.act(s,"history_courier","market"),"history_out_of_reach")
outside(s,"market")
local silver=s.civil.supply.market.credit
eq(Campaign.act(s,"history_courier","market"),"history_courier_sent")
local courier=s.civil.courier
assert(courier.eta>courier.dispatch and courier.source=="beam" and not s.civil.testimony)
eq(s.civil.supply.market.credit,silver-18)
eq(Campaign.act(s,"history_courier","market"),"history_already")
local mail_x,mail_z=C.courier_pose(s)
assert(L.on_road(s.world,mail_x,mail_z))
assert(Campaign.persist(s,save));s=Campaign.resume(save)
eq(s.civil.courier.eta,courier.eta)
local reopened_x,reopened_z=C.courier_pose(s)
eq(reopened_x,mail_x);eq(reopened_z,mail_z)
s.life.seconds=courier.eta-1
C.advance(s)
assert(C.before(s))
Campaign.spend(s,1)
eq(s.civil.testimony.arrived,courier.eta)
eq(s.civil.testimony.year,s.world.civilization.epoch)
local note=assert(s.notes[#s.notes]);eq(note.kind,"history_courier_arrived")
C.advance(s);eq(s.notes[#s.notes],note)

local function enter_ward(s,site,kind)
    outside(s,site)
    local ward=Wards.at(L.site(s.world,site),kind)
    eq(Campaign.act(s,"land_ward",kind),"route_closed")
    L.place(s,ward.x,ward.z)
    eq(L.landmarks(s)[7][1]:sub(1,10),"land_ward_")
    eq(Campaign.act(s,"land_ward",kind),"land_room")
    eq(s.land.ward,kind)
    eq(L.room_centre(s),ward)
    assert(not L.clear(s,s.x+8,s.z,.18))
    return ward
end

do
    local assembly_save=store()
    local function court(s,site,kind)
        enter_ward(s,site,kind)
        s.z=s.z-6
    end
    local function open(s)
        eq(Campaign.act(s,"history_assembly_call"),"history_out_of_reach")
        court(s,"capital","court")
        eq(Campaign.act(s,"history_assembly_call"),"history_refused")
        eq(Campaign.act(s,"history_assembly_seal"),"history_assembly_unopened")
        s.civil.charter={consent=true}
        local cap=s.civil.supply.capital
        local credit=cap.credit;cap.credit=0
        eq(Campaign.act(s,"history_assembly_call"),"history_no_credit")
        cap.credit=credit
        eq(Campaign.act(s,"history_assembly_call"),"history_assembly_called")
        eq(Campaign.act(s,"history_assembly_call"),"history_already")
        eq(Campaign.act(s,"history_assembly_seal"),"history_assembly_wait")
        eq(cap.credit,credit-6)
    end
    local heir=mage(502,assembly_save)
    open(heir)
    local treasury=heir.civil.supply.capital
    local initial=treasury.credit
    outside(heir,"capital");eq(Campaign.act(heir,"history_succession","heir"),"history_assembly_pending")
    court(heir,"market","guild")
    eq(Campaign.act(heir,"history_delegate","wrong"),"history_out_of_reach")
    eq(Campaign.act(heir,"history_delegate","regency"),"history_assembly_need_wagon")
    treasury.credit=0
    eq(Campaign.act(heir,"history_delegate","heir"),"history_no_credit")
    treasury.credit=initial
    eq(Campaign.act(heir,"history_delegate","heir"),"history_assembly_sent")
    eq(Campaign.act(heir,"history_delegate","regency"),"history_already")
    eq(treasury.credit,initial-24)
    court(heir,"province","court")
    eq(Campaign.act(heir,"history_delegate","heir"),"history_need_witness")
    heir.civil.testimony={year=heir.world.civilization.epoch,from="market",to="capital",source="beam",
        dispatch=1,eta=3,arrived=3}
    eq(Campaign.act(heir,"history_delegate","heir"),"history_assembly_sent")
    local in_transit=heir.civil.assembly.votes.province
    assert(not in_transit.arrived and in_transit.dispatched<in_transit.eta)
    assert(Campaign.persist(heir,assembly_save));heir=assert(Campaign.resume(assembly_save))
    local open_heir=heir.civil.assembly
    local votes=open_heir.votes
    Campaign.spend(heir,math.max(votes.market.eta,votes.province.eta)-heir.life.seconds)
    eq(votes.market.arrived,votes.market.eta);eq(votes.province.arrived,votes.province.eta)
    court(heir,"capital","court")
    local market=heir.civil.supply.market
    local credit=market.credit
    heir.civil.debts=1
    eq(Campaign.act(heir,"history_assembly_seal"),"history_assembly_debt")
    heir.civil.debts=0
    eq(Campaign.act(heir,"history_assembly_seal"),"history_assembly_ratified")
    eq(open_heir.result,"heir");eq(heir.civil.regency.ruler,heir.world.civilization.houses.successor)
    eq(market.credit,credit+24);eq(heir.civil.supply.capital.credit,initial-24)
    eq(Campaign.act(heir,"history_assembly_seal"),"history_assembly_unopened")
    eq(market.credit,credit+24)

    local regent=mage(502)
    open(regent)
    outside(regent,"capital")
    local donor=regent.civil.supply.parish
    donor.food=2*donor.use+150
    eq(Campaign.act(regent,"history_dispatch",{from="parish",paid=true}),"history_dispatched")
    local cargo=assert(regent.civil.cargo)
    Campaign.spend(regent,cargo.eta-regent.life.seconds)
    eq(Campaign.act(regent,"drink"),"drunk");eq(Campaign.act(regent,"drink"),"drunk")
    Life.ration(regent.life,.16)
    court(regent,"market","guild")
    eq(Campaign.act(regent,"history_delegate","regency"),"history_assembly_sent")
    court(regent,"province","court")
    local cap=regent.civil.supply.capital
    local reserve=cap.food;cap.food=cap.use
    eq(Campaign.act(regent,"history_delegate","regency"),"history_assembly_need_grain")
    cap.food=reserve
    eq(Campaign.act(regent,"history_delegate","regency"),"history_assembly_sent")
    eq(cap.food,reserve-120)
    local open_regent=regent.civil.assembly
    Campaign.spend(regent,math.max(open_regent.votes.market.eta,open_regent.votes.province.eta)-regent.life.seconds)
    court(regent,"capital","court")
    eq(Campaign.act(regent,"history_assembly_seal"),"history_assembly_ratified")
    eq(open_regent.result,"regency");eq(regent.civil.regency.ruler,regent.world.civilization.houses.crown)
    eq(cap.relief_issued,120)

    local failure=mage(502)
    open(failure)
    local cap=failure.civil.supply.capital
    local credit=cap.credit
    court(failure,"market","guild")
    local opposite=failure.civil.assembly.votes.capital.choice=="heir" and "regency" or "heir"
    failure.civil.receipts={{to="capital"}}
    eq(Campaign.act(failure,"history_delegate",opposite),"history_assembly_sent")
    failure.life.seconds=failure.civil.assembly.closes;C.advance(failure)
    court(failure,"province","court")
    eq(Campaign.act(failure,"history_delegate","heir"),"history_assembly_late")
    court(failure,"capital","court")
    eq(Campaign.act(failure,"history_assembly_seal"),"history_assembly_failed")
    eq(cap.credit,credit);assert(not failure.civil.regency)
    eq(Campaign.act(failure,"history_assembly_call"),"history_assembly_called")
end

local town_save=store()
local town=mage(533,town_save)
local granary=enter_ward(town,"capital","granary")
eq(Campaign.act(town,"history_grain_petition"),"history_out_of_reach")
town.z=town.z-6
local stock=town.civil.supply.capital
eq(Campaign.act(town,"history_grain_petition"),"history_grain_enough")
stock.food=stock.use-.5
eq(Campaign.act(town,"history_grain_petition"),"history_grain_heard")
eq(Campaign.act(town,"history_grain_petition"),"history_already")
town.life.seconds=86400
C.advance(town)
local wagon=assert(town.civil.cargo)
assert(wagon.relief and wagon.to=="capital" and wagon.from~="capital")
eq(town.civil.relief.capital.wagon,wagon.id)
eq(town.civil.relief.capital.status,"ordered")
assert(Campaign.persist(town,town_save))
town=Campaign.resume(town_save)
local credit=stock.credit
town.life.seconds=wagon.eta
C.advance(town);C.advance(town)
eq(town.civil.relief.capital.status,"received")
eq(town.civil.supply.capital.imports,wagon.kg)
eq(town.civil.supply.capital.credit,credit)
eq(#town.civil.receipts,1)
eq(Campaign.act(town,"land_hall",false),"land_room")
near(L.position(town),granary.x)
local human=0
for _,roll in pairs(town.civil.supply) do human=human+roll.people end
for day=2,7 do
    if town.civil.migrant then break end
    town.life.seconds=86400*day
    C.advance(town)
end
local migrant=assert(town.civil.migrant)
eq(migrant.from,"capital")
assert(migrant.eta>migrant.departed and migrant.people>0 and C.before(town)>0)
local accounts=migrant.people
for _,roll in pairs(town.civil.supply) do accounts=accounts+roll.people end
eq(human,accounts)
assert(Campaign.persist(town,town_save))
town=Campaign.resume(town_save)
local received=town.civil.supply[migrant.to].people
town.life.seconds=migrant.eta
C.advance(town);C.advance(town)
eq(town.civil.supply[migrant.to].people,received+migrant.people)
eq(town.civil.last_migration.arrived,migrant.eta)

local trace=mage(536)
outside(trace,"parish")
M.state(trace).people.copyist={health=0}
eq(Campaign.act(trace,"history_evidence","copy"),"history_out_of_reach")
enter_ward(trace,"port","quay")
trace.z=trace.z-6
eq(Campaign.act(trace,"history_evidence","port_tide"),"history_read")
enter_ward(trace,"province","court")
trace.z=trace.z-6
eq(Campaign.act(trace,"history_evidence","province_stone"),"history_read")
eq(trace.civil.proof.port_tide.year,trace.civil.proof.province_stone.year)
assert(trace.civil.proof.port_tide.source_year<trace.civil.proof.province_stone.source_year)
local port,province=trace.civil.proof.port_tide,trace.civil.proof.province_stone
assert(port.calendar~=province.calendar and port.local_year~=province.local_year and port.root~=province.root)
inside(trace,8)
local root=port.root;port.root=province.root
eq(Campaign.act(trace,"history_compare"),"history_need_witness")
port.root=root;port.year=port.year-1
eq(Campaign.act(trace,"history_compare"),"history_need_witness")
port.year=port.year+1
eq(Campaign.act(trace,"history_compare"),"history_reproduced")
eq(table.concat(trace.civil.reproduction.sources,","),"port_tide,province_stone")

local function cast(s,law)
    if law.sockets then
        local p=M.state(s)
        p.ring={x=s.x,z=s.z,place=M.place(s),facing=law.facing,sockets={unpack(law.sockets)}}
    end
    s.spell={}
    for i,part in ipairs(law.order) do s.spell[i]={class=part,value=law[part]} end
    return Campaign.act(s,"field_magic.cast",law.id)
end

do
    local sample=mage(405)
    local law=M.law(sample,"telltale_joint")
    inside(sample,T.stillhouse)
    eq(cast(sample,law),"missing_tool")
    sample.tools.condenser,sample.connected=true,true
    eq(Campaign.act(sample,"lab_joint","collision"),"not_ready")
    eq(Campaign.act(sample,"tower_lab_fire","wood"),"wood_added")
    eq(Campaign.act(sample,"tower_lab_fire","light"),"new_flame")
    eq(cast(sample,law),"field_cast")
    local collar=sample.tower.experiments.collar
    local joints=sample.lab.joints
    local function charge()
        eq(Campaign.act(sample,"clean"),"cleaned")
        sample.batch.mass,sample.batch.water,sample.batch.order=.25,.25,{"salt","ash"}
        eq(Campaign.act(sample,"ice_jacket"),"jacket_packed")
    end
    charge()
    eq(Campaign.act(sample,"collect"),"early_cut")
    assert(not collar.blue and not collar.joint)
    near(sample.batch.collected[1],.075)
    near(joints.inlet_loss+joints.outlet_loss,0)
    charge()
    eq(Campaign.act(sample,"lab_joint","outlet"),"tower_joint_loosened")
    eq(cast(sample,law),"field_cast")
    collar=sample.tower.experiments.collar
    local before=sample.tower.waterworks.still.waste
    eq(Campaign.act(sample,"collect"),"tower_joint_leak")
    eq(collar.joint,"outlet");assert(collar.blue and not joints.outlet)
    near(joints.outlet_loss,.009)
    near(sample.batch.collected[1]+joints.outlet_loss,.075)
    near(sample.tower.waterworks.still.waste-before,joints.outlet_loss)
    eq(Campaign.act(sample,"lab_joint","outlet"),"tower_joint_seated")
    eq(Campaign.act(sample,"lab_joint","inlet"),"tower_joint_loosened")
    eq(Campaign.act(sample,"tower_lab_fire","wood"),"wood_added")
    charge()
    eq(cast(sample,law),"field_cast")
    collar=sample.tower.experiments.collar
    eq(Campaign.act(sample,"collect"),"tower_joint_leak")
    eq(collar.joint,"inlet");near(joints.inlet_loss,.075*.17)
    near(sample.batch.collected[1]+joints.inlet_loss,.075)
    eq(Campaign.act(sample,"lab_joint","inlet"),"tower_joint_seated")
end

do
    local sample=mage(406)
    local law=M.law(sample,"prime_the_pump")
    eq(cast(sample,law),"field_need_station")
    inside(sample,2);sample.x,sample.z=0,-2.7
    local well,time=sample.works.well,sample.life.seconds
    eq(cast(sample,law),"field_cast")
    local supply=sample.tower.waterworks
    near(sample.works.well,well-.10+(sample.life.seconds-time)/43200);near(supply.still.primer,.10)
    eq(cast(sample,law),"field_cast");eq(M.state(sample).last.value,0)
    inside(sample,T.stillhouse)
    eq(Campaign.act(sample,"tower_still_pump"),"tower_still_empty_or_full")
    supply.kitchen=.5
    eq(Campaign.act(sample,"tower_still_pump"),"tower_still_pumped")
    near(supply.kitchen,.10);eq(supply.still.primer,nil)
    near(supply.still.pipe.eta-sample.life.seconds,18)
    Campaign.spend(sample,18);near(supply.still.kg,.5)
end

local all=M.catalogue(s)
eq(#all,312);eq(#s.world.laws,17)
local legacy=Campaign.birth(117,"research","comfort",store())
eq(#M.catalogue(legacy),300)
for id in pairs(FieldMagicExpansion.retired) do assert(M.law(legacy,id) and not M.law(s,id)) end
local recipes={}
for _,entry in ipairs(all) do
    local sample=mage()
    local law=assert(M.law(sample,entry.id),entry.id)
    local recipe={}
    for i,part in ipairs(law.order) do recipe[i]=part..law[part] end
    local key=table.concat(recipe,"/")
    assert(not recipes[key]);recipes[key]=true
    if law.station==0 or law.op=="social" or law.op=="impact" then
        outside(sample,"parish")
        local keeper=L.poi(sample,"custodian")
        sample.x,sample.z,sample.yaw=keeper.x,keeper.z+1.8,0
    elseif law.station then inside(sample,law.station)
    elseif law.id=="prime_the_pump" then inside(sample,2);sample.x,sample.z=0,-2.7
    elseif law.channel=="flight" then inside(sample,T.hall)
    else inside(sample,T.kitchen) end
    if law.id=="echo_of_the_lost_arch" then sample.x,sample.z=0,-2 end
    if law.id=="telltale_joint" then sample.tools.condenser=true end
    if law.id=="frost_across_the_ford" then
        outside(sample,"parish")
        local bank=Ford.banks(sample.world)[1]
        L.place(sample,bank[1],bank[2])
    end
    if law.id=="keeper_of_the_chalk_edge" then
        local ritual=sample.world.laws[3]
        sample.circle={unpack(ritual.sockets)}
        sample.facing=ritual.facing
        sample.slate.hand=ritual.geometry.hand
        sample.slate.radii={ritual.geometry.radius,ritual.geometry.radius,ritual.geometry.radius}
        sample.slate.arrows={unpack(ritual.geometry.arrows)}
        local marks=T.circle_nodes(sample)
        sample.x,sample.z=(marks[1].x+marks[2].x)/2,(marks[1].z+marks[2].z)/2
    end
    if law.id=="bailiff_of_borrowed_keys" then
        local door=T.door(10,1,true)
        sample.x,sample.z=door.x-door.nx,door.z-door.nz
        T.set_bar(sample,door,true)
    end
    if law.id=="mercy_of_the_millrace" then
        local point=Millrace.points(sample.world)[1]
        L.place(sample,point[2],point[3])
    end
    sample.civil.proof={silt={year=950},beam={year=951},seal={year=951},copy={year=942}}
    sample.civil.reproduced=true
    sample.batch.collected[1]=.03
    sample.lab.measure.at="hand"
    sample.tower.delivery={id=3,kg=.12,shelf="transfer",ends=300,blocked=true}
    if law.id=="porters_return_bell" then
        eq(FieldMagicExpansion.available(sample,law),"field_need_station")
        sample.x,sample.z=7.17,-2.78
        eq(FieldMagicExpansion.available(sample,law),"field_bell_need_tray")
        sample.tower.delivery.shelf="solar"
    end
    sample.tools.anchor=true
    sample.stock.chalk=8
    if law.id=="two_handed_oath" then
        assert(L.room(sample,true,"parish")=="route_closed")
        outside(sample,"parish")
        eq(Campaign.act(sample,"land_hall","parish"),"land_room")
        sample.z=sample.z-6
        eq(Campaign.act(sample,"history_oath_offer","passage"),"history_oath_offered")
        eq(Campaign.act(sample,"history_oath_answer"),"history_oath_assented")
    end
    SpellView=nil
    local answer=cast(sample,law)
    assert(answer=="field_cast",law.id.." gave "..tostring(answer))
    local receipt=M.state(sample).last
    assert(receipt and receipt.id==law.id and type(receipt.value)=="number",law.id)
    assert(Words["field.unit."..receipt.unit] and Words["field.effect."..law.id],law.id.." "..receipt.unit)
    if law.id=="potters_second_firing" then
        local reserve=sample.tower.experiments.potter.joules
        assert(reserve==1000)
        Campaign.spend(sample,180);assert(not sample.tower.experiments.potter)
    elseif law.id=="meniscus_memory" then
        local history=sample.tower.experiments.meniscus
        eq(history.ml,30);sample.batch.collected[1]=.05
        Campaign.spend(sample,1);eq(history.ml,50)
        sample.batch.collected[1]=0
        Campaign.spend(sample,1);eq(history.ml,50)
    elseif law.id=="mercy_of_the_millrace" then
        local flow=sample.tower.experiments.millrace
        eq(flow.upstream,6000);eq(flow.meadow,0)
        Campaign.spend(sample,600)
        eq(flow.upstream,4000);eq(flow.meadow,2000)
    elseif law.id=="porters_return_bell" then
        local m=sample.tower.experiments
        local ticket=m.return_bell
        eq(ticket.parcel,3);assert(ticket.tied)
        eq(FieldMagicExpansion.available(sample,law),"field_bell_busy")
        FieldMagicExpansion.delivered(sample,{id=4,kg=.12})
        assert(m.return_bell==ticket and not m.bell_receipt)
        sample.life.seconds=ticket.expires+1
        FieldMagicExpansion.advance(sample)
        assert(not m.return_bell and not m.bell_receipt)
    elseif law.id=="two_handed_oath" then
        local oath=sample.tower.experiments.oath
        eq(oath.second,sample.world.witness)
        eq(oath.first,sample.id)
        eq(oath.clause,"passage")
        assert(oath.accepted>oath.offered and oath.signed-oath.offered<=60)
    elseif law.id=="frost_across_the_ford" then
        local ice=assert(Ford.ice(sample))
        eq(ice.extracted_j,2900000000)
        assert(receipt.value>125)
    elseif law.id=="keeper_of_the_chalk_edge" then
        local a,b=unpack(T.circle_nodes(sample))
        local x,z=sample.x,sample.z
        local dx,dz=(b.z-a.z)/50,(a.x-b.x)/50
        local guard=sample.tower.experiments.chalk
        eq(guard.edge,1)
        sample.slate.impression,sample.life.ritual_seconds=6,300
        eq(T.chalk_step(sample,x-dx,z-dz,x,z),"tower_chalk_protected")
        eq(T.chalk_step(sample,x,z,x+dx,z+dz),nil)
        assert(sample.slate.joins[1] and guard.remaining==0 and sample.life.ritual_seconds==300)
        eq(T.chalk_step(sample,x+dx,z+dz,x-dx,z-dz),"tower_chalk_scuffed")
        assert(not sample.slate.joins[1] and sample.life.ritual_seconds==0)
    elseif law.id=="guests_screen" then
        assert(T.screen_opaque(sample,1.5) and not T.screen_opaque(sample,2.5))
        assert(not T.clear(sample,-4,2,nil,.04,1.5))
        assert(T.clear(sample,-4,2,nil,.04,2.5))
        assert(not T.clear(sample,-4,2,nil,.18))
        Campaign.spend(sample,law.duration_s)
        assert(T.clear(sample,-4,2,nil,.04,1.5))
    end
end
SpellView=nil

local ford_save=store()
local ford=mage(540,ford_save)
local freeze=assert(M.law(ford,"frost_across_the_ford"))
outside(ford,"parish")
eq(cast(ford,freeze),"field_need_ford")
local fx,fz=Ford.site(ford.world)
local left=Ford.banks(ford.world)[1]
L.place(ford,left[1],left[2])
assert(L.water(ford.world,fx,fz))
local ox,oz=L.position(ford,0,0)
assert(not L.clear(ford,fx-ox,fz-oz,.18))
local charge=ford.life.charge
eq(cast(ford,freeze),"field_cast")
near(ford.life.charge,charge-freeze.energy_j)
eq(cast(ford,freeze),"field_ford_bound")
local current,mm,limit,load=Ford.read(ford)
assert(current>0 and mm>130 and limit>load)
for x=fx-11,fx+11,.25 do assert(L.clear(ford,x-ox,fz-oz,.18)) end
assert(not L.clear(ford,fx-ox,fz+3-oz,.18))
ford.field.packed_water=100
assert(not L.clear(ford,fx-ox,fz-oz,.18))
ford.field.packed_water=0
Campaign.spend(ford,40)
local ice=assert(Ford.ice(ford))
assert(ice.solid<ice.initial and ice.drift>0 and ice.melted>0)
near(ice.solid+ice.drift+ice.melted,ice.initial)
assert(Campaign.persist(ford,ford_save))
ford=Campaign.resume(ford_save)
near(Ford.ice(ford).solid,ice.solid)
L.place(ford,fx,fz)
Campaign.spend(ford,ice.expires-ford.life.seconds)
local still_x,still_z=L.position(ford)
near(still_x,fx);near(still_z,fz)
assert(ford.land.wading==0 and ford.life.injury>0)
Ford.wade(ford,.4)
assert(Ford.depth(ford,fx,fz)>1)
for _=1,21 do
    assert(Stride.walk(ford,ford.x,ford.z,ford.x+.5,ford.z))
    ford.x=ford.x+.5
end
Ford.wade(ford,.4)
assert(not ford.land.wading and not L.water(ford.world,L.position(ford)))
local final=Ford.ice(ford)
near(final.drift+final.melted,final.initial)
eq(final.solid,0)

local oath_save=store()
local oath=mage(541,oath_save)
local seal=assert(M.law(oath,"two_handed_oath"))
outside(oath,"parish")
eq(Campaign.act(oath,"history_oath_answer"),"history_out_of_reach")
eq(Campaign.act(oath,"land_hall","parish"),"land_room")
oath.z=oath.z-6
eq(Campaign.act(oath,"history_oath_offer","repair"),"history_refused")
oath.civil.proof.copy={year=942}
oath.civil.reproduced=true
eq(Campaign.act(oath,"history_oath_offer","toll"),"history_oath_offered")
eq(Campaign.act(oath,"history_oath_answer"),"history_oath_countered")
eq(cast(oath,seal),"field_need_assent")
eq(Campaign.act(oath,"history_oath_withdraw"),"history_oath_withdrawn")
eq(Campaign.act(oath,"history_oath_offer","passage"),"history_oath_offered")
eq(Campaign.act(oath,"history_oath_answer"),"history_oath_assented")
Campaign.spend(oath,61)
assert(not C.oath_offer(oath))
eq(cast(oath,seal),"field_need_assent")
eq(Campaign.act(oath,"history_oath_offer","repair"),"history_oath_offered")
eq(Campaign.act(oath,"history_oath_answer"),"history_oath_assented")
eq(Campaign.act(oath,"history_oath_answer"),"history_refused")
local purse=oath.civil.supply.parish.credit
assert(Campaign.persist(oath,oath_save))
oath=Campaign.resume(oath_save)
eq(cast(oath,seal),"field_cast")
eq(oath.civil.supply.parish.credit,purse-18)
eq(oath.civil.repair_fund,18)
eq(oath.tower.experiments.oath.clause,"repair")
eq(cast(oath,seal),"field_need_assent")
eq(Campaign.act(oath,"history_oath_offer","passage"),"history_already")

local early=mage(542)
early.world.landscape.version=1
early.world.civilization.version=1
outside(early,"parish")
eq(#M.catalogue(early),312)
local early_frost=assert(M.law(early,"frost_across_the_ford"))
eq(early_frost.channel,"snow")
eq(early_frost.serial,freeze.serial)
eq(cast(early,early_frost),"field_cast")
eq(M.state(early).last.value,6)
eq(early.tower.experiments.ice.thickness_mm,6)
early.civil.proof.copy={year=942}
early.civil.reproduced=true
eq(cast(early,assert(M.law(early,"two_handed_oath"))),"field_cast")
eq(early.tower.experiments.oath.speaker,early.world.witness)

local justice_save=store()
local justice=mage(554,justice_save)
enter_ward(justice,"market","guild")
justice.z=justice.z-3.6
local clerk=C.clerk(justice)
local function point_at(person)
    local x,z=justice.x-person.x,justice.z-person.z
    justice.yaw=math.deg(math.atan2(x,z))
    justice.pitch=math.deg(math.atan2(-.54,math.sqrt(x*x+z*z)))
end
point_at(clerk)
local bolt=M.law(justice,"fireball")
eq(cast(justice,bolt),"field_cast")
eq(M.state(justice).last.aim,clerk.id)
eq(M.person(justice,clerk.id).health,68)
local claim=C.claim(justice,"capital")
assert(claim and claim.seen and claim.due>claim.occurred)
M.set(justice,"veil/presence",100,90)
eq(cast(justice,bolt),"field_cast")
assert(not justice.civil.cases[2].seen)
enter_ward(justice,"capital","court")
justice.z=justice.z-6
eq(Campaign.act(justice,"history_hear_injury"),"history_claim_transit")
assert(Campaign.persist(justice,justice_save))
justice=Campaign.resume(justice_save)
justice.life.seconds=justice.civil.cases[2].due
eq(Campaign.act(justice,"history_hear_injury"),"history_case_heard")
eq(Campaign.act(justice,"history_hear_injury"),"history_case_heard")
eq(justice.civil.cases[1].resolution,"testimony")
eq(justice.civil.cases[2].resolution,"unidentified")
eq(Campaign.act(justice,"history_hear_injury"),"history_out_of_reach")

local rain_save=store()
local rain=mage(342,rain_save)
rain.works.well=1.2
outside(rain,"parish")
M.set_reservoir(rain,"parish",.40)
local rainfall_start=rain.life.seconds
eq(cast(rain,assert(M.law(rain,"borrow_tomorrows_rain"))),"field_cast")
near(M.catchment(rain),.58)
local billed=1.02+(rain.life.seconds-rainfall_start)/43200
near(rain.works.well,billed)
local rx,rz=L.position(rain)
L.place(rain,rx+72,rz)
eq(M.rain_address(rain),"parish")
near(M.catchment(rain),.58)
assert(Campaign.persist(rain,rain_save))
rain=Campaign.resume(rain_save)
local debt=assert(rain.tower.experiments.rain_debt)
rain.life.seconds=debt.expires
FieldMagicExpansion.advance(rain)
near(rain.works.well,billed+.18)
near(M.catchment(rain),.4)
assert(not rain.tower.experiments.rain_debt)
inside(rain,#T.floors)
eq(M.rain_address(rain),"roof")
M.set_reservoir(rain,"roof",.25)
near(M.catchment(rain),.25)
local before_drawing=rain.life.seconds
eq(Campaign.act(rain,"field_magic.collect"),"field_collected")
near(M.catchment(rain),0)
inside(rain,2)
eq(M.rain_address(rain),"tower")
near(M.catchment(rain),billed+.18+(rain.life.seconds-before_drawing)/43200)

local original_eng=eng
local ui=Interface
local scene,next_entity={},0
local function noop() end
eng={
    scene={spawn=function(name)
            next_entity=next_entity+1
            scene[next_entity]=name
            return next_entity
        end,despawn=function(id) assert(scene[id]);scene[id]=nil end,
        set_mesh=noop,set_scale=noop,set_pos=noop,set_rot_deg=noop,set_pocket=noop,
        register_pocket=function()return 8 end},
    asset={box=function()return 1 end,cylinder=function()return 1 end,load_mesh=function()return 1 end,
        load_texture=function()return 1 end},
    render={add_light=function()return 1 end,set_light=noop,draw_sprite=noop},
    input={set_mouse_lock=noop},xr={is_active=function() return false end},
    save=save,i18n={t=function(k) error("Missing words for "..k) end},
}
local function inspect_menu(mode)
    ui.run=s
    ui.x,ui.z,ui.yaw,ui.pitch=s.x,s.z,s.yaw,s.pitch
    ui.mode,ui.page,ui.focus,ui.notice=mode,1,1,""
    local panel=ui.view()
    assert(panel.title and panel.title~="" and type(panel.options)=="table",mode)
    return panel
end

local workshop_mage=s
s=mage()
inside(s,T.herbarium);s.x,s.z=3.05,-3.18
inspect_menu("drying")
local plant=Herbs.store(s,"silverfrond","fine","bank",2)
assert(inspect_menu("drying").body:find(Words["herb."..plant.species],1,true))
assert(Herbs.act(s,"drying_load")=="drying_loaded")
assert(Herbs.act(s,"drying_vent")=="drying_open")
inspect_menu("drying")
inside(s,10)
s.tower.experiments={return_bell={parcel=8,tied=s.life.seconds,expires=s.life.seconds+30}}
assert(inspect_menu("freight").body:find("8",1,true))
inside(s,17)
s.tower.breakfast={id=8,kg=.12}
FieldMagicExpansion.delivered(s,s.tower.breakfast)
assert(inspect_menu("breakfast_shelf").body:find("120",1,true))
inspect_menu("history_grain_book")
inspect_menu("land_wagon")
outside(s,"capital")
s.civil.supply.province.food=s.civil.supply.province.use*3+300
local site=L.site(s.world,"capital")
local house=L.building(site,Wards.at(site,"court"))
L.place(s,L.building_point(house,0,-1.62));s.land.room,s.land.ward,s.land.physical="capital","court",true
assert(C.grain_desk(s)=="capital")
inspect_menu("land_ward_court")
eq(Campaign.act(s,"history_dispatch",{from="province",paid=false}),"history_dispatched")
assert(inspect_menu("history_grain_book").body:find(string.format(Words["history.grain_unpaid"],s.civil.cargo.price),1,true))
local near_x,near_z=C.wagon_pose(s)
L.place(s,near_x+1.2,near_z)
inspect_menu("land_wagon");L.landmarks(s)
OverlandArt.sync(s)
local drew_wagon
for _,name in pairs(scene) do if name=="grain_cart_bed" then drew_wagon=true end end
assert(drew_wagon)
OverlandArt.sync(nil)
local outcrop=assert(HistoryRecords.outcrop(s.world))
assert(outcrop.mm>=160 and outcrop.mm<=400 and not L.water(s.world,outcrop.x,outcrop.z,true))
L.place(s,outcrop.x,outcrop.z+3)
eq(Campaign.act(s,"history_measure_outcrop","base"),"history_out_of_reach")
L.place(s,outcrop.x,outcrop.z)
assert(L.clear(s,s.x,s.z+.12,.21))
L.place(s,outcrop.x,outcrop.z+1.3)
assert(not L.clear(s,outcrop.x-s.land.cx*L.chunk,outcrop.z-s.land.cz*L.chunk,.21))
inspect_menu("land_outcrop")
local slide
eng.scene.set_pos=function(id,_,height)
    if scene[id]=="staff_slider" then slide=height end
end
for _=1,12 do OverlandArt.sync(s) end
local raised=assert(slide)
eq(Campaign.act(s,"history_measure_outcrop","upper"),"history_cut_need_staff")
eq(Campaign.act(s,"history_measure_outcrop","base"),"history_cut_staff")
inspect_menu("land_outcrop")
for _=1,12 do OverlandArt.sync(s) end
local zero=assert(slide)
near(raised-zero,.16)
eq(Campaign.act(s,"history_measure_outcrop","upper"),"history_cut_measured")
assert(inspect_menu("land_outcrop").body:find(tostring(outcrop.mm),1,true))
L.landmarks(s)
for _=1,12 do OverlandArt.sync(s) end
near(slide-zero,outcrop.mm/1000)
eng.scene.set_pos=noop
local drew_cut
for _,name in pairs(scene) do if name=="deposit" then drew_cut=true end end
assert(drew_cut)
OverlandArt.sync(nil)
eq(Campaign.act(s,"history_compare_outcrop"),"history_out_of_reach")
inside(s,T.archive);s.x,s.z=-4,.47
eq(Campaign.act(s,"history_compare_outcrop"),"history_cut_need_record")
s.civil.proof.port_tide={year=s.world.civilization.epoch}
eq(Campaign.act(s,"history_compare_outcrop"),"history_cut_compared")
eq(Campaign.act(s,"history_compare_outcrop"),"history_already")
inspect_menu("record_desk")
s=workshop_mage

inside(s,T.hall)
for _,mark in ipairs(T.landmarks(s)) do inspect_menu(mark[1]) end
inspect_menu("tower_index")
inspect_menu("map")
s.x,s.z=T.gallery_foot()
eq(Campaign.act(s,"tower_gallery"),"tower_crossed")
assert(s.tower.gallery and T.height(s)==T.base(T.hall)+6)
assert(not T.clear(s,0,0,nil,.18))
assert(T.clear(s,14.4,0,nil,.18))
inspect_menu("gallery_stair")
eq(Campaign.act(s,"tower_gallery"),"tower_crossed")
assert(not s.tower.gallery)
inside(s,T.bedroom)
inspect_menu("window")
inspect_menu("hearth")
eq(Campaign.act(s,"tower_fire","wood"),"wood_added")
eq(Campaign.act(s,"tower_fire","light"),"new_flame")
eq(Campaign.act(s,"tower_route",T.foot,60),"tower_travel")
assert(s.pending)
Campaign.continue(s,150)
T.interrupt(s)
assert(not s.pending and not s.tower.route and s.tower.floor>=T.foot)
inside(s,1);inspect_menu("outfall")
inside(s,2);inspect_menu("winter_store")
inside(s,T.foot)
inspect_menu("petition")
eq(Campaign.act(s,"tower_hire_cook"),"tower_staff_hired")
eq(Campaign.act(s,"tower_order_breakfast"),"tower_staff_ordered")
inspect_menu("petition")
inside(s,4)
inspect_menu("well_hoist");inspect_menu("serving");inspect_menu("staff_book");inspect_menu("hearth")
inside(s,5);inspect_menu("wash");inspect_menu("linen")
inside(s,6)
eq(Campaign.act(s,"tower_lab_fire","wood"),"wood_added")
eq(Campaign.act(s,"tower_lab_fire","light"),"new_flame")
inspect_menu("lab_fire")
inspect_menu("wash_bench")
local furnace=Lab.fire(s)
assert(furnace==s.tower.furnace and furnace.lit)
s.tower.experiments={
    collar={blue=false,baseline=s.batch.spill,expires=s.life.seconds+60},
    meniscus={receiver=1,ml=26,expires=s.life.seconds+60}
}
inspect_menu("gauge")
inspect_menu("thermal")
inside(s,13)
inspect_menu("folio")
eq(Campaign.act(s,"tower_book","take"),"tower_book_taken")
inspect_menu("journal")
inspect_menu("folio")
eq(Campaign.act(s,"tower_book","return"),"tower_book_returned")
inside(s,#T.floors)
s.tower.roof_water=.24
inspect_menu("roof_rain")
inspect_menu("roof_flues")
local potable=s.stock.water
eq(Campaign.act(s,"tower_roof_water"),"poured")
near(s.stock.water,potable+.24)
inside(s,T.archive)
eq(Campaign.act(s,"history_offering"),"history_out_of_reach")
s.x,s.z=3.07,-3.2
inspect_menu("oratory")
eq(Campaign.act(s,"history_offering"),"history_offered")
eq(Campaign.act(s,"history_offering"),"history_already")
assert(s.notes[#s.notes].origin=="oratory")
outside(s,"market")
inspect_menu("land_market")
s.land_receipt={metres=8932,seconds=7300,surveyed=true}
inspect_menu("land_routes")
inspect_menu("map")
for _=1,11 do OverlandArt.sync(s) end
local ground=0
local before_shift={}
for id,name in pairs(scene) do
    if name=="ground_cell" then ground=ground+1;before_shift[id]=true end
end
eq(ground,121)
s.x=s.x+8
for _=1,3 do OverlandArt.sync(s) end
local kept=0
for id in pairs(before_shift) do if scene[id] then kept=kept+1 end end
eq(kept,110)
outside(s,"market")
eq(L.room(s,true,"market"),"land_room")
OverlandArt.sync(s)
assert(s.land.room=="market")
inspect_menu("land_hall_exit")
eq(L.room(s,false),"land_room")
outside(s,"capital")
inspect_menu("land_capital")
eq(Campaign.act(s,"history_succession","regency"),"history_succeeded")
eq(Campaign.act(s,"history_succession","regency"),"history_already")
inspect_menu("history_census")
inspect_menu("history_chronicle")
inspect_menu("history_beliefs")
inspect_menu("history_contacts")
inspect_menu("history_evidence")
inspect_menu("field_weather")
local again=s
s=town
for _,kind in ipairs(Wards.kinds) do
    local place=kind=="quay" and "port" or kind=="chapel" and "market" or "capital"
    outside(s,place)
    local ward=Wards.at(L.site(s.world,place),kind)
    L.place(s,ward.x,ward.z)
    inspect_menu("land_ward_"..kind)
    eq(Campaign.act(s,"land_ward",kind),"land_room")
    s.z=s.z-6
    inspect_menu("land_ward_"..kind)
    OverlandArt.sync(s)
    if kind=="chapel" then eq(Campaign.act(s,"history_offering"),"history_offered") end
end
s=justice
justice.civil.cases[1].heard=nil
inspect_menu("land_ward_court")
s=oath
inspect_menu("land_parish")
assert(inspect_menu("history_joint_oath").body:find(Words["history.clause.repair"],1,true))
s.tower.experiments.oath=nil
eq(Campaign.act(s,"history_oath_offer","passage"),"history_oath_offered")
inspect_menu("history_joint_oath")
eq(Campaign.act(s,"history_oath_answer"),"history_oath_assented")
inspect_menu("history_joint_oath")
OverlandArt.sync(s)
s=ford
inspect_menu("land_ford")
for _=1,9 do OverlandArt.sync(s) end
s=again
local wrong=mage()
eq(C.act(wrong,"history_compare"),"history_need_witness")
local fresh=mage()
outside(fresh,"parish")
fresh.life.seconds=7230
C.advance(fresh)
assert(C.rival_pose(fresh))
for _=1,9 do OverlandArt.sync(fresh) end
OverlandArt.draw(fresh)
fresh.life.seconds=7320
C.advance(fresh)
local rx,rz,bound=C.rival_pose(fresh)
assert(bound and fresh.civil.rival.cargo==1)
fresh.x,fresh.z=rx,rz
C.act(fresh,"history_rival")
assert(fresh.civil.witnesses.fox and fresh.civil.witnesses.fox.cargo==1)
OverlandArt.sync(fresh)
fresh.life.seconds=7450
C.advance(fresh)
eq(fresh.civil.rival.delivered,1)
assert(not C.rival_pose(fresh))
OverlandArt.sync(nil)
assert(next(scene)==nil)
local leaf_positions,linked={}
eng.scene.set_pos=function(id,x,y,z)
    if scene[id]=="great_gate_leaf" then leaf_positions[id]={x=x,y=y,z=z} end
end
eng.portal={link=function(_,_,width,height,_,passable,both)
    if both then
        eq(width,T.gate.width)
        eq(height,T.gate.height)
        assert(not passable)
        linked=true
    end
end}
eng.particles={set_rate=noop}
inside(fresh,T.foot)
fresh.x,fresh.z=0,16.5
s=fresh
eq(inspect_menu("tower_gate").options[1],Words["do.open_gate"])
GreatTowerArt.sync(s)
for _=1,8 do OverlandArt.sync(s) end
GreatTowerArt.draw_gate(s)
assert(linked)
for _,position in pairs(leaf_positions) do near(position.z,T.gate.z) end
eq(L.operate_gate(s),"gate_opening")
L.advance_gate(s,1)
GreatTowerArt.draw_gate(s)
eq(inspect_menu("tower_gate").options[1],Words["do.close_gate"])
for _,position in pairs(leaf_positions) do assert(position.z>T.gate.z+.75) end
GreatTowerArt.draw_gate(nil)
for _,position in pairs(leaf_positions) do near(position.y,-4096) end
GreatTowerArt.reset()
OverlandArt.sync(nil)
local terminus=Trail.frontier(s.world,"mundane")
s.outside=true
L.place(s,unpack(terminus.points[3]))
for _=1,9 do OverlandArt.sync(s) end
local found_staff
for _,name in pairs(scene) do if name=="sun_staff" then found_staff=true end end
assert(found_staff)
inspect_menu("frontier_cairn")
inspect_menu("routes")
assert(ui.choose(6) and ui.land_destination.frontier=="mundane")
inspect_menu("map")
L.place(s,unpack(terminus.entry))
assert(Atlas.walk_frontier(s))
for _=1,9 do OverlandArt.sync(s) end
local found_gate
for _,name in pairs(scene) do if name=="frontier_gate_architrave" then found_gate=true end end
assert(found_gate)
inspect_menu("r_entry");assert(ui.choose(1) and ui.land_destination.homeward)
ui.land_destination=nil
OverlandArt.sync(nil)
eng=original_eng

for _,vow in ipairs(World.vows) do
    local ending=Campaign.birth(909,vow,"comfort",store(),T.version)
    local f=ending.field
    f.seal,f.companion,f.reproduced,f.wards,f.council=true,true,true,3,2
    f.evidence.order,f.evidence.mundane=true,true
    eq(Campaign.act(ending,"fulfil"),"vow_kept")
    local completed=ending.civil.vow_complete
    eq(completed.vow,vow)
    eq(completed.event,ending.world.civilization.event)
    eq(Campaign.act(ending,"fulfil"),"vow_kept")
    eq(ending.civil.vow_complete,completed)
end
