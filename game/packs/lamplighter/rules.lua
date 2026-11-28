-- SPDX-License-Identifier: MIT
-- These quantities and the loose models are the editable lamplighter example.
local lamp={id="lamplighter",flash_lumens=180,reading_lumens=96,reading_watts=3,tray_flakes=3,carried_kg=.38}
local capacitance,voltage,charging_watts=.2,60,90
local capacity=.5*capacitance*voltage^2
local bench={x=2.755,y=.963,z=-.965}
local mica={x=bench.x,y=bench.y+.151,z=bench.z,radius=.04}
local function law(s,name) return Packs.law(s,lamp.id,name) end

function lamp.design(world)
    local draw=World.stream(world.seed,131)
    return {
        {variant="flash",family="illumination",target="lamp",targeting="sight",reach_m=4,onset_s=0,duration_s=30,
            lumens=lamp.flash_lumens,colour_k=6400,draw_watts=6,art="cast",discovery="lamp_flash",success="lamp_flash",
            order=World.shuffle(World.classes,draw),word=World.words[draw(#World.words)],gesture=World.gestures[draw(#World.gestures)],
            focus=World.patterns[draw(#World.patterns)],ingredient="moonmica"},
        {variant="reading",family="illumination",target="lamp",targeting="contact",reach_mm=0,onset_min=1,duration_min=60,
            lumens=lamp.reading_lumens,colour_k=3000,draw_watts=lamp.reading_watts,art=draw(2)==1 and "rune" or "enchant",
            sign=World.glyphs[draw(#World.glyphs)]}
    }
end

function lamp.start()
    return {tray=lamp.tray_flakes,known=false,seated=false,sign="",shut=false,carried=false,
        mode="",remaining=0,delay=0,meter=2,last_trip=0,charge=0}
end

local function transfer(s,p,limit)
    local joules=math.min(capacity-p.charge,s.life.charge,limit)
    s.life.charge=s.life.charge-joules
    p.charge=p.charge+joules
    return joules
end

function lamp.restore(s,p)
    if p.charge~=nil then return end
    p.charge=0
    if p.carried and p.mode=="reading" then
        -- Earlier saves powered a carried reading lens directly from the bench.
        transfer(s,p,p.remaining*law(s,"reading").draw_watts)
        if p.charge==0 then p.remaining,p.mode=0,"" end
    end
end

local function position(s,p,body)
    if not p.carried then return bench.x,bench.y,bench.z end
    local x,y,z=.18,1.03,-.42
    local grip=SpellView and SpellView.left_grip
    if grip then x,y,z=grip.x,grip.y-.44,grip.z end
    local a=math.rad(body.yaw);local c,sine=math.cos(a),math.sin(a)
    return body.x+c*x+sine*z,Practice.floor_height(s,body.x,body.z)+y,body.z-sine*x+c*z
end

function lamp.target(s)
    local p=s.packs.lamplighter
    if not p.carried then return Practice.target(s,mica,p.shut) end
    local x,y,z=position(s,p,s)
    return Practice.target(s,{held=true,x=x,y=y+.151,z=z,radius=mica.radius},p.shut)
end

function lamp.component(s,class)
    if class=="ingredient" and s.packs.lamplighter.known then return "moonmica" end
end

local distances={.5,1,2}
function lamp.read(s,p)
    local effect=p.remaining>0 and p.delay==0 and not p.shut and law(s,p.mode)
    local flux=effect and effect.lumens or 0
    local r=distances[p.meter]
    return flux,flux/(4*math.pi*r*r),r,effect and effect.colour_k or 0
end

function lamp.elapse(s,p,dt)
    if p.remaining<=0 then return end
    local waiting=math.min(dt,p.delay)
    p.delay=p.delay-waiting;dt=math.min(dt-waiting,p.remaining)
    if p.mode=="reading" then
        local power=law(s,"reading").draw_watts
        local supply=p.carried and p or s.life
        local run=math.min(dt,supply.charge/power)
        supply.charge=math.max(0,supply.charge-power*run)
        if supply.charge==0 then p.remaining=0 end
    end
    p.remaining=math.max(0,p.remaining-dt)
    if p.remaining==0 then p.mode="" end
end

function lamp.act(s,p,action,value)
    if action=="flake" then
        if s.outside or p.tray<1 then return "empty",0 end
        p.tray=p.tray-1;p.known=true;Lab.receive(s,"moonmica",1,"tower")
        return "mica_taken",10
    elseif action=="gather" then
        if not s.outside or s.field.kind~="valley" or s.trip<=p.last_trip then return "empty",0 end
        p.last_trip=s.trip;p.known=true;Lab.receive(s,"moonmica",2,"bank");return "mica_taken",120
    elseif action=="seat" then
        if p.seated then return "lamp_seated",0 end
        if not Lab.material(s,"moonmica") then return "empty",0 end
        p.seated=true;return "lamp_seated",15
    elseif action=="sign" then p.sign=value;return "scribed",15
    elseif action=="shutter" then p.shut=not p.shut;return p.shut and "lamp_shut" or "lamp_open",2
    elseif action=="charge" then
        if s.outside or s.stair or p.carried then return "lamp_dock",0 end
        if p.charge==capacity then return "lamp_full",0 end
        local joules=transfer(s,p,capacity)
        if joules==0 then return "no_charge",0 end
        return "lamp_charged",joules/charging_watts
    elseif action=="watch" then
        if not p.carried then return "not_ready",0 end
        return "lamp_watched",30
    elseif action=="carry" then
        if s.outside or s.stair then return "lamp_rack",0 end
        if not p.carried and Atlas.load(s)+lamp.carried_kg>Atlas.capacity(s) then return "pack_full",0 end
        if not p.carried and p.mode=="reading" then transfer(s,p,capacity) end
        p.carried=not p.carried;return p.carried and "lamp_carried" or "lamp_rack",4
    elseif action=="meter" then p.meter=p.meter%3+1;return "lamp_measured",2
    elseif action=="mount" then
        local effect=law(s,"reading")
        if p.carried or s.stair or s.outside then return "lamp_dock",0 end
        if not p.seated then return "need_mica",0 end
        if p.sign~=effect.sign or value~=effect.art then return "no_impression",20 end
        if s.life.charge<effect.draw_watts then return "no_charge",0 end
        p.remaining,p.delay,p.mode=effect.duration_s,effect.onset_s,"reading";p.seated=false
        s.discoveries.lamp_reading=true;Practice.note(s,"lamp_reading",effect.art)
        return "lamp_reading",effect.onset_s
    elseif action=="cast" then
        local visible,distance,reason=lamp.target(s)
        local before=p.charge
        local result,seconds=Practice.cast(s,visible,distance,law(s,"flash"),function(_,effect)
            p.mode,p.delay,p.remaining="flash",0,effect.duration_s
        end,p.carried and p or s.life,p.carried and "field_lamp")
        if p.carried and seconds>0 then
            local sight=reason or (visible and "visible" or "hidden")
            s.notes[#s.notes].readings={{"lamp.field_note",Survey.place(s),distance,sight,before,p.charge}}
        end
        return result,seconds
    end
    return "not_ready",0
end

local function supplement(m,id,option)
    local original=m[id]
    m[id]=function()
        local title,body,options=original()
        options[#options+1]=option()
        return title,body,options
    end
end

function lamp.attach(m,ui,t,fmt,link,action,button,menu,parents)
    parents.lamplighter="bench";parents.lamp_marks="lamplighter";parents.lamp_card=function() return ui.slip_origin end
    parents.lamp_register="patternbook";parents.field_lamp=function() return ui.lamp_origin end
    local function field_link()
        if ui.run.packs.lamplighter.carried then
            return button(t("loc.field_lamp"),function() ui.lamp_origin=ui.mode;menu("field_lamp") end)
        end
    end
    supplement(m,"journal",field_link)
    supplement(m,"satchel",field_link)
    local function sight_spell()
        return button(t("do.cast_lamp"),function() menu("spell");ui.cast_target=lamp.id end)
    end
    local function cell_reading(p)
        return fmt("lamp.cell",p.charge,capacity,math.sqrt(2*p.charge/capacitance))
    end
    function m.field_lamp()
        local s=ui.run;local p=s.packs.lamplighter
        local flux=lamp.read(s,p)
        return t("loc.field_lamp"),fmt("lamp.field",flux,p.remaining,t(p.shut and "lamp.covered" or "lamp.uncovered"))
            .."\n"..cell_reading(p),{sight_spell(),action("lamplighter.shutter","do.lamp_shutter"),action("lamplighter.watch","do.lamp_watch")}
    end
    supplement(m,"bench",function() return link("lamplighter") end)
    supplement(m,"patternbook",function() return link("lamp_register") end)
    supplement(m,"folio",function() return button(t("loc.lamp_card"),function() ui.slip_origin="folio";menu("lamp_card") end) end)
    supplement(m,"specimen",function() return action("lamplighter.gather","do.mica_bank") end)
    function m.lamp_card()
        local s=ui.run;local flash,reading=law(s,"flash"),law(s,"reading")
        local sequence={}
        for _,part in ipairs(flash.order) do sequence[#sequence+1]=t("class."..part).." · "..t("part."..flash[part]) end
        return t("loc.lamp_card"),fmt("lamp.card",flash.lumens,table.concat(sequence," / "),
            t("discipline."..reading.art),t("part."..reading.sign),reading.lumens,reading.duration_s/60),{}
    end
    function m.lamp_register()
        local s=ui.run;local flash,reading=law(s,"flash"),law(s,"reading")
        return t("loc.lamp_register"),fmt("lamp.register",flash.lumens,flash.colour_k,flash.reach_mm/1000,
            t("discipline."..reading.art),t("part."..reading.sign),reading.colour_k,reading.lumens,reading.duration_s/60),{}
    end
    function m.lamp_marks()
        local opts={}
        for _,g in ipairs(World.glyphs) do
            local sign=g
            opts[#opts+1]=action("lamplighter.sign","part."..sign,sign)
        end
        return t("loc.lamp_marks"),t("lamp.index"),opts
    end
    function m.lamplighter()
        local s=ui.run;local p=s.packs.lamplighter
        local flux,lux,r,kelvin=lamp.read(s,p)
        local body=fmt("lamp.meter",flux,kelvin,r,lux,p.remaining,p.tray,s.stock.moonmica or 0,
            t(p.seated and "lamp.fitted" or "lamp.vacant"),t(p.sign=="" and "blank" or "part."..p.sign),
            t(p.shut and "lamp.covered" or "lamp.uncovered"),t(p.carried and "lamp.hand" or "lamp.table"))
        return t("loc.lamplighter"),body.."\n"..cell_reading(p),{
            action("lamplighter.flake","do.mica_tray"),action("lamplighter.seat","do.mica_seat"),link("lamp_marks"),
            action("lamplighter.mount","do.lamp_rune","rune"),action("lamplighter.mount","do.lamp_enchant","enchant"),
            sight_spell(),
            action("lamplighter.meter","do.lamp_meter"),action("lamplighter.shutter","do.lamp_shutter"),
            action("lamplighter.carry","do.lamp_carry"),action("lamplighter.charge","do.lamp_charge"),
            button(t("loc.lamp_card"),function() ui.slip_origin="lamplighter";menu("lamp_card") end)}
    end
end

local art={}
function lamp.scene(s,ui)
    if not s or s.life.dead then
        if art.frame then
            eng.scene.despawn(art.frame);eng.scene.despawn(art.lens);eng.scene.despawn(art.door);art.frame=nil
            eng.render.set_light(art.light,{color={0,0,0}})
        end
        return
    end
    local p=s.packs.lamplighter
    if not art.mesh then
        local root="packs/lamplighter/assets/"
        art.mesh=eng.asset.load_mesh(root.."brass-lantern.glb");art.glass=eng.asset.load_mesh(root.."moonmica-lens.glb")
        art.hinge=eng.asset.load_mesh(root.."mica-shutter.glb")
        local tex=eng.asset.load_texture(root.."lantern-atlas.png",true)
        assert(art.mesh>0 and art.glass>0 and art.hinge>0 and tex>0,"Missing lamplighter artwork")
        art.paint={tex=tex,roughness=.47,metallic=.45,cast_shadow=true}
        art.lens_paint={tex=tex,roughness=.23,emissive={0,0,0},cast_shadow=false}
        art.light=eng.render.add_light({type="point",color={0,0,0},range=5,shadow=false})
    end
    if not art.frame then
        art.frame=eng.scene.spawn("lamplighter_frame");art.lens=eng.scene.spawn("lamplighter_lens")
        art.door=eng.scene.spawn("lamplighter_shutter");eng.scene.set_mesh(art.door,art.hinge,art.paint)
        eng.scene.set_mesh(art.frame,art.mesh,art.paint);art.x=nil;art.flux=nil;art.shut=nil;art.pocket=nil
    end
    local x,y,z=position(s,p,ui)
    local pocket=p.carried and (s.stair and StairArt.pocket() or TowerArt.view_pocket(s)) or 0
    if art.pocket~=pocket then
        for _,id in ipairs({art.frame,art.lens,art.door}) do eng.scene.set_pocket(id,pocket) end
        local light_space=pocket==0 and "world" or s.stair and "tower_stair" or "winter_parish"
        eng.render.set_light(art.light,{pocket=light_space});art.pocket=pocket
    end
    if x~=art.x or y~=art.y or z~=art.z then
        eng.scene.set_pos(art.frame,x,y,z);eng.scene.set_pos(art.lens,x,y,z)
        eng.scene.set_pos(art.door,x-.084,y,z+.049)
        eng.render.set_light(art.light,{pos={x,y+.19,z},range=5});art.x,art.y,art.z=x,y,z
    end
    if art.shut~=p.shut then eng.scene.set_rot_deg(art.door,0,p.shut and 0 or 132,0);art.shut=p.shut end
    local flux,_,_,kelvin=lamp.read(s,p)
    if flux~=art.flux or kelvin~=art.kelvin then
        local power=flux/45
        local color=kelvin>=5000 and {power*.65,power*.83,power} or {power,power*.65,power*.34}
        art.lens_paint.emissive=color
        eng.scene.set_mesh(art.lens,art.glass,art.lens_paint);eng.render.set_light(art.light,{color=color})
        art.flux,art.kelvin=flux,kelvin
    end
end

Packs.register(lamp)
