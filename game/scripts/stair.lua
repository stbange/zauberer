-- SPDX-License-Identifier: MIT
-- Local coordinates follow a single turn of the tower stair, from bedchamber to yard.
Stair={x=0,z=0,turn=2*math.pi,steps=40,radius=2.72,empty_kg=.45,capacity_kg=1,efficiency=.80}

function Stair.install(s)
    s.hoist=s.hoist or {height=0,water=0,falls=1,work=0,rope=0,delivered=0}
end

function Stair.point(a,r)
    return Stair.x+(r or Stair.radius)*math.sin(a),Stair.z+(r or Stair.radius)*math.cos(a)
end

function Stair.floor(a)
    local end_tread=Stair.turn/Stair.steps
    return -CraftCatalog.lift.height_m*math.max(0,math.min(1,(a-end_tread)/(Stair.turn-2*end_tread)))
end

-- Wall, ground and doorway conductances give the sheltered air temperature at each landing.
function Stair.temperature(s)
    local depth=-Stair.floor(s.stair.angle)/CraftCatalog.lift.height_m
    local chamber,earth,vent=3.1-2.8*depth,.35+2.4*depth,.85
    return (chamber*s.life.room+earth*5.5+vent*s.life.outdoor)/(chamber+earth+vent)
end

function Stair.enter(s,outside)
    local a=outside and Stair.turn-.10 or .10
    s.stair={angle=a,from_yard=outside}
    s.outside=false
    local x,z=Stair.point(a)
    return x,z,outside and 88 or -97
end

-- Unwrap each ordinary movement against its last bearing, including crosses of due south.
-- The top and foot share one plan coordinate eight metres apart and have closed ends.
function Stair.step(a,x,z,margin)
    local dx,dz=x-Stair.x,z-Stair.z
    local r=math.sqrt(dx*dx+dz*dz)
    if r<1.68+margin or r>3.74-margin then return nil end
    local bearing=math.atan2(dx,dz)
    local delta=(bearing-a+math.pi)%Stair.turn-math.pi
    local b=a+delta
    if b<-.000001 or b>Stair.turn+.000001 then return nil end
    return math.max(0,math.min(Stair.turn,b))
end

function Stair.landmarks(s)
    local a=s.stair.angle
    if Waypact.at_altar(s) then return {{"way_altar",Waypact.x,Waypact.z}} end
    if a>.51 and a<Stair.turn-.51 then return {} end
    return {{a<.52 and "upper_stair" or "lower_stair",Stair.x,Stair.z+3.68},
        {"well_hoist",Stair.x,Stair.z+1.55}}
end

function Stair.force(h)
    return (Stair.empty_kg+h.water)*9.80665/(Stair.efficiency*h.falls)
end

local function at_landing(s)
    if GreatTower.inside(s) and not s.tower.flight then
        if s.tower.floor==2 then return "lower" end
        if s.tower.floor==GreatTower.kitchen then return "upper" end
    end
    if not s.stair then return nil end
    local a=s.stair.angle
    if a<=.51 then return "upper" end
    if a>=Stair.turn-.51 then return "lower" end
end

function Stair.act(s,id,n)
    if id:sub(1,6)~="hoist_" then return nil end
    local h,landing=s.hoist,at_landing(s)
    if not landing then return "hoist_far",0 end
    local head=CraftCatalog.lift.height_m
    if id=="hoist_rig" then
        if n~=1 and n~=2 then return "hoist_rigged",0 end
        if h.height~=0 or landing~="lower" then return "hoist_slack",0 end
        h.falls=n
        return "hoist_rigged",12
    elseif id=="hoist_fill" then
        if landing~="lower" or h.height>0 then return "hoist_below",0 end
        local load=math.min(Stair.capacity_kg-h.water,s.works.well)
        if load<.00001 then return "hoist_empty",0 end
        h.water=h.water+load;s.works.well=s.works.well-load
        return "hoist_filled",8
    elseif id=="hoist_empty" then
        if landing~="upper" or h.height~=head then return "hoist_above",0 end
        local tank=GreatTower.inside(s) and n=="header" and s.tower.waterworks
        local source,key,capacity=s.stock,"water",3
        if tank then source,key,capacity=tank,"kitchen",4 end
        local load=math.min(h.water,math.max(0,capacity-source[key]))
        if load<.00001 then return "hoist_empty",0 end
        h.water=h.water-load;source[key]=source[key]+load
        s.works.delivered=s.works.delivered+load;h.delivered=h.delivered+load
        return "hoist_poured",6
    elseif id=="hoist_haul" then
        if h.height>=head then return "hoist_stop",0 end
        if Stair.force(h)>(s.life.injury>0 and 10 or 19) then return "hoist_wrist",0 end
        local rise=math.min(head-h.height,2/h.falls)
        h.work=h.work+Stair.force(h)*rise*h.falls
        h.rope=h.rope+rise*h.falls;h.height=h.height+rise
        return "hoist_raised",5
    elseif id=="hoist_lower" then
        if h.height<=0 then return "hoist_stop",0 end
        h.height=math.max(0,h.height-2/h.falls)
        return "hoist_lowered",5
    end
    return nil
end
