local vault={read=function()end}
local function born(seed) return Campaign.birth(seed,"research","comfort",vault) end
local function near(a,b) assert(math.abs(a-b)<.000001,tostring(a).." / "..tostring(b)) end
local function expect(s,id,value,expected)
    local msg,seconds=Inkbench.act(s,id,value);assert(msg==expected,id.." gave "..tostring(msg).." wanted "..tostring(expected))
    return seconds
end
local function guild(s)
    local h=s.world.copyhouse;s.outside=true;s.field.kind="valley";s.x=h.x;s.z=h.z
end
local function bench(s)
    s.x=2.54;s.z=.46;s.outside=false
end
local function check_ledger(j)
    local r=j.run;local x=j.extract
    near(j.waste+j.spent+(r and r.blue+r.amber or 0)+(x and x.mg or 0),j.issued)
end
local a,b=born(615544448),born(822657984)
local la,lb=Inkbench.law(a),Inkbench.law(b)
assert(la.art=="alchemy" and lb.art=="rune" and la.lot~=lb.lot and la.solvent~=lb.solvent)
assert(World.signature(la)==World.signature(lb))
local signature=World.signature(la);a.world.inklaw=nil;assert(not pcall(Inkbench.extend,a.world));a.world.inklaw=#a.world.laws
assert(World.signature(Inkbench.law(a))==signature)
local simple={ink=nil};assert(Inkbench.weight(simple)==0);Inkbench.advance(simple,400)
local s=a;local j=s.ink
expect(s,"other",nil,nil);expect(s,"ink_loan",nil,"ink_lender_away")
expect(s,"ink_dig",9,"ink_far");expect(s,"ink_dig",1.25,"ink_far")
expect(s,"ink_dig","fish","ink_far");expect(s,"ink_dig",1,"ink_far")
expect(s,"ink_elute",nil,"ink_far");assert(not Inkbench.at(s,2))
guild(s);s.life.seconds=7*3600;expect(s,"ink_loan",nil,"ink_lender_away")
s.life.seconds=0;local old=s.field.packed_water;s.field.packed_water=3
expect(s,"ink_loan",nil,"pack_full");s.field.packed_water=old
s.stock.binder=0;expect(s,"ink_loan",nil,"empty");expect(s,"ink_supply",nil,"empty")
s.stock.binder=3;expect(s,"ink_return",nil,"ink_not_carried")
expect(s,"ink_loan",nil,"ink_borrowed");near(Inkbench.weight(s),.085)
expect(s,"ink_loan",nil,"ink_out");expect(s,"ink_return",nil,"ink_returned");assert(s.stock.binder==3)
expect(s,"ink_supply",nil,"ink_restocked");near(j.salt_g,1.8);assert(j.threads==6 and j.strips==7)
expect(s,"ink_loan",nil,"ink_borrowed");bench(s);assert(Inkbench.at(s,"bench"))
expect(s,"ink_loupe",nil,"ink_lens_missing");expect(s,"ink_focus",25,"ink_lens_missing")
expect(s,"ink_mount",nil,"ink_unfolded");near(Inkbench.weight(s),0)
expect(s,"ink_mount",nil,"ink_not_carried");s.field.packed_water=3
expect(s,"ink_pack",nil,"pack_full");s.field.packed_water=0;expect(s,"ink_pack",nil,"ink_packed")
expect(s,"ink_pack",nil,"ink_not_carried");expect(s,"ink_mount",nil,"ink_unfolded")
expect(s,"ink_depth",99,"not_ready");expect(s,"ink_lid",nil,"ink_setting");expect(s,"ink_lid",nil,"ink_setting")
expect(s,"ink_solvent","brine","ink_setting");expect(s,"ink_wait",nil,"ink_waited")
expect(s,"ink_spot",nil,"ink_need_blank");expect(s,"ink_dip",nil,"ink_need_spot");expect(s,"ink_stop",nil,"ink_dry")
expect(s,"ink_read",nil,"ink_dry");expect(s,"ink_cut","blue","ink_no_cut")
expect(s,"ink_elute",nil,"ink_no_cut");expect(s,"ink_rock",nil,"ink_need_eluent")
expect(s,"ink_reveal",nil,"ink_no_reading");expect(s,"ink_copy",nil,"ink_faded")
j.strips=0;expect(s,"ink_strip",nil,"ink_no_strip");j.strips=8;expect(s,"ink_strip",nil,"ink_mounted")
j.threads=0;expect(s,"ink_spot",nil,"ink_no_thread");j.threads=8;expect(s,"ink_spot",nil,"ink_spotted")
s.stock.water=0;j.salt_g=0;expect(s,"ink_dip",nil,"ink_no_salt");j.salt_g=1;expect(s,"ink_dip",nil,"empty")
s.stock.water=.30;expect(s,"ink_depth",12,"ink_setting");expect(s,"ink_dip",nil,"ink_washed");near(j.waste,2);check_ledger(j)
expect(s,"ink_depth",2,"ink_setting")
local function fresh()
    expect(s,"ink_strip",nil,"ink_mounted");expect(s,"ink_spot",nil,"ink_spotted");expect(s,"ink_dip",nil,"ink_wicking")
