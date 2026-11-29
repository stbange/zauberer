-- MIT. The bedchamber and the walkable parish use their own local coordinates.
TowerArt = {landmarks = {}}

local atlas, fir_sprite, cube, liquid, drift
local models, shutters, billets = {}, {}, {}
local flames, flame_frame = {}, 1
local outdoors, trees, buildings, trunks = {}, {}, {}, {}
local flame, smoke, sparks, chimney, hearth_light, daylight, pot_surface, pot_ice
local sunlight,parish_sun,solar_minute,insulated,parish_space
local current_seed, last_fire, guild_seal
local rule,jaw,shadow,rule_minute,rule_mark
local scholar,register,chord,bridge,poise,last_desk,scribe_smoke,glassmaker,glassmaker_down
local scholar_models={"vigil-scholar","ashhand-scholar","ysbet-scholar","rival-scholar"}

local flat = {roughness = 0.86, cast_shadow = true}
local ebonised = {color = {.56,.59,.60,1}, roughness = .88, cast_shadow = true}
local glass = {color = {0.68, 0.86, 0.86, 0.34}, roughness = 0.11, cast_shadow = false}
local metal = {metallic = 0.62, roughness = 0.32, cast_shadow = true}
local water = {color = {0.23, 0.44, 0.49, 0.79}, roughness = 0.15, cast_shadow = false}
local ice = {color = {.77,.86,.89,1}, roughness = .68, cast_shadow = false}

local function entity(name, model, material, x, y, z, yaw, scale)
    local id = eng.scene.spawn(name)
    eng.scene.set_pos(id, x, y, z)
    eng.scene.set_rot_deg(id, 0, yaw or 0, 0)
    local s = scale or 1
    eng.scene.set_scale(id, s, s, s)
    eng.scene.set_mesh(id, model, material)
    return id
end

local function model(name)
    if not models[name] then
        models[name] = eng.asset.load_mesh("assets/meshes/" .. name .. ".glb")
        assert(models[name] > 0, "Missing scene mesh " .. name)
    end
    return models[name]
end

function TowerArt.pocket()
    parish_space=parish_space or eng.scene.register_pocket("winter_parish")
    return parish_space
end

function TowerArt.view_pocket(s)
    return s and s.outside and s.field.kind=="valley" and TowerArt.pocket() or 0
end

