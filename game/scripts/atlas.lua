-- The human tower is the origin. A site's unrelated influences can coexist.
Atlas={}
Atlas.axes={"heaven","hell","order","chaos","magic","mundane"}
Atlas.terms={"mercy","toll","measure","drift","resonance","weight"}
local focus={rescue="hell",rule="order",research="magic",defend="heaven"}
local interests={rescue={"hell","heaven"},rule={"order","mundane"},research={"magic","chaos"},defend={"heaven","hell"}}

function Atlas.generate(world)
    if world.sites then return end
    local pick=World.stream(world.seed,89)
    local history=World.stream(world.seed,97)
    local year=world.civilization and world.civilization.year or 1430
    world.sites={}
    for i,axis in ipairs(Atlas.axes) do
        local signs={(pick(101)-51)/100,(pick(101)-51)/100,(pick(101)-51)/100}
        signs[math.ceil(i/2)]=(i%2==1 and 1 or -1)*(.65+pick(30)/100)
        local distance=2+pick(25)/5
        world.sites[axis]={id=axis,km=distance,baseline=1+math.floor(distance/2),influence=signs,
            person=history(8),faction=history(8),dated=year-history(35),sigil=World.glyphs[pick(3)],
            bearing=pick(4),phase=pick(4)-1,rank=pick(3),herb=signs[3]>=0 and "emberseed" or "frostsalt"}
    end
    -- A concrete connection between the chosen motive, a person, a dated event and a site.
    world.lead=focus[world.vow]
    world.kin=history(4);world.dynasty=history(4);world.year=year
    world.sites[world.lead].person=world.witness
    world.sites[world.lead].faction=world.faction
end

function Atlas.install(s)
    Atlas.generate(s.world)
    if s.field then
        local f=s.field
        if f.level==nil then
            f.level=f.kind=="realm" and f.axis=="hell" and math.min(3,f.depth or 0) or 0
            f.depth=f.depth or 0
            f.imprint=f.depth>=3
        end
        return
    end
    s.field={kind="valley",axis="",packed_water=0,packed_food=0,coat=false,
        observed={},evidence={},stamped={},settled={},opened={},visited={},route_cost=0,trace={},
        seal=false,offering=false,glyph="",bearing=1,counter=0,level=0,depth=0,imprint=false,companion=false,
        council=0,wards=0,won=false,reproduced=false,ward_charge=0,solar=false,
        weather_read=false,manual=false,samples=0,minutes=0,provenance={}}
    s.opponents={}
    local identities={s.world.rival,s.world.rival%4+1,(s.world.rival+1)%4+1}
    for i,id in ipairs(identities) do
        s.opponents[i]={id=id,goal=World.vows[(id+i-1)%4+1],leg=0,phase=0,supplies=3+i,
            claims=0,site=Atlas.axes[(id+i-1)%6+1],next=(i+2)*3600,debt=0}
    end
end

function Atlas.site(s) return s.world.sites[s.field.axis] end
function Atlas.load(s)
    local f=s.field
    local load=f.packed_water+f.packed_food*.16+(f.open_cake or 0)+(f.coat and .8 or 0)+(f.logs or 0)*.6+
        (s.carrying_condenser and .62 or 0)+Packs.weight(s)+Scriptorium.weight(s)+Inkbench.weight(s)+Proof.weight(s)
    if s.tower and s.tower.folio_carried then load=load+.59 end
    return FieldMagic.load(s,load)
end

function Atlas.capacity(s)
    if s.life.injury>0 then return Life.supported(s.life) and 2.7 or 2.2 end
    return 3
end

function Atlas.woodlot(s)
    local f=s.field
    return f.woodlot or 8+s.world.sites.mundane.rank
end

function Atlas.unload_wood(s)
    s.stock.wood=s.stock.wood+(s.field.logs or 0);s.field.logs=0
end

function Atlas.advance(s,dt)
    local f=s.field
    Trail.advance(s,dt)
    if f.kind~="valley" then f.minutes=f.minutes+dt/60 end
    for i,r in ipairs(s.opponents) do
        while s.life.seconds>=r.next do
            r.leg=r.leg+1;r.phase=r.leg%4
            Priority.rival(s,r,r.phase,r.next)
            if r.phase==1 then r.claims=r.claims+1;r.debt=r.debt+1;Archive.claim(s,r.id,r.next)
            elseif r.phase==2 then r.supplies=math.max(0,r.supplies-1)
            elseif r.phase==3 then r.site=interests[r.goal][math.floor(r.leg/4)%2+1]
            else r.supplies=r.supplies+2;r.debt=math.max(0,r.debt-1);r.research=(r.research or 0)+1 end
            r.next=r.next+(i+2)*3600
        end
    end
    Priority.advance(s)
    if f.wards>0 and f.wards<3 then
        if s.life.charge<20*dt then f.wards=0;f.ward_charge=0
        else s.life.charge=s.life.charge-20*dt;f.ward_charge=f.ward_charge+dt
            if f.ward_charge>=3600 then f.wards=3 end
        end
    end
