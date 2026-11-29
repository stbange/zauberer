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
    w.civilization={version=1,year=age,epoch=failure,event=kind,chronicle=chronicles,contacts=contacts,
        cults={{god=beliefs(12),form=cult_forms[first],site="parish",founded=pre+37},
            {god=beliefs(12)+12,form=cult_forms[other],site="port",founded=pre+183}},
        houses={crown=politics(12),empire=politics(12),successor=politics(12)+12},
        succession=politics(2)==1 and "inheritance" or "election",
        vow={aim=grant[w.vow],witness=politics(8),event=kind,site=w.vow=="rule" and "capital" or "parish"}}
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

function C.install(s)
    if not s.world.civilization then return end
    local rival={depart=7200,energy=2400,cargo=0,stage="home"}
    if s.civil then s.civil.rival=s.civil.rival or rival;return end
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
    if due>time then return due-time end
end

function C.advance(s)
    local state=s.civil
    if not state then return end
    local day=math.floor(s.life.seconds/86400)
    if day>state.day then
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
        state.receipts[#state.receipts+1]={id=cargo.id,to=cargo.to,kg=cargo.kg,day=day}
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
        note.passages={{"history.courier_receipt",courier.year,"history.source."..courier.source}}
    end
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

local function near_site(s,id)
    if not L.active(s) then return false end
    local site=L.site(s.world,id)
    local x,z=L.position(s)
    return (x-site.x)^2+(z-site.z)^2<30^2
end

local function witness(s,source)
    if source=="silt" then
        return GreatTower.inside(s) and s.tower.floor==1 and not s.tower.flight
    elseif source=="copy" then return near_site(s,"parish")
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
    local date=source=="copy" and w.epoch-9 or w.epoch
    local tag=(source=="copy" or source=="palace") and "claim" or "observation"
    state.proof[source]={year=date,tag=tag}
    local note=Practice.note(s,"history_read",source)
    note.passages={{"history.receipt",date,"history.event."..w.event,"history.source."..source}}
    return "history_read",source=="seal" and 300 or 90
end

local function dispatch(s,from,buy)
    if not near_site(s,"capital") then return "history_out_of_reach",0 end
    local c=s.civil
    if c.cargo then return "history_wagon_busy",0 end
    local a,b=c.supply[from],c.supply.capital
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
    local elapsed=math.ceil(assert(L.road_distance(s.world,from,"capital"))/.83)
    c.serial=c.serial+1
    c.cargo={id=c.serial,from=from,to="capital",kg=load,eta=s.life.seconds+elapsed,paid=buy,price=price}
    a.food=a.food-load;a.exports=a.exports+load
    return "history_dispatched",90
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
    local eta=s.life.seconds+math.ceil(assert(L.road_distance(s.world,source,"capital"))/1.14)
    funds.credit=funds.credit-18
    c.courier={from=source,to="capital",source=evidence,year=claim.year,dispatch=s.life.seconds,eta=eta}
    return "history_courier_sent",180
end

function C.act(s,id,value)
    local c=s.civil
    if not c then return end
    if id=="history_evidence" then return record(s,value) end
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
    if id=="history_dispatch" and type(value)=="table" then return dispatch(s,value.from,value.paid) end
    if id=="history_courier" then return send_courier(s,value) end
    if id=="history_settle" then
        if not near_site(s,"capital") or c.debts==0 then return "history_out_of_reach",0 end
        local b=c.supply.capital
        if b.credit<c.debts then return "history_no_credit",0 end
        local amount=c.debts
        b.credit=b.credit-amount
        for source,debt in pairs(c.payables or {}) do c.supply[source].credit=c.supply[source].credit+debt end
        c.debts,c.payables=0,nil
        return "history_settled",90
    end
    if id=="history_compare" then
        local p=c.proof
        if c.reproduced then return "history_already",0 end
        if not (p.silt and (p.beam or p.seal)) then return "history_need_witness",0 end
        if not GreatTower.inside(s) or (s.tower.floor~=8 and s.tower.floor~=14) then
            return "history_out_of_reach",0
        end
        c.reproduced=true
        local note=Practice.note(s,"history_reproduced",s.world.civilization.event)
        note.passages={{"history.proof_summary",s.world.civilization.epoch,"history.event."..s.world.civilization.event}}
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
        local w=s.world.civilization
        local attested=c.testimony and c.testimony.year==w.epoch
        if value=="heir" and w.succession=="election" and #c.receipts==0 and not attested then return "history_refused",0 end
        local ruler=value=="heir" and w.houses.successor or w.houses.crown
        c.regency={ruler=ruler,year=w.year+math.floor(c.day/365),endorsed=s.life.seconds}
        return "history_succeeded",420
    end
    if id=="history_offering" then
        local tower=GreatTower.inside(s) and s.tower.floor==14 and not s.tower.flight
        if not tower and not near_site(s,"port") and not near_site(s,"parish") then return "history_out_of_reach",0 end
        if c.last_offering==c.day then return "history_already",0 end
        if not Practice.take(s.stock,"water",.1) then return "empty",0 end
        c.last_offering=c.day
        local chosen=s.world.civilization.cults[near_site(s,"port") and 2 or 1]
        c.answer={god=chosen.god,site=chosen.site,at=s.life.seconds,sign="bell"}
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
    end
    return table.concat(result,"\n")
end
