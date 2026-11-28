-- MIT. The chart, verniers and maker's leaf all use the shared game controls.
ObservatoryUI={}
function ObservatoryUI.attach(m,ui,t,fmt,link,action,button,menu,act)
    local function status(s)
        local a=s.scope
        if a.start then return fmt("star.running",(s.world.laws[s.world.alidade_law].duration_s-Observatory.travel(s))/60) end
        return t(a.fitted and "star.loose" or "star.unfitted")
    end
    local function readings(s)
        local a,v=s.scope,Observatory.sight(s)
        local view
        if Observatory.shutter(s) then view=t("star.closed")
        elseif not v.dark or v.alt<=0 then view=t("star.washed")
        elseif v.error>6 then view=t("star.empty")
        else view=fmt("star.offset",v.west,v.north) end
        local text=fmt("star.dials",Observatory.hour(s),a.dec,v.lst).."\n"..view.."\n"..status(s)
        if a.last then text=text.."\n"..fmt("star.last",a.last.alt,a.last.error) end
        return text
    end
    function m.star_sight()
        local options={link("star_hour"),link("star_dec"),action("star_observe"),
            link("star_chart"),link("clockwork"),action("star_wait")}
        if GreatTower.inside(ui.run) and ui.run.tower.floor==16 then options[#options+1]=action("star_shutter") end
        return t("loc.star_sight"),readings(ui.run),options
    end
    local function vernier(axis,coarse)
        local options={}
        for _,n in ipairs({-coarse,-1,1,coarse}) do
            local amount=n
            options[#options+1]=button(fmt("star.turn",amount),function() act("star_"..axis,amount) end)
        end
        return t("loc.star_"..axis),readings(ui.run),options
    end
    function m.star_hour() return vernier("hour",15) end
    function m.star_dec() return vernier("dec",10) end
    function m.star_chart()
        local s=ui.run;local star=Observatory.star(s)
        return t("loc.star_chart"),fmt("star.chart",t("star."..star.name),star.ra,star.dec,
            s.world.orbit.latitude),{}
    end
    local function descriptor(a,first)
        local value=a[first and "first" or "second"]
        if value=="" then return t("star.blank") end
        if a.art=="rune" and not first then return t("bearing."..value) end
        return t("part."..value)
    end
    function m.clockwork()
        local s=ui.run;local a=s.scope;local l=s.world.laws[s.world.alidade_law]
        local text=fmt("star.plate",t("discipline."..a.art),descriptor(a,true),descriptor(a,false),
            s.stock.binder,l.watts*l.duration_s,s.life.charge/1000,a.spent_j+l.watts*Observatory.travel(s)).."\n"..status(s)
        return t("loc.clockwork"),text,{action("star_art","do.star_rune","rune"),action("star_art","do.star_enchant","enchant"),
            link("star_first"),link("star_second"),action("star_fit"),action("star_engage"),action("star_release")}
    end
    local function component(first)
        local a=ui.run.scope
        local choices={}
        local values=a.art=="rune" and (first and World.glyphs or {1,2,3,4}) or (first and World.words or World.patterns)
        for _,value in ipairs(values) do
            local selected=value
            local prefix=a.art=="rune" and not first and "bearing." or "part."
            choices[#choices+1]=button(t(prefix..value),function()
                act(first and "star_first" or "star_second",selected);menu("clockwork")
            end)
        end
        return t(first and "loc.star_first" or "loc.star_second"),t("star.blank_label"),choices
    end
    function m.star_first() return component(true) end
    function m.star_second() return component(false) end
    function m.star_drawing()
        local s=ui.run;local l=s.world.laws[s.world.alidade_law]
        local text=l.art=="rune" and fmt("star.rune_leaf",t("part."..l.sign),t("bearing."..l.bearing))
            or fmt("star.enchant_leaf",t("part."..l.word),t("part."..l.focus))
        return t("loc.star_drawing"),t("star.mechanism").."\n"..text,{}
    end
end
