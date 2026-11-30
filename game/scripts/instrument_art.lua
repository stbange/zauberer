-- SPDX-License-Identifier: MIT
-- The slate, glassware and fittings are authored in metres. The campaign owns
-- their contents. This module only reads them to position the working parts.
InstrumentArt = {}

local root = "assets/workbench/"
local meshes, objects, chalk = {}, {}, {}
local paint, hardware, glass, wilted, flame_paint, stroke, previous, last_lit, last_stroke, last_cut, drip_at
local circuit = {color={0.042,0.38,0.30,1}, emissive={0.014,0.82,0.56}, roughness=0.29, cast_shadow=false}
local impression = {color={.84,.40,.065,1},emissive={1.1,.43,.04},roughness=.85,cast_shadow=false}
local glyphs = {source=true, gate=true, ["return"]=true}
local pewter={color={.23,.24,.22,1},metallic=.60,roughness=.47,cast_shadow=true}
local chalk_line = {color={.80,.77,.61,1},roughness=.95,cast_shadow=false}
local cx, cz, dial_size = Circle.tower_x, Circle.tower_z, 1.36
local seat_z = {-1.90, -1.52}
local fluid = {
    water = {color={0.10,0.38,0.41,0.92}, roughness=0.16, emissive={0.006,0.027,0.033}, cast_shadow=false},
    liquor = {color={0.53,0.22,0.037,0.96}, roughness=0.18, emissive={0.052,0.014,0.001}, cast_shadow=false},
    heads = {color={0.13,0.45,0.47,0.94}, roughness=0.13, emissive={0.013,0.060,0.088}, cast_shadow=false},
    tails = {color={0.42,0.33,0.12,0.94}, roughness=0.16, emissive={0.044,0.024,0.003}, cast_shadow=false},
    mixed = {color={0.41,0.22,0.34,0.94}, roughness=0.14, emissive={0.045,0.009,0.036}, cast_shadow=false},
    residue = {color={0.24,0.16,0.08,0.97}, roughness=0.31, emissive={0.01,0.004,0}, cast_shadow=false},
    clear = {color={0.07,0.35,0.65,0.95}, roughness=0.12, emissive={0.009,0.091,0.21}, cast_shadow=false}
}

local function mesh(name)
    if not meshes[name] then
        meshes[name] = eng.asset.load_mesh(root .. name .. ".glb")
        assert(meshes[name] > 0, "Missing apparatus model " .. name)
    end
    return meshes[name]
end

local function texture(name)
    local id = eng.asset.load_texture(root .. name .. ".png", true)
    assert(id > 0, "Missing apparatus texture " .. name)
    return id
end

-- Keep records while a visible part exists. Ordinary idle frames submit no
-- new transforms. An empty flask has no water entity or degenerate scale.
local function place(key, shape, material, x, y, z, yaw, sx, sy, sz, pitch)
    local p = objects[key]
    if not p then
        p = {id=eng.scene.spawn("apparatus_" .. key)}
        objects[key] = p
    end
    if p.material ~= material or p.shape ~= shape then
        eng.scene.set_mesh(p.id, mesh(shape), material)
        p.shape, p.material = shape, material
    end
    if p.x ~= x or p.y ~= y or p.z ~= z then
        eng.scene.set_pos(p.id, x, y, z)
        p.x, p.y, p.z = x, y, z
        p.display_y=y
    end
    yaw, pitch = yaw or 0, pitch or 0
    if p.yaw ~= yaw or p.pitch ~= pitch then
        eng.scene.set_rot_deg(p.id, pitch, yaw, 0)
        p.yaw, p.pitch = yaw, pitch
    end
    sx, sy, sz = sx or 1, sy or 1, sz or 1
    if p.sx ~= sx or p.sy ~= sy or p.sz ~= sz then
        eng.scene.set_scale(p.id, sx, sy, sz)
        p.sx, p.sy, p.sz = sx, sy, sz
    end
end

local function remove(key)
    if objects[key] then
        eng.scene.despawn(objects[key].id)
        objects[key] = nil
    end
end

