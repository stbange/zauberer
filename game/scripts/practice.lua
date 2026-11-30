-- MIT. All operations apply to the vessels and materials actually on the bench.
Practice = {}
Practice.vessel={x=2.98,y=1.0,z=-.85,radius=.048,height=.11}

-- Headless rules can also be used without a window. Match the default 16:10 lens.
local default_vertical=math.tan(math.rad(32.5))
local default_lens={horizontal=1.6*default_vertical,vertical=default_vertical,near=.08}

local function eye_sees(planes,p,center_y,radius)
    for i=1,#planes,4 do
        if planes[i]*p.x+planes[i+1]*center_y+planes[i+2]*p.z+planes[i+3] < -radius then return false end
    end
    return true
end

function Practice.floor_height(s,x,z)
    if GreatTower.inside(s) then return GreatTower.height(s,x,z) end
    if Overland.active(s) then return Overland.height(s,x,z) end
    if s and s.stair then return Stair.floor(s.stair.angle) end
    if Hell.on_stair(s) then return Hell.floor(s,z) end
    if s and s.field and s.field.kind~="valley" then return RealmArt.ground(x,z) end
    if s and s.outside then return TowerArt.ground(x,z)-Ford.legacy_depth(s) end
    return 0
end

function Practice.target(s,point,blocked)
    local p=point or Practice.vessel
    local view=SpellView or default_lens
    local x=view.x or s.x
    local y=view.y or (1.62+Practice.floor_height(s,s.x,s.z)+FieldMagic.height(s))
    local z=view.z or s.z
    local center_y=p.y+(p.height or 0)*.5
    if GreatTower.inside(s) and not p.held then
        center_y=center_y+GreatTower.base(s.tower.floor)
        if s.tower.flight or (p==Practice.vessel and s.tower.floor~=12 and s.tower.floor~=6) then
            return false,math.sqrt((p.x-x)^2+(center_y-y)^2+(p.z-z)^2),"sight.other_room"
        end
    end
    local dx,dy,dz=p.x-x,center_y-y,p.z-z
    local distance=math.sqrt(dx*dx+dy*dy+dz*dz)
    if view.untracked then return false,distance,"sight.tracking" end
    if not p.held and (s.outside or s.stair) then return false,distance,"sight.other_room" end
    if blocked or (p==Practice.vessel and s.covered) then
        return false,distance,type(blocked)=="string" and blocked or "sight.screened"
    end
    local radius=p.radius or 0
    if view.eyes then
        return eye_sees(view.eyes[1],p,center_y,radius) or eye_sees(view.eyes[2],p,center_y,radius),distance
    end
    local yaw,pitch=math.rad(s.yaw),math.rad(s.pitch or 0)
    local forward=-dx*math.sin(yaw)-dz*math.cos(yaw)
    local right=dx*math.cos(yaw)-dz*math.sin(yaw)
    local depth=forward*math.cos(pitch)+dy*math.sin(pitch)
    local up=dy*math.cos(pitch)-forward*math.sin(pitch)
    local h,v=view.horizontal,view.vertical
    local visible=depth+radius>=view.near and math.abs(right)<=depth*h+radius*math.sqrt(1+h*h)
        and math.abs(up)<=depth*v+radius*math.sqrt(1+v*v)
    return visible,distance
end

function Practice.new_batch()
    return {mass=0, water=0, order={}, grade=0, stage=0, receiver=1, collected={0,0},
        cuts={0,0}, late_kg={0,0}, residue=0, spill=0, mixed=0, turns=0}
end

function Practice.take(stock, key, amount)
    if (stock[key] or 0) < amount then return false end
    stock[key] = stock[key] - amount
    return true
end

