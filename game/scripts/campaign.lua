-- MIT. Checkpoints contain values only. A separate campaign death record always wins.
Campaign = {}

-- Cache the revision of each *exact byte string*. Re-read the slots on every
-- commit so another writer or a torn sector is still observed immediately.
local heads={}
local function newest(store,restore)
    local candidates,seen={},{}
    for _,slot in ipairs({"living_a","living_b","living_recovery"}) do
        local bytes=store.read(slot)
        local head=heads[slot]
        if not head or head.bytes~=bytes then
            head={slot=slot,bytes=bytes,rank=Codec.rank(bytes)};heads[slot]=head
        end
        if head.rank>=0 and not seen[bytes] then
            candidates[#candidates+1]=head;seen[bytes]=true
        end
    end
    table.sort(candidates,function(a,b)return a.rank>b.rank end)
    local best,selected
    for _,head in ipairs(candidates) do
        if not best or head.rank>best.rank then
            local state
            if not head.seed then
                state=Codec.load(head.bytes);head.rank=-1
                if type(state)=="table" and type(state.rev)=="number" and type(state.id)=="string" and
                    type(state.world)=="table" and type(state.world.seed)=="number" and
                    type(state.life)=="table" and type(state.stock)=="table" then
                    head.rank,head.seed=state.rev,state.world.seed
                end
            end
            if head.rank>=0 and (not best or head.rank>best.rank) then best,selected=head,state end
        end
    end
    if restore and best and not selected then selected=Codec.load(best.bytes) end
    return best,selected
end

local function install(s,morning)
    Parish.install(s.world)
    Overland.connect_gate_road(s.world)
    Workshop.install(s);Atlas.install(s);Circle.install(s);Lab.install(s);Archive.install(s)
    Packs.install(s);Priority.install(s);Scriptorium.install(s);Waypact.install(s);Inkbench.install(s)
    GreatTower.install(s)
    TowerHouse.install(s,morning)
    Civilization.install(s)
end

function Campaign.resume(store)
    local head,s=newest(store,true)
    if s and store.read("ended_" .. s.id) then s.life.dead = true end
    if s and not s.life.dead then
        local old_road=s.world.landscape and not s.world.landscape.gate_road
        install(s)
        -- Earlier survey journeys retain their departure pose and spent time.
        if old_road and s.pending then
            if s.pending.message=="tower_travel" then
                s.pending,s.tower.route=nil,nil
            elseif s.pending.message=="land_travel" then
                s.pending,s.land_journey=nil,nil
            end
        end
        Overland.restore_walkable_room(s)
        Atlas.restore_routes(s)
        TowerRooms.restore(s)
    end
    return s,head and head.slot
end

function Campaign.birth(seed, vow, price, store, tower_version, morning, chosen_seed)
    local previous = newest(store)
    local rev = previous and previous.rank or 0
    if previous and not chosen_seed then
        seed=World.stream(seed,previous.rank+previous.seed)(1000000000)
        if seed==previous.seed then seed=seed%1000000000+1 end
    end
    local s = {version=1, id=tostring(seed) .. "_" .. (rev+1), rev=rev,
        world=World.generate(seed, vow, price,tower_version), life=Life.start(),
        stock=Archive.stores(),
        tools={condenser=false, anchor=false}, notes={}, discoveries={}, spell={},
        circle={"","",""}, facing=1, batch=Practice.new_batch(),
        outside=false, x=0.15, z=2.0, yaw=0, pitch=-4, trip=0, covered=false,
        kettle=Life.water(0.25, 20), rival_claim=false, loans=0}
    s.life.charge = 4320000 + 6000
    install(s,morning)
    return s
end

function Campaign.persist(s, store)
    local last = newest(store)
    if last and last.rank > s.rev then return false, "stale" end
    local death_key = "ended_" .. s.id
    if s.life.dead then
        if not store.write(death_key, "ended") then return false, "save_error" end
    elseif store.read(death_key) then return false, "ended" end
    if not Notebook.bind(s,store) then return false,"save_error" end
    local rev = s.rev
    s.rev = rev + 1
    local bytes = Codec.checkpoint(s)
    local slot = s.rev % 2 == 0 and "living_b" or "living_a"
    if not store.write(slot, bytes) or store.read(slot) ~= bytes then
        s.rev = rev
        return false, "save_error"
    end
    heads[slot]={slot=slot,bytes=bytes,rank=s.rev,seed=s.world.seed}
    return true
end

function Campaign.spend(s, seconds, outside)
    if outside==nil then outside=s.outside end
    local shelter,day
    if Overland.active(s) then
        if s.land.room then outside=false;shelter=Overland.room_air(s) end
        s.life.field_temperature=outside and Overland.temperature(s) or nil
        if outside then day=Overland.water_day(s) end
    end
    Life.spend(s.life,seconds,outside,function()
        local magic=FieldMagic.before(s)
        local event=Workshop.before(s)
        if shelter then s.life.stair_air=shelter end
        local house=TowerHouse.before(s)
        local civil=Civilization.before(s)
        if house then event=math.min(event or house,house) end
        if civil then event=math.min(event or civil,civil) end
        if magic then event=math.min(event or magic,magic) end
        return s.pulse and math.min(s.pulse.remaining,event or 60) or event
    end,function(dt)
        Practice.advance_heat(s,dt)
        Workshop.elapse(s,dt);Atlas.advance(s,dt);Packs.elapse(s,dt)
        Scriptorium.advance(s);Waypact.advance(s,dt);Inkbench.advance(s,dt)
        if dt>0 then TowerHouse.advance(s,dt);Civilization.advance(s) end
    end)
    if day then Ford.rising(s,day) end
    Observatory.settle(s)
    Civilization.advance(s)
    if s.life.rival_seconds >= 10800 and not s.rival_claim then
        s.rival_claim = true
        Practice.note(s, "rival_claim")
    end
end

local function finish(s,message)
    if message=="parish_travel" then Parish.finish(s) end
    if message=="tower_travel" then GreatTower.finish(s) end
    if message=="land_travel" then Overland.finish(s) end
    if message=="vow_kept" and not s.life.dead then Civilization.fulfil(s) end
    if message=="slept" then Workshop.end_night(s) end
    if message=="ritual_ok" then
        -- Older pending saves already credited the discovery when the vigil began.
        if s.slate.vigil and not s.life.dead then
            Circle.record(s,message,6)
            s.discoveries.circle=true
        end
        s.slate.vigil=nil
        if not s.life.dead then
            local law=s.world.laws[3];s.life.ritual_seconds=law.duration_s;s.life.ritual_watts=law.watts
        end
    end
end

function Campaign.continue(s,limit)
    local p=s.pending
    if not p then return end
    local seconds=math.min(p.remaining,limit)
    Parish.spend(s,seconds,Campaign.spend);p.remaining=p.remaining-seconds
    if p.remaining<=0 or s.life.dead then finish(s,p.message);s.pending=nil end
end

function Campaign.act(s, action, value, limit)
    if s.life.dead then return "ended", 0 end
    if s.pending then return "busy",0 end
    if s.outside and s.field.kind=="valley" and (action=="borrow" or action=="trade" or action=="woodlot") then
        local p=FieldMagic.state(s)
        local keeper=p and p.people.keeper
        if keeper and keeper.health==0 then return "field_keeper_injured",0 end
    end
    local b, stock, msg, seconds = s.life, s.stock, "not_ready", 0
    if action=="wood" or action=="light" or action=="draft" then
        msg,seconds=Life.fire(b,stock,action)
    elseif action == "water" then
        if Practice.take(stock,"water",0.25) then
            b.pot.mass=b.pot.mass+0.25; b.pot.energy=b.pot.energy+Life.water(0.25,4).energy
            msg,seconds="poured",12
        else msg="empty" end
    elseif action == "snow" then
        if b.pot.mass < 1 then Life.add_snow(b.pot,.25,b.outdoor);msg,seconds="snow_added",35 end
    elseif action == "grain" then
        if not b.oats and Practice.take(stock,"grain",1) then b.oats=true; msg,seconds="grain_added",15 end
    elseif action == "eat" then
        if b.cooked and b.pot.mass >= 0.12 then
            Life.serve(b); msg,seconds="eaten",180
        end
    elseif action == "drink" then
        if Practice.take(stock,"water",0.2) then Life.drink(b,.2); msg,seconds="drunk",30
        else msg="empty" end
    elseif action=="drink_pot" and not s.outside and not s.stair then
        msg,seconds=Life.drink_pot(b)
    elseif action=="parish_travel" then
        msg,seconds=Parish.begin(s,value)
    elseif action=="operate_gate" then
        msg,seconds=Overland.operate_gate(s)
    elseif action=="operate_hall" then
        msg,seconds=Overland.hall_door(s)
    elseif action=="land_walk" and GreatTower.inside(s) and s.tower.floor==GreatTower.foot and not s.tower.flight then
        msg,seconds=Overland.enter(s)
    elseif action=="land_enter" and Overland.active(s) then
        msg,seconds=Overland.cross_gate(s)
    elseif action=="land_travel" and Overland.active(s) then
        msg,seconds=Overland.journey(s,value)
    elseif action=="land_parcel" and Overland.active(s) then
        msg,seconds=Overland.parcel(s,value)
    elseif action=="land_hall" and Overland.active(s) then
        msg,seconds=Overland.room(s,value~=false,value)
    elseif action=="land_ward" and Overland.active(s) then
        msg,seconds=Wards.room(s,value)
    elseif action=="wait" or action=="sleep" or action=="dusk" or action=="sunrise" then
        local sleeping=action=="sleep" or action=="sunrise"
        if sleeping then Workshop.begin_night(s) end
        seconds=sleeping and 28800 or 300
        if action=="dusk" or action=="sunrise" then
            local sun=Sky.read(s.world,b.seconds)
            local at=action=="dusk" and sun.sunset+.05 or sun.sunrise+.05
            seconds=math.max(1,math.floor(((at-sun.hour)%24)*3600))
        end
        msg=sleeping and "slept" or "waited"
    elseif action == "cast" then
        local visible,distance=Practice.target(s)
        msg,seconds=Practice.cast(s,visible,distance)
    elseif action == "cover" then s.covered=not s.covered; msg,seconds=s.covered and "covered" or "uncovered",3
    elseif action == "prime" then msg,seconds=Practice.prime(s)
    elseif action == "clamp" then
        s.lab.clamped=not s.lab.clamped;msg,seconds=s.lab.clamped and "clamp_fitted" or "clamp_free",35
    elseif action == "connect" then
        if s.tools.condenser then
            s.connected=not s.connected;s.carrying_condenser=false;msg,seconds=s.connected and "connected" or "disconnected",12
        else msg="missing_tool" end
    elseif action == "sample" then msg,seconds=Practice.add_sample(s,value.material,value.high)
    elseif action == "collect" then msg,seconds=Practice.collect(s)
    elseif action == "swap" then s.batch.receiver=3-s.batch.receiver; msg,seconds="swapped",4
    elseif action == "mix" then msg,seconds=Practice.mix(s,value)
    elseif action == "shake" then msg,seconds=Practice.shake(s)
    elseif action == "redistil" then msg,seconds=Practice.redistil(s)
    elseif action == "clean" then s.batch=Practice.new_batch();Lab.install(s);msg,seconds="cleaned",45
    elseif action == "handle" then msg,seconds=Handling.perform(s,value)
    elseif action:sub(1,6) == "proof_" then msg,seconds=Proof.act(s,action,value)
    elseif action == "lamp" then msg,seconds=Lab.flame(s)
    elseif action == "lab_joint" then msg,seconds=Lab.joint(s,value)
    elseif action == "ice_jacket" then msg,seconds=Lab.ice(s)
    elseif action == "decant" then msg,seconds=Lab.waste(s)
    elseif action == "quote" then
        if value=="register" and Archive.owner(s) then msg="loan_trail" else msg,seconds=Notebook.copy(s,value) end
    elseif action == "rubbing" or action=="clerk_copy" then msg,seconds=Archive.recover(s,value,action=="clerk_copy")
    elseif action == "copy_chart" then msg,seconds=Archive.chart(s,value.source,value.axis)
    elseif action == "heat_measure" then
        if s.batch.stage==3 then msg,seconds=Practice.redistil(s,30) else msg,seconds=Practice.collect(s,30) end
    elseif action == "ritual" then msg,seconds=Practice.ritual(s)
    elseif action == "place_glyph" then
        s.circle[value.socket]=value.glyph;s.slate.impression=false;msg,seconds="scribed",15
    elseif action:sub(1,6)=="slate_" then msg,seconds=Circle.edit(s,action,value)
    elseif action == "borrow" then
        if (value or "keeper")~=s.world.archive.condenser then msg="tool_elsewhere"
        elseif not s.tools.condenser and Atlas.load(s)+.62>Atlas.capacity(s) then msg="pack_full"
        elseif not s.tools.condenser then
            s.tools.condenser=true;s.carrying_condenser=true;s.loans=s.loans+1
            s.loan_record={owner=s.world.witness,condition="sound",year=s.world.year,issued=math.floor(s.life.seconds)}
            msg,seconds="borrowed",s.rival_claim and 2700 or 600
        end
    elseif action=="pack_condenser" then
        if not s.tools.condenser then msg="missing_tool"
        elseif s.connected or (s.batch.stage>0 and s.batch.stage<4) then msg="still_occupied"
        elseif not s.carrying_condenser and Atlas.load(s)+.62>Atlas.capacity(s) then msg="pack_full"
        else s.carrying_condenser=not s.carrying_condenser;msg,seconds="glass_moved",30 end
    elseif action == "return_loan" then
        if s.tools.condenser and s.batch.stage>0 and s.batch.stage<4 then msg="still_occupied"
        elseif s.tools.condenser and not s.carrying_condenser then msg="need_glass"
        elseif s.tools.condenser then
            s.tools.condenser=false;s.connected=false;s.carrying_condenser=false
            if s.loan_record then s.loan_record.condition="returned" end
            Practice.note(s,"tool_returned");msg,seconds="tool_returned",90
        end
    elseif action == "trade" then
        if (s.last_trade or 0)<s.trip then
            s.last_trade=s.trip; stock.wood=stock.wood+2; stock.water=stock.water+0.75
            stock.grain=stock.grain+1; stock.tinder=stock.tinder+1
            msg,seconds="traded",1800
        else msg="locked" end
    elseif action == "gather" then
        if s.trip > (s.last_harvest or 0) then
            Lab.receive(s,"emberseed_fine",1,"bank");Lab.receive(s,"frostsalt_fine",1,"bank")
            stock.binder=stock.binder+1; s.last_harvest=s.trip; msg,seconds="gathered",900
            Herbs.store(s,"emberseed","fine","bank",1)
        end
    elseif action == "charge" then
        if Practice.take(stock,"wood",1) then b.charge=b.charge+810000; msg,seconds="charged",180 end
    elseif action == "use_distillate" then
        if Practice.take(stock,"distillate",1) then
            local law=s.world.laws[2]; local q=math.min(b.charge, law.watts*law.duration_s)
            b.charge=b.charge-q; Life.heat(s.kettle,q); s.tools.anchor=true; msg,seconds="anchor_made",law.duration_s
        end
    elseif action == "injure" then
        if FieldMagic.protect(s,"scald") then msg,seconds="field_ward_used",60
        else Life.injure(b,"scald",172800); msg,seconds="wrist",60 end
    else
        msg,seconds=TowerHouse.act(s,action,value)
        if not msg then msg,seconds=Civilization.act(s,action,value) end
        if not msg then msg,seconds=Inkbench.act(s,action,value) end
        if not msg then msg,seconds=Waypact.act(s,action,value) end
        if not msg then msg,seconds=Stair.act(s,action,value) end
        if not msg then msg,seconds=Observatory.act(s,action,value) end
        if not msg then msg,seconds=Scriptorium.act(s,action,value) end
        if not msg then msg,seconds=Lunar.act(s,action,value) end
        if not msg then msg,seconds=Priority.act(s,action,value) end
        if not msg then msg,seconds=Packs.act(s,action,value) end
        if not msg then msg,seconds=Atlas.act(s,action,value) end
        if not msg then msg,seconds=Workshop.act(s,action,value) end
    end
    if limit and seconds>limit then
        s.pending={remaining=seconds,total=seconds,message=msg}
        Campaign.continue(s,limit)
    else Parish.spend(s,seconds,Campaign.spend);finish(s,msg) end
    return msg,seconds
end
