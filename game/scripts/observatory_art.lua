-- MIT. The two brass verniers and the star within the field have independent positions.
ObservatoryArt={}
local x,y,z=-1.18,.71,-3.61
local stand,hour_hand,decl_hand,point,star_texture
local key_time,key_hour,key_dec,key_shutter,celestial
local function object(name,mesh,material,px,py,pz)
    local id=eng.scene.spawn(name)
    eng.scene.set_mesh(id,mesh,material);eng.scene.set_pos(id,px,py,pz)
    return id
end

function ObservatoryArt.build()
    if stand then return end
    local texture=eng.asset.load_texture("assets/textures/tower-atlas.png",true)
    star_texture=eng.asset.load_texture("assets/textures/sight-star.png",true)
    local frame=eng.asset.load_mesh("assets/meshes/sidereal-sight.glb")
    local needle=eng.asset.load_mesh("assets/meshes/sidereal-needle.glb")
    assert(texture>0 and star_texture>0 and frame>0 and needle>0,"Missing equatorial sight")
    local brass={tex=texture,roughness=.43,metallic=.28,cast_shadow=true}
    stand=object("equatorial_star_sight",frame,brass,x,y,z)
    hour_hand=object("hour_circle_pointer",needle,brass,x-.154,y+.15,z+.052)
    decl_hand=object("declination_pointer",needle,brass,x+.154,y+.15,z+.052)
    point=object("star_in_eyepiece",eng.asset.sphere(.01,6,8),
        {color={.85,.94,1,1},emissive={1.4,1.7,2.15},cast_shadow=false},x,-100,z)
    eng.scene.set_scale(point,.28,.28,.10)
end

function ObservatoryArt.sync(s)
    if not s or s.life.dead or not s.scope then
        if celestial then eng.scene.set_pos(point,x,-100,z) end
        celestial=nil;key_time=nil;return
    end
    local a=s.scope
    local stamp=math.floor(s.life.seconds*2)
    local hour=Observatory.hour(s)
    if celestial and stamp==key_time and a.hour==key_hour and a.dec==key_dec and s.life.shutters==key_shutter then return end
    key_time,key_hour,key_dec,key_shutter=stamp,a.hour,a.dec,s.life.shutters
    celestial=Observatory.sight(s)
    eng.scene.set_rot_deg(hour_hand,0,0,-hour)
    eng.scene.set_rot_deg(decl_hand,0,0,-a.dec)
    if celestial.dark and celestial.alt>0 and not s.life.shutters and celestial.error<=6 then
        local factor=.080/math.tan(math.rad(6))
        eng.scene.set_pos(point,x+factor*math.tan(math.rad(celestial.west)),
            y+.312+factor*math.tan(math.rad(celestial.north)),z+.023)
    else eng.scene.set_pos(point,x,-100,z) end
end

function ObservatoryArt.look()
    eng.camera.look_at(x-.006,y+.328,z+.36,x-.038,y+.293,z+.019)
end

function ObservatoryArt.sky(s,ui)
    if not s or not celestial or not celestial.dark or celestial.alt<=0 then return end
    local az,alt=math.rad(celestial.az),math.rad(celestial.alt)
    local horizontal=82*math.cos(alt)
    local eye_y=s.outside and TowerArt.ground(ui.x,ui.z)+1.62 or 1.62
    eng.render.draw_sprite(ui.x+horizontal*math.sin(az),eye_y+82*math.sin(alt),ui.z-horizontal*math.cos(az),
        .94,.94,star_texture,1,1,1,TowerArt.view_pocket(s),true)
end
