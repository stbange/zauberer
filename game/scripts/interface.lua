-- MIT. One action list drives native, touch, keyboard and XR interfaces.
Interface = {}
local ui = Interface
local function t(key) return Words[key] or eng.i18n.t(key) end
local function fmt(key, ...) return string.format(t(key), ...) end
local function part(key) return t("part." .. key) end
local function notify(key) ui.notice = t("msg." .. key) end
local function begin_morning()
    local fire=Life.start()
    fire.flue={open=true,vented=0,spilled=0,air=0}
    ui.morning={id="waking_room",opening=true,life=fire,stock=Archive.stores(),
        field={kind="valley"},tower=GreatTower.opening_room(fire)}
end
local function menu(id)
    if ui.run and ui.run.life.dead then id="death"
    elseif ui.run and ui.run.pending then id="working" end
    if id=="circle" and ui.mode~="glyphs" and ui.mode~="slate" and ui.mode~="working" then ui.circle_origin=ui.mode end
    if id=="spell" and ui.mode~="parts" and ui.mode~="reorder" and ui.mode~="working" then
        ui.spell_origin=ui.mode;ui.cast_target=nil;ui.cast_variant=nil
    end
    if id=="inkbench" and (ui.mode=="walk" or ui.mode=="alchemy") then ui.ink_origin=ui.mode end
    if id=="vellum" and (ui.mode=="inkbench" or ui.mode=="ink_developer") then ui.vellum_origin=ui.mode end
    if id=="register" and ui.mode~="working" then ui.register_origin=ui.mode end
    if id=="monochord" and (ui.mode=="window" or ui.mode=="workshop") then ui.chord_origin=ui.mode end
    ui.mode, ui.focus, ui.page = id, 1, 1
    eng.input.set_mouse_lock(id == "walk")
end

local function commit()
    if not ui.run then return true end
    ui.run.x,ui.run.z,ui.run.yaw,ui.run.pitch=ui.x,ui.z,ui.yaw,ui.pitch
    local ok, why = Campaign.persist(ui.run, eng.save)
    if not ok then notify(why) end
    if ok then
        ui.dirty=false;ui.distance_since_save=0
        ui.saved_slot=ui.run.rev%2==0 and "living_b" or "living_a"
    end
    return ok
end

local function reset_view()
    ui.notice="";ui.elapsed=0;ui.footsteps=0;ui.hover_seconds=0;ui.wind=0;ui.crackle=0;ui.dirty=false;ui.distance_since_save=0
    ui.x,ui.z,ui.yaw,ui.pitch=0.15,2,0,-4
    ui.tower_destination,ui.land_destination=nil,nil
    ui.lean,ui.inspection_blocked,ui.point,ui.freight_bell=nil,nil,nil,nil
    ui.xr_side,ui.xr_forward=0,0
end

function ui.new_game(seed)
    if ui.run and (ui.dirty or ui.run.life.dead) and not commit() then return false end
    ui.run,ui.saved_slot,ui.vow,ui.price=nil,nil,nil,nil
    ui.draft_seed=seed
    reset_view()
    begin_morning()
    RealmArt.hide();RealmArt.transfer=nil
    TowerArt.reset();menu("walk");ui.camera()
    return true
end

local sound_for = {glass_breath="magic_resonance",glass_seal="magic_resonance",glass_turned="glass_set_down",ink_washed="pour_water",ink_wicking="pour_water",ink_eluted="pour_water",ink_visible="magic_resonance",ink_opened="greenhouse_work",new_flame="light_hearth",poured="pour_water",drunk="pour_water",
    way_chalked="magic_resonance",way_signed="threshold_arrival",
    hoist_filled="pour_water",hoist_poured="pour_water",hoist_raised="windlass_pawl",hoist_lowered="windlass_brake",
    tower_pipe_pumped="windlass_pawl",tower_bath_filled="pour_water",
    weighed="glass_set_down",swapped="glass_set_down",borrowed="glass_set_down",
    lamp_flash="magic_resonance",blue_ring="magic_resonance",cast_ok="magic_resonance",ritual_ok="magic_resonance",
    planted="greenhouse_work",fine_crop="greenhouse_work",realm_entered="threshold_arrival",frontier_return="threshold_arrival"}

local function region(s) return s and s.field and s.field.kind~="valley" and not Overland.active(s) end
local function read_pose(s)
    ui.x,ui.z,ui.yaw,ui.pitch=s.x,s.z,s.yaw,s.pitch
end

local function set_region(s,ascending)
    if Overland.active(s) and s.field.walkable then
        RealmArt.hide();read_pose(s);ui.wind=0
        TowerArt.solar(Overland.sky_world(s),s.life.seconds,true);menu("walk")
        return
    end
    if region(s) then
        local pts=RealmArt.show(s.field.kind,s.field.axis,s.world.scenery,s.field.level,s.field.hell)
        local at=ascending and pts.threshold or pts.entrance
        ui.x,ui.z,ui.yaw=at.x,at.z,ascending and 180 or 0
    else
        RealmArt.hide()
        local bank=Overland.active(s) and Overland.poi(s,"specimen") or TowerArt.landmarks.specimen
        ui.x,ui.z,ui.yaw=bank.x,bank.z+0.5,180
    end
    ui.pitch=-3;s.x,s.z,s.yaw,s.pitch=ui.x,ui.z,ui.yaw,ui.pitch
    if s.field.kind~="realm" then TowerArt.solar(s.world,s.life.seconds,true) end
    ui.wind=0;menu("walk")
end

local function act(name,value)
    local s = ui.run
    s.x,s.z,s.yaw,s.pitch=ui.x,ui.z,ui.yaw,ui.pitch
    local was,old_level=s.field.kind,s.field.level
    local origin=ui.mode
    local budget=name=="tower_route" and 60 or 900
    local message, seconds = Campaign.act(s,name,value,budget)
    local journey=seconds>0 and (name=="parish_travel" or message=="land_travel" or message=="tower_travel")
    local flight_order=name=="field_magic.order" and message=="field_ordered" and
        (value=="mount" or (value=="return" and FieldMagic.height(s)>0))
    if journey or s.x~=ui.x or s.z~=ui.z then read_pose(s);ui.footsteps=0 end
    local feedback=message
    if s.life.dead and (message=="ritual_ok" or message=="cast_ok") then
        feedback=nil
    elseif message=="ritual_ok" and s.pending then feedback="vigil_begun" end
    if feedback then notify(feedback) end
    if message=="field_cast" and Sounds.magic_resonance then eng.audio.play(Sounds.magic_resonance) end
    local moved=s.field.kind~=was or s.field.level~=old_level
    if moved then set_region(s,s.field.kind==was and s.field.level<old_level) end
    if s.pending then
        s.pending.return_to=(moved or journey) and "walk" or origin
        menu("working")
    elseif journey or message=="tower_crossed" or message=="tower_travel"
        or message=="land_departed" or message=="land_arrived" or message=="land_room"
        or message=="gate_opening" or message=="gate_closing"
        or message=="hall_opened" or message=="hall_closed"
        or flight_order or message=="field_altitude" or message=="field_landing" then menu("walk")
    end
    if message=="vow_kept" then menu("victory") end
    ScriptoriumUI.sound(s,message)
    if seconds>0 and (message=="answered" or message=="way_heard") then
        local voice=Sounds["keeper_"..s.world.spirit];if voice then eng.audio.play(voice) end
    end
    local sound = sound_for[feedback]
    if sound and Sounds[sound] then eng.audio.play(Sounds[sound]) end
    if seconds > 0 or name=="handle" or message=="terms_set" or message=="address_set" or message=="bed_picked" or message=="plate_selected" or message=="drawer_selected" then commit() end
    if s.life.dead then menu("death") end
