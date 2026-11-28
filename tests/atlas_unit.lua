local function equal(a,b) assert(a==b,tostring(a).." / "..tostring(b)) end
local function make(vow,seed)
    return Campaign.birth(seed or 33,vow or "rescue","comfort",{read=function()end})
end
local function call(s,id,value,expected)
    local msg,seconds=Campaign.act(s,id,value)
    equal(msg,expected);return seconds
end
local function visit(s,axis)
    local f=s.field
    if f.packed_water<.2 then s.stock.water=2;call(s,"pack_water",nil,"packed_water") end
    call(s,"route",axis,"frontier_reached");equal(f.kind,"frontier")
    assert(Atlas.site(s).person and Atlas.site(s).faction)
    call(s,"field_note",nil,"field_measured")
    if axis=="heaven" then call(s,"offer",nil,"offered_grain")
    elseif axis=="hell" then call(s,"petition",nil,"seal_given")
    elseif axis=="order" then
        call(s,"gate_sign",Atlas.site(s).sigil,"scribed")
        while f.bearing~=Atlas.site(s).bearing do call(s,"gate_turn",nil,"turn_marker") end
    elseif axis=="chaos" then while f.bearing~=f.drift do call(s,"gate_turn",nil,"turn_marker") end
    elseif axis=="magic" then s.discoveries.cast=true
    elseif axis=="mundane" then call(s,"hand_release",nil,"hand_release") end
    call(s,"threshold",nil,"realm_entered");equal(f.kind,"realm")
end
local function evidence(s)
    call(s,"take_proof",nil,"inspect_first");call(s,"field_note",nil,"field_measured")
    call(s,"take_proof",nil,"realm_evidence");call(s,"take_proof",nil,"already_copied")
end
local function back(s)
    local f=s.field
    call(s,"back_realm",nil,"frontier_return")
    call(s,"field_crop",nil,"gathered");call(s,"field_crop",nil,"already_copied")
    if f.packed_water<.2 then s.stock.water=2;call(s,"pack_water",nil,"packed_water") end
    call(s,"valley",nil,"road_home");equal(f.kind,"valley")
end
for i,axis in ipairs(Atlas.axes) do
    local s=make("rescue",i*15);local f=s.field
    call(s,"threshold",nil,"route_closed");call(s,"back_realm",nil,"route_closed");call(s,"route",axis,"need_pack")
    call(s,"route","lost","route_closed");call(s,"valley",nil,"route_closed")
    call(s,"pack_water",nil,"packed_water");call(s,"route",axis,"frontier_reached");call(s,"threshold",nil,"gate_"..axis)
    call(s,"valley",nil,"road_home");s.life.exposure=0;s.life.hydration=1;s.life.nutrition=1;s.life.injury=0
    visit(s,axis);evidence(s);back(s);assert(f.route_cost>0 and f.samples==1 and f.provenance[axis])
    for _,entry in ipairs(s.notes) do assert(type(Notebook.reading(entry,function(k)return assert(Words[k],k) end))=="string") end
