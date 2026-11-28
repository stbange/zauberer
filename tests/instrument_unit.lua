-- SPDX-License-Identifier: MIT
-- Run at the repository root with Lua 5.1, or dofile from the game test suite.
local saved_engine, saved_art = eng, InstrumentArt
local ids, by_name, loaded, edits, next_id = {}, {}, {}, 0, 0
local function id() next_id=next_id+1; return next_id end
local function resource(path, signature)
    local f=assert(io.open("game/"..path,"rb"), path)
    assert(f:read(#signature)==signature,path); f:close()
    local h=id(); loaded[h]=path; return h
end
local function object(name) return by_name["apparatus_"..name] end
local function close(a,b) return math.abs(a-b)<0.000001 end
local aim
eng = {
    camera={look_at=function(...) aim={...} end},
    asset = {
        load_mesh=function(path) return resource(path,"glTF") end,
        load_texture=function(path,nearest) assert(nearest); return resource(path,"\137PNG") end
    },
    scene = {
        spawn=function(name)
            assert(not by_name[name],name); local h=id(); local p={id=h,name=name}
            by_name[name]=p; ids[h]=p; edits=edits+1; return h
        end,
        set_mesh=function(h,m,mat) assert(loaded[m] and mat); ids[h].mesh=loaded[m]; ids[h].mat=mat; edits=edits+1 end,
        set_pocket=function(h,p) ids[h].pocket=p end,
        set_pos=function(h,x,y,z) ids[h].x=x; ids[h].y=y; ids[h].z=z; edits=edits+1 end,
        set_rot_deg=function(h,x,y,z) assert(z==0); ids[h].yaw=y; ids[h].pitch=x; edits=edits+1 end,
        set_scale=function(h,x,y,z)
            assert(math.min(x,y,z)>=.005 and math.max(x,y,z)<=500)
            ids[h].sx=x; ids[h].sy=y; ids[h].sz=z; edits=edits+1
        end,
        despawn=function(h) local p=assert(ids[h]); by_name[p.name]=nil; ids[h]=nil; edits=edits+1 end
    }
}
dofile("game/scripts/instrument_art.lua")
InstrumentArt.build()
assert(object("slate") and object("bench") and object("glass") and object("bellows_foot"))
assert(object("chalk").yaw==0 and not object("anchor") and not object("glyph_1"))
assert(not object("charge") and not object("cut_1") and not object("condenser"))
for i=1,2 do
    InstrumentArt.read_receiver(i);assert(close(aim[6]-.021,object("gauge_"..i).z))
end
assert(object("serving_stand") and object("serving_glass"))
InstrumentArt.sync({works={serving={water=.20,porridge=.12,mounted="clay",armed=true}}},0)
local cup=assert(object("serving_water"));assert(close(math.pi*cup.sx^2*cup.sy*.1*1000,.2))
assert(object("serving_lid") and object("serving_seal"));InstrumentArt.sync(nil,0)
assert(not object("serving_water") and not object("serving_lid") and not object("serving_seal"))
local measure={x=0,z=0,yaw=0,lab={measure={at="rack",ml=100}}}
InstrumentArt.sync(measure,0);assert(close(object("measure_glass").x,2.70))
measure.lab.measure.at="pan";InstrumentArt.sync(measure,0);assert(close(object("measure_glass").y,1.160))
measure.lab.measure.at="hand";InstrumentArt.sync(measure,0);assert(close(object("measure_glass").x,.25))
assert(close(object("measure_water").x,object("measure_glass").x))
measure.stair={angle=math.pi};InstrumentArt.sync(measure,0);assert(object("measure_glass").pocket==1 and close(object("measure_glass").y,-2.57))
measure.stair=nil;InstrumentArt.sync(measure,0);assert(object("measure_water").pocket==0);InstrumentArt.sync(nil,0)
local fork={lab={proof={where="bench",target=0,path_mm=10}}}
InstrumentArt.sync(fork,0)
local left,right=object("proof_left"),object("proof_right")
assert(object("proof_slide") and object("proof_dial") and object("proof_blank"))
assert(close(right.z-left.z-.004,.010) and close(object("proof_pointer").pitch,-60))
InstrumentArt.read_proof(0);assert(close(aim[6],object("proof_dial").z) and close(aim[6],object("proof_blank").z))
fork.lab.proof.target=2;fork.lab.proof.path_mm=20;fork.lab.proof.last={reading=575}
InstrumentArt.sync(fork,0);InstrumentArt.read_proof(2)
assert(close(right.z-left.z-.004,.020) and close(aim[6],object("gauge_2").z))
assert(close(aim[6],object("proof_dial").z) and close(object("proof_pointer").pitch,9))
InstrumentArt.sync(nil,0);assert(not object("proof_slide") and not object("proof_pointer") and not object("proof_blank"))
local blank_edits=edits
InstrumentArt.build(); InstrumentArt.sync(nil); assert(edits==blank_edits)
local s={batch={mass=0,water=0,stage=0,receiver=1,collected={0,0},cuts={0,0}},
    tools={},circle={"","",""},facing=1,life={lit=false,ritual_seconds=0}}
InstrumentArt.sync(s,1)
assert(not object("charge") and not object("spout"))
s.batch.mass=.20; s.batch.water=.20
InstrumentArt.sync(s,1.1)
local water=object("charge"); local water_paint=water.mat
assert(close(math.pi*water.sx^2*water.sy*.10*1000,.20))
s.batch.mass=.22; s.tools.condenser=true
InstrumentArt.sync(s,1.2)
assert(object("condenser").yaw==125 and not object("spout") and water.mat~=water_paint)
s.connected=true; s.life.lit=true
InstrumentArt.sync(s,2); InstrumentArt.sync(s,2.575)
assert(object("condenser").yaw==0 and object("spout").yaw==180)
assert(close(object("bellows_arm").sy,.57))
s.batch.stage=1;s.batch.collected[1]=.060;s.batch.cuts[1]=1;s.batch.residue=.160
InstrumentArt.sync(s,2.65)
assert(object("cut_1") and object("lamp_flame") and object("drop"))
local first_mat=object("cut_1").mat
assert(close(math.pi*object("cut_1").sx^2*object("cut_1").sy*.10*1000,.060))
local marker_z=object("receiver_marker").z
s.batch.receiver=2;s.batch.stage=2;s.batch.collected[2]=.090;s.batch.cuts[2]=2;s.batch.residue=.070
InstrumentArt.sync(s,2.7)
assert(object("spout").yaw==0 and object("receiver_marker").z>marker_z)
local second_mat=object("cut_2").mat
assert(second_mat~=first_mat and close(object("drop").z,object("cut_2").z))
s.batch.cuts[2]=3;s.batch.late_kg={0,.054};InstrumentArt.sync(s,2.7)
local blend=object("cut_2").mat
assert(close(blend.color[3],first_mat.color[3]^.4*second_mat.color[3]^.6))
s.batch.late_kg[2]=false;InstrumentArt.sync(s,2.7);assert(object("cut_2").mat~=blend)
s.batch.cuts[2]=2;s.batch.late_kg[2]=.09;InstrumentArt.sync(s,2.7)
InstrumentArt.sync(s,4.1)
assert(not object("drop") and close(object("bellows_arm").sy,1))
s.batch.stage=3;s.batch.mixed=.095;s.batch.collected[2]=0
InstrumentArt.sync(s,4.2);assert(not object("cut_2") and object("cut_1") and object("charge"))
s.batch.stage=4;s.batch.yield=.06175;s.tools.anchor=true;s.life.ritual_seconds=180
s.circle={"source","gate","return"}
InstrumentArt.sync(s,5)
assert(object("anchor") and object("live_circuit") and object("product") and not object("lamp_flame"))
local blue=object("product").mat
assert(object("glyph_1").mat.emissive[2]>.3 and loaded[object("glyph_2").mat.tex]:match("glyph%-gate"))
for facing=1,4 do
    s.facing=facing;InstrumentArt.sync(s,5+facing)
    assert(object("chalk").yaw==-(facing-1)*90)
    local p=object("glyph_1"); local angle=math.rad((facing-1)*90)
    assert(close(p.x,object("slate").x+.59*.68*math.sin(angle)) and close(p.z,object("slate").z-.59*.68*math.cos(angle)))
end
s.circle={"return","","unknown"};s.life.ritual_seconds=0;s.batch.yield=.0266;s.connected=false
InstrumentArt.sync(s,11)
assert(not object("spout") and not object("glyph_2") and not object("glyph_3") and not object("live_circuit"))
assert(object("glyph_1").mat.emissive[2]==0 and object("glyph_1").mat.color[1]==1)
assert(loaded[object("glyph_1").mat.tex]:match("glyph%-return") and blue~=object("product").mat)
local idle_edits=edits;InstrumentArt.sync(s,12);assert(idle_edits==edits)
Circle.install(s);s.kettle=Life.water(.25,20);s.covered=true;InstrumentArt.sync(s,12)
local hood=object("test_hood");local vessel=object("test_glass")
assert(hood.x==vessel.x and hood.z==vessel.z and hood.sx>vessel.sx and hood.sy>vessel.sy and object("test_water"))
assert(close(object("hood_grip").y,hood.y+hood.sy*.1))
s.covered=false;InstrumentArt.sync(s,12);assert(hood.x>vessel.x+hood.sx+vessel.sx and hood.x==object("hood_grip").x)
local open_jaw=object("vise_jaw_1").yaw;s.lab={clamped=true};InstrumentArt.sync(s,12)
assert(object("vise_post_1") and open_jaw-object("vise_jaw_1").yaw==46)
assert(object("arc_1") and object("arc_2") and object("arc_3"))
local original_lens=SpellView
SpellView=nil;InstrumentArt.read_slate();assert(aim[4]<object("slate").x)
SpellView={horizontal=.28,vertical=.64};InstrumentArt.read_slate();assert(close(aim[4],object("slate").x))
SpellView=original_lens
s.slate.impression=2;InstrumentArt.sync(s,12)
assert(object("glyph_1").mat.emissive[1]>1 and object("arc_1").mat.emissive[1]>1 and not object("arc_2").mat.emissive)
s.slate.impression=1;InstrumentArt.sync(s,12)
assert(object("glyph_1").mat.emissive[1]>1 and not object("arc_1").mat.emissive)
local yaw=object("glyph_1").yaw;Circle.edit(s,"slate_reverse",1);Circle.edit(s,"slate_join",2);InstrumentArt.sync(s,12)
assert(math.abs(object("glyph_1").yaw-yaw)==180 and not object("arc_2"))
s.works={part="",linkage=true,stroke_seconds=70,drive_seconds=0,cell=0}
InstrumentArt.sync(s,12.1); InstrumentArt.sync(s,12.675)
assert(close(object("bellows_arm").sy,.57))
s.works.linkage=false;InstrumentArt.sync(s,12.7);assert(object("bellows_arm").sy==1)
s.works.part="drive";s.works.linkage=true;s.works.drive_seconds=90;s.works.cell=2400
InstrumentArt.sync(s,12.8)
assert(object("drive_frame") and object("drive_wheel").pitch>0 and object("bellows_arm").sy<1)
s.works.cell=0;InstrumentArt.sync(s,12.9);assert(object("drive_wheel").pitch==0)
s.works.beds={{species="silverfrond",seeded=true,shaded=true,growth=5,stress=0,frost_h=0},{seeded=false}}
InstrumentArt.sync(s,13)
local crop=object("crop_1");local size=crop.sx;local mat=crop.mat
assert(object("seed_tray_2") and object("sill_shade_1") and object("test_plate_2") and not object("crop_2"))
s.works.beds[1].growth=33;s.works.beds[1].frost_h=1;s.works.beds[1].shaded=false
InstrumentArt.sync(s,13);assert(crop.sx>size and crop.mat~=mat and not object("sill_shade_1"))
s.works.beds[1].species="emberseed";InstrumentArt.sync(s,13);assert(crop.mesh:find("living-emberseed",1,true))
InstrumentArt.sync(nil,13)
assert(not object("condenser") and not object("charge") and not object("product"))
assert(not object("cut_1") and not object("glyph_1") and not object("anchor") and not object("drive_wheel"))
InstrumentArt.sync({batch={mass=.00001},tools={},life={}},14)
assert(object("charge").sy==.005)
InstrumentArt.sync(nil,15)
eng, InstrumentArt = saved_engine, saved_art
