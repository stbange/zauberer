local lamp=assert(Packs.by_id.lamplighter)
local function same(a,b) assert(a==b,tostring(a).." and "..tostring(b)) end
local function near(a,b) assert(math.abs(a-b)<1e-7) end
local function new(seed) return Campaign.birth(seed,"research","comfort",{read=function()end}) end
local s=new(29);local p=s.packs.lamplighter
local a=Packs.law(s,"lamplighter","flash");local b=Packs.law(s,"lamplighter","reading")
local function call(cmd,v,expect)
    local m,n=Campaign.act(s,"lamplighter."..cmd,v);same(m,expect);return n
end
-- Aliases, millimetres versus metres, independent outputs and input costs.
local f={family="heat",target="vessel",targeting="sight",watts=200,reach_mm=6000,onset_s=0,duration_s=5}
local g={family="heat",target="vessel",targeting="sight",power_kw=.2,reach_m=6,onset_min=0,duration_min=5/60,art="new_art"}
same(World.signature(f),World.signature(g))
local reg,key=World.index({f,g});assert(not reg and key==World.signature(f))
g.reach_m=6.001;assert(World.index({f,g}));g.reach_mm=6000;assert(not pcall(World.signature,g))
g.reach_mm=nil;g.reach_m=6.00001;assert(not pcall(World.signature,g))
g.reach_m=-1;assert(not pcall(World.signature,g));g.reach_m=math.huge;assert(not pcall(World.signature,g))
g.reach_m=nil;assert(not pcall(World.signature,g));g.reach_m=6;g.family="heat/more";assert(not pcall(World.signature,g))
local alias={family="illumination",target="lamp",targeting="sight",reach_mm=4000,onset_s=0,duration_min=.5,
    kilolumens=a.lumens/1000,colour_mk=a.colour_k*1000,draw_watts=900,art="ritual"}
same(World.signature(a),World.signature(alias));alias.colour_mk=3000000;assert(World.index({a,alias}))
assert(not pcall(Packs.register,lamp) and not pcall(Packs.register,{id="illegal-path"}))
local old=#s.world.laws
Packs.register({id="fixture",design=function() return {{variant="extra",family="illumination",target="lamp",targeting="sight",
    reach_m=4,onset_s=0,duration_s=30,lumens=a.lumens,colour_k=a.colour_k}} end})
