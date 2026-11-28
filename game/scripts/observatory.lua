-- MIT. The equatorial mounting uses hour angle westward and declination northward.
Observatory={}
Observatory.sidereal_day=86164.0905
Observatory.stars={
    {name="warden",ra=2.5,dec=74}, {name="wheel",ra=8.25,dec=62}, {name="pilgrim",ra=15.375,dec=67}
}
local rad=math.pi/180
local function unit(x) return math.max(-1,math.min(1,x)) end
local function signed(x) return (x+180)%360-180 end

function Observatory.sidereal(world,seconds)
    local lambda=2*math.pi*(world.orbit.epoch-80)/365.2422
    local sun_ra=math.deg(math.atan2(math.cos(23.44*rad)*math.sin(lambda),math.cos(lambda)))/15
    -- The campaign begins at 07:00 local apparent solar time. At local noon H_sun=0.
    return (sun_ra-5*(86400/Observatory.sidereal_day)+seconds*24/Observatory.sidereal_day)%24
end

function Observatory.horizontal(latitude,hour_deg,dec)
    local lat,h,d=latitude*rad,hour_deg*rad,dec*rad
    local alt=math.asin(unit(math.sin(lat)*math.sin(d)+math.cos(lat)*math.cos(d)*math.cos(h)))
    local az=math.atan2(-math.sin(h)*math.cos(d),
        math.sin(d)*math.cos(lat)-math.cos(d)*math.sin(lat)*math.cos(h))
    local bearing=math.deg(az)%360
    return math.deg(alt),bearing>=360-1e-10 and 0 or bearing
end