end

local function log(s,kind,value,axis)
    local note=Practice.note(s,kind,value)
    local f=s.field;f.trace[#f.trace+1]={event=kind,axis=axis or f.axis,time=math.floor(s.life.seconds)}
    if #f.trace>16 then table.remove(f.trace,1) end
    return note
end
Atlas.log=log

local function cross(s,kind,axis)
    local f=s.field
    f.kind=kind;f.axis=axis or "";f.manual=false;f.offering=false;f.counter=0;f.glyph="";f.bearing=1
    f.weather_read=false;f.solar=false;f.level=0
    s.outside=true
    if kind=="valley" then s.life.field_temperature=nil
    else
        local site=s.world.sites[axis]
        local heat={heaven=1,hell=12,order=2,chaos=-5,magic=-2,mundane=-6}
        s.life.field_temperature=kind=="realm" and heat[axis] or -6+site.influence[1]*3
    end
end

function Atlas.walk_frontier(s)
    local f=s.field
    if not Overland.active(s) or not s.tower or s.land.room then return end
    local route=Trail.near(s,"gate",43)
    if f.kind=="frontier" then
        if not route or route.axis~=f.axis then
            f.walkable=nil
            cross(s,"valley")
            return true
        end
    elseif route then
        cross(s,"frontier",route.axis)
        f.walkable=true
        if not f.visited[route.axis] then
            f.visited[route.axis]=true
            Atlas.log(s,"frontier_reached",route.axis,route.axis)
        end
        return true
    end
end

function Atlas.restore_routes(s)
    if not s.tower or not s.land then return end
    local f=s.field
    if f.kind=="realm" and f.axis=="hell" then Hell.restore(s) end
    if f.kind=="realm" and not f.portal_return then
        local route=Trail.frontier(s.world,f.axis)
        f.portal_return={x=route.gate[1]-route.dx*1.3,z=route.gate[2]-route.dz*1.3,
            yaw=math.deg(math.atan2(-route.dx,-route.dz)),pitch=-3}
    elseif f.kind=="frontier" and not f.walkable then
        local route=Trail.frontier(s.world,f.axis)
        Overland.place(s,unpack(route.entry))
        f.walkable=true;f.visited[f.axis]=true
    elseif f.kind=="road" then
        local route=Trail.frontier(s.world,f.axis)
        Overland.place(s,unpack(route.points[3]))
        f.kind,f.axis="valley","";s.life.field_temperature=nil
    end
    if f.passage then
        if s.pending and s.pending.message==f.passage.event then s.pending=nil end
        f.passage=nil
    end
end

function Atlas.danger(s,axis)
    local site=s.world.sites[axis]
    return site.baseline+(s.life.injury>0 and 1 or 0)+(s.field.coat and -1 or 0)
end

function Atlas.trip(s,axis,returning,stop)
    return Trail.walk(s,axis,returning,stop,cross)
end

local function pass(s)
    local f,site=s.field,Atlas.site(s)
    if f.axis=="heaven" then return f.offering
    elseif f.axis=="hell" then return f.seal
    elseif f.axis=="order" then return f.glyph==site.sigil and f.bearing==site.bearing
    elseif f.axis=="chaos" then return f.weather_read and f.bearing==f.drift
    elseif f.axis=="magic" then return s.discoveries.cast and s.life.charge>=1000
    else return f.manual end
end

function Atlas.enter(s)
    local f=s.field
    if f.kind~="frontier" then return "route_closed",0 end
    if f.walkable and not Trail.near(s,"gate",2.16) then return "route_closed",0 end
    if not pass(s) then return "gate_"..f.axis,90 end
    if f.walkable then
        local x,z=Overland.position(s)
        f.portal_return={x=x,z=z,yaw=s.yaw,pitch=s.pitch}
        f.walkable=nil
        if f.axis=="hell" then f.hell=f.hell or {open={}} end
    end
    if f.axis=="magic" then s.life.charge=s.life.charge-1000 end
    local axis=f.axis
    f.opened[axis]=true;cross(s,"realm",axis);log(s,"realm_entered",axis)
    return "realm_entered",180
end

function Atlas.leave(s)
    if s.field.kind~="realm" or s.field.level>0 or Hell.on_stair(s)
        or not s.world.archive.returns[s.field.axis] then return "route_closed",0 end
    local axis=s.field.axis;cross(s,"frontier",axis);log(s,"frontier_return",axis)
    local from=s.field.portal_return
    if from then
        Overland.place(s,from.x,from.z)
        s.yaw,s.pitch=from.yaw,from.pitch
        s.field.walkable=true;s.field.portal_return=nil
    end
    return "frontier_return",150
end

function Atlas.fulfil(s)
    local f,v=s.field,s.world.vow
    if f.won then return "vow_kept",0 end
    local ready=(v=="rescue" and f.companion and f.seal) or
        (v=="rule" and f.council>=2 and f.evidence.order and f.evidence.mundane) or
        (v=="research" and f.reproduced) or (v=="defend" and f.wards==3)
    if v=="research" and s.civil and s.civil.reproduced then ready=true end
    if f.kind~="valley" or not ready then return "unfinished",0 end
    f.won=true;log(s,"vow_kept",v);return "vow_kept",180
end

function Atlas.act(s,id,v)
    local f=s.field;local site=Atlas.site(s)
    if id=="woodlot" then
        if not s.outside or f.kind~="valley" or Atlas.woodlot(s)<1 then return "empty",0 end
        if Atlas.load(s)+.6>Atlas.capacity(s)+1e-8 then return "pack_full",0 end
        f.woodlot=Atlas.woodlot(s)-1;f.logs=(f.logs or 0)+1
        return "wood_packed",60
    elseif id=="pack_water" then
        if Atlas.load(s)+.25>Atlas.capacity(s) then return "pack_full",0 end
        if not Practice.take(s.stock,"water",.25) then return "empty",0 end
        f.packed_water=f.packed_water+.25;return "packed_water",15
    elseif id=="pack_food" then
        local pantry=s.stock.oatcake_kg or 0
        local amount=pantry>0 and math.min(pantry,.16) or .16
        if Atlas.load(s)+amount>Atlas.capacity(s)+1e-8 then return "pack_full",0 end
        if pantry>0 then s.stock.oatcake_kg=pantry-amount
        elseif not s.life.meal or not Practice.take(s.stock,"grain",1) then return "need_breakfast",0 end
        local total=(f.open_cake or 0)+amount
        if total+1e-8>=.16 then f.packed_food=f.packed_food+1;total=math.max(0,total-.16) end
        f.open_cake=total;return "packed_food",pantry>0 and 15 or 150
    elseif id=="coat" then
        if not f.coat and Atlas.load(s)+.8>Atlas.capacity(s) then return "pack_full",0 end
        f.coat=not f.coat;s.life.coat=f.coat;return "coat_changed",20
    elseif id=="unpack" then
        s.stock.water=s.stock.water+f.packed_water
        s.stock.oatcake_kg=(s.stock.oatcake_kg or 0)+f.packed_food*.16+(f.open_cake or 0)
        f.packed_water=0;f.packed_food=0;f.open_cake=0;return "unpacked",40
    elseif id=="eat_cake" then
        local portion=math.min(.16,s.stock.oatcake_kg or 0)
        if portion<=0 then return "empty",0 end
        s.stock.oatcake_kg=s.stock.oatcake_kg-portion;Life.ration(s.life,portion)
        return "ration_eaten",90
    elseif id=="petition" then f.seal=true;log(s,"seal_given",s.world.vow);return "seal_given",300
    elseif id=="scout" then return Atlas.trip(s,v,false,true)
    elseif id=="onward" and f.kind=="road" then return Atlas.trip(s,f.axis,false)
    elseif id=="observe_staff" then return Trail.observe(s)
    elseif id=="road_wait" and (f.kind=="road" or Trail.near(s,"station",2.16)) then return "road_waited",900
    elseif id=="route" then return Atlas.trip(s,v,false)
    elseif id=="valley" and not f.walkable then return Atlas.trip(s,f.axis,true)
    elseif id=="threshold" then return Atlas.enter(s)
    elseif id=="back_realm" then return Atlas.leave(s)
    elseif id=="field_note" and site then
        f.observed[f.axis]=true;f.weather_read=true
        local sky=Sky.read(s.world,s.life.seconds)
        f.drift=(math.floor((sky.phase*4+sky.hour/6))%4)+1
        f.solar=sky.altitude>0;log(s,"field_measured",f.axis);return "field_measured",120
    elseif id=="offer" and site then
        if f.offering or not Practice.take(s.stock,"grain",1) then return "empty",0 end
        f.offering=true;return "offered_grain",20
    elseif id=="gate_sign" then f.glyph=v;return "scribed",35
    elseif id=="gate_turn" then f.bearing=f.bearing%4+1;return "turn_marker",6
    elseif id=="hand_release" then f.manual=true;return "hand_release",25
    elseif id=="take_proof" and f.kind=="realm" then
        if not f.weather_read then return "inspect_first",0 end
        if f.evidence[f.axis] then return "already_copied",0 end
        f.evidence[f.axis]=true;f.samples=f.samples+1;f.provenance[f.axis]=math.floor(s.life.seconds)
        log(s,"realm_evidence",f.axis);return "realm_evidence",240
    elseif id=="field_crop" and f.kind=="frontier" then
        local today=math.floor(s.life.seconds/86400)+1
        if f.stamped[f.axis]==today then return "already_copied",0 end
        local item=site.herb.."_fine";Lab.receive(s,item,1,"frontier."..f.axis);f.stamped[f.axis]=today
        return "gathered",300
    elseif id=="descend" and f.kind=="realm" and f.axis=="hell" then
        if not f.evidence.hell or not s.tools.anchor then return "need_lantern",0 end
        if f.level>=3 then return "deepest",0 end
        if f.level==2 and not f.imprint then return "need_imprint",0 end
        if Hell.active(s) then
            if Hell.on_stair(s) or not Hell.at_gate(s) then return "route_closed",0 end
            if Hell.open(s,f.level) then return "hell_stair_ready",0 end
            if not Practice.take(s.life,"charge",6000) then return "no_charge",0 end
            f.hell.open[f.level+1]=true
            return "hell_stair_ready",60
        end
        if not Practice.take(s.life,"charge",6000) then return "no_charge",0 end
        f.level=f.level+1;f.depth=math.max(f.depth,f.level)
        return f.level==3 and "deepest" or "deep_step",420
    elseif id=="ascend" and f.kind=="realm" and f.axis=="hell" and f.level>0 and not Hell.active(s) then
        f.level=f.level-1;return "upper_circle",f.companion and 240 or 150
    elseif id=="press_seal" and f.kind=="realm" and f.axis=="hell" and f.level==2 then
        if f.imprint then return "already_copied",0 end
        if not f.seal or v~=site.sigil then return "wrong_imprint",30 end
        f.imprint=true;log(s,"sealed_imprint",site.sigil);return "sealed_imprint",120
    elseif id=="recognise" then
        if f.level~=3 or s.world.vow~="rescue" or not f.seal or f.axis~="hell" or f.kind~="realm" then return "unfinished",0 end
        if f.companion then return "already_met",0 end
        if v~=s.world.kin then return "stranger",35 end
        f.companion=true;log(s,"found_kin",tostring(v));return "found_kin",120
    elseif id=="council" then
        if s.world.vow~="rule" or not f.evidence.order or not f.evidence.mundane then return "unfinished",0 end
        if not f.vote_time then f.vote_time=s.life.seconds;f.council=1;return "council_called",300 end
        if s.life.seconds-f.vote_time<10800 then return "council_wait",0 end
        f.council=2;return "allegiance",600
    elseif id=="reproduce" then
        if s.world.vow~="research" or not f.evidence.magic or not f.evidence.chaos or not s.discoveries.cast then return "unfinished",0 end
        if not f.prediction then return "need_prediction",0 end
        local predicted_hour=math.floor(Sky.read(s.world,s.life.seconds).hour)
        if predicted_hour~=f.prediction then return "wrong_hour",60 end
        f.reproduced=true;log(s,"reproduced");return "reproduced",600
    elseif id=="predict" then
        local sky=Sky.read(s.world,s.life.seconds)
        f.prediction=math.floor((sky.sunrise+sky.sunset)/2)
        log(s,"predicted",tostring(f.prediction));return "predicted",120
    elseif id=="ward" then
        if s.world.vow~="defend" or not f.evidence.heaven or not f.evidence.hell or not s.tools.anchor then return "unfinished",0 end
        if f.wards==3 then return "ward_held",0 end
        if s.life.charge<72000 then return "no_charge",0 end
        f.wards=1;f.ward_charge=0
        return "ward_laid",120
    elseif id=="watch" then
        s.life.shelter_seconds=3600;return "kept_watch",3600
    elseif id=="until_prediction" then
        if not f.prediction then return "need_prediction",0 end
        local h=Sky.read(s.world,s.life.seconds).hour
        local seconds=math.floor(((f.prediction+.02-h)%24)*3600)
        s.life.shelter_seconds=seconds;return "kept_watch",seconds
    elseif id=="fulfil" then return Atlas.fulfil(s)
    end
    return nil,0
end
