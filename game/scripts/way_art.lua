-- SPDX-License-Identifier: MIT
-- The letter, three movable things and attendant occupy the same surveyed space as the mage.
WayArt={}
local figures,resources={},{}
local atlas,table_key,trace_key,actor,actor_shape,actor_space
local old_x,old_z,following,key_scene,old_angle,stair_direction
local point,house_point,points_for,house,house_model
local cx,cy,cz=0,-3.04,-3.43

local function shape(name)
    if not resources[name] then
        resources[name]=eng.asset.load_mesh("assets/meshes/"..name..".glb")
        assert(resources[name]>0,"Missing threshold artwork "..name)
    end
    return resources[name]
end

local function material(bright)
    atlas=atlas or eng.asset.load_texture("assets/textures/tower-atlas.png",true)
    return {tex=atlas,roughness=.66,metallic=bright and -1 or 0,emissive=bright and {.095,.24,.18} or nil,cast_shadow=not bright}
end

local function place(name,model,x,y,z)
    local id=eng.scene.spawn(name)
    eng.scene.set_mesh(id,shape(model),material(false))
    eng.scene.set_pocket(id,StairArt.pocket());eng.scene.set_pos(id,x,y,z)
    return id
end

function WayArt.seat(n,facing)
    local a=math.rad((facing-1)*90+(n-1)*120)
    return cx+.172*math.sin(a),cz-.172*math.cos(a)
end

local function altar(s)
    if not s.stair then return end
    if not figures.altar then
        figures.altar=place("travellers_threshold_stone","threshold-stone",cx,cy,cz)
        figures.rose=place("movable_threshold_rose","threshold-rose",cx,cy+.016,cz)
        figures.trace=place("answer_in_the_chalk","threshold-trace",cx,-400,cz)
        for _,v in ipairs(Waypact.tokens) do figures[v]=place("way_counter_"..v,"way-"..v,cx,cy,cz) end
    end
    local w=s.waypact
    local trace=(w.answered or w.bond) and w.art or ""
    if trace~=trace_key then
        local mat=material(false);mat.emissive=trace=="summon" and {1.27,.64,.13} or {.23,.83,1.15}
        eng.scene.set_mesh(figures.trace,shape("threshold-trace"),mat)
        eng.scene.set_pos(figures.trace,cx,trace~="" and cy+.043 or -400,cz);trace_key=trace
    end
    local setting=w.bearing..table.concat(w.sockets,"/")
    if setting==table_key then return end
    table_key=setting
    eng.scene.set_rot_deg(figures.rose,0,-(w.bearing-1)*90,0)
    eng.scene.set_rot_deg(figures.trace,0,-(w.bearing-1)*90,0)
    for i,v in ipairs(Waypact.tokens) do
        local x,z=cx+(i-2)*.09+.34,cz+.155
        for j,item in ipairs(w.sockets) do if v==item then x,z=WayArt.seat(j,w.bearing) end end
        eng.scene.set_pos(figures[v],x,cy+.047,z)
    end
end

