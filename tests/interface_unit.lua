-- Exercise the game UI as an engine client with deterministic physical inputs.
local ui=Interface
local glass_under_eye
local receiver_view,proof_view=InstrumentArt.receiver_view,InstrumentArt.proof_view
LunarArt={look_sky=function()end,build=function()end,sync=function()end,look=function()end}
ObservatoryArt={build=function()end,sync=function()end,look=function()end,sky=function()end}
InstrumentArt={build=function()end,sync=function()end,read_receiver=function(i) glass_under_eye=i end,
    read_slate=function() glass_under_eye="slate" end,receiver_view=receiver_view,proof_view=proof_view}
local staged={entrance={x=150,z=-171},record={x=148,z=-180},threshold={x=150,z=-190}}
RealmArt={points=staged,guide=function()end,show=function()return staged end,hide=function()end,draw=function()end,
    ground=function()return -8 end,walkable=function()return true end,update=function()end}
local saved,pressed,down={},{},{}
local delta_x,delta_z,immersive=0,0,false
local last_cam,played
local noop=function()end
local original_tower_art=GreatTowerArt
GreatTowerArt={sync=noop,draw_gate=noop,pocket=function()return 8 end}
Sounds={winter_wind=1,hearth_crackle=2,light_hearth=3,pour_water=4,glass_set_down=5,magic_resonance=6}
eng={
    asset={load_mesh=function()return 1 end,load_texture=function()return 1 end,
        box=function()return 1 end,sphere=function()return 1 end},
    render={add_light=function()return 1 end,set_light=noop,set_retro=noop,set_sky_fx=noop},
    scene={spawn=function()return 1 end,despawn=noop,set_mesh=noop,set_pos=noop,set_rot_deg=noop,set_pocket=noop,set_scale=noop},
    input={pressed=function(k)return pressed[k] end,down=function(k)return down[k] end,set_mouse_lock=noop},
    camera={set=function(...) last_cam={...} end,fps_steer=function(y,p) return y,p,delta_x,delta_z end},
    xr={set_mode=noop,is_active=function()return immersive end},
    save={read=function(k)return saved[k] end,write=function(k,v)saved[k]=v;return true end},
    audio={play=function(id) played=id end},math={range=function()return 2435 end},
    i18n={t=function(k)error("Untranslated label "..k)end}
}
TowerArt={scribe=noop,sight_chord=noop,shadow_rule=noop,sight_rule=noop,build=noop,reset=noop,reveal=noop,update=noop,draw=noop,solar=noop,shutters=noop,wood_stack=noop,guild_seal=noop,keeper_injured=noop,
    ground=function()return -8 end,pocket=function()return 2 end,
    stream=function()return false end,
    view_pocket=function(s)return s and s.outside and s.field.kind=="valley" and 2 or 0 end,
    walkable=function(x,z)return math.abs(x)<30 and math.abs(z)<80 end,
    landmarks={entrance={x=0,z=6},bridge={x=-5,z=-16},custodian={x=-6,y=-8,z=-33},specimen={x=-16,z=-59},priority_board={x=-9,z=-33},moon_staff={x=-2,z=-62},scriptorium={x=22,z=-64}}}
local function key(k) pressed[k]=true;update(.03);pressed[k]=nil end
local function finish_time()
    while ui.run and ui.run.pending do
        assert(ui.snapshot():find('"mode":"working"',1,true));assert(not ui.choose(-2));update(.03)
    end
end
local function mode(id)
    finish_time()
    ui.mode=id;ui.focus=1;ui.page=1
    assert(ui.snapshot():find('"mode":"'..id..'"',1,true))
