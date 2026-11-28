-- Run with Lua 5.1 at the repository root, or dofile from the unit harness.
local saved_engine = eng
local next_id, entities, lights, emitters, sprites = 0, {}, {}, {}, {}
local function id()
    next_id = next_id + 1
    return next_id
end
local function resource(path, prefix)
    local stream = assert(io.open("game/" .. path, "rb"), path)
    local signature = stream:read(#prefix)
    stream:close()
    assert(signature == prefix, path)
    return id()
end
local function alive()
    local count = 0
    for _ in pairs(entities) do count = count + 1 end
    return count
end
local function named(name)
    for _, e in pairs(entities) do if e.name == name then return e end end
end

eng = {
    asset = {
        load_mesh = function(path) return resource(path, "glTF") end,
        load_texture = function(path) return resource(path, "\137PNG") end,
        box = id, cylinder = id, sphere = id,
        voxel_ascii = function(layers, width, height, depth, scale)
            assert(#layers == height and width > 0 and depth > 0 and scale > 0)
            return id()
        end
    },
    scene = {
        spawn = function(name)
            local n = id()
            entities[n] = {name = name}
            return n
        end,
        register_pocket=function(name)
            if name=="tower_stair" then return 1 end
            assert(name=="winter_parish");return 2
        end,
        set_pocket=function(n,pocket) entities[n].pocket=pocket end,
        set_pos = function(n,x,y,z) entities[n].x=x; entities[n].y=y; entities[n].z=z end,
        set_scale = function(n,x,y,z) entities[n].scale={x,y,z} end,
        set_rot_deg = function(n,x,y,z) entities[n].yaw=y end,
        set_mesh = function(n,mesh,material) assert(mesh>0 and material); entities[n].mesh=mesh end,
        despawn = function(n) assert(entities[n]); entities[n]=nil end
    },
    portal={link=function(a,b,w,h,scale,passable,bidir)
        assert(entities[a].pocket==1 and entities[b].pocket==nil and w>0 and h>0 and scale==1 and not passable and not bidir)
    end},
    render = {
        set_retro = function() end, set_sky_fx = function() end,
        add_light = function(data) local n=id(); lights[n]=data; return n end,
        set_light = function(n,data) assert(lights[n]); lights[n].color=data.color;lights[n].dir=data.dir or lights[n].dir end,
        draw_sprite = function(x,y,z,w,h,tex) assert(w>0 and h>0 and tex>0); sprites[#sprites+1]={x,y,z} end
    },
    camera={look_at=function(...) assert(select('#',...)==6 or select(7,...)==2 or select(7,...)==0) end},
    particles = {
        set_pos = function(n,x,y,z) assert(emitters[n]); emitters[n].pos={x,y,z} end,
        set_rate = function(n,rate) assert(emitters[n]); emitters[n].rate=rate end
    },
    fx = {
        spawn = function(engine,preset,x,y,z,pocket,opts)
            local n=id(); emitters[n]={name=preset,rate=opts.rate}; return n
        end
    }
}
if not World then dofile("game/scripts/world.lua") end
if not Sky then dofile("game/scripts/sky.lua") end
if not TowerArt then dofile("game/scripts/tower_art.lua") end
TowerArt.build()
local parish_light
for _,light in pairs(lights) do if light.pocket=="winter_parish" then parish_light=light end end
assert(parish_light and parish_light.type=="dir")
local orbit={orbit={latitude=49,epoch=350,moon_day=12}}
TowerArt.solar(orbit,0);TowerArt.solar(orbit,5);TowerArt.solar(orbit,18000);TowerArt.solar(orbit,64800,true)
local room_count=alive()
TowerArt.wood_stack(3);assert(alive()==room_count)
assert(named("west_frosted_shutter").yaw == 0 and not named("winter_valley"))
TowerArt.draw()
assert(#sprites==0 and next(TowerArt.landmarks)==nil)
TowerArt.build()
assert(alive()==room_count)
assert(TowerArt.walkable(0,2.4,false) and not TowerArt.walkable(.01,1.04,false))
assert(not TowerArt.walkable(4,0,false) and not TowerArt.walkable(0,-4.3,false))
local cases = tonumber(os.getenv("ZA_ART_TEST_SEEDS")) or 8
local function clear_path(x,z,nx,nz)
    local steps=math.ceil(math.max(math.abs(nx-x),math.abs(nz-z))*4)
    for step=0,steps do
        local t=step/math.max(1,steps)
        assert(TowerArt.walkable(x+(nx-x)*t,z+(nz-z)*t,true), "blocked route to " .. nx .. "," .. nz)
    end
end
for seed=1,cases do
    local marked=TowerArt.reveal(seed)
    assert(TowerArt.reveal(seed)==marked and alive()>room_count)
    assert(named("west_frosted_shutter").yaw>80 and named("glassmaker"))
    assert(not named("parish_on_the_horizon").pocket and named("glassmaker").pocket==2)
    assert(named("distant_tower").pocket==2 and named("parish_on_the_horizon").z<-200)
    assert(not TowerArt.walkable(marked.chapel.x,marked.chapel.z,true))
    assert(not TowerArt.walkable(0,-16.5,true) and not TowerArt.walkable(0,0,true))
    assert(not TowerArt.walkable(-9.4,-12.2,true))
    assert(not TowerArt.walkable(51,0,true) and not TowerArt.walkable(0,-75,true))
    assert(TowerArt.ground(-5,-16.5)>-8 and TowerArt.ground(0,-16.5)<-8)
    assert(TowerArt.ground(marked.custodian.x,marked.custodian.z)==marked.custodian.y)
    clear_path(0,5.9,-6.6,5.9)
    clear_path(-6.6,5.9,-6.6,-12.5)
    clear_path(-6.6,-12.5,-5,-13.7)
    clear_path(-5,-13.7,-5,-20.3)
    clear_path(-5,-20.3,.1,-24.4)
    clear_path(.1,-24.4,.1,marked.custodian.z+.8)
    clear_path(.1,marked.custodian.z+.8,marked.custodian.x,marked.custodian.z+.8)
    clear_path(marked.custodian.x,marked.custodian.z+.8,marked.custodian.x,marked.custodian.z)
    clear_path(.1,marked.custodian.z+.8,-.5,-40)
    clear_path(-.5,-40,-.5,-56)
    clear_path(-.5,-56,marked.specimen.x,marked.specimen.z)
    clear_path(-.5,-56,marked.moon_staff.x,marked.moon_staff.z+1.15)
    local h=Scriptorium.site(seed)
    clear_path(-.5,-56,-.5,-59.8);clear_path(-.5,-59.8,h.x,-59.8);clear_path(h.x,-59.8,h.x,h.z+.63)
    assert(not TowerArt.walkable(h.x+2.27,h.z,true) and not TowerArt.walkable(h.x,h.z-2.02,true))
    assert(not TowerArt.walkable(h.x-.24,h.z-.75,true) and TowerArt.walkable(h.x,h.z+2.02,true))
end
TowerArt.guild_seal(nil);assert(not named("guild_wax_seal") and named("glassmakers_priority_register"))
TowerArt.guild_seal(0);local stamp=alive();TowerArt.guild_seal(0)
assert(named("guild_wax_seal") and alive()==stamp)
local village_count=alive()
TowerArt.wood_stack(10);TowerArt.wood_stack(10)
assert(alive()==village_count+10 and named("seasoned_billet_10").pocket==2)
TowerArt.wood_stack(4);assert(alive()==village_count+4 and not named("seasoned_billet_5"))
local orbital={orbit=Sky.orbit(87)}
TowerArt.shutters(true);TowerArt.solar(orbital,21600);assert(named("west_frosted_shutter").yaw==0)
local dim
for _,light in pairs(lights) do if light.pos and math.abs(light.pos[1]-.05)<.01 then dim=light.color[1] end end
assert(dim and dim<.2)
TowerArt.shutters(false);TowerArt.solar(orbital,21600);assert(named("west_frosted_shutter").yaw>80)
for _,light in pairs(lights) do if light.pos and math.abs(light.pos[1]-.05)<.01 then assert(light.color[1]>dim*8) end end
local mage=Campaign.birth(52,"research","comfort",{read=function()end})
mage.world.orbit={epoch=355,latitude=50,moon_day=14};mage.life.seconds=17*3600
mage.world.copyhouse=Scriptorium.site(cases);local h=mage.world.copyhouse;mage.life.seconds=0
TowerArt.scribe(mage);TowerArt.scribe(mage)
local resident=named("resident_copyist");local lute=named("portable_monochord");local peg=named("monochord_moving_bridge")
assert(resident.y> -8 and lute.y> -8 and lute.pocket==2 and named("travelling_original").y< -90)
mage.manuscript.owner=mage.opponents[1].id;TowerArt.scribe(mage);assert(named("travelling_original").y> -8)
mage.life.seconds=6*3600+5
TowerArt.scribe(mage)
local outside_x,outside_z=resident.x,resident.z
assert(outside_z>h.z+2 and resident.y>=TowerArt.ground(outside_x,outside_z))
assert(TowerArt.walkable(outside_x,outside_z,true,.20))
TowerArt.scribe(mage);assert(resident.x==outside_x and resident.z==outside_z)
mage.life.seconds=mage.life.seconds+7
TowerArt.scribe(mage)
assert(math.abs(resident.x-outside_x)>2 and TowerArt.walkable(resident.x,resident.z,true,.20))
assert(named("travelling_original").y< -90 and not Scriptorium.resident(mage))
mage.scriptorium.where="pack";mage.life.seconds=7*3600;TowerArt.scribe(mage)
assert(lute.y< -90 and resident.y< -90 and named("travelling_original").y< -90)
mage.scriptorium.where="bench";mage.scriptorium.length=240;TowerArt.scribe(mage)
assert(lute.pocket==0 and peg.pocket==0)
assert(lute.x==0 and math.abs(peg.x-lute.x+.034)<1e-7)
local initial=named("monochord_counterweight").z;mage.scriptorium.lever=3;TowerArt.scribe(mage)
assert(math.abs(named("monochord_counterweight").z-initial-.04)<1e-7)
TowerArt.sight_chord();mage.life.seconds=17*3600
TowerArt.shadow_rule(mage);TowerArt.shadow_rule(mage);TowerArt.sight_rule(mage)
local cast=named("lunar_cast_shadow");local rule=named("rotating_shadow_rule");local jaw=named("sliding_rule_marker")
local v=Sky.moon(mage.world,mage.life.seconds);assert(math.abs(cast.scale[3]-v.shadow)<1e-7 and jaw.y==-8)
assert(math.abs(rule.yaw+v.az)<1e-7 and cast.y>jaw.y)
mage.scope.moon_cm=250;TowerArt.shadow_rule(mage)
local m=TowerArt.landmarks.moon_staff;assert(math.abs((jaw.x-m.x)^2+(jaw.z-m.z)^2-2.5^2)<1e-6)
TowerArt.solar(mage.world,mage.life.seconds,true)
for _,light in pairs(lights) do if light.type=="dir" then assert(light.dir[2]<0 and light.color[3]>.30) end end
mage.life.seconds=5*3600;TowerArt.shadow_rule(mage);assert(cast.y< -12)
TowerArt.realm_light({1,.4,.6});TowerArt.solar(mage.world,mage.life.seconds,true)
TowerArt.update(true,1,.7)
local water=named("hearth_water")
local wet_radius=water.scale[1]
assert(wet_radius>.16)
TowerArt.update(true,1,.7,.25)
local ice=named("hearth_ice");assert(math.abs(ice.scale[1]-.5*wet_radius)<1e-8 and ice.y>water.y)
TowerArt.update(true,1,.7,1);assert(ice.scale[1]==wet_radius)
TowerArt.update(true,1,.7,0);assert(not named("hearth_ice"))
TowerArt.draw()
assert(#sprites==62 and sprites[3][2]==-8)
for _,emitter in pairs(emitters) do
    if emitter.pos and emitter.pos[2]==-4.12 then assert(emitter.rate==0) else assert(emitter.rate>0) end
end
TowerArt.update(true,2,2)
assert(water.scale[1]>=wet_radius)
TowerArt.reset()
assert(alive()==room_count and next(TowerArt.landmarks)==nil)
for _,emitter in pairs(emitters) do assert(emitter.rate==0) end
assert(not named("hearth_water") and not named("glassmaker"))
local remaining=alive()
Stair.enter(mage,false);StairArt.sync(mage,0);assert(StairArt.pocket()==1 and alive()>remaining)
local bucket=named("cistern_bucket");local surface=named("bucket_water");local drum=named("lower_drum")
assert(named("shaft").pocket==1 and bucket.y< -7.7 and surface.y< -90 and drum)
mage.hoist.height=2;mage.hoist.water=.5;mage.hoist.falls=2;mage.stair.angle=2
StairArt.sync(mage,.1);assert(bucket.y> -7.6 and bucket.y< -7.4 and surface.y>bucket.y)
StairArt.sync(mage,1);assert(math.abs(bucket.y+5.78)<.00001)
assert(named("reeved_pulley").y>-7 and math.abs(named("return_fall").scale[2]-6.48)<.00001)
mage.works.well=0;mage.life.seconds=mage.life.seconds+3600;StairArt.sync(mage,1.1);assert(named("well_surface").y< -90)
StairArt.sync(nil,2);mage.hoist.height=8;StairArt.sync(mage,2.1);assert(math.abs(bucket.y-.22)<.00001)
mage.hoist.falls=1;StairArt.sync(mage,2.2);assert(named("reeved_pulley").y< -90)
local view={x=0,z=-2.75,elapsed=0}
eng.camera={look_at=function(...) assert(select(7,...)==1) end}
local p=mage.waypact
WayArt.sync(nil,view);WayArt.sync(mage,view);assert(not WayArt.landmark(mage))
mage.stair.angle=math.pi;p.bearing=2;p.sockets={"stone","knot","bell"}
WayArt.sync(mage,view);local ex,ez=WayArt.seat(1,2);local rock=named("way_counter_stone")
assert(math.abs(rock.x-ex)<.00001 and math.abs(rock.z-ez)<.00001 and rock.pocket==1)
p.art="summon";p.answered=true;WayArt.sync(mage,view);WayArt.inspect(mage)
local g=WayArt.landmark(mage);assert(g[1]=="road_companion" and named("parish_keeper").pocket==1)
assert(named("answer_in_the_chalk").y> -4)
for form=1,4 do mage.world.spirit=form;WayArt.sync(mage,view) end
p.answered=false;WayArt.inspect(mage);p.bond={art="summon"};WayArt.sync(mage,view)
mage.stair.angle=2.89;WayArt.sync(mage,view);mage.stair.angle=3.05;WayArt.sync(mage,view)
mage.stair=nil;mage.outside=false;WayArt.sync(mage,view);assert(named("parish_keeper").pocket==0)
view.x=.13;view.z=-2.5;WayArt.sync(mage,view);assert(WayArt.landmark(mage))
p.art="ritual";p.bond.art="ritual";mage.works.contract=10
WayArt.sync(mage,view);local ward,worker=WayArt.landmark(mage)
assert(ward[1]=="waylight" and worker[1]=="house_keeper" and named("household_keeper"))
mage.works.term="meal";WayArt.sync(mage,view);assert(named("household_keeper").x<0)
mage.works.invited=true;WayArt.sync(mage,view);assert(named("household_keeper").z< -2)
mage.outside=true;view.x=-7;view.z=5;WayArt.sync(mage,view);ward,worker=WayArt.landmark(mage);assert(ward and not worker)
mage.field.kind="road";WayArt.sync(mage,view);assert(WayArt.landmark(mage))
p.bond=nil;mage.works.contract=0;mage.works.invited=false;WayArt.sync(mage,view)
assert(not named("household_keeper") and not named("parish_keeper"))
-- Read the same physical bands on the bare rule and its 2.5x optical projection.
eng.camera={look_at=function(...) assert(select("#",...)==6) end}
local j=mage.ink;j.lens="cache";j.where="guild";InkArt.sync(mage)
assert(named("ink_cabinet") and named("ink_deed").y<0 and named("ink_cap_3").y<0)
local x,z=Inkbench.marker(mage,1);assert(named("ink_stone_1").x==x and named("ink_stone_1").z==z)
j.where="pack";InkArt.sync(mage);assert(named("ink_deed").y< -100)
j.where="bench";j.run={phase="spotted",blue=.8,amber=1.2,wick=0,elapsed=0,depth=2,lot=2}
InkArt.sync(mage);assert(named("ink_sample").y>0 and InkArt.inspect(mage,"ink_settings"))
local r=j.run;r.phase="wet";r.solvent="water";r.wick=1600
j.lens="bench";j.focus=25;InkArt.sync(mage)
local front=named("ink_front");local blue=named("ink_blue");local amber=named("ink_amber")
local lens_blue=named("ink_lens_blue");local lens_amber=named("ink_lens_amber")
assert(amber.y>blue.y and math.abs((lens_amber.y-lens_blue.y)/(amber.y-blue.y)-2.5)<.00001)
assert(InkArt.inspect(mage,"ink_glass") and front.y>amber.y)
r.amber=0;j.visible_until=mage.life.seconds+150;InkArt.sync(mage)
assert(named("ink_amber").y< -200 and named("ink_clause_"..Inkbench.carvings[mage.world.inkcache]).y>0)
assert(InkArt.inspect(mage,"vellum") and not InkArt.inspect(mage,"walk"))
j.dug[mage.world.inkcache]=true;j.lifts=1;j.lens="cache";InkArt.sync(mage)
assert(named("ink_cache").y> -8 and not InkArt.inspect(mage,"ink_glass"))
j.lens="pack";InkArt.sync(mage);assert(named("ink_cache").y< -200)
r.phase="washed";r.blue=0;InkArt.sync(mage);InkArt.sync(mage);InkArt.sync(nil);assert(not named("ink_cabinet"))
eng = saved_engine
