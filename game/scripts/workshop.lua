-- Household tools use the same water, oats, wood, charge and body state as hand work.
Workshop={}
local function bed() return {seeded=false,moisture=0,growth=0,stress=0} end

function Workshop.install(s)
    CraftCatalog.extend(s.world)
    if s.stock.linen==nil then s.stock.linen=2 end
    if s.works then
        s.works.heat_source=s.works.heat_source or "wood"
        s.works.primed=s.works.primed or 0;s.works.delay=s.works.delay or 0
        return
    end
    s.works={beds={bed(),bed()},bed=1,shade=false,specimen=0,age=0,sealed=0,
        substrate="clay",glyph="",part="",wear=0,cell=0,well=2,pump=false,autoheat=false,cutoff=12,
        heat_source="wood",primed=0,delay=0,linkage=true,pressure=0,stroke_seconds=0,drive_seconds=0,hourglass=0,
        address=false,invited=false,term="water",contract=0,name="",boundary="",
        attendance=false,daily_meals=0,delivered=0,ledger=false}
    s.version=2
end

function Workshop.law(s,family)
    for _,law in ipairs(s.world.laws) do if law.family==family then return law end end
end

local function stroke(s)
    local w=s.works
    local moved=math.min(CraftCatalog.lift.stroke_kg,w.well,math.max(0,3-s.stock.water))
    if moved<=0 then return 0 end
    w.well=w.well-moved;s.stock.water=s.stock.water+moved;w.delivered=w.delivered+moved
    return moved
end

local function service(s)
    local w,b=s.works,s.life
    local logs=w.autoheat and w.heat_source=="wood"
    if logs and b.room<w.cutoff-1 and b.fuel<0.01 and Practice.take(s.stock,"wood",1) then
        b.fuel=b.fuel+.6
        if b.ritual_seconds>0 or Practice.take(s.stock,"tinder",1) then b.lit=true end
    elseif logs and b.room>w.cutoff+1 then b.draft=false end
    if logs and b.room<w.cutoff then b.draft=true end
    if w.autoheat and w.heat_source=="anchor" then
        if b.room>w.cutoff+1 then b.bypass=true
        elseif b.room<w.cutoff-1 then
            b.bypass=false
            local law=s.world.laws[3]
            if b.ritual_seconds<=0 and w.primed>0 and w.delay<=0 and b.charge>=law.watts*law.duration_s then
                w.primed=w.primed-1;w.delay=law.onset_s
            end
        end
    else b.bypass=false end
    if w.contract>0 and b.charge>=12 and w.term=="meal" and w.attendance then
        if not b.oats and not b.cooked and b.pot.mass<.12 and Practice.take(s.stock,"water",.25) then
            b.pot.mass=b.pot.mass+.25;b.pot.energy=b.pot.energy+Life.water(.25,4).energy
        end
        if not b.oats and b.pot.mass>=.12 and Practice.take(s.stock,"grain",1) then b.oats=true end
        if b.cooked and b.nutrition<.80 and b.pot.mass>=.12 then
            Life.serve(b);w.daily_meals=w.daily_meals+1
        end
    end
end

function Workshop.begin_night(s)
    local w,b=s.works,s.life
    w.night={start=b.seconds,low=b.room,high=b.room,warm_s=0,source=w.autoheat and w.heat_source or "manual",
        energy=b.hearth_j or 0,charge=b.charge,wood=b.fuel+.6*s.stock.wood}
end

function Workshop.end_night(s)
    local w,b=s.works,s.life
    local night=w.night
    if not night then return end
    local entry=Practice.note(s,"night_reading",night.source)
    entry.hours=(b.seconds-night.start)/3600;entry.low=night.low;entry.high=night.high;entry.warm=night.warm_s/3600
    entry.fuel=math.max(0,night.wood-b.fuel-.6*s.stock.wood)
    entry.energy=((b.hearth_j or 0)-night.energy)/1000;entry.charge=(night.charge-b.charge)/1000
    entry.stock_kg=night.wood;entry.reserve_kj=night.charge/1000;entry.morning=b.room;w.night=nil
end

function Workshop.before(s)
    local w,b=s.works,s.life
    local hour=math.floor(b.seconds/3600)
    if b.weather_hour~=hour then
        b.outdoor=Sky.air(s.world,hour*3600);b.weather_hour=hour
    end
    if s.field.kind=="frontier" then b.field_temperature=b.outdoor+3+Atlas.site(s).influence[1]*3
    elseif s.field.kind=="road" or s.field.passage then
        local axis=s.field.passage and s.field.passage.axis or s.field.axis
        b.field_temperature=b.outdoor+1+s.world.sites[axis].influence[1]*1.5
    end
    service(s)
    local driving=w.drive_seconds>0 and w.cell>=8 and w.linkage
    s.life.airflow=w.linkage and ((w.stroke_seconds>0 or driving) and 1 or 0) or 0
    return w.delay>0 and w.delay or nil