local function follow(s,ui)
    if s.stair then
        local a=s.stair.angle
        if old_angle and math.abs(a-old_angle)>.00001 then stair_direction=a>old_angle and 1 or -1 end
        old_angle=a
        local at=math.max(0,math.min(Stair.turn,a-.22*(stair_direction or 1)))
        local x,z=Stair.point(at,2.12)
        return x,Stair.floor(at),z,StairArt.pocket()
    end
    old_angle=nil
    if Overland.active(s) then
        local x,z=ui.x+1.1,ui.z+.4
        if not Overland.clear(s,x,z,.15) then x,z=ui.x,ui.z end
        return x,Overland.height(s,x,z),z,OverlandArt.pocket()
    end
    local region=s.field.kind~="valley"
    local key=region and RealmArt.points or s.outside and "yard" or "chamber"
    if key_scene~=key then following=nil;old_x=nil end
    if old_x then
        local dx,dz=ui.x-old_x,ui.z-old_z;local d=math.sqrt(dx*dx+dz*dz)
        if d>.0001 then following={-1.14*dx/d+.42*dz/d,-1.14*dz/d-.42*dx/d} end
    end
    key_scene,old_x,old_z=key,ui.x,ui.z
    local offset=following or {.90,.42}
    for _,v in ipairs({offset,{-.72,.36},{.44,-.64},{0,0}}) do
        local x,z=ui.x+v[1],ui.z+v[2]
        local clear=region and RealmArt.walkable(x,z,.15) or not region and TowerArt.walkable(x,z,s.outside,.15)
        if clear then
            local y=region and RealmArt.ground(x,z) or s.outside and TowerArt.ground(x,z) or 0
            return x,y,z,TowerArt.view_pocket(s)
        end
    end
    return ui.x,region and RealmArt.ground(ui.x,ui.z) or s.outside and -8 or 0,ui.z,TowerArt.view_pocket(s)
end

local function household(s,ui)
    local duty=s and not s.life.dead and (s.works.invited and "invited" or s.works.contract>0 and s.works.term)
    if not duty then
        if house then eng.scene.despawn(house);house=nil;house_model=nil end
        house_point=nil;return
    end
    local x,z
    if duty=="invited" then x,z=1.53,-2.10 elseif duty=="water" then x,z=2.34,-.76 else x,z=-2.47,-.03 end
    if not house then house=eng.scene.spawn("household_keeper") end
    local model="way-keeper-"..s.world.spirit
    if model~=house_model then eng.scene.set_mesh(house,shape(model),material(true));house_model=model end
    eng.scene.set_pos(house,x,.010*math.sin(ui.elapsed*2.1),z)
    eng.scene.set_rot_deg(house,0,math.deg(math.atan2(ui.x-x,ui.z-z)),0)
    house_point=not s.stair and not s.outside and s.field.kind=="valley" and {"house_keeper",x,z} or nil
end

function WayArt.sync(s,ui)
    local kind
    household(s,ui)
    points_for=s
    if s and not s.life.dead then
        altar(s)
        local w=s.waypact
        if w.answered and w.art=="summon" then kind="audience"
        elseif w.bond then kind=w.bond.art=="summon" and "guide" or "waylight" end
    end
    if not kind then
        if actor then eng.scene.despawn(actor);actor=nil;actor_shape=nil;actor_space=nil end
        point=nil;old_x=nil;key_scene=nil;old_angle=nil;return
    end
    local x,y,z,space,present
    if kind=="guide" or kind=="waylight" then
        x,y,z,space=follow(s,ui);present=true
    else x,y,z,space=.63,-3.69,-2.70,StairArt.pocket();present=s.stair~=nil end
    if not actor then actor=eng.scene.spawn("parish_keeper") end
    local model=kind=="waylight" and "way-light" or "way-keeper-"..s.world.spirit
    if model~=actor_shape then eng.scene.set_mesh(actor,shape(model),material(true));actor_shape=model end
    if space~=actor_space then eng.scene.set_pocket(actor,space);actor_space=space end
    local sway=.012*math.sin(ui.elapsed*2.3)
    eng.scene.set_pos(actor,x,y+sway,z)
    eng.scene.set_rot_deg(actor,0,math.deg(math.atan2(ui.x-x,ui.z-z)),0)
    point=present and {kind=="waylight" and "waylight" or "road_companion",x,z} or nil
end

function WayArt.inspect(s)
    if s.waypact.answered and s.waypact.art=="summon" then
        eng.camera.look_at(-.58,-2.69,-2.34,.49,-3.08,-2.84,StairArt.pocket())
    else eng.camera.look_at(.22,-2.46,-2.86,.005,-3.017,-3.40,StairArt.pocket()) end
end

function WayArt.landmark(s)
    if s==points_for then return point,house_point end
end
