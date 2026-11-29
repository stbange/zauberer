-- SPDX-License-Identifier: MIT
-- Run every catalogue entry through composition, cost, activation and a measured receipt.
local magic=FieldMagic
local function store()
    local files={}
    return {read=function(k) return files[k] end,write=function(k,v) files[k]=v;return true end}
end
local function mage(seed) return Campaign.birth(seed or 781,"rescue","comfort",store()) end
local function equal(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function prepare(s)
    s.stock.emberseed=20;s.stock.frostsalt=20;s.stock.chalk=20;s.stock.binder=20
    s.life.injury=21600;s.life.wound="strain";s.life.support=90;s.life.exposure=.3
    s.life.hydration=.75;s.life.nutrition=.70
    s.batch.stage=3;s.batch.mass=.22;s.batch.water=.18;s.batch.grade=.8
    s.lab.measure.at="pan";s.lab.measure.ml=100
    s.works.wear=1;s.works.linkage=false;s.works.cell=32
    Herbs.store(s,"emberseed","fine","tower",1)
    s.tools.anchor=true
end
local function cast(s,id,expected)
    local law=assert(magic.law(s,id),id)
    if law.sockets and not expected then
        local p=magic.state(s)
        if not p.ring or p.ring.place~=magic.place(s) then assert(Campaign.act(s,"field_magic.ring",1)=="field_ring_set") end
        for i,symbol in ipairs(law.sockets) do
            while p.ring.sockets[i]~=symbol do assert(Campaign.act(s,"field_magic.ring",i)=="field_ring_set") end
        end
        while p.ring.facing~=law.facing do assert(Campaign.act(s,"field_magic.ring",4)=="field_ring_set") end
    end
    s.spell={}
    for i,class in ipairs(law.order) do s.spell[i]={class=class,value=law[class]} end
    local status,seconds=Campaign.act(s,"field_magic.cast",id)
    assert(status==(expected or "field_cast"),id.." returned "..tostring(status))
    return law,seconds
end

local old_places=TowerArt.landmarks
TowerArt.landmarks={custodian={x=0,y=-8,z=-31},specimen={x=0,y=-8,z=-58}}
local old_view=SpellView;SpellView=nil
local seen,recipes={},{}
local labels={}
local sample=mage()
for _,entry in ipairs(magic.ordered) do
    local id=entry.id;local law=magic.law(sample,id)
    assert(not seen[entry.signature]);seen[entry.signature]=id
    local sequence={}
    for _,part in ipairs(law.order) do sequence[#sequence+1]=part.."="..law[part] end
    local key=table.concat(sequence,",")
    assert(not recipes[key]);recipes[key]=true
    assert(Words["field.effect."..id] and Words["field.school."..entry.school])
    labels[entry.school]=(labels[entry.school] or 0)+1
    local s=mage();prepare(s)
    if entry.op=="impact" or entry.op=="social" or entry.op=="travel" then
        s.x,s.z,s.yaw=0,-27.5,0;s.outside=true
    end
    if entry.op=="travel" and entry.channel=="return" then
        magic.state(s).mark={x=0,z=-28,place="parish",until_s=600}
    end
    if entry.op=="vital" and entry.channel=="scald" then s.life.wound="scald" end
    local before=s.life.charge
    cast(s,id)
    local p=magic.state(s)
    equal(p.serial,1);equal(p.last.id,id);assert(type(p.last.value)=="number",id)
    assert(Words["field.unit."..p.last.unit],p.last.unit)
    assert(s.life.charge<before or entry.channel=="reclaim",id)
    assert(s.discoveries[law.discovery],id)
    for _,note in ipairs(s.notes) do
        local rendered=Notebook.reading(note,function(k) return assert(Words[k],k) end)
        assert(type(rendered)=="string",id)
    end
end
assert(#magic.ordered==300)
for _,n in pairs(labels) do equal(n,20) end
local another=mage(999)
assert(Codec.save(magic.law(sample,"fireball"))~=Codec.save(magic.law(another,"fireball")))
local deliveries={}
for seed=1,12 do deliveries[magic.law(mage(seed),"affection").art]=true end
assert(deliveries.circle and deliveries.enchant)

local s=mage();prepare(s);s.outside=true;s.x,s.z,s.yaw=0,-27,0
cast(s,"affection")
assert(magic.goodwill(s,"keeper")>=40)
local salt=s.stock.frostsalt
assert(Campaign.act(s,"field_magic.courtesy")=="field_favour" and s.stock.frostsalt==salt+1)
equal(Campaign.act(s,"field_magic.courtesy"),"field_already_helped")
Campaign.spend(s,360);equal(magic.goodwill(s,"keeper"),4)
cast(s,"fireball");assert(magic.person(s,"keeper").health==68 and magic.state(s).incidents==1)
cast(s,"lightning_bolt");assert(magic.person(s,"keeper").health==32)
cast(s,"lightning_bolt");assert(magic.person(s,"keeper").health==0)
equal(Campaign.act(s,"borrow"),"field_keeper_injured")
Campaign.spend(s,10800);equal(magic.person(s,"keeper").health,50)

local behind_wall=mage();prepare(behind_wall)
behind_wall.outside=true;behind_wall.x,behind_wall.z,behind_wall.yaw=0,-27,0
local walkable=TowerArt.walkable
TowerArt.walkable=function(x,z,...) return z> -29.5 and walkable(x,z,...) end
cast(behind_wall,"fireball")
equal(magic.state(behind_wall).last.aim,"ground")
equal(magic.person(behind_wall,"keeper").health,100)
assert(magic.impact.z<= -29.5 and magic.impact.z> -29.75)
TowerArt.walkable=walkable

local save=store()
local saved=Campaign.birth(11,"rescue","comfort",save);prepare(saved)
cast(saved,"flying_carpet");assert(magic.state(saved).servant.profile=="carpet")
local logs=saved.stock.wood
assert(Campaign.act(saved,"field_magic.order","carry")=="field_ordered" and saved.stock.wood==logs-1)
assert(Campaign.persist(saved,save));saved=assert(Campaign.resume(save))
equal(magic.state(saved).servant.logs,1)
assert(Campaign.act(saved,"field_magic.order","mount")=="field_grounded")
saved.outside=true;saved.x,saved.z=0,-12;Campaign.spend(saved,1)
assert(Campaign.act(saved,"field_magic.order","mount")=="field_ordered")
assert(magic.height(saved)==0 and magic.flying(saved) and not Stride.clear(saved,0,-16.6))
assert(not magic.motion(saved,0) and magic.motion(saved,.25))
local rising=magic.height(saved)
assert(rising>0 and rising<1 and Stride.clear(saved,0,-16.6))
assert(Campaign.persist(saved,save));saved=assert(Campaign.resume(save))
equal(magic.height(saved),rising);equal(saved.x,0);equal(saved.z,-12)
assert(magic.state(saved).servant.riding and magic.state(saved).servant.logs==1)
assert(Campaign.act(saved,"field_magic.altitude",1)=="field_altitude")
assert(magic.motion(saved,.5))
local height=magic.height(saved)
assert(height>rising and height<2.5)
assert(Campaign.act(saved,"field_magic.order","return")=="field_ordered")
equal(magic.height(saved),height);assert(saved.stock.wood==logs)
assert(magic.motion(saved,.25) and magic.height(saved)<height and magic.height(saved)>0)
local _,landing=magic.motion(saved,1)
equal(landing,"field_landed")
assert(not magic.state(saved).servant.riding and magic.height(saved)==0)
equal(Campaign.act(saved,"field_magic.altitude",1),"field_no_flight")

local function falling(with_ward)
    local flyer=mage();flyer.outside=true;flyer.x,flyer.z=0,-12
    magic.set(flyer,"flight",4,10);magic.set(flyer,"altitude",2.1,10)
    local p=magic.state(flyer)
    p.airborne=true;Packs.install(flyer)
    assert(not p.active.altitude and not p.airborne and magic.height(flyer)==2.1)
    assert(not magic.motion(flyer,.25))
    if with_ward then magic.set(flyer,"ward/fall",1,20) end
    Campaign.spend(flyer,10)
    assert(magic.height(flyer)==2.1 and not magic.flying(flyer) and p.motion.fall==0)
    assert(magic.motion(flyer,.2) and magic.height(flyer)>1.8)
    local _,result=magic.motion(flyer,.5)
    assert(magic.height(flyer)==0 and flyer.x==0 and flyer.z==-12)
    if with_ward then
        assert(result=="field_landed" and flyer.life.injury==0 and not p.active["ward/fall"])
    else assert(result=="field_hard_landing" and flyer.life.injury>=600) end
end
falling(false);falling(true)

local camper=Campaign.birth(11,"rescue","comfort",store(),GreatTower.version)
Overland.enter(camper)
local wx,wz=Ford.site(camper.world)
Overland.place(camper,wx,wz)
magic.apply(camper,assert(magic.law(camper,"flight")))
assert(magic.motion(camper,.25))
assert(Campaign.act(camper,"field_magic.altitude",0)=="field_landing")
_,landing=magic.motion(camper,.4)
assert(landing=="field_water_landing" and Ford.immersed(camper))
local landed_x,landed_z=Overland.position(camper)
assert(landed_x==wx and landed_z==wz)
assert(Ford.wade(camper,.35) and Ford.depth(camper,wx,wz)==1.25)
assert(Stride.clear(camper,camper.x,camper.z+2))
camper.x=camper.x+10
assert(Ford.wade(camper,.35) and not Ford.immersed(camper) and not camper.land.swimming)

local stream=mage();stream.outside=true;stream.x,stream.z=0,-16.6
magic.apply(stream,magic.entries.flight)
assert(magic.motion(stream,.25));magic.land(stream)
_,landing=magic.motion(stream,.4)
assert(landing=="field_water_landing" and Ford.wade(stream,.35) and Ford.legacy_depth(stream)==1.25)
assert(stream.x==0 and stream.z==-16.6 and Stride.clear(stream,stream.x,stream.z-.3))
stream.z=-12;assert(Ford.wade(stream,.35) and not Ford.immersed(stream))

local prepared=mage();prepare(prepared)
assert(Campaign.act(prepared,"field_magic.copy","fire1")=="field_copied")
assert(Campaign.act(prepared,"field_magic.copy","fire1")=="already_copied")
assert(Campaign.act(prepared,"field_magic.cast","unknown_working")=="not_ready")
local law=cast(prepared,"invisibility")
assert(magic.value(prepared,"veil/sight")==100 and not magic.detection(prepared,"sight",1))
assert(magic.detection(prepared,"sound",1));Campaign.spend(prepared,law.duration_s)
assert(magic.detection(prepared,"sight",1))
cast(prepared,"blessing_of_safe_return");assert(magic.protect(prepared,"force") and not magic.protect(prepared,"force"))
cast(prepared,"close_a_scald");assert(prepared.life.wound=="strain")
cast(prepared,"borrow_tomorrows_rain");assert(magic.weather(prepared,"rain")==18)
prepared.outside=true;equal(magic.weather(prepared,"rain"),-18)
assert(magic.catchment(prepared)==0 and Campaign.act(prepared,"field_magic.collect")=="field_dry_catchment")

local rain_save=store()
local rainy=Campaign.birth(321,"rescue","comfort",rain_save);prepare(rainy);rainy.outside=true
cast(rainy,"gather_rain_in_the_hollow")
local well=rainy.works.well
rainy.outside=false;Campaign.spend(rainy,270)
local expected=24*270*.22/3600
assert(math.abs(rainy.works.well-well-270/43200)<1e-8)
assert(Campaign.persist(rainy,rain_save));rainy=assert(Campaign.resume(rain_save));rainy.outside=true
assert(math.abs(magic.catchment(rainy)-expected)<1e-8)
local water=rainy.stock.water
equal(Campaign.act(rainy,"field_magic.collect"),"field_collected")
assert(math.abs(rainy.stock.water-water-expected)<1e-8)

local former=mage();prepare(former)
former.packs.field_magic=nil
Packs.install(former);assert(magic.state(former) and #former.world.laws==#sample.world.laws)
magic.state(former).catchments=nil
Packs.install(former);assert(magic.state(former).catchments)
assert(not magic.state({}) and not magic.flying(former))
TowerArt.landmarks=old_places;SpellView=old_view