function InstrumentArt.build()
    if paint then return end
    local atlas = texture("surface-atlas")
    paint = {tex=atlas, roughness=0.77, cast_shadow=true}
    wilted = {tex=atlas,color={.72,.55,.28,1},roughness=.92,cast_shadow=true}
    hardware = {tex=atlas, metallic=0.58, roughness=0.40, cast_shadow=true}
    glass = {color={0.66,0.84,0.82,0.19}, roughness=0.11, cast_shadow=false}
    flame_paint = {color={0.97,0.47,0.06,1}, emissive={1.75,0.51,0.033}, cast_shadow=false}
    for _, sign in ipairs({"circle-chalk", "glyph-source", "glyph-gate", "glyph-return"}) do
        local tex = texture(sign)
        chalk[sign] = {
            {tex=tex, color={1,1,1,1}, roughness=0.95, emissive={0,0,0}, cast_shadow=false},
            {tex=tex, color={0.20,0.72,0.68,1}, roughness=0.88,
             emissive={0.018,0.60,0.46}, cast_shadow=false},
            {tex=tex, color=impression.color,emissive=impression.emissive,roughness=.85,cast_shadow=false}
        }
    end
    place("bench", "bench-fittings", paint, 0, 0, 0)
    place("glass", "vessels", glass, 0, 0, 0)
    for i,z in ipairs(seat_z) do
        place("gauge_"..i,"receiver-gauge",paint,2.735,1.026,z)
    end
    place("glass_rack","glass-rack",paint,2.70,.968,-1.0)
    place("measuring_stop","measuring-stopcock",hardware,2.95,1.15,-1.543)
    place("serving_stand","serving-stand",paint,-2.88,.883,1.82)
    place("serving_glass","liquid-column",glass,-2.912,.934,1.753,0,.046,1.23,.046)
    place("slate", "slate-dial", paint, cx, 0.003, cz)
    place("bellows_stool", "bellows-stool", paint, -3.34, 0, 0.14, 28)
    place("bellows_foot", "bellows-foot", paint, -3.34, 0.216, 0.14, 28)
    InstrumentArt.sync(nil, 0)
end

-- The bore has near-vertical sides over the working range, so the height
-- follows V = pi*r*r*h. One kilogram of this dilute liquid occupies 0.001 m³.
local function contents(key, x, y, z, radius, capacity_height, mass, material)
    if mass and mass > 0 then
        local depth = math.min(capacity_height, mass * 0.001 / (math.pi * radius * radius))
        -- The rounded base can hold a meniscus shallower than the engine's
        -- transform warning threshold. This mesh is one tenth metre tall.
        place(key, "liquid-column", material, x, y, z, 0, radius, math.max(0.005, depth*10), radius)
    else
        remove(key)
    end
end

local function circle(s)
    local bearing = ((s and s.facing or 1) - 1) % 4
    local live = s and s.life and (s.life.ritual_seconds or 0) > 0
    local slate=s and s.slate
    local steps=slate and slate.impression
    -- A working anchor in a pre-impression checkpoint already has a closed circuit.
    if steps==nil then steps=live and 6 or 0 end
    steps=steps or 0
    local conducting=live and steps==6
    local style=conducting and 2 or 3
    local nodes=slate and Circle.nodes(s)
    local ox,oz=cx+(slate and slate.x/1000 or 0),cz+(slate and slate.z/1000 or 0)
    place("chalk", "chalk-plane", chalk["circle-chalk"][conducting and 2 or 1], ox, 0.037, oz, -bearing*90, dial_size, 1, dial_size)
    for i = 1, 3 do
        local sign = s and s.circle and s.circle[i]
        local key = "glyph_" .. i
        if glyphs[sign] then
            local angle = bearing*90 + (i-1)*120
            local r = dial_size*0.5*0.59
            local x = cx + r*math.sin(math.rad(angle))
            local z = cz - r*math.cos(math.rad(angle))
            if nodes then
                x,z=cx+nodes[i].x/1000,cz+nodes[i].z/1000
                angle=nodes[i].angle+(slate.arrows[i]==-1 and 180 or 0)
            end
            place(key, "chalk-plane", chalk["glyph-"..sign][steps>=2*i-1 and style or 1], x, 0.041, z, -angle, 0.211, 1, 0.211)
        else
            remove(key)
        end
        local strip="arc_"..i
        if nodes and slate.joins[i] then
            local a,b=nodes[i],nodes[i%3+1]
            local angle=math.deg(math.atan2(b.x-a.x,b.z-a.z))
            local material=steps>=2*i and (conducting and circuit or impression) or chalk_line
            place(strip,"chalk-plane",material,cx+(a.x+b.x)/2000,.039,cz+(a.z+b.z)/2000,
                angle,.014,1,Circle.side(a,b)/1000)
        else remove(strip) end
    end
    if s and s.tools and s.tools.anchor then
        place("anchor", "anchor", hardware, ox, 0.032, oz, -bearing*90)
    else
        remove("anchor")
    end
    if conducting then
        place("live_circuit", "live-circuit", circuit, ox, 0.032, oz, -bearing*90)
    else
        remove("live_circuit")
    end
