-- Solar geometry uses local apparent solar time, radians internally, and a level horizon.
Sky = {}
local radians=math.pi/180
local function clamp(x,lo,hi) return math.min(hi,math.max(lo,x)) end

function Sky.position(latitude,day,hour)
    local lat=latitude*radians
    local declination=23.44*radians*math.sin(2*math.pi*(day-80)/365.2422)
    local angle=(hour-12)*15*radians
    local sin_h=math.sin(lat)*math.sin(declination)+math.cos(lat)*math.cos(declination)*math.cos(angle)
    local altitude=math.asin(clamp(sin_h,-1,1))/radians
    local azimuth=(math.atan2(math.sin(angle),math.cos(angle)*math.sin(lat)-math.tan(declination)*math.cos(lat))/radians+180)%360
    local halfday=math.acos(clamp(-math.tan(lat)*math.tan(declination),-1,1))/(15*radians)
    return {altitude=altitude,azimuth=azimuth,sunrise=12-halfday,sunset=12+halfday,
        shadow=altitude>0.05 and 1/math.tan(altitude*radians) or nil}
end

function Sky.read(world,seconds)
    local day=math.floor((seconds+7*3600)/86400)
    local hour=(seconds/3600+7)%24
    local orbit=world.orbit
    local reading=Sky.position(orbit.latitude,orbit.epoch+day,hour)
    reading.phase=((orbit.moon_day+day+hour/24)/29.53059)%1
    reading.light=(1-math.cos(2*math.pi*reading.phase))/2
    reading.hour=hour
    return reading
end

-- An inland valley climate with a winter seasonal minimum, afternoon maximum,
-- a standard lapse of 6.5 K/km and a reproducible multi-day weather anomaly.
function Sky.air(world,seconds)
    local orbit=world.orbit
    local day=orbit.epoch+(seconds+7*3600)/86400
    local hour=(seconds/3600+7)%24
    local annual=12.5*math.cos(2*math.pi*(day-202)/365.2422)
    local daily=3.2*math.cos((hour-15)*math.pi/12)
    local weather=1.2*math.sin(day*.93+orbit.moon_day)+.7*math.sin(day*1.72+orbit.latitude)
    return 7.5-.20*(orbit.latitude-48)-(world.elevation or 0)*.0065+annual+daily+weather
end

function Sky.orbit(seed)
    local draw=World.stream(seed,65)
    return {latitude=44+draw(110)/10,epoch=348+draw(14),moon_day=draw(2953)/100}
end
