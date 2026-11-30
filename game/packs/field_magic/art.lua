-- SPDX-License-Identifier: MIT
-- Procedural field-arts shapes and colours are original CC BY 4.0 art.
FieldMagicArt={}
local art=FieldMagicArt
local magic=FieldMagic
local cube,ball,fox_mesh,fx,fox,servant,rain,snow,boundary,spirit_light,carrying_fox,horn_mesh
local fox_binding
local impact_identity,impact_time,sky_key
local palette={heat={1,.19,.035},spark={.37,.72,1},force={.94,.68,.41},frost={.66,.91,1},
    light={1,.86,.36},sound={.69,.49,1},void={.34,.14,.66}}
local stone={color={.47,.46,.43,1},roughness=.94}
local basalt={color={.38,.41,.43,1},roughness=.87,cast_shadow=true}
local copper={color={.73,.46,.22,1},roughness=.53,metallic=.56}
local cloth={color={.24,.36,.45,1},roughness=.94}
local seam={color={.86,.53,.24,1},roughness=.72}

local function mesh(name,shape,material,dimensions)
    local id=eng.scene.spawn(name)
    eng.scene.set_mesh(id,shape,material)
    if dimensions then eng.scene.set_scale(id,unpack(dimensions)) end
    return id
end

local function release(parts)
    if parts then for _,piece in ipairs(parts) do eng.scene.despawn(piece.id) end end
end

local function place(parts,pocket,x,y,z)
    for _,piece in ipairs(parts) do
        eng.scene.set_pocket(piece.id,pocket)
        eng.scene.set_pos(piece.id,x+piece.x,y+piece.y,z+piece.z)
    end
end

local hound_shape={
    {0,.39,0,.28,.33,.77},{0,.51,-.46,.24,.25,.28},{0,.48,-.63,.13,.13,.18},
    {-.08,.68,-.48,.06,.15,.07},{.08,.68,-.48,.06,.15,.07},
    {-.09,.16,-.24,.07,.33,.10},{.09,.16,-.24,.07,.33,.10},
    {-.09,.16,.24,.07,.33,.10},{.09,.16,.24,.07,.33,.10},
    {.06,.37,.62,.15,.16,.57,22},
}
local carpet_shape={{0,.04,0,1.50,.10,2.25},{-.67,.11,0,.065,.035,2.04},
    {.67,.11,0,.065,.035,2.04},{0,.11,-.93,1.25,.035,.075},{0,.11,.93,1.25,.035,.075}}
local machine_shape={{0,.87,0,.46,.64,.27},{0,1.32,0,.26,.29,.23},
    {-.34,.79,0,.13,.57,.16},{.34,.79,0,.13,.57,.16},
    {-.13,.29,0,.17,.57,.17},{.13,.29,0,.17,.57,.17}}