end

function Workshop.elapse(s,dt)
    local w=s.works
    if w.night then
        local n=w.night;n.low=math.min(n.low,s.life.room);n.high=math.max(n.high,s.life.room)
        if s.life.room>=8 then n.warm_s=n.warm_s+dt end
    end
    if w.delay>0 then
        w.delay=math.max(0,w.delay-dt)
        if w.delay==0 then
            local law=s.world.laws[3]
            s.life.ritual_seconds=law.duration_s;s.life.ritual_watts=law.watts
        end
    end
    local reading
    for _,plant in ipairs(w.beds) do
        if plant.seeded then
            reading=reading or Sky.read(s.world,s.life.seconds-dt/2)
            local light=math.max(0,math.sin(math.rad(reading.altitude)))
            local warm=math.max(0,math.min(23,s.life.room)-CraftCatalog.emberseed.base_c)
            if plant.moisture>.01 then plant.growth=plant.growth+dt/3600*warm*light*(w.shade and .2 or 1)*(s.life.shutters and .08 or 1)
            else plant.stress=plant.stress+dt end
            plant.moisture=math.max(0,plant.moisture-dt*(1+light)/100000)
        end
    end
    local protected=math.min(w.sealed,dt)
    w.sealed=w.sealed-protected
    if w.specimen>0 then
        local unsealed=dt-protected
        w.age=w.age+unsealed*(s.life.room>15 and 1.6 or 1)
    end
    w.stroke_seconds=math.max(0,w.stroke_seconds-dt)
    if w.drive_seconds>0 and w.linkage then
        local run=math.min(dt,w.drive_seconds,w.cell/8)
        w.drive_seconds=w.drive_seconds-run;w.cell=w.cell-run*8
        if w.cell<.01 then w.drive_seconds=0 end
    end
    if w.contract>0 then
        local term=math.min(dt,w.contract,s.life.charge/12)
        s.life.charge=s.life.charge-term*12;w.contract=w.contract-term
        if term<dt or s.life.charge<.1 then w.contract=0 end
        if w.term=="water" then w.hourglass=w.hourglass+term end
    end
    if w.pump and w.cell>0 and w.linkage then w.hourglass=w.hourglass+dt end
    while w.hourglass>=60 do
        w.hourglass=w.hourglass-60
        local cost=CraftCatalog.lift.stroke_kg*9.81*CraftCatalog.lift.height_m/CraftCatalog.lift.efficiency
        if w.contract>0 and w.term=="water" then stroke(s)
        elseif w.pump and w.cell>=cost then w.cell=w.cell-stroke(s)*cost/CraftCatalog.lift.stroke_kg
        else w.pump=false end
    end
    w.well=math.min(3,w.well+dt/43200)
end

