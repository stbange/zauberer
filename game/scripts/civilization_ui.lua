-- SPDX-License-Identifier: MIT
CivilizationUI={}

function CivilizationUI.attach(m,ui,t,fmt,link,action,button)
    local C,L=Civilization,Overland
    local function extend(id,func)
        local previous=m[id]
        m[id]=function()
            local title,body,options=previous()
            if ui.run and ui.run.civil then
                local extra,newtitle=func(ui.run,options)
                if extra then body=body.."\n\n"..extra end
                if newtitle then title=newtitle end
            end
            return title,body,options
        end
    end
    extend("journal",function(_,options) table.insert(options,math.max(1,#options),link("history_chronicle")) end)
    extend("record_desk",function(_,options)
        options[#options+1]=link("history_chronicle")
        options[#options+1]=action("history_compare")
    end)
    extend("calorimeter",function(s,options)
        if GreatTower.inside(s) and s.tower.floor==8 then
            options[#options+1]=action("history_compare")
            if s.world.vow=="research" and s.civil.reproduced then options[#options+1]=action("fulfil") end
        end
    end)
    extend("oratory",function(_,options)
        options[#options+1]=link("history_beliefs")
        options[#options+1]=action("history_offering")
    end)
    extend("victory",function(s,options)
        options[#options+1]=link("history_chronicle")
        local ending=s.civil.vow_complete
        if ending then
            return fmt("history.ending."..ending.vow,C.person_name(ending.witness,t),t("history.event."..ending.event))
        end
    end)
    extend("seep",function(_,options) options[#options+1]=action("history_evidence","do.history_silt","silt") end)
    extend("specimen",function(s,options)
        if L.active(s) then
            options[#options+1]=action("history_watch_quarry")
            if s.civil.rival.stage=="bound" then options[#options+1]=action("history_rival") end
            if s.civil.rival.stage=="journey" then return t("history.quarry_approach") end
            if s.civil.rival.stage=="bound" then return t("history.quarry_fox") end
        end
    end)
    extend("r_record",function(s,options)
        if s.field.kind=="realm" and s.field.axis=="order" then
            options[#options+1]=action("history_evidence","do.history_seal","seal")
        end
    end)
    for _,key in ipairs({"parish","market","capital","port","province"}) do
        local site=key
        extend("land_"..site,function(s,options)
            options[#options+1]=link("history_beliefs")
            options[#options+1]=link("history_census")
            if site=="market" then options[#options+1]=action("history_evidence","do.history_beam","beam") end
            if site=="market" or site=="parish" then
                options[#options+1]=action("history_courier",nil,site)
            end
            if site=="parish" then
                options[#options+1]=action("history_evidence","do.history_copy","copy")
                options[#options+1]=link("routes")
                options[#options+1]=link("delegation")
                options[#options+1]=link("satchel")
            end
            if site=="capital" then
                options[#options+1]=action("history_evidence","do.history_palace","palace")
                options[#options+1]=action("history_dispatch","do.history_buy",{from="parish",paid=true})
                options[#options+1]=action("history_dispatch","do.history_credit",{from="province",paid=false})
                options[#options+1]=action("history_settle")
                options[#options+1]=action("history_petition")
                options[#options+1]=action("history_succession","do.history_heir","heir")
                options[#options+1]=action("history_succession","do.history_regency","regency")
            end
            local place=L.site(s.world,site)
            local stock=s.civil.supply[site]
            local reading=fmt("history.stocks",stock.people,math.floor(stock.food),stock.use,stock.yield,stock.credit)
            reading=reading.."\n"..t("history.livelihood."..C.livelihood(place))
            local charter=s.world.civilization.charters[site]
            reading=reading.."\n"..fmt("history.charter",t("history.holder."..charter.holder),
                t("history.rights."..charter.rights),t("history.due."..charter.due),charter.since)
            if site=="capital" and s.civil.cargo then
                local cargo=s.civil.cargo
                reading=reading.."\n"..fmt("history.freight",cargo.id,cargo.kg,math.ceil((cargo.eta-s.life.seconds)/60))
            end
            if s.civil.courier then
                reading=reading.."\n"..fmt("history.courier_eta",math.ceil((s.civil.courier.eta-s.life.seconds)/60))
            elseif s.civil.testimony and site=="capital" then
                local receipt=s.civil.testimony
                reading=reading.."\n"..fmt("history.courier_receipt",receipt.year,t("history.source."..receipt.source))
            end
            return reading,C.site_name(s.world,place,t)
        end)
    end
    function m.history_chronicle()
        local s=ui.run
        local w=s.world.civilization
        local ruler=s.civil.regency and s.civil.regency.ruler or w.houses.crown
        local named=fmt("history.houses",C.person_name(ruler,t),C.person_name(w.houses.empire,t),
            C.person_name(w.houses.successor,t),t("history.succession."..w.succession),s.civil.debts)
        local motive=fmt("history.vow",t("history.aim."..w.vow.aim),C.person_name(w.vow.witness,t),
            t("history.event."..w.vow.event))
        return t("loc.history_chronicle"),C.summary(s,t).."\n\n"..named.."\n"..motive,{
            link("history_beliefs"),link("history_contacts"),link("history_evidence")}
    end
    function m.history_beliefs()
        local s=ui.run
        local w=s.world.civilization
        local text={}
        for i,cult in ipairs(w.cults) do
            local place=C.site_name(ui.run.world,L.site(ui.run.world,cult.site),t)
            text[i]=fmt("history.cult."..cult.form,C.person_name(cult.god,t),place,cult.founded)
        end
        if s.civil.answer then text[#text+1]=fmt("history.answer",C.person_name(s.civil.answer.god,t)) end
        return t("loc.history_beliefs"),table.concat(text,"\n\n"),{link("history_chronicle"),action("history_offering")}
    end
    function m.history_contacts()
        local text={}
        for i,contact in ipairs(ui.run.world.civilization.contacts) do
            text[i]=fmt("history.contact."..contact.id,contact.year,C.person_name(contact.house,t))
        end
        return t("loc.history_contacts"),table.concat(text,"\n\n"),{link("history_chronicle")}
    end
    function m.history_evidence()
        local s=ui.run
        local rows={}
        for _,id in ipairs({"silt","copy","beam","seal","palace"}) do
            local evidence=s.civil.proof[id]
            rows[#rows+1]=evidence and fmt("history.proof_line",t("history.tag."..evidence.tag),evidence.year,
                t("history.source."..id)) or fmt("history.lead",t("history.source."..id))
        end
        if s.civil.reproduced then
            rows[#rows+1]=fmt("history.proof_summary",s.world.civilization.epoch,t("history.event."..s.world.civilization.event))
        end
        return t("loc.history_evidence"),table.concat(rows,"\n"),{link("history_chronicle")}
    end
    function m.history_census()
        local s=ui.run
        local site=L.site(s.world,s.land and s.land.room or "parish")
        if L.active(s) and not s.land.room then
            local x,z=L.position(s)
            local distance=math.huge
            for _,place in ipairs(L.near_sites(s.world,x,z)) do
                local d=(x-place.x)^2+(z-place.z)^2
                if d<distance then site,distance=place,d end
            end
        end
        local list={}
        for i=1,math.min(8,site.households) do
            local family=C.household(s.world,site,i)
            list[#list+1]=fmt("history.household",C.person_name(family.name,t),t("history.trade."..family.work),
                family.people,t("history.holder."..family.patron))
        end
        return t("loc.history_census"),table.concat(list,"\n"),{}
    end
end
