-- SPDX-License-Identifier: MIT
local function near(a,b) assert(math.abs(a-b)<1e-8,tostring(a).." differs from "..tostring(b)) end
local function tr(key) return assert(Words[key],key) end
local memory={}
local store={read=function(k) return memory[k] end,write=function(k,v) memory[k]=v;return true end}
local s=Campaign.birth(42,"rescue","comfort",store)
local function act(id,value) return Campaign.act(s,id,value) end
local function expect(id,msg,value)
    local result=act(id,value)
    assert(result==msg,id.." reported "..tostring(result))
end
assert(Proof.reference(s)>57 and Proof.reference(s)<58)
near(Proof.transmission(0,10),1)
near(Proof.transmission(4,20),Proof.transmission(4,10)^2)
expect("proof_move","proof_need_fork",1);expect("proof_trade","not_ready")
s.outside=true;s.field.kind="frontier";expect("proof_trade","not_ready");s.field.kind="valley"
s.field.packed_water=2.50;expect("proof_trade","pack_full");s.field.packed_water=0
s.stock.grain=0;expect("proof_trade","empty");s.stock.grain=1;expect("proof_trade","proof_issued")
local p=s.lab.proof
assert(s.stock.grain==0 and p.papers==2 and p.where=="pack");near(Atlas.load(s),.740)
assert(Campaign.persist(s,store));assert(Campaign.resume(store).lab.proof.where=="pack")
expect("proof_read","proof_need_fork");s.outside=false
expect("proof_read","proof_need_mount");expect("proof_mount","proof_mounted");near(Atlas.load(s),0)
s.outside=true;s.stock.grain=1;expect("proof_trade","proof_issued");s.outside=false
assert(p.papers==4 and p.where=="bench");p.papers=2
expect("proof_dose","proof_need_cold");expect("proof_move","not_ready",3)
expect("proof_move","proof_moved",1);expect("proof_read","proof_need_blank")
expect("proof_move","proof_moved",0);local reserve=s.life.charge
expect("proof_read","proof_reading");near(reserve-s.life.charge,2);assert(p.last.reading==1000)
expect("proof_move","proof_moved",2);expect("proof_read","proof_shallow")
expect("prime","poured");p.papers=0;expect("proof_dose","empty");p.papers=2
expect("proof_dose","proof_marked");expect("proof_dose","proof_need_cold")
local b=s.batch
local function balance()
    local m=b.tracer
    near(m.retort+m.receivers[1]+m.receivers[2]+m.waste+m.fixed,Proof.dose_umol)
end
local function receive(cut,r,vapour,caught)
    Proof.collect(b,cut,r,vapour,caught)
    b.collected[r]=b.collected[r]+caught
    balance()
end
receive(1,1,.060,.050);receive(2,1,.030,.030);receive(2,2,.060,.060)
near(b.tracer.receivers[1],.56);near(b.tracer.receivers[2],.72);near(b.tracer.waste,.04)
expect("proof_read","proof_reading");assert(p.last.reading==575)
expect("proof_path","proof_moved");expect("proof_read","proof_reading");assert(p.last.reading==331)
expect("proof_move","proof_moved",1);expect("proof_path","proof_moved")
expect("proof_read","proof_reading");assert(p.last.reading==724)
local note=s.notes[#s.notes];assert(Notebook.title(note,tr):find(tr("loc.proof"),1,true))
assert(Notebook.reading(note,tr):find("72.4%",1,true))
expect("decant","decanted");near(b.tracer.waste,.11);balance()
expect("proof_read","proof_reading");assert(p.last.reading==724)
s.life.charge=1;local clock=s.life.seconds;expect("proof_read","no_charge");assert(s.life.seconds==clock)
b.stage=2;b.cuts[1]=3;expect("mix","mixed",1);near(b.tracer.fixed,.49);balance()
assert(Campaign.persist(s,store))
local resumed=Campaign.resume(store);assert(resumed.lab.proof.last.reading==724)
near(resumed.batch.tracer.fixed,.49)
-- A pre-fork checkpoint has clear tracer-band readings, even if its cuts had been pooled.
s.lab.proof=nil;b.tracer=nil;Lab.install(s);p=s.lab.proof;p.where="bench";p.zeroed=true;p.target=2
s.life.charge=8;expect("proof_read","proof_reading");assert(p.last.reading==1000)
b.late_kg=nil;b.cuts={3,2};b.collected={.05,.030};Lab.install(s)
assert(b.late_kg[1]==false and b.late_kg[2]==.030)
b.receiver=2;expect("decant","decanted");near(b.late_kg[2],.02);expect("decant","decanted");expect("decant","decanted")
assert(b.collected[2]==0 and b.cuts[2]==0 and b.late_kg[2]==0)
local old=s.batch;expect("clean","cleaned");assert(s.batch~=old and not s.batch.tracer and s.lab.proof==p)

local m={};local ui={run=s}
local function fmt(key,...) return string.format(tr(key),...) end
local function action(id,label,value) return {id=id,label=tr(label or "do."..id),value=value} end
Proof.attach(m,ui,tr,fmt,action)
local title,body,options=m.proof_card();assert(title==tr("loc.proof_card") and options[1].id=="proof_trade")
title,body,options=m.proof();assert(#options==6 and body:find("100.0%",1,true))
p.where="pack";title,body,options=m.proof();assert(#options==1 and options[1].id=="proof_mount")
p.where="keeper";title,body,options=m.proof();assert(#options==0 and body==tr("proof.empty_stand"))
