-- SPDX-License-Identifier: MIT
-- All offsets are in metres. Both the projected loupe scale and bare scale read the same strip.
InkArt={}
local meshes,items,tints={},{},{}
local atlas,parish,previous
local dyes={blue={.035,.21,.53,1},amber={.65,.27,.025,1},front={.14,.38,.38,1},
    sample={.19,.073,.095,1},wet={.57,.50,.34,1},water={.14,.36,.37,1}}
local scale_ink={["ink-rule"]={.61,.63,.64,1},["ink-optics"]={.61,.63,.64,1}}
local names=Inkbench.carvings

local function show(id,model,x,y,z,angle,sx,sy,sz,tint)
    local entity=items[id]
    if not entity or tints[id]~=tint then
        if not meshes[model] then meshes[model]=eng.asset.load_mesh("assets/meshes/"..model..".glb") end
        assert(meshes[model]>0,model);atlas=atlas or eng.asset.load_texture("assets/textures/tower-atlas.png",true)
        local mat={tex=atlas,color=scale_ink[model],roughness=.74,cast_shadow=true}
        if tint then
            local c=dyes[tint];mat={color=c,roughness=.63,emissive={c[1]*.15,c[2]*.15,c[3]*.15},cast_shadow=false}
        end
        entity=entity or eng.scene.spawn("ink_"..id);items[id]=entity;tints[id]=tint
        eng.scene.set_mesh(entity,meshes[model],mat)
    end
    eng.scene.set_pos(entity,x,y,z);eng.scene.set_rot_deg(entity,0,angle or 0,0)
    if sx then eng.scene.set_scale(entity,sx,sy,sz) end
end
local function hide(id)
    if items[id] then eng.scene.set_pos(items[id],0,-440,0) end
end
local function at_parish(id,...)
    show(id,...);eng.scene.set_pocket(items[id],TowerArt.pocket())
end
local function localpos(x,y,z) return Inkbench.x-z,.92+y,Inkbench.z+x end
local function ondesk(id,model,x,y,z,sx,sy,sz,tint)
    local wx,wy,wz=localpos(x,y,z)
    show(id,model,wx,wy,wz,-90,sx,sy,sz,tint)
end

local rx,rz=-.245,.085
local lx,ly,lz=-.070,.149,.130
local function desk(s)
    local j=s.ink;local r=j.run;local depth=r and r.solvent and r.depth or j.depth
    local foot=.041-depth/1000
    ondesk("cabinet","ink-cabinet",0,0,0)
    ondesk("chamber","ink-chamber",rx,.020,rz-.002)
    ondesk("rule","ink-rule",rx,foot-.010,rz)
    ondesk("cover","ink-lid",rx,j.lid and .141 or .006,j.lid and rz or rz-.16)
    local focus=j.focus or 45
    if j.lens=="bench" then
        ondesk("loupe","ink-loupe",lx,ly,lz)
        ondesk("image","ink-optics",lx,ly,lz)
    else hide("loupe");hide("image") end
    if r then ondesk("slip","ink-slip",rx-.011,foot,rz+.008) else hide("slip") end
    local front=r and r.solvent and Inkbench.front(r)
    if front then ondesk("wet","ink-wet",rx-.011,foot,rz+.009,1,front,1,"wet") else hide("wet") end
    local function mark(id,height,colour)
        if height then
            ondesk(id,"ink-band",rx-.011,foot+height/1000,rz+.010,1,id=="front" and .35 or 1,1,colour)
        else hide(id) end
        if height and j.lens=="bench" and math.abs(height-focus)<=17 then
            ondesk("lens_"..id,"ink-band",lx-.009,ly+(height-focus)*.0025,lz+.001,2.5,id=="front" and .875 or 2.5,1,colour)
        else hide("lens_"..id) end
    end
    mark("front",front,"front")
    local split=front and front>Inkbench.baseline+.5
    mark("blue",split and r.blue>0 and Inkbench.band(r,"blue"),"blue")
    mark("amber",split and r.amber>0 and Inkbench.band(r,"amber"),"amber")
    mark("sample",r and r.blue+r.amber>0 and not split and Inkbench.baseline,"sample")
    if front then ondesk("bath","ink-wet",rx,.039,rz+.024,3.9,1.5,1,r.phase=="washed" and "sample" or "water")
    else hide("bath") end
    local h=s.world.copyhouse
    if j.where=="bench" then
        ondesk("deed","ink-deed",.10,.017,.081);eng.scene.set_pocket(items.deed,0)
    elseif j.where=="guild" then at_parish("deed","ink-deed",h.x-.70,-7.088,h.z-.57,0)
    else hide("deed") end
    for i,carving in ipairs(names) do
        if j.where=="bench" and Inkbench.visible(s) and i==s.world.inkcache then
            ondesk("clause_"..carving,"ink-undertext-"..carving,.10,.017,.081)
        else hide("clause_"..carving) end
    end
end

function InkArt.sync(s)
    local w=s and not s.life.dead and s.world or nil
    if w~=parish then
        for _,id in pairs(items) do eng.scene.despawn(id) end
        items={};tints={};parish=w;previous=nil
    end
    if not w then return end
    local j=s.ink;local r=j.run
    local key=table.concat({j.where,j.lens,j.depth,tostring(j.lid),j.focus or 45,j.lifts,r and r.phase or "",
        r and r.wick or 0,r and r.blue or 0,r and r.amber or 0,tostring(Inkbench.visible(s))},"/")
    if key==previous then return end
    previous=key;desk(s)
    for i,carving in ipairs(names) do
        local x,z=Inkbench.marker(s,i);local is_open=j.dug[i]
        at_parish("stone_"..i,"ink-cairn",x,-8,z)
        at_parish("cap_"..i,"ink-cap-"..carving,x+(is_open and .38 or 0),is_open and -7.98 or -7.68,z,is_open and 32 or 0)
        if is_open and w.inkcache==i and j.lens=="cache" then at_parish("cache","ink-cache",x,-7.684,z) end
    end
    if j.lens~="cache" then hide("cache") end
end

function InkArt.inspect(s,mode)
    local x,y,z
    if mode=="vellum" and s.ink.where=="bench" then
        x,y,z=localpos(.10,.028,.081);eng.camera.look_at(x-.083,y+.337,z,x,y,z)
    elseif mode=="ink_glass" and s.ink.lens=="bench" then
        x,y,z=localpos(lx,ly,lz);eng.camera.look_at(x-.218,y+.001,z,x,y,z)
    elseif mode=="ink_stripboard" or mode=="ink_settings" then
        local r=s.ink.run;local depth=r and r.solvent and r.depth or s.ink.depth
        x,y,z=localpos(rx,.041-depth/1000+.045,rz+.009);eng.camera.look_at(x-.218,y+.001,z,x,y,z)
    else return false end
    return true
end

