-- SPDX-License-Identifier: MIT
-- A split-field polarimeter. Its two halves share the incident beam and analyser.
local glass={id="glasswright",point={x=.48,y=1.035,z=-3.94,radius=.03}}
glass.terms={word={"unweave","incline","divide"},gesture={"pinch_arc","cross_palms","draw_thread"},
    focus={"paired_reeds","tilted_rain","twin_paths"}}
glass.devices={"sheaf","fish","crown"}
local function law(s,variant) return Packs.law(s,glass.id,variant) end

function glass.design(world)
    local draw=World.stream(world.seed,281)
    local axes={-60,-45,-30,30,45,60}
    local axis=axes[draw(#axes)]
    return {
        {variant="breath",family="polarization",target="maker_glass",targeting="sight",reach_m=4,onset_s=0,
            duration_s=30,watts=0,draw_watts=4,axis_deg=axis,art="cast",order=World.shuffle(World.classes,draw),
            word=glass.terms.word[draw(3)],gesture=glass.terms.gesture[draw(3)],focus=glass.terms.focus[draw(3)],
            ingredient="clearspar",discovery="glass_breath",success="glass_breath",origin="glasswright"},
        {variant="seal",family="polarization",target="maker_glass",targeting="contact",reach_m=0,onset_s=45,
            duration_s=180,watts=0,draw_watts=2,axis_deg=-axis,art=draw(2)==1 and "rune" or "enchant",
            sign=World.glyphs[draw(#World.glyphs)],device=glass.devices[draw(#glass.devices)]}
    }
end

function glass.start()
    return {leaf=false,lesson=false,angle=0,closed=false,tapers=2,wick=0,mode="",last_trip=0,
        until_s=0,from_s=0,mark="",paid=false}
end

function glass.component(s,class)
    local p=s.packs.glasswright
    if p.leaf and (class=="word" or class=="focus") then return glass.terms[class] end
    if p.lesson and class=="gesture" then return glass.terms.gesture end
    if p.lesson and class=="ingredient" then return "clearspar" end
end

function glass.target(s)
    return Practice.target(s,glass.point,s.packs.glasswright.closed)
end

function glass.axis(s,p)
    if p.mode~="" and s.life.seconds>=p.from_s and s.life.seconds<p.until_s then
        return law(s,p.mode).rotation_mdeg/1000
    end
    return 0
end

function glass.read(s,p)
    -- One candela at 0.10 m gives 100 lx before the ideal entrance polarizer.
    -- In daylight a hood admits diffuse sky light through the open tower shutters.
    local sky=Sky.read(s.world,s.life.seconds)
    local daylight=800*math.max(0,math.sin(math.rad(sky.altitude)))
    local incident=p.wick>s.life.seconds and 100 or (s.life.shutters and 0 or daylight)
    local input=p.closed and 0 or incident*.5
    local function through(angle) return input*math.cos(math.rad(angle))^2 end
    return input,through(p.angle),through(p.angle-glass.axis(s,p))
end

local function imprint(s,p,mode)
    local effect=law(s,mode)
    p.mode=mode;p.from_s=s.life.seconds+effect.onset_s;p.until_s=p.from_s+effect.duration_s
end

function glass.lesson(s,source)
    local flash,seal=law(s,"breath"),law(s,"seal")
    local lines={{source=="leaf" and "glass.leaf_margin" or "glass.lesson_margin"}}
    for i,class in ipairs(flash.order) do
        if (class=="word" or class=="focus")==(source=="leaf") then
            lines[#lines+1]={"glass.entry",i,"class."..class,"part."..flash[class]}
        end
    end
    if source=="lesson" then
        lines[#lines+1]={"glass.seal_margin","discipline."..seal.art,"part."..seal.sign}
    end
    return lines
end

function glass.act(s,p,action,value)
    local at_guild=s.outside and not s.stair and s.field.kind=="valley"
    if action=="leaf" or action=="lesson" then
        if p[action] then return "already_copied",0 end
        if (action=="leaf" and (s.outside or s.stair)) or (action=="lesson" and not at_guild) then return "not_ready",0 end
        p[action]=true
        if action=="lesson" then
            Lab.receive(s,"clearspar",3,"glass.gift");p.last_trip=s.trip
        end
        local msg="glass_"..action
        local note=Practice.note(s,msg)
        note.tag="claim";note.origin=msg;note.passages=glass.lesson(s,action)
        return msg,action=="leaf" and 75 or 120
    elseif action=="quarry" then
        if not at_guild or not p.lesson or s.trip<=p.last_trip then return "empty",0 end
        p.last_trip=s.trip;Lab.receive(s,"clearspar",2,"lot.bank");return "glass_quarried",75
    elseif action=="deliver" then
        if not at_guild or not p.rubbing or p.paid then return "glass_no_proof",0 end
        p.paid=true;s.stock.binder=s.stock.binder+2;p.tapers=p.tapers+1
        return "glass_paid",30
    end
    if s.outside or s.stair then return "not_ready",0 end
    if action=="turn" then
        if type(value)~="number" or value<0 or value>=180 or value%15~=0 then return "not_ready",0 end
        p.angle=value;return "glass_turned",1
    elseif action=="screen" then
        p.closed=not p.closed;return p.closed and "glass_closed" or "glass_open",2
    elseif action=="light" then
        if p.wick>s.life.seconds then return "already_lit",0 end
        if p.tapers==0 or not Practice.take(s.stock,"tinder",1) then return "empty",0 end
        p.tapers=p.tapers-1;p.wick=s.life.seconds+900;return "glass_lit",8
    elseif action=="cast" then
        local visible,distance=glass.target(s)
        return Practice.cast(s,visible,distance,law(s,"breath"),function() imprint(s,p,"breath") end)
    elseif action=="mark" then
        for _,sign in ipairs(World.glyphs) do
            if sign==value then p.mark=sign;return "scribed",3 end
        end
        return "not_ready",0
    elseif action=="mount" then
        if not p.lesson or p.mark=="" then return "glass_blank",0 end
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        local effect=law(s,"seal")
        if value~=effect.art or p.mark~=effect.sign then return "no_impression",15 end
        if not Practice.take(s.life,"charge",effect.draw_watts*effect.duration_s) then return "no_charge",5 end
        imprint(s,p,"seal");s.discoveries.glass_seal=true
        Practice.note(s,"glass_seal");return "glass_seal",effect.onset_s
    elseif action=="watch" then return "glass_watched",10
    elseif action=="record" then
        local input,left,right=glass.read(s,p)
        local note=Practice.note(s,"glass_recorded")
        note.passages={{"glass.scale",p.angle,input,left,right}}
        return "glass_recorded",3
    elseif action=="trace" then
        if p.rubbing then return "already_copied",0 end
        local input,reference,device=glass.read(s,p)
        if input<2 then return "glass_dark",2 end
        if device>input*.02 or reference<input*.20 then return "glass_no_null",2 end
        p.rubbing={device=law(s,"seal").device,angle=p.angle}
        local note=Practice.note(s,"glass_traced")
        note.passages={{"glass.rubbing","glass.device."..p.rubbing.device,p.angle,reference,device}}
        return "glass_traced",5
    end
    return "not_ready",0
end

Packs.register(glass)