local function outside(name, mesh, material, x, y, z, yaw, scale)
    local id = entity(name, mesh, material, x, y, z, yaw, scale)
    eng.scene.set_pocket(id,TowerArt.pocket())
    outdoors[#outdoors + 1] = id
    return id
end

local function alignment(angle)
    eng.scene.set_rot_deg(shutters[1], 0, angle, 0)
    eng.scene.set_rot_deg(shutters[2], 0, -angle, 0)
end

function TowerArt.reset()
    for _, id in ipairs(billets) do eng.scene.despawn(id) end
    billets = {}
    for _, id in ipairs(outdoors) do eng.scene.despawn(id) end
    outdoors, trees, buildings, trunks = {}, {}, {}, {}
    TowerArt.landmarks = {}
    current_seed,guild_seal = nil,nil
    scholar,register,chord,bridge,poise,last_desk=nil,nil,nil,nil,nil,nil
    glassmaker,glassmaker_down=nil,nil
    rule,jaw,shadow,rule_minute,rule_mark=nil,nil,nil,nil,nil
    solar_minute,insulated=nil,nil
    alignment(0)
    if chimney then eng.particles.set_rate(chimney, 0) end
    if scribe_smoke then eng.particles.set_rate(scribe_smoke,0) end
    eng.render.set_light(daylight, {color = {0.48, 0.73, 1.06}})
    TowerArt.update(false, 0, 0)
end

function TowerArt.build()
    if atlas then
        TowerArt.reset()
        return
    end
    atlas = eng.asset.load_texture("assets/textures/tower-atlas.png", true)
    fir_sprite = eng.asset.load_texture("assets/textures/snow-fir.png", true)
    assert(atlas > 0 and fir_sprite > 0, "Missing tower artwork")
    for i = 1, 6 do
        flames[i] = eng.asset.load_texture("assets/textures/flame-" .. i .. ".png", true)
        assert(flames[i] > 0, "Missing hearth flame frame")
    end
    flat.tex, metal.tex, ebonised.tex = atlas, atlas, atlas
    cube = eng.asset.box(1, 1, 1)
    liquid = eng.asset.cylinder(1, 1, 1, 20)
    drift = eng.asset.voxel_ascii({
        "..777...\n.777777.\n77777777\n7777777.\n.77777..",
        "........\n..777...\n.777777.\n..777...\n........",
        "........\n........\n...777..\n........\n........"
    }, 8, 3, 5, 0.16)

    eng.render.set_retro({vertex_snap = 520, dither = true, color_bits = 6,
        fog_density = 0.0018, fog_height = 11, fog_color = {0.42, 0.51, 0.59}, bloom = 0.10})
    eng.render.set_sky_fx({reset = true, zenith = {0.16, 0.29, 0.46},
        horizon = {0.76, 0.66, 0.57}, ground = {0.21, 0.26, 0.30},
        sun_dir = {-0.37, -0.24, 0.90}, sun_color = {1.00, 0.78, 0.53},
        sun_size = 0.033, sun_glow = 0.75, clouds = 0.33, cloud_speed = 0.006,
        cloud_scale = 2.7, cloud_color = {0.71, 0.75, 0.78}})
    sunlight=eng.render.add_light({type = "dir", dir = {-0.39, -0.41, 0.82},
        color = {2.60, 2.15, 1.77}, shadow = true})
    parish_sun=eng.render.add_light({type="dir",pocket="winter_parish",dir={-.39,-.41,.82},
        color={2.60,2.15,1.77},shadow=true})
    -- The tower shaders use the direction slots of these omnidirectional lights for their shadow silhouettes.
    daylight = eng.render.add_light({type = "point", pos = {0.05, 2.12, -3.29},
        dir = {0, 0, 3}, color = {0.48, 0.73, 1.06}, range = 6.2})
    hearth_light = eng.render.add_light({type = "point", pos = {-3.42, 0.42, -0.71},
        dir = {0, 0, 1}, color = {0, 0, 0}, range = 7.3})
    eng.render.add_light({type = "point", pos = {3.25, 1.26, -0.22},
        dir = {0, 0, 2}, color = {2.58, 1.33, 0.52}, range = 4.8})

    for _, name in ipairs({"bedchamber", "furnishings", "laboratory", "study-details"}) do
        entity(name, model(name), flat, 0, 0, 0)
    end
    entity("instrument_copper", model("instruments"), metal, 0, 0, 0)
    entity("armillary", model("armillary"), metal, 0, 0, 0)
    entity("receiver_glass", model("flasks"), glass, 0, 0, 0)
    shutters[1] = entity("west_frosted_shutter", model("frost-shutter-left"), flat, -1.68, 0, -4.08)
    shutters[2] = entity("east_frosted_shutter", model("frost-shutter-right"), flat, 1.68, 0, -4.08)
    local wick = entity("bench_candle", liquid, {color = {0.78, 0.68, 0.46, 1}}, 3.25, 0.978, -0.22)
    eng.scene.set_scale(wick, 0.042, 0.255, 0.042)
    local gleam = entity("candle_flame", eng.asset.sphere(1, 5, 7),
        {color = {0.99, 0.76, 0.34, 1}, emissive = {1.48, 0.78, 0.21}, cast_shadow = false},
        3.25, 1.26, -0.22)
    eng.scene.set_scale(gleam, 0.016, 0.040, 0.016)

    flame = eng.fx.spawn(eng, "fire", -3.42, 0.31, -0.73, "world",
        {rate = 0, speed = 0.62, life = 0.47, spread = 0.35, size_start = 0.23, size_end = 0.045})
    smoke = eng.fx.spawn(eng, "smoke", -3.53, 0.60, -0.72, "world",
        {rate = 0, speed = 0.49, life = 1.00, size_start = 0.15, size_end = 0.37})
    sparks = eng.fx.spawn(eng, "sparks", -3.40, 0.34, -0.67, "world",
        {rate = 0, speed = 1.02, life = 0.52, size_start = 0.030, size_end = 0.008})
    TowerArt.reset()
end

local function landmark(x, y, z)
    return {x = x, y = y, z = z}
end

local function building(name, shape, x, z, angle, scale, width, depth)
    outside(name, model(shape), flat, x, -8, z, angle, scale)
    local a = math.rad(angle)
    buildings[#buildings + 1] = {x = x, z = z, w = width * scale * 0.5,
        d = depth * scale * 0.5, c = math.cos(a), s = math.sin(a)}
end

function TowerArt.reveal(seed,copyhouse,distance)
    if current_seed == seed then return TowerArt.landmarks end
    if current_seed then TowerArt.reset() end
    current_seed,insulated=seed,false
    local pick = World.stream(seed, 194)
    alignment(92)
    eng.render.set_light(daylight, {color = {1.18, 1.64, 1.98}})
    distance=distance or Parish.distance(seed)
    -- Scale the distant meshes around standing eye height to stay within the camera's depth range.
    local horizon_scale=1/12
    local eye_anchor=1.62*(1-horizon_scale)
    local horizon={tex=atlas,color={.53,.57,.59,1},roughness=.92,cast_shadow=false}
    local panorama=entity("winter_overlook",model("winter-overlook"),horizon,0,eye_anchor,0)
    outdoors[#outdoors+1]=panorama
    eng.scene.set_scale(panorama,1,1,distance/3000)
    local roofs={tex=atlas,color={.69,.72,.74,1},roughness=.93,cast_shadow=false}
    outdoors[#outdoors+1]=entity("parish_on_the_horizon",model("parish-horizon"),roofs,0,
        eye_anchor-(Parish.tower_height+Parish.relief)*horizon_scale,-distance*horizon_scale)
    outside("winter_valley", model("winter-valley"), flat, 0, 0, 0)
    outside("parish_road_lodge",model("parish-road-lodge"),flat,0,-8,0)
    outside("distant_tower",model("high-tower-silhouette"),horizon,0,-8+Parish.relief*horizon_scale,
        distance*horizon_scale-33,0,horizon_scale)
    outside("mountain_ridge", model("snow-ridge"), flat, pick(14) - 7, 0, -pick(5))
    outside("river_footbridge", model("footbridge"), flat, -5, -8, -16.5)
    local ice = outside("frozen_millstream", cube,
        {color = {0.42, 0.59, 0.65, 1}, metallic = 0.30, roughness = 0.20},
        0, -8.68, -16.5)
    eng.scene.set_scale(ice, 120, 0.075, 5.02)

    local gx, gz = 3.4 + pick(10) * 0.11, -33.6 - pick(10) * 0.21
    building("glassmakers_workshop", "glassmakers-house", gx, gz, 0, 1, 4.65, 3.76)
    glassmaker=outside("glassmaker", model("glassmaker"), flat, gx + 0.88, -8, gz + 2.46, -21)
    outside("glassmakers_priority_register",model("guild-notice"),flat,gx-1.46,-8,gz+2.18)
    if not chimney then
        chimney = eng.fx.spawn(eng, "smoke", gx + 1.30, -3.47, gz - 0.75, "winter_parish",
            {rate = 0, dir = {0.29, 1, -0.14}, speed = 0.79, spread = 0.18, life = 2.62,
             size_start = 0.25, size_end = 0.86, color_start = {0.34, 0.37, 0.38, 0.35}})
    end
    eng.particles.set_pos(chimney, gx + 1.30, -3.47, gz - 0.75)
    eng.particles.set_rate(chimney, 4)
    local cottages = {{-4.5, -27, 25}, {6.2, -26.9, -48}, {-5.6, -35.8, 64}, {-5.8, -43.9, 48},
        {7.3, -47.4, -75}, {-11.6, -34.6, 21}, {12.9, -36.1, 40}, {-13.4, -45, -53}, {11.9, -52.8, 22}}
    for i, p in ipairs(cottages) do
        building("snow_cottage_" .. i, "village-house", p[1] + (pick(13) - 7) * 0.14,
            p[2] + (pick(11) - 6) * 0.19, p[3] + pick(33) - 17, 0.83 + pick(20) * 0.013, 4.03, 3.19)
    end
    building("stream_mill", "watermill", -11.8, -20.5, 29, 1, 4.0, 4.3)
    outside("kitchen_croft", model("winter-croft"), flat, 13.6, -8, -24.1, -10)
    outside("herb_croft", model("winter-croft"), flat, -11.3, -8, -53.9, 8)
    local chapel_x, chapel_z = 2.2 + pick(10) * 0.20, -43.4 - pick(8) * 0.19
    building("village_chapel", "village-chapel", chapel_x, chapel_z, 6, 1, 3.0, 4.3)
    local hx, hz = -4.4 - pick(12) * 0.16, -58.1 - pick(9) * 0.21
    outside("field_specimen", model("specimen-shrine"), flat, hx, -8, hz)

    local house=copyhouse or Scriptorium.site(seed)
    for i=1,3 do local x,z=Inkbench.marker_at(house,i);trunks[#trunks+1]={x,z,r=.32} end
    outside("rivals_copying_house",model("copying-house"),flat,house.x,-8,house.z)
    local function footprints(x,z,xx,zz)
        local dx,dz=xx-x,zz-z;local distance=math.sqrt(dx*dx+dz*dz)
        local count=math.max(1,math.floor(distance/4+.5))
        for i=1,count do
            local t=(i-.5)/count
            local track=outside("copyists_winter_steps",model("copyist-footprints"),flat,x+t*dx,-8,z+t*dz,
                math.deg(math.atan2(dx,dz)))
            eng.scene.set_scale(track,1,1,distance/(4*count))
        end
    end
    footprints(-.5,-59.8,house.x,-59.8);footprints(house.x,-59.8,house.x,house.z+2.12)
    if not scribe_smoke then
        scribe_smoke=eng.fx.spawn(eng,"smoke",house.x+1.44,-4.12,house.z-1.30,"winter_parish",
            {rate=0,dir={.18,1,.04},speed=.66,life=2.8,spread=.17,size_start=.10,size_end=.38})
    else eng.particles.set_pos(scribe_smoke,house.x+1.44,-4.12,house.z-1.30) end
    local function wall(x,z,w,d)
        buildings[#buildings+1]={x=house.x+x,z=house.z+z,w=w*.5,d=d*.5,c=1,s=0}
    end
    wall(-2.27,0,.16,4.10);wall(2.27,0,.16,4.10);wall(0,-2.02,4.66,.18)
    wall(-1.65,2.02,1.32,.18);wall(1.65,2.02,1.32,.18);wall(-.24,-.75,1.72,.82)
    scholar=outside("resident_copyist",model("rival-scholar"),flat,house.x+1,-108,house.z-1,-18)
    register=outside("travelling_original",model("loaned-register"),flat,house.x,-108,house.z)
    chord=outside("portable_monochord",model("portable-monochord"),ebonised,house.x,-108,house.z)
    bridge=outside("monochord_moving_bridge",model("monochord-bridge"),flat,house.x,-108,house.z)
    poise=outside("monochord_counterweight",model("monochord-poise"),flat,house.x,-108,house.z)
    local mx,mz=hx+4.8,hz-1.4
    outside("lunar_staff",model("lunar-staff"),flat,mx,-8,mz)
    rule=outside("rotating_shadow_rule",model("shadow-rule"),flat,mx,-8,mz)
    jaw=outside("sliding_rule_marker",model("shadow-jaw"),metal,mx,-8,mz)
    shadow=outside("lunar_cast_shadow",cube,{color={.062,.079,.105,1},roughness=.99,cast_shadow=false},mx,-18,mz)

    for i = 1, 25 do
        local side = i % 2 == 0 and -1 or 1
        local x = side * (13 + pick(170) * 0.14)
        local z = -4.5 - pick(53)
        if z > -14 or z < -19 then
            outside("scots_fir_" .. i, model("winter-fir"), flat, x, -8, z,
                pick(360), 0.74 + pick(36) * 0.018)
            trunks[#trunks + 1] = {x, z}
        end
    end
    for _, p in ipairs({{-9.4,-12.2}, {8.8,-13.0}, {10.5,-12.2}, {-15.3,-23.2}, {8.0,-55.2}}) do
        trunks[#trunks + 1] = p
    end
    for i = 1, 60 do
        local h = 4 + pick(30) * 0.13
        trees[i] = {x = (pick(220) - 110) * 0.75, y = -8,
            z = -68 - pick(12), w = h * 0.65, h = h}
    end
    for i = 1, 12 do
        local z = i % 2 == 0 and -13 or -20.3
        outside("voxel_snowbank_" .. i, drift, {roughness = 0.96},
            (i - 6) * 4.25 + pick(4) * 0.19, -8, z, pick(20) - 10)
    end
    TowerArt.landmarks = {entrance = landmark(0, -8, 5.9), bridge = landmark(-5, -7.67, -16.5),
        custodian = landmark(gx + 0.88, -8, gz + 2.46), priority_board = landmark(gx-1.46,-8,gz+2.18), specimen = landmark(hx, -8, hz + 0.24),
        scriptorium=landmark(house.x-.24,-8,house.z-.24),moon_staff=landmark(mx,-8,mz),chapel = landmark(chapel_x, -8, chapel_z), village = landmark(0, -8, -33)}
    return TowerArt.landmarks
end

function TowerArt.keeper_injured(down)
    if glassmaker and glassmaker_down~=down then
        glassmaker_down=down
        eng.scene.set_rot_deg(glassmaker,down and -84 or 0,-21,0)
    end
end

function TowerArt.shadow_rule(s)
    if not rule then return end
    local minute=math.floor(s.life.seconds/60)
    local mark=s.scope.moon_cm or 100
    if minute==rule_minute and mark==rule_mark then return end
    rule_minute,rule_mark=minute,mark
    local _,moon=Lunar.field(s)
    local p=TowerArt.landmarks.moon_staff
    local a=math.rad(moon.az)
    local dx,dz=-math.sin(a),math.cos(a)
    eng.scene.set_rot_deg(rule,0,-moon.az,0)
    eng.scene.set_rot_deg(jaw,0,-moon.az,0)
    eng.scene.set_pos(jaw,p.x+dx*mark/100,p.y,p.z+dz*mark/100)
    if moon.shadow and moon.lux>=.010 and Sky.read(s.world,s.life.seconds).altitude<=-6 then
        local long=math.min(4.0,moon.shadow)
        eng.scene.set_rot_deg(shadow,0,-moon.az,0)
        eng.scene.set_scale(shadow,.047,.010,long)
        eng.scene.set_pos(shadow,p.x+dx*long/2,p.y+.048,p.z+dz*long/2)
    else eng.scene.set_pos(shadow,p.x,p.y-10,p.z) end
end

function TowerArt.sight_rule(s)
    local p=TowerArt.landmarks.moon_staff
    local _,moon,mark=Lunar.field(s)
    local a=math.rad(moon.az);local dx,dz=-math.sin(a),math.cos(a)
    local tx,tz=p.x+dx*mark/100,p.z+dz*mark/100
    eng.camera.look_at(tx+dz*.47,p.y+.72,tz-dx*.47,tx,p.y+.041,tz,TowerArt.pocket())
end

local chord_x,chord_y,chord_z=Scriptorium.bench.x,Scriptorium.bench.y,Scriptorium.bench.z
function TowerArt.scribe(s)
    if not scholar then return end
    local c=s.scriptorium
    local home,owner=Scriptorium.resident(s)
    local book=Scriptorium.original(s)
    local x,z,heading,distance=Scriptorium.departure(s)
    local p=s.world.copyhouse
    if x then
        local step=distance*(2*math.pi/.86)
        eng.scene.set_pos(scholar,x,TowerArt.ground(x,z)+.034*math.abs(math.sin(step)),z)
        eng.scene.set_rot_deg(scholar,2,heading,1.8*math.cos(step))
    elseif not last_desk or last_desk.home~=home or last_desk.departing then
        eng.scene.set_pos(scholar,p.x+1.03,home and -7.94 or -108,p.z-1.03)
        eng.scene.set_rot_deg(scholar,0,-18,0)
    end
    if last_desk and home==last_desk.home and book==last_desk.book and c.where==last_desk.where
        and c.length==last_desk.length and c.lever==last_desk.lever then
        last_desk.departing=x~=nil
        return
    end
    if not last_desk then eng.scene.set_mesh(scholar,model(scholar_models[owner.id]),flat) end
    eng.particles.set_rate(scribe_smoke,home and 3 or 0)
    last_desk={home=home,book=book,where=c.where,length=c.length,lever=c.lever,departing=x~=nil}
    eng.scene.set_pos(register,p.x-.35,book and -7.09 or -108,p.z-.84)
    local x,y,z=p.x+.14,-7.09,p.z-.57
    if c.where=="pack" then y=-108
    elseif c.where=="bench" then x,y,z=chord_x,chord_y,chord_z end
    local pocket=c.where=="bench" and 0 or TowerArt.pocket()
    for _,part in ipairs({chord,bridge,poise}) do eng.scene.set_pocket(part,pocket) end
    eng.scene.set_pos(chord,x,y,z);eng.scene.set_pos(bridge,x-.274+c.length/1000,y,z)
    eng.scene.set_pos(poise,x+.272,y+.061,z+.044+.020*c.lever)
end

function TowerArt.sight_chord()
    eng.camera.look_at(chord_x+.005,chord_y+.33,chord_z+.55,chord_x,chord_y+.085,chord_z,0)
end

function TowerArt.guild_seal(first)
    local p=TowerArt.landmarks.priority_board
    if not p or first==nil or guild_seal then return end
    guild_seal=outside("guild_wax_seal",model("guild-seal"),flat,p.x+.23,-6.82,p.z+.083)
end

function TowerArt.wood_stack(count)
    local keeper = TowerArt.landmarks.custodian
    if not keeper then return end
    while #billets > count do eng.scene.despawn(table.remove(billets)) end
    for i = #billets + 1, count do
        local tier = math.floor((i - 1) / 4)
        local across = ((i - 1) % 4 - 1.5) * .088
        local along_x = tier % 2 == 0
        local x = keeper.x - 1.28 + (along_x and across or 0)
        local z = keeper.z - .32 + (along_x and 0 or across)
        billets[i] = entity("seasoned_billet_" .. i, model("parish-billet"), flat,
            x, keeper.y + .046 + .081 * tier, z, (along_x and 0 or 90) + i % 3 - 1)
        eng.scene.set_pocket(billets[i],TowerArt.pocket())
    end
end

function TowerArt.ground(x, z)
    if math.abs(x + 5) <= 1.16 and math.abs(z + 16.5) < 3.98 then
        return -7.815 + 0.15 * math.max(0, math.cos((z + 16.5) * math.pi / 7.62))
    end
    if z > -19 and z < -14 then return -8.64 end
    return -8
end

local room_props = {
    {-3.53, -0.70, 0.59, 1.05}, {3.18, -1.31, 0.56, 1.36},
    {-3.19, 2.31, 0.54, 0.70}, {2.46, 2.35, 0.75, 1.16}, {0, 1.0, 0.37, 0.24},
    {3.36,.46,.34,.55}, {-2.67, -3.57, 0.63, 0.29}, {-1.18, -3.65, 0.40, 0.29}, {1.18, -3.65, 0.40, 0.29}
}

function TowerArt.stream(x,z,margin)
    return z>-19.3 and z< -13.8 and math.abs(x+5)>1.04-margin
end

function TowerArt.walkable(x, z, is_outside, radius, crosses_water)
    local margin = radius or 0.20
    if not is_outside then
        if math.abs(x) > 3.9 - margin or math.abs(z) > 3.84 - margin then return false end
        for _, p in ipairs(room_props) do
            if math.abs(x-p[1]) < p[3]+margin and math.abs(z-p[2]) < p[4]+margin then return false end
        end
        return true
    end
    if math.abs(x) > 48 or z < -70 or z > 15 then return false end
    if math.abs(x) < 4.52 + margin and math.abs(z) < 4.55 + margin then return false end
    if not crosses_water and TowerArt.stream(x,z,margin) then return false end
    for _, p in ipairs(trunks) do
        if (x-p[1])^2 + (z-p[2])^2 < ((p.r or .16)+margin)^2 then return false end
    end
    for _, b in ipairs(buildings) do
        local dx, dz = x-b.x, z-b.z
        if math.abs(b.c*dx - b.s*dz) < b.w+margin and math.abs(b.s*dx + b.c*dz) < b.d+margin then
            return false
        end
    end
    return true
end

function TowerArt.shutters(closed)
    closed=closed==true
    if not current_seed or closed==insulated then return end
    insulated=closed;alignment(closed and 0 or 92);solar_minute=nil
end

function TowerArt.realm_light(color)
    solar_minute=nil
    eng.render.set_light(sunlight,{dir={-.37,-.38,.84},color=color})
end

function TowerArt.solar(world,seconds,force)
    local minute=math.floor(seconds/60)
    if solar_minute==minute and not force then return end
    solar_minute=minute
    local sun=Sky.read(world,seconds)
    local a,h=math.rad(sun.azimuth),math.rad(sun.altitude)
    local direction={-math.sin(a)*math.cos(h),-math.sin(h),math.cos(a)*math.cos(h)}
    local day=math.min(1,math.max(0,(sun.altitude+10)/23))
    local twilight=math.max(0,1-math.abs(sun.altitude+1)/11)
    local moon=Sky.moon(world,seconds,sun)
    -- Perceptual display exposure for dark-adapted eyes. The almanac reports physical lux.
    local moonlight=math.sqrt(moon.lux/.25)*(1-day)
    eng.render.set_sky_fx({sun_dir=direction,sun_size=.00465,stars=(1-day)*(.85-.32*moonlight),
        zenith={.007+.252*day,.013+.337*day,.035+.459*day},
        horizon={.030+.729*day+.16*twilight,.042+.705*day+.07*twilight,.071+.669*day},
        ground={.014+.196*day,.019+.241*day,.033+.267*day},sun_glow=.71*day,clouds=.33,
        cloud_color={.043+.667*day,.058+.692*day,.093+.687*day}})
    eng.render.set_retro({fog_color={.032+.440*day+.021*moonlight,.044+.484*day+.033*moonlight,
        .073+.508*day+.050*moonlight}})
    local light
    if sun.altitude>0 then
        local brightness=.42+2.01*day
        light={dir=direction,color={brightness*(1+.21*twilight),brightness*.91,brightness*(1.02-.17*twilight)}}
    else
        local az,alt=math.rad(moon.az),math.rad(moon.alt)
        light={dir={-math.sin(az)*math.cos(alt),-math.sin(alt),math.cos(az)*math.cos(alt)},
            color={.40*moonlight,.47*moonlight,.63*moonlight}}
    end
    eng.render.set_light(sunlight,light);eng.render.set_light(parish_sun,light)
    local transmission=insulated and .09 or 1
    eng.render.set_light(daylight,{color={(.055+1.155*day+.18*moonlight)*transmission,
        (.078+1.552*day+.24*moonlight)*transmission,(.13+1.78*day+.32*moonlight)*transmission}})
end

function TowerArt.update(lit, time, water_fraction, ice_share)
    if last_fire ~= lit then
        eng.particles.set_rate(flame, lit and 27 or 0)
        eng.particles.set_rate(smoke, lit and 8 or 0)
        eng.particles.set_rate(sparks, lit and 5 or 0)
        last_fire = lit
    end
    local flicker = lit and 1.0 + 0.085 * math.sin(time * 9.3) + 0.057 * math.sin(time * 14.8) or 0
    flame_frame = math.floor(time * 9) % 6 + 1
    eng.render.set_light(hearth_light, {color = {5.8*flicker, 2.19*flicker, 0.62*flicker}})
    local level = math.max(0, math.min(1, water_fraction or 0))
    if level > 0 then
        local height = 0.572 + 0.225*level
        if not pot_surface then
            pot_surface = entity("hearth_water", liquid, water, -3.48, height, -0.73)
        end
        eng.scene.set_pos(pot_surface, -3.48, height, -0.73)
        local radius = 0.13 + 0.064*level
        eng.scene.set_scale(pot_surface, radius, 0.010, radius)
        if (ice_share or 0)>0 then
            if not pot_ice then pot_ice=entity("hearth_ice",liquid,ice,-3.48,height+.009,-.73) end
            local ice_radius=radius*math.sqrt(ice_share)
            eng.scene.set_scale(pot_ice,ice_radius,.013,ice_radius)
            eng.scene.set_pos(pot_ice,-3.48,height+.009,-.73)
        end
    elseif pot_surface then
        eng.scene.despawn(pot_surface)
        pot_surface = nil
    end
    if pot_ice and (level==0 or (ice_share or 0)<=0) then
        eng.scene.despawn(pot_ice);pot_ice=nil
    end
end

function TowerArt.draw()
    if last_fire then
        eng.render.draw_sprite(-3.43, 0.30, -0.84, 0.61, 0.62, flames[flame_frame], 1, 0.66, 0.43, 0, true)
        eng.render.draw_sprite(-3.44, 0.29, -0.55, 0.42, 0.47, flames[(flame_frame + 2) % 6 + 1], 1, 0.58, 0.39, 0, true)
    end
    for _, tree in ipairs(trees) do
        eng.render.draw_sprite(tree.x,tree.y,tree.z,tree.w,tree.h,fir_sprite,1,1,1,TowerArt.pocket())
    end
end
