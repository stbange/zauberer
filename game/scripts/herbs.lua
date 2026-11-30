-- Winter cultivation, individual specimen drawers and the workshop's two test capacitors.
Herbs={}
local plots=CraftCatalog.herbs
local drawers=8
local capacitance=.004
local bare_resistance=120000
local retained_ratio=.08

local function bed(shade)
    return {seeded=false,shaded=shade or false,moisture=0,growth=0,stress=0,wet_h=0,frost_h=0,light_h=0}
end

function Herbs.install(s)
    local w=s.works
    w.beds=w.beds or {bed(),bed()};w.bed=w.bed or 1
    for _,p in ipairs(w.beds) do
        if p.shaded==nil then p.shaded=w.shade or false end
        if p.seeded and not p.species then
            p.species="emberseed";p.origin="legacy";p.growth=p.growth*plots.emberseed.threshold/14
            p.wet_h=plots.emberseed.establish_h
        end
        p.wet_h=p.wet_h or 0;p.frost_h=p.frost_h or 0;p.light_h=p.light_h or 0
    end
    w.samples=w.samples or {};w.drawer=w.drawer or 1
    if (w.specimen or 0)>0 then
        w.samples[1]={species="emberseed",grade="common",origin="legacy",count=w.specimen,
            age=w.age or 0,sealed=w.sealed or 0,born=s.life.seconds}
    end
    w.shade,w.specimen,w.age,w.sealed=nil,nil,nil,nil
    w.plates=w.plates or {{v=0},{v=0}};w.plate=w.plate or 1
end

function Herbs.origin(id,t)
    return t(id:find(".",1,true) and id or "lot."..id)
end

function Herbs.sample(s) return s.works.samples[s.works.drawer] end

