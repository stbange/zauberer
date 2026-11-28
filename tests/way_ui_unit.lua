local s=Campaign.birth(615544448,"rescue","comfort",{read=function()end})
Stair.enter(s,false);s.stair.angle=math.pi
local ui={run=s};local m={patternbook=function()return "book","text",{} end}
local back={};local at
local function t(k)return assert(Words[k],k) end
local function fmt(k,...)return string.format(t(k),...)end
local function label(id)return {label=t("loc."..id),id=id} end
local function act(id,v) return Waypact.act(s,id,v) end
local function action(id)return {label=t("do."..id)} end
local function button(text,fn)return {label=text,run=fn} end
WayUI.attach(m,ui,t,fmt,label,action,button,function(id)at=id end,act,back)
local _,_,opts=m.patternbook();assert(opts[1].id=="waybill")
local _,text=m.waybill();assert(text:find(t("spirit.2"),1,true))
_,text,opts=m.way_altar();assert(#opts==8 and text:find(t("way.empty"),1,true))
opts[2].run();assert(at=="way_counter" and ui.way_socket==2)
_,_,opts=m.way_counter();opts[1].run();assert(s.waypact.sockets[2]=="bell" and at=="way_altar")
_,_,opts=m.way_bearing();opts[3].run();assert(s.waypact.bearing==3)
_,_,opts=m.way_method();opts[1].run();assert(s.waypact.art=="summon")
_,_,opts=m.way_clause();opts[2].run();assert(s.waypact.name==2)
_,_,opts=m.way_method();opts[2].run()
_,_,opts=m.way_clause();opts[1].run();assert(s.waypact.mark==World.glyphs[1])
_,_,opts=m.way_route();opts[4].run();assert(s.waypact.axis=="chaos" and at=="way_terms")
_,text=m.way_terms();assert(text:find(t("frontier.chaos"),1,true))
s.waypact.answered=true;_,text=m.way_altar();assert(text:find(t("way.legible"),1,true))
_,text=m.way_terms();assert(text:find(t("way.legible"),1,true))
s.waypact.art="summon";_,text=m.way_altar();assert(text:find(t("way.answer"),1,true))
_,text=m.road_companion();assert(text==t("way.answer"))
s.waypact.answered=false;s.waypact.bond={axis="hell",art="summon",remaining=60,watts=2}
_,text=m.road_companion();assert(text:find(t("frontier.hell"),1,true))
_,text=m.way_terms();assert(text:find("60 J",1,true))
s.waypact.bond.art="ritual";_,text=m.waylight();assert(text:find("0.5",1,true))
s.waypact.bond=nil;s.waypact.last={axis="hell",taken=100,refund=21500,metres=0}
_,text=m.way_terms();assert(text:find("21500",1,true))
_,text=m.road_companion();assert(text==t("way.house.gone"))
_,text=m.waylight();assert(text==t("way.house.gone"))
_,text=m.house_keeper();assert(text==t("way.house.gone"))
s.works.invited=true;_,text=m.house_keeper();assert(text==t("way.house.invited"))
s.works.invited=false;s.works.contract=2;s.works.term="meal"
_,text=m.house_keeper();assert(text==t("way.house.meal"))
assert(back.way_clause=="way_altar" and back.waybill=="patternbook")
