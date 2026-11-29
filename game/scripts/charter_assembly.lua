-- SPDX-License-Identifier: MIT
CharterAssembly={offices={capital="court",market="guild",province="court"},districts={"market","province"}}
local A=CharterAssembly
local charter_fee,road_silver,ration_kg=6,24,120

local function received_wagon(c)
    for _,receipt in ipairs(c.receipts) do
        if receipt.to=="capital" then return true end
    end
end

function A.deadline(s)
    local open=s.civil.assembly
    if not open or open.result then return end
    local due=open.closes
    for _,vote in pairs(open.votes) do
        if not vote.arrived then due=math.min(due,vote.eta) end
    end
    return due
end

function A.elapse(s)
    local open=s.civil.assembly
    if not open or open.result then return end
    for _,vote in pairs(open.votes) do
        if not vote.arrived and vote.eta<=s.life.seconds+1e-7 then vote.arrived=vote.eta end
    end
end

function A.majority(open)
    local tally={heir=0,regency=0}
    for _,vote in pairs(open.votes) do
        if vote.arrived and vote.arrived<=open.closes then tally[vote.choice]=tally[vote.choice]+1 end
    end
    if tally.heir>=2 then return "heir" end
    if tally.regency>=2 then return "regency" end
end

local function ratify(s,open)
    local c,w,time=s.civil,s.world.civilization,s.life.seconds
    local winner=A.majority(open)
    if not winner and time<open.closes then return "history_assembly_wait",0 end
    if winner and c.debts>0 then return "history_assembly_debt",0 end
    local capital=c.supply.capital
    for site,vote in pairs(open.votes) do
        local accepted=vote.arrived and vote.arrived<=open.closes and vote.choice==winner
        if vote.silver then
            local recipient=accepted and c.supply[site] or capital
            recipient.credit=recipient.credit+vote.silver
        elseif vote.grain then
            if accepted then capital.relief_issued=(capital.relief_issued or 0)+vote.grain
            else capital.food=capital.food+vote.grain end
        end
    end
    open.sealed,open.result=time,winner or "empty"
    if not winner then return "history_assembly_failed",120 end
    local ruler=winner=="heir" and w.houses.successor or w.houses.crown
    c.regency={ruler=ruler,year=w.year+math.floor(c.day/365),endorsed=time,assembly=open.opened}
    local note=Practice.note(s,"history_assembly_ratified",winner)
    note.tag,note.origin="claim","land_ward_court"
    note.passages={{"history.assembly_result","history.candidate."..winner,"history.person."..ruler}}
    return "history_assembly_ratified",420
end

local function endorse(s,open,site,keeper,choice)
    local c,w,time=s.civil,s.world.civilization,s.life.seconds
    if open.votes[site] then return "history_already",0 end
    if choice~="heir" and choice~="regency" then return "history_out_of_reach",0 end
    local due=time+45+math.ceil(assert(Overland.road_distance(s.world,site,"capital"))/1.14)
    if due>open.closes then return "history_assembly_late",0 end
    local vote={choice=choice,keeper=keeper,dispatched=time+45,eta=due}
    local capital=c.supply.capital
    if site=="market" then
        if choice=="heir" then
            if capital.credit<road_silver then return "history_no_credit",0 end
            capital.credit=capital.credit-road_silver
            vote.silver=road_silver
        elseif c.debts>0 or not received_wagon(c) then return "history_assembly_need_wagon",0 end
    elseif choice=="heir" then
        if not c.testimony or c.testimony.year~=w.epoch then return "history_need_witness",0 end
    else
        if capital.food-capital.use<ration_kg then return "history_assembly_need_grain",0 end
        capital.food=capital.food-ration_kg
        vote.grain=ration_kg
    end
    open.votes[site]=vote
    return "history_assembly_sent",45
end

function A.act(s,id,site,keeper,value)
    local c,w,time=s.civil,s.world.civilization,s.life.seconds
    local open=c.assembly
    if (w.version or 1)<2 then return "history_out_of_reach",0 end
    if id=="history_delegate" and site and site~="capital" then
        if not open or open.result then return "history_assembly_unopened",0 end
        return endorse(s,open,site,keeper,value)
    end
    if site~="capital" or id=="history_delegate" then return "history_out_of_reach",0 end
    if id=="history_assembly_seal" then
        if not open or open.result then return "history_assembly_unopened",0 end
        return ratify(s,open)
    end
    if c.regency or open and not open.result then return "history_already",0 end
    if not c.charter then return "history_refused",0 end
    local capital=c.supply.capital
    if capital.credit<charter_fee then return "history_no_credit",0 end
    capital.credit=capital.credit-charter_fee
    local home={choice=w.succession=="inheritance" and "heir" or "regency",keeper=keeper,arrived=time}
    c.assembly={opened=time,closes=time+129600,votes={capital=home}}
    return "history_assembly_called",120
end
