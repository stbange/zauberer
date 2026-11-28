-- SPDX-License-Identifier: MIT
WayUI={}
function WayUI.bill(order,facing,method,name,sign,t)
    local items={}
    for i,id in ipairs(order) do items[i]=t("way.token."..id) end
    local clause=method=="summon" and string.format(t("way.name_clause"),t("spirit."..name)) or
        string.format(t("way.chalk_clause"),t("part."..sign))
    return string.format(t("way.letter"),table.concat(items," / "),t("bearing."..facing)).."\n"..clause
end

function WayUI.read(n,t)
    if n.kind=="way_copy" then return WayUI.bill(n.order,n.facing,n.art,n.spirit,n.sign,t) end
    if n.kind=="way_signed" then return string.format(t("way.signed"),t("frontier."..n.value)) end
    return string.format(t("way.entry"),t("frontier."..n.value),n.metres,n.joules,n.refund)
end

function WayUI.attach(m,ui,t,fmt,link,action,button,menu,act,back)
    local pattern=m.patternbook
    function m.patternbook()
        local title,body,opts=pattern()
        opts[#opts+1]=link("waybill");return title,body,opts
    end
    function m.waybill()
        local s=ui.run;local l=Waypact.law(s)
        return t("loc.waybill"),WayUI.bill(l.order,l.facing,l.art,s.world.spirit,l.sign,t),{action("way_copy")}
    end
    function m.way_altar()
        local s=ui.run;local w=s.waypact
        local body=t("way.landing")
        for i,item in ipairs(w.sockets) do
            body=body.."\n"..fmt("way.socket",i,t(item=="" and "way.empty" or "way.token."..item))
        end
        body=body.."\n"..fmt("way.setting",t("bearing."..w.bearing),t(w.art=="" and "way.empty" or "discipline."..w.art),
            t(w.art=="summon" and w.name>0 and "spirit."..w.name or w.art=="ritual" and w.mark~="" and "part."..w.mark or "way.empty"))
        local opts={}
        for i=1,3 do local seat=i;opts[i]=button(fmt("way.move",i),function() ui.way_socket=seat;menu("way_counter") end) end
        opts[#opts+1]=link("way_bearing");opts[#opts+1]=link("way_method");opts[#opts+1]=link("way_clause")
        opts[#opts+1]=link("way_terms");opts[#opts+1]=action("way_call")
        if w.answered then body=body.."\n"..t(w.art=="summon" and "way.answer" or "way.legible") end
        return t("loc.way_altar"),body,opts
    end
    local function selections(title,body,values,label,id,origin)
        local opts={}
        for _,value in ipairs(values) do
            local v=value
            opts[#opts+1]=button(t(label..v),function()
                act(id,id=="way_set" and {ui.way_socket,v} or v);menu(origin)
            end)
        end
        return t("loc."..title),t(body),opts
    end
    function m.way_counter() return selections("way_counter","way.tray",Waypact.tokens,"way.token.","way_set","way_altar") end
    function m.way_bearing() return selections("way_bearing","way.north",{1,2,3,4},"bearing.","way_face","way_altar") end
    function m.way_method() return selections("way_method","way.methods",{"summon","ritual"},"discipline.","way_art","way_altar") end
    function m.way_clause()
        if ui.run.waypact.art=="summon" then return selections("way_clause","way.names",{1,2,3,4},"spirit.","way_name","way_altar") end
        return selections("way_clause","way.signs",World.glyphs,"part.","way_mark","way_altar")
    end
    function m.way_route() return selections("way_route","way.routes",Atlas.axes,"frontier.","way_route","way_terms") end
    function m.way_terms()
        local s=ui.run;local w=s.waypact;local b=w.bond
        local text=fmt("way.terms",t("frontier."..w.axis)).."\n"..t("way.vow."..s.world.vow)
        if b then text=text.."\n"..fmt("way.reserve",b.remaining,b.remaining/b.watts/60)
        elseif w.answered then text=text.."\n"..t(w.art=="summon" and "way.answer" or "way.legible")
        elseif w.last then text=text.."\n"..fmt("way.entry",t("frontier."..w.last.axis),w.last.metres,w.last.taken,w.last.refund) end
        return t("loc.way_terms"),text,{link("way_route"),action("way_sign"),action("way_release")}
    end
    function m.waylight()
        local b=ui.run.waypact.bond
        if not b then return t("loc.waylight"),t("way.house.gone"),{} end
        return t("loc.waylight"),fmt("way.lantern",t("frontier."..b.axis),b.remaining/b.watts/60),{action("way_release")}
    end
    function m.road_companion()
        local s=ui.run;local state=Waypact.active_spirit(s)
        if state=="guide" then
            local b=s.waypact.bond
            return t("spirit."..s.world.spirit),fmt("way.guide",t("frontier."..b.axis),b.remaining/b.watts/60),{action("way_release")}
        end
        if state=="audience" then return t("spirit."..s.world.spirit),t("way.answer"),{link("way_terms")} end
        return t("loc.road_companion"),t("way.house.gone"),{}
    end
    function m.house_keeper()
        local s=ui.run;local p=s.works
        local duty=p.invited and "invited" or p.contract>0 and p.term
        if not duty then return t("loc.house_keeper"),t("way.house.gone"),{} end
        return t("spirit."..s.world.spirit),t("way.house."..duty),{link("summon")}
    end
    back.waybill="patternbook";back.way_terms="way_altar";back.way_route="way_terms"
    for _,id in ipairs({"way_counter","way_bearing","way_method","way_clause"}) do back[id]="way_altar" end
end
