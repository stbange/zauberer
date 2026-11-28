-- All controls use the same choice representation on the four input surfaces.
WorkshopUI={}
function WorkshopUI.attach(m,ui,t,fmt,link,action,button,menu,act,commit)
    local function value(id,keys,prefix)
        local choices={}
        for _,v in ipairs(keys) do
            local chosen=v
            choices[#choices+1]=button(t(prefix..chosen),function()
                act(id,chosen)
                menu(id=="address" and "summon" or id=="boundary" and "summon" or "fabricate")
            end)
        end
        return choices
    end
    function m.armillary()
        local s=ui.run
        local sky=Sky.read(s.world,s.life.seconds)
        local shadow=sky.shadow and fmt("armillary.shadow",sky.shadow) or t("armillary.night")
        return t("loc.armillary"),fmt("armillary.read",s.world.orbit.latitude,sky.altitude,sky.azimuth,
            sky.sunrise,sky.sunset,100*sky.light,shadow),{
            button(t("do.log_sky"),function()
                local obs=Sky.read(s.world,s.life.seconds)
                Practice.note(s,"sky_read",string.format("%.3f,%.3f,%.3f",obs.altitude,obs.azimuth,obs.light*100))
                Campaign.spend(s,120);commit();ui.notice=t("msg.sky_read")
            end),action("predict"),link("star_sight"),link("moon_table")}
    end
    function m.herbarium()
        local w=ui.run.works
        local b=w.beds[w.bed]
        local text=fmt("herbarium.read",w.bed,t(b.seeded and "herb."..b.species or "fallow"),b.moisture*1000,
            b.growth,b.stress/3600,t(b.shaded and "shade.on" or "shade.off"),#w.samples)
        if b.seeded then
            local crop=CraftCatalog.herbs[b.species]
            text=text.."\n"..fmt("garden.ledger",b.root_c or ui.run.life.room,b.wet_h,crop.establish_h,crop.threshold,b.light_h,b.frost_h,Herbs.origin(b.origin,t))
        end
        return t("loc.herbarium"),text,{
            action("bed_pick"),action("plant"),action("irrigate"),action("shade"),action("reap"),
            action("press","do.press_rune","rune"),action("press","do.press_enchant","enchant"),
            action("plant","do.silverfrond","silverfrond"),link("drawers"),action("tend_hour")}
    end
    function m.drawers()
        local s,w=ui.run,ui.run.works
        local sample=Herbs.sample(s)
        local text=sample and fmt("garden.sample",w.drawer,#w.samples,t("herb."..sample.species),t(sample.grade),
            sample.count,Herbs.vitality(sample)*100,Herbs.origin(sample.origin,t),sample.age/3600,sample.sealed/3600) or t("msg.no_specimen")
        return t("loc.drawers"),text,{action("drawer"),action("split_sample"),action("press","do.press_rune","rune"),
            action("press","do.press_enchant","enchant"),action("compost")}
    end
    function m.plates()
        local s,w=ui.run,ui.run.works;local plate=w.plates[w.plate]
        local sample=Herbs.sample(s)
        local text=fmt("plates.read",w.plate,plate.v,Herbs.resistance(plate)/1000,(plate.remaining or 0)/60,
            sample and t("herb."..sample.species) or t("blank"),sample and Herbs.vitality(sample)*100 or 0)
        if w.plate_reading then text=text.."\n"..Notebook.reading(w.plate_reading,t) end
        return t("loc.plates"),text,{action("plate_pick"),action("drawer"),action("coat_plate"),action("test_plates")}
    end
    function m.workshop()
        return t("loc.workshop"),t("workshop.read"),{link("fabricate"),link("tools"),link("herbarium"),link("summon"),link("controller"),link("monochord")}
    end
    function m.fabricate()
        local w=ui.run.works
        return t("loc.fabricate"),fmt("fabricate.read",t("material."..w.substrate),
            t(w.glyph=="" and "blank" or "part."..w.glyph),t("part."..(w.part=="" and "none" or w.part)),w.wear,w.cell/1000),{
            action("substrate","do.clay","clay"),action("substrate","do.copper","copper"),link("inscribe"),
            action("assemble","do.build_drive","drive"),action("assemble","do.build_lift","lift"),action("cell"),action("repair"),link("plates"),action("fit_server")}
    end
    function m.inscribe() return t("loc.inscribe"),"",value("glyph",World.glyphs,"part.") end
    function m.tools()
        local s,w=ui.run,ui.run.works
        return t("loc.tools"),fmt("tools.read",w.well,w.delivered,s.stock.water,(s.life.airflow or 0)*30,
            t(w.linkage and "fitted" or "loose"),t(w.pump and "running" or "stopped")),{
            action("wheel"),action("hand_bellows"),action("drive"),action("pump"),action("linkage")}
    end
    function m.serving()
        local d=ui.run.works.serving
        local text=fmt("stand.read",d.water*1000,d.porridge*1000,d.charge,d.wear,t(d.armed and "running" or "stopped"))
        if d.last then text=text.."\n"..Notebook.reading(d.last,t) end
        return t("loc.serving"),text,{action("fill_carafe"),action("fill_crock"),action("hand_serve","do.hand_cup","water"),
            action("hand_serve","do.hand_bowl","porridge"),action("wind_server"),action("arm_server"),action("watch_server"),action("wait")}
    end
    function m.controller()
        local s,w=ui.run,ui.run.works
        local body=fmt("controller.read",t(w.autoheat and "fitted" or "loose"),w.cutoff,s.life.ritual_seconds/3600)
        body=body.."\n"..fmt("regulator.sheet",t("source."..w.heat_source),s.life.outdoor,Life.conductance(s.life),
            t(s.life.shutters and "closed" or "open"),s.life.charge/1000,s.stock.wood,w.primed,w.delay/60)
        return t("loc.controller"),body,{action("thermostat"),action("cutoff"),action("heat_source"),action("prime_clock"),action("shutters")}
    end
    function m.summon()
        local w=ui.run.works
        return t("loc.summon"),fmt("summon.read",t(w.name=="" and "blank" or "spirit."..w.name),
            t(w.boundary=="" and "blank" or "part."..w.boundary),t("term."..w.term),
            t(w.contract>0 and "pact.active" or w.invited and "pact.answer" or "pact.none"),w.contract/60),{
            link("spirits"),link("boundaries"),action("term","do.offer_water","water"),action("term","do.offer_meal","meal"),
            action("invite"),action("agree"),action("dismiss")}
    end
    function m.spirits() return t("loc.spirits"),"",value("address",{1,2,3,4},"spirit.") end
    function m.boundaries() return t("loc.boundaries"),"",value("boundary",World.glyphs,"part.") end
    function m.patternbook()
        local s=ui.run
        local press=Workshop.law(s,"preserve")
        return t("loc.patternbook"),fmt("papers.read",t("part."..Workshop.law(s,"lift").sign),
            t("part."..Workshop.law(s,"drive").sign),t("part."..press.sign),t("discipline."..press.art),
            t("spirit."..s.world.spirit),t("part."..Workshop.law(s,"invite").sign)).."\n\n"..
            fmt("garden.papers",t("part."..Workshop.law(s,"seal_cell").sign)).."\n"..
            fmt("stand.papers",t("part."..Workshop.law(s,"sustain").sign)),{action("read_name"),link("star_drawing")}
    end
end