function Practice.note(s, kind, value)
    local note = {kind=kind, value=value or "", seconds=math.floor(s.life.seconds)}
    s.notes[#s.notes+1] = note
    return note
end

function Practice.cast(s,visible,distance,law,on_success,supply,origin)
    law=law or s.world.laws[1]
    local selected,discovery=s.spell,law.discovery or "cast"
    local success=law.success or "cast_ok"
    local repeated=s.discoveries[discovery]
    if #selected ~= #law.order then return "incomplete", 0 end
    if not on_success and s.pulse then return "busy",0 end
    local ingredient
    for _, item in ipairs(selected) do
        if item.class == "ingredient" then ingredient = item.value end
    end
    if not ingredient then return "no_ingredient", 0 end
    if not Lab.material(s,ingredient) then return "empty",0 end
    s.spell = {}
    local result = success
    if not visible or distance*1000 > law.reach_mm then result = "sight" end
    for i, item in ipairs(selected) do
        if item.class ~= law.order[i] or item.value ~= law[item.class] then
            result = "miss_" .. i
            break
        end
    end
    local pulse
    if result==success then
        local draw=law.draw_watts or law.watts
        local energy=law.energy_j or draw*law.duration_s
        if not Practice.take(supply or s.life,"charge",energy) then result="no_charge"
        else
            if on_success then
                if on_success(s,law)~=false then s.discoveries[discovery]=true end
            else
                local sample=s.priority and s.priority.sample
                local tile_draw=(not supply or supply==s.life) and draw or 0
                pulse={remaining=law.duration_s,watts=law.watts,draw=tile_draw,serial=sample and sample.serial,
                    discovery=discovery,initial=Life.temperature(s.kettle),grams=1000*s.kettle.mass,
                    duration=law.duration_s}
                s.pulse=pulse
            end
        end
    end
    local record = {}
    for i, item in ipairs(selected) do record[i] = item.class .. "=" .. item.value end
    local order=table.concat(record,",")
    local note
    if pulse then
        note={kind=result,value=order}
        pulse.note=note
    else
        note=Practice.note(s,result,order)
    end
    note.tag=result==success and repeated and "confirmation" or "trial"
    note.origin=origin or law.origin or "bench"
    return result, 5
end

function Practice.advance_heat(s,dt)
    local pulse=s.pulse
    if not pulse then return end
    local elapsed=math.min(dt,pulse.remaining)
    Life.heat(s.kettle,elapsed*pulse.watts)
    pulse.remaining=pulse.remaining-elapsed
    if pulse.remaining>1e-8 and not s.life.dead then return end
    s.pulse=nil
    if s.life.dead then
        s.life.charge=s.life.charge+pulse.remaining*(pulse.draw or pulse.watts)
        return
    end
    if pulse.note then
        local note=pulse.note
        note.seconds=math.floor(s.life.seconds)
        note.grams,note.initial,note.final=pulse.grams,pulse.initial,Life.temperature(s.kettle)
        note.delivered=pulse.duration*pulse.watts
        s.notes[#s.notes+1]=note
        s.discoveries[pulse.discovery]=true
    end
    Priority.observe(s,pulse)
end

function Practice.add_sample(s, material, high)
    local b = s.batch
    if b.stage ~= 0 or #b.order >= 2 then return "flask_full", 0 end
    local source = high and material .. "_fine" or material
    local origin=Lab.material(s,source)
    if not origin then return "empty",0 end
    b.lots[#b.lots+1]={material=material,grade=high and "fine" or "common",origin=origin,grams=10}
    b.order[#b.order+1] = material
    b.mass = b.mass + 0.01
    if high then b.grade = b.grade + 1 end
    return "weighed", 15
end

function Practice.prime(s)
    local b = s.batch
    if b.stage ~= 0 or b.water > 0 then return "flask_full", 0 end
    if not Practice.take(s.stock, "water", 0.2) then return "empty", 0 end
    return Practice.charge_flask(s,.2)
end

function Practice.charge_flask(s,kg)
    local b=s.batch
    local lost=0
    if s.life.injury>0 and not s.lab.clamped then
        lost=kg*(s.life.wound=="scald" and .10 or .05)
        if Life.supported(s.life) then lost=lost/2 end
    end
    local retained=kg-lost
    b.temp=(b.mass*1500*b.temp+retained*4180*4)/(b.mass*1500+retained*4180)
    b.water,b.mass=retained,b.mass+retained
    if lost>0 then
        b.spill=b.spill+lost;b.hand_spill=lost
        local note=Practice.note(s,"unsteady_pour",s.life.wound or "strain")
        note.lost_g=lost*1000;note.retained_g=retained*1000
        return "unsteady_pour",18
    end
    return "poured",12
end

function Practice.collect(s,limit_s)
    local b = s.batch
    if not s.tools.condenser then return "missing_tool", 0 end
    if not s.connected then return "disconnected", 0 end
    if not Lab.fire(s).lit then return "no_fire", 0 end
    if b.water == 0 or #b.order ~= 2 or b.stage > 1 then return "not_ready", 0 end
    local cut=b.stage+1
    local target=b.water*Lab.cut_end[cut]
    local vapour,caught,temp,seconds,leak=Lab.transfer(s,b.mass-b.vapour,target-b.vapour,b.temp,limit_s)
    b.temp=temp;b.vapour=b.vapour+vapour
    local r=b.receiver
    Proof.collect(b,cut,r,vapour,caught)
    b.collected[r]=b.collected[r]+caught
    if cut==2 and b.late_kg[r] then b.late_kg[r]=b.late_kg[r]+caught end
    if caught>0 and b.cuts[r]~=cut then b.cuts[r]=b.cuts[r]==0 and cut or 3 end
    b.spill=b.spill+vapour-caught
    b.residue=math.max(0,b.mass-b.vapour)
    if b.vapour+1e-8<target then return Lab.fire(s).fuel>1e-8 and "heating" or "heat_lost",seconds end
    b.stage=cut
    if leak>0 then return "tower_joint_leak",seconds end
    if caught+1e-8<vapour then return "warm_jacket",seconds end
    return cut==1 and "early_cut" or "late_cut",seconds
end

function Practice.mix(s, receiver)
    local b = s.batch
    if b.stage ~= 2 or b.collected[receiver] <= 0 then return "empty_receiver", 0 end
    if not Practice.take(s.stock, "binder", 1) then return "empty", 0 end
    b.mixed, b.used_cut, b.stage = b.collected[receiver] + 0.005, b.cuts[receiver], 3
    b.second_temp=Life.temperature(s.lab.coolant)
    Lab.draw(b,receiver,b.collected[receiver],"fixed")
    return "mixed", 25
end

function Practice.shake(s)
    if s.batch.stage ~= 3 or s.batch.target_yield then return "not_ready", 0 end
    s.batch.turns = s.batch.turns + 1
    return "shaken", 8
end

function Practice.redistil(s,limit_s)
    local b, law = s.batch, s.world.laws[2]
    if b.stage ~= 3 or not Lab.fire(s).lit then return "not_ready", 0 end
    if not s.tools.condenser then return "missing_tool",0 end
    if not s.connected then return "disconnected",0 end
    local correct = b.order[1] == law.order[1] and b.order[2] == law.order[2] and
        b.grade == 2 and b.used_cut == law.fraction and b.turns == law.turns
    local target=b.mixed*(correct and .65 or .28)
    -- The first heat commits the mixture and its agitation history to this pass.
    if not b.target_yield then b.target_yield=target;b.final_quality=correct end
    local vapour,caught,temp,seconds=Lab.transfer(s,b.mixed-b.second_vapour,
        b.target_yield-b.second_vapour,b.second_temp or 12,limit_s)
    b.second_temp=temp;b.second_vapour=b.second_vapour+vapour;b.second_received=b.second_received+caught
    b.spill=b.spill+vapour-caught
    if b.second_vapour+1e-8<b.target_yield then return Lab.fire(s).fuel>1e-8 and "heating" or "heat_lost",seconds end
    b.yield=b.second_received;b.residue=b.residue+b.mixed-b.second_vapour;b.stage=4
    correct=b.final_quality and b.yield>=b.target_yield*.9
    local repeated=s.discoveries.alchemy
    if correct then
        s.stock.distillate = s.stock.distillate + 1
        s.discoveries.alchemy = true
    end
    local result = correct and "blue_ring" or "clouded"
    local note=Practice.note(s,result,string.format("%s,%s;%d;%d;%d;%d",b.order[1],b.order[2],
        b.grade,b.used_cut,b.turns,math.floor(b.yield*1000+.5)))
    note.tag=correct and repeated and "confirmation" or "trial";note.origin="alchemy"
    note.heat_kj=math.floor(b.energy/1000+.5);note.waste_g=math.floor(b.spill*1000+.5);note.origins={}
    for i,lot in ipairs(b.lots) do note.origins[i]=lot.origin end
    s.experiments=s.experiments or {}
    if #s.experiments==2 then table.remove(s.experiments,1) end
    s.experiments[#s.experiments+1]=note
    return result,seconds
end

function Practice.inspect_circle(s)
    local law=s.world.laws[3]
    if not s.tools.anchor then return "need_anchor",0 end
    local failure,steps=Circle.check(s,law,s.circle)
    if not failure and Circle.distance(s)*1000>law.reach_mm then failure="anchor_range" end
    return failure,steps
end

function Practice.ritual(s)
    local law=s.world.laws[3]
    local failure,steps=Practice.inspect_circle(s)
    if failure then
        if failure=="need_anchor" then return failure,0 end
        -- The anchor's one-watt test current runs for one minute.
        if not Practice.take(s.life,"charge",60) then return "no_charge",0 end
        Circle.record(s,failure,steps,60);return failure,60
    end
    if (s.stock.chalk or 0)<1 then return "empty",0 end
    if s.life.charge < law.watts*law.duration_s then return "no_charge", 0 end
    s.stock.chalk=s.stock.chalk-1
    s.slate.vigil=true
    return "ritual_ok", law.onset_s
end