end

local function target()
    local s=ui.run or ui.morning
    local candidates=Survey.landmarks(s)
    local in_tower=GreatTower.inside(s)
    local fx,fz = -math.sin(math.rad(ui.yaw)), -math.cos(math.rad(ui.yaw))
    local ox,oz=ui.x,ui.z
    if ui.point and eng.xr.is_active() then
        ox,oz,fx,fz=unpack(ui.point)
    end
    local best, score = nil, -10
    for _, p in ipairs(candidates) do
        local dx,dz = p[2]-ox, p[3]-oz
        local d = math.sqrt(dx*dx+dz*dz)
        local angle = d < 0.05 and 1 or (dx*fx+dz*fz)/d
        if d < 2.15 and (angle > 0.29 or d < 0.67) then
            local worth = angle - d*0.28
            if worth > score and (not in_tower or TowerRooms.visible(s,ox,oz,p[2],p[3],p[1])) then
                best, score = p[1],worth
            end
        end
    end
    if not ui.run and best~="case" and best~="hearth" then return nil end
    return best
end

local function travel(outside)
    local s = ui.run
    if outside or not s.stair then
        act("parish_travel",outside and "village" or "tower");return
    end
    s.stair=nil;s.outside=false;s.carrying_condenser=false;Atlas.unload_wood(s)
    ui.x,ui.z,ui.yaw,ui.pitch=0,2.95,0,-3
    s.x,s.z,s.yaw,s.pitch = ui.x,ui.z,ui.yaw,ui.pitch
    Campaign.spend(s,4)
    commit()
    menu(s.life.dead and "death" or "walk")
end

local function enter_stair(outside)
    local s=ui.run
    if outside then act("parish_travel","cistern");return end
    ui.x,ui.z,ui.yaw=Stair.enter(s,outside);ui.pitch=-8;ui.footsteps=0
    Campaign.spend(s,4);commit();menu(s.life.dead and "death" or "walk")
end

local function interact()
    local id = target()
    if id then ui.notice="";menu(id)
    else notify(ui.run and "inspect_nearby" or "inspect_keepsake") end
end

