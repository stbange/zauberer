-- SPDX-License-Identifier: MIT
-- Distances are metres. The cistern occupies the highest eight metres of the shaft.
Parish={tower_height=104,relief=24}

function Parish.distance(seed)
    return 2600+World.stream(seed,111)(801)-1
end

function Parish.install(world)
    world.distance=world.distance or {}
    local metres=world.distance.village
    if not metres or metres<2000 then
        metres=Parish.distance(world.seed)
        world.distance.village=metres
        world.distance.bank=metres+43
    end
end

function Parish.from_tower(world,x,y,z)
    return x,y+8-Parish.tower_height-Parish.relief,z+33-world.distance.village
end

function Parish.duration(s,destination)
    local outward=destination=="village"
    local cistern=outward and s.stair or destination=="cistern"
    local rise=Parish.tower_height-(cistern and CraftCatalog.lift.height_m or 0)
    if s.tower then rise=0 end
    local speed=Life.trail_speed(s.life)/(1+Atlas.load(s)*.045)
    local stairs=math.ceil(rise/(speed*(outward and .39 or .31)))
    local road=math.ceil(s.world.distance.village/(.92*speed))
    return stairs+road,stairs
end

function Parish.begin(s,destination)
    local outward=destination=="village"
    if s.field.kind~="valley" or outward==s.outside or (not outward and destination~="tower" and destination~="cistern") then
        return "route_closed",0
    end
    local seconds,stairs=Parish.duration(s,destination)
    s.parish_journey={destination=destination,stairs=stairs,total=seconds,
        started=s.life.seconds,metres=s.world.distance.village}
    if outward and (not s.stair or not s.stair.from_yard) then s.trip=s.trip+1 end
    s.stair=nil;s.outside=true
    s.x,s.z,s.yaw,s.pitch=0,5.9,75,-3
    return "parish_travel",seconds
end

function Parish.spend(s,seconds,spend)
    local leg=s.parish_journey
    if not leg then spend(s,seconds);return end
    local outward=leg.destination=="village"
    local first=outward and leg.stairs or leg.total-leg.stairs
    local segment=math.min(seconds,math.max(0,first-(s.life.seconds-leg.started)))
    if segment>0 then spend(s,segment,not outward) end
    if seconds>segment then spend(s,seconds-segment,outward) end
end

function Parish.finish(s)
    local leg=s.parish_journey
    s.parish_journey=nil
    if s.life.dead then return end
    local note=Practice.note(s,"parish_travel",leg.destination)
    note.metres,note.minutes=leg.metres,(s.life.seconds-leg.started)/60
    if leg.destination=="village" and s.world.landscape then
        local site=Overland.site(s.world,"parish")
        Overland.place(s,site.x,site.z+4.5)
    end
    if leg.destination=="tower" then
        s.land=nil
        s.outside=false;s.carrying_condenser=false;Atlas.unload_wood(s)
        if s.tower then GreatTower.arrive(s,GreatTower.foot)
        else s.x,s.z,s.yaw,s.pitch=0,2.95,0,-3 end
    elseif leg.destination=="cistern" then
        s.land=nil
        if s.tower then
            s.outside=false;GreatTower.arrive(s,2)
        else
            s.x,s.z,s.yaw=Stair.enter(s,true);s.pitch=-8
        end
    end
end