end
local original=make("rescue",1997).world
local decoration=World.stream(original.seed,349)
for i=1,80 do decoration(99) end
local repeated=make("rescue",1997).world
equal(Codec.save(original.laws),Codec.save(repeated.laws));equal(Codec.save(original.sites),Codec.save(repeated.sites))
equal(original.witness,repeated.witness)
local s=make();local f=s.field
call(s,"pack_food",nil,"need_breakfast");s.life.meal=true;call(s,"pack_food",nil,"packed_food")
call(s,"coat",nil,"coat_changed");assert(s.life.coat);s.stock.water=0;call(s,"pack_water",nil,"empty")
f.packed_water=2.5;call(s,"pack_water",nil,"pack_full");call(s,"pack_food",nil,"pack_full")
call(s,"coat",nil,"coat_changed");call(s,"coat",nil,"pack_full");call(s,"unpack",nil,"unpacked")
equal(f.packed_water,0);equal(f.packed_food,0);call(s,"ward",nil,"unfinished");call(s,"council",nil,"unfinished")
call(s,"reproduce",nil,"unfinished");call(s,"fulfil",nil,"unfinished");call(s,"recognise",1,"unfinished")
call(s,"until_prediction",nil,"need_prediction");call(s,"offer",nil,"not_ready")
visit(s,"hell");call(s,"descend",nil,"need_lantern");evidence(s);s.tools.anchor=true;s.life.charge=0
call(s,"descend",nil,"no_charge");s.life.charge=60000
call(s,"descend",nil,"deep_step");call(s,"descend",nil,"deep_step");equal(f.depth,2)
call(s,"back_realm",nil,"route_closed");call(s,"descend",nil,"need_imprint")
call(s,"press_seal","missing","wrong_imprint");call(s,"press_seal",Atlas.site(s).sigil,"sealed_imprint")
call(s,"press_seal",Atlas.site(s).sigil,"already_copied");call(s,"descend",nil,"deepest")
call(s,"descend",nil,"deepest");call(s,"recognise",s.world.kin%4+1,"stranger");call(s,"recognise",s.world.kin,"found_kin")
call(s,"recognise",s.world.kin,"already_met");call(s,"fulfil",nil,"unfinished")
local legacy=Codec.load(Codec.save(s));legacy.field.level=nil;legacy.field.imprint=nil
Atlas.install(legacy);equal(legacy.field.level,3);assert(legacy.field.imprint)
legacy.field.kind="valley";legacy.field.level=nil;Atlas.install(legacy);equal(legacy.field.level,0)
for i=2,0,-1 do equal(call(s,"ascend",nil,"upper_circle"),240);equal(f.level,i);equal(f.depth,3) end
call(s,"ascend",nil,"not_ready");back(s);call(s,"fulfil",nil,"vow_kept");call(s,"fulfil",nil,"vow_kept")
local rule=make("rule");rule.field.evidence={order=true,mundane=true}
call(rule,"council",nil,"council_called");call(rule,"council",nil,"council_wait")
for i=1,3 do call(rule,"watch",nil,"kept_watch") end
call(rule,"council",nil,"allegiance");call(rule,"fulfil",nil,"vow_kept")
local scholar=make("research");scholar.field.evidence={magic=true,chaos=true};scholar.discoveries.cast=true
call(scholar,"reproduce",nil,"need_prediction");call(scholar,"predict",nil,"predicted");call(scholar,"reproduce",nil,"wrong_hour")
call(scholar,"until_prediction",nil,"kept_watch");call(scholar,"reproduce",nil,"reproduced");call(scholar,"fulfil",nil,"vow_kept")
local ward=make("defend");ward.field.evidence={heaven=true,hell=true};ward.tools.anchor=true;ward.life.charge=40
call(ward,"ward",nil,"no_charge");ward.life.charge=100000;call(ward,"ward",nil,"ward_laid")
ward.life.charge=4;Campaign.spend(ward,10);equal(ward.field.wards,0);ward.life.charge=100000
call(ward,"ward",nil,"ward_laid");call(ward,"watch",nil,"kept_watch");equal(ward.field.wards,3)
call(ward,"ward",nil,"ward_held");call(ward,"fulfil",nil,"vow_kept")
-- The opponents' choices depend only on spent time. Inventory, debt and locations persist.
local a,b=make("defend"),make("defend");local initial=Codec.save(a.opponents)
Atlas.advance(a,0);equal(Codec.save(a.opponents),initial)
a.life.seconds=8*86400;Atlas.advance(a,8*86400)
for i=1,192 do b.life.seconds=i*3600;Atlas.advance(b,3600) end
equal(Codec.save(a.opponents),Codec.save(b.opponents));assert(a.opponents[1].claims>6)
for i=1,20 do a.life.seconds=i*60;Campaign.act(a,"petition") end
assert(#a.field.trace<=16)