end
fresh();expect(s,"ink_stop",nil,"ink_blotted");expect(s,"ink_read",nil,"ink_no_reading")
expect(s,"ink_solvent","water","ink_setting");fresh()
s.life.room=20;Inkbench.advance(s,25);near(Inkbench.front(j.run),22);Inkbench.advance(s,75);near(Inkbench.front(j.run),42)
near(Inkbench.band(j.run,"blue"),10+.32*32)
local restored=Codec.load(Codec.save(s));Inkbench.install(restored);assert(restored.ink.run.phase=="wet")
expect(restored,"ink_lid",nil,"ink_setting");Inkbench.advance(restored,10);near(restored.ink.run.wick,1600+16*.7*10)
restored.life.room=0;local now=restored.ink.run.wick;Inkbench.advance(restored,10)
assert(restored.ink.run.wick-now<16*.7*10)
Inkbench.advance(s,1e6);near(j.run.elapsed,(85-2)^2/16);near(Inkbench.front(j.run),85);assert(j.run.phase=="edge")
expect(s,"ink_stop",nil,"ink_blotted");expect(s,"ink_read",nil,"ink_no_reading")
expect(s,"ink_solvent",la.solvent,"ink_setting");fresh();Inkbench.advance(s,133);expect(s,"ink_stop",nil,"ink_blotted")
expect(s,"ink_read",nil,"ink_reading");local n=j.last;near(n.blue,math.floor(Inkbench.band(j.run,"blue")+.5))
expect(s,"ink_reveal",nil,"ink_select");expect(s,"ink_method","rune","ink_setting")
s.stock.chalk=0;expect(s,"ink_reveal",nil,"empty");s.stock.chalk=3
expect(s,"ink_mark",la.sign,"ink_setting");expect(s,"ink_reveal",nil,"ink_silent");assert(not Inkbench.visible(s))
expect(s,"ink_method","alchemy","ink_setting");expect(s,"ink_reveal",nil,"ink_need_eluent")
expect(s,"ink_cut","blue","ink_cut");expect(s,"ink_cut","blue","ink_no_cut");expect(s,"ink_read",nil,"ink_no_reading")
s.stock.water=0;expect(s,"ink_elute",nil,"empty");s.stock.water=.30
expect(s,"ink_elute",nil,"ink_eluted");expect(s,"ink_elute",nil,"ink_no_cut");expect(s,"ink_reveal",nil,"ink_silent");check_ledger(j)
expect(s,"ink_cut","amber","ink_cut");expect(s,"ink_elute",nil,"ink_eluted")
for i=1,la.turns do expect(s,"ink_rock",nil,"ink_rocked") end
s.life.charge=2;expect(s,"ink_reveal",nil,"no_charge");s.life.charge=160
near(expect(s,"ink_reveal",nil,"ink_visible"),10);near(s.life.charge,130);check_ledger(j)
expect(s,"ink_reveal",nil,"ink_already_lit")
local finish=j.visible_until;s.life.seconds=finish-19;expect(s,"ink_copy",nil,"ink_fading")
s.life.seconds=finish-20;expect(s,"ink_copy",nil,"ink_deed");expect(s,"ink_copy",nil,"already_copied")
s.life.seconds=finish;assert(not Inkbench.visible(s) and j.deed_note.carving==Inkbench.carvings[s.world.inkcache])
for i=1,3 do
    guild(s);s.x,s.z=Inkbench.marker(s,i);assert(Inkbench.at(s,i))
    expect(s,"ink_dig",i,"ink_opened")
    if i==s.world.inkcache then
        s.field.packed_water=3;expect(s,"ink_dig",i,"pack_full");s.field.packed_water=0
        expect(s,"ink_dig",i,"ink_cache_found");near(Inkbench.weight(s),.110)
    end
    expect(s,"ink_dig",i,"ink_stone_empty")
end
assert(j.lifts==3);bench(s);expect(s,"ink_loupe",nil,"ink_lens_fitted");expect(s,"ink_focus",65,"ink_setting")
s.stock.water=.80;j.strips=6;j.threads=6;j.salt_g=1.6
fresh();Inkbench.advance(s,140);expect(s,"ink_stop",nil,"ink_blotted");expect(s,"ink_read",nil,"ink_reading")
near(j.last.blue,math.floor(Inkbench.band(j.run,"blue")*10+.5)/10)
expect(s,"ink_cut","blue","ink_cut");expect(s,"ink_cut","amber","ink_cut");check_ledger(j)
expect(s,"ink_strip",nil,"ink_mounted");check_ledger(j)
local t=function(k)return assert(Words[k],k)end
assert(InkUI.deed(s,t)==InkUI.note(j.deed_note,t));assert(InkUI.note(n,t):find("Migration ratios",1,true))
assert(InkUI.note({kind="ink_cache_found"},t)==Words["msg.ink_cache_found"])

