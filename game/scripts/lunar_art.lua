-- MIT. The painted volvelle and the distant sky use the same illuminated hemisphere.
LunarArt={}
local disc,albedo,sky,face
local last_time,last_world,shown,sky_pocket
local x,y,z=.84,.96,-3.61
local function object(name,mesh,mat,px,py,pz)
    local id=eng.scene.spawn(name)
    eng.scene.set_mesh(id,mesh,mat);eng.scene.set_pos(id,px,py,pz)
    return id
end

function LunarArt.build()
    if sky then return end
    disc=eng.asset.load_mesh("assets/meshes/lunar-disc.glb")
    albedo=eng.asset.load_texture("assets/textures/lunar-basins.png",true)
    local frame=eng.asset.load_mesh("assets/meshes/lunar-volvelle.glb")
    local atlas=eng.asset.load_texture("assets/textures/tower-atlas.png",true)
    assert(disc>0 and albedo>0 and frame>0 and atlas>0,"Missing lunar volvelle")
    object("brass_lunar_volvelle",frame,{tex=atlas,roughness=.47,metallic=.26},x,y,z)
    face=object("painted_lunar_phase",disc,{tex=albedo,cast_shadow=false},x,-480,z+.008)
    eng.scene.set_scale(face,.24,.24,.24)
    sky=object("winter_moon",disc,{tex=albedo,cast_shadow=false},0,-480,0)
    local diameter=2*240*math.tan(math.rad(.26))
    eng.scene.set_scale(sky,diameter,diameter,diameter)
end

function LunarArt.sync(s,ui)
    if not s or s.life.dead or s.field.kind=="realm" then
        if shown then eng.scene.set_pos(sky,0,-480,0) end
        if last_world then eng.scene.set_pos(face,x,-480,z+.008) end
        last_world=nil;shown=false;return
    end
    local minute=math.floor(s.life.seconds/60)
    if last_time~=minute or last_world~=s.world then
        if not last_world then eng.scene.set_pos(face,x,y,z+.008) end
        last_time,last_world=minute,s.world
        local sun=Sky.read(s.world,s.life.seconds)
        local moon=Sky.moon(s.world,s.life.seconds,sun)
        LunarArt.reading=moon
        local light={moon.right,moon.up,moon.front}
        -- forward.frag reserves metallic -2 for a sky disc and -3 for its instrument diagram.
        eng.scene.set_mesh(face,disc,{tex=albedo,metallic=-3,emissive=light,roughness=0})
        eng.scene.set_mesh(sky,disc,{tex=albedo,metallic=-2,emissive=light,
            roughness=math.min(1,math.max(0,(sun.altitude+8)/20))})
        eng.scene.set_rot_deg(sky,moon.alt,-moon.az,0)
        if moon.alt<=0 then eng.scene.set_pos(sky,0,-480,0) end
        shown=moon.alt>0
    end
    if shown then
        local pocket=TowerArt.view_pocket(s)
        if sky_pocket~=pocket then eng.scene.set_pocket(sky,pocket);sky_pocket=pocket end
        local moon=LunarArt.reading
        local az,h=math.rad(moon.az),math.rad(moon.alt)
        local distance=240*math.cos(h)
        local floor=s.field.kind~="valley" and RealmArt.ground(ui.x,ui.z) or s.outside and TowerArt.ground(ui.x,ui.z) or 0
        eng.scene.set_pos(sky,ui.x+distance*math.sin(az),floor+1.62+240*math.sin(h),ui.z-distance*math.cos(az))
    end
end

function LunarArt.look_sky(s,ui)
    local v=Sky.moon(s.world,s.life.seconds)
    local a,h=math.rad(v.az),math.rad(math.max(0,v.alt))
    local y=TowerArt.ground(ui.x,ui.z)+1.62
    eng.camera.look_at(ui.x,y,ui.z,ui.x+math.sin(a)*math.cos(h),y+math.sin(h),ui.z-math.cos(a)*math.cos(h),TowerArt.view_pocket(s))
end

function LunarArt.look()
    eng.camera.look_at(x-.002,y+.012,z+.40,x,y,z,0)
end
