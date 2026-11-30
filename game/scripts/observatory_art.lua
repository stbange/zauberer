-- MIT. The two brass verniers and the star within the field have independent positions.
ObservatoryArt={}
local x,y,z=-1.18,.71,-3.61
local stand,hour_hand,decl_hand,point,star_texture
local key_time,key_hour,key_dec,key_shutter,celestial
local sx,sy,sz,pocket=x,y,z,0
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
        if celestial then eng.scene.set_pos(point,sx,-100,sz) end
        celestial=nil;key_time=nil;return
    end
    local installed=GreatTower.inside(s) and s.tower.floor==16 and not s.tower.flight
    local next_pocket=installed and GreatTowerArt.pocket() or 0
    if pocket~=next_pocket then
        pocket=next_pocket
        sx,sy,sz=x,y,z
        if installed then sx,sy,sz=4,GreatTower.base(16)+1,-4 end
        eng.scene.set_pos(stand,sx,sy,sz)
        eng.scene.set_pos(hour_hand,sx-.154,sy+.15,sz+.052)
        eng.scene.set_pos(decl_hand,sx+.154,sy+.15,sz+.052)
        for _,id in ipairs({stand,hour_hand,decl_hand,point}) do eng.scene.set_pocket(id,pocket) end
        key_time=nil
    end
    local a=s.scope
    local stamp=math.floor(s.life.seconds*2)
    local hour=Observatory.hour(s)
    local shutter=Observatory.shutter(s)
    if celestial and stamp==key_time and a.hour==key_hour and a.dec==key_dec and shutter==key_shutter then return end
    key_time,key_hour,key_dec,key_shutter=stamp,a.hour,a.dec,shutter
    celestial=Observatory.sight(s)
    eng.scene.set_rot_deg(hour_hand,0,0,-hour)
    eng.scene.set_rot_deg(decl_hand,0,0,-a.dec)
    if celestial.dark and celestial.alt>0 and not shutter and celestial.error<=6 then
        local factor=.080/math.tan(math.rad(6))
        eng.scene.set_pos(point,sx+factor*math.tan(math.rad(celestial.west)),
            sy+.312+factor*math.tan(math.rad(celestial.north)),sz+.023)
    else eng.scene.set_pos(point,sx,-100,sz) end
end

function ObservatoryArt.view()
    return sx-.006,sy+.328,sz+.36,sx-.038,sy+.293,sz+.019
end

function ObservatoryArt.look()
    local ex,ey,ez,tx,ty,tz=ObservatoryArt.view()
    eng.camera.look_at(ex,ey,ez,tx,ty,tz,pocket~=0 and pocket or nil)
end

function ObservatoryArt.sky(s,ui)
    if not s or not celestial or not celestial.dark or celestial.alt<=0 then return end
    local az,alt=math.rad(celestial.az),math.rad(celestial.alt)
    local horizontal=82*math.cos(alt)
    local inside=GreatTower.inside(s)
    local floor=inside and GreatTower.height(s,ui.x,ui.z) or s.outside and TowerArt.ground(ui.x,ui.z) or 0
    local view=inside and GreatTowerArt.pocket() or TowerArt.view_pocket(s)
    eng.render.draw_sprite(ui.x+horizontal*math.sin(az),floor+1.62+82*math.sin(alt),ui.z-horizontal*math.cos(az),
        .94,.94,star_texture,1,1,1,view,true)
end
