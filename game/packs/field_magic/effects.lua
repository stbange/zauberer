-- SPDX-License-Identifier: MIT
-- Effects change the same saved people, supplies, instruments and clock used by ordinary actions.
FieldMagic = {entries={}, ordered={}, schools={}}
local magic,E=FieldMagic,FieldMagicExpansion
local clamp=function(value,lo,hi) return math.min(hi,math.max(lo,value)) end

for _,school in ipairs(FieldMagicCatalogue) do
    magic.schools[school.id]=school
    for _,row in ipairs(school.effects) do
        local id,channel,magnitude,duration,reach,extent,serial=unpack(row)
        local entry={id=id,school=school.id,op=school.op,channel=channel,magnitude=magnitude,
            duration_s=duration,reach_mm=reach*1000,extent=extent,serial=serial}
        assert(not magic.entries[id],"Duplicate field effect "..id)
        magic.ordered[#magic.ordered+1]=entry;magic.entries[id]=entry
    end
end

magic.expanded={}
magic.expanded_first={}
local reviewed={}
for _,entry in ipairs(magic.ordered) do
    if not E.retired[entry.id] then
        local add=entry
        if E.revisions[entry.id] then
            add={}
            for k,v in pairs(entry) do add[k]=v end
            add.review=true
            if entry.id=="frost_across_the_ford" then
                magic.first_frost={}
                for k,v in pairs(add) do magic.first_frost[k]=v end
                add.channel,add.magnitude="ford_ice",2900000 -- kJ extracted
            end
        end
        reviewed[add.id]=add
        magic.expanded[#magic.expanded+1]=add
        magic.expanded_first[#magic.expanded_first+1]=entry.id=="frost_across_the_ford" and magic.first_frost or add
    end
end
for i,row in ipairs(E.definitions) do
    local id,school,art,onset,duration,reach,magnitude,station=unpack(row)
    local entry={id=id,school=school,op="experiment",channel=id,art=art,onset_s=onset,
        duration_s=duration,reach_mm=1000*reach,magnitude=magnitude,extent=0,station=station,serial=300+i}
    assert(not magic.entries[id] and magic.schools[school])
    reviewed[id]=entry
    magic.expanded[#magic.expanded+1]=entry
    magic.expanded_first[#magic.expanded_first+1]=entry
end

function magic.entry(s,id)
    if E.enabled(s) then
        if id=="frost_across_the_ford" and not E.revised_country(s) then return magic.first_frost end
        return reviewed[id]
    end
    return magic.entries[id]
end

function magic.catalogue(s)
    if not E.enabled(s) then return magic.ordered end
    return E.revised_country(s) and magic.expanded or magic.expanded_first
end

function magic.state(s) return s and s.packs and s.packs.field_magic end
function magic.start() return {learned={}, active={}, people={}, catchments={}, incidents=0, health=100, serial=0} end

function magic.place(s)
    if s.stair then return "stair" end
    local f=s.field
    if f.kind~="valley" then return f.kind.."_"..f.axis.."_"..f.level end
    if Overland.active(s) then return "land/"..s.land.cx.."/"..s.land.cz end
    if GreatTower.inside(s) and s.tower.floor~=GreatTower.kitchen then
        return "tower_"..s.tower.floor..(s.tower.flight and "_stair" or "")
    end
    return s.outside and "parish" or "tower"
end

function magic.active(s,channel)
    local p=magic.state(s)
    local record=p and p.active[channel]
    if record and record.until_s>s.life.seconds then return record end
end

function magic.value(s,channel)
    local record=magic.active(s,channel)
    return record and record.value or 0
end

function magic.set(s,channel,value,seconds)
    local record={value=value,until_s=s.life.seconds+seconds}
    magic.state(s).active[channel]=record
    return record
end

function magic.weather(s,channel) return magic.value(s,"weather/"..magic.place(s).."/"..channel) end

function magic.rain_address(s)
    if E.enabled(s) then
        if Overland.active(s) then
            local parish=Overland.site(s.world,"parish")
            local x,z=Overland.position(s)
            if (x-parish.x)^2+(z-parish.z)^2<120^2 then return "parish" end
        elseif GreatTower.inside(s) and not s.tower.flight then
            if s.tower.floor==2 then return "tower" end
            if s.tower.floor==#GreatTower.floors then return "roof" end
        end
    end
    return magic.place(s)
end

function magic.reservoir(s,site)
    if site=="tower" then return s.works.well end
    if site=="roof" then return s.tower.roof_water or 0 end
    return magic.state(s).catchments[site] or 0
end

function magic.set_reservoir(s,site,kg)
    if site=="tower" then s.works.well=kg
    elseif site=="roof" then s.tower.roof_water=kg
    else magic.state(s).catchments[site]=kg>0 and kg or nil end
end

function magic.catchment(s) return magic.reservoir(s,magic.rain_address(s)) end

function magic.collect(s)
    local site=magic.rain_address(s)
    local collected=magic.reservoir(s,site)
    if collected<.02 or site=="tower" then return "field_dry_catchment",0 end
    s.stock.water=s.stock.water+collected
    magic.set_reservoir(s,site,0)
    return "field_collected",12
end

function magic.height(s)
    local p=magic.state(s)
    return p and p.motion and p.motion.height or magic.value(s,"altitude")
end
function magic.flying(s) return magic.value(s,"flight")>0 end
function magic.crosses_water(s) return magic.height(s)>0 or magic.value(s,"span")>0 end
function magic.speed(s) return 1+(magic.value(s,"pace")+10*(magic.value(s,"grip"))-magic.weather(s,"wind")*.28)/100 end
function magic.warmth(s) return magic.value(s,"warmth")/10+2*magic.value(s,"ward/cold")+magic.weather(s,"air") end

function magic.load(s,kg)
    local p=magic.state(s)
    return math.max(0,kg-magic.value(s,"load")*.25)+(p and p.servant and p.servant.profile=="carpet" and .45 or 0)
end

function magic.protect(s,channel)
    for _,ward in ipairs({"ward/"..channel,"ward/all"}) do
        local record=magic.active(s,ward)
        if record and record.value>0 and (not record.bridge or record.bridge==magic.place(s)) then
            record.value=record.value-1
            if record.value==0 then magic.state(s).active[ward]=nil end
            Practice.note(s,"field_ward_used",channel)
            return true
        end
    end
    return false
end

local function distance(x,z,xx,zz) return math.sqrt((x-xx)^2+(z-zz)^2) end

function magic.habitat(s)
    if s.stair or not s.outside then return end
    if s.field.kind=="valley" then
        local bank=Overland.active(s) and Overland.poi(s,"specimen") or TowerArt.landmarks.specimen
        if bank then return bank.x-2.8,bank.z-.6 end
    elseif s.field.kind=="road" and RealmArt.points and RealmArt.points.record then
        local record=RealmArt.points.record
        return record.x>150 and 148 or 152,record.z-3
    end
end

function magic.actors(s)
    local list={}
    local clerk=Civilization.clerk(s)
    if clerk then list[#list+1]=clerk end
    if s.outside and not s.stair and s.field.kind=="valley" then
        local keeper=Overland.active(s) and Overland.poi(s,"custodian") or TowerArt.landmarks.custodian
        if keeper then list[#list+1]={id="keeper",x=keeper.x,y=keeper.y+1,z=keeper.z,person=true} end
        local p=s.world.copyhouse
        if Overland.active(s) then
            local copyist=Overland.poi(s,"scriptorium")
            local x,z=Civilization.rival_pose(s)
            x,z=x or copyist.x,z or copyist.z
            list[#list+1]={id="copyist",x=x,z=z,y=Practice.floor_height(s,x,z)+.95,person=true}
        elseif p and s.scriptorium then
            local x,z=Scriptorium.departure(s)
            local home=Scriptorium.resident(s)
            if x or home then list[#list+1]={id="copyist",x=x or p.x+1.03,y=-7,z=z or p.z-1.03,person=true} end
        end
    end
    if RealmArt.people then
        local people=RealmArt.people(s)
        for kin=1,4 do
            local person=people[kin]
            if person then list[#list+1]={id="traveller_"..kin,x=person.x,y=person.y+.95,z=person.z,person=true} end
        end
    end
    local x,z=magic.habitat(s)
    if x then list[#list+1]={id="fox",x=x,y=Practice.floor_height(s,x,z)+.45,z=z} end
    return list
end

function magic.along(s,x,z,standing)
    -- Use the same collision geometry as the mage, starting at the standing position.
    local dx,dz=x-s.x,z-s.z
    local n=math.max(1,math.ceil(math.sqrt(dx*dx+dz*dz)/.20))
    local a=Stride.position(s)
    for i=1,n do
        local step=i/n
        local px,pz=s.x+dx*step,s.z+dz*step
        local free,next_angle
        if not standing and GreatTower.inside(s) then
            free,next_angle=GreatTower.clear(s,px,pz,a,.04,s.z)
        elseif not standing and Overland.active(s) then
            free=Overland.clear(s,px,pz,.04,true)
        elseif not standing and s.outside and not s.stair and s.field.kind=="valley" then
            free=TowerArt.walkable(px,pz,true,.04,true)
        else free,next_angle=Stride.clear(s,px,pz,a) end
        if not free then return false,px,pz end
        a=next_angle
    end
    return true,x,z
end

function magic.look(s,law)
    local vector=math.rad(s.yaw)
    local facing_x,facing_z=-math.sin(vector),-math.cos(vector)
    local reach=law.reach_mm/1000
    local best,best_distance,best_score,seen=nil,reach,-math.huge
    for _,actor in ipairs(magic.actors(s)) do
        if law.op~="social" or actor.person then
            local d=distance(s.x,s.z,actor.x,actor.z)
            local score=((actor.x-s.x)*facing_x+(actor.z-s.z)*facing_z)/math.max(.1,d)-d*.022
            local visible,real=Practice.target(s,{x=actor.x,y=actor.y,z=actor.z,radius=.27,held=true})
            if visible and real<=reach and score>best_score and magic.along(s,actor.x,actor.z) then
                best,best_distance,best_score=actor,real,score
            end
            if visible then seen=seen or actor end
        end
    end
    if best then return best,best_distance,true end
    if law.op=="social" then return seen,best_distance,false end
    local _,x,z=magic.along(s,s.x+facing_x*reach,s.z+facing_z*reach)
    return {id="ground",x=x,y=Practice.floor_height(s,x,z)+.15,z=z},distance(s.x,s.z,x,z),true
end

function magic.person(s,id)
    local p=magic.state(s)
    return p and p.people[id] or {health=100,alarm=0,trust=0,courtesy=0}
end

local function save_person(s,id)
    local person=magic.person(s,id)
    magic.state(s).people[id]=person
    return person
end

function magic.moved(s,metres)
    local p=magic.state(s)
    if not p or metres<=0 or magic.height(s)>0 then return end
    p.heard=s.life.seconds
    if s.outside then p.tracks=s.life.seconds;p.tracks_place=magic.place(s) end
end

function magic.detection(s,channel,metres)
    local suppression=math.max(magic.value(s,"veil/"..channel),magic.value(s,"veil/presence"))
    local cap=({sight=18,sound=6,tracks=10})[channel]
    if channel=="sight" then cap=cap*(1-clamp(magic.weather(s,"fog"),-50,100)/160) end
    return metres<=cap*(1-suppression/100) and suppression<100
end

local function damage(s,actor,amount,medium)
    local p=magic.state(s);local state=save_person(s,actor.id)
    local weak=(actor.id=="fox" and (medium=="force" or medium=="spark")) and 1.2 or 1
    local lost=math.min(state.health,math.floor(amount*weak+.5))
    state.health=state.health-lost;state.medium=medium
    if lost>0 and actor.person then
        state.alarm=math.min(100,state.alarm+lost+15)
        if state.health==0 then state.recover=s.life.seconds+10800 end
        local seen=magic.detection(s,"sight",distance(s.x,s.z,actor.x,actor.z))
        if seen or magic.detection(s,"sound",3) then
            state.trust=math.max(-100,state.trust-lost);p.incidents=p.incidents+1
        end
        if actor.office then Civilization.ward_harm(s,actor,lost,seen) end
        for _,witness in ipairs(magic.actors(s)) do
            if witness.person and witness.id~=actor.id and magic.detection(s,"sight",distance(s.x,s.z,witness.x,witness.z))
                and magic.along(s,witness.x,witness.z) then
                local memory=save_person(s,witness.id);memory.trust=math.max(-100,memory.trust-10)
            end
        end
    elseif lost>0 then state.awake=state.health>0 end
    return lost
end

local function strike(s,law,aim)
    local p=magic.state(s)
    p.heard=s.life.seconds
    local magnitude=law.magnitude
    local lost,count=0,0
    if aim.id~="ground" then lost=damage(s,aim,magnitude,law.channel);count=1 end
    if law.extent~=0 then
        local radius=math.abs(law.extent)
        for _,actor in ipairs(magic.actors(s)) do
            if actor.id~=aim.id and distance(actor.x,actor.z,aim.x,aim.z)<=radius and magic.along(s,actor.x,actor.z) then
                lost=lost+damage(s,actor,math.floor(magnitude*.55),law.channel);count=count+1
                if law.extent<0 then break end
            end
        end
    end
    magic.impact={owner=s,place=magic.place(s),x=aim.x,y=aim.y,z=aim.z,from_x=s.x,from_z=s.z,
        from_y=Practice.floor_height(s,s.x,s.z)+magic.height(s)+1.30,medium=law.channel,extent=law.extent}
    if aim.id=="ground" and law.channel=="frost" then magic.set(s,"frost/"..magic.place(s),magnitude,60) end
    if aim.id=="ground" and law.channel=="heat" then magic.set(s,"ember/"..magic.place(s),magnitude,60) end
    return lost,"integrity",count
end

local function bless(s,law)
    magic.set(s,"ward/"..law.channel,law.magnitude,law.duration_s)
    return law.magnitude,"charges"
end

local function vital(s,law)
    local key,m=law.channel,law.magnitude
    local b,p=s.life,magic.state(s)
    if key=="drink" then Life.drink(b,m/1000);return b.hydration*100,"percent" end
    if key=="food" then Life.ration(b,m/1000);return b.nutrition*100,"percent" end
    if key=="exposure" then b.exposure=math.max(0,b.exposure-m/100);return b.exposure*100,"percent" end
    if key=="warmth" then magic.set(s,"warmth",m,law.duration_s);return m/10,"degrees" end
    if key=="support" then b.support=math.max(b.support or 0,m);return b.support,"seconds" end
    if key=="heal" or b.wound==key then
        b.injury=math.max(0,b.injury-m);p.health=math.min(100,p.health+m/180)
    end
    return b.injury,"seconds"
end

local function veil(s,law)
    magic.set(s,"veil/"..law.channel,law.magnitude,law.duration_s)
    return law.magnitude,"percent"
end

function magic.goodwill(s,id)
    local person=magic.person(s,id)
    return person.trust+magic.value(s,"person/"..id.."/fondness")+magic.value(s,"person/"..id.."/attention")*.3
end

local function social(s,law,aim)
    local state=save_person(s,aim.id)
    if state.health<=0 then return state.health,"integrity" end
    magic.set(s,"person/"..aim.id.."/"..law.channel,law.magnitude,law.duration_s)
    state.courtesy=state.courtesy+1
    return law.magnitude,"points"
end

function magic.courtesy(s,aim)
    local id=aim or "keeper"
    local state=save_person(s,id)
    local calm=magic.value(s,"person/"..id.."/calm")+magic.value(s,"person/"..id.."/courage")*.25
    if state.health<=0 or state.alarm-calm>=45 or magic.goodwill(s,id)<18 then return "field_refused",0 end
    if state.gift then return "field_already_helped",0 end
    state.gift=true;state.trust=math.min(100,state.trust+4)
    Lab.receive(s,"frostsalt",1,"keeper")
    return "field_favour",20
end

local measures={
    charge=function(s) return s.life.charge,"joules" end,
    tracks=function(s) return math.max(0,(s.field.route_cost or 0)-(magic.value(s,"veil/tracks")*10)),"seconds" end,
    realm=function(s) return s.field.axis~="" and Atlas.site(s).influence[3]*100 or s.world.axes.magic*100,"percent" end,
    witness=function(s,m) local n=0;for _,a in ipairs(magic.actors(s)) do if a.person and distance(s.x,s.z,a.x,a.z)<=m then n=n+1 end end;return n,"people" end,
    presence=function(s,m) local n=0;for _,a in ipairs(magic.actors(s)) do if distance(s.x,s.z,a.x,a.z)<=m then n=n+1 end end;return n,"people" end,
    load=function(s) return Atlas.load(s)*1000,"grams" end,
    circle=function(s) local _,steps=Practice.inspect_circle(s);return steps,"points" end,
    mood=function(s) return magic.goodwill(s,"keeper"),"points" end,
    forecast=function(s,m) return Sky.air(s.world,s.life.seconds+m)+magic.weather(s,"air"),"degrees" end,
    grade=function(s) return s.batch.grade*100,"percent" end,
    linkage=function(s) return s.works.linkage and s.works.wear or 0,"cycles" end,
    well=function(s) return s.works.well*1000,"grams" end,
    exposure=function(s) return s.life.exposure*100,"percent" end,
    oath=function(s) return #s.field.trace,"records" end,
    rain=function(s) return magic.weather(s,"rain"),"rain" end,
    fog=function(s) return math.max(1,250-magic.weather(s,"fog")*2.3),"metres" end,
    wind=function(s) return math.max(0,2+magic.weather(s,"wind")/10),"wind" end,
    kettle=function(s) return Life.temperature(s.kettle),"degrees" end,
    sun=function(s) return Sky.read(s.world,s.life.seconds).altitude,"angle" end,
    terrain=function(s,m) return magic.along(s,s.x-m*math.sin(math.rad(s.yaw)),s.z-m*math.cos(math.rad(s.yaw)),true) and m or 0,"metres" end,
}

local function sense(s,law) return measures[law.channel](s,law.magnitude) end

local function flight_cap(s,cap)
    return GreatTower.inside(s) and math.min(cap,GreatTower.clearance(s)) or cap
end

local function fly(s,power,height,seconds)
    local p=magic.state(s)
    local current=magic.height(s)
    local target=math.min(height,flight_cap(s,power))
    magic.set(s,"flight",power,seconds)
    p.active.altitude,p.airborne=nil,nil
    p.motion={height=current,target=target}
    if p.servant then p.servant.riding=nil end
    return target
end

-- Older checkpoints used an altitude effect for both the visible height and the setpoint.
function magic.restore_height(p)
    local altitude=p.active.altitude
    if altitude and not p.motion then p.motion={height=altitude.value,target=altitude.value} end
    p.active.altitude,p.airborne=nil,nil
end

local function travel(s,law)
    local p=magic.state(s);local m=law.magnitude;local channel=law.channel
    if channel=="flight" then
        return fly(s,m,law.extent,law.duration_s),"metres"
    elseif channel=="mark" then
        local outdoors=Overland.active(s) and not s.land.room
        local x,z=s.x,s.z
        if outdoors then x,z=Overland.position(s) end
        p.mark={x=x,z=z,place=magic.place(s),overland=outdoors or nil,until_s=s.life.seconds+law.duration_s}
        return law.duration_s,"seconds"
    elseif channel=="return" then
        local mark=p.mark
        if not mark or mark.until_s<=s.life.seconds then return 0,"moves" end
        local x,z=mark.x,mark.z
        if mark.overland then
            if not Overland.active(s) or s.land.room then return 0,"moves" end
            local ox,oz=Overland.position(s,0,0)
            x,z=x-ox,z-oz
            if (x-s.x)^2+(z-s.z)^2>Overland.chunk^2 then return 0,"moves" end
        elseif mark.place~=magic.place(s) then return 0,"moves" end
        if magic.along(s,x,z,true) then
            s.x,s.z=x,z;p.mark=nil;return 1,"moves"
        end
        return 0,"moves"
    end
    magic.set(s,channel,m,law.duration_s)
    return m,channel=="pace" and "percent" or "points"
end

function magic.land(s,falling)
    local p=magic.state(s)
    local height=magic.height(s)
    p.active.flight,p.active.altitude,p.airborne=nil,nil,nil
    if height>0 then
        p.motion={height=height,target=0,fall=falling and (p.motion and p.motion.fall or 0) or nil}
    else
        p.motion=nil
        if p.servant then p.servant.riding=nil end
    end
end

function magic.altitude(s,step)
    local cap=flight_cap(s,magic.value(s,"flight"))
    if cap<=0 then return "field_no_flight",0 end
    local p=magic.state(s)
    magic.restore_height(p)
    local motion=p.motion
    if step==0 or (step<0 and motion.target<=1) then
        magic.land(s)
        return "field_landing",3
    end
    motion.target=clamp(motion.target+step,1,cap)
    return "field_altitude",3
end

function magic.motion(s,dt)
    local p=magic.state(s)
    local motion=p and p.motion
    if not motion or dt<=0 or motion.height==motion.target then return false end
    local before=motion.height
    if motion.fall then
        motion.height=math.max(0,before-motion.fall*dt-4.905*dt*dt)
        motion.fall=motion.fall+9.81*dt
    elseif motion.height<motion.target then
        motion.height=math.min(motion.target,before+dt*1.8)
    else
        motion.height=math.max(motion.target,before-dt*1.4)
    end
    if motion.height>0 then return motion.height~=before end
    p.motion=nil
    if p.servant then p.servant.riding=nil end
    if Ford.splash(s) then return true,"field_water_landing" end
    if motion.fall and motion.fall>2.6 and magic.value(s,"fall")==0 and not magic.protect(s,"fall") then
        Life.injure(s.life,"strain",math.max(600,90*motion.fall^2))
        return true,"field_hard_landing"
    end
    return true,"field_landed"
end

local function weather(s,law)
    local place=magic.place(s);local channel=law.channel
    local entry=magic.set(s,"weather/"..place.."/"..channel,law.magnitude,law.duration_s)
    if channel=="rain" then entry.catchment=magic.rain_address(s) end
    local unit=({air="degrees",rain="rain",wind="tenths_wind"})[channel] or "percent"
    return law.magnitude,unit
end

magic.profiles={
    demon={orders={"guard","strike","heat","carry"},medium="heat"},
    keykeeper={orders={"return"},medium="heat"},
    guard={orders={"guard","strike"},medium="force"},
    hound={orders={"guard","strike","scout"},medium="frost"},
    fox={orders={"guard","scout","carry"},medium="force"},
    scout={orders={"scout","carry"},medium="sound"},
    porter={orders={"carry","return"},medium="force"},
    river={orders={"water","carry"},medium="frost"},
    hearth={orders={"heat","guard"},medium="heat"},
    engine={orders={"bellows","water","carry"},medium="spark"},
    light={orders={"scout","light"},medium="light"},
    weather={orders={"scout","clear"},medium="light"},
    shade={orders={"scout","guard","veil"},medium="void"},
    gatherer={orders={"gather","carry"},medium="frost"},
    carpet={orders={"mount","carry","return"},medium="light"},
}

local function call(s,law)
    local p=magic.state(s)
    if p.servant then
        s.stock.wood=s.stock.wood+p.servant.logs
        if p.servant.riding then magic.land(s,true) end
    end
    p.servant={id=law.id,profile=law.channel,strength=law.magnitude,fuel=law.extent*120,
        until_s=s.life.seconds+law.duration_s,order="follow",logs=0,x=s.x,z=s.z,place=magic.place(s),school=law.school}
    return law.duration_s,"seconds"
end

function magic.bind(s,law,profile,reserve)
    return call(s,{id=law.id,school=law.school,channel=profile,magnitude=2,extent=reserve,duration_s=law.duration_s})
end

local function heat(water,joules)
    Life.heat(water,math.max(-water.energy,joules))
    return Life.temperature(water),"degrees"
end

local function repair(s,n)
    local w=s.works;w.linkage=true;w.wear=math.min(CraftCatalog.substrates[w.mounted or w.substrate].cycles,w.wear+n)
    return w.wear,"cycles"
end

local function preserve(s,seconds)
    local sample=Herbs.sample(s)
    if not sample then return 0,"seconds" end
    sample.sealed=math.max(sample.sealed,seconds)
    return sample.sealed,"seconds"
end

local work={
    tare=function(s)
        local m=s.lab.measure
        m.offset_g=m.at=="pan" and m.tare_g+m.ml or 0
        return m.offset_g,"grams"
    end,
    pressure=function(s,m,d) magic.set(s,"pressure",m,d);return Lab.atmosphere(s.world.elevation)+m,"pressure" end,
    clean=function(s) local mass=s.batch.mass*1000;s.batch=Practice.new_batch();Lab.install(s);return mass,"grams" end,
    shade=function(s) s.covered=false;return 1,"moves" end,
    flask=function(s,m) return heat(s.lab.coolant,m) end,
    binder=function(s) if Practice.take(s.stock,"chalk",1) then Lab.receive(s,"binder",1,"tower");return 1,"units" end;return 0,"units" end,
    emberseed=function(s,m) if Lab.material(s,"emberseed") then Lab.receive(s,"emberseed_fine",m,"tower");return m,"units" end;return 0,"units" end,
    frostsalt=function(s,m) if Lab.material(s,"frostsalt") then Lab.receive(s,"frostsalt_fine",m,"tower");return m,"units" end;return 0,"units" end,
    preserve=preserve,
    kettle=function(s,m) return heat(s.kettle,m) end,
    repair=repair,
    pot=function(s,m) return heat(s.life.pot,m) end,
    draft=function(s,m) s.life.draft=m~=0;return m,"moves" end,
    pump=function(s) s.works.pump=true;s.works.linkage=true;return 1,"moves" end,
    shake=function(s,m) local done=0;for _=1,m do if Practice.shake(s)=="shaken" then done=done+1 end end;return done,"cycles" end,
    reclaim=function(s,m) local j=math.min(s.kettle.energy,m);Life.heat(s.kettle,-j);s.life.charge=s.life.charge+j;return j,"joules" end,
    cell=function(s,m) local w=s.works;local charge=w.cell;w.cell=math.min(CraftCatalog.substrates[w.mounted or w.substrate].charge,w.cell+m);return w.cell-charge,"joules" end,
}

local function craft(s,law) return work[law.channel](s,law.magnitude,law.duration_s) end

local unusual={
    keep=preserve,
    echo=function(s,m,d)
        local log=s.field.trace;local record=magic.set(s,"echo",m,d)
        record.trace=log[math.max(1,#log-m+1)]
        return record.trace and record.trace.time or 0,"seconds"
    end,
    breathe=function(s,m) s.life.support=math.max(s.life.support or 0,m);return m,"seconds" end,
    window=function(s,m,d) magic.set(s,"weather/"..magic.place(s).."/air",m,d);return m,"degrees" end,
    debt=function(s,m,d)
        local place=magic.place(s);local source=place=="parish" and "tower" or "parish"
        magic.set(s,"weather/"..place.."/rain",m,d);magic.set(s,"weather/"..source.."/rain",-m,d)
        return m,"rain"
    end,
    shade=function(s,m,d) magic.set(s,"weather/"..magic.place(s).."/cloud",m,d);return m,"percent" end,
    warm=function(s,m,d) magic.set(s,"warmth",m,d);return m/10,"degrees" end,
    coal=function(s,m,d) magic.set(s,"coal",m,d);return m,"watt" end,
    repair=repair,
    recheck=function(s)
        local previous=magic.state(s).last
        if previous then return previous.value,previous.unit end
        return 0,"records"
    end,
}

local function other(s,law) return unusual[law.channel](s,law.magnitude,law.duration_s) end

local effects={impact=strike,ward=bless,vital=vital,veil=veil,sense=sense,social=social,
    travel=travel,weather=weather,call=call,craft=craft,other=other,experiment=E.apply}

function magic.apply(s,law,aim)
    local p=magic.state(s)
    local value,unit,targets
    if law.review then value,unit=E.revise(s,law,aim) end
    if value==nil then value,unit,targets=effects[law.op](s,law,aim) end
    p.serial=p.serial+1
    p.last={id=law.id,value=value,unit=unit,targets=targets or 0,aim=aim and aim.id or "self",serial=p.serial}
    return p.last
end

local function servant_order(s,t,order)
    if order=="follow" then t.order="follow";return "field_followed",4 end
    if order=="dismiss" then
        s.stock.wood=s.stock.wood+t.logs
        if t.riding then magic.land(s,true) end
        magic.state(s).servant=nil;return "field_dismissed",4
    end
    local profile=magic.profiles[t.profile]
    local valid=false
    for _,known in ipairs(profile.orders) do if order==known then valid=true end end
    if not valid or t.fuel<12 then return "field_order_refused",0 end
    if order=="mount" then
        if not s.outside or s.stair or Hell.on_stair(s) or Ford.immersed(s) or (Overland.active(s) and s.land.room)
            or Atlas.load(s)>2+t.strength*.55 then return "field_grounded",0 end
        local remaining=t.until_s-s.life.seconds
        fly(s,t.strength+2,1+t.strength*.5,remaining);t.riding=true
    elseif order=="carry" then
        local cargo=s.tower and s.tower.delivery
        if t.id=="copper_stairwalker" and cargo and GreatTower.inside(s) and s.tower.floor==10 then
            if not TowerHouse.freight_help(s,t) then return "field_order_refused",0 end
            return "field_ordered",6
        end
        if t.logs>=t.strength or not Practice.take(s.stock,"wood",1) then return "field_order_refused",0 end
        t.logs=t.logs+1
    elseif order=="return" then
        s.stock.wood=s.stock.wood+t.logs;t.logs=0
        if t.riding then magic.land(s) end
    elseif order=="strike" then
        local aim=magic.look(s,{op="impact",reach_mm=9000})
        if aim.id=="ground" then return "field_order_refused",0 end
        damage(s,aim,6*t.strength,profile.medium)
    elseif order=="heat" then heat(s.life.pot,1200*t.strength)
    elseif order=="bellows" then s.works.stroke_seconds=20*t.strength
    elseif order=="water" then
        local kg=math.min(s.works.well,t.strength*.1);s.works.well=s.works.well-kg;s.stock.water=s.stock.water+kg
    elseif order=="gather" then
        local x,z=magic.habitat(s)
        if not x or distance(s.x,s.z,x,z)>8 or t.gathered then return "field_order_refused",0 end
        t.gathered=true;Lab.receive(s,"frostsalt",t.strength,"bank")
    elseif order=="light" then magic.set(s,"servant_light",t.strength,120)
    elseif order=="clear" then magic.set(s,"weather/"..magic.place(s).."/fog",-20*t.strength,300)
    elseif order=="veil" then magic.set(s,"veil/presence",20*t.strength,45)
    elseif order=="scout" then
        t.seen=measures.presence(s,12+t.strength*2);Practice.note(s,"field_scouted",tostring(t.seen))
    end
    t.fuel=t.fuel-12;t.order=order
    return "field_ordered",12
end

function magic.order(s,order)
    local p=magic.state(s);local servant=p.servant
    if not servant then return "field_no_servant",0 end
    if servant.profile=="keykeeper" then
        if order=="return" or order=="dismiss" then return Bailiff.request(s) end
        return "field_order_refused",0
    end
    if servant.place~=magic.place(s) and order~="follow" then return "field_no_servant",0 end
    return servant_order(s,servant,order)
end

function magic.before(s)
    local p=magic.state(s)
    if not p then return end
    s.life.field_magic_warmth=magic.warmth(s)
    s.life.field_magic_coal=magic.place(s)=="tower" and magic.value(s,"coal") or 0
    local soonest
    for _,effect in pairs(p.active) do
        local dt=effect.until_s-s.life.seconds
        if dt>1e-5 then soonest=math.min(dt,soonest or dt) end
    end
    if p.pending then
        local dt=p.pending.ends-s.life.seconds
        if dt>1e-5 then soonest=math.min(dt,soonest or dt) end
    end
    local key=Bailiff.loan(s)
    if key and not key.returning then
        local dt=key.expires-s.life.seconds
        if dt>1e-5 then soonest=math.min(dt,soonest or dt) end
    end
    local diversion=Millrace.deadline(s)
    if diversion and diversion>s.life.seconds then
        local dt=diversion-s.life.seconds
        soonest=math.min(soonest or dt,dt)
    end
    return soonest
end

function magic.elapse(s,p,dt)
    if p.active.altitude then magic.restore_height(p) end
    for key,effect in pairs(p.active) do
        local site=effect.value>0 and key:match("^weather/(.+)/rain$")
        if site then
            -- Rain in mm/h on a 0.22 square metre catchment is litres per hour.
            local kg=effect.value*dt*.22/3600
            site=effect.catchment or site
            magic.set_reservoir(s,site,math.min(3,magic.reservoir(s,site)+kg))
        end
        if effect.until_s<=s.life.seconds then p.active[key]=nil end
    end
    if p.pending and s.life.seconds>=p.pending.ends-1e-5 then
        local pending=p.pending;p.pending=nil
        if not s.life.dead then magic.complete(s,assert(magic.law(s,pending.id)),pending.aim) end
    end
    if p.motion and p.motion.target>0 and not magic.flying(s) then magic.land(s,true) end
    local t=p.servant
    if t and t.profile~="keykeeper" then
        t.fuel=math.max(0,t.fuel-dt*.15)
        if t.fuel==0 or t.until_s<=s.life.seconds then
            s.stock.wood=s.stock.wood+t.logs;p.servant=nil
            if t.riding then magic.land(s,true) end
        elseif t.order~="guard" then
            t.x,t.z,t.place=s.x,s.z,magic.place(s)
        end
    end
    local fox=p.people.fox
    local x,z
    if fox and fox.awake then x,z=magic.habitat(s) end
    if fox and fox.awake and x and s.life.seconds>=(fox.next or 0) and distance(s.x,s.z,x,z)<=6 then
        fox.next=s.life.seconds+12
        local d=distance(s.x,s.z,x,z)
        local audible=p.heard and s.life.seconds-p.heard<8 and magic.detection(s,"sound",d)
        local tracks=p.tracks_place==magic.place(s) and s.life.seconds-p.tracks<60 and magic.detection(s,"tracks",d)
        if (magic.detection(s,"sight",d) or audible or tracks) and d<=3.5 then
            local medium=fox.medium or "force"
            if t and t.order=="guard" and t.place==magic.place(s) and distance(x,z,t.x,t.z)<5 then
                fox.health=math.max(0,fox.health-t.strength*4);fox.awake=fox.health>0
            elseif not magic.protect(s,medium) and not (medium=="heat" and magic.protect(s,"scald")) then
                p.health=math.max(0,p.health-14);Life.injure(s.life,"strain",2400)
                if p.health==0 then s.life.dead=true end
            end
        end
    end
    for _,person in pairs(p.people) do
        if person.recover and person.recover<=s.life.seconds then person.health=50;person.recover=nil end
    end
    E.advance(s)
end
