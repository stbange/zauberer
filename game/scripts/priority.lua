-- MIT. The glassmakers keep the first independently reproduced heat measurement.
Priority = {}

function Priority.install(s)
    if s.priority then return end
    local crews={}
    for _,r in ipairs(s.opponents) do crews[r.id]={shots={}} end
    s.priority={shots={},crews=crews,serial=0,rinse_kg=0,rinse_j=0,opened=s.life.seconds}
end

local function reading(grams,initial,final)
    return {grams=grams,initial=initial,final=final,joules=grams/1000*4180*(final-initial)}
end

local function valid(s,measurement)
    if not measurement then return false end
    local law=s.world.laws[1]
    return math.abs(measurement.joules-law.watts*law.duration_s)<=2
end

local function complete(s,shots)
    return valid(s,shots.small) and valid(s,shots.large)
end

local function stamp(s,claimant,when)
    local p=s.priority
    if not p.first_at or when<p.first_at or (when==p.first_at and claimant<p.first) then
        p.first,p.first_at=claimant,when
    end
end

function Priority.rival(s,r,phase,when)
    local p=s.priority
    local crew=p.crews[r.id]
    if when<=p.opened or crew.filed then return end
    if phase==3 and complete(s,crew.shots) then
        crew.filed=when
        stamp(s,r.id,when)
    elseif (phase==1 or phase==2) and r.supplies>0 then
        local small=not crew.shots.small
        if not small and crew.shots.large then return end
        -- The ordinary fieldwork step already debits one supply on phase two.
        if phase==1 then r.supplies=r.supplies-1 end
        local grams=small and 100 or 250
        local vessel=Life.water(grams/1000,4)
        local law=s.world.laws[1]
        Life.heat(vessel,law.watts*law.duration_s)
        crew.shots[small and "small" or "large"]=reading(grams,4,Life.temperature(vessel))
    end
end

function Priority.advance(s)
    local p=s.priority
    if p.due and s.life.seconds>=p.due then
        p.filed=p.due;p.due=nil
        stamp(s,0,p.filed)
    end
    if p.first and p.first>0 and not p.collected then
        p.crews[p.first].binder=1;p.collected=true
    end
end

function Priority.observe(s,pulse,elapsed)
    local p=s.priority
    local sample=p.sample
    if not sample or pulse.serial~=sample.serial then return end
    local measurement=reading(sample.grams,sample.initial,Life.temperature(s.kettle))
    local key=sample.grams==100 and "small" or "large"
    p.shots[key]=measurement
    local note=Practice.note(s,"calorimeter_observed",key)
    note.tag="trial";note.origin="calorimeter";note.grams=sample.grams
    note.initial=measurement.initial;note.final=measurement.final;note.joules=measurement.joules
    note.seconds=math.floor(s.life.seconds+elapsed)
    p.sample=nil
end

function Priority.act(s,id,grams)
    local p=s.priority
    if id=="calorimeter_fill" then
        if s.outside or (grams~=100 and grams~=250) then return "not_ready",0 end
        if not Practice.take(s.stock,"water",grams/1000) then return "empty",0 end
        p.rinse_kg=p.rinse_kg+s.kettle.mass;p.rinse_j=p.rinse_j+s.kettle.energy
        s.kettle=Life.water(grams/1000,4)
        p.serial=p.serial+1;p.sample={serial=p.serial,grams=grams,initial=Life.temperature(s.kettle)}
        return "calorimeter_filled",25
    elseif id=="priority_file" or id=="priority_collect" then
        if not s.outside or s.field.kind~="valley" then return "not_ready",0 end
        if id=="priority_collect" then
            if p.first~=0 or p.collected then return "priority_no_prize",0 end
            p.collected=true;s.stock.binder=s.stock.binder+1
            return "priority_paid",15
        end
        if p.filed or p.due then return "priority_already",0 end
        if not complete(s,p.shots) then return "priority_more",0 end
        p.due=s.life.seconds+90
        return "priority_received",90
    end
end

function Priority.attach(m,ui,t,fmt,action)
    local function entry(v) return fmt("priority.measurement",v.grams,v.initial,v.final,v.joules) end
    local function sheets(s)
        local lines={t("priority.circular"),fmt("priority.rinse",s.priority.rinse_kg*1000)}
        for _,key in ipairs({"small","large"}) do
            local v=s.priority.shots[key]
            if v then lines[#lines+1]=entry(v) end
        end
        return lines
    end
    function m.calorimeter()
        local s=ui.run
        local lines=sheets(s)
        lines[#lines+1]=fmt("priority.current",s.kettle.mass*1000,Life.temperature(s.kettle),s.stock.water*1000)
        return t("loc.calorimeter"),table.concat(lines,"\n"),{
            action("calorimeter_fill","do.sample_small",100),action("calorimeter_fill","do.sample_large",250)}
    end
    function m.priority_board()
        local s,p=ui.run,ui.run.priority
        local lines=sheets(s)
        lines[#lines+1]=Priority.headline(s,t,fmt)
        if p.collected then lines[#lines+1]=t("priority.receipt") end
        for _,r in ipairs(s.opponents) do
            local crew=p.crews[r.id]
            local count=(crew.shots.small and 1 or 0)+(crew.shots.large and 1 or 0)
            lines[#lines+1]=fmt("priority.crew",t("rival."..r.id),count,t("vow."..r.goal..".name"))
        end
        return t("loc.priority_board"),table.concat(lines,"\n"),{action("priority_file"),action("priority_collect")}
    end
end

function Priority.headline(s,t,fmt)
    local p=s.priority
    if not p.first_at then return t("priority.open") end
    return fmt("priority.sealed",p.first==0 and t("priority.player") or t("rival."..p.first),
        p.first_at/3600)
end