end

function InstrumentArt.read_slate()
    if SpellView and SpellView.horizontal and SpellView.horizontal<SpellView.vertical then
        eng.camera.look_at(cx,2.45,cz+.98,cx,.038,cz+.43)
    else
        eng.camera.look_at(cx-.74,1.64,cz+1,cx-.74,.038,cz)
    end
end

function InstrumentArt.receiver_view(i,base)
    local z=seat_z[i]
    local y=base or 0
    return 2.43,y+1.248,z+.055,2.735,y+1.085,z+.021
end

function InstrumentArt.read_receiver(i,base,pocket)
    local x,y,z,tx,ty,tz=InstrumentArt.receiver_view(i,base)
    eng.camera.look_at(x,y,z,tx,ty,tz,pocket)
end

local cut_colours = {[0]=fluid.heads,[20]=fluid.tails}
local function cut_material(b,r)
    local cut = b and b.cuts and b.cuts[r]
    if cut ~= 3 then return cut==2 and fluid.tails or fluid.heads end
    local late = b.late_kg and b.late_kg[r]
    local share = late and b.collected[r]>0 and late/b.collected[r] or .5
    local step = math.max(0,math.min(20,math.floor(share*20+.5)))
    if not cut_colours[step] then
        local t = step/20
        local tint = {color={0,0,0,.94},emissive={},roughness=.15,cast_shadow=false}
        for band=1,3 do
            tint.color[band] = fluid.heads.color[band]^(1-t) * fluid.tails.color[band]^t
            tint.emissive[band] = (1-t)*fluid.heads.emissive[band] + t*fluid.tails.emissive[band]
        end
        cut_colours[step] = tint
    end
    return cut_colours[step]
end

local function vessels(batch, stage)
    local collected = batch and batch.collected or {}
    local mass = batch and batch.mass or 0
    local material = batch and (batch.water or 0) >= mass and fluid.water or fluid.liquor
    if stage == 3 then
        mass, material = (batch.mixed or 0)-(batch.second_vapour or 0), fluid.mixed
    elseif stage > 0 then
        mass = batch.residue or math.max(0, mass - (collected[1] or 0) - (collected[2] or 0))
        material = fluid.residue
    end
    contents("charge", 2.774, 1.008, -2.435, 0.043, 0.101, mass, material)
    for i = 1, 2 do
        contents("cut_"..i, 2.735, 1.026, seat_z[i], 0.0265, 0.127, collected[i], cut_material(batch,i))
    end
    local blue = stage==4 and (batch.yield or 0) > (batch.mixed or 0)*0.5
    local product=batch and (batch.yield or batch.second_received) or 0
    contents("product", 2.736, 0.997, -0.836, 0.028, 0.099, product, blue and fluid.clear or fluid.mixed)
end

local function measuring_glass(s)
    local m=s and s.lab and s.lab.measure
    local x,y,z,yaw=2.70,.989,-1.0,0
    if m and m.at=="pan" then x,y,z=2.95,1.160,-1.543
    elseif m and m.at=="hand" then
        local a=math.rad(s.yaw)
        local floor=Practice.floor_height(s,s.x,s.z)
        x,y,z,yaw=s.x+.25*math.cos(a)-.38*math.sin(a),floor+1.43,s.z-.25*math.sin(a)-.38*math.cos(a),s.yaw
    end
    place("measure_glass","measuring-glass",glass,x,y,z,yaw)
    place("measure_marks","measuring-graduations",paint,x,y,z,yaw)
    contents("measure_water",x,y+.010,z,.029,.082,m and m.ml/1000,fluid.water)
    local pocket=m and m.at=="hand" and s.stair and StairArt.pocket() or 0
    for _,name in ipairs({"measure_glass","measure_marks","measure_water"}) do
        local p=objects[name]
        if p and (p.pocket or 0)~=pocket then eng.scene.set_pocket(p.id,pocket);p.pocket=pocket end
    end
end