local menus = {}
local function button(text,fn) return {text=text,fn=fn} end
local function link(id,label) return button(t(label or "loc."..id),function() menu(id) end) end
local function action(id,label,value) return button(t(label or "do."..id),function() act(id,value) end) end
local function append(list,item) list[#list+1]=item end
local function seq_text(s)
    local words={}
    for i,item in ipairs(s.spell) do words[i]=part(item.value) end
    return #words>0 and table.concat(words," / ") or t("spell.blank")
end
local function progress(s)
    local body=s.life
    if Overland.active(s) and not s.land.room then
        return fmt("status.land",math.floor(body.seconds/86400)+1,
            math.floor((body.seconds/3600+7)%24),math.floor(body.seconds/60)%60,
            body.field_temperature or body.outdoor,Overland.danger(s))
    end
    local ambient=s.stair and Stair.temperature(s) or GreatTower.inside(s) and TowerHouse.temperature(s) or body.room
    if Overland.active(s) and s.land.room then ambient=Overland.room_air(s) end
    return fmt(s.stair and "status.stair" or "status.reading",math.floor(body.seconds/86400)+1,
        math.floor((body.seconds/3600+7)%24),math.floor(body.seconds/60)%60,ambient)
end

function menus.walk()
    local p=target()
    local opts={}
    if p then append(opts,button(t("open."..p),interact)) end
    return p and t(Survey.label(ui.run,p)) or t("loc.walk"),"",opts
end

function menus.case()
    if ui.run then
        return t("loc.case"),t("vow."..ui.run.world.vow..".promise"),{link("journal"),link("chronicle"),link("map")}
    end
    local opts={}
    for _,v in ipairs(World.vows) do
        local vow=v
        append(opts,button(t("vow."..vow..".token"),function() ui.vow=vow; menu("price") end))
    end
    return t("loc.case"),t("case.body"),opts
end

function menus.price()
    local opts={}
    for _,v in ipairs(World.prices) do
        local price=v
        append(opts,button(t("price."..price..".name"),function() ui.price=price; menu("oath") end))
    end
    return t("vow."..ui.vow..".name"),t("vow."..ui.vow..".memory"),opts
end

function menus.oath()
    local function accept(tower_version)
        local seed=ui.draft_seed or math.floor(eng.math.range(1,1000000000))
        local morning=Codec.load(Codec.save(ui.morning))
        ui.run=Campaign.birth(seed,ui.vow,ui.price,eng.save,tower_version,morning,ui.draft_seed~=nil)
        if not commit() then ui.run=nil;return end
        ui.freight_bell=nil
        ui.morning,ui.draft_seed=nil,nil
        local w=ui.run.world
        if not ui.run.tower then TowerArt.reveal(w.scenery,w.copyhouse,w.distance.village) end
        notify("vow");menu("walk")
    end
    local promise=t("vow."..ui.vow..".promise").."\n"..t("price."..ui.price..".line")
    if ui.draft_seed then promise=promise.."\n\n"..fmt("campaign.seed",ui.draft_seed) end
    return t("oath.title"),promise,{
        button(t("do.vow_tower"),function() accept(GreatTower.version) end),link("case","do.reconsider"),
        button(t("do.vow"),function() accept(nil) end)}
end

function menus.window()
    local s=ui.run
    local village=t("place."..s.world.village)
    if GreatTower.inside(s) then
        village=Civilization.site_name(s.world,Overland.site(s.world,"parish"),t)
        local reading=fmt("land.outlook",Parish.tower_height,s.world.distance.sight/1000,s.world.distance.village/1000)
        return village,reading.."\n"..Notebook.history(s,t),
            {action("tower_shutters","do.shutters"),link("chronicle")}
    end
    return village,fmt("parish.outlook",Parish.tower_height, s.world.distance.village/1000).."\n"
        ..Notebook.history(s,t).."\n"..fmt("vow."..s.world.vow..".lead",village),
        {button(t("do.observe"),function() Practice.note(s,"observation",tostring(s.world.village)); Campaign.spend(s,60); commit(); notify("observed") end),
         link("armillary"),link("herbarium"),link("chronicle"),link("spell"),action("shutters"),link("monochord")}
end

function menus.hearth()
    if not ui.run then
        local morning=ui.morning
        local b=morning.life
        local options={}
        for _,id in ipairs({"wood","light","draft"}) do
            local fire_action=id
            options[#options+1]=button(t("do."..id),function()
                local message,seconds=Life.fire(b,morning.stock,fire_action)
                Life.spend(b,seconds,false)
                notify(message)
            end)
        end
        return t("loc.hearth"),fmt("hearth.body",b.fuel,morning.stock.wood,t(b.lit and "flame" or "embers"),
            t(b.draft and "open" or "closed")),options
    end
    if GreatTower.inside(ui.run) and ui.run.tower.floor==GreatTower.bedroom then
        local fire=ui.run.tower.bedfire
        return t("loc.hearth"),fmt("hearth.body",fire.fuel,ui.run.stock.wood,t(fire.lit and "flame" or "embers"),
            t(fire.draft and "open" or "closed")).."\n"..GreatTowerUI.flue(fire,t,fmt),{
            action("tower_fire","do.wood","wood"),action("tower_fire","do.light","light"),
            action("tower_fire","do.draft","draft"),action("tower_flue"),action("wait")}
    end
    local b=ui.run.life
    local body=fmt("hearth.body",b.fuel,ui.run.stock.wood,
        t(b.lit and "flame" or "embers"),t(b.draft and "open" or "closed"))
    local options={action("wood"),action("light"),action("draft"),action("wait"),link("tools"),link("controller")}
    if GreatTower.inside(ui.run) and ui.run.tower.floor==GreatTower.kitchen then
        body=body.."\n"..GreatTowerUI.flue(b,t,fmt)
        options[#options+1]=action("tower_flue")
    end
    return t("loc.hearth"),body,options
end

function menus.pantry()
    local s,b=ui.run,ui.run.life
    local body=fmt("pantry.body",Life.temperature(b.pot),b.pot.mass,s.stock.water,t(b.cooked and "cooked" or b.oats and "simmer" or "plain"))
    local liquid=Life.liquid(b.pot)
    body=body.."\n"..fmt("pantry.phase",1000*liquid,1000*(b.pot.mass-liquid))
    body=body.."\n"..fmt("pantry.cakes",(s.stock.oatcake_kg or 0)*1000)
    return t("loc.pantry"),body,{action("water"),action("snow"),action("grain"),action("wait"),action("eat"),action("drink"),action("lift_pot"),action("eat_cake"),link("serving"),action("drink_pot")}
end

function menus.bed()
    local b=ui.run.life
    local body=fmt("bed.body",b.hydration*100,b.nutrition*100,b.exposure*100,math.ceil(b.injury/3600))
    body=body.."\n"..fmt("care.read",t("wound."..(b.injury>0 and (b.wound or "strain") or "none")),
        (b.support or 0)/3600,ui.run.stock.linen,ui.run.stock.water*1000)
    return t("loc.bed"),body,{action("sleep"),action("wait"),link("folio"),action("dusk"),action("sunrise"),action("dress")}
end

function menus.bench()
    local s=ui.run
    return t("loc.bench"),fmt("bench.body",Life.temperature(s.kettle),s.life.charge/1000),
        {link("spell"),link("alchemy"),link("circle"),link("plate"),link("folio"),action("cover"),action("charge"),action("use_distillate"),link("workshop"),link("measure"),link("calorimeter")}
end

function menus.measure()
    local s,m=ui.run,ui.run.lab.measure
    local options={}
    for _,command in ipairs(Handling.commands(s)) do
        local c=command
        options[#options+1]=button(fmt(Handling.label(c),c.amount or 0),function() act("handle",c) end)
    end
    local mass=m.at=="pan" and m.tare_g+m.ml-(m.offset_g or 0) or 0
    return t("loc.measure"),fmt("measure.read",t("measure.at_"..m.at),m.ml,mass,m.stop_ml,s.stock.water*1000,s.batch.water*1000),options
end

function menus.folio()
    return t("loc.folio"),t("folio.body").."\n\n"..Notebook.cast_clue(ui.run,t,false),{action("quote","do.quote","folio")}
end

function menus.plate()
    return t("loc.plate"),Notebook.cast_clue(ui.run,t,true),{action("quote","do.quote","plate")}
end

function menus.spell()
    local s, opts=ui.run,{}
    if #s.spell<4 then
        for _,c in ipairs(World.classes) do
            local class=c
            append(opts,button(t("class."..class),function() ui.class=class; menu("parts") end))
        end
    end
    local pack=Packs.by_id[ui.cast_target]
    append(opts,pack and action(pack.id..".cast","do.cast",ui.cast_variant) or action("cast"))
    if #s.spell>0 then append(opts,button(t("do.undo"),function() table.remove(s.spell); commit() end)) end
    if #s.spell>1 then append(opts,link("reorder")) end
    local visible,distance,reason,aim
    if pack then visible,distance,reason,aim=pack.target(s,ui.cast_variant) else visible,distance,reason=Practice.target(s) end
    local reading=pack and pack.read_range and pack.read_range(s,ui.cast_variant,distance,aim,fmt,t)
        or fmt(pack and pack.id..".range" or "spell.range",distance)
    return t("loc.spell"),fmt("spell.body",seq_text(s),reading,t(reason or (visible and "visible" or "hidden"))),opts
end

function menus.reorder()
    local s=ui.run;local options={}
    for i,item in ipairs(s.spell) do
        local index=i
        append(options,button(fmt("sequence.label",i,t("class."..item.class),part(item.value)),
            function() ui.selected_part=index;menu("move_part") end))
    end
    return t("loc.reorder"),seq_text(s),options
end

function menus.move_part()
    local list=ui.run.spell;local i=ui.selected_part;local opts={}
    local function move(pos)
        local item=table.remove(list,i);table.insert(list,pos,item);commit();menu("reorder")
    end
    if i>1 then append(opts,button(t("do.move_earlier"),function() move(i-1) end)) end
    if i<#list then append(opts,button(t("do.move_later"),function() move(i+1) end)) end
    return part(list[i].value),seq_text(ui.run),opts
end

function menus.parts()
    local opts={}
    for _,v in ipairs(Packs.components(ui.run,ui.class)) do
        local component=v
        append(opts,button(part(component),function()
            append(ui.run.spell,{class=ui.class,value=component}); commit(); menu("spell")
        end))
    end
    return t("class."..ui.class),seq_text(ui.run),opts
end

function menus.alchemy()
    local s,b=ui.run,ui.run.batch
    local opts={link("samples"),action("prime"),action("connect"),action("collect"),action("swap"),
        action("mix","do.mix1",1),action("mix","do.mix2",2),action("shake"),action("redistil"),action("clean"),link("thermal"),link("gauge"),link("proof")}
    return t("loc.alchemy"),fmt("alchemy.body",b.mass*1000,b.collected[1]*1000,b.collected[2]*1000,
        b.receiver,b.turns,t(s.connected and "connected" or "disconnected")),opts
end

function menus.gauge()
    local b=ui.run.batch
    return t("loc.gauge"),fmt("gauge.read",b.receiver,b.collected[b.receiver]*1000),{action("swap")}
end

function menus.thermal()
    local s=ui.run;local b=s.batch;local jacket=s.lab.coolant
    local pressure,boil=Lab.conditions(s)
    local readings={fmt("thermal.read",pressure,boil,b.second_temp or b.temp,b.energy/1000,b.wood*1000,
        Life.temperature(jacket),(jacket.mass-Life.liquid(jacket))*1000,b.spill*1000,t("lamp."..s.lab.setting))}
    append(readings,fmt("clamp.read",t(s.lab.clamped and "fitted" or "loose"),(b.hand_spill or 0)*1000))
    if s.loan_record then
        local loan=s.loan_record
        append(readings,fmt("archive.loan_record",t("person."..loan.owner),loan.year,1+math.floor(loan.issued/86400),t("loan."..loan.condition)))
    end
    for _,lot in ipairs(b.lots) do
        local origin=lot.origin:find(".",1,true) and lot.origin or "lot."..lot.origin
        append(readings,fmt("lot.read",part(lot.material),t(lot.grade),lot.grams,t(origin)))
    end
    return t("loc.thermal"),table.concat(readings,"\n"),{action("lamp"),action("ice_jacket"),action("decant"),action("heat_measure"),action("pack_condenser"),action("clamp")}
end

function menus.samples()
    local opts={}
    for _,m in ipairs(World.materials) do
        for _,fine in ipairs({false,true}) do
            local material,high=m,fine
            local k=high and material.."_fine" or material
            append(opts,button(fmt("sample.label",part(material),t(high and "fine" or "common"),ui.run.stock[k]),
                function() act("sample",{material=material,high=high}); menu("alchemy") end))
        end
    end
    return t("loc.samples"),t("samples.body"),opts
end

function menus.circle()
    local s,opts=ui.run,{}
    for i=1,3 do
        local socket=i
        local glyph=s.circle[i]
        append(opts,button(fmt("circle.socket",i,glyph=="" and t("blank") or part(glyph)),
            function() ui.socket=socket; menu("glyphs") end))
    end
    append(opts,button(fmt("circle.bearing",t("bearing."..s.facing)),function() act("slate_turn") end))
    append(opts,action("ritual"));append(opts,link("slate"))
    local body=t("circle.body").."\n"..fmt("slate.target",Circle.distance(s))
    local steps=s.slate.impression
    if steps then body=body.."\n"..fmt("slate.impression",math.ceil(steps/2),math.floor(steps/2)) end
    return t("loc.circle"),body,opts
end

function menus.glyphs()
    local opts={}
    for _,v in ipairs(World.glyphs) do
        local glyph=v
        append(opts,button(part(glyph),function() act("place_glyph",{socket=ui.socket,glyph=glyph});menu("circle") end))
    end
    return t("loc.glyphs"),fmt("circle.place",ui.socket),opts
end

function menus.door()
    local s=ui.run
    return t("loc.door"),fmt("door.body",Parish.tower_height,s.world.distance.village/1000,Parish.duration(s,"village")/60),
        {button(t("do.depart"),function() travel(true) end),link("satchel")}
end
function menus.entrance()
    local s=ui.run
    return t("loc.entrance"),fmt("entrance.body",s.world.distance.village/1000,Parish.duration(s,"tower")/60),
        {button(t("do.return"),function() travel(false) end)}
end
function menus.bridge() return t("loc.bridge"),t("village.road"),{ui.shelf_link("bridge")} end
function menus.specimen() return t("loc.specimen"),t("specimen.body"),{action("gather"),link("routes"),link("satchel"),link("circle"),ui.shelf_link("bank"),action("divide_rhizome")} end
function menus.custodian()
    local s=ui.run
    local body=t("village.keeper").."\n"..t("village.ledger").."\n"..fmt("archive.where_tool",Archive.source_label(s.world.archive.condenser,t))
    body=body.."\n"..fmt("woodshed.read",Atlas.woodlot(s),s.field.logs or 0).."\n"..t("priority.door")
    body=body.."\n"..fmt("scribe.directions",t(s.world.copyhouse.x<0 and "map.w" or "map.e"),t("rival."..s.opponents[1].id))
    return t("person."..s.world.witness),body,{action("borrow"),link("register"),action("trade"),link("patternbook"),
        link("delegation"),link("chronicle"),ui.shelf_link("keeper"),action("return_loan"),action("woodlot"),link("proof_card")}
end

function menus.register()
    local s=ui.run
    if Archive.owner(s) then
        return t("loc.register"),fmt("archive.loan",t("rival."..s.manuscript.owner),Archive.source_label(s.world.archive.backup,t)),
            {action("clerk_copy","do.clerk_copy","keeper")}
    end
    local text=Notebook.still_clue(s,t).."\n\n"..Notebook.circle_clue(s,t)
    if s.manuscript.rubbing then text=text.."\n"..fmt("archive.fee",s.manuscript.fee,s.manuscript.relationship) end
    if s.manuscript.owner~=0 then
        text=fmt("scribe.personal_copy",t("rival."..s.manuscript.owner)).."\n"..text
        return t("loc.register_copy"),text,{action("quote","do.quote","register")}
    end
    return t("loc.register"),text,{action("quote","do.quote","register")}
end

function menus.journal()
    local s=ui.run
    local count=Notebook.count(s)+2
    local per_page=3
    local last=math.max(1,math.ceil(count/per_page))
    ui.page=math.min(last,ui.page)
    local lines={}
    for i=(ui.page-1)*per_page+1,math.min(ui.page*per_page,count) do
        if i==1 then append(lines,t("vow."..s.world.vow..".promise"))
        elseif i==2 then append(lines,Notebook.history(s,t))
        else
            local entry=Notebook.recent(s,i-2,eng.save)
            append(lines,entry and fmt("note.line",math.floor(entry.seconds/86400)+1,Notebook.title(entry,t),Notebook.reading(entry,t)) or t("note.damaged"))
        end
    end
    local opts={}
    if ui.page<last then append(opts,button(t("do.nextpage"),function() ui.page=ui.page+1 end)) end
    if ui.page>1 then append(opts,button(t("do.prevpage"),function() ui.page=ui.page-1 end)) end
    if s.experiments and #s.experiments>0 then append(opts,link("compare")) end
    append(opts,button(t("do.save"),function() if commit() then notify("saved") end end))
    return t("loc.journal"),table.concat(lines,"\n\n"),opts
end

function menus.compare()
    local readings={}
    for _,entry in ipairs(ui.run.experiments) do
        append(readings,Notebook.title(entry,t).."\n"..Notebook.reading(entry,t))
    end
    return t("loc.compare"),table.concat(readings,"\n\n"),{}
end
function menus.map()
    local map,readings=Survey.read(ui.run,ui,t)
    return t("loc.map"),readings,{},map
end
function menus.help() return t("loc.help"),t("help.body"),{} end
function menus.working()
    local p=ui.run.pending
    local journey=ui.run.parish_journey
    if journey then
        return t("loc.parish_travel"),fmt("parish.working",journey.metres/1000,(p.total-p.remaining)/60,p.total/60),{}
    end
    if p.message=="tower_travel" then
        local route=ui.run.tower.route
        return t("loc.tower_index"),fmt("tower.route_progress",t("floor."..GreatTower.floors[route.floor][1]),
            route.metres,p.total-p.remaining,p.total),{}
    end
    return t("loc.working"),fmt("working.body",math.floor((p.total-p.remaining)/60),math.ceil(p.total/60)),{}
end
function menus.death()
    return t("death.title"),t("death.body"),{button(t("do.rebegin"),function() ui.new_game() end)}
end

local back_to={price="case",oath="price",parts="spell",spell="bench",alchemy="bench",
    proof="alchemy",proof_card="custodian",calorimeter="bench",measure="bench",serving="pantry",samples="alchemy",thermal="alchemy",gauge="alchemy",glyphs="circle",circle="bench",plate="bench",register="custodian",
    chord_length="monochord",chord_lever="monochord",chord_work="monochord",chord_first="chord_work",chord_second="chord_work",chord_leaf="scriptorium",
    moon_sky="moon_staff",moon_table="armillary",star_sight="armillary",star_chart="star_sight",star_hour="star_sight",star_dec="star_sight",clockwork="star_sight",
    star_first="clockwork",star_second="clockwork",star_drawing="patternbook",armillary="window",herbarium="window",drawers="herbarium",plates="fabricate",workshop="bench",fabricate="workshop",inscribe="fabricate",
    tools="workshop",controller="hearth",summon="workshop",spirits="summon",boundaries="summon",patternbook="custodian",
    routes="specimen",scout_routes="routes",delegation="custodian",gate_signs="r_gate",travellers="r_gate",slate="circle",slate_socket="slate",
    reorder="spell",move_part="reorder",compare="journal"}

ObservatoryUI.attach(menus,ui,t,fmt,link,action,button,menu,act)
ScriptoriumUI.attach(menus,ui,t,fmt,link,action,button,menu,act)
StairUI.attach(menus,ui,t,fmt,action,button,enter_stair,travel)
Lunar.attach(menus,ui,t,fmt,link,action,button,act)
Priority.attach(menus,ui,t,fmt,action)
WorkshopUI.attach(menus,ui,t,fmt,link,action,button,menu,act,commit)
WayUI.attach(menus,ui,t,fmt,link,action,button,menu,act,back_to)
InkUI.attach(menus,ui,t,fmt,link,action,button,menu,act,back_to)
Proof.attach(menus,ui,t,fmt,action)
CircleUI.attach(menus,ui,t,fmt,link,action,button,menu)
AtlasUI.attach(menus,ui,t,fmt,link,action,button,menu,act)
ArchiveUI.attach(menus,ui,t,fmt,link,action,button,menu)
for _,pack in ipairs(Packs.ordered) do
    if pack.attach then pack.attach(menus,ui,t,fmt,link,action,button,menu,back_to) end
end
GreatTowerUI.attach(menus,ui,t,fmt,link,action,button,menu)
CivilizationUI.attach(menus,ui,t,fmt,link,action,button)

function ui.choose(index)
    local job=RealmArt.transfer
    if job then
        if job.failed and (index==1 or index==-7) then
            job.failed=false;job.attempt=job.attempt+1;return true
        end
        return false
    end
    if ui.run and ui.run.pending then
        if index~=-2 or ui.run.pending.message~="tower_travel" or not ui.run.tower.route.legs then return false end
        GreatTower.interrupt(ui.run)
        read_pose(ui.run);commit();menu("walk")
        return true
    end
    if index==-2 then
        if ui.mode=="death" then return false end
        local parent=(ui.mode=="circle" and ui.circle_origin) or (ui.mode=="spell" and ui.spell_origin)
            or (ui.mode=="monochord" and ui.chord_origin) or (ui.mode=="shelf" and ui.shelf_parent) or (ui.mode=="register" and ui.register_origin) or back_to[ui.mode]
        if type(parent)=="function" then parent=parent() end
        menu(parent or "walk"); return true
    end
    if index==-3 and ui.run and not ui.run.life.dead then menu("journal"); return true end
    if index==-8 and ui.run and not ui.run.life.dead then menu("map"); return true end
    if index==-4 and ui.mode~="death" then menu("help"); return true end
    if index==-1 and ui.mode=="walk" then interact(); return true end
    local _,_,opts=menus[ui.mode]()
    if index==-5 or index==-6 then
        if #opts>0 then ui.focus=(ui.focus-1+(index==-6 and 1 or -1))%#opts+1 end
        return true
    end
    if index==-7 then index=ui.focus end
    if index<1 or not opts[index] then return false end
    ui.notice=""; opts[index].fn()
    return true
end

function ui.view()
    local job=RealmArt.transfer
    if job then
        local s=ui.run
        return {mode="terrain",panel=true,place=t("terrain.parish"),title=t("terrain.title"),
            body=t(job.failed and "terrain.failed" or "terrain.loading"),options=job.failed and {t("web.retry")} or {},
            focus=1,notice="",status=progress(s),alive=not s.life.dead,revision=s.rev,checkpoint_slot=ui.saved_slot,
            world_seed=s.world.seed,
            terrain={names=job.names,attempt=job.attempt,failed=job.failed,invalid=job.invalid}}
    end
    local title,body,items,map=menus[ui.mode]()
    local labels={}
    for i,item in ipairs(items) do labels[i]=item.text end
    local s=ui.run
    local place=t(Survey.place(s))
    local notice=ui.notice
    if ui.mode=="walk" and s and s.land and s.land.wading then
        notice=t(s.land.flooded and "msg.region_flooded" or "msg.ford_wade")
    end
    if ui.mode=="walk" and ui.land_destination and Overland.active(s) and not s.land.room
        and (notice=="" or notice==t("msg.inspect_nearby")) then
        local goal=ui.land_destination
        local x,z,metres
        if goal.frontier then x,z,metres=Trail.direction(s,goal.frontier,goal.scout,goal.homeward)
        elseif goal.survey then x,z,metres=Overland.road_direction(s,goal.survey)
        else x,z,metres=Overland.direction(s,goal.id) end
        local name=goal.name or t(goal.label)
        if metres==0 then notice=fmt("tower.at_destination",name)
        elseif x then
            local cx,cz=Overland.position(s)
            notice=fmt("land.road_direction",name,t("map."..Survey.bearing(x-cx,z-cz)),metres/1000)
        end
    elseif ui.mode=="walk" and ui.tower_destination and GreatTower.inside(s)
        and (notice=="" or notice==t("msg.inspect_nearby")) then
        local destination=ui.tower_destination
        local tower=s.tower
        local name=t("floor."..GreatTower.floors[destination][1])
        local door,up=GreatTower.next_door(s,destination)
        if tower.floor==destination and not tower.flight then
            notice=fmt("tower.at_destination",name)
        elseif door then
            local x,z=door.x-ui.x,door.z-ui.z
            notice=fmt(tower.flight and "tower.flight_destination" or "tower.door_destination",
                name,door.lane,t("map."..Survey.bearing(x,z)),math.sqrt(x*x+z*z),
                t(up and "tower.route_up" or "tower.route_down"))
        else
            local barred=GreatTower.door(tower.floor,1,destination>tower.floor)
            if barred then
                local x,z=barred.x-ui.x,barred.z-ui.z
                notice=fmt("tower.barred_directions",name,t("map."..Survey.bearing(x,z)),math.sqrt(x*x+z*z))
            else notice=fmt("tower.destination_barred",name) end
        end
    end
    if ui.mode=="walk" and #items>0 and notice==t(s and "msg.inspect_nearby" or "msg.inspect_keepsake") then notice="" end
    if ui.inspection_blocked==ui.mode then body=body.."\n"..t("tower.inspection_reach") end
    return {mode=ui.mode,panel=ui.mode~="walk",place=place,title=title,body=body,map=map,
        handling=ui.mode=="measure" and s.lab.measure.ledger or nil,
        options=labels,focus=ui.focus,notice=notice,status=s and progress(s) or t("dawn"),
        toolbar=ui.mode~="working" and ui.mode~="death" and {back=t("web.back"),journal=t("web.journal"),map=t("web.map"),help=t("web.help")} or nil,
        alive=s and not s.life.dead or false, fire=s and s.life.lit or false,
        hint=not s and t("help.start") or "",revision=s and s.rev or 0,checkpoint_slot=s and ui.saved_slot or nil,
        world_seed=s and s.world.seed or nil,draft_seed=ui.draft_seed}
end

function ui.snapshot() return Codec.json(ui.view()) end

function ui.init()
    ui.draft_seed,ui.launch_seed=ui.launch_seed,nil
    ui.run,ui.saved_slot=Campaign.resume(eng.save)
    if ui.draft_seed then ui.run,ui.saved_slot=nil,nil end
    reset_view()
    local s=ui.run
    local marks=s and s.tower and s.tower.experiments
    ui.freight_bell=marks and marks.bell_rung
    ui.morning=nil
    if not s then begin_morning() end
    TowerArt.build()
    ObservatoryArt.build()
    LunarArt.build()
    InstrumentArt.build()
    if s and not s.life.dead then
        if not s.tower then TowerArt.reveal(s.world.scenery,s.world.copyhouse,s.world.distance.village) end
        if region(s) then RealmArt.show(s.field.kind,s.field.axis,s.world.scenery,s.field.level,s.field.hell) end
        if s.field.kind~="realm" then TowerArt.solar(s.world,s.life.seconds,true) end
        read_pose(s)
    end
    menu(s and s.life.dead and "death" or "walk")
    eng.xr.set_mode("first_person")
    if s and not s.life.dead and s.field.companion then RealmArt.guide(s,ui.x,ui.z,0) end
    ui.camera()
end

local function lens_pose(x,y,z,tx,ty,tz)
    local dx,dy,dz=tx-x,ty-y,tz-z
    return {x,y,z,math.deg(math.atan2(dy,math.sqrt(dx*dx+dz*dz))),math.deg(math.atan2(-dx,-dz))}
end

local function inspection_pose(s,floor)
    local index=s.tower.floor
    if s.tower.flight or s.tower.gallery_step then return end
    if index==GreatTower.stillhouse and ui.mode=="gauge" then
        local receiver=s.batch.receiver
        return "receiver/"..receiver,lens_pose(InstrumentArt.receiver_view(receiver,floor))
    end
    if (index==GreatTower.stillhouse or index==8) and ui.mode=="proof" and s.lab.proof.where=="bench" then
        local target=s.lab.proof.target
        return "proof/"..target,lens_pose(InstrumentArt.proof_view(target,floor))
    end
    if index==16 and (ui.mode=="star_sight" or ui.mode=="star_hour" or ui.mode=="star_dec") then
        ObservatoryArt.sync(s)
        return "eyepiece",lens_pose(ObservatoryArt.view())
    end
end

local function lean_camera(s,floor,y,pocket)
    local tag,target=inspection_pose(s,floor)
    if target and (math.abs(target[2]-y)>.62 or not GreatTower.lean_clear(s,ui.x,ui.z,target[1],target[3])) then
        ui.inspection_blocked=ui.mode
        tag,target=nil,nil
    end
    local lean=ui.lean
    if lean and (lean.floor~=s.tower.floor or s.tower.flight or s.tower.gallery_step) then lean=nil end
    if not target and not lean then return false end
    local body={ui.x,y,ui.z,ui.pitch,ui.yaw}
    if not lean or lean.tag~=tag then
        lean={tag=tag,from=lean and lean.current or body,started=ui.elapsed,floor=s.tower.floor}
        ui.lean=lean
    end
    local phase=math.min(1,(ui.elapsed-lean.started)/.28)
    if phase==1 and not target then return false end
    target=target or body
    local f=phase*phase*(3-2*phase)
    local from=lean.from
    local yaw=((target[5]-from[5]+180)%360)-180
    lean.current={from[1]+(target[1]-from[1])*f,from[2]+(target[2]-from[2])*f,
        from[3]+(target[3]-from[3])*f,from[4]+(target[4]-from[4])*f,from[5]+yaw*f}
    local p=lean.current
    eng.camera.set(p[1],p[2],p[3],p[4],p[5],0,pocket)
    return true
end

function ui.camera()
    local s=ui.run
    ui.inspection_blocked=nil
    GreatTowerArt.sync(s or ui.morning)
    OverlandArt.sync(s)
    GreatTowerArt.draw_gate(s)
    if Hell.active(s) then RealmArt.sync_passages(s) end
    if ui.morning then
        eng.camera.set(ui.x,1.62,ui.z,ui.pitch,ui.yaw,0,GreatTowerArt.pocket())
        return
    end
    local tower=GreatTower.inside(s)
    if tower or Overland.active(s) then
        local floor=Practice.floor_height(s,ui.x,ui.z)
        local y=floor+1.62+FieldMagic.height(s)
        local pocket=tower and GreatTowerArt.pocket() or OverlandArt.pocket()
        if tower and not eng.xr.is_active() and lean_camera(s,floor,y,pocket) then return end
        ui.lean=nil
        eng.camera.set(ui.x,y,ui.z,ui.pitch,ui.yaw,0,pocket)
        return
    end
    ui.lean=nil
    if s and not eng.xr.is_active() then
        if not s.outside and not s.stair and (ui.mode=="circle" or ui.mode=="slate" or ui.mode=="slate_socket" or ui.mode=="glyphs") then
            InstrumentArt.read_slate();return
        end
        if InkArt.inspect(s,ui.mode) then return end
        for _,pack in ipairs(Packs.ordered) do
            if pack.inspect and pack.inspect(s,ui.mode) then return end
        end
    end
    if s and s.stair and ui.mode:sub(1,4)=="way_" and not eng.xr.is_active() then WayArt.inspect(s);return end
    if s and ui.mode=="proof" and s.lab.proof.where=="bench" and not eng.xr.is_active() then InstrumentArt.read_proof(s.lab.proof.target);return end
    if ui.mode=="gauge" and not eng.xr.is_active() then InstrumentArt.read_receiver(s.batch.receiver);return end
    if ui.mode=="moon_sky" and not eng.xr.is_active() then LunarArt.look_sky(s,ui);return end
    if ui.mode=="monochord" and s.scriptorium.where=="bench" and not eng.xr.is_active() then TowerArt.sight_chord();return end
    if ui.mode=="moon_staff" and not eng.xr.is_active() then TowerArt.sight_rule(s);return end
    if ui.mode=="moon_table" and not eng.xr.is_active() then LunarArt.look();return end
    if (ui.mode=="star_sight" or ui.mode=="star_hour" or ui.mode=="star_dec") and not eng.xr.is_active() then
        ObservatoryArt.look();return
    end
    local floor=Practice.floor_height(s,ui.x,ui.z)
    eng.camera.set(ui.x,floor+1.62+FieldMagic.height(s),ui.z,ui.pitch,ui.yaw,0,s and s.stair and StairArt.pocket() or TowerArt.view_pocket(s))
end

function ui.look(dx,dy)
    if ui.mode~="walk" or RealmArt.transfer then return end
    local yaw,pitch=ui.yaw-dx,math.max(-80,math.min(80,ui.pitch-dy))
    if ui.yaw==yaw and ui.pitch==pitch then return end
    ui.yaw,ui.pitch=yaw,pitch
    if ui.run then ui.run.yaw,ui.run.pitch=yaw,pitch;ui.dirty=true end
end

function ui.flush()
    return not ui.dirty or commit()
end

function ui.ray(x,z,dx,dz)
    local c,s=math.cos(math.rad(ui.yaw)),math.sin(math.rad(ui.yaw))
    local length=math.max(0.001,math.sqrt(dx*dx+dz*dz))
    ui.point={ui.x+c*x+s*z,ui.z-s*x+c*z,(c*dx+s*dz)/length,(-s*dx+c*dz)/length}
end

local function account_move(s,ox,oz,previous_y,dt)
    if s.x~=ui.x or s.z~=ui.z or s.yaw~=ui.yaw or s.pitch~=ui.pitch then ui.dirty=true end
    s.x,s.z,s.yaw,s.pitch=ui.x,ui.z,ui.yaw,ui.pitch
    local dy=Practice.floor_height(s,ui.x,ui.z)+FieldMagic.height(s)-previous_y
    local travelled=math.sqrt((ui.x-ox)^2+(ui.z-oz)^2+dy*dy)
    local mark=GreatTower.chalk_step(s,ox,oz,ui.x,ui.z)
    if mark then notify(mark);ui.dirty=true end
    FieldMagic.moved(s,travelled)
    ui.footsteps=ui.footsteps+travelled
    if not FieldMagic.flying(s) then ui.hover_seconds=0
    elseif travelled==0 then ui.hover_seconds=ui.hover_seconds+dt end
    local hover=ui.hover_seconds>=1
    if ui.footsteps>=1 or (travelled==0 and ui.footsteps>0) or hover then
        local measured=GreatTower.inside(s) or Overland.active(s)
        local seconds=measured and GreatTower.walk_seconds(s,ui.footsteps) or ui.footsteps*(s.outside and 4 or 1)
        if hover then seconds=seconds+ui.hover_seconds;ui.hover_seconds=0;ui.dirty=true end
        Campaign.spend(s,seconds)
        if s.x~=ui.x or s.z~=ui.z then read_pose(s);ui.dirty=true end
        ui.distance_since_save=ui.distance_since_save+ui.footsteps
        ui.footsteps=0
        if s.life.dead then commit();menu("death")
        elseif ui.distance_since_save>=20 then commit() end
    end
end

local function recenter(s)
    if Atlas.walk_frontier(s) then ui.dirty=true end
    if Overland.active(s) and Overland.rebase(s) then read_pose(s);ui.dirty=true end
end

local function steer(yaw,pitch,speed,dt)
    if not eng.xr.is_active() then return eng.camera.fps_steer(yaw,pitch,speed,dt) end
    local x,z=ui.xr_side or 0,ui.xr_forward or 0
    local length=math.sqrt(x*x+z*z)
    if length<=.24 then return yaw,pitch,0,0 end
    local scale=speed*.65*dt*(math.min(length,1)-.24)/(.76*length)
    local a=math.rad(yaw)
    return yaw,pitch,(math.cos(a)*x+math.sin(a)*z)*scale,(-math.sin(a)*x+math.cos(a)*z)*scale
end

function ui.update(dt)
    if RealmArt.transfer then return end
    ui.elapsed=ui.elapsed+dt
    local s=ui.run
    Overland.advance_gate(s,dt)
    if Overland.advance_doors(s,dt) then ui.dirty=true end
    if GreatTower.advance_doors(s,dt) then ui.dirty=true end
    if s and s.pending then
        local p=s.pending
        if p.message=="tower_travel" and eng.input.pressed("back") then ui.choose(-2);return end
        local slice=900
        if p.message=="tower_travel" then slice=math.max(1,dt*360)
        elseif p.message=="land_travel" then slice=300 end
        Campaign.continue(s,slice);ui.dirty=true
        if not s.pending then
            if p.message=="parish_travel" or p.message=="field_cast" or p.message=="tower_travel"
                or p.message=="land_travel" then read_pose(s) end
            if p.message~="ritual_ok" or not s.life.dead then
                notify(p.message)
                if p.message=="ritual_ok" and Sounds.magic_resonance then eng.audio.play(Sounds.magic_resonance) end
            end
            menu(s.life.dead and "death" or p.return_to or "walk");commit()
        end
    elseif eng.input.pressed("back") then ui.choose(-2)
    elseif eng.input.pressed("read_help") then ui.choose(-4)
    elseif eng.input.pressed("journal") then ui.choose(-3)
    elseif eng.input.pressed("read_map") then ui.choose(-8)
    elseif ui.mode=="walk" then
        if eng.input.pressed("interact") or eng.input.pressed("fire") then ui.choose(-1) end
        if ui.mode=="walk" then
            local turn=(eng.input.down("look_left") and 1 or 0)-(eng.input.down("look_right") and 1 or 0)
            ui.yaw=ui.yaw+turn*dt*75
            local tilt=(eng.input.pressed("look_up") and 1 or 0)-(eng.input.pressed("look_down") and 1 or 0)
            ui.pitch=math.max(-80,math.min(80,ui.pitch+tilt*15))
            local speed=s and Life.trail_speed(s.life)*2*FieldMagic.speed(s) or 2.7
            if Ford.immersed(s) then speed=speed*.42 end
            local step=math.min(dt,0.06)
            local yaw,pitch,dx,dz=steer(ui.yaw,ui.pitch,speed,step)
            ui.yaw,ui.pitch=yaw,pitch
            local ox,oz=ui.x,ui.z
            if Ford.wade(s,step) then ui.dirty=true end
            local previous_y=Practice.floor_height(s,ox,oz)+FieldMagic.height(s)
            local circle=s and s.field.level
            local changed,landing=FieldMagic.motion(s,step)
            if changed then ui.dirty=true end
            if landing then notify(landing) end
            local function clear(x,z) return Stride.walk(s or ui.morning,ui.x,ui.z,x,z) end
            if clear(ui.x+dx,ui.z) then ui.x=ui.x+dx end
            if clear(ui.x,ui.z+dz) then ui.z=ui.z+dz end
            if s then
                if Hell.active(s) and circle~=s.field.level then
                    RealmArt.show("realm","hell",s.world.scenery,s.field.level,s.field.hell)
                end
                account_move(s,ox,oz,previous_y,step)
                recenter(s)
                local goal=ui.land_destination
                if goal and goal.exit and Overland.active(s) and not s.land.room then
                    goal.survey=Overland.select_road(s,goal.id,goal.exit)
                    goal.exit=nil
                end
                if landing and ui.dirty and not s.life.dead then commit() end
            end
        end
    elseif eng.input.pressed("next") then ui.choose(-6)
    elseif eng.input.pressed("previous") then ui.choose(-5)
    elseif eng.input.pressed("confirm") then ui.choose(-7) end
    ui.camera()
    local pot=s and s.life.pot
    local ice_share=pot and pot.mass>0 and 1-Life.liquid(pot)/pot.mass or 0
    local fire=s and s.life or ui.morning and ui.morning.life
    TowerArt.update(fire and fire.lit or false,ui.elapsed,pot and pot.mass or .25,ice_share)
    if s and not s.life.dead and not region(s) then
        TowerArt.shutters(s.life.shutters);TowerArt.solar(Overland.sky_world(s),s.life.seconds)
        if not s.tower then
            TowerArt.wood_stack(Atlas.woodlot(s));TowerArt.guild_seal(s.priority.first)
            TowerArt.shadow_rule(s);TowerArt.scribe(s)
        end
    elseif s and not s.life.dead and s.field.kind~="realm" then TowerArt.solar(s.world,s.life.seconds) end
    StairArt.sync(s,ui.elapsed)
    WayArt.sync(s,ui)
    InkArt.sync(s)
    InstrumentArt.sync(s,ui.elapsed)
    ObservatoryArt.sync(s)
    LunarArt.sync(s,ui)
    RealmArt.guide(s,ui.x,ui.z,dt)
    Packs.scene(s,ui)
    if region(s) and RealmArt.update then RealmArt.update(ui.elapsed) end
    ui.wind=ui.wind-dt
    if ui.wind<=0 then
        if region(s) and s.field.kind=="realm" then
            local periods={heaven=6,hell=6.25,order=6,chaos=7.5,magic=7,mundane=6.5}
            eng.audio.play(Sounds["realm_"..s.field.axis]);ui.wind=periods[s.field.axis]
        elseif GreatTower.inside(s) then
            local h=s.tower
            if h.floor>=GreatTower.foot and not h.flight and (h.floor~=GreatTower.bedroom or not h.bedfire.shutters) then
                eng.audio.play(Sounds.winter_wind,0,GreatTower.base(h.floor)+1.52,-GreatTower.inner(h.floor))
            end
            ui.wind=8
        else eng.audio.play(Sounds.winter_wind); ui.wind=8 end
    end
    local tower_fire=GreatTower.inside(s) and GreatTower.visible_fire(s)
    if tower_fire or (s and not s.tower and s.life.lit and not s.outside) then
        ui.crackle=ui.crackle-dt
        if ui.crackle<=0 then
            eng.audio.play(Sounds.hearth_crackle,-3.2,(tower_fire and GreatTower.base(tower_fire) or 0)+.7,-.7)
            ui.crackle=5.5
        end
    end
    local marks=s and s.tower and s.tower.experiments
    if marks and marks.bell_rung and ui.freight_bell~=marks.bell_rung then
        ui.freight_bell=marks.bell_rung
        if GreatTower.inside(s) and s.tower.floor==17 then
            eng.audio.play(Sounds.magic_resonance,4,GreatTower.base(17)+1.22,-4)
        end
    end
end
