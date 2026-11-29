-- SPDX-License-Identifier: MIT
TowerRepairs={}
local R,T=TowerRepairs,GreatTower
local shift,fee=21600,7

local function passage_open(s)
    for i=T.foot,T.forge-1 do
        local doors=s.tower.doors
        if doors[T.door_key({lower=i,lane=1})] and doors[T.door_key({lower=i,lane=2})] then return false end
    end
    return true
end

function R.worker(s)
    local house=s.tower.household
    local fitter=house.fitter
    if not fitter or s.life.seconds>=fitter.leaves then return end
    if s.life.seconds<fitter.arrives then return fitter,"road" end
    if not fitter.entered and not passage_open(s) then return fitter,"stairs" end
    return fitter,"forge"
end

function R.next(s)
    local house=s.tower.household
    local fitter=house.fitter
    local time=s.life.seconds
    local next_time=math.huge
    if fitter then
        if fitter.arrives>time then next_time=fitter.arrives end
        if fitter.leaves>time then next_time=math.min(next_time,fitter.leaves) end
    end
    local job=house.repair
    if job and not job.closed then
        if job.finish and job.finish>time then next_time=math.min(next_time,job.finish) end
        if job.prepare>time then next_time=math.min(next_time,job.prepare) end
        local w=s.works
        if w.linkage and w.cell>0 and w.drive_seconds>0 then
            next_time=math.min(next_time,time+math.min(w.drive_seconds,w.cell/8))
        end
    end
    return next_time
end

local function refund(s,job,reason)
    s.stock.binder=s.stock.binder+job.filler
    job.stage,job.reason,job.filler,job.closed="cancelled",reason,0,s.life.seconds
end

function R.advance(s)
    local house=s.tower.household
    local fitter,place=R.worker(s)
    if place=="forge" then fitter.entered=fitter.entered or s.life.seconds end
    local job=house.repair
    if not job or job.closed then return end
    if not fitter then return refund(s,job,"shift") end
    local w=s.works
    if job.part~=w.part or job.fitting~=(w.fitting or 0) or not Workshop.needs_repair(s) then
        return refund(s,job,"changed")
    end
    if place=="stairs" then job.reason="stairs";return end
    local time=s.life.seconds
    if time<job.prepare then return end
    if w.linkage and (w.drive_seconds>0 or w.pump) then
        job.stage,job.finish,job.reason="ordered",nil,"running"
        return
    end
    if not job.finish then
        job.stage,job.finish,job.reason="working",time+180,nil
    elseif time>=job.finish then
        w.drive_seconds,w.pump,w.hourglass=0,false,0
        Workshop.refit(s)
        job.stage,job.closed,job.filler,job.cycles="complete",job.finish,0,w.wear
        house.repairs=(house.repairs or 0)+1
        local note=Practice.note(s,"tower_fitter_receipt",job.part)
        note.tag,note.origin="observation","workshop"
        note.passages={{"tower.fitter_receipt","history.person."..fitter.name,"part."..job.part,w.wear}}
    end
end

function R.act(s,id)
    local house=s.tower.household
    local time=s.life.seconds
    local floor=s.tower.floor
    local fitter=R.worker(s)
    if id=="tower_hire_fitter" then
        if floor~=T.foot then return "not_ready",0 end
        if fitter then return "tower_fitter_on_shift",0 end
        if house.purse<fee then return "tower_fitter_no_pay",0 end
        local parish=Overland.site(s.world,"parish")
        local citizen
        for index=1,parish.households do
            local candidate=Civilization.household(s.world,parish,index)
            if candidate.work=="miller" and (not house.worker or candidate.id~=house.worker.home) then
                citizen=candidate
                break
            end
        end
        if not citizen then return "tower_fitter_no_worker",0 end
        local metres=assert(Overland.road_distance(s.world,"gate","parish"))
        local arrives=time+math.ceil(metres/1.08)+210
        house.purse,house.wages=house.purse-fee,house.wages+fee
        house.fitter={name=citizen.name,home=citizen.id,arrives=arrives,leaves=arrives+shift,wage=fee}
        return "tower_fitter_hired",60
    elseif floor==T.foot or floor==T.forge then
        local job=house.repair
        if id=="tower_cancel_repair" then
            if not job or job.closed then return "not_ready",0 end
            refund(s,job,"withdrawn")
            return "tower_fitter_cancelled",5
        end
        if not fitter then return "tower_fitter_away",0 end
        if job and not job.closed then return "tower_fitter_busy",0 end
        if not Workshop.needs_repair(s) then return "tower_fitter_no_fault",0 end
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        local w=s.works
        house.repair={fitting=w.fitting or 0,part=w.part,stage="ordered",prepare=math.max(fitter.arrives,time)+45,filler=1}
        return "tower_fitter_ordered",12
    end
end
