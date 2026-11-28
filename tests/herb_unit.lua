local store={read=function()end}
local function grower() return Campaign.birth(42,"research","comfort",store) end
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-7),a.." differs from "..b) end
local function act(s,id,value,want) local result=Campaign.act(s,id,value);assert(result==want,result.." / "..want) end
local s=grower();local w,b=s.works,s.life
act(s,"drawer",nil,"no_specimen");act(s,"split_sample",nil,"one_sample");act(s,"compost",nil,"no_specimen")
act(s,"plant","silverfrond","empty");act(s,"plant","unknown","not_ready");act(s,"divide_rhizome",nil,"not_ready")
s.outside=true;act(s,"divide_rhizome",nil,"found_frond");act(s,"divide_rhizome",nil,"cut_patch")
s.outside=false
act(s,"plant","silverfrond","planted");act(s,"irrigate",nil,"watered")
act(s,"bed_pick",nil,"bed_picked");act(s,"plant","silverfrond","planted");act(s,"irrigate",nil,"watered")
act(s,"shade",nil,"shade_set");assert(not w.beds[1].shaded and w.beds[2].shaded)
local function day(state,mean)
    local reservoir=2
    for i=1,96 do
        if i%12==1 then
            for _,plot in ipairs(state.works.beds) do
                if plot.seeded and plot.moisture<.16 then plot.moisture=plot.moisture+.15;reservoir=reservoir-.15 end
            end
            assert(reservoir>=0)
        end
        state.life.seconds=state.life.seconds+900
        state.life.room=mean;state.life.outdoor=mean
        Herbs.elapse(state,900)
    end
end
local summer=Codec.load(Codec.save(s));summer.world.orbit.epoch=171
b.seconds=0;summer.life.seconds=0;day(s,14);day(summer,14)
assert(w.beds[1].growth>w.beds[2].growth and w.beds[1].light_h>w.beds[2].light_h)
assert(summer.works.beds[1].growth>w.beds[1].growth and summer.works.beds[1].stress>w.beds[1].stress)
day(s,14)
local frond=w.beds[1];assert(frond.origin=="bank" and frond.wet_h>24)
w.bed=1;act(s,"reap",nil,"frond_crop");local fresh=Herbs.sample(s)
assert(fresh.grade=="fine" and fresh.origin=="garden" and fresh.count==2)
local cold=summer.works.beds[2];summer.works.bed=2
cold.moisture=.5;act(summer,"irrigate",nil,"soil_full");day(summer,-7);assert(cold.frost_h>=23)
cold.moisture=.5;day(summer,14);assert(cold.growth>=32);act(summer,"reap",nil,"frond_crop")
assert(Herbs.sample(summer).grade=="common")
act(s,"split_sample",nil,"divided");local sealed=Herbs.sample(s)
assert(sealed~=fresh and sealed.count==1 and fresh.count==1)
act(s,"split_sample",nil,"one_sample")
local law=Workshop.law(s,"preserve");w.glyph=law.sign;act(s,"press",law.art,"sealed")
local age=sealed.age;local start=fresh.age;b.room=15;Herbs.elapse(s,6*3600)
near(sealed.age,age);near(fresh.age,start+21600);assert(Herbs.vitality(fresh)<.25)
local lacquer=Workshop.law(s,"seal_cell");w.glyph="";act(s,"coat_plate",nil,"no_impression");w.glyph=lacquer.sign
local charge=b.charge;b.charge=0;act(s,"coat_plate",nil,"no_charge");b.charge=charge
act(s,"coat_plate",nil,"plate_coated");assert(w.plates[1].origin=="garden" and w.plates[1].grade=="fine")
act(s,"plate_pick",nil,"plate_selected");act(s,"coat_plate",nil,"plate_coated")
b.charge=0;act(s,"test_plates",nil,"no_charge");b.charge=2000;act(s,"test_plates",nil,"plate_reading")
near(2000-b.charge,.1);local reading=w.plate_reading
assert(reading.a>reading.b and w.plates[1].quality>w.plates[2].quality)
near(reading.a,5*math.exp(-300/(.004*reading.a_ohm)),1e-8)
w.plates[1].remaining=10;local previous=w.plates[1].v
Herbs.elapse(s,20);near(w.plates[1].v,previous*math.exp(-10/(.004*w.plates[1].ohms)-10/(.004*120000)))
near(Herbs.resistance(w.plates[1]),120000)
for _,note in ipairs(s.notes) do assert(type(Notebook.reading(note,function(k)return assert(Words[k],k)end))=="string") end
local legacy=grower();legacy.works.samples=nil;legacy.works.specimen=2;legacy.works.age=4600;legacy.works.sealed=82
legacy.works.beds[1]={seeded=true,growth=7,moisture=.2,stress=0}
legacy.works.shade=true;Workshop.install(legacy);local old=Herbs.sample(legacy)
assert(old.origin=="legacy" and old.count==2 and old.age==4600 and old.sealed==82)
assert(legacy.works.beds[1].shaded and legacy.works.beds[1].species=="emberseed")
near(legacy.works.beds[1].growth,54);Workshop.install(legacy);assert(#legacy.works.samples==1)
act(legacy,"coat_plate",nil,"need_frond")
for i=2,8 do assert(Herbs.store(legacy,"silverfrond","fine","garden",2)) end
assert(not Herbs.store(legacy,"silverfrond","fine","garden",2))
act(legacy,"split_sample",nil,"drawers_full");legacy.outside=true;act(legacy,"divide_rhizome",nil,"drawers_full")
legacy.works.beds[1].growth=115;act(legacy,"reap",nil,"drawers_full")
act(legacy,"compost",nil,"composted");act(legacy,"compost",nil,"composted")
act(legacy,"drawer",nil,"drawer_selected");assert(#legacy.works.samples==7)
