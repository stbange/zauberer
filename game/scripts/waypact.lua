-- SPDX-License-Identifier: MIT
-- A threshold compact can steady a single dangerous road leg within its written limits.
Waypact={tokens={"bell","stone","knot"},x=0,z=-3.66}

function Waypact.extend(world)
    if world.waylaw then return end
    local roll=World.stream(world.seed,307)
    local law={family="footing",target="traveller",targeting="named_road",reach_m=6000,
        onset_s=30,duration_s=10800,watts=2,uses=1,art=roll(2)==1 and "summon" or "ritual",
        order=World.shuffle(Waypact.tokens,roll),facing=roll(4),sign=World.glyphs[roll(#World.glyphs)]}
    assert(not assert(World.index(world.laws))[World.signature(law)],"Duplicate road compact")
    world.laws[#world.laws+1]=law;world.waylaw=#world.laws
end

function Waypact.install(s)
    Waypact.extend(s.world)
    s.waypact=s.waypact or {sockets={"","",""},bearing=1,art="",mark="",name=0,axis=s.world.lead,
        learned=false,answered=false,uses=0}
end

function Waypact.law(s) return s.world.laws[s.world.waylaw] end

function Waypact.at_altar(s)
    return s.stair and math.abs(s.stair.angle-math.pi)<.58
end

local function record(s,kind,axis)
    local note=Practice.note(s,kind,axis)
    note.tag="trial";note.origin="way_altar"
    return note
end

local function release(s,reason)
    local w=s.waypact;local bond=w.bond
    if not bond then return end
    local refund=math.max(0,bond.remaining)
    s.life.charge=s.life.charge+refund
    w.last={axis=bond.axis,reason=reason,taken=bond.initial-refund,refund=refund,art=bond.art,
        metres=bond.metres or 0,spirit=s.world.spirit}
    w.bond=nil;w.answered=false
    local n=record(s,reason,bond.axis)
    n.origin=reason=="way_kept" and "routes" or s.stair and "way_altar" or "way_terms"
    n.joules=w.last.taken;n.refund=refund;n.metres=w.last.metres;n.art=bond.art
end

function Waypact.advance(s,dt)
    local w=s.waypact
    if not w or not w.bond then return end
    local b=w.bond
    local span=math.min(dt,b.remaining/b.watts)
    if b.arrival then span=math.min(span,math.max(0,b.arrival-(s.life.seconds-dt))) end
    b.remaining=math.max(0,b.remaining-span*b.watts)
    if b.arrival and s.life.seconds+.000001>=b.arrival and not s.life.dead then
        w.uses=w.uses+1;release(s,"way_kept")
    elseif b.remaining<.00001 or s.life.dead then release(s,"way_lapsed") end
end

-- Checking an unsafe leg consumes the one intervention only when distance, time and road agree.
function Waypact.protect(s,axis,metres,seconds)
    local w=s.waypact;local b=w and w.bond
    if not b or b.arrival or b.axis~=axis or metres>Waypact.law(s).reach_m or b.remaining+.0001<seconds*b.watts then return false end
    b.arrival=s.life.seconds+seconds;b.metres=metres
    return true
end

local function known(list,item)
    for _,v in ipairs(list) do if v==item then return true end end
    return false
end

local function arranged(s,l)
    local w=s.waypact
    if w.bearing~=l.facing then return false end
    for i=1,3 do if l.order[i]~=w.sockets[i] then return false end end
    return true
end

function Waypact.act(s,id,v)
    if id:sub(1,4)~="way_" then return nil end
    local w,l=s.waypact,Waypact.law(s)
    if id=="way_copy" then
        if not s.outside or s.field.kind~="valley" then return "way_far",0 end
        if w.learned then return "already_copied",0 end
        w.learned=true;local n=record(s,"way_copy",s.world.lead)
        n.origin="waybill";n.tag="claim";n.art=l.art;n.order={unpack(l.order)};n.facing=l.facing;n.sign=l.sign;n.spirit=s.world.spirit
        return "way_copy",45
    end
    if id=="way_release" then
        if w.bond then
            if w.bond.arrival then return "way_travelling",0 end
            release(s,"way_released");return "way_released",3
        end
        w.answered=false;return "way_dismissed",0
    end
    if not Waypact.at_altar(s) then return "way_far",0 end
    if w.bond then return "way_bound",0 end
    if id=="way_set" then
        if type(v)~="table" or not known({1,2,3},v[1]) or not known(Waypact.tokens,v[2]) then return "not_ready",0 end
        for i=1,3 do if w.sockets[i]==v[2] then w.sockets[i]="" end end
        w.sockets[v[1]]=v[2]
    elseif id=="way_face" and known({1,2,3,4},v) then w.bearing=v
    elseif id=="way_art" and known({"summon","ritual"},v) then w.art=v
    elseif id=="way_mark" and known(World.glyphs,v) then w.mark=v
    elseif id=="way_name" and known({1,2,3,4},v) then w.name=v
    elseif id=="way_route" and s.world.sites[v] then w.axis=v;return "way_adjusted",2
    elseif id=="way_call" then
        if w.answered then return l.art=="summon" and "way_heard" or "way_chalked",0 end
        if not w.learned then return "way_unknown",0 end
        if w.art~="summon" and w.art~="ritual" then return "way_choose",0 end
        if w.art=="summon" and (s.works.invited or s.works.contract>0) then return "way_employed",0 end
        local material=w.art=="summon" and "grain" or "chalk"
        if not Practice.take(s.stock,material,1) then return "empty",0 end
        if w.art~=l.art or not arranged(s,l) then return "way_scattered",30 end
        if l.art=="summon" and w.name~=s.world.spirit then return "no_answer",30 end
        if l.art=="ritual" and w.mark~=l.sign then return "way_blank",30 end
        w.answered=true;return l.art=="summon" and "way_heard" or "way_chalked",l.onset_s
    elseif id=="way_sign" then
        if not w.answered then return "way_silent",0 end
        local reserve=l.watts*l.duration_s
        if s.life.charge<reserve then return "no_charge",0 end
        s.life.charge=s.life.charge-reserve
        w.bond={axis=w.axis,art=l.art,initial=reserve,remaining=reserve,watts=l.watts}
        w.answered=false;record(s,"way_signed",w.axis)
        return "way_signed",5
    else return "not_ready",0 end
    w.answered=false
    return "way_adjusted",id=="way_set" and 4 or 2
end

function Waypact.active_spirit(s)
    if not s or s.life.dead then return nil end
    local w,p=s.waypact,s.works
    if w and ((w.answered and w.art=="summon") or (w.bond and w.bond.art=="summon")) then
        return w.answered and "audience" or "guide"
    end
    if p.invited then return "invited" end
    if p.contract>0 then return p.term end
end
