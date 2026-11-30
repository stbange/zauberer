-- SPDX-License-Identifier: MIT
Civilization={}
local C,L=Civilization,Overland

local places={"parish","market","capital","port","province"}
local livelihoods={
    ferry={yield=.77,jobs={"ferrier","fisher","fisher","miller","carrier","potter"}},
    roadside={yield=.71,jobs={"carrier","tavernkeeper","baker","farmer","mason","miller"}},
    hamlets={yield=.91,jobs={"farmer","farmer","herder","miller","herder","potter"}},
    market={yield=.43,jobs={"baker","carrier","scribe","dyer","mason","potter"}},
    capital={yield=.18,jobs={"scribe","baker","mason","dyer","carrier","tavernkeeper"}},
    port={yield=.24,jobs={"fisher","ferrier","carrier","carrier","mason","scribe"}},
    province={yield=.71,jobs={"farmer","herder","farmer","miller","carrier","mason"}},
}
local grant={rescue="record",rule="charter",research="measure",defend="watch"}
local phenomena={"river","ash","tide","canal"}
local cult_forms={"ferry","kiln","stars","spring"}

function C.livelihood(site)
    local kind=livelihoods[site.id] and site.id or site.style
    return kind,livelihoods[kind]
end

function C.generate(w)
    local era=World.stream(w.seed,741)
    local beliefs=World.stream(w.seed,742)
    local politics=World.stream(w.seed,743)
    local age=1360+era(180)
    local failure=age-210-era(350)
    local pre=age-2100-era(1400)
    local kind=phenomena[era(#phenomena)]
    local first=beliefs(#cult_forms)
    local other=(first+beliefs(#cult_forms-1)-1)%#cult_forms+1
    local chronicles={
        {id="landing",year=pre,site="parish"},
        {id="covenant",year=failure-210-era(120),site="province",cause="landing"},
        {id=kind,year=failure,site="parish",cause="covenant"},
        {id="settlement",year=failure+24+era(37),site="port",cause=kind},
        {id="foundation",year=failure+85+era(70),site="capital",cause="settlement"},
        {id="dispute",year=age-31-politics(21),site="market",cause="foundation"},
    }
    local contacts={}
    for i,axis in ipairs(Atlas.axes) do
        contacts[i]={id=axis,year=failure+6*i,house=politics(8),
            site=places[(i-1)%#places+1],witness=i%2==1 and "covenant" or kind}
    end
    w.civilization={version=2,government_version=Polities.version,year=age,epoch=failure,event=kind,chronicle=chronicles,contacts=contacts,
        cults={{god=beliefs(12),form=cult_forms[first],site="parish",founded=pre+37},
            {god=beliefs(12)+12,form=cult_forms[other],site="port",founded=pre+183}},
        houses={crown=politics(12),empire=politics(12),successor=politics(12)+12},
        succession=politics(2)==1 and "inheritance" or "election",
        vow={aim=grant[w.vow],witness=politics(8),event=kind,site=w.vow=="rule" and "capital" or "parish"}}
    if Traditions.enabled(w) then w.civilization.tradition_version=Traditions.version end
    w.civilization.charters={
        parish={holder="crown",rights="common",due="grain",since=chronicles[4].year},
        market={holder="council",rights="fair",due="silver",since=chronicles[5].year},
        capital={holder="crown",rights="levy",due="grain",since=chronicles[5].year},
        port={holder="empire",rights="quay",due="silver",since=chronicles[4].year},
        province={holder="empire",rights="pasture",due="waggons",since=chronicles[4].year},
    }
    w.landscape.scar={kind=kind,centre_x=w.landscape.home.river+65+era(80),centre_z=-1900-era(920)}
    local aftermath=World.stream(w.seed,746)
    local extra={
        {id="survey",year=failure-25-aftermath(35),site="province",cause="covenant"},
        {id="exodus",year=failure+8+aftermath(8),site="market",cause=kind},
        {id="port_grant",year=chronicles[4].year+8+aftermath(11),site="port",cause="settlement"},
        {id="rites",year=chronicles[5].year+21+aftermath(30),site="capital",cause="foundation"},
    }
    for _,event in ipairs(extra) do chronicles[#chronicles+1]=event end
    table.sort(chronicles,function(a,b) return a.year<b.year end)
    Wards.generate(w)
    w.civilization.sources={
        port_tide={site="port",ward="quay",year=failure,source_year=chronicles[1].year,
            custodian=Wards.at(L.site(w,"port"),"quay").keeper},
        province_stone={site="province",ward="court",year=failure,source_year=failure-1,
            custodian=Wards.at(L.site(w,"province"),"court").keeper},
    }
    HistoryRecords.install(w)
end

function C.household(w,site,index)
    local seed=L.hash(w.seed,755,site.name,index)
    local _,economy=C.livelihood(site)
    local trade=economy.jobs
    local charters=w.civilization.charters[site.id]
    return {id=site.id.."_"..index,name=seed%24+1,people=3+seed%5,
        work=trade[1+math.floor(seed/7)%#trade],trust=seed%11-5,
        patron=charters and charters.holder or "council"}
end

local function courier_signs(w,journey)
    local origin=L.site(w,journey.from)
    local destination=L.site(w,journey.to)
    local court=Wards.at(destination,"court")
    journey.messenger=journey.messenger or C.household(w,origin,origin.households+1).name
    journey.recipient=journey.recipient or (court and court.keeper or w.witness)
end

function C.install(s)
    if not s.world.civilization then return end
    HistoryRecords.install(s.world)
    local history=s.world.civilization
    history.government_version=history.government_version or Polities.version
    if Traditions.enabled(s.world) then history.tradition_version=history.tradition_version or Traditions.version end
    local rival={depart=7200,energy=2400,cargo=0,stage="home"}
    if s.civil then
        s.civil.rival=s.civil.rival or rival
        local journey=s.civil.courier or s.civil.testimony
        if journey then courier_signs(s.world,journey) end
        return
    end
    local supply={}
    for _,site in ipairs(s.world.landscape.places) do
        local people=site.households*(4+site.name%3)
        local consume=math.floor(people*.48)
        local _,economy=C.livelihood(site)
        local yield=math.floor(people*economy.yield)
        supply[site.id]={people=people,food=consume*(2+site.name%4),use=consume,yield=yield,
            credit=site.households*3,exports=0,imports=0}
    end
    s.civil={supply=supply,day=0,serial=0,debts=0,proof={},receipts={},witnesses={},rival=rival}
end

local function rival_clock(s)
    local job=s.civil.rival
    local time=s.life.seconds
    if job.stage=="home" and time>=job.depart then
        job.stage="journey"
        job.research=s.world.rival
    end
    if job.stage=="journey" and time>=job.depart+110 then
        local law=FieldMagic.law(s,"animate_a_stone_fox")
        if job.energy<law.energy_j then job.stage="rest";return end
        job.energy=job.energy-law.energy_j
        job.stage="bound"
        job.working=law.id
        job.cargo=1
    end
    if job.stage=="bound" and time>=job.depart+235 then
        job.stage="rest"
        job.delivered=job.cargo
        job.cargo=0
    end
end

function C.before(s)
    local c=s.civil
    if not c then return end
    local time=s.life.seconds
    local due=(c.day+1)*86400
    if c.cargo then due=math.min(due,c.cargo.eta) end
    if c.courier then due=math.min(due,c.courier.eta) end
    if c.migrant then due=math.min(due,c.migrant.eta) end
    local assembly=CharterAssembly.deadline(s)
    if assembly and assembly>time then due=math.min(due,assembly) end
    if due>time then return due-time end
end

function C.advance(s)
    local state=s.civil
    if not state then return end
    local day=math.floor(s.life.seconds/86400)
    local dawn=day>state.day
    if dawn then
        for _,stock in pairs(state.supply) do
            stock.food=math.min(40*stock.use,math.max(0,stock.food+(day-state.day)*(stock.yield-stock.use)))
        end
        state.day=day
    end
    local cargo=state.cargo
    if cargo and s.life.seconds>=cargo.eta then
        local stock=state.supply[cargo.to]
        stock.food=stock.food+cargo.kg
        stock.imports=stock.imports+cargo.kg
        state.receipts[#state.receipts+1]={id=cargo.id,to=cargo.to,kg=cargo.kg,day=day,from=cargo.from,paid=cargo.paid,
            loaded=cargo.loaded,arrived=cargo.eta,price=cargo.price,paid_at=cargo.paid_at}
        if cargo.relief then
            local claim=state.relief[cargo.to]
            claim.status,claim.received="received",cargo.eta
        end
        state.cargo=nil
        if #state.receipts>16 then table.remove(state.receipts,1) end
    end
    local courier=state.courier
    if courier and s.life.seconds>=courier.eta-1e-7 then
        state.courier=nil
        courier.arrived=courier.eta
        state.testimony=courier
        local note=Practice.note(s,"history_courier_arrived",courier.source)
        note.tag,note.origin="claim","land_capital"
        note.passages={{"history.courier_receipt",courier.year,"history.source."..courier.source},
            {"history.courier_signatures","history.person."..courier.messenger,"history.person."..courier.recipient}}
    end
    if (s.world.civilization.version or 1)>=2 then C.civic(s,dawn) end
    CharterAssembly.elapse(s)
    rival_clock(s)
end

function C.rival_pose(s)
    if not L.active(s) or not s.civil then return end
    local job=s.civil.rival
    if job.stage=="home" or job.stage=="rest" then return end
    local start=L.poi(s,"scriptorium")
    local quarry=L.poi(s,"specimen")
    local age=s.life.seconds-job.depart
    if job.stage=="journey" then
        local p=math.min(1,age/110)
        return start.x+(quarry.x-start.x)*p,start.z+(quarry.z-start.z)*p,false
    end
    local q=math.max(0,math.min(1,(age-128)/107))
    return quarry.x+(start.x-quarry.x)*q,quarry.z+(start.z-quarry.z)*q,true
end

local wagon_route,courier_route={},{}

local function courier_path(w,journey)
    local points,length=L.road_path(w,journey.from,journey.to)
    local site=L.site(w,journey.to)
    local ward=Wards.at(site,"court")
    if journey.court_door and ward then
        local building=L.building(site,ward)
        local x,z=L.building_point(building,0,L.hall.half_depth+.4)
        local last=points[#points]
        points[#points+1]={x,z}
        length=length+math.sqrt((x-last[1])^2+(z-last[2])^2)
    end
    return points,length
end

local function journey_pose(s,journey,route,started,speed)
    if route.world~=s.world or route.journey~=journey then
        if journey.dispatch then route.points,route.metres=courier_path(s.world,journey)
        else route.points,route.metres=L.road_path(s.world,journey.from,journey.to) end
        route.world,route.journey=s.world,journey
    end
    local points,length=route.points,route.metres
    if not points then return end
    started=started or journey.eta-math.ceil(length/speed)
    local time=math.max(0,math.min(1,(s.life.seconds-started)/(journey.eta-started)))
    local distance=length*time
    for i=2,#points do
        local a,b=points[i-1],points[i]
        local dx,dz=b[1]-a[1],b[2]-a[2]
        local metres=math.sqrt(dx*dx+dz*dz)
        if distance<=metres or i==#points then
            local share=math.min(1,distance/metres)
            return a[1]+share*dx,a[2]+share*dz,math.deg(math.atan2(dx,dz))
        end
        distance=distance-metres
    end
end

function C.wagon_pose(s)
    local cargo=L.active(s) and s.civil and s.civil.cargo
    if cargo then return journey_pose(s,cargo,wagon_route,cargo.loaded,.83) end
end

function C.courier_pose(s)
    local courier=L.active(s) and s.civil and s.civil.courier
    if courier then return journey_pose(s,courier,courier_route,courier.dispatch,1.14) end
end

local function near_site(s,id)
    if not L.active(s) then return false end
    local site=L.site(s.world,id)
    local x,z=L.position(s)
    return (x-site.x)^2+(z-site.z)^2<30^2
end

local function ward_office(s,kind)
    if not L.active(s) or s.land.ward~=kind then return end
    local ward=L.room_centre(s)
    local x,z=L.position(s)
    local ix,iz=L.room_point(s,0,-3)
    if (x-ix)^2+(z-iz)^2<2.8^2 then return s.land.room,ward end
end

function C.grain_desk(s)
    if not L.active(s) or not s.land.physical or s.land.ward=="chapel" then return end
    local site=s.land.room
    if not site or not s.civil.supply[site] then return end
    local x,z=L.position(s)
    local dx,dz=L.room_point(s,0,-3)
    if (x-dx)^2+(z-dz)^2<2.16^2 then return site end
end

local function treasury(s)
    return near_site(s,"capital") or C.grain_desk(s)=="capital" and s.land.ward=="court"
end

function C.grain_book(s,site)
    local state=s.civil
    local due=state.payables and state.payables[site] or 0
    local debt=site=="capital" and state.debts or 0
    local stock=state.supply[site]
    local records={}
    local cargo=state.cargo
    if cargo and (cargo.from==site or cargo.to==site) then records[1]=cargo end
    for i=#state.receipts,1,-1 do
        local receipt=state.receipts[i]
        if receipt.from==site or receipt.to==site then records[#records+1]=receipt end
    end
    return debt,due,stock.exports,stock.imports,records
end

function C.clerk(s)
    if not L.active(s) or not s.land.ward then return end
    local ward=L.room_centre(s)
    local wx,wz=L.room_point(s,1.6,-4.1)
    local x,z=wx-s.land.cx*L.chunk,wz-s.land.cz*L.chunk
    return {id=ward.id,site=s.land.room,person=true,office=true,x=x,z=z,
        y=L.height(s,x,z)+1.08,name=ward.keeper}
end

function C.ward_harm(s,clerk,integrity,seen)
    local c=s.civil
    local charter=s.world.civilization.charters[clerk.site]
    local court=charter.holder=="empire" and "province" or "capital"
    local distance=assert(L.road_distance(s.world,clerk.site,court))
    c.case_serial=(c.case_serial or 0)+1
    local record={serial=c.case_serial,clerk=clerk.name,ward=clerk.id,
        site=clerk.site,court=court,injury=integrity,seen=seen,occurred=s.life.seconds,
        due=s.life.seconds+math.ceil(distance/1.14)}
    c.cases=c.cases or {}
    c.cases[#c.cases+1]=record
    if #c.cases>12 then table.remove(c.cases,1) end
end

function C.claim(s,site)
    for _,claim in ipairs(s.civil.cases or {}) do
        if claim.court==site and not claim.heard then return claim end
    end
end

function C.copyist_present(s)
    local copyist=FieldMagic.state(s).people.copyist
    return s.world.civilization.version==1 or not copyist or (copyist.health or 100)>0
end

local function witness(s,source)
    local material=s.world.civilization.sources and s.world.civilization.sources[source]
    if material then return material.site==ward_office(s,material.ward) end
    if source=="silt" then
        return GreatTower.inside(s) and s.tower.floor==1 and not s.tower.flight
    elseif source=="copy" then
        return near_site(s,"parish") and C.copyist_present(s)
    elseif source=="beam" then return near_site(s,"market")
    elseif source=="seal" then return s.field.kind=="realm" and s.field.axis=="order"
    elseif source=="palace" then return near_site(s,"capital") end
    return false
end

local function record(s,source)
    local state=s.civil
    if not witness(s,source) then return "history_out_of_reach",0 end
    if state.proof[source] then return "history_already",0 end
    local w=s.world.civilization
    local material=w.sources and w.sources[source]
    local date=material and material.year or source=="copy" and w.epoch-9 or w.epoch
    local tag=(source=="copy" or source=="palace") and "claim" or "observation"
    state.proof[source]={year=date,tag=tag}
    local note=Practice.note(s,"history_read",source)
    note.passages={{"history.receipt",date,"history.event."..w.event,"history.source."..source}}
    if material then
        local claim=state.proof[source]
        claim.custodian,claim.site,claim.source_year=material.custodian,material.site,material.source_year
        note.tag,note.origin=tag,"land_ward_"..material.ward
        note.passages[#note.passages+1]={"history.source_chain",material.source_year,"history.person."..material.custodian}
    end
    HistoryRecords.record(s,source,state.proof[source],note)
    return "history_read",source=="seal" and 300 or 90
end

local function dispatch(s,from,to,buy)
    local c=s.civil
    if c.cargo then return "history_wagon_busy",0 end
    local a,b=c.supply[from],c.supply[to]
    if not a or a==b then return "history_out_of_reach",0 end
    local load=math.min(a.food-a.use*2,240)
    if load<80 then return "history_refused",0 end
    local price=math.ceil(load*.36)
    if buy and b.credit<price then return "history_no_credit",0 end
    if buy then
        b.credit=b.credit-price
        a.credit=a.credit+price
    else
        c.debts=c.debts+price
        c.payables=c.payables or {}
        c.payables[from]=(c.payables[from] or 0)+price
    end
    local elapsed=math.ceil(assert(L.road_distance(s.world,from,to))/.83)
    c.serial=c.serial+1
    c.cargo={id=c.serial,from=from,to=to,kg=load,eta=s.life.seconds+elapsed,paid=buy,price=price,
        loaded=s.life.seconds,paid_at=buy and s.life.seconds or nil}
    a.food=a.food-load;a.exports=a.exports+load
    return "history_dispatched",90
end

local function closest(s,from,eligible)
    local choice,nearest
    for _,id in ipairs(places) do
        if id~=from and eligible(s.civil.supply[id]) then
            local metres=L.road_distance(s.world,from,id)
            if not nearest or metres<nearest then choice,nearest=id,metres end
        end
    end
    return choice,nearest
end

local function move_household(s,id,delta)
    local stock=s.civil.supply[id]
    local _,economy=C.livelihood(L.site(s.world,id))
    stock.people=stock.people+delta
    stock.use=math.floor(stock.people*.48)
    stock.yield=math.floor(stock.people*economy.yield)
end

function C.civic(s,dawn)
    local c=s.civil
    local migrant=c.migrant
    if migrant and s.life.seconds>=migrant.eta then
        move_household(s,migrant.to,migrant.people)
        c.last_migration,migrant.arrived=migrant,migrant.eta
        c.migrant=nil
    end
    if not dawn then return end
    for _,id in ipairs(places) do
        local stock=c.supply[id]
        local relief=c.relief and c.relief[id]
        if relief and relief.status=="heard" then
            if stock.food>=2*stock.use then
                relief.status="enough"
            elseif not c.cargo then
                local donor=closest(s,id,function(other)
                    local load=math.min(other.food-2*other.use,240)
                    return load>=80 and stock.credit>=math.ceil(load*.36)
                end)
                if donor then
                    assert(dispatch(s,donor,id,true)=="history_dispatched")
                    relief.status,relief.wagon,relief.donor="ordered",c.cargo.id,donor
                    c.cargo.relief=true
                else relief.status="refused" end
            end
        end
        stock.need_days=stock.food<stock.use and (stock.need_days or 0)+1 or 0
        if stock.need_days>=4 and not c.migrant and stock.people>10 then
            local refuge,metres=closest(s,id,function(other) return other.food>=3*other.use end)
            if refuge then
                local origin=L.site(s.world,id)
                stock.departures=(stock.departures or 0)+1
                local family=C.household(s.world,origin,stock.departures)
                stock.need_days=0
                move_household(s,id,-family.people)
                c.migrant={household=family.id,name=family.name,people=family.people,from=id,to=refuge,
                    departed=s.life.seconds,eta=s.life.seconds+math.ceil(metres/.89)}
            end
        end
    end
end

local function send_courier(s,source)
    if source~="market" and source~="parish" then return "history_out_of_reach",0 end
    if not near_site(s,source) then return "history_out_of_reach",0 end
    local c=s.civil
    if c.courier or c.testimony then return "history_already",0 end
    local evidence=source=="market" and "beam" or "copy"
    local claim=c.proof[evidence]
    if not claim then return "history_need_witness",0 end
    local funds=c.supply[source]
    if funds.credit<18 then return "history_no_credit",0 end
    local journey={from=source,to="capital",source=evidence,year=claim.year,dispatch=s.life.seconds,court_door=true}
    local _,metres=courier_path(s.world,journey)
    journey.eta=s.life.seconds+math.ceil(metres/1.14)
    courier_signs(s.world,journey)
    funds.credit=funds.credit-18
    c.courier=journey
    return "history_courier_sent",180
end

local clauses={passage=true,repair=true,toll=true}

function C.oath_place(s)
    if not L.active(s) or s.land.room~="parish" then return false end
    local ix,iz=L.room_point(s,0,-3)
    local x,z=L.position(s)
    return (x-ix)^2+(z-iz)^2<2.8^2
end

function C.oath_offer(s)
    local offer=s.civil.oath_offer
    if offer and s.life.seconds<=offer.expires then return offer end
end

function C.oath_ready(s,seconds)
    if not C.oath_place(s) then return false end
    local offer=C.oath_offer(s)
    return offer and offer.answer and offer.answer.clause==offer.clause and
        s.life.seconds+seconds<=offer.expires and
        (offer.clause~="repair" or s.civil.supply.parish.credit>=18)
end

function C.oath_sign(s,m)
    if m.oath or not C.oath_ready(s,0) then return false end
    local c=s.civil
    local offer=c.oath_offer
    m.oath={clause=offer.clause,first=s.id,second=offer.answer.person,offered=offer.offered,
        accepted=offer.answer.at,signed=s.life.seconds,station="parish"}
    c.oath_offer=nil
    if offer.clause=="repair" then
        c.supply.parish.credit=c.supply.parish.credit-18
        c.repair_fund=18
    end
    local note=Practice.note(s,"history_joint_oath",offer.clause)
    note.tag,note.origin="observation","land_parish"
    note.passages={{"history.oath_signed","history.clause."..offer.clause,"history.person."..m.oath.second}}
    return true
end

function C.act(s,id,value)
    local c=s.civil
    if not c then return end
    if id=="history_evidence" then return record(s,value) end
    if id=="history_measure_outcrop" then return HistoryRecords.measure_outcrop(s,value) end
    if id=="history_compare_outcrop" then return HistoryRecords.compare_outcrop(s) end
    if id=="history_copy_roll" then return Polities.copy(s,value) end
    if id=="faith_copy" then return Traditions.copy(s,value) end
    if id=="faith_compare" then return Traditions.compare(s) end
    if id=="history_assembly_call" or id=="history_assembly_seal" or id=="history_delegate" then
        local site,ward=ward_office(s,"court")
        if not site then site,ward=ward_office(s,"guild") end
        if not ward or CharterAssembly.offices[site]~=ward.kind then return "history_out_of_reach",0 end
        return CharterAssembly.act(s,id,site,ward.keeper,value)
    end
    if id=="history_hear_injury" then
        local place=ward_office(s,"court")
        local claim=place and C.claim(s,place)
        if not claim then return "history_out_of_reach",0 end
        if s.life.seconds<claim.due then return "history_claim_transit",0 end
        claim.heard=s.life.seconds
        claim.resolution=claim.seen and "testimony" or "unidentified"
        local note=Practice.note(s,"history_case_heard",claim.serial)
        note.tag,note.origin="claim","land_ward_court"
        note.passages={{"history.court_claim",claim.serial,"history.person."..claim.clerk,claim.injury},
            {"history.case_"..claim.resolution}}
        return "history_case_heard",180
    end
    if id=="history_grain_petition" then
        local place,ward=ward_office(s,"granary")
        if not place then return "history_out_of_reach",0 end
        c.relief=c.relief or {}
        local filed=c.relief[place]
        if filed and (filed.status=="heard" or filed.status=="ordered" or s.life.seconds-filed.opened<86400) then
            return "history_already",0
        end
        local stock=c.supply[place]
        if stock.food>=2*stock.use then return "history_grain_enough",0 end
        c.relief[place]={status="heard",opened=s.life.seconds,keeper=ward.keeper,food=stock.food}
        return "history_grain_heard",60
    end
    if id=="history_oath_offer" or id=="history_oath_answer" or id=="history_oath_withdraw" then
        if not C.oath_place(s) then return "history_out_of_reach",0 end
        local marks=s.tower.experiments
        if marks and marks.oath then return "history_already",0 end
        if id=="history_oath_withdraw" then
            c.oath_offer=nil
            return "history_oath_withdrawn",2
        end
        if id=="history_oath_offer" then
            if not (clauses[value] and c.proof.copy and c.reproduced) then return "history_refused",0 end
            c.oath_offer={clause=value,offered=s.life.seconds,expires=s.life.seconds+60}
            return "history_oath_offered",2
        end
        local offer=C.oath_offer(s)
        if not offer or offer.answer then return "history_refused",0 end
        local clause=offer.clause
        if (clause=="repair" and c.supply.parish.credit<18) or (clause=="toll" and not c.regency) then
            clause="passage"
        end
        offer.answer={clause=clause,person=s.world.witness,at=s.life.seconds}
        return clause==offer.clause and "history_oath_assented" or "history_oath_countered",3
    end
    if id=="history_watch_quarry" then
        if not near_site(s,"parish") then return "history_out_of_reach",0 end
        local quarry=L.poi(s,"specimen")
        if (s.x-quarry.x)^2+(s.z-quarry.z)^2>4^2 then return "history_out_of_reach",0 end
        local job=c.rival
        if job.stage=="rest" then return "history_quarry_empty",0 end
        local elapsed=s.life.seconds-job.depart
        local seconds=elapsed<0 and math.min(-elapsed,300) or elapsed<110 and math.min(110-elapsed,30) or 12
        return "history_quarry_watched",math.max(.01,seconds)
    end
    if id=="history_rival" then
        local x,z,bound=C.rival_pose(s)
        if not bound or (x-s.x)^2+(z-s.z)^2>16^2 or not FieldMagic.along(s,x,z) then
            return "history_out_of_reach",0
        end
        if c.witnesses.fox then return "history_already",0 end
        c.witnesses.fox={mage=s.world.rival,working=c.rival.working,cargo=c.rival.cargo,seconds=s.life.seconds}
        local note=Practice.note(s,"history_rival",c.rival.working)
        note.passages={{"history.rival_record","rival."..s.world.rival,c.rival.cargo}}
        return "history_rival",5
    end
    if id=="history_dispatch" and type(value)=="table" then
        if not treasury(s) then return "history_out_of_reach",0 end
        return dispatch(s,value.from,"capital",value.paid)
    end
    if id=="history_courier" then return send_courier(s,value) end
    if id=="history_settle" then
        if not treasury(s) or c.debts==0 then return "history_out_of_reach",0 end
        local b=c.supply.capital
        if b.credit<c.debts then return "history_no_credit",0 end
        local amount=c.debts
        b.credit=b.credit-amount
        for source,debt in pairs(c.payables or {}) do c.supply[source].credit=c.supply[source].credit+debt end
        for _,receipt in ipairs(c.receipts) do
            if receipt.to=="capital" and receipt.loaded and not receipt.paid_at then receipt.paid_at=s.life.seconds end
        end
        local cargo=c.cargo
        if cargo and cargo.to=="capital" and not cargo.paid and not cargo.paid_at then cargo.paid_at=s.life.seconds end
        c.debts,c.payables=0,nil
        return "history_settled",90
    end
    if id=="history_compare" then
        local p=c.proof
        if c.reproduced then return "history_already",0 end
        local first,second=HistoryRecords.independent(s)
        if not first then return "history_need_witness",0 end
        if not GreatTower.inside(s) or (s.tower.floor~=8 and s.tower.floor~=14) then
            return "history_out_of_reach",0
        end
        c.reproduced=true
        c.reproduction={sources={first,second},year=p[first].year,at=s.life.seconds}
        local note=Practice.note(s,"history_reproduced",s.world.civilization.event)
        note.passages={{"history.proof_summary",s.world.civilization.epoch,"history.event."..s.world.civilization.event},
            {"history.proof_pair","history.source."..first,"history.source."..second}}
        return "history_reproduced",180
    end
    if id=="history_petition" then
        if not near_site(s,"capital") or not c.proof.palace then return "history_out_of_reach",0 end
        if not c.reproduced or c.debts>0 then return "history_refused",0 end
        if c.charter then return "history_already",0 end
        c.charter={given=s.life.seconds,seal=s.world.civilization.houses.crown,consent=true}
        return "history_petitioned",600
    end
    if id=="history_succession" then
        if not near_site(s,"capital") or not c.charter or c.debts>0 then return "history_refused",0 end
        if c.regency then return "history_already",0 end
        if c.assembly then return "history_assembly_pending",0 end
        local w=s.world.civilization
        local attested=c.testimony and c.testimony.year==w.epoch
        if value=="heir" and w.succession=="election" and #c.receipts==0 and not attested then return "history_refused",0 end
        local ruler=value=="heir" and w.houses.successor or w.houses.crown
        c.regency={ruler=ruler,year=w.year+math.floor(c.day/365),endorsed=s.life.seconds}
        return "history_succeeded",420
    end
    if id=="history_offering" then
        local tower=GreatTower.at_station(s,"oratory")
        local ward=ward_office(s,"chapel")
        if not tower and not ward and not near_site(s,"port") and not near_site(s,"parish") then return "history_out_of_reach",0 end
        if c.last_offering==c.day then return "history_already",0 end
        if not Practice.take(s.stock,"water",.1) then return "empty",0 end
        c.last_offering=c.day
        local chosen=s.world.civilization.cults[(ward=="port" or near_site(s,"port")) and 2 or 1]
        c.answer={god=chosen.god,site=chosen.site,at=s.life.seconds,sign="bell"}
        if tower then
            local note=Practice.note(s,"history_offered",chosen.god)
            note.tag,note.origin="observation","oratory"
            note.passages={{"history.answer","history.person."..chosen.god}}
        end
        return "history_offered",120
    end
end

function C.person_name(id,t) return t("history.person."..id) end

function C.fulfil(s)
    local c=s.civil
    if not c or c.vow_complete then return end
    local w=s.world.civilization
    c.vow_complete={event=w.event,year=w.epoch,witness=w.vow.witness,aim=w.vow.aim,
        site=w.vow.site,seconds=s.life.seconds,vow=s.world.vow}
    local note=Practice.note(s,"history_vow_kept",w.vow.aim)
    note.passages={{"history.ending."..s.world.vow,"history.person."..w.vow.witness,"history.event."..w.event}}
end

function C.site_name(w,site,t)
    return string.format(t("history.place_name"),t("history.place."..site.name),t("loc.land_"..site.id))
end

function C.summary(s,t)
    local w=s.world.civilization
    if not w then return "" end
    local result={}
    for _,e in ipairs(w.chronicle) do
        local place=C.site_name(s.world,L.site(s.world,e.site),t)
        result[#result+1]=string.format(t("history.era"),e.year,place,t("history.event."..e.id))
        if e.second then
            result[#result+1]=string.format(t("history.two_causes"),t("history.event."..e.cause),t("history.event."..e.second))
        end
    end
    return table.concat(result,"\n")
end