local function station(key,i)
    if key:find("^serving") or key:find("^bellows") then return GreatTower.kitchen end
    if key:find("^crop") or key:find("^seed") or key:find("^sill") or key:find("^test_plate") then return 15 end
    if key=="anchor" or key=="chalk" or key=="slate" or key=="live_circuit"
        or key:find("^glyph") or key:find("^slate_") or key:find("^arc_") then return GreatTower.hall end
    if key:find("^test_") or key=="hood_grip" then return i==6 and 6 or 12 end
    if key:find("^proof_") then return i==6 and 6 or 8 end
    if key:find("^measure") then return i==8 and 8 or 6 end
    return 6
end

local function mount(s)
    local inside=GreatTower.inside(s) and not s.tower.flight
    local active=inside and s.tower.floor
    for key,p in pairs(objects) do
        local holding=s and s.lab and s.lab.measure and s.lab.measure.at=="hand" and
            (key=="measure_glass" or key=="measure_marks" or key=="measure_water")
        local moved=active and (holding or active==station(key,active))
        local pocket=moved and GreatTowerArt.pocket() or holding and s.stair and StairArt.pocket()
            or holding and Overland.active(s) and OverlandArt.pocket() or 0
        local y=p.y+(moved and not holding and GreatTower.base(active) or 0)
        if p.display_y~=y then
            eng.scene.set_pos(p.id,p.x,y,p.z)
            p.display_y=y
        end
        if (p.pocket or 0)~=pocket then
            eng.scene.set_pocket(p.id,pocket)
            p.pocket=pocket
        end
    end
end

local function garden(works)
    for i=1,2 do
        local x=-.72+(i-1)*.57
        place("seed_tray_"..i,"window-seed-tray",paint,x,.733,-3.91)
        place("test_plate_"..i,"dielectric-plate",hardware,3.35,.955,-.30-(i-1)*.22)
        local p=works and works.beds and works.beds[i]
        if p and p.seeded then
            local scale=.20+.80*math.min(12,math.floor(12*p.growth/CraftCatalog.herbs[p.species].threshold))/12
            place("crop_"..i,"living-"..p.species,(p.stress>=3600 or p.frost_h>=.5) and wilted or paint,
                x,.837,-3.91,0,scale,scale,scale)
        else remove("crop_"..i) end
        if p and p.shaded then place("sill_shade_"..i,"sill-shade",paint,x,.733,-3.91)
        else remove("sill_shade_"..i) end
    end
end

local blank_z = -2.115
local function proof_fork(s)
    local p = s and s.lab and s.lab.proof
    if not p or p.where ~= "bench" then
        if not objects.proof_slide then return end
        for _,key in ipairs({"proof_slide","proof_dial","proof_left","proof_right","proof_pointer","proof_well","proof_blank"}) do remove(key) end
        return
    end
    local z = seat_z[p.target] or blank_z
    -- Each prism is four millimetres thick. The optical path runs between its inner faces.
    local gap = p.path_mm / 2000 + .002
    place("proof_slide","proof-slide",paint,2.735,1.026,blank_z)
    place("proof_dial","proof-dial",paint,2.735,1.026,z)
    place("proof_left","proof-prism",paint,2.735,1.026,z-gap)
    place("proof_right","proof-prism",paint,2.735,1.026,z+gap)
    local reading = p.last and p.last.reading or 0
    place("proof_pointer","proof-pointer",paint,2.696,1.261,z,0,1,1,1,-60+.12*reading)
    place("proof_well","liquid-column",glass,2.735,1.023,blank_z,0,.030,.65,.030)
    contents("proof_blank",2.735,1.026,blank_z,.027,.060,.055,fluid.water)
end

function InstrumentArt.proof_view(target,height)
    local z = seat_z[target] or blank_z
    local y=height or 0
    return 2.32,y+1.33,z+.12,2.735,y+1.20,z
end

function InstrumentArt.read_proof(target,base,pocket)
    local x,y,z,tx,ty,tz=InstrumentArt.proof_view(target,base)
    eng.camera.look_at(x,y,z,tx,ty,tz,pocket)
end