end
local original_generate,calls=World.generate,0
World.generate=function(...) calls=calls+1; return original_generate(...) end
init();assert(not ui.run and not ui.morning.world and last_cam[2]==1.62 and calls==0);assert(not ui.choose(8))
assert(ui.choose(-6));assert(ui.choose(-5));key("read_help");assert(ui.mode=="help");key("back")
ui.x=3;ui.z=-2;ui.choose(-1);assert(ui.mode=="walk" and ui.notice==Words["msg.inspect_keepsake"]);ui.x=.15;ui.z=2
key("interact");assert(ui.mode=="case" and ui.notice=="");key("next");key("previous");key("confirm")
assert(ui.mode=="price");ui.choose(1);assert(ui.mode=="oath");ui.choose(2);assert(ui.mode=="case")
ui.choose(1);ui.choose(1);assert(calls==0);ui.choose(3);local s=assert(ui.run);assert(calls==1)
assert(not s.outside and s.world.vow=="rescue");local birth_rev=s.rev
ui.x,ui.z=0,-.25;ui.choose(-1);assert(ui.mode=="walk" and ui.notice==Words["msg.inspect_nearby"]);ui.x,ui.z=.15,2
mode("case");ui.choose(1);assert(ui.mode=="journal");ui.choose(-2)
RealmArt.transfer={names={"hell-land"},attempt=1}
local pending_view=ui.view();assert(pending_view.mode=="terrain" and pending_view.alive and #pending_view.options==0)
local clock,heading=s.life.seconds,ui.yaw;ui.look(90,5);ui.update(.5);assert(s.life.seconds==clock and heading==ui.yaw)
assert(not ui.choose(-2) and not ui.choose(1));RealmArt.transfer.failed=true
assert(ui.view().options[1]==Words["web.retry"] and ui.choose(-7) and RealmArt.transfer.attempt==2)
RealmArt.transfer=nil
local function visible_label(key)
    for i,label in ipairs(ui.view().options) do if label==Words[key] then assert(ui.choose(i));return end end
    error("Absent option "..key)
end
mode("folio");visible_label("loc.lamp_card");local slip=ui.view().body;ui.choose(-2);assert(ui.mode=="folio")
mode("lamplighter");visible_label("do.lamp_charge");assert(ui.view().body:find("360 / 360 J",1,true))
visible_label("do.lamp_carry");ui.choose(-3);visible_label("loc.field_lamp");visible_label("do.cast_lamp")
assert(ui.cast_target=="lamplighter");ui.choose(-2);assert(ui.mode=="field_lamp");ui.choose(-2);assert(ui.mode=="journal")
mode("satchel");visible_label("loc.field_lamp");visible_label("do.lamp_watch");ui.choose(-2);assert(ui.mode=="satchel")
mode("lamplighter");visible_label("do.lamp_carry")
mode("patternbook");visible_label("loc.lamp_register");local register=ui.view().body
assert(slip:find("180",1,true) and register:find("180",1,true) and register:find("6400",1,true))
mode("lamplighter");visible_label("do.mica_tray");visible_label("loc.lamp_marks");ui.choose(1);ui.choose(-2)
visible_label("do.cast_lamp");assert(ui.cast_target=="lamplighter" and ui.view().body:find("Brass lamp",1,true))
ui.choose(4);assert(ui.view().options[#ui.view().options]==Words["part.moonmica"])
ui.choose(-2);ui.choose(-2);assert(ui.mode=="lamplighter");visible_label("loc.lamp_card");ui.choose(-2);assert(ui.mode=="lamplighter")
local placement=s.world.archive
local shelf=placement.charters.order;local backup=placement.backup
placement.charters.order="bridge";placement.backup="bridge"
mode("bridge");ui.choose(1);assert(ui.mode=="shelf");visible_label("charter.copy.order");visible_label("do.rubbing")
visible_label("loc.register");assert(ui.view().body:find(Words["part."..s.world.laws[2].order[1]],1,true))
ui.choose(-2);assert(ui.mode=="shelf");ui.choose(-2);assert(ui.mode=="bridge")
s.manuscript.rubbing=false;s.manuscript.owner=s.opponents[1].id;mode("custodian");ui.choose(2)
assert(ui.view().body:find(Words["rival."..s.manuscript.owner],1,true));visible_label("do.clerk_copy")
finish_time();ui.choose(-2);s.manuscript.owner=0;placement.charters.order=shelf;placement.backup=backup
key("read_map");assert(ui.mode=="map");local map=ui.view().map
assert(#map.markers==9 and #map.road==0 and map.player.x>0 and map.north=="N");ui.choose(-2)
assert(Survey.bearing(0,-1)=="n" and Survey.bearing(1,1)=="se" and Survey.bearing(-1,0)=="w")
s.outside=true;assert(#Survey.read(s,ui,function(k)return k end).road>5);s.outside=false
s.field.kind="frontier";assert(#Survey.read(s,ui,function(k)return k end).markers==3);s.field.kind="valley"
for _,id in ipairs({"window","hearth","pantry","bed","bench","folio","plate","spell","alchemy","samples","circle","door","help"}) do mode(id) end
mode("measure");ui.choose(1);ui.choose(2);ui.choose(3);assert(ui.view().handling[3].pan_g==72)
ui.choose(-2);assert(ui.mode=="bench")
mode("thermal");ui.snapshot();ui.choose(1);ui.choose(2);ui.choose(3);ui.choose(4)
mode("alchemy");visible_label("loc.gauge");assert(ui.mode=="gauge")
local before_read=s.life.seconds;ui.camera();assert(glass_under_eye==1 and s.life.seconds==before_read)
ui.choose(1);ui.camera();assert(glass_under_eye==2 and ui.view().body:find("Glass 2",1,true))
immersive=true;glass_under_eye=nil;ui.camera();assert(not glass_under_eye);immersive=false
ui.choose(1);ui.choose(-2);assert(ui.mode=="alchemy")
mode("folio");ui.choose(1);assert(s.copied.folio);mode("plate");ui.choose(1);assert(s.copied.plate)
s.experiments={{kind="clouded",value="emberseed,frostsalt;1;1;2;10",tag="trial",origin="alchemy",heat_kj=42,waste_g=3,origins={"bank","frontier.hell"}}}
mode("compare");ui.snapshot();ui.choose(-2);assert(ui.mode=="journal");s.experiments=nil
mode("window");ui.choose(1);assert(#s.notes>0 and s.rev>birth_rev)
ui.choose(2);assert(ui.mode=="armillary");ui.snapshot();ui.choose(1);assert(s.notes[#s.notes].kind=="sky_read")
ui.choose(-2);ui.choose(3);ui.snapshot();ui.choose(1);ui.choose(2);ui.choose(3);ui.choose(4);ui.choose(5)
mode("workshop");ui.choose(1);ui.snapshot();ui.choose(2);ui.choose(3);ui.snapshot();ui.choose(1)
assert(s.works.glyph==World.glyphs[1]);ui.choose(-2);ui.choose(2);ui.snapshot();ui.choose(1);ui.choose(2)
ui.choose(-2);ui.choose(4);ui.snapshot();ui.choose(1);ui.snapshot();ui.choose(2);ui.choose(2);ui.snapshot();ui.choose(3)
ui.choose(4);assert(s.works.term=="meal");ui.choose(-2);ui.choose(5);ui.snapshot();ui.choose(2)
mode("patternbook");ui.choose(1);assert(s.works.address)
mode("armillary");visible_label("loc.moon_table");ui.camera();visible_label("do.moon_predict");ui.snapshot();ui.choose(-2)
mode("moon_staff");ui.camera();visible_label("loc.moon_sky");ui.camera();ui.choose(-2);ui.choose(3)
mode("hearth");ui.choose(1);ui.choose(2);assert(s.life.lit);update(.016);assert(played==2)
ui.x,ui.z=Household.x,Household.z;mode("pantry");ui.choose(1)
assert(ui.view().options[9]==Words["loc.serving"] and ui.view().options[10]==Words["do.drink_pot"])
visible_label("loc.serving");assert(ui.mode=="serving")
visible_label("do.fill_carafe");visible_label("do.hand_cup");assert(ui.view().body:find("200 g",1,true))
ui.choose(-2);assert(ui.mode=="pantry")
mode("bench");ui.choose(1);local elapsed=s.life.seconds
for category=1,4 do ui.choose(category);assert(ui.mode=="parts");ui.snapshot();ui.choose(1) end
assert(#s.spell==4 and s.life.seconds==elapsed);ui.choose(2);assert(#s.spell==3)
mode("spell");ui.choose(4);ui.choose(1);ui.choose(1);assert(s.life.seconds>elapsed)
mode("alchemy");ui.choose(1);ui.choose(1);assert(ui.mode=="alchemy");ui.choose(2)
mode("spell");s.spell={{class="word",value="lend"},{class="focus",value="ring"}}
ui.choose(#ui.view().options);assert(ui.mode=="reorder");ui.choose(1);assert(ui.mode=="move_part")
ui.choose(1);assert(s.spell[1].value=="ring");ui.choose(2);ui.choose(1);assert(s.spell[1].value=="lend")
s.spell={}
mode("circle");ui.camera();assert(glass_under_eye=="slate")
immersive=true;glass_under_eye=nil;ui.camera();assert(not glass_under_eye);immersive=false
s.slate.impression=1;assert(ui.view().body:find(string.format(Words["slate.impression"],1,0),1,true))
ui.choose(2);ui.snapshot();ui.choose(2);assert(s.circle[2]==World.glyphs[2] and not s.slate.impression);ui.choose(4)
ui.choose(6);assert(ui.mode=="slate");ui.snapshot();ui.choose(1);assert(ui.mode=="slate_socket");ui.snapshot()
for i=1,4 do ui.choose(i) end;ui.choose(-2);for i=4,9 do ui.choose(i) end;ui.choose(-2);assert(ui.mode=="circle")
mode("door");visible_label("do.stair_down");ui.camera();assert(last_cam[2]==1.62 and last_cam[7]==1)
assert(ui.view().place==Words["loc.stair"]);draw()
local doors=Survey.landmarks(s);assert(#doors==2)
mode("well_hoist");assert(ui.view().body:find("0.0 m",1,true));ui.choose(-2)
mode("upper_stair");visible_label("do.stair_room")
mode("door");ui.choose(1);finish_time();assert(s.outside and ui.mode=="walk")
mode("walk");ui.yaw=0;ui.ray(0,0,0,-1);immersive=true;assert(ui.choose(-1));immersive=false
assert(ui.mode=="entrance");ui.choose(-2);ui.camera();assert(last_cam[2]==-8+1.62 and last_cam[7]==2)
mode("bridge");mode("custodian");ui.choose(1);ui.choose(2);assert(ui.mode=="register")
ui.snapshot();ui.choose(-2);ui.choose(3);mode("specimen");ui.choose(1)
mode("entrance");ui.choose(1);finish_time();assert(not s.outside and s.trip==1)
mode("chronicle");mode("delegation");ui.choose(1);assert(s.field.seal)
mode("satchel");ui.choose(1);mode("routes");ui.choose(2);finish_time();assert(s.field.kind=="frontier" and ui.mode=="walk")
ui.ray(0,0,0,-1);ui.choose(-1);assert(ui.mode=="r_entry");ui.snapshot();ui.choose(-2)
mode("r_record");ui.choose(1);ui.choose(2);mode("r_gate");ui.choose(1);assert(s.field.kind=="realm")
mode("r_record");ui.choose(1);ui.choose(2);s.tools.anchor=true;mode("r_gate");ui.choose(1)
assert(s.field.level==1);mode("r_record");mode("r_gate");ui.choose(1);mode("r_record")
for i,g in ipairs(World.glyphs) do if g==Atlas.site(s).sigil then ui.choose(i) end end
mode("r_gate");ui.choose(1);mode("r_gate");ui.choose(1);ui.snapshot();ui.choose(s.world.kin)
for i=1,3 do mode("r_entry");ui.choose(1) end
mode("r_gate");ui.choose(2);assert(s.field.kind=="frontier");mode("r_entry");ui.choose(1);finish_time();assert(s.field.kind=="valley")
for _,axis in ipairs(Atlas.axes) do
    s.field.axis=axis;s.field.kind="frontier";mode("r_record");mode("r_gate");ui.camera();update(.03)
    if axis=="order" then ui.choose(2);ui.snapshot();ui.choose(1) end
    s.field.kind="realm";mode("r_gate");draw();ui.wind=0;update(.03)
end
s.field.axis="";s.field.kind="valley";s.outside=false
for _,vow in ipairs(World.vows) do s.world.vow=vow;mode("delegation");mode("chronicle") end
s.world.vow="rescue";mode("victory");ui.choose(1);ui.x=.15;ui.z=2;ui.yaw=0
key("journal");assert(ui.mode=="journal");local page=ui.page
for i=1,8 do Practice.note(s,"observation","a"..i) end
ui.choose(1);assert(ui.page>page);ui.snapshot();ui.choose(2);assert(ui.page==page)
visible_label("do.save");assert(ui.notice==Words["msg.saved"])
mode("bed");ui.choose(3);assert(ui.mode=="folio");ui.choose(-2)
mode("walk");ui.look(50,100);assert(ui.pitch==-80);ui.look(-50,-200);assert(ui.pitch==80)
local paused=s.life.seconds;key("look_down");assert(ui.pitch==65)
key("look_up");assert(ui.pitch==80 and s.life.seconds==paused)
down.look_right=true;delta_x=1.1;update(.05);down.look_right=nil;assert(ui.x>1)
delta_x=100;local x=ui.x;down.look_left=true;update(.05);down.look_left=nil;assert(ui.x==x);delta_x=0
ui.choose(-3);local yaw=ui.yaw;ui.look(51,0);assert(ui.yaw==yaw)
local old_write=eng.save.write;eng.save.write=function()return false end
mode("hearth");ui.choose(1);assert(ui.notice==Words["msg.save_error"]);eng.save.write=old_write
assert(Campaign.persist(s,eng.save));init();s=ui.run;assert(s and s.id and ui.mode=="walk")
s.life.hydration=.000001;s.life.injury=10;mode("bed");ui.choose(1)
assert(s.life.dead and ui.mode=="death");ui.snapshot();assert(not ui.choose(-2));ui.choose(1);assert(ui.run==nil)
init();assert(ui.mode=="death");ui.choose(1);mode("walk");key("fire");ui.choose(2);ui.choose(1);ui.choose(3)
s=ui.run;s.life.hydration=.000001;delta_x=1.1;delta_z=0;update(.05);assert(s.life.dead)
-- Immersive stick movement accrues the distance actually walked on a grade.
s=Campaign.birth(214,"rule","comfort",eng.save)
ui.run=s
ui.mode="walk";ui.x,ui.z,ui.yaw,ui.pitch=1,2,0,0
s.x,s.z,s.yaw,s.pitch=1,2,0,0
ui.footsteps,ui.distance_since_save=0,0
immersive=true
local flat=RealmArt.ground
RealmArt.ground=function(_,z)return -8-.75*z end
s.outside=true;s.field.kind="realm";s.field.axis="heaven"
local start=s.life.seconds
ui.xr_forward=-.18;update(.05)
assert(ui.z==2 and s.life.seconds==start)
ui.xr_forward=-1
for i=1,16 do update(.05) end
ui.xr_forward=0;update(.05)
local distance=1.25*(2-s.z)
assert(distance>1 and math.abs(s.life.seconds-start-4*distance)<1e-6)
local z=s.z
ui.choose(-3);ui.xr_forward=-1;update(.05)
assert(ui.mode=="journal" and s.z==z)
ui.choose(-2);ui.xr_forward=0
RealmArt.ground=flat;s.field.kind="valley";s.field.axis=""
s.outside=false;s.life.hydration=.000001
ui.xr_forward=-1
for i=1,16 do update(.05) end
assert(s.life.dead and ui.mode=="death")
ui.xr_forward=0

local field=Campaign.birth(783,"rescue","comfort",eng.save);ui.run=field;s=field
immersive=false;SpellView=nil
ui.x,ui.z,ui.yaw,ui.pitch=-6,-29.5,0,0;s.outside=true
mode("folio");visible_label("field.clues");visible_label("field.school.fire");ui.choose(-2)
mode("specimen");visible_label("field.clues");visible_label("field.school.fire");ui.choose(-2)
mode("journal");visible_label("loc.field_journal");visible_label("field.school.fire")
visible_label("do.nextpage");visible_label("do.prevpage");visible_label("field.effect.fireball")
assert(ui.view().body:find("4%.",1,false));visible_label("loc.spell");assert(ui.cast_variant=="fireball")
local law=FieldMagic.law(field,"fireball")
for _,class in ipairs(law.order) do visible_label("class."..class);visible_label("part."..law[class]) end
visible_label("do.cast");assert(FieldMagic.person(field,"keeper").health==68)
mode("custodian");assert(ui.view().body:find("integrity 68",1,true))
FieldMagic.apply(field,FieldMagic.entries.flying_carpet)
mode("journal");visible_label("loc.field_journal");visible_label("loc.field_orders")
visible_label("field.order.mount");assert(ui.mode=="walk" and FieldMagic.height(field)==0)
update(.05);local altitude=FieldMagic.height(field)
assert(altitude>0 and altitude<.1 and math.abs(last_cam[2]-(-8+1.62+altitude))<1e-6)
mode("field_orders");update(.05);assert(FieldMagic.height(field)==altitude)
visible_label("field.ascend");assert(ui.mode=="walk" and FieldMagic.flying(field))
mode("field_orders");visible_label("field.descend");assert(ui.mode=="walk")
mode("field_orders");visible_label("field.order.dismiss");assert(not FieldMagic.flying(field))
mode("journal");visible_label("loc.field_journal");visible_label("loc.field_weather")
assert(ui.view().body:find("Catchment 0.00 L",1,true))

local laboratory=Campaign.birth(812,"research","comfort",eng.save,GreatTower.version)
ui.run=laboratory
local T=GreatTower
T.arrive(laboratory,T.stillhouse)
ui.x,ui.z,ui.yaw,ui.pitch=1.86,-1.43,-160,0
ui.mode="gauge";ui.camera()
assert(last_cam[1]==ui.x and last_cam[7]==8)
ui.elapsed=ui.elapsed+.14;ui.camera()
assert(last_cam[1]>ui.x and last_cam[1]<2.43)
ui.elapsed=ui.elapsed+.15;ui.camera()
assert(math.abs(last_cam[1]-2.43)<.0001)
laboratory.lab.proof.where,laboratory.lab.proof.target="bench",2
ui.mode="proof";ui.camera()
assert(math.abs(last_cam[1]-2.43)<.0001)
ui.elapsed=ui.elapsed+.30;ui.camera()
assert(math.abs(last_cam[1]-2.32)<.0001)
ui.mode="walk";ui.camera();ui.elapsed=ui.elapsed+.30;ui.camera()
assert(last_cam[1]==ui.x and not ui.lean)
ui.mode="gauge";ui.x=0;ui.camera()
assert(last_cam[1]==0 and ui.view().body:find(Words["tower.inspection_reach"],1,true))
T.arrive(laboratory,16)
ui.x,ui.z=4,-2.81
ObservatoryArt.view=function() return 4,T.base(16)+1.32,-3.64,4,T.base(16)+1.22,-4 end
ui.mode="star_sight";ui.camera();ui.elapsed=ui.elapsed+.30;ui.camera()
assert(math.abs(last_cam[3]+3.64)<.0001)
immersive=true;ui.camera();assert(last_cam[3]==ui.z and not ui.lean)
immersive=false;GreatTowerArt=original_tower_art

-- Replacing a campaign keeps the old checkpoint until the seeded vow saves.
GreatTowerArt={sync=noop,draw_gate=noop,pocket=function()return 8 end}
saved={}
ui.launch_seed=0;init()
assert(not ui.run and ui.view().draft_seed==0 and ui.launch_seed==nil)
local function research_oath()
    key("interact");visible_label("vow.research.token");visible_label("price.comfort.name")
    assert(ui.mode=="oath" and ui.view().body:find("World seed 0",1,true))
end
local before_seeded=calls
research_oath();assert(calls==before_seeded)
visible_label("do.vow_tower")
local original_run=assert(ui.run)
local generated=Codec.save(original_run.world)
assert(calls==before_seeded+1 and ui.view().world_seed==0 and not ui.view().draft_seed)
original_run.stock.water=.13
original_run.life.seconds=7200
original_run.discoveries.cast=true
Practice.note(original_run,"saved")
assert(Campaign.persist(original_run,eng.save))
local before_reset=calls
assert(ui.new_game(0))
assert(not ui.run and ui.view().draft_seed==0 and ui.morning.stock.water==.75 and calls==before_reset)
init()
assert(ui.run.id==original_run.id and ui.run.stock.water==.13)
assert(ui.new_game(0));research_oath()
eng.save.write=function()return false end
visible_label("do.vow_tower")
assert(ui.mode=="oath" and not ui.run and ui.notice==Words["msg.save_error"])
assert(Campaign.resume(eng.save).id==original_run.id and ui.morning.stock.water==.75)
eng.save.write=old_write
visible_label("do.vow_tower")
local restarted=assert(ui.run)
assert(restarted.id~=original_run.id and restarted.world.seed==0 and Codec.save(restarted.world)==generated)
assert(restarted.stock.water==.75 and restarted.life.seconds==0 and Notebook.count(restarted)==0 and not restarted.discoveries.cast)
init();assert(ui.run.id==restarted.id and ui.view().world_seed==0)
assert(ui.new_game());key("interact");visible_label("vow.research.token");visible_label("price.comfort.name")
visible_label("do.vow_tower");assert(ui.run.world.seed~=0)
GreatTowerArt=original_tower_art
World.generate=original_generate
