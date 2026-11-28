-- MIT. The copying house, its lender and the portable monochord have one shared inventory.
Scriptorium={}
Scriptorium.lengths={240,320,400,480}
Scriptorium.levers={1,2,3}
Scriptorium.mass=.62
local gravity,weight,density=9.80665,.200,.00025
local bell_reach_m=4000
function Scriptorium.pitch(mm,lever) return math.sqrt(weight*gravity*lever/density)/(2*mm/1000) end

function Scriptorium.site(scenery)
    local draw=World.stream(scenery,217)
    local side=draw(2)==1 and -1 or 1
    return {x=side*(19.5+draw(10)*.48),z=-63.6-draw(6)*.23}
end

function Scriptorium.extend(w)
    if not w.copyhouse then w.copyhouse=Scriptorium.site(w.scenery) end
    if w.chord_law then
        local law=w.laws[w.chord_law]
        if law.reach_m==90 and not law.reach_mm then
            law.reach_m=bell_reach_m
            assert(World.index(w.laws),"Duplicate copying-house bell")
        end
        return
    end
    local draw=World.stream(w.seed,221)
    local reference={length=Scriptorium.lengths[draw(4)],lever=draw(3)}
    local law={family="resonance",target="copyhouse_bell",targeting="linkage",reach_m=bell_reach_m,onset_s=3,duration_s=4,watts=.12,
        frequency_hz=math.floor(Scriptorium.pitch(reference.length,reference.lever)*1000+.5)/1000,reference=reference,
        art=draw(2)==1 and "rune" or "enchant",sign=World.glyphs[draw(3)],bearing=draw(4),
        word=World.words[draw(3)],focus=World.patterns[draw(3)]}
    assert(not assert(World.index(w.laws))[World.signature(law)],"Duplicate copying-house bell")
    w.laws[#w.laws+1]=law;w.chord_law=#w.laws
end

function Scriptorium.install(s)
    Scriptorium.extend(s.world)
    if not s.scriptorium then
        s.scriptorium={where="desk",deposit=0,length=400,lever=1,art="rune",first="",second="",rings=0,replies=0}
    end
end

local itinerary_interval=10800
local function itinerary(s,when)
    local r=s.opponents[1]
    local intervals=((when or s.life.seconds)-r.next)/itinerary_interval
    local phase=(r.phase+1+math.floor(intervals))%4
    return phase,r,(intervals%1)*itinerary_interval
end

function Scriptorium.resident(s,when)
    local phase,r=itinerary(s,when)
    return phase<2,r
end

-- The copyist follows the lane around the outer wall during the departure.
function Scriptorium.departure(s)
    local phase,_,elapsed=itinerary(s)
    if phase~=2 or elapsed>=35 then return end
    local house=s.world.copyhouse
    local side=house.x<0 and -1 or 1
    local waypoints={{1.03,-1.03},{.87,-.10},{.60,.91},{0,2.40},
        {0,4.45},{side*4.2,4.45},{side*5.3,-2.40},{side*8,-69.8-house.z}}
    local distance=elapsed*1.10
    local remaining=distance
    for i=2,#waypoints do
        local a,b=waypoints[i-1],waypoints[i]
        local dx,dz=b[1]-a[1],b[2]-a[2]
        local length=math.sqrt(dx*dx+dz*dz)
        if remaining<length then
            local along=remaining/length
            return house.x+a[1]+dx*along,house.z+a[2]+dz*along,math.deg(math.atan2(dx,dz)),distance
        end
        remaining=remaining-length
    end
end

function Scriptorium.original(s)
    local home,r=Scriptorium.resident(s)
    return home and s.manuscript.owner==r.id
end

Scriptorium.bench={x=0,y=.72,z=-3.57}
function Scriptorium.bell_distance(world)
    local b,house=Scriptorium.bench,world.copyhouse
    local x,y,z=Parish.from_tower(world,house.x+.84,-6.39,house.z+2.16)
    return math.sqrt((x-b.x)^2+(y-b.y)^2+(z-b.z)^2)
end
function Scriptorium.law(s) return s.world.laws[s.world.chord_law] end
function Scriptorium.weight(s) return s.scriptorium and s.scriptorium.where=="pack" and Scriptorium.mass or 0 end

local function note(s,id,origin,tag)
    local n=Practice.note(s,id,"");n.origin=origin;n.tag=tag;return n
end

function Scriptorium.advance(s)
    local c=s.scriptorium
    if not c or not c.signal then return end
    local pulse=c.signal
    if not pulse.received and s.life.seconds>=pulse.arrival then
        pulse.received=true;c.rings=c.rings+1
        pulse.responder=Scriptorium.resident(s,pulse.arrival)
        c.bell_at=pulse.arrival
    end
    if s.life.seconds>=pulse.arrival+45 then
        pulse.responder=pulse.responder and Scriptorium.resident(s,pulse.arrival+45)
        if pulse.responder then c.replies=c.replies+1 end
        c.last={seconds=pulse.arrival,reply=pulse.responder}
        local n=note(s,pulse.responder and "chord_answered" or "chord_quiet","monochord","trial")
        n.person=s.opponents[1].id;n.seconds=pulse.arrival
        c.signal=nil
    end
end

local function has_value(options,v)
    for _,item in ipairs(options) do if item==v then return true end end
    return false
end

function Scriptorium.act(s,id,v)
    local c=s.scriptorium
    if id:sub(1,7)=="scribe_" then
        if not s.outside or s.field.kind~="valley" then return "not_ready",0 end
        local home,r=Scriptorium.resident(s)
        if not home then return "scribe_away",0 end
        if id=="scribe_borrow" then
            if c.where~="desk" then return "scribe_lent",0 end
            if Atlas.load(s)+Scriptorium.mass>Atlas.capacity(s)+1e-8 then return "pack_full",0 end
            if not Practice.take(s.stock,"binder",1) then return "empty",0 end
            c.deposit=1;c.where="pack";return "scribe_borrowed",45
        elseif id=="scribe_return" then
            if c.where~="pack" then return "scribe_bring",0 end
            c.where="desk";s.stock.binder=s.stock.binder+c.deposit;c.deposit=0
            return "scribe_returned",30
        elseif id=="scribe_share" then
            if c.exchanged then return "already_copied",0 end
            local q=s.priority.shots.small or s.priority.shots.large
            if not q or math.abs(q.joules-s.world.laws[1].watts*s.world.laws[1].duration_s)>2 then return "scribe_needs_trial",0 end
            c.exchanged=true
            local n=note(s,"scribe_exchanged","scriptorium","claim")
            n.law=Codec.load(Codec.save(Scriptorium.law(s)));n.person=r.id;n.joules=q.joules
            return "scribe_exchanged",90
        elseif id=="scribe_copy" then
            if not Scriptorium.original(s) then return "scribe_no_original",0 end
            if not c.exchanged then return "scribe_needs_trial",0 end
            local msg,dt=Notebook.copy(s,"register")
            if dt>0 then local n=s.notes[#s.notes];n.origin="scriptorium";n.person=r.id end
            return msg,dt
        end
        return "not_ready",0
    end
    if id:sub(1,6)~="chord_" then return nil,0 end
    if s.outside then return "not_ready",0 end
    if id=="chord_mount" then
        if c.where~="pack" then return "scribe_bring",0 end
        c.where="bench";return "chord_mounted",30
    elseif id=="chord_pack" then
        if c.where~="bench" then return "scribe_bring",0 end
        if Atlas.load(s)+Scriptorium.mass>Atlas.capacity(s)+1e-8 then return "pack_full",0 end
        c.where="pack";return "chord_packed",20
    end
    if c.where~="bench" then return "chord_no_string",0 end
    local law=Scriptorium.law(s)
    if id=="chord_length" and has_value(Scriptorium.lengths,v) then c.length=v;return "chord_adjusted",3
    elseif id=="chord_lever" and has_value(Scriptorium.levers,v) then c.lever=v;return "chord_adjusted",3
    elseif id=="chord_pluck" or id=="chord_compare" then
        local n=note(s,"chord_heard","monochord","trial");n.length=c.length;n.lever=c.lever
        n.frequency=Scriptorium.pitch(c.length,c.lever)
        if id=="chord_compare" then n.beats=math.abs(n.frequency-law.frequency_hz) end
        c.acoustic={length=c.length,lever=c.lever,frequency=n.frequency,beats=n.beats}
        return id=="chord_compare" and "chord_compared" or "chord_heard",4
    elseif id=="chord_art" and (v=="rune" or v=="enchant") then c.art=v;c.first="";c.second="";return "chord_prepared",4
    elseif id=="chord_first" or id=="chord_second" then
        local first=id=="chord_first"
        if not first and c.first=="" then return "chord_order",0 end
        local alternatives
        if c.art=="rune" then alternatives=first and World.glyphs or {1,2,3,4}
        else alternatives=first and World.words or World.patterns end
        if not has_value(alternatives,v) then return "not_ready",0 end
        c[first and "first" or "second"]=v;return "chord_adjusted",3
    elseif id=="chord_strike" then
        if c.signal then return "chord_listening",0 end
        if c.first=="" or c.second=="" then return "chord_unmarked",0 end
        if not Practice.take(s.life,"charge",law.watts*law.duration_s) then return "no_charge",0 end
        if Scriptorium.bell_distance(s.world)*1000>World.physical(law).reach_mm then return "chord_out_of_reach",law.onset_s end
        local ok=c.art==law.art and (c.art=="rune" and c.first==law.sign and c.second==law.bearing or
            c.art=="enchant" and c.first==law.word and c.second==law.focus)
        if not ok or math.abs(Scriptorium.pitch(c.length,c.lever)-law.frequency_hz)>.5 then return "chord_muted",law.onset_s end
        c.signal={arrival=s.life.seconds+law.onset_s};s.discoveries.remote_bell=true
        return "chord_sent",law.onset_s
    elseif id=="chord_listen" then return "chord_listened",50 end
    return "not_ready",0
end