function InstrumentArt.sync(s, elapsed)
    elapsed = elapsed or 0
    garden(s and s.works);measuring_glass(s);proof_fork(s)
    local d=s and s.works and s.works.serving
    contents("serving_water",-2.912,.938,1.753,.042,.115,d and d.water,fluid.water)
    if d and d.porridge>0 then place("serving_lid","serving-lid",paint,-2.900,.983,1.891)
    else remove("serving_lid") end
    if d and d.mounted then place("serving_seal","serving-seal",d.armed and circuit or paint,-2.762,.935,1.82)
    else remove("serving_seal") end
    local vessel=Practice.vessel
    place("test_glass","liquid-column",glass,vessel.x,vessel.y,vessel.z,0,.051,1.10,.051)
    contents("test_water",vessel.x,vessel.y+.002,vessel.z,vessel.radius,.105,s and s.kettle and s.kettle.mass,fluid.water)
    if s then
        local hood_x=s.covered and vessel.x or vessel.x+.20
        local hood_height=vessel.height+.008
        place("test_hood","liquid-column",pewter,hood_x,vessel.y,vessel.z,0,.056,hood_height*10,.056)
        place("hood_grip","liquid-column",pewter,hood_x,vessel.y+hood_height,vessel.z,0,.019,.20,.019)
    else remove("test_hood");remove("hood_grip") end
    local closed=s and s.lab and s.lab.clamped
    for _,side in ipairs({-1,1}) do
        local x,z=2.774+side*.030,-2.435-side*.082
        local bearing=side==1 and 0 or 180
        place("vise_post_"..side,"flask-vise-post",hardware,x,1.119,z,bearing)
        place("vise_jaw_"..side,"flask-vise-jaw",hardware,x,1.123,z,bearing+(closed and 0 or 46))
    end
    local batch = s and s.batch
    local stage = batch and batch.stage or 0
    local receiver = batch and batch.receiver == 2 and 2 or 1
    local owns = s and s.tools and s.tools.condenser and not s.carrying_condenser
    local connected = owns and s.connected
    local lit = s and s.life and Lab.fire(s).lit or false
    local works = s and s.works
    local hand = works and (works.stroke_seconds or 0) or 0
    local driven = works and works.linkage and (works.drive_seconds or 0)>0 and (works.cell or 0)>=8
    if s ~= previous then
        stroke, last_cut, drip_at = nil, nil, nil
    elseif (works and works.linkage and hand > (last_stroke or 0)) or (not works and lit and not last_lit) then
        stroke = elapsed
    end
    previous, last_lit, last_stroke = s, lit, hand
    if stroke and (elapsed-stroke >= 1.15 or (works and not works.linkage)) then stroke = nil end
    local compression = 1
    if driven then compression = 0.79 + 0.21*math.cos(elapsed*3.5)
    elseif stroke then compression = 1 - 0.43*math.sin((elapsed-stroke)*math.pi/1.15)^2 end
    place("bellows_leather", "bellows-leather", paint, -3.34, 0.216, 0.14, 28, 1, compression, 1)
    place("bellows_arm", "bellows-arm", paint, -3.34, 0.216, 0.14, 28, 1, compression, 1)
    if works and works.part=="drive" then
        place("drive_frame", "drive-frame", hardware, -3.34, 0.216, 0.14, 28)
        place("drive_wheel", "drive-wheel", hardware, -3.049, 0.311, 0.283, 28, 1, 1, 1,
            driven and math.deg(elapsed*3.5)%360 or 0)
    else
        remove("drive_frame"); remove("drive_wheel")
    end
    place("receiver_marker", "receiver-marker", hardware, 2.735, 1.006, seat_z[receiver])
    if connected then
        place("condenser", "condenser", hardware, 3.06, 1.41, -1.48)
        place("spout", "delivery-spout", hardware, 2.735, 1.27, -1.71, receiver==1 and 180 or 0)
    else
        remove("spout")
        if owns then
            place("condenser", "condenser", hardware, 2.564, 0.908, -2.39, 125)
        else
            remove("condenser")
        end
    end
    if lit and connected and stage > 0 and stage < 4 then
        local flame_height = 0.86+0.08*math.sin(elapsed*13.2)
        place("lamp_flame", "wick-flame", flame_paint, 3.105, 1.118, -2.510, 0, 0.75, flame_height, 0.75)
    else
        remove("lamp_flame")
    end
    local cuts = batch and batch.collected
    local total = cuts and ((cuts[1] or 0) + (cuts[2] or 0)) or 0
    if last_cut and total > last_cut and connected then drip_at = elapsed end
    last_cut = total
    if not connected or not drip_at or elapsed-drip_at >= 1.2 then
        drip_at = nil
        remove("drop")
    else
        local t = ((elapsed-drip_at)*4.5)%1
        place("drop", "wick-flame", fluid.heads, 2.735, 1.222-0.021*t*t, seat_z[receiver], 0, 0.25, 0.16, 0.25)
    end
    vessels(batch, stage)
    circle(s)
    mount(s)
end
