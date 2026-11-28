-- SPDX-License-Identifier: MIT
-- A command keeps the same physical targets and units on mouse, keyboard, touch and XR.
Handling={}
local capacity=200
local objects={glass="measure_glass",pan="balance_pan",rack="drying_rack",tap="water_stop",
    pitcher="cold_pitcher",flask="charge_flask"}

function Handling.install(s)
    s.lab.measure=s.lab.measure or {at="rack",ml=0,stop_ml=50,tare_g=72,ledger={},sequence=0}
end

function Handling.commands(s)
    local m=s.lab.measure
    return {
        {verb="pick_up",target=objects.glass},
        {verb="place",target=objects.pan,object=objects.glass},
        {verb="inspect",target=objects.pan},
        {verb="adjust",target=objects.tap,amount=m.stop_ml%capacity+50,unit="mL"},
        {verb="pour",target=objects.glass,source=objects.pitcher,amount=m.stop_ml,unit="mL"},
        {verb="confirm",target=objects.flask,source=objects.glass,amount=m.ml,unit="mL"},
        {verb="pour",target=objects.pitcher,source=objects.glass,amount=m.ml,unit="mL"},
        {verb="place",target=objects.rack,object=objects.glass}
    }
end

local function apply(s,c)
    local m=s.lab.measure
    if c.verb=="pick_up" then
        if m.at=="hand" then return "measure_already",0 end
        m.at="hand";return "measure_lifted",3
    elseif c.verb=="place" then
        if m.at~="hand" then return "measure_hold",0 end
        m.at=c.target==objects.pan and "pan" or "rack";return "measure_placed",3
    elseif c.verb=="inspect" then return "measure_read",0
    elseif c.verb=="adjust" then m.stop_ml=c.amount;return "measure_adjusted",4
    elseif c.target==objects.glass then
        if m.at~="pan" then return "measure_pan",0 end
        if m.ml+c.amount>capacity then return "measure_capacity",0 end
        if not Practice.take(s.stock,"water",c.amount/1000) then return "empty",0 end
        m.ml=m.ml+c.amount;return "measure_poured",8
    elseif c.target==objects.pitcher then
        if m.ml==0 then return "measure_dry",0 end
        s.stock.water=s.stock.water+m.ml/1000;m.ml=0;return "measure_returned",8
    elseif m.ml==0 then return "measure_dry",0
    elseif m.at~="pan" then return "measure_pan",0
    elseif s.batch.stage~=0 or s.batch.water>0 then return "flask_full",0 end
    local kg=m.ml/1000
    m.ml=0
    return Practice.charge_flask(s,kg)
end

function Handling.perform(s,request)
    if type(request)~="table" then return "measure_stale",0 end
    for _,c in ipairs(Handling.commands(s)) do
        if c.verb==request.verb and c.target==request.target and c.source==request.source and
           c.object==request.object and c.amount==request.amount and c.unit==request.unit then
            local m=s.lab.measure
            local msg,dt=apply(s,c)
            m.sequence=m.sequence+1;c.sequence=m.sequence;c.result=msg
            c.glass_ml=m.ml;c.pan_g=m.at=="pan" and m.tare_g+m.ml-(m.offset_g or 0) or 0
            c.flask_g=math.floor(s.batch.water*1000+.5);c.pitcher_ml=math.floor(s.stock.water*1000+.5)
            m.ledger[#m.ledger+1]=c
            if #m.ledger>16 then table.remove(m.ledger,1) end
            if c.verb=="confirm" and dt>0 then
                local note=Practice.note(s,"measure_charge")
                note.measured=c.amount;note.received=s.batch.water*1000;note.tare=m.tare_g
            end
            return msg,dt
        end
    end
    return "measure_stale",0
end

function Handling.label(c)
    if c.verb=="place" and c.target==objects.rack then return "measure.rack" end
    if c.verb=="pour" and c.target==objects.pitcher then return "measure.return" end
    return "measure."..c.verb
end
