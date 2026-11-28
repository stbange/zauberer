local s=Campaign.birth(615544448,"research","comfort",{read=function()end})
local u={run=s}
local function t(k)return assert(Words[k],k)end
local function fmt(k,...)return string.format(t(k),...)end
local function option(id,key,v)return {id=id,text=t(key or "do."..id),value=v}end
local function link(id)return option(id,"loc."..id)end
local function button(text,callback)return {text=text,perform=callback}end
local mode,last=nil,nil
local function menu(id)mode=id end
local function act(id,v)last={id,v};Inkbench.act(s,id,v)end
local function base()return "Book","Return",{}end
local m={scriptorium=base,alchemy=base};local back={}
InkUI.attach(m,u,t,fmt,link,option,button,menu,act,back)
local _,body,options=m.scriptorium();assert(options[1].id=="ink_parcel")
s.life.seconds=3600*7;_,_,options=m.scriptorium();assert(#options==0)
s.life.seconds=0;_,_,options=m.alchemy();assert(options[1].id=="inkbench")
_,body=m.ink_parcel();assert(body:find("salt water",1,true))
_,body=m.ink_book();assert(body:find("10 mm",1,true))
s.x=2.54;s.z=.46
local j=s.ink;_,body=m.inkbench();assert(not body:find("100 mm",1,true))
j.lens="bench";_,body=m.inkbench();assert(body:find("100 mm",1,true))
_,body,options=m.ink_glass();assert(body:find("45 mm",1,true));options[1].perform();assert(last[1]=="ink_focus" and last[2]==25)
_,body,options=m.ink_settings();options[5].perform();assert(last[2]==12)
_,body=m.ink_stripboard();assert(body:find("No strip fitted",1,true))
j.run={phase="wet",depth=2,solvent="water",lot=2,blue=.8,amber=1.2,wick=1600,elapsed=100}
_,body,options=m.ink_stripboard();assert(body:find("Front 42.0 mm",1,true) and options[#options].id=="ink_glass")
j.last={kind="ink_reading",front=42,blue=28,amber=35,solvent="water",elapsed=100}
j.lens="cache";_,body=m.ink_stripboard();assert(body:find("Migration ratios",1,true) and body:find("Front 42 mm",1,true))
j.run.blue=0;_,body=m.ink_stripboard();assert(body:find("Blue no separate band",1,true))
j.run.phase="washed";_,body=m.ink_stripboard();assert(body:find("washed into the bath",1,true))
_,body=m.ink_developer();assert(body:find("Dry glass",1,true))
j.extract={band="amber",mg=1.2,turns=2,eluted=true};j.method="rune";j.mark="gate"
_,body=m.ink_developer();assert(body:find("1.20 mg",1,true));_,_,options=m.ink_plate()
options[3].perform();assert(last[2]==World.glyphs[3] and mode=="ink_developer")
_,body=m.vellum();assert(body==Words["ink.folded"]);j.where="bench";_,body=m.vellum()
assert(body:find(Words["ink.blank_deed"],1,true));j.visible_until=500;_,body=m.vellum();assert(body:find("road glass",1,true))
for i=1,3 do
    _,body=m["ink_stone_"..i]();assert(body==Words["ink.snow"])
    j.dug[i]=true;_,body=m["ink_stone_"..i]();assert(body==Words[i==s.world.inkcache and "ink.box" or "ink.cavity"])
end
u.ink_origin="alchemy";u.vellum_origin="ink_developer";assert(back.inkbench()=="alchemy" and back.vellum()=="ink_developer")
u.ink_origin=nil;u.vellum_origin=nil;assert(back.inkbench()=="walk" and back.vellum()=="inkbench")

