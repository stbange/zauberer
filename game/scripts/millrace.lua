-- SPDX-License-Identifier: MIT
Millrace={}
local M,L=Millrace,Overland
local headbox_kg,meadow_limit=6000,6000

function M.enabled(w) return w.landscape and w.landscape.version>=3 end

function M.points(w)
    local parish=L.site(w,"parish")
    local z=parish.z-40
    local x=L.river_x(w,z)
    local side=x<parish.x and 1 or -1
    return { {"millrace_mark",x+side*12,z},
        {"millrace_intake",L.river_x(w,z-7)+side*10.7,z-7},
        {"millrace_meadow",x+side*19,z+5} }
end

local function ledger(s)
    local m=s.tower and s.tower.experiments
    return m and m.millrace
end

function M.check(s)
    if not L.active(s) or s.land.room or FieldMagic.height(s)>0 then return "field_millrace_bank" end
    local mark=M.points(s.world)[1]
    local x,z=L.position(s)
    if (x-mark[2])^2+(z-mark[3])^2>2.16^2 then return "field_millrace_bank" end
    local water=ledger(s)
    if water and water.job then return "field_millrace_active" end
    if water and (water.upstream<=0 or water.meadow>=meadow_limit) then return "field_millrace_dry" end
end

function M.start(s,law,m)
    if M.check(s) then return 0 end
    local flow=m.millrace or {upstream=headbox_kg,meadow=0,diverted=0}
    local amount=math.min(law.magnitude,flow.upstream,meadow_limit-flow.meadow)
    local start=s.life.seconds
    flow.job={began=start,ends=start+law.duration_s,kg=amount,done=0}
    m.millrace=flow
    return amount
end

function M.read(s)
    local flow=ledger(s)
    if not flow then return headbox_kg,0,0,0 end
    local job=flow.job
    return flow.upstream,flow.meadow,job and math.max(0,job.ends-s.life.seconds) or 0,flow.diverted
end

function M.deadline(s)
    local flow=ledger(s)
    return flow and flow.job and flow.job.ends
end

function M.advance(s,flow)
    local job=flow.job
    if not job then return end
    local time=s.life.seconds
    local fraction=math.min(1,(time-job.began)/(job.ends-job.began))
    local moved=math.floor(job.kg*fraction)-job.done
    if moved>0 then
        flow.upstream=flow.upstream-moved
        flow.meadow=flow.meadow+moved
        flow.diverted=flow.diverted+moved
        job.done=job.done+moved
    end
    if time>=job.ends then
        local note=Practice.note(s,"millrace_record")
        note.tag,note.origin="trial","millrace_mark"
        note.passages={{"millrace.receipt",job.done/1000,flow.upstream/1000,flow.meadow/1000}}
        flow.job=nil
    end
end
