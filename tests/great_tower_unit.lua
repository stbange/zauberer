-- Tour all generated floors and validate the same stairs used by the game.
local T,H=GreatTower,TowerHouse
local function near(a,b) assert(math.abs(a-b)<.00001, a.." ~= "..b) end
local records={}
local storage={read=function(k) return records[k] end,write=function(k,v) records[k]=v;return true end}
local morning={life=Life.start(),stock=Archive.stores()}
assert(Life.fire(morning.life,morning.stock,"wood")=="wood_added")
assert(Life.fire(morning.life,morning.stock,"light")=="new_flame")
Life.spend(morning.life,45,false)
local first=Campaign.birth(711,"research","comfort",storage,T.version,morning)
assert(T.inside(first) and first.tower.floor==T.bedroom and first.tower.bedfire.lit and not first.life.lit)
near(first.life.seconds,45)
assert(first.stock.tinder==2 and first.stock.wood==3)
assert(first.world.tower_version==T.version)
near(T.base(T.bedroom)-T.base(T.foot),104)
near(T.base(T.kitchen)-T.base(2),8)
assert(#T.floors==19)
local s=first
local legacy=Campaign.birth(711,"research","comfort",{read=function() end})
assert(not legacy.tower and not legacy.world.tower_version)
assert(World.signature(s.world.laws[1])==World.signature(legacy.world.laws[1]))
assert(not H.before(legacy) and H.act(legacy,"tower_route",4)==nil)

local prev_eng=eng
local entities,serial={},0
local portals,poses={},{}
local function noop() end
eng={
    scene={spawn=function(id) serial=serial+1;entities[serial]=id;return serial end,
        despawn=function(id) assert(entities[id]);entities[id],poses[id]=nil,nil end,
        set_mesh=noop,set_scale=noop,set_pos=function(id,_,y) poses[id]=y end,
        set_rot_deg=noop,set_pocket=noop,register_pocket=function(name) return name=="great_tower" and 3 or 4 end},
    portal={link=function(a,b)
        portals={a,b}
        assert(entities[a]=="tower_sightline_source" and entities[b]=="tower_sightline_destination")
        return 0
    end},
    asset={box=function()return 1 end,cylinder=function()return 1 end,load_mesh=function()return 1 end,
        load_texture=function()return 1 end},
    render={add_light=function()return 1 end,set_light=noop},
    fx={spawn=function()return 1 end},particles={set_pos=noop,set_rate=noop},
}
assert(not T.door(1,1,false))
assert(not T.door(#T.floors,2,true))
for i,floor in ipairs(T.floors) do
    assert(Words["floor."..floor[1]] and T.base(i)==floor[2]-104)
    T.arrive(s,i)
    for _=1,22 do GreatTowerArt.sync(s) end
    GreatTowerArt.sync(s)
    local count=serial
    GreatTowerArt.sync(s)
    assert(count==serial)
    assert(T.clear(s,0,3.1,nil,.18))
    assert(not T.clear(s,T.inner(i),0,nil,.18))
    for _,landmark in ipairs(T.landmarks(s)) do assert(Words["open."..landmark[1]],landmark[1]) end
    for _,seg in ipairs(T.partitions(s)) do
        assert(not T.clear(s,(seg.x+seg.xx)*.5,(seg.z+seg.zz)*.5,nil,.18))
    end
    assert(H.temperature(s)<20)
    for _,d in ipairs(T.doors(i)) do
        assert(T.clear(s,d.x,d.z,nil,.18))
        assert(not T.cross(s,d.id))
        s.x,s.z=d.x-d.nx*.88,d.z-d.nz*.88
        assert(H.act(s,"tower_bar",d.id)=="tower_barred")
        assert(T.advance_doors(s,.5) and T.door_fraction(s,d)==0)
        GreatTowerArt.sync(s)
        assert(not T.cross(s,d.id))
        assert(H.act(s,"tower_bar",d.id)=="tower_unbarred")
        assert(T.advance_doors(s,.5) and T.door_fraction(s,d)==1)
        assert(T.cross(s,d.id))
        assert(#T.landmarks(s)==1)
        GreatTowerArt.sync(s)
        assert(poses[portals[1]]==-4096)
        for _=1,22 do GreatTowerArt.sync(s) end
        near(poses[portals[1]],T.base(i)+1.14)
        local f=T.flight(d.lower,d.lane)
        assert(f.length>f.dy and f.count>=10)
        local x,z=T.point(f,.5)
        local clear,p=Stride.clear(s,x,z,d.t)
        assert(clear and p==.5 or clear and math.abs(p-.5)<1e-7)
        Stride.set_position(s,p)
        s.x,s.z=x,z
        GreatTowerArt.sync(s)
        assert(poses[portals[1]]==-4096)
        assert(Stride.position(s)==p and not T.cross(s,"tower_landing"))
        assert(not Stride.clear(s,0,0,p))
        near(T.height(s,x,z),T.stair_height(d.lower,f,.5))
        local goal=1-d.t
        s.x,s.z=T.point(f,goal)
        Stride.set_position(s,goal)
        assert(T.cross(s,"tower_landing"))
        assert(s.tower.floor==d.lower+goal)
        T.arrive(s,i)
    end
end
T.arrive(s,T.herbarium)
s.works.drying={vent=true,sample={species="silverfrond"}}
GreatTowerArt.sync(s)
s.works.drying=nil
T.arrive(s,17)
s.tower.breakfast={id=6}
s.tower.experiments={bell_receipt={parcel=6}}
GreatTowerArt.sync(s)
s.tower.breakfast,s.tower.experiments=nil,nil
GreatTowerArt.reset()
assert(poses[portals[1]]==-4096 and poses[portals[2]]==-4096)
for id in pairs(entities) do assert(id==portals[1] or id==portals[2]) end
GreatTowerArt.sync(legacy)
eng=prev_eng

T.arrive(s,T.bedroom)
assert(H.act(s,"tower_fire","raft")=="not_ready")
assert(H.act(s,"tower_shutters")=="shutters_closed")
assert(H.act(s,"tower_shutters")=="shutters_open")
assert(Campaign.act(s,"tower_ewer")=="drunk")
assert(Campaign.act(s,"tower_route",T.bedroom)=="tower_route_closed")
assert(Campaign.act(s,"tower_route",-5)=="tower_route_closed")
s.tower.latches=nil -- The original checkpoint barred both ends of a lane.
s.tower.doors[T.door_key(T.door(T.bedroom,1,false))]=true
assert(T.route(s,T.kitchen)=="tower_travel" and s.tower.route.legs[1].lane==2)
s.tower.route=nil
s.tower.doors[T.door_key(T.door(T.bedroom,2,false))]=true
assert(Campaign.act(s,"tower_route",T.kitchen)=="tower_route_closed")
s.tower.doors={}
assert(Campaign.act(s,"tower_route",T.kitchen,90)=="tower_travel")
assert(s.pending and s.tower.route.floor==T.kitchen)
assert(Campaign.persist(s,storage))
local part=Campaign.resume(storage)
assert(part.tower.route.floor==T.kitchen)
near(part.life.seconds,s.life.seconds)
while part.pending do Campaign.continue(part,900) end
s=part
assert(s.tower.floor==T.kitchen and not s.tower.route)

assert(Campaign.act(s,"wood")=="wood_added")
assert(Campaign.act(s,"light")=="new_flame")
assert(Campaign.act(s,"grain")=="grain_added")
Campaign.spend(s,550)
assert(s.life.cooked)
assert(Campaign.act(s,"tower_load_tray")=="tower_tray_loaded")
local parcel=s.tower.delivery.id
assert(H.cage_height(s,"transfer")>T.base(T.kitchen))
assert(Campaign.act(s,"tower_load_tray")=="tower_tray_busy")
T.arrive(s,10)
assert(Campaign.act(s,"tower_freight")=="tower_barred")
Campaign.spend(s,310)
assert(s.tower.delivery.blocked and s.tower.delivery.id==parcel)
assert(Campaign.persist(s,storage))
s=Campaign.resume(storage)
assert(s.tower.delivery.id==parcel and s.tower.delivery.blocked)
assert(Campaign.act(s,"tower_freight")=="tower_unbarred")
s.tower.experiments={return_bell={parcel=parcel,expires=s.life.seconds+1200,tied=s.life.seconds}}
Campaign.spend(s,425)
assert(s.tower.breakfast.id==parcel and not s.tower.delivery)
assert(s.tower.freight.trips==1 and s.tower.experiments.bell_rung==parcel and not s.tower.experiments.return_bell)
assert(s.tower.experiments.bell_receipt.parcel==parcel and s.tower.experiments.bell_receipt.grams==120)
local receipt=s.notes[#s.notes]
assert(receipt.kind=="field_bell_arrived" and receipt.origin=="breakfast_shelf")
FieldMagicExpansion.delivered(s,s.tower.breakfast)
assert(s.notes[#s.notes]==receipt)
local marks=s.tower.experiments
marks.return_bell={parcel=parcel,expires=s.life.seconds+1}
FieldMagicExpansion.advance(s)
assert(marks.bell_rung==parcel and not marks.return_bell and s.notes[#s.notes]==receipt)
near(s.tower.freight.reserve_j+s.tower.freight.worked_j,18000)
T.arrive(s,17)
assert(Campaign.act(s,"tower_eat_tray")=="eaten")
assert(Campaign.act(s,"tower_eat_tray")=="tower_tray_empty")

T.arrive(s,T.kitchen)
s.life.pot,s.life.cooked=Life.water(.24,72),true
s.tower.freight.reserve_j=0
assert(Campaign.act(s,"tower_load_tray")=="tower_tray_loaded")
assert(s.tower.delivery.blocked and s.tower.delivery.stop=="reserve")
near(H.cage_height(s,"transfer"),T.base(T.kitchen))
assert(Campaign.act(s,"tower_freight_wind")=="tower_freight_wound")
Campaign.spend(s,310)
assert(s.tower.delivery.shelf=="solar" and not s.tower.delivery.blocked)
local servant={id="copper_stairwalker",strength=2,fuel=200,logs=0,until_s=s.life.seconds+15}
FieldMagic.state(s).servant=servant
T.arrive(s,10)
assert(H.freight_help(s,servant) and not H.freight_help(s,servant))
Campaign.spend(s,20)
local stopped=H.cage_height(s,"solar")
assert(s.tower.delivery.stop=="carrier" and stopped>T.base(10))
Campaign.spend(s,80)
near(H.cage_height(s,"solar"),stopped)
assert(Campaign.act(s,"tower_freight_resume")=="tower_freight_resumed")
Campaign.spend(s,430)
assert(s.tower.breakfast.id==parcel+1 and s.tower.freight.trips==2)

T.arrive(s,5)
assert(Campaign.act(s,"tower_wash","wash")=="tower_bath_short")
s.stock.water=2
local before=s.life.charge
assert(Campaign.act(s,"tower_wash","cold")=="tower_bath_filled")
assert(Campaign.act(s,"tower_wash","hot")=="tower_bath_filled")
local mixed=H.bath_temperature(s)
assert(mixed>23.5 and mixed<24)
local closed=Codec.load(Codec.save(s))
local open=Codec.load(Codec.save(s))
local bath_door=TowerRooms.find(open,"bath_room")
open.tower.room_doors={[bath_door.id]={open=true,fraction=1}}
Campaign.spend(closed,300)
Campaign.spend(open,300)
assert(H.bath_temperature(open)<H.bath_temperature(closed) and H.bath_temperature(closed)<mixed)
near(open.tower.bath.hot+open.tower.bath.cold,.5)
near(closed.tower.bath.hot+closed.tower.bath.cold,.5)
local old=Codec.load(Codec.save(s))
old.tower.bath.energy=nil
H.install(old)
near(H.bath_temperature(old),24)
assert(Campaign.act(s,"tower_wash","wash")=="tower_washed")
near(s.tower.bath.waste,.5)
near(s.life.charge,before-41800)
assert(Campaign.act(s,"tower_wash","hot")=="tower_bath_filled")
assert(Campaign.act(s,"tower_wash","hot")=="tower_bath_filled")
assert(Campaign.act(s,"tower_wash","wash")=="tower_bath_hot")
assert(Campaign.act(s,"tower_wash","cold")=="tower_bath_filled")
assert(Campaign.act(s,"tower_wash","wash")=="tower_washed")
T.arrive(s,1)
assert(Campaign.act(s,"tower_drain")=="tower_drained")
near(s.tower.outflow,1.25)
near(s.tower.bath.waste,0)
assert(Campaign.act(s,"tower_drain")=="tower_dry_outfall")
T.arrive(s,2)
s.stock.water=0
assert(Campaign.act(s,"hoist_fill")=="hoist_filled")
assert(Campaign.act(s,"hoist_rig",2)=="hoist_rigged")
for _=1,8 do assert(Campaign.act(s,"hoist_haul")=="hoist_raised") end
T.arrive(s,T.kitchen)
assert(Campaign.act(s,"hoist_empty")=="hoist_poured")
near(s.stock.water,1)

local header=s.tower.waterworks
assert(Campaign.act(s,"tower_water_draw")=="hoist_empty")
assert(Campaign.act(s,"tower_water_pump")=="hoist_empty")
T.arrive(s,5)
assert(Campaign.act(s,"tower_water_valve")=="tower_pipe_closed")
assert(Campaign.act(s,"tower_wash","pipe_cold")=="tower_pipe_closed")
T.arrive(s,2)
for _=1,8 do assert(Campaign.act(s,"hoist_lower")=="hoist_lowered") end
assert(Campaign.act(s,"hoist_fill")=="hoist_filled")
local lifted=s.hoist.water
for _=1,8 do assert(Campaign.act(s,"hoist_haul")=="hoist_raised") end
T.arrive(s,T.kitchen)
assert(Campaign.act(s,"hoist_empty","header")=="hoist_poured")
near(header.kitchen,lifted)
near(s.stock.water,1)
assert(Campaign.act(s,"tower_water_pump")=="tower_pipe_closed")
T.arrive(s,5)
assert(Campaign.act(s,"tower_water_valve")=="tower_pipe_opened")
T.arrive(s,T.kitchen)
assert(Campaign.act(s,"tower_water_pump")=="tower_pipe_pumped")
near(header.bath,.5)
near(header.work,.5*9.81*5/.72)
assert(Campaign.persist(s,storage))
s=Campaign.resume(storage)
header=s.tower.waterworks
T.arrive(s,5)
assert(Campaign.act(s,"tower_wash","pipe_cold")=="tower_bath_filled")
assert(Campaign.act(s,"tower_wash","pipe_hot")=="tower_bath_filled")
assert(Campaign.act(s,"tower_wash","pipe_hot")=="empty")
near(s.tower.bath.cold+s.tower.bath.hot+header.kitchen+header.bath,lifted)
assert(H.bath_temperature(s)>23.5 and H.bath_temperature(s)<24)
assert(Campaign.act(s,"tower_wash","wash")=="tower_washed")
T.arrive(s,1)
assert(Campaign.act(s,"tower_drain")=="tower_drained")
near(s.tower.outflow,1.75)
T.arrive(s,#T.floors)
s.tower.roof_water=.5
assert(Campaign.act(s,"tower_send_rinse")=="tower_rain_sent")
assert(Campaign.act(s,"tower_send_rinse")=="tower_rain_in_pipe")
local rinsed=s.tower.waterworks.rain.eta
assert(Campaign.persist(s,storage))
s=Campaign.resume(storage)
assert(s.tower.waterworks.rain.eta==rinsed and s.tower.waterworks.rinse==0)
Campaign.spend(s,rinsed-s.life.seconds)
near(s.tower.waterworks.rinse,.25)
assert(not s.tower.waterworks.rain)
T.arrive(s,5)
local carried=s.stock.water
assert(Campaign.act(s,"tower_wash","rain")=="tower_bath_filled")
near(s.stock.water,carried)
near(s.tower.waterworks.rinse,0)
near(s.tower.bath.cold,.25)

local cook_records={}
local cook_storage={read=function(k) return cook_records[k] end,
    write=function(k,v) cook_records[k]=v;return true end}
local staffed=Campaign.birth(760,"rescue","comfort",cook_storage,T.version)
T.arrive(staffed,T.foot)
local house=staffed.tower.household
local purse=house.purse
assert(Campaign.act(staffed,"tower_order_breakfast")=="tower_staff_away")
assert(Campaign.act(staffed,"tower_hire_cook")=="tower_staff_hired")
assert(Campaign.act(staffed,"tower_hire_cook")=="tower_staff_on_shift")
assert(house.purse+house.wages==purse and house.wages==5)
local worker,where=H.worker(staffed)
assert(where=="road" and worker.arrives>300 and worker.leaves-worker.arrives==28800)
assert(Campaign.act(staffed,"tower_order_breakfast")=="tower_staff_ordered")
assert(Campaign.act(staffed,"tower_order_breakfast")=="tower_tray_busy")
staffed.stock.grain=0
local prepare=house.job.prepare
Campaign.spend(staffed,prepare-staffed.life.seconds-1)
assert(house.job.stage=="ordered" and not staffed.life.oats)
assert(Campaign.persist(staffed,cook_storage))
staffed=Campaign.resume(cook_storage)
house=staffed.tower.household
Campaign.spend(staffed,1)
assert(house.job.stage=="held" and house.job.reason=="grain")
staffed.stock.grain=2
assert(Campaign.act(staffed,"tower_order_breakfast")=="tower_staff_ordered")
Campaign.spend(staffed,33)
assert(house.job.stage=="cooking" and staffed.life.oats and staffed.life.lit)
assert(staffed.stock.grain==1 and staffed.stock.tinder==2)
T.arrive(staffed,10)
assert(Campaign.act(staffed,"tower_freight")=="tower_barred")
Campaign.spend(staffed,1500)
local tray=staffed.tower.delivery
assert(house.job.stage=="freight" and tray.id==house.job.tray and tray.blocked)
assert(Campaign.persist(staffed,cook_storage))
staffed=Campaign.resume(cook_storage)
house=staffed.tower.household
assert(staffed.tower.delivery.id==tray.id)
assert(Campaign.act(staffed,"tower_freight")=="tower_unbarred")
Campaign.spend(staffed,420)
assert(house.job.stage=="received" and house.trays==1 and staffed.tower.breakfast.id==tray.id)
T.arrive(staffed,17)
assert(Campaign.act(staffed,"tower_eat_tray")=="eaten")
T.arrive(staffed,T.foot)
staffed.life.seconds=house.worker.leaves
assert(Campaign.act(staffed,"tower_order_breakfast")=="tower_staff_away")
house.purse=0
assert(Campaign.act(staffed,"tower_hire_cook")=="tower_staff_no_pay")
