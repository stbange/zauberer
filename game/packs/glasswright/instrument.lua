-- SPDX-License-Identifier: MIT
local glass=Packs.by_id.glasswright
if not glass then return end

local function extend(menus,id,extra)
    local original=menus[id]
    menus[id]=function()
        local title,body,options=original()
        options[#options+1]=extra()
        return title,body,options
    end
end

function glass.attach(m,ui,t,fmt,link,action,button,menu,parents)
    parents.glasswright="window";parents.glass_angles="glasswright";parents.glass_mount="glasswright"
    parents.glass_leaf="folio";parents.glass_lesson="custodian"
    extend(m,"window",function() return link("glasswright") end)
    extend(m,"folio",function() return link("glass_leaf") end)
    extend(m,"custodian",function() return link("glass_lesson") end)
    extend(m,"specimen",function() return action("glasswright.quarry","do.glass_quarry") end)
    local function reading(p)
        local input,left,right=glass.read(ui.run,p)
        return fmt("glass.scale",p.angle,input,left,right)
    end
    local function source(id)
        local p=ui.run.packs.glasswright
        local lines=Notebook.passages(glass.lesson(ui.run,id),t)
        return p,lines,p[id] and {} or {action("glasswright."..id,"do.glass_"..id)}
    end
    function m.glass_leaf()
        local _,lines,options=source("leaf")
        return t("loc.glass_leaf"),t("glass.leaf_body").."\n\n"..lines,options
    end
    function m.glass_lesson()
        local p,lines,options=source("lesson")
        if p.rubbing and not p.paid then options[#options+1]=action("glasswright.deliver","do.glass_deliver") end
        return t("loc.glass_lesson"),t("glass.lesson_body").."\n\n"..lines,options
    end
    function m.glass_angles()
        local options={}
        for degrees=0,165,15 do
            local option=action("glasswright.turn","loc.glass_angles",degrees)
            option.text=fmt("glass.degree",degrees)
            options[#options+1]=option
        end
        return t("loc.glass_angles"),reading(ui.run.packs.glasswright),options
    end
    function m.glass_mount()
        local p=ui.run.packs.glasswright;local opts={}
        for _,sign in ipairs(World.glyphs) do opts[#opts+1]=action("glasswright.mark","part."..sign,sign) end
        opts[#opts+1]=action("glasswright.mount","do.glass_incise","rune")
        opts[#opts+1]=action("glasswright.mount","do.glass_enchant","enchant")
        return t("loc.glass_mount"),fmt("glass.seat",t(p.mark=="" and "blank" or "part."..p.mark),ui.run.stock.binder),opts
    end
    function m.glasswright()
        local s=ui.run;local p=s.packs.glasswright
        local body=reading(p).."\n"..fmt("glass.lamp",math.max(0,p.wick-s.life.seconds),p.tapers,s.stock.clearspar or 0,
            t(p.closed and "closed" or "open"))
        if p.rubbing then body=body.."\n"..fmt("glass.proof",t("glass.device."..p.rubbing.device)) end
        return t("loc.glasswright"),body.."\n\n"..t("glass.desk"),{
            link("glass_angles"),action("glasswright.light","do.glass_light"),action("glasswright.screen","do.glass_screen"),
            button(t("do.glass_cast"),function() menu("spell");ui.cast_target=glass.id end),
            link("glass_mount"),action("glasswright.trace","do.glass_trace"),action("glasswright.record","do.glass_record"),
            action("glasswright.watch","do.glass_watch")}
    end
end

local meshes,entities={},{}
local previous={}
local textured
local function put(id,shape,paint)
    if not meshes[shape] then meshes[shape]=eng.asset.load_mesh("packs/glasswright/assets/"..shape..".glb") end
    assert(meshes[shape]>0,shape)
    local ent=entities[id] or eng.scene.spawn("glasswright_"..id)
    entities[id]=ent;eng.scene.set_mesh(ent,meshes[shape],paint)
    return ent
end
local function light(level)
    -- Both fields use the same exposure, with a small dark-current pedestal.
    local v=.008+1.40*level/(level+42)
    return {color={.012,.012,.012,1},emissive={v,v*.90,v*.66},cast_shadow=false}
end

function glass.scene(s)
    if not s or s.life.dead then
        for id,ent in pairs(entities) do eng.scene.despawn(ent);entities[id]=nil end
        previous={}
        return
    end
    local p=s.packs.glasswright
    local point=glass.point
    if not entities.frame then
        textured=textured or {tex=eng.asset.load_texture("assets/textures/tower-atlas.png",true),roughness=.63,cast_shadow=true}
        eng.scene.set_pos(put("frame","frame",textured),point.x,point.y,point.z)
        eng.scene.set_pos(put("pointer","pointer",textured),point.x,point.y,point.z)
        eng.scene.set_pos(put("shutter","shutter",textured),point.x,point.y,point.z)
    end
    if previous.angle~=p.angle then
        eng.scene.set_rot_deg(entities.pointer,0,0,-p.angle);previous.angle=p.angle
    end
    if previous.closed~=p.closed then
        eng.scene.set_pos(entities.shutter,point.x,point.y+(p.closed and 0 or -.15),point.z)
        previous.closed=p.closed
    end
    if previous.state==p and previous.seconds==s.life.seconds and previous.shutters==s.life.shutters
        and previous.setting==p.angle and previous.cover==p.closed and previous.until_s==p.until_s
        and previous.wick==p.wick then return end
    previous.state,previous.seconds,previous.shutters=p,s.life.seconds,s.life.shutters
    previous.setting,previous.cover,previous.until_s,previous.wick=p.angle,p.closed,p.until_s,p.wick
    local _,reference,sample=glass.read(s,p)
    -- Quantize display brightness to tenths of a lux. The instrument still reads full precision.
    local left,right=math.floor(reference*10+.5),math.floor(sample*10+.5)
    local device=Packs.law(s,glass.id,"seal").device
    if left~=previous.left then
        eng.scene.set_pos(put("field","field",light(left/10)),point.x,point.y,point.z);previous.left=left
    end
    if right~=previous.right or device~=previous.device then
        eng.scene.set_pos(put("device",device,light(right/10)),point.x,point.y,point.z)
        previous.right,previous.device=right,device
    end
    local burning=p.wick>s.life.seconds
    if previous.burning~=burning then
        local flame=put("flame","flame",{color={.9,.50,.10,1},emissive={2,.88,.18},cast_shadow=false})
        eng.scene.set_pos(flame,point.x,burning and point.y or -440,point.z);previous.burning=burning
    end
end

function glass.inspect(s,mode)
    if mode~="glasswright" and mode~="glass_angles" and mode~="glass_mount" then return false end
    local p=glass.point
    eng.camera.look_at(p.x,p.y+.083,p.z+.53,p.x,p.y-.010,p.z)
    return true
end
