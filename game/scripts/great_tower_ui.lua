-- SPDX-License-Identifier: MIT
GreatTowerUI={}

function GreatTowerUI.flue(fire,t,fmt)
    local flue=fire.flue
    return fmt("tower.flue_reading",t(flue.open and "open" or "closed"),flue.vented,flue.air)
end

function GreatTowerUI.attach(m,ui,t,fmt,link,action,button,menu)
    local T,H=GreatTower,TowerHouse
    local function level(i) return t("floor."..T.floors[i][1]) end
    local function read(id,body,options)
        m[id]=function()
            return t("loc."..id),body(),options and options() or {}
        end
    end
    local function description(id) return function() return t("tower."..id) end end
    local function stair_action(id,door)
        local label=T.door_barred(ui.run,door) and "do.open_stair_door" or "do.bar_stair_door"
        return action("tower_bar",label,id)
    end

    for lane=1,2 do
        for _,up in ipairs({true,false}) do
            local id="tower_stair_"..lane..(up and "_up" or "_down")
            local direction=up and 1 or -1
            read(id,function()
                local s=ui.run
                local i=s.tower.floor+direction
                return fmt("tower.stair",level(i),T.floors[i][2]).."\n"..t("tower.walk_stair")
            end,function()
                local s=ui.run
                return {stair_action(id,T.door(s.tower.floor,lane,up)),link("tower_index")}
            end)
        end
    end
    read("tower_landing",function()
        local s=ui.run
        local _,i=T.landing(s)
        return fmt("tower.stair",level(i),T.floors[i][2]).."\n"..t("tower.walk_stair")
    end,function() return {stair_action("tower_landing",T.landing(ui.run))} end)

    for _,rooms in pairs(TowerRooms.layouts) do
        for _,room in ipairs(rooms) do
            local name=room.name
            local id=name.."_door"
            local function opened()
                local s=ui.run
                local _,open=TowerRooms.position(s,TowerRooms.find(s,id))
                return open
            end
            read(id,function()
                return fmt("tower.room_door",t("loc."..name),t(opened() and "open" or "closed"))
            end,function()
                return {action("tower_room_door",opened() and "do.close_room_door" or "do.open_room_door",id)}
            end)
        end
    end

    read("tower_index",function()
        local s=ui.run
        local i=s.tower.floor
        return fmt("tower.level_reading",level(i),T.floors[i][2],H.temperature(s)).."\n"..t("tower.choose_destination")
    end,function()
        local options={}
        for i=1,#T.floors do
            if i~=ui.run.tower.floor then
                local destination=i
                options[#options+1]=button(level(i),function()
                    ui.tower_destination=destination
                    ui.notice=""
                    menu("walk")
                end)
            end
        end
        if ui.tower_destination then
            options[#options+1]=button(t("do.clear_destination"),function()
                ui.tower_destination=nil
                menu("walk")
            end)
        end
        return options
    end)
    local map=m.map
    function m.map()
        local title,body,options,chart=map()
        if T.inside(ui.run) and not ui.run.tower.flight then options[#options+1]=link("tower_index") end
        if Overland.active(ui.run) then options[#options+1]=link("land_routes") end
        return title,body,options,chart
    end

    local function gate_action()
        return action("operate_gate",ui.run.tower.gate and "do.close_gate" or "do.open_gate")
    end
    read("tower_gate",function()
        local s=ui.run
        return fmt("tower.gate_reading",s.world.distance.village/1000,Parish.duration(s,"village")/60)
    end,function()
        return {gate_action(),link("satchel"),link("tower_index")}
    end)
    read("land_gate",description("land_gate"),function() return {gate_action(),link("land_routes")} end)
    read("land_routes",function()
        local receipt=ui.run.land_receipt
        local routes=t("tower.land_routes")
        if receipt then
            return routes.."\n"..fmt("land.last_route",receipt.metres,
                t(receipt.surveyed and "land.surveyed_route" or "land.open_ground"),receipt.seconds/60)
        end
        return routes
    end,function()
        local function destination(label,id,name)
            return button(name or t(label),function()
                local s=ui.run
                local exit=s.land.physical and Overland.indoor_building(s)
                ui.land_destination={label=label,id=id,name=name,exit=exit,survey=Overland.select_road(s,id)}
                ui.notice=""
                menu("walk")
            end)
        end
        local options={destination("loc.land_gate","gate")}
        for _,site in ipairs(ui.run.world.landscape.places) do
            options[#options+1]=destination("loc.land_"..site.id,site.id)
        end
        local court=Polities.known_seat(ui.run)
        if court and court.road then
            options[#options+1]=destination("loc.land_remote",court.id,fmt("polity.seat",t("history.place."..court.name)))
        end
        for _,place in ipairs(Overland.district_destinations(ui.run)) do
            local site=place.site
            if not court or court.id~=site.id then
                local name=fmt("land.district_destination",t("history.place."..site.name),site.dx,site.dz)
                options[#options+1]=destination("loc.land_remote",site.id,name)
            end
        end
        options[#options+1]=link("routes")
        if ui.land_destination then
            options[#options+1]=button(t("do.clear_destination"),function()
                ui.land_destination=nil
                menu("walk")
            end)
        end
        options[#options+1]=action("land_parcel","do.land_drop",true)
        return options
    end)
    read("land_remote",function()
        local plan=Overland.remote(ui.run)
        return fmt("land.settlement",t("land.layout."..plan.style),plan.households)
    end)
    read("land_hall_exit",description("land_hall_exit"))
    for _,id in ipairs({"parish_hall_door","land_hall_door","land_ward_door"}) do
        read(id,description(id),function()
            local building=Overland.near_door(ui.run,2.16)
            if not building then return {} end
            local _,open=Overland.door_position(ui.run,building)
            local label=building.ward and (open and "do.close_ward" or "do.open_ward")
                or (open and "do.close_hall" or "do.open_hall")
            return {action("operate_hall",label)}
        end)
    end
    read("land_parcel",description("land_parcel"),function()
        return {action("land_parcel","do.land_pickup",false)}
    end)
    read("millrace_mark",function()
        local _,_,remaining=Millrace.read(ui.run)
        if remaining>0 then return fmt("millrace.active",math.ceil(remaining)) end
        return t("millrace.mark")
    end,function()
        local options={link("field_journal")}
        if Millrace.deadline(ui.run) then options[#options+1]=action("wait") end
        return options
    end)
    read("millrace_intake",function()
        local water=Millrace.read(ui.run)
        return fmt("millrace.intake",water/1000)
    end)
    read("millrace_meadow",function()
        local _,water,_,total=Millrace.read(ui.run)
        return fmt("millrace.meadow",water/1000,total/1000)
    end)
    read("land_rival",description("land_rival"),function() return {action("history_rival")} end)
    for _,id in ipairs({"parish","market","capital","port","province"}) do
        local site=id
        read("land_"..site,function()
            local plan=Overland.site(ui.run.world,site)
            return fmt("land.settlement",t("land.layout."..plan.style),plan.households)
        end,function()
            if ui.run.land.room then return {} end
            return {link("land_routes")}
        end)
    end
    read("practice_screen",function() return t(ui.run.covered and "hidden" or "visible") end,
        function() return {action("cover")} end)
    read("lab_fire",function()
        local fire=ui.run.tower.furnace
        return fmt("hearth.body",fire.fuel,ui.run.stock.wood,t(fire.lit and "flame" or "embers"),
            t(fire.draft and "open" or "closed")).."\n"..GreatTowerUI.flue(fire,t,fmt)
    end,function()
        return {action("tower_lab_fire","do.wood","wood"),action("tower_lab_fire","do.light","light"),
            action("tower_lab_fire","do.draft","draft"),action("tower_flue"),action("wait")}
    end)
    read("wash",function()
        local s=ui.run
        local wash=s.tower.bath
        local tank=s.tower.waterworks
        return fmt("tower.mixed_water",wash.cold,wash.hot,H.bath_temperature(s),wash.waste).."\n"..
            fmt("tower.pipe_reading",tank.kitchen,tank.bath,t(tank.valve and "open" or "closed"),tank.raised,tank.work).."\n"..
            fmt("tower.rinse_reading",tank.rinse)
    end,function()
        return {action("tower_wash","do.bath_cold","cold"),action("tower_wash","do.bath_hot","hot"),
            action("tower_wash","do.bath_pipe_cold","pipe_cold"),action("tower_wash","do.bath_pipe_hot","pipe_hot"),
            action("tower_water_valve"),action("tower_wash","do.tower_rain_rinse","rain"),
            action("tower_wash","do.bath_wash","wash"),action("wait")}
    end)
    read("infirmary",function()
        local body=ui.run.life
        return fmt("care.read",t("wound."..(body.injury>0 and (body.wound or "strain") or "none")),
            (body.support or 0)/3600,ui.run.stock.linen,ui.run.stock.water*1000)
    end,function() return {action("dress"),action("wait")} end)
    read("kitchen_table",description("kitchen_table"),function()
        return {action("eat"),action("drink"),action("tower_load_tray")}
    end)
    local function freight_read(leg)
        local s=ui.run
        local rig=s.tower.freight
        local reading=fmt("tower.hoist_reading",TowerHouse.cage_height(s,leg)+Parish.tower_height,
            rig.reserve_j/1000,rig.worked_j/1000,rig.trips)
        local d=s.tower.delivery
        if d then
            reading=reading.."\n"..fmt("tower.parcel_reading",d.id,d.kg,t("tower."..d.shelf))
            if d.stop then reading=reading.." "..t("tower.cargo_stop."..d.stop) end
        end
        local experiments=s.tower.experiments
        local bell=experiments and experiments.return_bell
        if bell and bell.tied and bell.expires>=s.life.seconds then
            reading=reading.."\n"..fmt("tower.bell_tied",bell.parcel,math.ceil((bell.expires-s.life.seconds)/60))
        end
        return reading
    end
    read("kitchen_cage",function() return freight_read("transfer") end,function()
        return {action("tower_load_tray"),action("tower_freight_wind")}
    end)
    local function transfer_actions()
        return {action("tower_freight"),action("tower_freight_wind"),action("tower_freight_resume"),action("wait"),link("field_journal")}
    end
    read("freight",function() return freight_read("transfer") end,transfer_actions)
    read("upper_cage",function() return freight_read("solar") end,transfer_actions)
    read("solar_cage",function() return freight_read("solar") end,function() return {link("breakfast_shelf")} end)
    read("breakfast_shelf",function()
        local tray=ui.run.tower.breakfast
        if not tray then return t("tower.breakfast_shelf") end
        local status=fmt("tower.parcel_reading",tray.id,tray.kg,t("tower.solar"))
        local e=ui.run.tower.experiments
        if e and e.bell_rung==tray.id then
            local receipt=e.bell_receipt
            status=status.."\n"..(receipt and fmt("tower.bell_receipt",receipt.parcel,receipt.grams,
                (receipt.delivered-receipt.tied)/60) or t("tower.return_bell"))
        end
        return status
    end,function() return {action("tower_eat_tray"),action("wait")} end)
    read("floor_circle",function()
        local s=ui.run
        local mark=s.tower.experiments and s.tower.experiments.chalk
        if mark and mark.edge and mark.expires>s.life.seconds then
            return t("tower.floor_circle").."\n"..fmt("tower.chalk_wax",mark.edge,mark.offset,mark.remaining)
        end
        return t("tower.floor_circle")
    end,function() return {link("circle"),link("slate")} end)
    read("gallery_stair",description("gallery_stair"))
    for i=1,3 do
        local pin=i
        read("tower_pin_"..pin,function()
            local s=ui.run
            return fmt("tower.pin_reading",pin,T.ritual_scale*s.slate.radii[pin],
                t(s.slate.arrows[pin]==1 and "slate.out" or "slate.in"))
        end,function()
            local options={}
            for _,glyph in ipairs(World.glyphs) do
                options[#options+1]=action("place_glyph","part."..glyph,{socket=pin,glyph=glyph})
            end
            options[#options+1]=action("slate_inner",nil,pin)
            options[#options+1]=action("slate_outer",nil,pin)
            options[#options+1]=action("slate_reverse",nil,pin)
            options[#options+1]=action("slate_join",nil,pin)
            return options
        end)
    end
    read("ewer",description("ewer"),function() return {action("tower_ewer")} end)
    read("library_table",description("library_table"),function() return {link("folio"),link("plate"),link("compare")} end)
    read("circulation",description("circulation"),function() return {link("journal"),link("chronicle")} end)
    read("field_scope",description("field_scope"),function() return {link("field_journal")} end)
    read("roof_sight",description("roof_sight"),function() return {link("armillary"),link("star_sight")} end)
    read("carpet_landing",description("carpet_landing"),function() return {link("field_orders")} end)
    read("day_desk",description("day_desk"),function() return {link("journal"),link("compare")} end)
    read("oratory",description("oratory"),function() return {link("chronicle")} end)
    read("record_desk",description("record_desk"),function() return {link("chronicle"),link("journal")} end)
    read("receiver_store",description("receiver_store"),function() return {link("thermal"),link("gauge")} end)
    read("wash_bench",function()
        local s=ui.run
        local service=s.tower.waterworks
        local still=service.still
        local body=fmt("tower.still_reading",service.kitchen,still.kg,t(still.open and "open" or "closed"),
            still.raised,still.work,still.used,s.lab.coolant.mass,Life.temperature(s.lab.coolant))
        if still.primer then body=body.."\n"..fmt("tower.still_primed",still.primer) end
        local pipe=still.pipe
        if pipe then
            local key=pipe.eta and "tower.still_travel" or "tower.still_held"
            body=body.."\n"..fmt(key,pipe.kg,math.ceil(pipe.remaining or pipe.eta-s.life.seconds))
        end
        return body
    end,function() return {action("tower_still_pump"),action("tower_still_valve"),action("tower_still_draw"),
        action("tower_still_drain"),action("wait"),action("clean")} end)
    read("roof_rain",function()
        local h=ui.run.tower
        local body=fmt("tower.roof_collection",h.roof_water or 0)
        local rain=h.waterworks.rain
        if rain then body=body.."\n"..fmt("tower.rain_travel",rain.kg,math.ceil(rain.eta-ui.run.life.seconds)) end
        return body
    end,function() return {action("tower_roof_water"),action("tower_send_rinse"),action("wait")} end)
    read("roof_flues",function()
        local s=ui.run
        local lines={}
        for _,outlet in ipairs(T.flues) do
            local i=outlet[1]
            lines[#lines+1]=fmt("tower.flue_outlet",level(i),GreatTowerUI.flue(T.fire(s,i),t,fmt))
        end
        return table.concat(lines,"\n")
    end)
    read("outfall",function()
        local h=ui.run.tower
        return fmt("tower.outfall_reading",h.bath.waste+h.waterworks.still.waste,h.outflow or 0)
    end,function() return {action("tower_drain")} end)
    read("linen",function() return fmt("tower.linen_reading",ui.run.stock.linen) end,function()
        return {action("dress")}
    end)
    read("winter_store",function()
        local s=ui.run
        return fmt("tower.winter_record",s.stock.wood,s.works.well,s.stock.grain)
    end,function() return {link("well_hoist")} end)
    local function fitter_record(s)
        local worker,where=TowerRepairs.worker(s)
        local body=t(worker and "tower.fitter_"..where or "tower.fitter_absent")
        if worker then
            local minutes=math.max(0,math.ceil((worker.arrives-s.life.seconds)/60))
            body=string.format(body,Civilization.person_name(worker.name,t),minutes)
        end
        local job=s.tower.household.repair
        if job then
            body=body.."\n"..fmt("tower.fitter_job",t("part."..job.part),t("tower.fitter_job."..job.stage))
            if job.filler>0 then body=body.." "..t("tower.fitter_reserved") end
            if job.reason then body=body.." "..t("tower.fitter_stop."..job.reason) end
            if job.cycles then body=body.." "..fmt("tower.fitter_cycles",job.cycles) end
        end
        return body
    end
    local function fitter_choices(s,options)
        if TowerRepairs.worker(s) then
            local job=s.tower.household.repair
            if job and not job.closed then options[#options+1]=action("tower_cancel_repair")
            else options[#options+1]=action("tower_order_repair") end
        elseif s.tower.floor==T.foot then options[#options+1]=action("tower_hire_fitter") end
        return options
    end
    local function staff_book()
        local s=ui.run
        local house=s.tower.household
        local worker,where=H.worker(s)
        local body=fmt("tower.staff_budget",house.purse,house.wages,house.trays)
        if worker then
            local minutes=math.ceil((worker.arrives-s.life.seconds)/60)
            body=body.."\n"..fmt("tower.staff_"..where,Civilization.person_name(worker.name,t),math.max(0,minutes))
        end
        local job=house.job
        if job then
            body=body.."\n"..t("tower.staff_job."..job.stage)
            if job.reason then body=body.." "..t("tower.staff_stop."..job.reason) end
        end
        if s.tower.floor==T.foot then body=body.."\n\n"..fitter_record(s) end
        return body
    end
    local function staff_choices()
        local s=ui.run
        local options={}
        if s.tower.floor==T.foot and not H.worker(s) then options[#options+1]=action("tower_hire_cook") end
        if H.worker(s) then options[#options+1]=action("tower_order_breakfast") end
        if s.tower.floor==T.foot then fitter_choices(s,options) end
        return options
    end
    read("petition",staff_book,staff_choices)
    read("staff_book",staff_book,staff_choices)
    read("fitter_book",function() return fitter_record(ui.run) end,function()
        return fitter_choices(ui.run,{link("fabricate"),action("wait")})
    end)
    local serving=m.serving
    function m.serving()
        local title,body,options=serving()
        local s=ui.run
        if T.inside(s) and not s.tower.flight and s.tower.floor==T.kitchen then
            options[#options+1]=link("staff_book")
        end
        return title,body,options
    end
    for _,id in ipairs({"seep","receiving","privy","privy_screen",
            "chalk_store","guest_cell","parlour","guest"}) do
        read(id,description(id))
    end
    read("drying",function()
        local s=ui.run
        local rack=s.works.drying
        local sample=rack and rack.sample
        local air,rate=Herbs.drying_air(s)
        local text=fmt("drying.air",t(rack and rack.vent and "drying.vent_open" or "drying.vent_closed"),air,rate)
        if sample then
            return text.."\n"..fmt("drying.measurement",t("herb."..sample.species),sample.dry_g+sample.water_g,sample.water_g)
                .."\n"..fmt("drying.specimen",Herbs.origin(sample.origin,t),Herbs.vitality(sample)*100)
        end
        local selected=Herbs.sample(s)
        return text.."\n"..(selected and fmt("drying.selected",t("herb."..selected.species)) or t("msg.no_specimen"))
    end,function()
        local rack=ui.run.works.drying
        local options={action("drying_vent",rack and rack.vent and "do.drying_shut" or "do.drying_open")}
        if rack and rack.sample then
            options[#options+1]=action("drying_weigh")
            options[#options+1]=action("drying_wait")
            options[#options+1]=action("drying_collect")
        else options[#options+1]=action("drying_load") end
        return options
    end)
    local folio=m.folio
    function m.folio()
        local title,body,options=folio()
        local h=ui.run.tower
        if h and T.inside(ui.run) and h.floor==13 then
            options[#options+1]=h.folio_carried and action("tower_book","do.tower_book_return","return")
                or action("tower_book","do.tower_book_take","take")
        end
        return title,body,options
    end
    local journal=m.journal
    function m.journal()
        local title,body,options=journal()
        local s=ui.run
        if T.inside(s) and not s.tower.flight and not s.tower.gallery then
            table.insert(options,math.max(1,#options),link("tower_index"))
        elseif Overland.active(s) and not s.land.room then
            table.insert(options,math.max(1,#options),link("land_routes"))
        end
        if s.tower and s.tower.folio_carried then
            table.insert(options,math.max(1,#options),link("folio"))
        end
        return title,body,options
    end
    local gauge=m.gauge
    function m.gauge()
        local title,body,options=gauge()
        local h=ui.run.tower
        local high=h and h.experiments and h.experiments.meniscus
        if high then body=body.."\n"..fmt("tower.meniscus",high.receiver,high.ml) end
        return title,body,options
    end
    local thermal=m.thermal
    function m.thermal()
        local title,body,options=thermal()
        local h=ui.run.tower
        local collar=h and h.experiments and h.experiments.collar
        if collar and collar.joint then
            body=body.."\n"..fmt("tower.collar_joint",t("tower.joint."..collar.joint))
        elseif collar then
            body=body.."\n"..t(collar.blue and "tower.collar_blue" or "tower.collar_pale")
        end
        local s=ui.run
        if T.inside(s) and h.floor==T.stillhouse and s.tools.condenser then
            local seals=s.lab.joints
            for _,id in ipairs({"inlet","outlet"}) do
                body=body.."\n"..fmt("tower.joint_read",t("tower.joint."..id),t(seals[id] and "tower.joint_seated" or "loose"),
                    seals[id.."_loss"]*1000)
                options[#options+1]=action("lab_joint","do.lab_joint_"..id,id)
            end
        end
        return title,body,options
    end
end
