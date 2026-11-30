-- SPDX-License-Identifier: MIT
-- The catalogue is immutable per recipe version. Saves keep discovered sources and applied effects.
local magic=FieldMagic
local pack={id="field_magic",start=magic.start,elapse=magic.elapse,scene=FieldMagicArt.scene}
function pack.design() return {} end
function pack.restore(s,p)
    p.catchments=p.catchments or {}
    magic.restore_height(p)
    if p.motion and p.motion.target>0 and not magic.flying(s) then magic.land(s,true) end
end

local orders={}
local function permutations(prefix,remaining)
    if #remaining==0 then orders[#orders+1]=prefix;return end
    for i,part in ipairs(remaining) do
        local sequence,rest={unpack(prefix)},{unpack(remaining)}
        sequence[#sequence+1]=part;table.remove(rest,i);permutations(sequence,rest)
    end
end
permutations({},World.classes)
local vocabulary={World.words,World.gestures,World.patterns,World.materials}
local combinations=#orders
for _,choices in ipairs(vocabulary) do combinations=combinations*#choices end
assert(combinations==1296 and #magic.ordered<=combinations)

local function delivery(e)
    if e.op=="craft" then return "alchemy",18 end
    if e.op=="weather" then return "circle",60 end
    if e.op=="call" then
        if e.school=="artifacts" or e.channel=="fox" then return "artifact",30 end
        return "summon",24
    end
    if e.duration_s>180 then return "enchant",30 end
    return "cast",0
end

for _,catalogue in ipairs({magic.ordered,magic.expanded}) do
    local signatures,slots={},{}
    for _,entry in ipairs(catalogue) do
        assert(entry.serial>=1 and entry.serial<=combinations and entry.serial==math.floor(entry.serial) and not slots[entry.serial],
            "Invalid or duplicate field recipe slot for "..entry.id)
        slots[entry.serial]=true
        if not entry.art then entry.art,entry.onset_s=delivery(entry) end
        local kind=entry.op.."_"..entry.channel
        local target=((entry.op=="impact" and "body_or_surface") or (entry.op=="social" and "person") or "bound_subject")
        local limits=World.signature({family=kind,target=target,targeting=entry.reach_mm==0 and "contact" or "sight",
            watts=0,reach_mm=entry.reach_mm,onset_s=entry.onset_s,duration_s=entry.duration_s})
        entry.signature=limits.."/"..entry.magnitude.."/"..entry.extent
        assert(not signatures[entry.signature],"Two equivalent field effects "..entry.signature)
        signatures[entry.signature]=entry.id
    end
end
local historic_frost=magic.entries.frost_across_the_ford
magic.first_frost.art,magic.first_frost.onset_s,magic.first_frost.signature=
    historic_frost.art,historic_frost.onset_s,historic_frost.signature

function magic.law(s,id)
    local entry=magic.entry(s,id)
    if not entry then return end
    local law={}
    for key,value in pairs(entry) do law[key]=value end
    local offset=World.stream(s.world.seed,367)(combinations)-1
    local code=(offset+53*entry.serial)%combinations
    for i,class in ipairs(World.classes) do
        local choices=vocabulary[i];law[class]=choices[code%#choices+1];code=math.floor(code/#choices)
    end
    law.order=orders[code+1]
    if law.art=="enchant" and World.stream(s.world.seed,802+entry.serial)(3)==1 then law.art="circle" end
    if law.art=="circle" or law.art=="summon" then
        local pick=World.stream(s.world.seed,433+entry.serial)
        law.sockets=World.shuffle(World.glyphs,pick);law.facing=pick(4)
    end
    law.watts=0
    local extra=entry.op=="craft" and math.max(0,entry.magnitude) or 0
    if entry.op=="other" and entry.channel=="coal" then extra=entry.magnitude*entry.duration_s end
    local duration=entry.op=="experiment" and math.min(entry.duration_s,3600) or entry.duration_s
    law.energy_j=math.floor(60+math.abs(entry.magnitude)*.45+duration*.2+math.abs(entry.extent)*12+extra)
    law.discovery="field_"..id;law.success="field_cast"
    return law
end

function pack.target(s,id)
    local entry=magic.entry(s,id)
    if not entry or (entry.op~="impact" and entry.op~="social") then return true,0 end
    local aim,metres,visible=magic.look(s,entry)
    return visible,metres,not visible and "field.no_person" or nil,aim
end

local function record_reading(s,law,result)
    local note=Practice.note(s,"field_observed",law.id)
    note.tag="trial";note.origin="field_journal"
    note.readings={{"field.record","field.effect."..law.id,result.value,"field.unit."..result.unit}}
    if result.targets>0 then note.readings[#note.readings+1]={"field.affected",result.targets} end
    s.discoveries["field_"..law.id]=true
end

function magic.complete(s,law,aim)
    local result=magic.apply(s,law,aim)
    record_reading(s,law,result)
end

local function available(s,law)
    local station=FieldMagicExpansion.available(s,law)
    if station then return station end
    if law.op=="craft" and (s.outside or s.stair) then return "field_need_bench" end
    if law.op=="travel" and law.channel=="flight" then
        if Ford.immersed(s) or Hell.on_stair(s) or (Overland.active(s) and s.land.room)
            or (not GreatTower.can_fly(s) and (not s.outside or s.stair)) then return "field_grounded" end
    end
    if law.op=="call" and law.channel=="carpet" and s.stair then return "field_grounded" end
    if law.op=="call" and law.art=="artifact" and not ((s.stock.binder or 0)>0) then return "field_need_binder" end
    if law.sockets then
        if not ((s.stock.chalk or 0)>0) then return "field_need_chalk" end
        local ring=magic.state(s).ring
        if not ring or ring.place~=magic.place(s) or math.abs(ring.x-s.x)>.5 or math.abs(ring.z-s.z)>.5
            or ring.facing~=law.facing or table.concat(ring.sockets)~=table.concat(law.sockets) then
            return "field_ring_wrong"
        end
    end
end

local function cast(s,p,id)
    local law=magic.law(s,id)
    if not law or p.pending then return "not_ready",0 end
    local blocked=available(s,law)
    if blocked then return blocked,0 end
    local visible,metres,_,aim=pack.target(s,id)
    local result,seconds=Practice.cast(s,visible,metres,law,function()
        if law.onset_s==0 then magic.complete(s,law,aim);return true end
        if law.art=="circle" or law.art=="summon" then Practice.take(s.stock,"chalk",1) end
        if law.art=="artifact" then Practice.take(s.stock,"binder",1) end
        p.pending={ends=s.life.seconds+law.onset_s,id=id,aim=aim}
        return false
    end,nil,"field_journal")
    return result,result==law.success and math.max(seconds,law.onset_s) or seconds
end

local function copy(s,p,key)
    local school,half=key:match("^([a-z]+)([12])$")
    local source=magic.schools[school]
    if not source then return "not_ready",0 end
    local read=p.learned[school] or {}
    if read[half] then return "already_copied",0 end
    read[half]=true;p.learned[school]=read
    local note=Practice.note(s,"field_copied",school)
    note.tag="claim";note.origin="field_journal"
    note.readings={{"field.copied_note","field.school."..school,"field.source."..(half=="1" and source.first or source.second)}}
    return "field_copied",15
end

local function prepare_ring(s,p,placement)
    local ring=p.ring
    if not ring or ring.place~=magic.place(s) or math.abs(ring.x-s.x)>.5 or math.abs(ring.z-s.z)>.5 then
        ring={place=magic.place(s),x=s.x,z=s.z,facing=1,sockets={"","",""}};p.ring=ring
    end
    if placement==4 then ring.facing=ring.facing%4+1
    else
        local previous=0
        for i,key in ipairs(World.glyphs) do if ring.sockets[placement]==key then previous=i end end
        ring.sockets[placement]=World.glyphs[previous%#World.glyphs+1]
    end
    return "field_ring_set",3
end

function pack.act(s,p,action,value)
    if action=="cast" then return cast(s,p,value) end
    if action=="copy" then return copy(s,p,value) end
    if action=="altitude" then return magic.altitude(s,value) end
    if action=="ring" then return prepare_ring(s,p,value) end
    if action=="collect" then return magic.collect(s) end
    if action=="order" then return magic.order(s,value) end
    if action=="courtesy" then return magic.courtesy(s) end
    if action=="stir" then
        local fox=p.people.fox
        if fox and fox.health<=0 then return "field_still",0 end
        fox=fox or {health=100,alarm=0,trust=0,courtesy=0};p.people.fox=fox
        fox.awake=true;fox.next=s.life.seconds+6
        return "field_awake",3
    end
    return "not_ready",0
end

local source_places={folio="tower",bench="bench",window="horizon",patternbook="patterns",custodian="keeper",
    specimen="bank",scriptorium="copyhouse",field_chapel="chapel",r_record="frontier"}

local function source_key(s,key)
    return key=="frontier" and s.field.kind=="realm" and "realm" or key
end

local function excerpt(law,half,t,fmt)
    local start=half=="1" and 1 or 3
    local function step(i)
        local kind=law.order[i]
        return fmt("field.step",i,t("class."..kind),t("part."..law[kind]))
    end
    return step(start).."\n"..step(start+1)
end

function pack.read_range(s,id,distance,aim,fmt,t)
    local name=t("field.effect."..id)
    if not aim then return fmt("field.self_range",name) end
    local kin=aim.id:match("^traveller_(%d)$")
    return fmt("field.cast_range",name,t(kin and "kin."..kin or "field.target."..aim.id),distance)
end

function pack.attach(m,ui,t,fmt,link,action,button,menu,parents)
    local school,effect,origin,source,page="fire",nil,nil,nil,1
    local groups
    local function open_list()
        page=1;menu("field_journal")
    end
    local function append_source(id,key)
        local old=m[id]
        m[id]=function()
            local title,body,choices=old()
            if key=="keeper" and magic.state(ui.run) then
                local person=magic.person(ui.run,"keeper")
                if person.health<100 or magic.goodwill(ui.run,"keeper")~=0 then
                    body=body.."\n"..fmt("field.keeper_state",person.health,magic.goodwill(ui.run,"keeper"),person.alarm)
                end
                if magic.goodwill(ui.run,"keeper")>=18 then choices[#choices+1]=action("field_magic.courtesy","field.courtesy") end
            end
            choices[#choices+1]=button(t("field.clues"),function()
                origin,source=id,source_key(ui.run,key);menu("field_shelf")
            end)
            return title,body,choices
        end
    end
    local old=m.journal
    m.journal=function()
        local title,body,choices=old()
        -- Keep the existing save button last for keyboard and touch players.
        table.insert(choices,math.max(1,#choices),button(t("loc.field_journal"),open_list))
        return title,body,choices
    end
    parents.field_journal="journal";parents.field_school="field_journal";parents.field_detail="field_school"
    parents.field_shelf=function() return origin end;parents.field_orders="field_journal"
    parents.field_ring="field_detail";parents.field_weather="field_journal"
    parents.field_chapel="walk";parents.field_fox="walk"
    function m.field_chapel() return t("loc.field_chapel"),t("field.chapel"),{} end
    function m.field_fox()
        local p=magic.person(ui.run,"fox")
        return t("loc.field_fox"),fmt("field.fox",p.health),{action("field_magic.stir","field.stir"),button(t("loc.field_journal"),open_list)}
    end
    for id,key in pairs(source_places) do append_source(id,key) end
    function m.field_shelf()
        local choices={}
        for _,row in ipairs(FieldMagicCatalogue) do
            local group=row.id
            for i,location in ipairs({row.first,row.second}) do
                if location==source then
                    choices[#choices+1]=action("field_magic.copy", "field.school."..group, group..i)
                end
            end
        end
        return t("field.clues"),fmt("field.source_body",t("field.source."..source)),choices
    end
    function m.field_journal()
        if not groups then
            groups={unpack(FieldMagicCatalogue)}
            table.sort(groups,function(a,b) return t("field.school."..a.id)<t("field.school."..b.id) end)
        end
        local p=magic.state(ui.run);local choices={}
        for _,group in ipairs(groups) do
            local id=group.id
            choices[#choices+1]=button(t("field.school."..id),function() school=id;page=1;menu("field_school") end)
        end
        local events=ui.run.tower and ui.run.tower.experiments
        if p.servant or p.motion or events and events.key_receipt then choices[#choices+1]=link("field_orders") end
        choices[#choices+1]=link("field_weather")
        local body=t("field.journal")
        if p.last then body=body.."\n\n"..fmt("field.record",t("field.effect."..p.last.id),p.last.value,t("field.unit."..p.last.unit)) end
        local echo=magic.active(ui.run,"echo")
        if echo and echo.trace then body=body.."\n"..fmt("field.echo",t("msg."..echo.trace.event),echo.trace.time) end
        return t("loc.field_journal"),body,choices
    end
    function m.field_weather()
        local s=ui.run
        local kg=magic.catchment(s)
        local body=fmt("field.weather",magic.weather(s,"rain"),magic.weather(s,"snow"),magic.weather(s,"air"),
            magic.weather(s,"wind")/10,magic.weather(s,"fog"),kg)
        local choices={}
        if magic.rain_address(s)~="tower" and kg>=.02 then choices[1]=action("field_magic.collect","field.collect") end
        if s.tower then
            body=body.."\n"..fmt("field.connected_catchments",magic.reservoir(s,"tower"),magic.reservoir(s,"parish"))
            local debt=s.tower.experiments and s.tower.experiments.rain_debt
            if debt then body=body.."\n"..fmt("field.rain_debt",debt.kg,math.max(0,math.ceil((debt.expires-s.life.seconds)/60))) end
        end
        return t("loc.field_weather"),body,choices
    end
    function m.field_school()
        local ids={}
        for _,entry in ipairs(magic.catalogue(ui.run)) do
            if entry.school==school then ids[#ids+1]=entry.id end
        end
        local choices={}
        local first=1+(page-1)*8
        for i=first,math.min(first+7,#ids) do
            local id=ids[i]
            choices[#choices+1]=button(t("field.effect."..id),function() effect=id;menu("field_detail") end)
        end
        if page>1 then choices[#choices+1]=button(t("do.prevpage"),function() page=page-1;ui.focus=1 end) end
        if first+7<#ids then choices[#choices+1]=button(t("do.nextpage"),function() page=page+1;ui.focus=1 end) end
        return t("field.school."..school),fmt("field.page",page,math.ceil(#ids/8)),choices
    end
    function m.field_detail()
        local s=ui.run;local law=magic.law(s,effect);local group=magic.schools[school]
        local read=magic.state(s).learned[school] or {}
        local body=fmt("field.law",t("field.art."..law.art),law.reach_mm/1000,law.onset_s,law.duration_s,law.energy_j)
        if law.station then
            local station=law.station==0 and t("loc.land_parish") or t("floor."..GreatTower.floors[law.station][1])
            local outcome=law.id
            if law.id=="two_handed_oath" then
                if FieldMagicExpansion.revised_country(s) then station=t("loc.history_joint_oath")
                else outcome="two_handed_oath_first" end
            elseif law.id=="mercy_of_the_millrace" and Millrace.enabled(s.world) then
                station=t("loc.millrace_mark")
                outcome="mercy_of_the_millrace_surveyed"
            end
            body=body.."\n"..fmt("field.station",station).."\n"..t("field.outcome."..outcome)
        elseif law.channel=="ford_ice" then
            body=body.."\n"..fmt("field.station",t("loc.land_ford")).."\n"..t("field.outcome."..law.id)
        elseif law.id=="prime_the_pump" and FieldMagicExpansion.revised_country(s) then
            body=body.."\n"..fmt("field.station",t("floor.cistern")).."\n"..t("field.outcome."..law.id)
        end
        for half,site in ipairs({group.first,group.second}) do
            local key=tostring(half)
            body=body.."\n\n"..t("field.source."..site).."\n"..(read[key] and excerpt(law,key,t,fmt) or t("field.unread"))
        end
        local release=button(t("loc.spell"),function() menu("spell");ui.cast_target=pack.id;ui.cast_variant=effect end)
        local options={release}
        if law.sockets then
            options[#options+1]=link("field_ring")
            if read["1"] then body=body.."\n"..fmt("field.ring_marks",t("part."..law.sockets[1]),t("part."..law.sockets[2]),t("part."..law.sockets[3])) end
            if read["2"] then body=body.."\n"..fmt("field.ring_face",t("bearing."..law.facing)) end
        end
        return t("field.effect."..effect),body,options
    end
    function m.field_ring()
        local s=ui.run;local p=magic.state(s)
        local ring=p.ring or {sockets={"","",""},facing=1}
        local choices={}
        for i=1,3 do
            local glyph=ring.sockets[i]~="" and t("part."..ring.sockets[i]) or t("field.blank_glyph")
            local choice=action("field_magic.ring","field.blank_glyph",i)
            choice.text=fmt("field.socket",i,glyph);choices[#choices+1]=choice
        end
        local turn=action("field_magic.ring","field.blank_glyph",4)
        turn.text=fmt("field.turn_ring",t("bearing."..ring.facing));choices[#choices+1]=turn
        return t("loc.field_ring"),t("field.ring"),choices
    end
    function m.field_orders()
        local s=ui.run;local p=magic.state(s);local servant=p.servant
        local choices={};local body=t("field.orders")
        if p.motion then body=body.."\n"..fmt("field.height",magic.height(s)) end
        if magic.flying(s) then
            choices[#choices+1]=action("field_magic.altitude","field.ascend",1)
            choices[#choices+1]=action("field_magic.altitude","field.descend",-1)
            choices[#choices+1]=action("field_magic.altitude","field.touchdown",0)
        end
        local key=Bailiff.loan(s)
        if key then
            local door=Bailiff.door(key)
            body=body.."\n"..fmt("field.key_loan",t("loc."..door.id),math.max(0,math.ceil(key.expires-s.life.seconds)))
            if key.returning then body=body.."\n"..t("msg.field_key_return_blocked") end
            choices[#choices+1]=action("field_magic.order","field.return_key","return")
        elseif servant then
            body=body.."\n"..fmt("field.servant",t("field.effect."..servant.id),servant.fuel,servant.logs,
                math.max(0,servant.until_s-s.life.seconds),t("field.order."..servant.order))
            for _,order in ipairs(magic.profiles[servant.profile].orders) do
                choices[#choices+1]=action("field_magic.order","field.order."..order,order)
            end
            choices[#choices+1]=action("field_magic.order","field.order.follow","follow")
            choices[#choices+1]=action("field_magic.order","field.order.dismiss","dismiss")
        else
            local m=s.tower and s.tower.experiments
            if m and m.key_receipt then body=body.."\n"..fmt("field.key_returned",t("loc."..m.key_receipt.door)) end
        end
        return t("loc.field_orders"),body,choices
    end
end

Packs.register(pack)
