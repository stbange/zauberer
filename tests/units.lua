-- Tests the actual external Lua modules under a standalone Lua 5.1 interpreter.
local catalog_path, report_path = arg[1], arg[2]
Words = assert(loadfile(catalog_path))()
local hits = {}
if report_path then
    debug.sethook(function(_,line)
        local path=debug.getinfo(2,"S").source:match("^@(game/.+%.lua)$")
        if path then
            hits[path]=hits[path] or {}
            hits[path][line]=true
        end
    end,"l")
end

for line in io.lines("game/scripts/modules.list") do
    if line ~= "" and line:sub(1,1) ~= "#" then assert(loadfile("game/"..line))() end
end
assert(loadfile("game/scripts/main.lua"))()
local function eq(a,b) assert(a==b, tostring(a).." ~= "..tostring(b)) end
local function close(a,b,tol) assert(math.abs(a-b)<tol, tostring(a).." ~= "..tostring(b)) end
local function tr(k) return assert(Words[k],k) end
local function storage()
    local values={}
    return {read=function(k)return values[k] end,write=function(k,v)values[k]=v;return true end,data=values}
end
local store=storage()

-- Controlled measurements and generator invariants.
local kettle=Life.water(.25,20)
Life.heat(kettle,41800);close(Life.temperature(kettle),60,1e-8)
Life.heat(kettle,1e9);eq(kettle.mass,0);eq(Life.temperature(kettle),0)
Life.heat(kettle,5);eq(Life.liquid(kettle),0)
local snow={mass=.25,energy=0,escaped=0};Life.heat(snow,41750);close(Life.liquid(snow),.125,1e-8)
local water=Life.water(.25,100);Life.heat(water,225600);close(water.mass,.15,1e-8)
local arts={}
for seed=1,160 do
    for _,vow in ipairs(World.vows) do
        local w=World.generate(seed,vow,"comfort")
        local repeated=World.generate(seed,vow,"comfort")
        eq(Codec.save(w),Codec.save(repeated))
        assert(World.index(w.laws))
        local l=w.laws[1];eq(l.targeting,"sight");eq(l.onset_s,0);eq(#l.order,4)
        arts[w.laws[4].art]=true
    end
end
assert(arts.enchant and arts.rune)
local base=World.generate(42,"rescue","comfort")
local other_vow=World.generate(42,"rule","comfort")
assert(other_vow.scenery~=base.scenery and other_vow.vow~=base.vow)
eq(Codec.save(other_vow.laws),Codec.save(base.laws))
local duplicate,collision=World.index({base.laws[1],base.laws[1]})
eq(duplicate,nil);eq(collision,World.signature(base.laws[1]))
assert(not pcall(World.generate,42,"invalid","comfort"))

-- Mixed types, exact floating-point roundtrips and damaged saves.
local sample={number=14.325,flag=false,yes=true,string="a\n\"b\\c\t\1",list={1,2},[2]="n"}
local good=Codec.save(sample)
eq(Codec.load(good).string,sample.string);eq(Codec.load(good).number,sample.number)
assert(not Codec.load(nil) and not Codec.load("Z2broken") and not Codec.load(good.."z"))
assert(Codec.json(sample.string):match("\\u0001"))
eq(Codec.json({a=4}), '{"a":4}')
assert(not pcall(Codec.save,function()end))

local s=Campaign.birth(873,"rescue","favour",store)
assert(not Campaign.resume(store));assert(Campaign.persist(s,store));eq(s.rev,1)
eq(Campaign.act(s,"light"),"need_wood");eq(Campaign.act(s,"wood"),"wood_added")
eq(Campaign.act(s,"draft"),"draft_shut");eq(Campaign.act(s,"light"),"need_draft")
eq(Campaign.act(s,"draft"),"draft_open");eq(Campaign.act(s,"light"),"new_flame")
eq(Campaign.act(s,"light"),"already_lit");eq(Campaign.act(s,"water"),"poured")
eq(Campaign.act(s,"grain"),"grain_added");eq(Campaign.act(s,"eat"),"not_ready")
eq(Campaign.act(s,"wait"),"waited");eq(Campaign.act(s,"wait"),"waited")
assert(s.life.room>1);eq(Campaign.act(s,"eat"),"eaten");eq(Campaign.act(s,"drink"),"drunk")
eq(Campaign.act(s,"snow"),"snow_added")
s.stock.water=0;eq(Campaign.act(s,"water"),"empty");eq(Campaign.act(s,"drink"),"empty")
s.stock.wood=0;eq(Campaign.act(s,"wood"),"empty");s.stock.wood=8
s.life.lit=false;s.stock.tinder=0;eq(Campaign.act(s,"light"),"empty");s.stock.tinder=4;Campaign.act(s,"light")
eq(Campaign.act(s,"injure"),"wrist");assert(s.life.injury>0)
s.life.room=18;Campaign.spend(s,10);assert(s.life.injury<172800)

local law=s.world.laws[1]
local function compose()
    s.spell={}
    for i,category in ipairs(law.order) do s.spell[i]={class=category,value=law[category]} end
end
eq(Campaign.act(s,"cast"),"incomplete")
s.spell={{},{},{},{}};eq(Campaign.act(s,"cast"),"no_ingredient")
compose();s.stock[law.ingredient]=0;eq(Campaign.act(s,"cast"),"empty")
s.stock[law.ingredient]=8;compose();s.spell[1],s.spell[2]=s.spell[2],s.spell[1]
eq(Campaign.act(s,"cast"),"miss_1")
compose();eq(Campaign.act(s,"cover"),"covered");eq(Campaign.act(s,"cast"),"sight")
compose();eq(Campaign.act(s,"cover"),"uncovered");s.life.charge=0;eq(Campaign.act(s,"cast"),"no_charge")
compose();Campaign.act(s,"charge");local old=Life.temperature(s.kettle);eq(Campaign.act(s,"cast"),"cast_ok")
close(Life.temperature(s.kettle)-old,1000/(.25*4180),1e-8);assert(s.discoveries.cast)

local l=s.world.laws[2]
eq(Campaign.act(s,"collect"),"missing_tool");eq(Campaign.act(s,"connect"),"missing_tool")
eq(Campaign.act(s,"borrow"),"borrowed");eq(Campaign.act(s,"collect"),"disconnected")
eq(Campaign.act(s,"connect"),"connected");eq(Campaign.act(s,"connect"),"disconnected");Campaign.act(s,"connect")
s.life.lit=false;eq(Campaign.act(s,"collect"),"no_fire");s.life.lit=true
eq(Campaign.act(s,"collect"),"not_ready");eq(Campaign.act(s,"prime"),"empty")
eq(Campaign.act(s,"clamp"),"clamp_fitted");s.stock.water=2;eq(Campaign.act(s,"prime"),"poured");eq(Campaign.act(s,"prime"),"flask_full")
eq(Campaign.act(s,"shake"),"not_ready");eq(Campaign.act(s,"mix",1),"empty_receiver")
eq(Campaign.act(s,"redistil"),"not_ready")
for _,m in ipairs(l.order)do eq(Campaign.act(s,"sample",{material=m,high=true}),"weighed") end
eq(Campaign.act(s,"sample",{material=l.order[1],high=true}),"flask_full")
s.life.fuel=15;s.life.lit=true
eq(Campaign.act(s,"collect"),"early_cut");Campaign.act(s,"swap");eq(Campaign.act(s,"collect"),"late_cut")
close(s.batch.collected[1]+s.batch.collected[2]+s.batch.residue,s.batch.mass,1e-10)
s.stock.binder=0;eq(Campaign.act(s,"mix",l.fraction),"empty");s.stock.binder=2
eq(Campaign.act(s,"mix",l.fraction),"mixed")
for i=1,l.turns do Campaign.act(s,"shake") end
eq(Campaign.act(s,"redistil"),"blue_ring");assert(s.discoveries.alchemy)
eq(Campaign.act(s,"ritual"),"need_anchor");eq(Campaign.act(s,"use_distillate"),"anchor_made")
Campaign.act(s,"clean");s.stock[l.order[1]]=0
eq(Campaign.act(s,"sample",{material=l.order[1],high=false}),"empty")
s.stock[l.order[1]]=3;for _,m in ipairs(l.order)do Campaign.act(s,"sample",{material=m,high=false}) end
Campaign.act(s,"prime");Campaign.act(s,"collect");Campaign.act(s,"collect")
Campaign.act(s,"mix",1);eq(Campaign.act(s,"redistil"),"clouded")
local circle=s.world.laws[3];eq(Campaign.act(s,"ritual"),"arc_1")
s.circle={unpack(circle.sockets)};s.facing=circle.facing%4+1
local geometry=circle.geometry;local compass=geometry.compass;geometry.compass=true
eq(Campaign.act(s,"ritual"),"bearing");geometry.compass=compass
s.slate.hand=geometry.hand;s.slate.arrows={unpack(geometry.arrows)}
for i=1,3 do s.slate.radii[i]=geometry.radius end
s.facing=circle.facing;s.stock.chalk=0;eq(Campaign.act(s,"ritual"),"empty")
s.stock.chalk=3;s.life.charge=10;eq(Campaign.act(s,"ritual"),"no_charge")
s.life.charge=6000000;eq(Campaign.act(s,"ritual"),"ritual_ok")
Campaign.spend(s,120);assert(s.life.ritual_seconds<21600)
s.trip=1;eq(Campaign.act(s,"gather"),"gathered");eq(Campaign.act(s,"gather"),"not_ready")
eq(Campaign.act(s,"trade"),"traded");eq(Campaign.act(s,"trade"),"locked")
Campaign.act(s,"sleep");assert(s.rival_claim)
assert(Campaign.persist(s,store))
local restored=Campaign.resume(store);eq(restored.world.seed,s.world.seed);eq(restored.batch.stage,4)
local stale=Codec.load(Codec.save(s));assert(Campaign.persist(s,store));eq(Campaign.persist(stale,store),false)
local slot=s.rev%2==0 and "living_b" or "living_a"
store.data[slot]="torn";assert(Campaign.resume(store).rev<s.rev)
local failing={read=store.read,write=function()return false end}
assert(not Campaign.persist(s,failing));s.life.dead=true;assert(not Campaign.persist(s,failing))
assert(Campaign.persist(s,store));assert(Campaign.resume(store).life.dead)
s.life.dead=false;assert(not Campaign.persist(s,store));s.life.dead=true;eq(Campaign.act(s,"wood"),"ended")
local next_run=Campaign.birth(28,"defend","renown",store)
assert(next_run.id~=s.id and not next_run.life.dead and #next_run.notes==0)
next_run.life.hydration=0.00001;Campaign.spend(next_run,600);assert(next_run.life.dead)
for _,n in ipairs(s.notes) do assert(type(Notebook.reading(n,tr))=="string") end
assert(Notebook.cast_clue(s,tr,false)~=Notebook.cast_clue(s,tr,true))
assert(Notebook.still_clue(s,tr));assert(Notebook.circle_clue(s,tr));assert(Notebook.history(s,tr))

dofile("tests/circle_unit.lua")
dofile("tests/lab_unit.lua")
dofile("tests/proof_unit.lua")
dofile("tests/handling_unit.lua")
dofile("tests/workshop_unit.lua")
dofile("tests/household_unit.lua")
dofile("tests/herb_unit.lua")
dofile("tests/thermal_unit.lua")
dofile("tests/care_unit.lua")
dofile("tests/checkpoint_unit.lua")
dofile("tests/atlas_unit.lua")
dofile("tests/priority_unit.lua")
dofile("tests/observatory_unit.lua")
dofile("tests/lunar_unit.lua")
dofile("tests/scriptorium_unit.lua")
dofile("tests/stair_unit.lua")
dofile("tests/way_unit.lua")
dofile("tests/way_ui_unit.lua")
dofile("tests/ink_unit.lua")
dofile("tests/ink_ui_unit.lua")
dofile("tests/scriptorium_ui_unit.lua")
dofile("tests/trail_unit.lua")
dofile("tests/parish_unit.lua")
dofile("tests/archive_unit.lua")
dofile("tests/stride_unit.lua")
dofile("tests/field_magic_unit.lua")
dofile("tests/art_unit.lua")
dofile("tests/instrument_unit.lua")
dofile("tests/observatory_art_unit.lua")
dofile("tests/lunar_art_unit.lua")
dofile("tests/realm_unit.lua")
dofile("tests/lamp_unit.lua")
dofile("tests/glass_unit.lua")
dofile("tests/glass_ui_unit.lua")
dofile("tests/interface_unit.lua")
dofile("tests/field_magic_art_unit.lua")
dofile("tests/great_tower_unit.lua")
dofile("tests/expansion_unit.lua")
dofile("tests/district_unit.lua")
dofile("tests/tower_rooms_unit.lua")
dofile("tests/optical_bay_unit.lua")
dofile("tests/drying_unit.lua")
dofile("tests/polities_unit.lua")
dofile("tests/traditions_unit.lua")
dofile("tests/watershed_unit.lua")
dofile("tests/bailiff_unit.lua")
dofile("tests/millrace_unit.lua")
dofile("tests/traversal_unit.lua")
dofile("tests/frontier_unit.lua")
dofile("tests/hell_unit.lua")
if report_path then
    debug.sethook()
    local f=assert(io.open(report_path,"w"))
    for path,lines in pairs(hits) do for line in pairs(lines) do f:write(path,"\t",line,"\n") end end
    f:close()
end
print("Lua unit suites passed")
