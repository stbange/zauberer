-- MIT. All operations apply to the vessels and materials actually on the bench.
Practice = {}
Practice.vessel={x=2.98,y=1.0,z=-.85,radius=.048}

function Practice.target(s)
    local vessel=Practice.vessel
    local dx,dz=vessel.x-s.x,vessel.z-s.z
    local distance=math.sqrt(dx*dx+dz*dz+(1.62-vessel.y)^2)
    local yaw=math.rad(s.yaw);local in_front=-dx*math.sin(yaw)-dz*math.cos(yaw)>=0
    return not s.outside and not s.covered and in_front,distance
end

function Practice.new_batch()
    return {mass=0, water=0, order={}, grade=0, stage=0, receiver=1, collected={0,0},
        cuts={0,0}, residue=0, spill=0, mixed=0, turns=0}
end

function Practice.take(stock, key, amount)
    if (stock[key] or 0) < amount then return false end
    stock[key] = stock[key] - amount
    return true
end

function Practice.note(s, kind, value)
    local note = {kind=kind, value=value or "", seconds=math.floor(s.life.seconds)}
    s.notes[#s.notes+1] = note
end

function Practice.cast(s, visible, distance)
    local law, selected = s.world.laws[1], s.spell
    if #selected ~= #law.order then return "incomplete", 0 end
    local ingredient
    for _, item in ipairs(selected) do
        if item.class == "ingredient" then ingredient = item.value end
    end
    if not ingredient then return "no_ingredient", 0 end
    if not Practice.take(s.stock, ingredient, 1) then return "empty", 0 end
    s.spell = {}
    local result = "cast_ok"
    if not visible or distance*1000 > law.reach_mm then result = "sight" end
    for i, item in ipairs(selected) do
        if item.class ~= law.order[i] or item.value ~= law[item.class] then
            result = "miss_" .. i
            break
        end
    end
    if result == "cast_ok" then
        if s.life.charge < law.watts * law.duration_s then result = "no_charge"
        else
            local energy = law.watts * law.duration_s
            s.life.charge = s.life.charge - energy
            s.pulse = {remaining=law.duration_s, watts=law.watts}
            s.discoveries.cast = true
        end
    end
    local record = {}
    for i, item in ipairs(selected) do record[i] = item.class .. "=" .. item.value end
    Practice.note(s, result, table.concat(record, ","))
    return result, 5
end

function Practice.add_sample(s, material, high)
    local b = s.batch
    if b.stage ~= 0 or #b.order >= 2 then return "flask_full", 0 end
    local source = high and material .. "_fine" or material
    if not Practice.take(s.stock, source, 1) then return "empty", 0 end
    b.order[#b.order+1] = material
    b.mass = b.mass + 0.01
    if high then b.grade = b.grade + 1 end
    return "weighed", 15
end

function Practice.prime(s)
    local b = s.batch
    if b.stage ~= 0 or b.water > 0 then return "flask_full", 0 end
    if not Practice.take(s.stock, "water", 0.2) then return "empty", 0 end
    b.water, b.mass = 0.2, b.mass + 0.2
    return "poured", 12
end

function Practice.collect(s)
    local b = s.batch
    if not s.tools.condenser then return "missing_tool", 0 end
    if not s.connected then return "disconnected", 0 end
    if not s.life.lit then return "no_fire", 0 end
    if b.water == 0 or #b.order ~= 2 or b.stage > 1 then return "not_ready", 0 end
    b.stage = b.stage + 1
    local collected = b.water * (b.stage == 1 and 0.30 or 0.45)
    local r = b.receiver
    b.collected[r] = b.collected[r] + collected
    b.cuts[r] = b.cuts[r] == 0 and b.stage or 3
    b.residue = b.mass - b.collected[1] - b.collected[2] - b.spill
    return b.stage == 1 and "early_cut" or "late_cut", 180
end

function Practice.mix(s, receiver)
    local b = s.batch
    if b.stage ~= 2 or b.collected[receiver] <= 0 then return "empty_receiver", 0 end
    if not Practice.take(s.stock, "binder", 1) then return "empty", 0 end
    b.mixed, b.used_cut, b.stage = b.collected[receiver] + 0.005, b.cuts[receiver], 3
    b.collected[receiver] = 0
    return "mixed", 25
end

function Practice.shake(s)
    if s.batch.stage ~= 3 then return "not_ready", 0 end
    s.batch.turns = s.batch.turns + 1
    return "shaken", 8
end

function Practice.redistil(s)
    local b, law = s.batch, s.world.laws[2]
    if b.stage ~= 3 or not s.life.lit then return "not_ready", 0 end
    local correct = b.order[1] == law.order[1] and b.order[2] == law.order[2] and
        b.grade == 2 and b.used_cut == law.fraction and b.turns == law.turns
    b.yield = b.mixed * (correct and 0.65 or 0.28)
    b.residue = b.residue + b.mixed - b.yield
    b.stage = 4
    if correct then
        s.stock.distillate = s.stock.distillate + 1
        s.discoveries.alchemy = true
    end
    local result = correct and "blue_ring" or "clouded"
    Practice.note(s, result, string.format("%s,%s;%d;%d;%d;%d", b.order[1], b.order[2],
        b.grade, b.used_cut, b.turns, math.floor(b.yield*1000+0.5)))
    return result, 240
end

function Practice.ritual(s)
    local law = s.world.laws[3]
    if not s.tools.anchor then return "need_anchor", 0 end
    for i, glyph in ipairs(law.sockets) do
        if s.circle[i] ~= glyph then return "arc_" .. i, 60 end
    end
    local failure=Circle.check(s,law)
    if not failure and Circle.distance(s)*1000>law.reach_mm then failure="anchor_range" end
    if failure then Practice.note(s,failure);return failure,60 end
    if not Practice.take(s.stock, "chalk", 1) then return "empty", 0 end
    if s.life.charge < law.watts*law.duration_s then return "no_charge", 0 end
    s.discoveries.circle = true
    Practice.note(s, "ritual_ok", table.concat(s.circle, ","))
    return "ritual_ok", law.onset_s
end