local function shape(name,parts,material,trim)
    local made={}
    for i,form in ipairs(parts) do
        local x,y,z,w,h,d,angle=unpack(form)
        local paint=i==1 and material or trim or material
        local id=mesh(name,cube,paint,{w,h,d})
        if angle then eng.scene.set_rot_deg(id,0,angle,0) end
        made[#made+1]={id=id,x=x,y=y,z=z}
    end
    return made
end

local function ready()
    if cube then return end
    cube=eng.asset.box(1,1,1);ball=eng.asset.sphere(1,8,12)
end

local function stone_fox(name)
    if not fox_mesh then
        fox_mesh=eng.asset.load_mesh("assets/meshes/silverplate-fox.glb")
        basalt.tex=eng.asset.load_texture("assets/textures/tower-masonry.png",true)
        assert(fox_mesh>0 and basalt.tex>0,"Missing stone fox artwork")
    end
    return {{id=mesh(name,fox_mesh,basalt),x=0,y=0,z=0}}
end

local bailiff_mantle
local function bailiff()
    bailiff_mantle=bailiff_mantle or eng.asset.cylinder(.20,.37,1.02,7)
    local wool={color={.22,.15,.13,.94},roughness=.93,emissive={.045,.025,.021}}
    local shadow={color={.09,.069,.064,1},roughness=.95}
    local ember={color={.75,.29,.12,1},emissive={2.1,.46,.12},roughness=.68}
    local brass={color={.71,.51,.20,1},emissive={.15,.079,.012},metallic=.52,roughness=.55}
    local parts={
        {id=mesh("bailiffs_mantle",bailiff_mantle,wool),x=0,y=.68,z=0},
        {id=mesh("bailiffs_hood",ball,wool,{.28,.29,.25}),x=0,y=1.32,z=0},
        {id=mesh("face_in_shadow",ball,shadow,{.18,.15,.19}),x=-.11,y=1.31,z=-.02},
    }
    local fittings=shape("bailiffs_clasps",{{-.22,1.07,0,.046,.095,.081},{-.27,.86,0,.047,.075,.08}},brass)
    local eyes=shape("bailiffs_embers",{{-.247,1.345,-.075,.025,.024,.035},{-.247,1.345,.043,.025,.024,.035}},ember)
    local key=shape("borrowed_key",{{-.42,1.02,.16,.049,.32,.058},{-.42,.88,.205,.052,.06,.141},
        {-.42,1.185,.089,.049,.126,.031},{-.42,1.185,.226,.049,.126,.031},
        {-.42,1.246,.157,.049,.031,.167}},brass)
    for _,group in ipairs({fittings,eyes,key}) do
        for _,part in ipairs(group) do parts[#parts+1]=part end
    end
    return parts
end

local function create_servant(p)
    local school=p.school or magic.entries[p.id].school
    if p.profile=="keykeeper" then return bailiff() end
    if p.profile=="fox" then return stone_fox("summoned_stone_animal") end
    if p.profile=="hound" then return shape("summoned_stone_animal",hound_shape,stone) end
    if p.profile=="carpet" then return shape("enchanted_carpet",carpet_shape,cloth,seam) end
    if school=="artifacts" then return shape("clockwork_servant",machine_shape,copper) end
    local col=palette[magic.profiles[p.profile].medium]
    local painted={color={col[1],col[2],col[3],.62},roughness=.58,emissive=col,cast_shadow=false}
    local body=mesh("commanded_spirit",ball,painted,{.24,.64,.24})
    local crown=mesh("spirit_crown",ball,painted,{.21,.21,.21})
    local parts={{id=body,x=0,y=.71,z=0},{id=crown,x=0,y=1.40,z=0}}
    if school=="demons" then
        horn_mesh=horn_mesh or eng.asset.cylinder(.10,.005,.38,5)
        for _,x in ipairs({-.14,.14}) do
            local horn=mesh("demon_horn",horn_mesh,stone)
            eng.scene.set_rot_deg(horn,-16,0,x*150)
            parts[#parts+1]={id=horn,x=x,y=1.64,z=.02}
        end
    end
    return parts
end

local function impact(s,ui,pocket,current)
    local mark=magic.impact
    if mark and mark.owner~=s then mark=nil;magic.impact=nil end
    if mark~=impact_identity then
        impact_identity=mark;impact_time=ui.elapsed
        if fx then eng.scene.despawn(fx);fx=nil end
        if mark and mark.place==current then
            ready()
            local col=palette[mark.medium]
            local surface={color={col[1],col[2],col[3],1},emissive={col[1]*3,col[2]*3,col[3]*3},cast_shadow=false}
            fx=mesh("field_spell",mark.medium=="spark" and cube or ball,surface)
            eng.scene.set_pocket(fx,pocket)
        end
    end
    if not fx then return end
    local dt=ui.elapsed-impact_time
    if dt>.86 or current~=mark.place then eng.scene.despawn(fx);fx=nil;return end
    local dx,dy,dz=mark.x-mark.from_x,mark.y-mark.from_y,mark.z-mark.from_z
    if mark.medium=="spark" and dt<.24 then
        local flat=math.sqrt(dx*dx+dz*dz)
        eng.scene.set_pos(fx,mark.from_x+.5*dx,mark.from_y+.5*dy,mark.from_z+.5*dz)
        eng.scene.set_rot_deg(fx,-math.deg(math.atan2(dy,flat)),math.deg(math.atan2(dx,dz)),0)
        eng.scene.set_scale(fx,.05,.06,math.sqrt(flat*flat+dy*dy))
    else
        local fraction=mark.medium=="spark" and 1 or math.min(dt/.36,1)
        local span=.13+math.max(0,dt-.35)*(.38+math.abs(mark.extent)*.28)
        eng.scene.set_pos(fx,mark.from_x+fraction*dx,mark.from_y+fraction*dy,mark.from_z+fraction*dz)
        eng.scene.set_scale(fx,span,span,span)
    end
end

local function precipitation(s,ui,pocket,sleet,water)
    local function emitter(is_snow)
        return eng.particles.create({x=ui.x,y=6,z=ui.z,rate=0,life=1.4,spread=is_snow and .57 or .25,
            dir={.06,-1,.03},speed=is_snow and 4 or 10,
            size_start=is_snow and .027 or .015,size_end=.018,
            color_start={.78,.85,.91,.74},color_end={.59,.72,.89,.1}})
    end
    local h=Practice.floor_height(s,ui.x,ui.z)+magic.height(s)+6
    if water>0 and not rain then rain=emitter(false) end
    if sleet>0 and not snow then snow=emitter(true) end
    if rain then eng.particles.set_pos(rain,ui.x,h,ui.z,pocket);eng.particles.set_rate(rain,math.min(70,water*2)) end
    if snow then eng.particles.set_pos(snow,ui.x,h,ui.z,pocket);eng.particles.set_rate(snow,math.min(70,sleet)) end
end

local function climate(s,ui,pocket,where)
    local fog,cloud,wind=magic.weather(s,"fog"),magic.weather(s,"cloud"),magic.weather(s,"wind")
    local frost,smoke=magic.value(s,"frost/"..where),magic.value(s,"ember/"..where)
    local key=(fog~=0 or cloud~=0 or wind~=0 or frost>0 or smoke>0) and table.concat({where,fog,cloud,wind,frost,smoke},"/")
    if key or sky_key then
        local normal=(s.field.kind=="realm" and RealmArt.fog()) or (s.outside and .003 or .0018)
        eng.render.set_retro({fog_density=math.max(.0003,normal+fog*.00025+frost*.00008+smoke*.00014)})
        eng.render.set_sky_fx({clouds=math.max(0,math.min(1,.33+cloud/100)),cloud_speed=.006+wind*.0001})
    end
    sky_key=key
    if s.outside or rain or snow then
        precipitation(s,ui,pocket,math.max(0,magic.weather(s,"snow")),math.max(0,magic.weather(s,"rain")))
    end
end

local chalk={color={.90,.86,.74,1},emissive={.12,.11,.08},roughness=1,cast_shadow=false}
local glyphs={source={{-.06,-.06,.06,.06},{-.06,.06,.06,-.06}},
    gate={{-.07,-.06,.07,-.06},{-.07,-.06,-.07,.06},{.07,-.06,.07,.06}},
    ["return"]={{-.07,-.06,0,.06},{0,.06,.07,-.06},{.07,-.06,-.07,-.06}}}

local function line(parts,pocket,name,x,z,xx,zz,y,width)
    local dx,dz=xx-x,zz-z
    local id=mesh(name,cube,chalk,{width,.012,math.sqrt(dx*dx+dz*dz)})
    parts[#parts+1]={id=id};eng.scene.set_pocket(id,pocket)
    eng.scene.set_pos(id,x+dx*.5,y,z+dz*.5);eng.scene.set_rot_deg(id,0,math.deg(math.atan2(dx,dz)),0)
end

local function ring(s,p,pocket,where)
    local layout=p.ring
    if not layout or layout.place~=where then
        if boundary then release(boundary.pieces);boundary=nil end
        return
    end
    local key=table.concat({layout.x,layout.z,layout.facing,unpack(layout.sockets)},"/")
    if boundary and key==boundary.key then return end
    if boundary then release(boundary.pieces) end
    boundary={key=key,pieces={}};ready()
    local x,z=layout.x,layout.z
    local y=Practice.floor_height(s,x,z)+(s.outside and .068 or .018)
    local points={}
    for i=1,3 do
        local a=(layout.facing-1)*math.pi/2+(i-1)*2*math.pi/3
        local px,pz=x+math.sin(a)*.72,z-math.cos(a)*.72
        points[i]={px,pz}
        local id=mesh("chalk_seat",cube,chalk,{.045,.014,.045})
        boundary.pieces[#boundary.pieces+1]={id=id};eng.scene.set_pocket(id,pocket);eng.scene.set_pos(id,px,y,pz)
        for _,stroke in ipairs(glyphs[layout.sockets[i]] or {}) do
            line(boundary.pieces,pocket,"chalk_glyph",px+stroke[1],pz+stroke[2],px+stroke[3],pz+stroke[4],y,.022)
        end
    end
    for i,point in ipairs(points) do
        local next_point=points[i%3+1]
        line(boundary.pieces,pocket,"chalk_edge",point[1],point[2],next_point[1],next_point[2],y,.027)
    end
    local dx,dz=points[1][1]-x,points[1][2]-z
    for side=-1,1,2 do
        line(boundary.pieces,pocket,"chalk_arrow",x+.37*dx,z+.37*dz,x+.18*dx+side*.11*dz,
            z+.18*dz-side*.11*dx,y,.028)
    end
end

function art.scene(s,ui)
    local p=magic.state(s)
    if not p or s.life.dead then
        magic.impact=nil
        release(fox);release(servant and servant.parts);fox,servant=nil,nil
        release(carrying_fox);carrying_fox=nil
        if fox_binding then eng.scene.despawn(fox_binding);fox_binding=nil end
        if boundary then release(boundary.pieces);boundary=nil end
        if spirit_light then eng.render.set_light(spirit_light,{color={0,0,0}}) end
        if fx then eng.scene.despawn(fx);fx=nil end
        if rain then eng.particles.set_rate(rain,0) end
        if snow then eng.particles.set_rate(snow,0) end
        return
    end
    local pocket=s.stair and StairArt.pocket() or GreatTower.inside(s) and GreatTowerArt.pocket()
        or Overland.active(s) and OverlandArt.pocket() or TowerArt.view_pocket(s)
    local current=magic.place(s)
    local rival_x,rival_z,bound=Civilization.rival_pose(s)
    local binding=false
    if bound and (ui.x-rival_x)^2+(ui.z-rival_z)^2<30^2 then
        ready()
        if not carrying_fox then
            carrying_fox=stone_fox("rivals_stone_fox")
            carrying_fox[#carrying_fox+1]={id=mesh("fox_sample",cube,seam,{.23,.12,.28}),x=0,y=.60,z=.06}
        end
        local x,z=rival_x-.7,rival_z+1
        local y=Practice.floor_height(s,x,z)
        place(carrying_fox,pocket,x,y,z)
        if s.life.seconds<s.civil.rival.depart+128 then
            binding=true
            fox_binding=fox_binding or mesh("fox_binding",cube,
                {color={.65,.88,.76,1},emissive={.25,1.5,1.01},cast_shadow=false})
            local rx,rz=rival_x-.12,rival_z+.15
            local ry=Practice.floor_height(s,rx,rz)+1.07
            local dx,dy,dz=x-rx,y+.60-ry,z-rz
            local flat=math.sqrt(dx*dx+dz*dz)
            eng.scene.set_pocket(fox_binding,pocket)
            eng.scene.set_pos(fox_binding,rx+dx/2,ry+dy/2,rz+dz/2)
            eng.scene.set_rot_deg(fox_binding,-math.deg(math.atan2(dy,flat)),math.deg(math.atan2(dx,dz)),0)
            eng.scene.set_scale(fox_binding,.034,.034,math.sqrt(flat*flat+dy*dy))
        end
    elseif carrying_fox then release(carrying_fox);carrying_fox=nil end
    if not binding and fox_binding then eng.scene.despawn(fox_binding);fox_binding=nil end
    local x,z=magic.habitat(s)
    if x and not bound and (ui.x-x)^2+(ui.z-z)^2<28^2 and magic.person(s,"fox").health>0 then
        ready();fox=fox or stone_fox("quarry_fox")
        place(fox,pocket,x,Practice.floor_height(s,x,z),z)
    elseif fox then release(fox);fox=nil end
    local t=p.servant
    if t and t.place==current then
        if not servant or servant.key~=t.id then
            release(servant and servant.parts);ready();servant={key=t.id,parts=create_servant(t)}
        end
        local sx,sz=t.x+.76,t.z+.62
        if t.riding then sx,sz=ui.x,ui.z end
        local h=Practice.floor_height(s,sx,sz)+(t.riding and magic.height(s)-.1 or 0)
        place(servant.parts,pocket,sx,h,sz)
    elseif servant then release(servant.parts);servant=nil end
    local glow=t and t.place==current and magic.value(s,"servant_light") or 0
    if glow>0 then
        spirit_light=spirit_light or eng.render.add_light({type="point",shadow=false})
        local space=s.stair and "tower_stair" or current=="parish" and "winter_parish" or "world"
        local y=Practice.floor_height(s,t.x,t.z)+1.3
        eng.render.set_light(spirit_light,{pos={t.x+.76,y,t.z+.62},range=2+glow,pocket=space,color={.33*glow,.23*glow,.49*glow}})
    elseif spirit_light then eng.render.set_light(spirit_light,{color={0,0,0}}) end
    if current=="parish" then TowerArt.keeper_injured(magic.person(s,"keeper").health==0) end
    if RealmArt.people then
        for kin,person in pairs(RealmArt.people(s)) do
            RealmArt.person_injured(person,magic.person(s,"traveller_"..kin).health==0)
        end
    end
    impact(s,ui,pocket,current)
    climate(s,ui,pocket,current)
    ring(s,p,pocket,current)
end
