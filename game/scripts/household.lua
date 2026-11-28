-- SPDX-License-Identifier: MIT
-- The tower's serving stand measures water and cooked porridge into fixed portions.
Household={x=-2.6,z=2.25}
local portions={water={kg=.20,field="hydration"},porridge={kg=.12,field="nutrition"}}

function Household.install(w)
    w.serving=w.serving or {water=0,porridge=0,charge=0,elapsed=0,wear=0,armed=false}
    -- Older lifting wheels and contracts shared one timer. Assign elapsed effort to its active owner.
    if w.keeper_clock==nil then
        w.keeper_clock=(w.contract or 0)>0 and w.term=="water" and (w.hourglass or 0) or 0
        if w.keeper_clock>0 then w.hourglass=0 end
    end
end

local function at_stand(s)
    return not s.outside and not s.stair and (s.x-Household.x)^2+(s.z-Household.z)^2<=2.15^2
end

local function stop(d)
    d.cycle=nil;d.elapsed=0
end

local function deliver(s,kind,source,joules)
    local d,b,portion=s.works.serving,s.life,portions[kind]
    if d[kind]+1e-8<portion.kg then return false end
    local before=b[portion.field]
    d[kind]=math.max(0,d[kind]-portion.kg)
    if kind=="water" then Life.drink(b,portion.kg) else Life.eat_porridge(b,portion.kg) end
    local note=Practice.note(s,"serving_read",kind)
    note.by=source;note.grams=portion.kg*1000;note.before=before;note.after=b[portion.field];note.joules=joules
    d[kind.."_total"]=(d[kind.."_total"] or 0)+portion.kg
    d.last=note
    return true
end

function Household.before(s)
    local d=s.works.serving
    if not d.armed then return end
    if not at_stand(s) or d.wear<=0 then stop(d);return end
    local law=Workshop.law(s,"sustain")
    if not d.cycle then
        if d.charge+.00001<law.watts*law.duration_s then return end
        local drink=s.life.hydration<=.75 and d.water+.00001>=portions.water.kg
        local meal=s.life.nutrition<=.70 and d.porridge>=portions.porridge.kg
        if drink and (not meal or s.life.hydration/.75<=s.life.nutrition/.70) then d.cycle="water"
        elseif meal then d.cycle="porridge"
        else return end
    end
    return law.duration_s-d.elapsed
end

function Household.elapse(s,dt)
    local d=s.works.serving
    if d.porridge>0 then
        -- Effective age at room temperature. Warm porridge keeps poorly in the covered crock.
        d.age=(d.age or 0)+dt*2^((s.life.room-15)/10)
        if d.age>=43200 then d.porridge=0;d.age=0;if d.cycle=="porridge" then stop(d) end end
    end
    if not d.cycle then return end
    local law=Workshop.law(s,"sustain")
    local time=math.min(dt,law.duration_s-d.elapsed)
    d.charge=math.max(0,d.charge-time*law.watts);d.elapsed=d.elapsed+time
    if d.elapsed+1e-6<law.duration_s then return end
    if not s.life.dead and deliver(s,d.cycle,"ward",law.duration_s*law.watts) then d.wear=d.wear-1 end
    stop(d)
end

function Household.act(s,id,kind)
    local d,w=s.works.serving,s.works
    if id=="fit_server" then
        local law=Workshop.law(s,"sustain")
        if w.glyph~=law.sign then return "no_impression",25 end
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        d.mounted=w.substrate;d.wear=CraftCatalog.substrates[d.mounted].cycles
        s.discoveries.sustain=true;Practice.note(s,"server_fitted");return "server_fitted",120
    elseif id=="fill_carafe" then
        if d.water>.40+.000001 then return "carafe_full",0 end
        if not Practice.take(s.stock,"water",.2) then return "empty",0 end
        d.water=d.water+.2;return "carafe_filled",12
    elseif id=="fill_crock" then
        if d.porridge>0 then return "crock_full",0 end
        if not Life.ladle(s.life) then return "cold_crock",0 end
        d.porridge=portions.porridge.kg;d.age=0;return "crock_filled",20
    elseif id=="wind_server" then
        if not d.mounted then return "bare_stand",0 end
        local law=Workshop.law(s,"sustain")
        local capacity=4*law.duration_s*law.watts
        local q=math.min(s.life.charge,capacity-d.charge)
        if q<=.00001 then return "no_charge",0 end
        s.life.charge=s.life.charge-q;d.charge=d.charge+q;return "server_wound",20
    elseif id=="arm_server" then
        if not d.mounted or d.wear<=0 then return "bare_stand",0 end
        d.armed=not d.armed;stop(d);return "contact_set",2
    elseif id=="watch_server" then return "stood_watch",10
    elseif id=="hand_serve" then
        if not at_stand(s) then return "stand_out_of_reach",0 end
        if not portions[kind] or not deliver(s,kind,"hand",0) then return "stand_empty",0 end
        if d.cycle==kind then stop(d) end
        return "serving_read",30
    end
end
