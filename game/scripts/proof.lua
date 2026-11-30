-- SPDX-License-Identifier: MIT
-- Glassmaker's optical fork. Dilute cuts occupy one litre per kilogram.
Proof = {mass=.740, dose_umol=2, epsilon=20000, read_joules=2}
local tracer_share = {.12, .54}

function Proof.install(s)
    s.lab.proof = s.lab.proof or {papers=0, where="keeper", target=0, path_mm=10, zeroed=false}
end

function Proof.transmission(concentration_umol_l, path_mm)
    return 10 ^ (-Proof.epsilon * concentration_umol_l * 1e-6 * path_mm / 10)
end

function Proof.weight(s)
    local p = s.lab and s.lab.proof
    return p and p.where == "pack" and Proof.mass or 0
end

local function concentration(water_kg, cut)
    local yield_l = water_kg * (Lab.cut_end[cut] - Lab.cut_end[cut-1])
    return Proof.dose_umol * tracer_share[cut] / yield_l
end

function Proof.reference(s)
    return 100 * Proof.transmission(concentration(.2, s.world.laws[2].fraction), 10)
end

local function optical_bay(s)
    return GreatTower.inside(s) and s.tower.floor==GreatTower.measures and not s.tower.flight
end

local function stray_light(s)
    local fraction=TowerRooms.position(s,TowerRooms.find(s,"optical_bay"))
    local sky=Sky.read(s.world,s.life.seconds)
    local daylight=math.max(0,math.sin(math.rad(sky.altitude)))
    return fraction*(.045+.085*daylight)
end

function Proof.collect(b, cut, receiver, vapour, caught)
    local tracer = b.tracer
    if not tracer then return end
    local strength = concentration(b.water, cut)
    tracer.retort = tracer.retort - vapour * strength
    tracer.receivers[receiver] = tracer.receivers[receiver] + caught * strength
    tracer.waste = tracer.waste + (vapour - caught) * strength
end

function Proof.remove(b, receiver, mass, sink)
    local tracer = b.tracer
    if not tracer then return end
    local amount = tracer.receivers[receiver] * (mass / b.collected[receiver])
    tracer.receivers[receiver] = tracer.receivers[receiver] - amount
    tracer[sink] = tracer[sink] + amount
end

function Proof.act(s, action, value)
    local p, b = s.lab.proof, s.batch
    if action == "proof_trade" then
        if not s.outside or s.field.kind ~= "valley" then return "not_ready", 0 end
        if p.where == "keeper" and Atlas.load(s)+Proof.mass > Atlas.capacity(s)+1e-8 then return "pack_full", 0 end
        if not Practice.take(s.stock,"grain",1) then return "empty", 0 end
        if p.where == "keeper" then p.where = "pack" end
        p.papers = p.papers + 2
        return "proof_issued", 60
    end
    if s.outside or s.stair or p.where == "keeper" then return "proof_need_fork", 0 end
    if optical_bay(s) and not GreatTower.at_station(s,"proof") then return "proof_reach",0 end
    if p.where == "pack" then
        if action ~= "proof_mount" then return "proof_need_mount", 0 end
        p.where = "bench"
        return "proof_mounted", 45
    end
    if action == "proof_dose" then
        if b.tracer or b.water <= 0 or b.stage ~= 0 or b.energy > 0 then return "proof_need_cold", 0 end
        if p.papers == 0 then return "empty", 0 end
        p.papers = p.papers - 1
        b.tracer = {retort=Proof.dose_umol, receivers={0,0}, waste=0, fixed=0}
        return "proof_marked", 12
    elseif action == "proof_move" and (value == 0 or value == 1 or value == 2) then
        p.target = value
        return "proof_moved", 3
    elseif action == "proof_path" then
        p.path_mm = 30 - p.path_mm
        return "proof_moved", 3
    elseif action ~= "proof_read" then return "not_ready", 0 end

    local r = p.target
    if r ~= 0 and not p.zeroed then return "proof_need_blank", 0 end
    -- The beam is 5 mm above the base of a receiver of radius 26.5 mm.
    if r ~= 0 and b.collected[r] < math.pi * .0265^2 * .005 * 1000 then return "proof_shallow", 0 end
    if not Practice.take(s.life,"charge",Proof.read_joules) then return "no_charge", 0 end
    local strength = 0
    if r ~= 0 and b.tracer then strength = b.tracer.receivers[r] / b.collected[r] end
    local stray=optical_bay(s) and stray_light(s) or 0
    if r == 0 then p.zeroed,p.blank_stray=true,stray end
    local reading = math.floor(1000 * (Proof.transmission(strength,p.path_mm)+stray)/(1+(p.blank_stray or 0)) + .5)
    p.last = {receiver=r, path=p.path_mm, reading=reading}
    local note = Practice.note(s,"proof_reading")
    note.tag, note.origin = "trial", "proof"
    note.receiver, note.path, note.reading = r, p.path_mm, reading
    if optical_bay(s) then note.passages={{"proof.stray",100*stray,100*(p.blank_stray or 0)}} end
    return "proof_reading", 4
end

function Proof.line(row, t)
    return string.format(t("proof.result"), t("proof.target"..row.receiver), row.path, row.reading / 10)
end

function Proof.attach(m, ui, t, fmt, action)
    function m.proof_card()
        local s = ui.run
        return t("loc.proof_card"), fmt("proof.card", Proof.reference(s), s.lab.proof.papers),
            {action("proof_trade")}
    end
    function m.proof()
        local s = ui.run
        local p = s.lab.proof
        if p.where == "keeper" then return t("loc.proof"), t("proof.empty_stand"), {} end
        if p.where == "pack" then return t("loc.proof"), t("proof.loose"), {action("proof_mount")} end
        local body = fmt("proof.bench", t("proof.target"..p.target), p.path_mm, p.papers,
            t(p.zeroed and "proof.calibrated" or "proof.uncalibrated")) .. "\n" .. fmt("proof.margin",Proof.reference(s))
        if optical_bay(s) and GreatTower.at_station(s,"proof") then
            body=body.."\n"..fmt("proof.stray",100*stray_light(s),100*(p.blank_stray or 0))
        end
        if p.last then body = body .. "\n" .. fmt("proof.last",Proof.line(p.last,t)) end
        return t("loc.proof"), body, {action("proof_dose"),action("proof_move","do.proof_water",0),
            action("proof_move","do.proof_first",1),action("proof_move","do.proof_second",2),
            action("proof_path"),action("proof_read")}
    end
end
