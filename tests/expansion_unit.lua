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
            years[e.id]=e.year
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
assert(Campaign.persist(s,save));s=Campaign.resume(save)
eq(s.civil.cargo.id,cargo.id)
s.life.seconds=cargo.eta
C.advance(s);C.advance(s)
eq(s.civil.supply.capital.imports,cargo.kg)
eq(#s.civil.receipts,1)
eq(Campaign.act(s,"history_settle"),"history_settled")
eq(s.civil.debts,0)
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
assert(Campaign.persist(s,save));s=Campaign.resume(save)
eq(s.civil.courier.eta,courier.eta)
s.life.seconds=courier.eta-1
C.advance(s)
assert(C.before(s))
Campaign.spend(s,1)
eq(s.civil.testimony.arrived,courier.eta)
eq(s.civil.testimony.year,s.world.civilization.epoch)
local note=assert(s.notes[#s.notes]);eq(note.kind,"history_courier_arrived")
C.advance(s);eq(s.notes[#s.notes],note)

local function cast(s,law)
    if law.sockets then
        local p=M.state(s)
        p.ring={x=s.x,z=s.z,place=M.place(s),facing=law.facing,sockets={unpack(law.sockets)}}
    end
    s.spell={}
    for i,part in ipairs(law.order) do s.spell[i]={class=part,value=law[part]} end
    return Campaign.act(s,"field_magic.cast",law.id)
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
    elseif law.channel=="flight" then inside(sample,T.hall)
    else inside(sample,T.kitchen) end
    if law.id=="echo_of_the_lost_arch" then sample.x,sample.z=0,-2 end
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
        sample.tower.doors[T.door_key(door)]=true
    end
    sample.civil.proof={silt={year=950},beam={year=951},seal={year=951},copy={year=942}}
    sample.civil.reproduced=true
    sample.batch.collected[1]=.03
    sample.lab.measure.at="hand"
    sample.tower.delivery={id=3,kg=.12,shelf="transfer",ends=300,blocked=true}
    sample.tools.anchor=true
    sample.stock.chalk=8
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
        local flow=sample.tower.experiments.flow
        eq(flow.upstream,4000);eq(flow.meadow,2000)
    elseif law.id=="two_handed_oath" then
        eq(sample.tower.experiments.oath.speaker,sample.world.witness)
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
inside(s,5);inspect_menu("wash");inspect_menu("linen")
inside(s,6)
eq(Campaign.act(s,"tower_lab_fire","wood"),"wood_added")
eq(Campaign.act(s,"tower_lab_fire","light"),"new_flame")
inspect_menu("lab_fire")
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
local potable=s.stock.water
eq(Campaign.act(s,"tower_roof_water"),"poured")
near(s.stock.water,potable+.24)
inside(s,14)
inspect_menu("oratory")
eq(Campaign.act(s,"history_offering"),"history_offered")
eq(Campaign.act(s,"history_offering"),"history_already")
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
