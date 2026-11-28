local s=Campaign.birth(78,"rescue","comfort",{read=function()end})
local m,ui={}, {run=s}
local target,last
local function t(id)return assert(Words[id],id)end
local function fmt(id,...)return string.format(t(id),...) end
local function link(id)return id end
local function action(id)return id end
local function button(text,fn)return {text=text,fn=fn} end
local function menu(id)target=id end
local function act(id,v)last=Scriptorium.act(s,id,v)end
ScriptoriumUI.attach(m,ui,t,fmt,link,action,button,menu,act)
s.outside=true;local _,body,opts=m.scriptorium();assert(#opts==5 and body:find("pledge",1,true))
local _,leaf=m.chord_leaf();assert(leaf:find("exchange",1,true))
s.life.seconds=8*3600;_,body,opts=m.scriptorium();assert(#opts==0 and body:find("empty",1,true))
s.life.seconds=3*3600;s.manuscript.owner=s.opponents[1].id;s.scriptorium.exchanged=true
_,body,opts=m.scriptorium();assert(body:find("red binding",1,true));assert(select(2,m.chord_leaf()):find("Hz",1,true))
local _,empty,mount=m.monochord();assert(empty:find("desk",1,true) and mount[1]=="chord_mount")
s.outside=false;s.scriptorium.where="bench"
local _,settings,list=m.monochord();assert(settings:find("Tension",1,true) and #list==7)
for _,id in ipairs({"chord_length","chord_lever"}) do
    local _,_,buttons=m[id]();for _,v in ipairs(buttons)do v.fn();assert(last=="chord_adjusted" and target=="monochord")end
end
for _,art in ipairs({"rune","enchant"}) do
    Scriptorium.act(s,"chord_art",art);assert(select(2,m.chord_work()):find("Distant strikes",1,true))
    for _,id in ipairs({"chord_first","chord_second"}) do
        local _,_,choices=m[id]();for _,item in ipairs(choices)do item.fn();assert(target=="chord_work" and last=="chord_adjusted")end
    end
    assert(select(2,m.chord_work()):find("Answers heard",1,true))
end
Scriptorium.act(s,"chord_pluck");assert(select(2,m.monochord()):find("Last pluck"))
Scriptorium.act(s,"chord_compare");assert(select(2,m.monochord()):find("beats/s"))
local old,old_sounds=eng,Sounds
local ids={}
eng={audio={play=function(id)ids[#ids+1]=id end}}
Sounds={};ScriptoriumUI.sound(s,"chord_heard");assert(#ids==0)
local c,l=s.scriptorium,Scriptorium.law(s)
Sounds["string_"..c.length.."_"..c.lever]=17;Sounds["pipe_"..l.reference.length.."_"..l.reference.lever]=31
ScriptoriumUI.sound(s,"chord_compared");assert(ids[1]==17 and ids[2]==31)
c.last={reply=true,seconds=s.life.seconds-30}
ScriptoriumUI.sound(s,"chord_listened");assert(#ids==3 and ids[3]==31)
assert(select(2,m.monochord()):find("second tone",1,true));c.last.reply=false
assert(select(2,m.monochord()):find("Nobody answered",1,true));ScriptoriumUI.sound(s,"chord_listened");assert(#ids==3)
Sounds=nil;ScriptoriumUI.sound(s,"chord_compared");eng,Sounds=old,old_sounds
