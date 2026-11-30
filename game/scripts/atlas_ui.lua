AtlasUI={}
function AtlasUI.attach(m,ui,t,fmt,link,action,button,menu,act)
    local function lead(s)
        if s.world.vow=="rescue" then return fmt("kin.lead",t("kin."..s.world.kin)) end
        return t(s.world.vow..".lead")
    end
    local function report(s)
        local f,site=s.field,Atlas.site(s)
        if f.kind=="realm" then return t("realmstudy."..f.axis) end
        if f.axis=="order" then return fmt("study.order",t("part."..site.sigil),t("bearing."..site.bearing)) end
        if f.axis=="chaos" then return fmt("study.chaos",t("bearing."..(f.drift or 1))) end
        return t("study."..f.axis)
    end
    function m.satchel()
        local s=ui.run;local f=s.field
        local load=fmt("pack.body",f.packed_water,f.packed_food,t(f.coat and "coat.on" or "coat.off"),Atlas.load(s),Atlas.capacity(s),f.logs or 0)
        if (f.open_cake or 0)>0 then load=load.."\n"..fmt("pack.half",f.open_cake*1000) end
        local options={action("pack_water"),action("pack_food"),action("coat"),action("unpack"),link("map")}
        if Overland.active(s) then
            options[#options+1]=action("drink")
            options[#options+1]=action("eat_cake")
        end
        return t("loc.satchel"),s.carrying_condenser and load.."\n"..t("pack.glass") or load,options
    end
    local function routes(scout)
        local s=ui.run;local options={}
        for _,id in ipairs(Atlas.axes) do
            local axis=id;local site=s.world.sites[axis]
            options[#options+1]=button(fmt("route.label",t("frontier."..axis),site.km,Atlas.danger(s,axis)),
                function()
                    if s.tower then
                        ui.land_destination={frontier=axis,scout=scout,label="frontier."..axis}
                        if GreatTower.inside(s) then ui.tower_destination=GreatTower.foot end
                        menu("walk")
                    else act(scout and "scout" or "route",axis) end
                end)
        end
        options[#options+1]=link("satchel")
        if not scout then options[#options+1]=link("scout_routes") end
        return t(scout and "loc.scout_routes" or "loc.routes"),t(scout and "road.intro" or "atlas.routes"),options
    end
    function m.routes() return routes(false) end
    function m.scout_routes() return routes(true) end
    function m.chronicle()
        local s=ui.run
        local lines={fmt("chronicle.header",s.world.year,t("frontier."..s.world.lead),s.field.samples),lead(s)}
        for _,r in ipairs(s.opponents) do
            lines[#lines+1]=fmt("rival.read",t("rival."..r.id),t("rival.phase."..r.phase),t("frontier."..r.site),r.supplies,r.debt,r.claims).."\n"..fmt("archive.rival_goal",t("vow."..r.goal..".name"),r.research or 0)
        end
        lines[#lines+1]=Priority.headline(s,t,fmt)
        return t("loc.chronicle"),table.concat(lines,"\n\n"),{}
    end
    function m.r_entry()
        local f=ui.run.field
        if f.kind=="road" then return t("road.homeward"),t("road.return"),{action("valley","do.early_return")} end
        if f.level>0 and Hell.active(ui.run) then return t("loc.r_entry"),t("passage.stairs_up"),{} end
        if f.level>0 then return t("loc.r_entry"),t("passage.return"),{action("ascend")} end
        if f.walkable then
            local home=button(t("do.frontier_home"),function()
                ui.land_destination={frontier=f.axis,homeward=true,label="loc.land_parish"}
                menu("walk")
            end)
            return t("loc.r_entry"),t("frontier.walk_home"),{home,link("land_routes"),link("satchel")}
        end
        return t("loc.r_entry"),t("return.body"),{f.kind=="realm" and action("back_realm","do.leave_realm") or action("valley")}
    end
    function m.frontier_cairn()
        local s=ui.run
        local route=Trail.near(s,"station",2.16)
        local sun=Sky.read(Overland.sky_world(s),s.life.seconds)
        local shadow=sun.shadow and fmt("armillary.shadow",sun.shadow) or t("armillary.night")
        local body=fmt("road.staff",route.metres/2000,t("frontier."..route.axis),sun.altitude,sun.sunset,shadow,
            s.life.exposure*100,s.field.packed_water*1000,Trail.duration(s,route.axis,.5)/60)
        return t("road.station"),body,{action("observe_staff"),action("road_wait"),link("routes")}
    end
    function m.r_record()
        local s=ui.run;local f,site=s.field,Atlas.site(s)
        if f.kind=="road" then
            local sun=Sky.read(s.world,s.life.seconds)
            local shadow=sun.shadow and fmt("armillary.shadow",sun.shadow) or t("armillary.night")
            local body=fmt("road.staff",site.km/2,t("frontier."..f.axis),sun.altitude,sun.sunset,shadow,
                s.life.exposure*100,f.packed_water*1000,Trail.duration(s,f.axis,.5)/60)
            return t("road.station"),body,{action("observe_staff"),action("road_wait")}
        end
        if f.level>0 then
            local opts={}
            local text=t("passage.read."..f.level)
            if f.level==2 then
                text=text.."\n"..fmt("passage.impression",t("part."..site.sigil))
                for _,glyph in ipairs(World.glyphs) do
                    local sign=glyph;opts[#opts+1]=button(fmt("passage.press",t("part."..sign)),function() act("press_seal",sign) end)
                end
            end
            return t("passage."..f.level),text,opts
        end
        local a=site.influence
        local prose=fmt("field.read",report(s),site.km,site.baseline,a[1],a[2],a[3],site.dated,t("person."..site.person),t("faction."..site.faction))
        local opts={action("field_note","do.inspect_sky")}
        if f.kind=="realm" then opts[#opts+1]=action("take_proof") end
        if f.kind=="frontier" then opts[#opts+1]=action("field_crop") end
        opts[#opts+1]=link("circle");opts[#opts+1]=ui.shelf_link(f.kind.."."..f.axis)
        if f.kind=="frontier" then prose=prose.."\n"..fmt("archive.direction",Archive.source_label(s.world.archive.charters[f.axis],t)) end
        return t((f.kind=="realm" and "realm." or "frontier.")..f.axis),prose,opts
    end
    function m.r_gate()
        local s=ui.run;local f=s.field
        if f.kind=="road" then return t("road.onward"),fmt("road.last",Atlas.site(s).km/2,t("frontier."..f.axis)),{action("onward")} end
        if f.kind=="realm" and f.axis=="hell" then
            local opts={}
            local body=fmt("deep.read",f.level)..(f.level>0 and "\n"..t("passage.read."..f.level) or "")
            if f.level<3 and Hell.active(s) then
                if Hell.open(s,f.level) then body=body.."\n"..t("passage.stairs_down")
                else opts[#opts+1]=action("descend","do.open_hell_stair") end
            elseif f.level<3 then opts[#opts+1]=action("descend")
            elseif not f.companion then opts[#opts+1]=link("travellers") end
            if f.level==0 then opts[#opts+1]=action("back_realm","do.leave_realm") end
            return t(f.level>0 and "passage."..f.level or "loc.r_gate"),body,opts
        end
        if f.kind=="realm" then return t("loc.r_gate"),report(s),{action("back_realm","do.leave_realm")} end
        local opts={action("threshold","do.enter_gate")}
        if f.axis=="heaven" then opts[#opts+1]=action("offer") end
        if f.axis=="order" then opts[#opts+1]=link("gate_signs") end
        if f.axis=="order" or f.axis=="chaos" then opts[#opts+1]=action("gate_turn") end
        if f.axis=="mundane" then opts[#opts+1]=action("hand_release") end
        return t("loc.r_gate"),fmt("gate.read",report(s),t("bearing."..f.bearing),t(f.glyph=="" and "blank" or "part."..f.glyph)),opts
    end
    function m.gate_signs()
        local opts={}
        for _,g in ipairs(World.glyphs) do local sign=g;opts[#opts+1]=button(t("part."..sign),function() act("gate_sign",sign);menu("r_gate") end) end
        return t("loc.gate_signs"),"",opts
    end
    function m.travellers()
        local opts={}
        for i=1,4 do local id=i;opts[i]=button(t("kin."..i),function() act("recognise",id) end) end
        return t("loc.travellers"),lead(ui.run),opts
    end
    function m.delegation()
        local s=ui.run;local opts={action("petition")}
        if s.world.vow=="rule" then opts[#opts+1]=action("council")
        elseif s.world.vow=="research" then opts[#opts+1]=action("reproduce")
        elseif s.world.vow=="defend" then opts[#opts+1]=action("ward") end
        opts[#opts+1]=action("fulfil")
        opts[#opts+1]=action("watch")
        if s.world.vow=="research" then opts[#opts+1]=action("until_prediction") end
        local body=fmt("council.body",lead(s),t("person."..s.world.witness))
        if s.field.wards>0 then body=body.."\n"..fmt("status.ward",s.field.ward_charge/60) end
        return t("loc.delegation"),body,opts
    end
    function m.victory()
        return t("loc.victory"),t("vow."..ui.run.world.vow..".ending").."\n\n"..t("vow_kept.note"),
            {button(t("do.continue"),function() menu("walk") end)}
    end
end
