local g=Packs.by_id.glasswright;local s=Campaign.birth(615544448,"rule","favour",{read=function()end})
local p=s.packs.glasswright;local u={run=s}
local function tr(k)return assert(Words[k],k)end
local function fmt(k,...)return string.format(tr(k),...)end
local function baseline()return "Title","Body",{}end
local menus={folio=baseline,window=baseline,custodian=baseline,specimen=baseline}
local function btn(text,fn)return {text=text,fn=fn}end
local function link(k)return btn(tr("loc."..k),function()u.mode=k end) end
local function action(id,label,arg)return btn(tr(label),function() u.action={id,arg} end)end
local parents={}
g.attach(menus,u,tr,fmt,link,action,btn,function(id)u.mode=id end,parents)
for _,pair in ipairs({{"window","glasswright"},{"folio","glass_leaf"},{"custodian","glass_lesson"}}) do
    local _,_,options=menus[pair[1]]();options[1].fn();assert(u.mode==pair[2] and parents[pair[2]]==pair[1])
end
local _,body,options=menus.specimen();options[1].fn();assert(u.action[1]=="glasswright.quarry")
_,body,options=menus.glass_leaf();assert(body:find("woodcuts",1,true) and #options==1)
p.leaf=true;_,_,options=menus.glass_leaf();assert(#options==0)
_,body,options=menus.glass_lesson();assert(body:find("45 seconds",1,true) and #options==1)
p.lesson=true;p.rubbing={device="fish",angle=30}
_,body,options=menus.glass_lesson();options[1].fn();assert(u.action[1]=="glasswright.deliver")
_,body,options=menus.glasswright();assert(body:find("river fish",1,true));options[4].fn();assert(u.mode=="spell" and u.cast_target==g.id)
_,body,options=menus.glass_angles();assert(#options==12 and options[12].text=="165°");options[12].fn();assert(u.action[2]==165)
for _,id in ipairs(World.glyphs) do
    p.mark=id;_,body,options=menus.glass_mount();assert(body:find(tr("part."..id),1,true) and #options==5)
end
local original=eng
local scene,objects,files={}, {}, {}
local num=0
local function load(path,prefix)
    local f=assert(io.open("game/"..path,"rb"));assert(f:read(#prefix)==prefix);f:close()
    num=num+1;files[path]=true;return num
end
eng={asset={load_mesh=function(path)return load(path,"glTF")end,load_texture=function(path)return load(path,"\137PNG")end},
    scene=scene,camera={look_at=function(...) assert(select("#",...)==6)end}}
function scene.spawn(name) num=num+1;objects[num]={name=name};return num end
function scene.set_mesh(id,mesh,mat) assert(mesh>0);objects[id].material=mat end
function scene.set_pos(id,x,y,z) objects[id].x=x;objects[id].y=y end
function scene.set_rot_deg(id,x,y,z) objects[id].angle=z end
function scene.despawn(id) objects[id]=nil end
g.scene(nil);g.scene(s);g.scene(s)
local function entity(name)
    for _,object in pairs(objects) do if object.name=="glasswright_"..name then return object end end
end
s.life.shutters=true;p.wick=s.life.seconds+1200;p.mode="breath";p.from_s=0;p.until_s=p.wick
p.angle=135;g.scene(s)
assert(entity("pointer").angle==-135 and entity("device").material.emissive[1]<entity("field").material.emissive[1])
p.closed=true;g.scene(s);assert(entity("shutter").y==g.point.y)
p.closed=false;s.life.seconds=p.until_s;g.scene(s);assert(entity("flame").y<0)
for _,device in ipairs(g.devices) do
    local other=Campaign.birth(1,"rescue","comfort",{read=function()end})
    Packs.law(other,g.id,"seal").device=device;g.scene(other)
    assert(files["packs/glasswright/assets/"..device..".glb"])
end
assert(g.inspect(s,"glasswright") and g.inspect(s,"glass_angles") and g.inspect(s,"glass_mount") and not g.inspect(s,"folio"))
s.life.dead=true;g.scene(s);assert(not next(objects));eng=original
