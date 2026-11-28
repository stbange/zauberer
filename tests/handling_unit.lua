local s=Campaign.birth(123,"research","comfort",{read=function() end})
local m=s.lab.measure
local function input(index,expected)
    local out=Campaign.act(s,"handle",Handling.commands(s)[index])
    assert(out==expected,out)
end
local function near(a,b) assert(math.abs(a-b)<.000001) end
assert(Handling.perform(s,false)=="measure_stale")
local invalid=Handling.commands(s)[5];invalid.amount=777;assert(Handling.perform(s,invalid)=="measure_stale" and m.sequence==0)
input(2,"measure_hold");input(5,"measure_pan");input(7,"measure_dry");input(6,"measure_dry")
input(1,"measure_lifted");input(1,"measure_already");input(2,"measure_placed");input(3,"measure_read")
local latest=m.ledger[#m.ledger];assert(latest.pan_g==72 and latest.verb=="inspect")
local water=s.stock.water;input(4,"measure_adjusted");input(5,"measure_poured");near(water-s.stock.water,.1)
latest=m.ledger[#m.ledger];assert(latest.glass_ml==100 and latest.pan_g==172)
input(4,"measure_adjusted");input(5,"measure_capacity");input(1,"measure_lifted");input(8,"measure_placed");input(6,"measure_pan")
input(7,"measure_returned");near(water,s.stock.water);local source=s.stock.water;s.stock.water=0
input(1,"measure_lifted");input(2,"measure_placed");input(5,"empty");s.stock.water=source
input(4,"measure_adjusted");input(5,"measure_poured");s.batch.stage=1
input(6,"flask_full");assert(m.ml==200);s.batch.stage=0
Life.injure(s.life,"scald",10000);input(6,"unsteady_pour");near(s.batch.water,.18);near(s.batch.spill,.02)
local note=s.notes[#s.notes];assert(note.kind=="measure_charge" and note.measured==200 and note.received==180)
assert(Notebook.reading(note,function(k)return Words[k] end):find("180",1,true))
assert(#m.ledger==16 and m.ledger[1].sequence==m.sequence-15)
local stops=m.stop_ml;local disk={};local store={read=function(k)return disk[k] end,write=function(k,v)disk[k]=v;return true end}
assert(Campaign.persist(s,store));s=assert(Campaign.resume(store));assert(s.lab.measure.stop_ml==stops and s.lab.measure.sequence==m.sequence)
local last=Handling.commands(s);assert(Handling.label(last[7])=="measure.return" and Handling.label(last[8])=="measure.rack")
s.lab.measure=nil;Lab.install(s);assert(s.lab.measure.at=="rack" and #s.lab.measure.ledger==0)
