local function eq(a,b)assert(a==b,tostring(a).." != "..tostring(b)) end
local function make()
    return Campaign.birth(197,"rescue","favour",{read=function()end})
end
local s=make();local w=s.world
local layout=Codec.load(Codec.save(w.archive))
layout.condenser=nil;layout.charters.hell="realm.hell";layout.charters.order="realm.chaos"
layout.charters.chaos="realm.order";layout.returns.magic=false;layout.backup="lost shelf"
local duplicate=Codec.load(Codec.save(layout))
local route,reason=Archive.solve(w,layout,Archive.stores());eq(route,nil);eq(reason,"condenser")
local plan,changed=Archive.repair(w,layout,Archive.stores());assert(plan and #changed>=5)
local again,repairs=Archive.repair(w,layout,Archive.stores());eq(#repairs,0);eq(Codec.save(plan),Codec.save(again))
Archive.repair(w,duplicate,Archive.stores());eq(Codec.save(duplicate),Codec.save(layout))
eq(layout.charters.hell,"frontier.hell");eq(layout.condenser,"keeper");eq(layout.backup,"bank")
local depleted=Archive.stores();depleted.wood=0;local p,_,why=Archive.repair(w,layout,depleted)
eq(p,nil);eq(why,"breakfast");depleted=Archive.stores();depleted[w.laws[1].ingredient]=0
local _,err=Archive.solve(w,layout,depleted);eq(err,"cast")
depleted=Archive.stores();depleted.chalk=0;_,err=Archive.solve(w,layout,depleted);eq(err,"ritual")
local original=w.laws[2].order;w.laws[2].order={"unobtainable"};_,err=Archive.solve(w,layout,Archive.stores())
eq(err,"samples");w.laws[2].order=original
local bridge=w.archive.charters.heaven;eq(Archive.chart(s,"other","heaven"),"wrong_shelf")
eq(Archive.chart(s,bridge,"heaven"),"chart_copied");eq(Archive.chart(s,bridge,"heaven"),"already_copied")
local a,b=make(),make();a.field.packed_water=1;b.field.packed_water=1
b.manuscript.maps.order=true;local _,slow=Atlas.trip(a,"order",false);local _,fast=Atlas.trip(b,"order",false);assert(fast<slow)
s.world.archive.condenser="bridge"
eq(Campaign.act(s,"borrow"),"tool_elsewhere");eq(Campaign.act(s,"borrow","bridge"),"borrowed");eq(s.loan_record.owner,w.witness)
s.batch.stage=1;eq(Campaign.act(s,"return_loan"),"still_occupied");s.batch.stage=0
eq(Campaign.act(s,"return_loan"),"tool_returned");assert(not s.connected and not s.tools.condenser);eq(s.loan_record.condition,"returned")
eq(Campaign.act(s,"return_loan"),"not_ready");eq(Campaign.act(s,"pack_condenser"),"missing_tool")
s.field.packed_water=2.5;eq(Campaign.act(s,"borrow","bridge"),"pack_full")
s.field.packed_water=2;eq(Campaign.act(s,"borrow","bridge"),"borrowed");assert(Atlas.load(s)>2.6)
eq(Campaign.act(s,"pack_condenser"),"glass_moved");eq(Campaign.act(s,"return_loan"),"need_glass")
s.field.packed_water=2.5;eq(Campaign.act(s,"pack_condenser"),"pack_full")
s.field.packed_water=0;s.connected=true;eq(Campaign.act(s,"pack_condenser"),"still_occupied")
s.connected=false;eq(Campaign.act(s,"pack_condenser"),"glass_moved");eq(Campaign.act(s,"return_loan"),"tool_returned")
local old=make();old.rival_claim=true;old.manuscript=nil;Archive.install(old);eq(old.manuscript.owner,old.opponents[1].id)
eq(Archive.recover(s,"keeper",true),"not_ready")
local due=s.opponents[1].next;s.life.seconds=due;Atlas.advance(s,0);assert(Archive.owner(s))
eq(Campaign.act(s,"quote","register"),"loan_trail");eq(Archive.recover(s,"nowhere",false),"wrong_shelf")
local other=Codec.load(Codec.save(s));s.stock.binder=0;eq(Archive.recover(s,"keeper",true),"empty")
s.stock.binder=1;eq(Campaign.act(s,"clerk_copy","keeper"),"archive_rubbing");eq(s.manuscript.relationship,1)
eq(s.stock.binder,0);eq(Archive.recover(s,"keeper",true),"already_copied")
eq(Campaign.act(other,"rubbing",other.world.archive.backup),"archive_rubbing");eq(other.manuscript.fee,0)
assert(not Archive.owner(s) and not Archive.owner(other))
local function tr(k)return assert(Words[k],k)end
eq(Notebook.still_clue(s,tr),Notebook.still_clue(other,tr))
for _,note in ipairs(s.notes) do assert(Notebook.reading(note,tr)) end
local at=make();at.field.kind="realm";at.field.axis="order";at.world.archive.returns.order=false
eq(Atlas.leave(at),"route_closed")
for _,goal in ipairs(World.vows) do
    local x=make();local rival=x.opponents[1];rival.goal=goal
    x.life.seconds=rival.next*3;Atlas.advance(x,x.life.seconds)
    eq(rival.site,({rescue="hell",rule="order",research="magic",defend="heaven"})[goal])
end
