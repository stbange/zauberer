-- SPDX-License-Identifier: MIT
-- The scene consumes the same saved target and effect state as the simulation.
local art,magic=FieldMagicArt,FieldMagic
art.scene(nil,{})
local entities,emitters={},{}
local next_id=0
local function id() next_id=next_id+1;return next_id end
local fog,cloud
eng.asset.box=id;eng.asset.sphere=id;eng.asset.cylinder=id
eng.asset.load_mesh=function(path) assert(path=="assets/meshes/silverplate-fox.glb");return id() end
eng.asset.load_texture=function(path,nearest) assert(path=="assets/textures/tower-masonry.png" and nearest);return id() end
eng.scene.spawn=function(name) local n=id();entities[n]={name=name};return n end
eng.scene.despawn=function(n) assert(entities[n]);entities[n]=nil end
eng.scene.set_mesh=function(n,shape,paint) assert(shape>0 and paint.color);entities[n].paint=paint end
eng.scene.set_pos=function(n,x,y,z) entities[n].x,entities[n].y,entities[n].z=x,y,z end
eng.scene.set_rot_deg=function(n,x,y,z) entities[n].pitch=x end
eng.scene.set_scale=function(n,x,y,z) entities[n].size={x,y,z} end
eng.scene.set_pocket=function(n,k) entities[n].pocket=k end
eng.render.set_retro=function(p) fog=p.fog_density end
eng.render.set_sky_fx=function(p) cloud=p.clouds end
eng.particles={create=function() local n=id();emitters[n]={rate=0};return n end,
    set_rate=function(n,value) emitters[n].rate=value end,set_pos=function(n,x,y,z) emitters[n].y=y end}
local function named(name)
    for _,entity in pairs(entities) do if entity.name==name then return entity end end
end
local s=Campaign.birth(51,"rescue","comfort",{read=function()end})
s.outside=true
local x,z=magic.habitat(s)
s.x,s.z,s.yaw=x,z+3,0
local ui={x=s.x,z=s.z,elapsed=0}
art.scene(s,ui);assert(named("quarry_fox").pocket==2 and named("quarry_fox").paint.tex)
local a=magic.look(s,magic.entries.fireball)
magic.apply(s,magic.entries.fireball,a)
art.scene(s,ui);ui.elapsed=.24;art.scene(s,ui)
local fire=named("field_spell");assert(fire.paint.emissive[1]==3 and fire.z<s.z)
ui.elapsed=1;art.scene(s,ui);assert(not named("field_spell"))
magic.apply(s,magic.entries.lightning_bolt,a);art.scene(s,ui)
assert(named("field_spell").size[3]>2)
magic.apply(s,magic.entries.deep_fog);magic.apply(s,magic.entries.raise_an_overcast_sky)
magic.apply(s,magic.entries.snowfall);magic.apply(s,magic.entries.call_a_brief_shower);art.scene(s,ui)
assert(fog>.02 and cloud>.65)
local count=0;for _,e in pairs(emitters) do assert(e.rate>0);count=count+1 end;assert(count==2)
magic.apply(s,magic.entries.door_demon);art.scene(s,ui)
assert(named("commanded_spirit").paint.emissive[1]==1 and named("demon_horn"))
magic.apply(s,magic.entries.clockwork_servant);art.scene(s,ui);assert(named("clockwork_servant") and not named("demon_horn"))
magic.apply(s,magic.entries.animate_a_stone_fox);art.scene(s,ui)
assert(named("summoned_stone_animal").paint==named("quarry_fox").paint)
magic.apply(s,magic.entries.flying_carpet);art.scene(s,ui);assert(named("enchanted_carpet") and not named("summoned_stone_animal"))
assert(Campaign.act(s,"field_magic.order","mount")=="field_ordered")
assert(magic.motion(s,.25))
art.scene(s,ui);assert(named("enchanted_carpet").y>-8)
s.x=x+7;ui.x=s.x
assert(Campaign.act(s,"field_magic.ring",1)=="field_ring_set");art.scene(s,ui)
assert(named("chalk_seat") and named("chalk_edge") and named("chalk_glyph") and named("chalk_arrow"))
Campaign.spend(s,1500);ui.elapsed=2;art.scene(s,ui)
assert(fog==.003 and not named("enchanted_carpet"))
for _,e in pairs(emitters) do assert(e.rate==0) end
art.scene(nil,ui);assert(not next(entities))
