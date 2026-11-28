-- SPDX-License-Identifier: MIT
InkUI={}
function InkUI.deed(s,t)
    local site=s.world.sites[s.world.lead]
    return string.format(t("ink.deed"),t("person."..site.person),t("faction."..site.faction),site.dated,
        t("ink.carving."..Inkbench.carvings[s.world.inkcache]))
end

function InkUI.note(n,t)
    if n.kind=="ink_reading" then
        local travel=n.front-Inkbench.baseline
        return string.format(t("ink.note"),t("ink.solvent."..n.solvent),n.elapsed,n.front,n.blue,n.amber,
            (n.blue-Inkbench.baseline)/travel,(n.amber-Inkbench.baseline)/travel)
    elseif n.kind=="ink_deed" then
        return string.format(t("ink.deed"),t("person."..n.person),t("faction."..n.faction),n.year,t("ink.carving."..n.carving))
    end
    return t("msg."..n.kind)
end

local function endorsement(l,t)
    local art=t(l.art=="alchemy" and "ink.recipe_wash" or "ink.recipe_cut")
    return string.format(t("ink.endorsement"),t("ink.solvent."..l.solvent),art,l.turns)
end

function InkUI.attach(m,ui,t,fmt,link,action,button,menu,act,back)
    local original=m.scriptorium
    function m.scriptorium()
        local title,body,opts=original()
        if Scriptorium.resident(ui.run) then opts[#opts+1]=link("ink_parcel") end
        return title,body,opts
    end
    local still=m.alchemy
    function m.alchemy()
        local title,body,opts=still()
        opts[#opts+1]=link("inkbench");return title,body,opts
    end
    function m.ink_parcel()
        local s=ui.run;local j=s.ink
        return t("loc.ink_parcel"),fmt("ink.lease",t("ink.where."..j.where),j.pledge,j.threads,j.strips).."\n"..
            endorsement(Inkbench.law(s),t),{action("ink_loan"),action("ink_return"),action("ink_supply")}
    end
    function m.inkbench()
        local s=ui.run;local j=s.ink
        local body=fmt("ink.bench",t("ink.where."..j.where),j.strips,j.threads,j.salt_g)
        if j.lens=="bench" then body=body.."\n"..t("ink.loupe") end
        return t("loc.inkbench"),body,{link("ink_book"),link("ink_stripboard"),link("ink_developer"),link("vellum"),
            action("ink_mount"),action("ink_pack"),action("ink_loupe")}
    end
    function m.ink_book()
        return t("loc.ink_book"),t("ink.manual"),{}
    end
    function m.ink_stripboard()
        local s=ui.run;local j=s.ink;local r=j.run
        local body=fmt("ink.jar",t("ink.solvent."..(r and r.solvent or j.solvent)),r and r.solvent and r.depth or j.depth,t(j.lid and "closed" or "open"),
            t("ink.phase."..(r and r.phase or "none")))
        if r and r.solvent and r.phase~="washed" then
            local front=Inkbench.front(r)
            local precision=j.lens=="bench" and "ink.mm_fine" or "ink.mm"
            local function band(colour)
                return r[colour]>0 and front>Inkbench.baseline+.5 and fmt(precision,Inkbench.band(r,colour)) or t("ink.absent")
            end
            body=body.."\n"..fmt(j.lens=="bench" and "ink.scale_fine" or "ink.scale",
                fmt(precision,front),band("blue"),band("amber"))
        end
        if j.last then body=body.."\n"..InkUI.note(j.last,t) end
        local opts={action("ink_strip"),action("ink_spot"),link("ink_settings"),action("ink_dip"),
            action("ink_wait"),action("ink_stop"),action("ink_read")}
        if j.lens=="bench" then opts[#opts+1]=link("ink_glass") end
        return t("loc.ink_stripboard"),body,opts
    end
    function m.ink_glass()
        local opts={};local j=ui.run.ink
        for _,mm in ipairs({25,45,65}) do local v=mm;opts[#opts+1]=button(fmt("ink.focus",v),function()act("ink_focus",v)end) end
        return t("loc.ink_glass"),fmt("ink.magnified",j.focus or 45),opts
    end
    function m.ink_settings()
        local opts={}
        for _,solvent in ipairs(Inkbench.solvents) do local v=solvent;opts[#opts+1]=action("ink_solvent","ink.solvent."..v,v) end
        for _,mm in ipairs({2,5,12}) do local v=mm;opts[#opts+1]=button(fmt("ink.depth",v),function()act("ink_depth",v)end) end
        opts[#opts+1]=action("ink_lid")
        local j=ui.run.ink
        return t("loc.ink_settings"),fmt("ink.next",t("ink.solvent."..j.solvent),j.depth,t(j.lid and "closed" or "open")),opts
    end
    function m.ink_developer()
        local s=ui.run;local j=s.ink;local x=j.extract
        local txt=fmt("ink.bottle",t(x and "ink.dye."..x.band or "way.empty"),x and x.mg or 0,
            t(x and x.eluted and "ink.rinsed" or "ink.unrinsed"),x and x.turns or 0,
            t(j.method~="" and "ink.art."..j.method or "way.empty"),t(j.mark~="" and "part."..j.mark or "way.empty"))
        return t("loc.ink_developer"),txt,{action("ink_cut","ink.dye.blue","blue"),action("ink_cut","ink.dye.amber","amber"),
            action("ink_elute"),action("ink_rock"),action("ink_method","ink.art.alchemy","alchemy"),
            action("ink_method","ink.art.rune","rune"),link("ink_plate"),action("ink_reveal"),link("vellum")}
    end
    function m.ink_plate()
        local opts={}
        for _,sign in ipairs(World.glyphs) do local v=sign;opts[#opts+1]=button(t("part."..v),function()act("ink_mark",v);menu("ink_developer")end) end
        return t("loc.ink_plate"),t("ink.platen"),opts
    end
    function m.vellum()
        local s=ui.run;local j=s.ink
        if j.where~="bench" then return t("loc.vellum"),t("ink.folded"),{} end
        local text=endorsement(Inkbench.law(s),t).."\n"..(Inkbench.visible(s) and InkUI.deed(s,t) or t("ink.blank_deed"))
        return t("loc.vellum"),text,{action("ink_copy")}
    end
    for i=1,3 do
        local index=i
        m["ink_stone_"..index]=function()
            local s=ui.run;local j=s.ink
            local open=j.dug[index];local is_cache=s.world.inkcache==index and j.lens=="cache"
            return t("loc.ink_stone_"..index),t(not open and "ink.snow" or is_cache and "ink.box" or "ink.cavity"),
                {action("ink_dig",open and "do.ink_search" or "do.ink_lift",index)}
        end
    end
    back.ink_glass="ink_stripboard";back.ink_parcel="scriptorium";back.inkbench=function()return ui.ink_origin or "walk" end;back.ink_settings="ink_stripboard";back.ink_plate="ink_developer"
    back.vellum=function()return ui.vellum_origin or "inkbench" end;back.ink_book="inkbench";back.ink_stripboard="inkbench";back.ink_developer="inkbench"
end
