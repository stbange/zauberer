-- SPDX-License-Identifier: MIT
-- A named set of saved poses for comparing the same state before and after art changes.
local T,L=GreatTower,Overland

local function elapse(s,seconds)
    while seconds>0 do
        local step=math.min(600,seconds)
        Campaign.spend(s,step)
        seconds=seconds-step
        coroutine.yield()
    end
end

local function find_biome(w,kind)
    for z=-1600000,3800000,120000 do
        for x=12000,70000,3000 do
            if L.biome(w,x,z)==kind and not L.water(w,x,z) then return x,z end
        end
        coroutine.yield()
    end
    error("No reference terrain for "..kind)
end

local prepare=coroutine.create(function()
    local s=Campaign.birth(493,"research","comfort",eng.save,T.version)
    coroutine.yield()
    if scene=="window" then
        elapse(s,4200)
        T.arrive(s,T.bedroom)
        s.x,s.z,s.yaw,s.pitch=0,-8.66,0,-5
    elseif scene=="stillhouse" then
        elapse(s,10800)
        T.arrive(s,T.stillhouse)
        s.tools.condenser,s.connected=true,true
        assert(Campaign.act(s,"tower_lab_fire","wood")=="wood_added")
        assert(Campaign.act(s,"tower_lab_fire","light")=="new_flame")
        s.x,s.z,s.yaw,s.pitch=1.64,-.62,-64,-7
    elseif scene=="quarry" or scene=="binding" or scene=="weather" then
        elapse(s,scene=="binding" and 7318 or 7335)
        s.outside=true
        local parish=L.site(s.world,"parish")
        L.place(s,parish.x,parish.z)
        local x,z,bound=Civilization.rival_pose(s)
        assert(bound)
        x,z=L.position(s,x,z)
        L.place(s,x+4.3,z+4.1)
        s.yaw,s.pitch=math.deg(math.atan2(4.3,4.1)),-5
        if scene=="weather" then
            FieldMagic.apply(s,FieldMagic.entries.snowfall)
            FieldMagic.apply(s,FieldMagic.entries.deep_fog)
        end
    elseif scene=="ritual" then
        T.arrive(s,T.hall)
        local law=s.world.laws[3]
        s.circle,s.facing=law.sockets,law.facing
        s.slate.radius,s.slate.hand=law.geometry.radius,law.geometry.hand
        s.slate.arrows,s.slate.joins=law.geometry.arrows,{true,true,true}
        s.slate.impression,s.discoveries.circle=6,true
        s.x,s.z,s.yaw,s.pitch=0,6,0,-24
    elseif scene:sub(1,6)=="realm_" then
        local f=s.field
        f.kind,f.axis="frontier",scene:sub(7)
        local site=Atlas.site(s)
        f.manual,f.offering,f.seal,f.weather_read=true,true,true,true
        f.glyph,f.bearing,f.drift=site.sigil,site.bearing,site.bearing
        s.discoveries.cast,s.life.charge=true,1500
        assert(Atlas.enter(s)=="realm_entered")
        local entrance=RealmArt.show(f.kind,f.axis,s.world.scenery,f.level,f.hell).entrance
        s.x,s.z,s.yaw,s.pitch=entrance.x,entrance.z,0,-3
    else
        local kind=assert(scene:match("^biome_(.+)$"))
        elapse(s,9000)
        s.outside=true
        L.place(s,find_biome(s.world,kind))
        s.yaw,s.pitch=9,-9
    end
    local x,z,origin_x,origin_z=s.x,s.z,0,0
    if L.active(s) then
        x,z=L.position(s)
        origin_x,origin_z=s.land.cx*L.chunk,s.land.cz*L.chunk
    end
    local tags={world_seed=s.world.seed,seconds=s.life.seconds,
        landscape=s.world.scenery,floor=s.tower.floor,scene=s.field.kind,axis=s.field.axis,
        pose={x=s.x,z=s.z,yaw=s.yaw,pitch=s.pitch},origin={origin_x,origin_z},world_x=x,world_z=z,
        sight=s.world.distance.sight,road=s.world.distance.village}
    if L.active(s) then tags.biome=L.biome(s.world,x,z) end
    if scene=="quarry" or scene=="binding" then tags.rival=s.civil.rival.stage end
    coroutine.yield()
    assert(Campaign.persist(s,eng.save))
    coroutine.yield()
    assert(eng.save.write("living_b",eng.save.read("living_a")))
    assert(eng.save.write("visual_pose",Codec.json(tags)))
    game.state.visual_pose_ready=true
end)

function playtest_frame()
    if game.state.visual_pose_ready then return end
    local ok,message=coroutine.resume(prepare)
    assert(ok,message)
end

function playtest_verify() assert(game.state.visual_pose_ready) end
