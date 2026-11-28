local function born(seed)
    return Campaign.birth(seed,"rescue","comfort",{read=function()end})
end
local function expect(s,id,v,result)
    local m=Waypact.act(s,id,v);assert(m==result,tostring(m).." vs "..tostring(result))
end
local function near(a,b) assert(math.abs(a-b)<.00001,tostring(a).." vs "..tostring(b)) end
local function correct(s)
    local l=Waypact.law(s);local w=s.waypact
    expect(s,"way_art",l.art,"way_adjusted");expect(s,"way_face",l.facing,"way_adjusted")
    if l.art=="summon" then expect(s,"way_name",s.world.spirit,"way_adjusted")
    else expect(s,"way_mark",l.sign,"way_adjusted") end
    for i,v in ipairs(l.order) do expect(s,"way_set",{i,v},"way_adjusted") end
    expect(s,"way_route","hell","way_adjusted")
    return l,w
end
local a=born(615544448);local b=born(822657984)
local la,lb=Waypact.law(a),Waypact.law(b);assert(la.art=="summon" and lb.art=="ritual")
assert(World.signature(la)==World.signature(lb) and World.index(a.world.laws))
local two=Codec.load(Codec.save(la));two.uses=2;assert(World.signature(two)~=World.signature(la))
two.uses=-1;assert(not pcall(World.signature,two))
for _,s in ipairs({a,b}) do
    assert(not Waypact.active_spirit(nil));assert(not Waypact.active_spirit(s));Waypact.advance(s,17)
    expect(s,"food",nil,nil);expect(s,"way_copy",nil,"way_far");expect(s,"way_sign",nil,"way_far")
    s.outside=true
    expect(s,"way_copy",nil,"way_copy");expect(s,"way_copy",nil,"already_copied")
    local n=s.notes[#s.notes]
    local t=function(k)return assert(Words[k],k) end
    assert(Notebook.title(n,t):find(Words["loc.waybill"],1,true));assert(Notebook.reading(n,t):find(Words["way.token."..la.order[1]],1,true))
    Stair.enter(s,false);s.stair.angle=math.pi
    expect(s,"way_sign",nil,"way_silent");expect(s,"way_set",{4,"bell"},"not_ready")
    expect(s,"way_set",{1,"rope"},"not_ready");expect(s,"way_set",false,"not_ready")
    expect(s,"way_face",7,"not_ready");expect(s,"way_name",7,"not_ready")
    expect(s,"way_mark","moon","not_ready");expect(s,"way_route","vault","not_ready");expect(s,"way_x",nil,"not_ready")
    expect(s,"way_call",nil,"way_choose")
    local l,w=correct(s)
    local offering=l.art=="summon" and "grain" or "chalk"
    w.learned=false;expect(s,"way_call",nil,"way_unknown");w.learned=true
    s.stock[offering]=0;expect(s,"way_call",nil,"empty");s.stock[offering]=20
    expect(s,"way_set",{2,l.order[1]},"way_adjusted");assert(w.sockets[1]=="" and w.sockets[2]==l.order[1])
    expect(s,"way_call",nil,"way_scattered");correct(s)
    expect(s,"way_face",l.facing%4+1,"way_adjusted");expect(s,"way_call",nil,"way_scattered");correct(s)
    expect(s,"way_art",l.art=="summon" and "ritual" or "summon","way_adjusted")
    expect(s,"way_call",nil,"way_scattered");correct(s)
    if l.art=="summon" then
        s.works.invited=true;expect(s,"way_call",nil,"way_employed");assert(Waypact.active_spirit(s)=="invited")
        s.works.invited=false;s.works.contract=90;assert(Waypact.active_spirit(s)=="water")
        expect(s,"way_call",nil,"way_employed");s.works.contract=0
        expect(s,"way_name",s.world.spirit%4+1,"way_adjusted");expect(s,"way_call",nil,"no_answer");correct(s)
    else
        for _,v in ipairs(World.glyphs) do if v~=l.sign then expect(s,"way_mark",v,"way_adjusted");break end end
        expect(s,"way_call",nil,"way_blank");correct(s)
    end
    expect(s,"way_release",nil,"way_dismissed")
    expect(s,"way_call",nil,l.art=="summon" and "way_heard" or "way_chalked")
    if l.art=="summon" then assert(Waypact.active_spirit(s)=="audience" and Workshop.act(s,"invite")=="way_employed") end
    local grain=s.stock[offering];expect(s,"way_call",nil,l.art=="summon" and "way_heard" or "way_chalked");assert(s.stock[offering]==grain)
    expect(s,"way_route","hell","way_adjusted");assert(w.answered)
    s.life.charge=2;expect(s,"way_sign",nil,"no_charge")
    s.life.charge=30000;expect(s,"way_sign",nil,"way_signed");near(s.life.charge,8400)
    if l.art=="summon" then assert(Waypact.active_spirit(s)=="guide" and Workshop.act(s,"invite")=="way_employed") end
    assert(Notebook.reading(s.notes[#s.notes],t):find(Words["frontier.hell"],1,true))
    expect(s,"way_set",{1,"bell"},"way_bound")
    assert(not Waypact.protect(s,"order",20,5) and not Waypact.protect(s,"hell",6001,10))
    assert(not Waypact.protect(s,"hell",100,10801))
    Campaign.spend(s,90);near(w.bond.remaining,21420);expect(s,"way_release",nil,"way_released")
    near(s.life.charge,29820);assert(w.uses==0 and Notebook.reading(s.notes[#s.notes],t):find("21420",1,true))
    expect(s,"way_call",nil,l.art=="summon" and "way_heard" or "way_chalked")
    expect(s,"way_sign",nil,"way_signed");assert(Waypact.protect(s,"hell",6000,500))
    assert(not Waypact.protect(s,"hell",100,20));expect(s,"way_release",nil,"way_travelling")
    Campaign.spend(s,510);assert(w.uses==1 and w.last.reason=="way_kept")
    near(w.last.taken,1000);near(w.last.refund,20600);near(s.life.charge,28820)
    expect(s,"way_call",nil,l.art=="summon" and "way_heard" or "way_chalked");expect(s,"way_sign",nil,"way_signed")
    s.life.seconds=s.life.seconds+10801;Waypact.advance(s,10801)
    assert(w.last.reason=="way_lapsed" and w.last.refund==0)
    s.life.dead=true;assert(Waypact.active_spirit(s)==nil)
end