assert(not pcall(Packs.extend,s.world));same(#s.world.laws,old)
Packs.ordered[#Packs.ordered]=nil;Packs.by_id.fixture=nil
assert(not Packs.law(s,"missing","empty"))
local arts={}
for seed=1,40 do
    local w=new(seed);local reading=Packs.law(w,"lamplighter","reading")
    same(World.signature(reading),World.signature(b));arts[reading.art]=true
end
assert(arts.rune and arts.enchant)
-- Save compatibility both when removing a pack and when adding it to an older world.
local orders,ids=Packs.ordered,Packs.by_id
Packs.ordered={};Packs.by_id={}
local without=new(29);local installed_laws=0
for _,entry in ipairs(s.world.laws) do if entry.pack then installed_laws=installed_laws+1 end end
same(#without.world.laws,old-installed_laws);same(next(without.packs),nil)
Packs.install(s);same(s.packs.lamplighter,p);same(#s.world.laws,old)
Packs.ordered=orders;Packs.by_id=ids
Packs.install(without);same(#without.world.laws,old);same(without.packs.lamplighter.tray,lamp.tray_flakes)
lamp.flash_lumens=lamp.flash_lumens+10
Packs.install(s);same(a.lumens,180);same(Packs.law(new(29),"lamplighter","flash").lumens,190)
lamp.flash_lumens=lamp.flash_lumens-10
same(Packs.act(s,"missing.unlisted"),nil);call("invalid",nil,"not_ready")
assert(not lamp.component(s,"ingredient"));call("seat",nil,"empty");call("mount","rune","need_mica")
call("flake",nil,"mica_taken");call("flake",nil,"mica_taken");call("flake",nil,"mica_taken");call("flake",nil,"empty")
same(lamp.component(s,"ingredient"),"moonmica");assert(not lamp.component(s,"word"))
s.outside=true;s.trip=1;call("gather",nil,"mica_taken");call("gather",nil,"empty");call("carry",nil,"lamp_rack")
s.outside=false;call("seat",nil,"lamp_seated");call("seat",nil,"lamp_seated")
call("mount",b.art,"no_impression");call("sign",b.sign,"scribed")
s.life.charge=0;call("mount",b.art,"no_charge");s.life.charge=10800
same(call("mount",b.art,"lamp_reading"),60);same(p.remaining,3600);near(s.life.charge,10800)
local flux,at1=lamp.read(s,p);same(flux,96);near(at1,96/(4*math.pi));call("meter",nil,"lamp_measured")
local _,at2=lamp.read(s,p);near(at2,at1/4)
call("shutter",nil,"lamp_shut");same(lamp.read(s,p),0);call("shutter",nil,"lamp_open")
local elapsed=3600-p.remaining;near(s.life.charge,10800-elapsed*3)
s.life.charge=4;Campaign.spend(s,7);same(lamp.read(s,p),0);same(s.life.charge,0)
local function compose()
    s.spell={};for _,c in ipairs(a.order) do s.spell[#s.spell+1]={class=c,value=a[c]} end
end
s.x,s.z,s.yaw,s.pitch=3.50,-.5,0,50;assert(not lamp.target(s))
s.yaw,s.pitch=58,-36;assert(lamp.target(s));s.life.charge=5000
compose();call("cast",nil,"lamp_flash");same(p.remaining,25);near(s.life.charge,4820)
s.field.packed_water=2.8;call("carry",nil,"pack_full");s.field.packed_water=0
call("carry",nil,"lamp_carried");near(Atlas.load(s),.38);assert(lamp.target(s))
compose();call("cast",nil,"no_charge");call("carry",nil,"lamp_rack");near(Atlas.load(s),0)
s.life.charge=0;compose();call("cast",nil,"no_charge")
Campaign.spend(s,30);same(lamp.read(s,p),0)
-- Charge conservation, sight, journal provenance and a readied lens unplugged from its bench.
call("charge",nil,"no_charge");s.life.charge=90
same(call("charge",nil,"lamp_charged"),1);near(p.charge,90);near(s.life.charge,0)
s.life.charge=5000;same(call("charge",nil,"lamp_charged"),3);near(s.life.charge,4730)
same(call("charge",nil,"lamp_full"),0);call("watch",nil,"not_ready");call("carry",nil,"lamp_carried")
s.outside=true;s.field.kind="frontier";s.field.axis="hell";s.pitch=-36
call("charge",nil,"lamp_dock");call("mount",b.art,"lamp_dock")
assert(lamp.target(s) and not Practice.target(s));s.pitch=70;assert(not lamp.target(s));s.pitch=-36
s.stock.moonmica=4;local bench_energy=s.life.charge
compose();call("cast",nil,"lamp_flash");near(p.charge,180);near(s.life.charge,bench_energy)
local first=s.notes[#s.notes];same(first.origin,"field_lamp")
local translation=function(k) return assert(Words[k],k) end
local page=Notebook.reading(Codec.load(Codec.save(first)),translation)
assert(page:find(Words["frontier.hell"],1,true) and page:find("360 J → 180 J",1,true))
local numbered=Notebook.reading({kind="miss_1",value="word=archive_word_54,gesture=ink.fork-7"},function(k)
    if k=="part.archive_word_54" then return "Archive word 54" end
    if k=="part.ink.fork-7" then return "Turn seven" end
    return translation(k)
end)
assert(numbered:find("Archive word 54",1,true) and numbered:find("Turn seven",1,true))
call("shutter",nil,"lamp_shut");assert(not lamp.target(s));compose();call("cast",nil,"sight");near(p.charge,180)
assert(Notebook.reading(s.notes[#s.notes],translation):find(Words["sight.screened"],1,true))
call("shutter",nil,"lamp_open");same(call("watch",nil,"lamp_watched"),30);same(lamp.read(s,p),0)
compose();call("cast",nil,"lamp_flash");near(p.charge,0)
compose();call("cast",nil,"no_charge");near(s.life.charge,bench_energy)
-- Old active portable lenses transfer at most their remaining energy once, including after re-enabling the pack.
p.charge=nil;p.mode="reading";p.remaining=24;p.delay=0
Packs.install(s);near(p.charge,72);near(s.life.charge,bench_energy-72);Packs.install(s);near(p.charge,72)
Campaign.spend(s,24);same(lamp.read(s,p),0);near(p.charge,0);near(s.life.charge,bench_energy-72)
p.charge=nil;p.mode="reading";p.remaining=20;s.life.charge=0;Packs.install(s);same(p.mode,"")
s.outside=false;s.field.kind="valley";p.carried=false;p.charge=nil;Packs.install(s);near(p.charge,0)
p.mode="reading";p.remaining=300;s.life.charge=1000
call("carry",nil,"lamp_carried");near(s.life.charge,640);near(p.charge,348)
Campaign.spend(s,116);near(p.charge,0);same(lamp.read(s,p),0);near(s.life.charge,640)
call("carry",nil,"lamp_rack")
-- Actual glTF and atlas with a live light, moving shutter and first-person carry.
local old_eng=eng;local id=0;local objs={};local lights={}
eng={asset={},scene={},render={}}
local function asset(path,sig)
    local file=assert(io.open("game/"..path,"rb"));same(file:read(#sig),sig);file:close();id=id+1;return id
end
eng.asset.load_mesh=function(path)return asset(path,"glTF")end
eng.asset.load_texture=function(path)return asset(path,"\137PNG")end
eng.scene.spawn=function(name)id=id+1;objs[id]={name=name};return id end
eng.scene.set_mesh=function(i,mesh,material)assert(mesh>0 and material.tex);objs[i].material=material end
eng.scene.set_pos=function(i,x,y,z)objs[i].x=x;objs[i].y=y;objs[i].z=z end
eng.scene.set_rot_deg=function(i,x,y,z)objs[i].angle=y end
eng.scene.register_pocket=function()return 7 end
eng.scene.set_pocket=function(i,pocket)objs[i].pocket=pocket end
eng.scene.despawn=function(i)assert(objs[i]);objs[i]=nil end
eng.render.add_light=function(cfg)lights[#lights+1]=cfg;return #lights end
eng.render.set_light=function(i,cfg) for k,v in pairs(cfg) do lights[i][k]=v end end
local ui={x=s.x,z=s.z,yaw=0}
lamp.scene(nil,ui);lamp.scene(s,ui);same(#lights,1);same(lights[1].color[1],0)
p.mode="reading";p.remaining=40;s.life.charge=140;lamp.scene(s,ui);assert(lights[1].color[1]>lights[1].color[3])
local old=lights[1].pos[1];p.carried=true;ui.x=0;lamp.scene(s,ui);assert(lights[1].pos[1]~=old)
s.stair={angle=math.pi};lamp.scene(s,ui);local stairspace=StairArt.pocket();assert(stairspace>0)
same(lights[1].pocket,"tower_stair")
for _,v in pairs(objs) do same(v.pocket,stairspace);near(v.y,Stair.floor(math.pi)+1.03) end
s.stair=nil;s.outside=true;lamp.scene(s,ui);same(lights[1].pocket,"winter_parish")
for _,v in pairs(objs) do same(v.pocket,TowerArt.pocket()) end
s.outside=false;lamp.scene(s,ui);same(lights[1].pocket,"world")
local old_view=SpellView
SpellView={left_grip={x=-.25,y=1.44,z=-.5}}
ui.yaw=90;lamp.scene(s,ui)
near(lights[1].pos[1],ui.x-.50);near(lights[1].pos[2],1.19);near(lights[1].pos[3],ui.z+.25)
SpellView=old_view
p.shut=true;lamp.scene(s,ui);same(lights[1].color[1],0)
p.shut=false;p.mode="flash";lamp.scene(s,ui);assert(lights[1].color[3]>lights[1].color[1])
s.life.dead=true;lamp.scene(s,ui);same(lights[1].color[2],0);assert(not next(objs))
eng=old_eng