local function record(s,id) Practice.note(s,id);return id end
function Workshop.act(s,action,value)
    local w,b=s.works,s.life
    local plant=w.beds[w.bed]
    if action=="bed_pick" then w.bed=3-w.bed;return "bed_picked",0
    elseif action=="plant" then
        if plant.seeded or not Lab.material(s,"emberseed") then return "not_ready",0 end
        plant.seeded=true;return "planted",180
    elseif action=="irrigate" then
        if not Practice.take(s.stock,"water",CraftCatalog.emberseed.water_kg) then return "empty",0 end
        plant.moisture=math.min(.5,plant.moisture+CraftCatalog.emberseed.water_kg);return "watered",40
    elseif action=="shade" then w.shade=not w.shade;return "shade_set",4
    elseif action=="reap" then
        if plant.growth<CraftCatalog.emberseed.threshold then return "immature",0 end
        local high=plant.stress<3600
        local key=high and "emberseed_fine" or "emberseed"
        Lab.receive(s,key,2,"garden");w.specimen=w.specimen+1;w.age=0;w.beds[w.bed]=bed()
        return record(s,high and "fine_crop" or "common_crop"),120
    elseif action=="press" then
        if w.specimen<1 then return "no_specimen",0 end
        local law=Workshop.law(s,"preserve")
        if value~=law.art or w.glyph~=law.sign then return "no_impression",25 end
        if w.age>=86400 then return "spoiled",0 end
        if not Practice.take(s.life,"charge",1200) then return "no_charge",0 end
        w.sealed=law.duration_s;s.discoveries.preserve=true
        return record(s,"sealed"),law.onset_s
    elseif action=="substrate" then w.substrate=value;return "prepared",10
    elseif action=="glyph" then w.glyph=value;return "scribed",45
    elseif action=="assemble" then
        local law=Workshop.law(s,value)
        if not law or w.glyph~=law.sign then return "no_impression",25 end
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        w.part=value;w.mounted=w.substrate;w.wear=CraftCatalog.substrates[w.mounted].cycles;w.linkage=true
        local overflow=math.max(0,w.cell-CraftCatalog.substrates[w.mounted].charge)
        w.cell=w.cell-overflow;b.charge=b.charge+overflow
        s.discoveries[value]=true;return record(s,"fitted"),180
    elseif action=="cell" then
        local q=math.min(b.charge,CraftCatalog.substrates[w.mounted or w.substrate].charge-w.cell)
        if q<=0 then return "no_charge",0 end
        b.charge=b.charge-q;w.cell=w.cell+q;return "cell_charged",30
    elseif action=="wheel" then
        if not w.linkage then return "unlinked",0 end
        if stroke(s)==0 then return "locked",0 end
        return "water_lifted",12
    elseif action=="hand_bellows" then
        if not w.linkage then return "unlinked",0 end
        w.stroke_seconds=90;return "bellows_working",10
    elseif action=="drive" then
        if not w.linkage or w.wear<=0 or w.part~="drive" then return "unlinked",0 end
        if w.cell<8 then return "no_charge",0 end
        w.wear=w.wear-1;w.drive_seconds=900;return "bellows_working",1
    elseif action=="pump" then
        if w.part~="lift" or not w.linkage then return "unlinked",0 end
        w.pump=not w.pump;return "pump_set",2
    elseif action=="linkage" then w.linkage=not w.linkage;return "link_set",15
    elseif action=="repair" then
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        w.wear=CraftCatalog.substrates[w.mounted or w.substrate].cycles;w.linkage=true;return "repaired",180
    elseif action=="shutters" then
        b.shutters=not b.shutters;return b.shutters and "shutters_closed" or "shutters_open",18
    elseif action=="heat_source" then
        if not s.discoveries.circle then return "need_heat_law",0 end
        w.heat_source=w.heat_source=="wood" and "anchor" or "wood";w.delay=0
        return "source_changed",12
    elseif action=="prime_clock" then
        if s.outside or not s.discoveries.circle then return "need_heat_law",0 end
        if w.primed>=2 then return "clock_full",0 end
        local failure=Practice.inspect_circle(s)
        if failure then return failure,20 end
        if not Practice.take(s.stock,"chalk",1) then return "empty",0 end
        w.primed=w.primed+1;return "clock_primed",75
    elseif action=="thermostat" then
        if not s.tools.anchor then return "need_anchor",0 end
        w.autoheat=not w.autoheat
        if not w.autoheat then w.delay=0;b.bypass=false end
        return "thermostat_set",12
    elseif action=="cutoff" then w.cutoff=w.cutoff==16 and 8 or w.cutoff+4;return "cutoff_set",8
    elseif action=="read_name" then w.address=true;return record(s,"name_copied"),120
    elseif action=="address" then w.name=value;return "address_set",0
    elseif action=="boundary" then
        if w.boundary~=value then w.contract=0;w.invited=false end
        w.boundary=value;return "boundary_set",25
    elseif action=="term" then
        if w.term~=value then w.contract=0;w.invited=false end
        w.term=value;return "terms_set",0
    elseif action=="invite" then
        local law=Workshop.law(s,"invite")
        if not w.address or w.name~=s.world.spirit then return "no_answer",45 end
        if w.boundary~=law.sign then return "open_boundary",30 end
        if w.contract>0 then return "pact_exists",0 end
        if b.charge<720 or not Practice.take(s.stock,"grain",1) then return "no_offering",0 end
        w.invited=true;return "answered",60
    elseif action=="agree" then
        if not w.invited then return "no_answer",0 end
        w.invited=false;w.contract=3600;w.attendance=true;s.discoveries.summon=true
        return record(s,"pact_signed"),30
    elseif action=="dismiss" then w.invited=false;w.contract=0;return "dismissed",3
    elseif action=="dress" then
        local msg,seconds=Life.dress(b,s.stock)
        if seconds>0 then Practice.note(s,msg,b.wound or "strain") end
        return msg,seconds
    elseif action=="lift_pot" then
        if Life.temperature(b.pot)>60 then Life.injure(b,"scald",172800);return record(s,"wrist"),60 end
        return "pot_safe",8
    end
    return "not_ready",0
end