function Herbs.store(s,species,grade,origin,count)
    local w=s.works
    if #w.samples>=drawers then return false end
    local sample={species=species,grade=grade,origin=origin,count=count,born=s.life.seconds,age=0,sealed=0}
    w.samples[#w.samples+1]=sample;w.drawer=#w.samples
    return sample
end

function Herbs.vitality(sample)
    return 2^(-sample.age/(plots[sample.species].half_h*3600))
end

local function moisture_ageing(sample)
    return sample.water_g and (.20+.80*sample.water_g/plots[sample.species].moisture_g) or 1
end

function Herbs.drying_air(s)
    local temperature=TowerHouse.temperature(s,GreatTower.herbarium)
    local rack=s.works.drying
    local airflow=rack and rack.vent and 3.7 or .62
    return temperature,airflow*2^((temperature-12)/15)
end

local function dry(s,sample,dt)
    local temperature,rate=Herbs.drying_air(s)
    local limit=sample.dry_g*retained_ratio
    local falling=math.min(dt,(sample.water_g-limit)*3600/rate)
    local initial=moisture_ageing(sample)
    sample.water_g=math.max(limit,sample.water_g-rate*dt/3600)
    local final=moisture_ageing(sample)
    sample.age=sample.age+2^((temperature-15)/10)*(falling*(initial+final)/2+(dt-falling)*final)
end

local function consume(w)
    local sample=w.samples[w.drawer]
    sample.count=sample.count-1
    if sample.count==0 then
        table.remove(w.samples,w.drawer);w.drawer=math.max(1,math.min(#w.samples,w.drawer))
    end
end

local function season(s,p,sky,dt)
    local species=plots[p.species]
    local sun=math.max(0,math.sin(math.rad(sky.altitude)))
    local light=sun*(p.shaded and .22 or 1)*(s.life.shutters and .09 or 1)
    local root=s.life.room+(s.life.outdoor-s.life.room)*(s.life.shutters and .02 or .14)
    local hours=dt/3600
    p.root_c=root;p.light_h=p.light_h+light*hours
    if root<species.frost_c then p.frost_h=p.frost_h+hours end
    if p.moisture>.012 and root>species.base_c then
        local warm=math.min(species.cap_c,root)-species.base_c
        p.wet_h=p.wet_h+hours
        local useful=light
        if p.species=="silverfrond" then
            useful=math.min(.45,light*2)
            if light>.53 or root>23 then p.stress=p.stress+dt end
        end
        p.growth=p.growth+hours*warm*useful
    elseif p.moisture<=.012 then p.stress=p.stress+dt end
    p.moisture=math.max(0,p.moisture-dt*(.50+math.max(0,root)*.035+sun*(p.shaded and .22 or 1))/200000)
end

function Herbs.resistance(p) return (p.remaining or 0)>0 and p.ohms or bare_resistance end

local function discharge(p,dt)
    local protection=math.min(p.remaining or 0,dt)
    if protection>0 then
        p.v=p.v*math.exp(-protection/(p.ohms*capacitance));p.remaining=p.remaining-protection
    end
    local bare=dt-protection
    if bare>0 and p.v>0 then p.v=p.v*math.exp(-bare/(bare_resistance*capacitance)) end
end

function Herbs.elapse(s,dt)
    local w=s.works
    local sun
    for _,p in ipairs(w.beds) do
        if p.seeded then sun=sun or Sky.read(s.world,s.life.seconds-dt/2);season(s,p,sun,dt) end
    end
    if #w.samples>0 then
        local ageing=2^((math.max(-5,math.min(35,s.life.room))-15)/10)
        for _,sample in ipairs(w.samples) do
            local protected=math.min(sample.sealed,dt)
            sample.age=sample.age+(dt-protected)*ageing*moisture_ageing(sample);sample.sealed=sample.sealed-protected
        end
    end
    if w.drying and w.drying.sample then dry(s,w.drying.sample,dt) end
    local test=w.plate_test
    local first=test and math.min(dt,test.left) or dt
    for _,p in ipairs(w.plates) do discharge(p,first) end
    if test then
        test.left=test.left-first
        if test.left<.0001 then
            local entry=Practice.note(s,"plate_reading")
            entry.a=w.plates[1].v;entry.b=w.plates[2].v
            entry.a_grade=test.grade[1];entry.b_grade=test.grade[2]
            entry.a_live=test.quality[1];entry.b_live=test.quality[2]
            entry.a_ohm=-300/(capacitance*math.log(entry.a/5));entry.b_ohm=-300/(capacitance*math.log(entry.b/5))
            w.plate_test=nil;w.plate_reading=entry
        end
        if first<dt then for _,p in ipairs(w.plates) do discharge(p,dt-first) end end
    end
end

local function sow(s,species)
    local p=s.works.beds[s.works.bed]
    if not plots[species] or p.seeded then return "not_ready",0 end
    local origin=Lab.material(s,species)
    if not origin then return "empty",0 end
    p.species=species;p.origin=origin;p.seeded=true
    return "planted",180
end

local function harvest(s,p)
    local w=s.works;local species=plots[p.species]
    if not p.seeded or p.wet_h<species.establish_h or p.growth<species.threshold then return "immature",0 end
    local fine=p.stress<3600 and p.frost_h<.5
    local grade=fine and "fine" or "common"
    if not Herbs.store(s,p.species,grade,"garden",2) then return "drawers_full",0 end
    if p.species=="emberseed" then Lab.receive(s,fine and "emberseed_fine" or "emberseed",2,"garden")
    else Lab.receive(s,"silverfrond",1,"garden") end
    local result=p.species=="emberseed" and (fine and "fine_crop" or "common_crop") or "frond_crop"
    local note=Practice.note(s,result,p.species)
    note.grade=grade;note.origin=p.origin;note.degree=p.growth;note.dry=p.stress/3600;note.frost=p.frost_h
    w.beds[w.bed]=bed(p.shaded)
    return result,120
end

local function coat(s,sample)
    local w=s.works;local law=Workshop.law(s,"seal_cell")
    if not sample or sample.species~="silverfrond" then return "need_frond",0 end
    if w.glyph~=law.sign then return "no_impression",25 end
    if not Practice.take(s.life,"charge",1200) then return "no_charge",0 end
    local p=w.plates[w.plate]
    p.quality=Herbs.vitality(sample);p.grade=sample.grade;p.origin=sample.origin;p.born=sample.born
    p.ohms=bare_resistance+880000*p.quality*(p.grade=="fine" and 1 or .52)
    p.remaining=law.duration_s;p.v=0;consume(w)
    s.discoveries.seal_cell=true
    local note=Practice.note(s,"plate_coated",p.origin)
    note.grade=p.grade;note.quality=p.quality;note.plate=w.plate
    return "plate_coated",law.onset_s
end

local function drying(s,id,sample)
    if not GreatTower.at_station(s,"drying") then return "drying_reach",0 end
    local w=s.works
    local rack=w.drying or {vent=false}
    if id=="drying_vent" then
        rack.vent=not rack.vent;w.drying=rack
        return rack.vent and "drying_open" or "drying_closed",4
    elseif id=="drying_load" then
        if rack.sample then return "drying_occupied",0 end
        if not sample then return "no_specimen",0 end
        if sample.sealed>0 then return "drying_sealed",0 end
        local mass=plots[sample.species]
        rack.sample={species=sample.species,grade=sample.grade,origin=sample.origin,born=sample.born,
            count=1,age=sample.age,sealed=0,dry_g=sample.dry_g or mass.dry_g,water_g=sample.water_g or mass.moisture_g}
        w.drying=rack
        consume(w)
        return "drying_loaded",12
    end
    local piece=rack.sample
    if not piece then return "drying_empty",0 end
    if id=="drying_collect" then
        if #w.samples>=drawers then return "drawers_full",0 end
        w.samples[#w.samples+1]=piece
        w.drawer=#w.samples;rack.sample=nil
        return "drying_collected",12
    elseif id=="drying_weigh" then
        local note=Practice.note(s,"drying_weighed",piece.species)
        note.tag,note.origin="observation","drying"
        note.passages={{"drying.measurement","herb."..piece.species,piece.dry_g+piece.water_g,piece.water_g}}
        return "drying_weighed",12
    end
    return "drying_waited",1800
end

local rack_actions={drying_vent=true,drying_load=true,drying_collect=true,drying_weigh=true,drying_wait=true}

function Herbs.act(s,id,value)
    local w=s.works;local p=w.beds[w.bed];local sample=Herbs.sample(s)
    if rack_actions[id] then return drying(s,id,sample) end
    if id=="bed_pick" then w.bed=3-w.bed;return "bed_picked",0
    elseif id=="plant" then return sow(s,value or "emberseed")
    elseif id=="irrigate" then
        local amount=math.min(.5-p.moisture,plots[p.species or "emberseed"].water_kg)
        if amount<.0001 then return "soil_full",0 end
        if not Practice.take(s.stock,"water",amount) then return "empty",0 end
        p.moisture=p.moisture+amount;return "watered",40
    elseif id=="shade" then p.shaded=not p.shaded;return "shade_set",4
    elseif id=="tend_hour" then return "bed_observed",3600
    elseif id=="reap" then return harvest(s,p)
    elseif id=="drawer" then
        if #w.samples<1 then return "no_specimen",0 end
        w.drawer=w.drawer%#w.samples+1;return "drawer_selected",0
    elseif id=="split_sample" then
        if not sample or sample.count<2 then return "one_sample",0 end
        local piece=Herbs.store(s,sample.species,sample.grade,sample.origin,1)
        if not piece then return "drawers_full",0 end
        piece.age,piece.sealed,piece.born=sample.age,sample.sealed,sample.born;sample.count=sample.count-1
        return "divided",25
    elseif id=="compost" then
        if not sample then return "no_specimen",0 end
        consume(w);return "composted",15
    elseif id=="press" then
        if not sample then return "no_specimen",0 end
        local law=Workshop.law(s,"preserve")
        if value~=law.art or w.glyph~=law.sign then return "no_impression",25 end
        if Herbs.vitality(sample)<=.25 then return "spoiled",0 end
        if not Practice.take(s.life,"charge",1200) then return "no_charge",0 end
        sample.sealed=law.duration_s;s.discoveries.preserve=true
        local note=Practice.note(s,"sealed",sample.species);note.grade=sample.grade;note.origin=sample.origin
        return "sealed",law.onset_s
    elseif id=="divide_rhizome" then
        if not s.outside or s.field.kind~="valley" then return "not_ready",0 end
        local day=math.floor((s.life.seconds+7*3600)/86400)
        if w.frond_day==day then return "cut_patch",0 end
        if not Herbs.store(s,"silverfrond","fine","bank",2) then return "drawers_full",0 end
        w.frond_day=day;Lab.receive(s,"silverfrond",2,"bank")
        return "found_frond",240
    elseif id=="plate_pick" then w.plate=3-w.plate;return "plate_selected",0
    elseif id=="coat_plate" then return coat(s,sample)
    elseif id=="test_plates" then
        local needed=0
        for _,plate in ipairs(w.plates) do needed=needed+.5*capacitance*(25-plate.v^2) end
        if not Practice.take(s.life,"charge",needed) then return "no_charge",0 end
        local test={left=300,grade={},quality={}}
        for i,plate in ipairs(w.plates) do
            plate.v=5;local active=(plate.remaining or 0)>0
            test.grade[i]=active and plate.grade or "bare";test.quality[i]=active and plate.quality or 0
        end
        w.plate_test=test
        return "plate_reading",300
    end
end
