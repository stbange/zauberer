-- MIT. Checkpoints contain values only. A separate campaign death record always wins.
Campaign = {}

local function newest(store)
    local a, b = Codec.load(store.read("living_a")), Codec.load(store.read("living_b"))
    if type(a) ~= "table" or type(a.rev) ~= "number" or not a.world then a = nil end
    if type(b) ~= "table" or type(b.rev) ~= "number" or not b.world then b = nil end
    if b and (not a or b.rev > a.rev) then return b end
    return a
end

function Campaign.resume(store)
    local s = newest(store)
    if s and store.read("ended_" .. s.id) then s.life.dead = true end
    return s
end

function Campaign.birth(seed, vow, price, store)
    local previous = newest(store)
    local rev = previous and previous.rev or 0
    local s = {version=1, id=tostring(seed) .. "_" .. (rev+1), rev=rev,
        world=World.generate(seed, vow, price), life=Life.start(),
        stock={wood=4, tinder=3, water=0.75, grain=3, frostsalt=3, emberseed=3,
            frostsalt_fine=2, emberseed_fine=2, binder=2, chalk=3, distillate=0},
        tools={condenser=false, anchor=false}, notes={}, discoveries={}, spell={},
        circle={"","",""}, facing=1, batch=Practice.new_batch(),
        outside=false, x=0.15, z=2.0, yaw=0, pitch=-4, trip=0, covered=false,
        kettle=Life.water(0.25, 20), rival_claim=false, loans=0}
    s.life.charge = 4320000 + 6000
    return s
end

function Campaign.persist(s, store)
    local last = newest(store)
    if last and last.rev > s.rev then return false, "stale" end
    local death_key = "ended_" .. s.id
    if s.life.dead then
        if not store.write(death_key, "ended") then return false, "save_error" end
    elseif store.read(death_key) then return false, "ended" end
    local rev = s.rev
    s.rev = rev + 1
    local bytes = Codec.save(s)
    local slot = s.rev % 2 == 0 and "living_b" or "living_a"
    if not store.write(slot, bytes) or store.read(slot) ~= bytes then
        s.rev = rev
        return false, "save_error"
    end
    return true
end

function Campaign.spend(s, seconds)
    if s.pulse then
        local dt = math.min(seconds, s.pulse.remaining)
        Life.heat(s.kettle, dt * s.pulse.watts)
        s.pulse.remaining = s.pulse.remaining - dt
        if s.pulse.remaining <= 0 then s.pulse = nil end
    end
    Life.spend(s.life, seconds, s.outside)
    if s.life.rival_seconds >= 10800 and not s.rival_claim then
        s.rival_claim = true
        Practice.note(s, "rival_claim")
    end
end

function Campaign.act(s, action, value)
    if s.life.dead then return "ended", 0 end
    local b, stock, msg, seconds = s.life, s.stock, "not_ready", 0
    if action == "wood" then
        if Practice.take(stock, "wood", 1) then b.fuel=b.fuel+0.6; msg,seconds="wood_added",20 else msg="empty" end
    elseif action == "light" then
        if b.lit then msg="already_lit"
        elseif b.fuel <= 0 then msg="need_wood"
        elseif not b.draft then msg="need_draft"
        elseif Practice.take(stock, "tinder", 1) then b.lit=true; msg,seconds="new_flame",25 else msg="empty" end
    elseif action == "draft" then
        b.draft=not b.draft; msg,seconds=b.draft and "draft_open" or "draft_shut",4
    elseif action == "water" then
        if Practice.take(stock,"water",0.25) then
            b.pot.mass=b.pot.mass+0.25; b.pot.energy=b.pot.energy+Life.water(0.25,4).energy
            msg,seconds="poured",12
        else msg="empty" end
    elseif action == "snow" then
        if b.pot.mass < 1 then b.pot.mass=b.pot.mass+0.25; msg,seconds="snow_added",35 end
    elseif action == "grain" then
        if not b.oats and Practice.take(stock,"grain",1) then b.oats=true; msg,seconds="grain_added",15 end
    elseif action == "eat" then
        if b.cooked and b.pot.mass >= 0.12 then
            local fraction = (b.pot.mass-0.12)/b.pot.mass
            b.pot.mass=b.pot.mass-0.12; b.pot.energy=b.pot.energy*fraction
            b.oats=false; b.cooked=false; b.cooking=0; b.meal=true
            b.nutrition=math.min(1,b.nutrition+0.25); msg,seconds="eaten",180
        end
    elseif action == "drink" then
        if Practice.take(stock,"water",0.2) then b.hydration=math.min(1,b.hydration+0.22); msg,seconds="drunk",30
        else msg="empty" end
    elseif action == "wait" or action == "sleep" then
        seconds=action == "sleep" and 28800 or 300; msg=action=="sleep" and "slept" or "waited"
    elseif action == "cast" then msg,seconds=Practice.cast(s,not s.covered,1.0)
    elseif action == "cover" then s.covered=not s.covered; msg,seconds=s.covered and "covered" or "uncovered",3
    elseif action == "prime" then msg,seconds=Practice.prime(s)
    elseif action == "connect" then
        if s.tools.condenser then
            s.connected=not s.connected; msg,seconds=s.connected and "connected" or "disconnected",12
        else msg="missing_tool" end
    elseif action == "sample" then msg,seconds=Practice.add_sample(s,value.material,value.high)
    elseif action == "collect" then msg,seconds=Practice.collect(s)
    elseif action == "swap" then s.batch.receiver=3-s.batch.receiver; msg,seconds="swapped",4
    elseif action == "mix" then msg,seconds=Practice.mix(s,value)
    elseif action == "shake" then msg,seconds=Practice.shake(s)
    elseif action == "redistil" then msg,seconds=Practice.redistil(s)
    elseif action == "clean" then s.batch=Practice.new_batch(); msg,seconds="cleaned",45
    elseif action == "ritual" then msg,seconds=Practice.ritual(s)
    elseif action == "borrow" then
        if not s.tools.condenser then s.tools.condenser=true; s.loans=s.loans+1; msg,seconds="borrowed",s.rival_claim and 2700 or 600 end
    elseif action == "trade" then
        if (s.last_trade or 0)<s.trip then
            s.last_trade=s.trip; stock.wood=stock.wood+2; stock.water=stock.water+0.75
            stock.grain=stock.grain+1; stock.tinder=stock.tinder+1
            msg,seconds="traded",1800
        else msg="locked" end
    elseif action == "gather" then
        if s.trip > (s.last_harvest or 0) then
            stock.emberseed_fine=stock.emberseed_fine+1; stock.frostsalt_fine=stock.frostsalt_fine+1
            stock.binder=stock.binder+1; s.last_harvest=s.trip; msg,seconds="gathered",900
        end
    elseif action == "charge" then
        if Practice.take(stock,"wood",1) then b.charge=b.charge+810000; msg,seconds="charged",180 end
    elseif action == "use_distillate" then
        if Practice.take(stock,"distillate",1) then
            local law=s.world.laws[2]; local q=math.min(b.charge, law.watts*law.duration_s)
            b.charge=b.charge-q; Life.heat(s.kettle,q); s.tools.anchor=true; msg,seconds="anchor_made",law.duration_s
        end
    elseif action == "injure" then
        b.injury=172800; msg,seconds="wrist",60
    end
    Campaign.spend(s,seconds)
    if msg == "ritual_ok" then b.ritual_seconds=s.world.laws[3].duration_s end
    return msg,seconds
end