local function reference(star) return {name=star.name,ra=star.ra,dec=star.dec} end
function Observatory.extend(w)
    if w.alidade_law then
        local stored=w.laws[w.alidade_law]
        if not stored.turn_s then stored.family="track";stored.turn_s=Observatory.sidereal_day;stored.sense="west" end
        if not stored.reference then stored.reference=reference(Observatory.stars[stored.star]);stored.star=nil end
        return
    end
    local draw=World.stream(w.seed,163)
    local star=Observatory.stars[draw(#Observatory.stars)]
    local art=draw(2)==1 and "rune" or "enchant"
    local law={family="track",target="star_alidade",targeting="linkage",reach_mm=0,watts=.05,
        turn_s=Observatory.sidereal_day,sense="west",
        onset_s=30,duration_s=21600,art=art,reference=reference(star),sign=World.glyphs[draw(3)],bearing=draw(4),
        word=World.words[draw(3)],focus=World.patterns[draw(3)]}
    local registry=assert(World.index(w.laws))
    assert(not registry[World.signature(law)],"Duplicate sidereal drive")
    w.laws[#w.laws+1]=law;w.alidade_law=#w.laws
end

function Observatory.install(s)
    Observatory.extend(s.world)
    if not s.scope then
        s.scope={hour=0,dec=45,spent_j=0,sightings=0,art="rune",first="",second=""}
    end
end

local function law(s) return s.world.laws[s.world.alidade_law] end
function Observatory.star(s) return law(s).reference end
function Observatory.travel(s)
    local a=s.scope
    if not a.start then return 0 end
    return math.max(0,math.min(law(s).duration_s,s.life.seconds-a.start))
end

function Observatory.hour(s)
    local l=law(s)
    local degrees_per_second=(l.sense=="west" and 360 or -360)/l.turn_s
    return (s.scope.hour+Observatory.travel(s)*degrees_per_second)%360
end

local function disengage(s)
    local a,l=s.scope,law(s)
    local elapsed=Observatory.travel(s)
    a.hour=Observatory.hour(s);a.start=nil;a.spent_j=a.spent_j+elapsed*l.watts
    s.life.charge=s.life.charge+(l.duration_s-elapsed)*l.watts
end

function Observatory.settle(s)
    if s.scope.start and Observatory.travel(s)>=law(s).duration_s then disengage(s) end
end

function Observatory.sight(s)
    local star,a=Observatory.star(s),s.scope
    local lst=Observatory.sidereal(s.world,s.life.seconds)
    local actual=(lst-star.ra)*15
    local h,d=Observatory.hour(s),a.dec
    local delta=signed(actual-h)*rad
    local sd,cd=math.sin(star.dec*rad),math.cos(star.dec*rad)
    local cs=unit(math.sin(d*rad)*sd+math.cos(d*rad)*cd*math.cos(delta))
    local alt,az=Observatory.horizontal(s.world.orbit.latitude,actual,star.dec)
    return {lst=lst,hour=actual%360,alt=alt,az=az,error=math.deg(math.acos(cs)),
        -- Tangent-plane coordinates of the point in the instrument, in degrees.
        west=math.deg(math.atan2(cd*math.sin(delta),cs)),
        north=math.deg(math.atan2(math.cos(d*rad)*sd-math.sin(d*rad)*cd*math.cos(delta),cs)),
        dark=Sky.read(s.world,s.life.seconds).altitude<=-6}
end

local turns={hour={[-15]=true,[-1]=true,[1]=true,[15]=true},dec={[-10]=true,[-1]=true,[1]=true,[10]=true}}
local function record(s,v)
    local a=s.scope
    local n=Practice.note(s,"star_centered",Observatory.star(s).name)
    n.tag=a.sightings>0 and "confirmation" or "trial";n.origin="star_sight"
    n.hour=v.hour;n.declination=Observatory.star(s).dec;n.error=v.error;n.alt=v.alt;n.az=v.az
    a.sightings=a.sightings+1;a.last={alt=v.alt,hour=v.hour,error=v.error,seconds=s.life.seconds}
end

function Observatory.act(s,id,v)
    if id:sub(1,5)~="star_" then return nil,0 end
    local a,l=s.scope,law(s)
    if s.outside then return "not_ready",0 end
    if id=="star_hour" or id=="star_dec" then
        local axis=id=="star_hour" and "hour" or "dec"
        if not turns[axis][v] then return "not_ready",0 end
        if a.start then return "star_clutched",0 end
        if axis=="hour" then a.hour=(a.hour+v)%360
        else a.dec=math.min(90,math.max(-90,a.dec+v)) end
        return "star_turned",3
    elseif id=="star_observe" then
        local sight=Observatory.sight(s)
        if s.life.shutters then return "star_shutter",5 end
        if not sight.dark or sight.alt<=0 then return "star_day",5 end
        if sight.error>.8 then return "star_miss",5 end
        record(s,sight);return "star_centered",20
    elseif id=="star_wait" then return "star_waited",600
    elseif id=="star_art" then
        if v~="rune" and v~="enchant" then return "not_ready",0 end
        a.art=v;a.first="";a.second="";return "star_plate_ready",2
    elseif id=="star_first" or id=="star_second" then
        local first=id=="star_first"
        if a.art=="enchant" and not first and a.first=="" then return "star_word_first",0 end
        local choices
        if a.art=="rune" then choices=first and World.glyphs or {1,2,3,4}
        else choices=first and World.words or World.patterns end
        for _,choice in ipairs(choices) do
            if v==choice then a[first and "first" or "second"]=v;return "star_set",2 end
        end
        return "not_ready",0
    elseif id=="star_fit" then
        if a.fitted then return "star_fitted",0 end
        if not a.last then return "star_no_reference",0 end
        if a.first=="" or a.second=="" then return "star_unfinished",0 end
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        local correct=a.art==l.art and (a.art=="rune" and a.first==l.sign and a.second==l.bearing or
            a.art=="enchant" and a.first==l.word and a.second==l.focus)
        local n=Practice.note(s,correct and "star_fitted" or "star_inert",a.art)
        n.tag="trial";n.origin="clockwork";n.first=a.first;n.second=a.second
        if correct then a.fitted=true;s.discoveries.sidereal=true end
        return n.kind,60
    elseif id=="star_engage" then
        if not a.fitted or a.start then return "star_unavailable",0 end
        if not Practice.take(s.life,"charge",l.watts*l.duration_s) then return "no_charge",0 end
        a.start=s.life.seconds+l.onset_s
        return "star_tracking",l.onset_s
    elseif id=="star_release" and a.start then
        disengage(s);return "star_released",3
    end
    return "not_ready",0
end
