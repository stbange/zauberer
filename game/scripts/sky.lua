-- Solar geometry uses local apparent solar time, radians internally, and a level horizon.
Sky = {}
local radians=math.pi/180
local function clamp(x,lo,hi) return math.min(hi,math.max(lo,x)) end

Sky.sidereal_day=86164.0905

function Sky.sidereal(world,seconds)
    local lambda=2*math.pi*(world.orbit.epoch-80)/365.2422
    local sun_ra=math.deg(math.atan2(math.cos(23.44*radians)*math.sin(lambda),math.cos(lambda)))/15
    return (sun_ra-5*86400/Sky.sidereal_day+seconds*24/Sky.sidereal_day+(world.orbit.offset_hours or 0))%24
end

function Sky.horizontal(latitude,hour_deg,dec)
    local lat,h,d=latitude*radians,hour_deg*radians,dec*radians
    local alt=math.asin(clamp(math.sin(lat)*math.sin(d)+math.cos(lat)*math.cos(d)*math.cos(h),-1,1))
    local az=math.atan2(-math.sin(h)*math.cos(d),
        math.sin(d)*math.cos(lat)-math.cos(d)*math.sin(lat)*math.cos(h))
    local bearing=math.deg(az)%360
    return math.deg(alt),bearing>=360-1e-10 and 0 or bearing
end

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
    local orbit=world.orbit
    local clock=seconds/3600+7+(orbit.offset_hours or 0)
    local day=math.floor(clock/24)
    local hour=clock%24
    local reading=Sky.position(orbit.latitude,orbit.epoch+day,hour)
    reading.phase=((orbit.moon_day+(seconds/3600+7)/24)/29.53059)%1
    reading.light=(1-math.cos(2*math.pi*reading.phase))/2
    reading.hour=hour
    return reading
end

-- A mean inclined lunar orbit, with the campaign's saved synodic phase and a
-- regressing ascending node. Longitude is measured from the northern equinox.
function Sky.moon(world,seconds,sun)
    sun=sun or Sky.read(world,seconds)
    local orbit=world.orbit
    local date=orbit.epoch+(seconds+7*3600)/86400
    local longitude=2*math.pi*((date-80)/365.2422+sun.phase)
    local node=(125.04-.052954*date)*radians
    local beta=math.atan(math.tan(5.145*radians)*math.sin(longitude-node))
    local tilt=23.44*radians
    local x=math.cos(beta)*math.cos(longitude)
    local y=math.cos(beta)*math.sin(longitude)
    local z=math.sin(beta)
    local ra=math.atan2(y*math.cos(tilt)-z*math.sin(tilt),x)/radians
    local dec=math.asin(clamp(y*math.sin(tilt)+z*math.cos(tilt),-1,1))/radians
    local alt,az=Sky.horizontal(orbit.latitude,15*Sky.sidereal(world,seconds)-ra,dec)
    local sh,mh,da=sun.altitude*radians,alt*radians,(sun.azimuth-az)*radians
    local right=math.cos(sh)*math.sin(da)
    local up=math.sin(sh)*math.cos(mh)-math.cos(sh)*math.sin(mh)*math.cos(da)
    local front=2*sun.light-1
    local tangent=math.sqrt(math.max(0,1-front*front))/math.max(1e-12,math.sqrt(right*right+up*up))
    local elevation=math.max(0,math.sin(mh))
    local angle=math.deg(math.acos(clamp(front,-1,1)))
    local phase_flux=10^(-.4*(.026*angle+4e-9*angle^4))*math.min(1,sun.light/.02)
    local extinction=10^(-.08*(1/math.max(.035,elevation)-1))
    return {alt=alt,az=az,lit=sun.light,waxing=sun.phase<.5,right=right*tangent,up=up*tangent,front=front,
        lux=.25*phase_flux*elevation*extinction,shadow=alt>.05 and 1/math.tan(mh) or nil}
end

-- Predict geometric centre crossings of the local level horizon, to one second.
function Sky.moon_crossings(world,seconds)
    local prior=Sky.moon(world,seconds).alt
    local rise,set
    for offset=1800,48*3600,1800 do
        local high=seconds+offset
        local altitude=Sky.moon(world,high).alt
        if (altitude>=0)~=(prior>=0) then
            local low=high-1800
            while high-low>1 do
                local middle=(low+high)*.5
                if (Sky.moon(world,middle).alt>=0)==(altitude>=0) then high=middle else low=middle end
            end
            if altitude>=0 then rise=rise or high else set=set or high end
            if rise and set then break end
        end
        prior=altitude
    end
    return rise,set
end

-- An inland valley climate with a winter seasonal minimum, afternoon maximum,
-- a standard lapse of 6.5 K/km and a reproducible multi-day weather anomaly.
function Sky.air(world,seconds)
    local orbit=world.orbit
    local longitude=orbit.offset_hours or 0
    local day=orbit.epoch+(seconds+(7+longitude)*3600)/86400
    local hour=(seconds/3600+7+longitude)%24
    local latitude=orbit.latitude
    local seasonal=12.5
    if orbit.offset_hours then
        seasonal=12.5*math.sin(math.rad(latitude))/math.sin(math.rad(48))
        latitude=math.abs(latitude)
    end
    local annual=seasonal*math.cos(2*math.pi*(day-202)/365.2422)
    local daily=3.2*math.cos((hour-15)*math.pi/12)
    local weather=1.2*math.sin(day*.93+orbit.moon_day)+.7*math.sin(day*1.72+orbit.latitude)
    return 7.5-.20*(latitude-48)-(world.elevation or 0)*.0065+annual+daily+weather
end

function Sky.orbit(seed)
    local draw=World.stream(seed,65)
    return {latitude=44+draw(110)/10,epoch=348+draw(14),moon_day=draw(2953)/100}
end
