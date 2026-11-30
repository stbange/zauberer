-- SPDX-License-Identifier: MIT
CivilizationUI={}

function CivilizationUI.attach(m,ui,t,fmt,link,action,button)
    local C,L=Civilization,Overland
    local function append_tradition(s,options,id)
        if Traditions.at_record(s)~=id then return end
        if not Traditions.read(s,id) then options[#options+1]=action("faith_copy","faith.copy."..id,id) end
        return t("faith.source."..id)
    end
    local function append_roll(s,options)
        local id=Polities.at_desk(s)
        if id then
            local learned=s.civil.rolls and s.civil.rolls[id]
            options[#options+1]=learned and link("history_polities") or action("history_copy_roll",nil,id)
            return t("loc.roll_"..id)
        end
    end
    local function council_body(s)
        local open=s.civil.assembly
        if not open then return t("history.assembly_unopened") end
        local lines={}
        if open.result=="empty" then lines[1]=t("history.assembly_failed")
        elseif open.result then
            lines[1]=fmt("history.assembly_result",t("history.candidate."..open.result),C.person_name(s.civil.regency.ruler,t))
        else
            lines[1]=fmt("history.assembly_time",math.max(0,math.ceil((open.closes-s.life.seconds)/60)))
        end
        for _,site in ipairs({"capital","market","province"}) do
            local name=C.site_name(s.world,L.site(s.world,site),t)
            local vote=open.votes[site]
            if not vote then lines[#lines+1]=fmt("history.assembly_no_vote",name)
            elseif vote.arrived then
                lines[#lines+1]=fmt("history.assembly_vote",name,C.person_name(vote.keeper,t),t("history.candidate."..vote.choice))
            elseif not open.result then
                lines[#lines+1]=fmt("history.assembly_transit",name,math.max(0,math.ceil((vote.eta-s.life.seconds)/60)))
            end
        end
        return table.concat(lines,"\n")
    end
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
    local function report(receipt)
        return fmt("history.courier_receipt",receipt.year,t("history.source."..receipt.source)).."\n"..
            fmt("history.courier_signatures",C.person_name(receipt.messenger,t),C.person_name(receipt.recipient,t))
    end
    extend("journal",function(_,options) table.insert(options,math.max(1,#options),link("history_chronicle")) end)
    extend("record_desk",function(s,options)
        options[#options+1]=link("history_chronicle")
        options[#options+1]=link("history_polities")
        options[#options+1]=action("history_compare")
        if Traditions.enabled(s.world) then options[#options+1]=action("faith_compare") end
        local strata=s.civil.outcrop
        if strata and strata.mm then
            if strata.reference then
                return fmt("history.cut_match",strata.year,t("history.source."..strata.reference))
            end
            options[#options+1]=action("history_compare_outcrop")
        end
    end)
    extend("land_remote",append_roll)
    extend("calorimeter",function(s,options)
        if GreatTower.inside(s) and s.tower.floor==8 then
            options[#options+1]=action("history_compare")
            if s.world.vow=="research" and s.civil.reproduced then options[#options+1]=action("fulfil") end
        end
    end)
    extend("oratory",function(s,options)
        options[#options+1]=link("history_beliefs")
        options[#options+1]=action("history_offering")
        return fmt("history.oratory_dedication",C.person_name(s.world.civilization.cults[1].god,t))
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
            local source=append_tradition(s,options,"order")
            if source then options[#options+1]=link("history_beliefs");return source end
        end
    end)
    for _,key in ipairs({"parish","market","capital","port","province"}) do
        local site=key
        extend("land_"..site,function(s,options)
            local copyist=site=="parish" and C.copyist_present(s)
            options[#options+1]=link("history_beliefs")
            options[#options+1]=link("history_census")
            options[#options+1]=link("satchel")
            if C.grain_desk(s)==site then options[#options+1]=link("history_grain_book") end
            if site=="market" then options[#options+1]=action("history_evidence","do.history_beam","beam") end
            if site=="market" or site=="parish" then
                options[#options+1]=action("history_courier",nil,site)
            end
            if site=="parish" then
                if copyist then options[#options+1]=action("history_evidence","do.history_copy","copy")
                else options[#options+1]=link("history_evidence") end
                if FieldMagicExpansion.revised_country(s) and C.oath_place(s) then
                    options[#options+1]=link("history_joint_oath")
                end
                options[#options+1]=link("routes")
                options[#options+1]=link("delegation")
            end
            if site=="capital" then
                options[#options+1]=action("history_evidence","do.history_palace","palace")
                options[#options+1]=action("history_dispatch","do.history_buy",{from="parish",paid=true})
                if (s.world.civilization.version or 1)>=2 then
                    options[#options+1]=action("history_dispatch","do.history_province_paid",{from="province",paid=true})
                end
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
            if site=="parish" then
                if not copyist then reading=reading.."\n"..t("history.copyist_away") end
                local strata=HistoryRecords.outcrop(s.world)
                if strata then
                    local dx,dz=strata.x-place.x,strata.z-place.z
                    reading=reading.."\n"..fmt("history.cut_directions",math.sqrt(dx^2+dz^2),
                        t("map."..Survey.bearing(dx,dz)))
                end
                local source=append_tradition(s,options,"parish")
                if source then reading=reading.."\n"..source end
            end
            if site=="capital" and s.civil.cargo then
                local cargo=s.civil.cargo
                reading=reading.."\n"..fmt("history.freight",cargo.id,cargo.kg,math.ceil((cargo.eta-s.life.seconds)/60))
            end
            if s.civil.courier and s.civil.courier.from==site then
                reading=reading.."\n"..fmt("history.courier_eta",math.ceil((s.civil.courier.eta-s.life.seconds)/60))
            elseif s.civil.testimony and site=="capital" then
                reading=reading.."\n"..report(s.civil.testimony)
            end
            return reading,C.site_name(s.world,place,t)
        end)
    end
    function m.history_joint_oath()
        local s=ui.run
        local marks=s.tower.experiments
        local oath=marks and marks.oath
        local title=t("loc.history_joint_oath")
        if oath then
            local line=fmt("history.oath_signed",t("history.clause."..oath.clause),
                C.person_name(oath.second or s.world.witness,t))
            return title,line,{}
        end
        local offer=C.oath_offer(s)
        local body=fmt("history.oath_intro",C.person_name(s.world.witness,t))
        local options={}
        if C.oath_place(s) then
            for _,clause in ipairs({"passage","repair","toll"}) do
                options[#options+1]=action("history_oath_offer","history.clause."..clause,clause)
            end
            if offer then
                body=body.."\n"..fmt("history.oath_open",t("history.clause."..offer.clause),
                    math.floor(offer.expires-s.life.seconds))
                if offer.answer then
                    body=body.."\n"..fmt("history.oath_answer",t("history.clause."..offer.answer.clause))
                else
                    options[#options+1]=action("history_oath_answer")
                end
                options[#options+1]=action("history_oath_withdraw")
            end
        end
        return title,body,options
    end
    function m.land_ford()
        local current,mm,limit,load,seconds=Ford.read(ui.run)
        local body=fmt("land.ford_reading",current,mm,limit,load,math.floor(seconds))
        return t("loc.land_ford"),body,{}
    end
    for _,kind in ipairs(Wards.kinds) do
        local id="land_ward_"..kind
        m[id]=function()
            local s=ui.run
            local inside=s.land.ward==kind
            local site,ward
            if inside then
                site=assert(L.site(s.world,s.land.room))
                ward=L.room_centre(s,site)
            else site,ward=Wards.near(s,kind,10) end
            if not ward then return t("loc."..id),"",{} end
            local c=s.civil
            local title=t("loc."..id)
            local body=fmt("history.ward",C.site_name(s.world,site,t),ward.lots,C.person_name(ward.keeper,t))
            local options={}
            if not inside then return title,body,{} end
            if C.grain_desk(s)==site.id then options[#options+1]=link("history_grain_book") end
            local stock=c.supply[site.id]
            body=body.."\n"..fmt("history.stocks",stock.people,math.floor(stock.food),stock.use,stock.yield,stock.credit)
            local roll=append_roll(s,options)
            if roll then body=body.."\n"..roll end
            if kind=="granary" then
                local relief=c.relief and c.relief[site.id]
                if relief then body=body.."\n"..t("history.relief."..relief.status) end
                options[#options+1]=action("history_grain_petition")
            elseif kind=="chapel" then
                local source=append_tradition(s,options,site.id)
                if source then body=body.."\n"..source end
                options[#options+1]=link("history_beliefs")
                options[#options+1]=action("history_offering")
            elseif kind=="quay" then
                options[#options+1]=action("history_evidence","do.history_tide","port_tide")
            elseif kind=="court" and site.id=="province" then
                options[#options+1]=action("history_evidence","do.history_stone","province_stone")
            end
            if kind=="court" then
                if c.testimony and c.testimony.to==site.id then body=body.."\n"..report(c.testimony) end
                if c.courier and c.courier.to==site.id and not (c.assembly and not c.assembly.result) then
                    options[#options+1]=action("wait")
                end
                local claim=C.claim(s,site.id)
                if claim then
                    body=body.."\n"..fmt("history.court_claim",claim.serial,C.person_name(claim.clerk,t),claim.injury)
                    options[#options+1]=action("history_hear_injury")
                end
            end
            if (s.world.civilization.version or 1)>=2 and CharterAssembly.offices[site.id]==kind then
                body=body.."\n"..council_body(s)
                local open=c.assembly
                if site.id=="capital" then
                    if open and not open.result then
                        options[#options+1]=action("history_assembly_seal")
                        options[#options+1]=action("wait")
                    elseif c.charter and not c.regency then options[#options+1]=action("history_assembly_call") end
                elseif open and not open.result and not open.votes[site.id] then
                    for _,choice in ipairs({"heir","regency"}) do
                        options[#options+1]=action("history_delegate","do.history_assembly_"..site.id.."_"..choice,choice)
                    end
                    options[#options+1]=action("wait")
                end
                options[#options+1]=link("satchel")
            end
            local movement=c.migrant or c.last_migration
            if movement and (movement.from==site.id or movement.to==site.id) then
                body=body.."\n"..fmt(movement.arrived and "history.migrant_arrived" or "history.migrant_away",
                    C.person_name(movement.name,t),movement.people,
                    C.site_name(s.world,L.site(s.world,movement.to),t))
            end
            return title,body,options
        end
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
            link("history_beliefs"),link("history_contacts"),link("history_evidence"),
            link("history_polities"),
            s.civil.assembly and link("history_assembly") or nil}
    end
    function m.history_polities()
        local s=ui.run
        local lines={t("polity.summary")}
        for _,id in ipairs(Polities.rolls) do
            if s.civil.rolls and s.civil.rolls[id] then
                lines[#lines+1]=Notebook.passages(Polities.passages(s.world,id),t)
            end
        end
        if #lines==1 then lines[2]=t("polity.unread") end
        if s.civil.regency then
            lines[#lines+1]=fmt("polity.current_result",C.person_name(s.civil.regency.ruler,t))
        end
        return t("loc.history_polities"),table.concat(lines,"\n\n"),{link("history_chronicle")}
    end
    function m.history_assembly() return t("loc.history_assembly"),council_body(ui.run),{} end
    function m.history_grain_book()
        local s=ui.run
        local title=t("loc.history_grain_book")
        local site=C.grain_desk(s)
        if not site then return title,t("msg.history_out_of_reach"),{} end
        local debt,due,exports,imports,records=C.grain_book(s,site)
        local text={C.site_name(s.world,L.site(s.world,site),t),fmt("history.grain_flows",exports,imports)}
        if site=="capital" then text[#text+1]=fmt("history.grain_debit",debt)
        else text[#text+1]=fmt("history.grain_credit",due) end
        for _,record in ipairs(records) do
            local other=L.site(s.world,record.from==site and record.to or record.from)
            local direction=record.from==site and "history.grain_to" or "history.grain_from"
            local line=fmt(direction,record.id,record.kg,t("history.place."..other.name))
            if record.day then line=line.." "..fmt("history.grain_received",record.day+1)
            else line=line.." "..fmt("history.grain_road",math.max(0,math.ceil((record.eta-s.life.seconds)/60))) end
            if record.price then
                local payment=(record.paid or record.paid_at) and "history.grain_paid" or "history.grain_unpaid"
                line=line.." "..fmt(payment,record.price)
            end
            text[#text+1]=line
        end
        local options={}
        if site=="capital" and (not s.land.ward or s.land.ward=="court") then
            options[#options+1]=action("history_dispatch","do.history_credit",{from="province",paid=false})
            options[#options+1]=action("history_dispatch","do.history_buy",{from="parish",paid=true})
            if debt>0 then options[#options+1]=action("history_settle") end
        end
        if records[1] and records[1].eta then options[#options+1]=action("wait") end
        return title,table.concat(text,"\n"),options
    end
    function m.land_wagon()
        local s=ui.run
        local cargo=s.civil.cargo
        local title=t("loc.land_wagon")
        if not cargo then return title,t("history.wagon_gone"),{} end
        local from,to=L.site(s.world,cargo.from),L.site(s.world,cargo.to)
        return title,fmt("history.wagon_board",cargo.id,cargo.kg,t("history.place."..from.name),
            t("history.place."..to.name)),{}
    end
    function m.land_courier()
        local courier=ui.run.civil.courier
        local title=t("loc.land_courier")
        if not courier then return title,t("msg.history_courier_arrived"),{} end
        return title,fmt("history.courier_case",C.person_name(courier.messenger,t),courier.year,
            t("history.source."..courier.source),C.site_name(ui.run.world,L.site(ui.run.world,courier.to),t)),{}
    end
    function m.land_outcrop()
        local reading=ui.run.civil.outcrop
        local body=t("history.cut_description")
        local options={}
        if reading and reading.mm then
            body=body.."\n"..fmt("history.cut_measure",reading.mm,t("history.cut_layer."..reading.kind))
        elseif reading then
            options[1]=action("history_measure_outcrop","do.history_cut_read","upper")
        else
            options[1]=action("history_measure_outcrop","do.history_cut_set","base")
        end
        return t("loc.land_outcrop"),body,options
    end
    function m.history_beliefs()
        local s=ui.run
        local w=s.world.civilization
        local text={}
        if Traditions.enabled(s.world) then
            for _,id in ipairs(Traditions.sources) do
                local copy=Traditions.read(s,id)
                text[#text+1]=copy and Notebook.passages(Traditions.passages(s.world,id),t)
                    or fmt("history.lead",t("faith.source."..id))
            end
            local comparison=Traditions.read(s,"comparison")
            if comparison then text[#text+1]=fmt("faith.conclusion",comparison.year) end
            if s.civil.answer then text[#text+1]=fmt("history.answer",C.person_name(s.civil.answer.god,t)) end
            return t("loc.history_beliefs"),table.concat(text,"\n\n"),{link("history_chronicle")}
        end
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
        local leads={"silt","copy","beam","seal","palace"}
        if s.world.civilization.sources then
            leads[#leads+1]="port_tide"
            leads[#leads+1]="province_stone"
        end
        for _,id in ipairs(leads) do
            local evidence=s.civil.proof[id]
            rows[#rows+1]=evidence and fmt("history.proof_line",t("history.tag."..evidence.tag),evidence.year,
                t("history.source."..id)) or fmt("history.lead",t("history.source."..id))
            if evidence then
                local passages=HistoryRecords.passages(s.world,id)
                if #passages>0 then rows[#rows+1]=Notebook.passages(passages,t) end
            end
        end
        if s.civil.reproduced then
            rows[#rows+1]=fmt("history.proof_summary",s.world.civilization.epoch,t("history.event."..s.world.civilization.event))
            local pair=s.civil.reproduction and s.civil.reproduction.sources
            if pair then rows[#rows+1]=fmt("history.proof_pair",t("history.source."..pair[1]),t("history.source."..pair[2])) end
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
