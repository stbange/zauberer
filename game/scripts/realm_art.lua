-- SPDX-License-Identifier: MIT
-- The physical crossing runs north from an arrival marker to the far gate.
-- Both its paving and its walk surface use the grade set out for each place.
RealmArt = {points={}}

local root = "assets/realms/visual/"
local origin_x, baseline, origin_z = 150, -8, -180
local style = {
    frontier = {rise=.50, curve=.12},
    heaven = {rise=1.60, curve=.15, zenith={.22,.42,.57}, horizon={.92,.72,.46}, ground={.51,.62,.66},
        sun={1,.77,.42}, clouds=.28, fog={.60,.65,.62}, density=.0075, light={2.00,1.55,.75}},
    hell = {rise=-1.08, curve=-.20, zenith={.043,.031,.045}, horizon={.26,.085,.051}, ground={.08,.042,.036},
        sun={.76,.21,.06}, clouds=.62, fog={.16,.069,.049}, density=.025, light={3.65,.86,.19}},
    order = {rise=.42, curve=0, zenith={.13,.30,.50}, horizon={.64,.70,.70}, ground={.24,.28,.29},
        sun={1,.83,.61}, clouds=.11, fog={.44,.54,.60}, density=.009, light={1.83,1.38,.63}},
    chaos = {rise=.30, curve=.34, zenith={.12,.21,.26}, horizon={.45,.53,.42}, ground={.19,.27,.24},
        sun={.87,.55,.36}, clouds=.71, fog={.27,.37,.35}, density=.013, light={1.08,1.80,1.25}},
    magic = {rise=.68, curve=.16, zenith={.018,.033,.115}, horizon={.21,.16,.32}, ground={.11,.10,.20},
        sun={.43,.53,.81}, clouds=.10, stars=.98, fog={.21,.18,.34}, density=.016, light={1.30,.88,2.35}},
    mundane = {rise=.21, curve=.09, zenith={.17,.36,.47}, horizon={.75,.69,.52}, ground={.29,.32,.24},
        sun={.96,.81,.60}, clouds=.35, fog={.53,.58,.48}, density=.007, light={.84,.79,.59}}
}
local axis_number = {heaven=1, hell=2, order=3, chaos=4, magic=5, mundane=6}
local atlas, mesh, items, obstacles, lamps = nil, {}, {}, {}, {}
local current, current_kind, current_axis, current_seed, current_level, motion, emission
local connected, passage_mesh, passage_bars
local waiting,companion={},{}
local lamp_colours={{3.65,.86,.19},{2.7,1.40,.48},{.70,1.60,2.05},{1.72,1.28,2.08}}
local stone = {roughness=.84, cast_shadow=true}
local bronze = {roughness=.48, metallic=.40, cast_shadow=true}
local glow = {
    hell={roughness=.67, emissive={.89,.16,.013}, cast_shadow=false},
    magic={roughness=.54, emissive={.21,.13,.55}, cast_shadow=false}
}

local function surface(k, z)
    local t = math.max(0,math.min(1,(9-z)/20))
    return baseline + k.rise*t + k.curve*math.sin(t*math.pi)
end

function RealmArt.ground(x,z)
    return current and surface(current,z-origin_z) or baseline
end

function RealmArt.fog()
    return current and current.density+(current_level or 0)*.0015 or .003
end

local function bounds(x,z,w,d,yaw)
    local a=math.rad(yaw or 0)
    obstacles[#obstacles+1] = {x=x,z=z,w=w,d=d,c=math.cos(a),s=math.sin(a)}
end

function RealmArt.walkable(x,z,radius)
    if not current then return false end
    local m=math.max(0,radius or .20)
    x,z=x-origin_x,z-origin_z
    if math.abs(x)>4.78-m or z < -12.64+m or z > 10.66-m then return false end
    for _,b in ipairs(obstacles) do
        local dx,dz=x-b.x,z-b.z
        if math.abs(b.c*dx-b.s*dz)<b.w+m and math.abs(b.s*dx+b.c*dz)<b.d+m then return false end
    end
    return true
end

local function queue_model(shape)
    local job=RealmArt.transfer
    if not job then job={names={},targets={},attempt=1};RealmArt.transfer=job end
    if not job.targets[shape] then job.targets[shape]={};job.names[#job.names+1]=shape end
    return job.targets[shape]
end

local function bind_model(id,shape,material)
    if not mesh[shape] and RealmArt.streaming then
        queue_model(shape)[id]=material
        return
    end
    if not mesh[shape] then
        mesh[shape]=eng.asset.load_mesh(root..shape..".glb")
        assert(mesh[shape]>0,"Missing realm model "..shape)
    end
    eng.scene.set_mesh(id,mesh[shape],material)
end

function RealmArt.complete_stream(delivered)
    local job=RealmArt.transfer
    if not job then return false end
    if not delivered then job.failed=true;job.invalid=nil;return false end
    -- An entire arrival becomes visible together. Keep decoded meshes across a failed retry.
    for _,shape in ipairs(job.names) do
        if not mesh[shape] then
            local model=eng.asset.load_mesh(root..shape..".glb")
            if not model or model==0 then job.failed=true;job.invalid=shape;return false end
            mesh[shape]=model
        end
    end
    for shape,targets in pairs(job.targets) do
        for id,material in pairs(targets) do eng.scene.set_mesh(id,mesh[shape],material) end
    end
    RealmArt.transfer=nil
    return true
end

local function despawn(id)
    local job=RealmArt.transfer
    if job then for _,targets in pairs(job.targets) do targets[id]=nil end end
    eng.scene.despawn(id)
end

local function load_atlas()
    if not atlas then
        atlas=eng.asset.load_texture(root.."realm-atlas.png",true)
        assert(atlas>0,"Missing realm surface atlas")
        stone.tex,bronze.tex,glow.hell.tex,glow.magic.tex=atlas,atlas,atlas,atlas
    end
end

local function place(name,shape,material,x,y,z,yaw,scale)
    local id=eng.scene.spawn("crossing_"..name)
    eng.scene.set_pos(id,origin_x+x,y,origin_z+z)
    eng.scene.set_rot_deg(id,0,yaw or 0,0)
    if scale then eng.scene.set_scale(id,scale,scale,scale) end
    bind_model(id,shape,material)
    items[#items+1]=id
    return id
end

local function clear()
    for _,id in ipairs(items) do despawn(id) end
    items,obstacles,waiting={},{},{}
    current,current_kind,current_axis,current_seed,current_level,motion,emission=nil,nil,nil,nil,nil,nil,nil
    origin_z,baseline=-180,-8
    connected,passage_bars=nil,nil
    RealmArt.points={}
end

local function passage_box(name,material,x,y,z,w,h,d)
    passage_mesh=passage_mesh or eng.asset.box(1,1,1)
    local id=eng.scene.spawn("hell_"..name)
    eng.scene.set_mesh(id,passage_mesh,material)
    eng.scene.set_pos(id,x,y,z)
    eng.scene.set_scale(id,w,h,d)
    items[#items+1]=id
    return id
end

local function stairs(edge)
    local p=Hell.passage(edge)
    if not p then return end
    local run=(p.upper-p.lower)/p.treads
    local iron={color={.28,.24,.26,1},tex=atlas,metallic=.5,roughness=.6,cast_shadow=true}
    for step=0,p.treads-1 do
        local z=p.upper-(step+.5)*run
        local y=Hell.height(p,z)
        local name=edge.."_"..step
        passage_box("stair_tread_"..name,stone,Hell.x,y-.13,z,p.width,.26,run+.035)
        for _,side in ipairs({-1,1}) do
            passage_box("stair_parapet_"..name.."_"..side,stone,Hell.x+side*(p.width/2+.09),y+.44,z,.19,1.1,run+.05)
        end
    end
    local grate={y=p.high+1.11,z=p.upper,shown=true,rods={}}
    for i=-2,2 do
        grate.rods[i+3]=passage_box("stair_grate_"..edge.."_"..i,iron,Hell.x+i*.44,grate.y,p.upper,.086,2.22,.11)
    end
    passage_bars[edge]=grate
end

function RealmArt.sync_passages(s)
    if not connected or not Hell.active(s) then return end
    for edge,bar in pairs(passage_bars) do
        local shown=not Hell.open(s,edge)
        if bar.shown~=shown then
            local y=bar.y+(shown and 0 or 2.45)
            for i,id in ipairs(bar.rods) do eng.scene.set_pos(id,Hell.x+(i-3)*.44,y,bar.z) end
            bar.shown=shown
        end
    end
end

local function prefetch_hell()
    if not RealmArt.streaming then return end
    local names={"hell-land","hell-light"}
    for i=1,3 do
        names[#names+1]="hell-circle-"..i
        names[#names+1]="hell-lamps-"..i
    end
    for i=1,4 do names[#names+1]="traveller-"..i end
    for _,name in ipairs(names) do if not mesh[name] then queue_model(name) end end
end

local function winter_light()
    eng.render.set_sky_fx({reset=true,zenith={.16,.29,.46},horizon={.76,.66,.57},ground={.21,.26,.30},
        sun_dir={-.37,-.24,.90},sun_color={1,.78,.53},sun_size=.033,sun_glow=.75,
        clouds=.33,cloud_speed=.006,cloud_scale=2.7,cloud_color={.71,.75,.78}})
    eng.render.set_retro({fog_density=.0030,fog_height=11,fog_color={.42,.51,.59}})
end

function RealmArt.hide()
    if not current then return end
    local restore=current_kind=="realm"
    clear()
    for _,id in ipairs(lamps) do eng.render.set_light(id,{color={0,0,0}}) end
    if restore then winter_light() end
end

local function lights(k,rx,ry,rz,gx,gy,gz)
    for i=1,2 do
        if not lamps[i] then lamps[i]=eng.render.add_light({type="point",color={0,0,0},range=6,shadow=false}) end
    end
    local col=emission or k.light or {1.02,.81,.53}
    eng.render.set_light(lamps[1],{pos={origin_x+rx,ry+1.60,origin_z+rz+.40},color=col,range=5.5})
    eng.render.set_light(lamps[2],{pos={origin_x+gx,gy+2.00,origin_z+gz+1.15},color=col,range=8.0})
end

local function point(x,z)
    return {x=origin_x+x,y=surface(current,z),z=origin_z+z}
end

function RealmArt.show(kind,axis,seed,level,hell)
    if (kind~="frontier" and kind~="realm" and kind~="road") or not axis_number[axis] then return nil end
    seed=math.floor(tonumber(seed) or 1)
    level=kind=="realm" and axis=="hell" and math.max(0,math.min(3,math.floor(tonumber(level) or 0))) or 0
    local linked=kind=="realm" and axis=="hell" and hell~=nil
    if kind==current_kind and axis==current_axis and seed==current_seed and level==current_level and linked==connected then
        return RealmArt.points
    end
    local was_realm=current_kind=="realm"
    clear();load_atlas()
    local name=kind=="realm" and axis or "frontier"
    current,current_kind,current_axis,current_seed,current_level=style[name],kind,axis,seed,level
    baseline,connected=Hell.base(level),linked
    if linked then
        origin_z=Hell.centre(level)
        passage_bars={}
        stairs(level-1);stairs(level)
        prefetch_hell()
    end
    local pick=World.stream(seed,267+axis_number[axis]*7+(kind=="realm" and 1 or 0)+level*57)
    local sx=(pick(9)-5)*.09
    local side=pick(2)==1 and -1 or 1
    local rx,rz=side*(2.51+pick(13)*.037),-1.28+pick(15)*.095
    local gx,gz=(pick(15)-8)*.061,-10.27+(pick(9)-5)*.055
    local ry,gy=surface(current,rz),surface(current,gz)
    if kind=="road" then
        place("land","survey-road",stone,0,baseline,0)
        place("head","trail-head",stone,sx,surface(current,9.82),9.82)
        place("staff","parish-gnomon",bronze,rx,ry,rz)
        place("mileposts","road-mileposts",stone,gx,gy,gz)
        bounds(rx,rz,.62,.62)
        for _,a in ipairs({-1,1}) do bounds(gx+a*1.65,gz,.38,.35) end
        if was_realm then winter_light() end
        for _,id in ipairs(lamps) do eng.render.set_light(id,{color={0,0,0}}) end
        RealmArt.points={entrance=point(sx,9.11),record=point(rx,rz+1.0),threshold=point(gx,gz-.69)}
        return RealmArt.points
    end
    place("land",level>0 and "hell-circle-"..level or name.."-land",stone,0,baseline,0)
    if glow[name] then
        local material=level>1 and glow.magic or glow[name]
        place("glow",level>0 and "hell-lamps-"..level or name.."-light",material,0,baseline,0)
    end
    place("head","trail-head",stone,sx,surface(current,9.82),9.82)
    for _,a in ipairs({-1,1}) do bounds(sx+a*1.9,9.82,.18,.18) end
    place("record",name.."-record",stone,rx,ry,rz,side*16)
    place("record_seal",axis.."-arms",stone,rx,ry+.54,rz+.34,side*16,.55)
    bounds(rx,rz,.60,.38,side*16)
    place("gate",name.."-gate",stone,gx,gy,gz)
    place("gate_seal",axis.."-arms",stone,gx+1.63,gy+1.57,gz+.46,0,.81)
    for _,a in ipairs({-1,1}) do bounds(gx+a*1.66,gz,.51,.50) end
    if level==3 then
        for i,x in ipairs({-3.20,-2.43,2.51,3.29}) do
            local z=gz+.72+(i%2)*.33
            local position=point(x,z)
            position.yaw=(i-2)*-13
            position.entity=place("traveller_"..i,"traveller-"..i,stone,x,position.y,z,position.yaw)
            waiting[i]=position
        end
    end
    if kind=="frontier" then
        local wx,wz=-side*(3.46+pick(7)*.057),-3.85+(pick(7)-4)*.10
        place("wayside",axis.."-wayside",stone,wx,surface(current,wz),wz,side*21)
        bounds(wx,wz,1.02,.86,side*21)
    end
    for _,a in ipairs({-1,1}) do
        for j,z in ipairs({-7.75,-4.70,3.55,6.86}) do
            if kind~="frontier" or a==side or j~=2 then
                local x=a*(3.75+pick(12)*.044)
                z=z+(pick(11)-6)*.093
                local size=.78+pick(12)*.031
                place("marker_"..(a==1 and "east" or "west")..j,axis.."-relic",stone,x,surface(current,z),z,pick(360),size)
                bounds(x,z,.35*size,.34*size)
            end
        end
    end
    if kind=="realm" then
        TowerArt.realm_light(current.light)
        eng.render.set_sky_fx({reset=true,zenith=current.zenith,horizon=current.horizon,ground=current.ground,
            sun_dir={-.37,-.24,.90},sun_color=current.sun,sun_size=.031,sun_glow=axis=="hell" and .28 or .65,
            clouds=current.clouds,cloud_speed=axis=="chaos" and .024 or .006,cloud_scale=2.6,
            stars=current.stars or 0,cloud_color=current.horizon})
        local fog=level==2 and {.082,.14,.16} or level==3 and {.12,.094,.14} or current.fog
        eng.render.set_retro({fog_density=current.density+level*.0015,fog_height=12,fog_color=fog})
        if axis=="mundane" then
            motion=place("sails","mill-sails",stone,7.29,baseline+3.74,-6.42)
        elseif axis=="order" then
            motion=place("pendulum","clock-pendulum",bronze,gx-1.64,gy+2.73,gz+.52)
        elseif axis=="chaos" then
            motion=place("schist","loose-schist",stone,5.78,baseline+1.18,-2.40)
        elseif axis=="magic" then
            motion=place("resonator","resonator",bronze,gx,gy+3.64,gz+.04)
        elseif axis=="hell" then
            emission=lamp_colours[level+1]
        end
    elseif was_realm then
        winter_light()
    end
    lights(current,rx,ry,rz,gx,gy,gz)
    RealmArt.points={entrance=point(sx,9.11),record=point(rx,rz+.86),threshold=point(gx,gz-.69)}
    return RealmArt.points
end

function RealmArt.people(s)
    local people={}
    if current_kind==s.field.kind and current_axis==s.field.axis and current_level==s.field.level then
        for kin=1,4 do
            local person=waiting[kin]
            if person then people[kin]=person end
        end
    end
    if s.field.companion and companion.y and companion.scene==RealmArt.points and companion.outside==s.outside
        and companion.stair==(s.stair~=nil) then
        people[s.world.kin]=companion
    end
    return people
end

function RealmArt.person_injured(person,fallen)
    eng.scene.set_rot_deg(person.entity or person.id,fallen and 70 or 0,person.yaw,0)
end

-- Follow the mage's walked path so the companion passes through doorways and
-- around the same obstacles. Each transition starts a new trail on its own floor.
function RealmArt.guide(s,x,z,dt)
    local f=s and s.field
    if not f or not f.companion or s.life.dead or (f.won and f.kind~="valley") then
        if companion.id then despawn(companion.id);companion={} end
        return
    end
    local kin=s.world.kin
    if waiting[kin] then
        local person=waiting[kin].entity
        for i,id in ipairs(items) do
            if id==person then table.remove(items,i);break end
        end
        despawn(person);waiting[kin]=nil
    end
    local c=companion
    local tower=GreatTower.inside(s)
    local land=Overland.active(s)
    local zone=(tower or land) and FieldMagic.place(s)
    if not c.id then
        load_atlas();c.id=eng.scene.spawn("returning_traveller")
        bind_model(c.id,"traveller-"..kin,stone)
    end
    if f.won then
        if s.outside then
            local keeper=land and Overland.poi(s,"custodian") or TowerArt.landmarks.custodian
            if keeper then c.x,c.z=keeper.x-.95,keeper.z+.85
            else c.x,c.z=x,z end
        else c.x,c.z=-1.32,-2.35 end
    elseif s.stair then
        local a=s.stair.angle
        if not c.stair then c.stair_angle=a;c.trail={{x,z}} end
        local gap=a-c.stair_angle
        if math.abs(gap)>.16 then
            local move=math.min(math.abs(gap)-.16,dt*1.85)
            c.stair_angle=c.stair_angle+(gap>0 and move or -move)
        end
        c.x,c.z=Stair.point(c.stair_angle,2.20)
    elseif c.scene~=RealmArt.points or c.outside~=s.outside or c.stair or c.zone~=zone then
        c.trail={{x,z}};c.x,c.z=x,z
        for _,off in ipairs({{.65,.45},{-.65,.45},{0,-.65}}) do
            local xx,zz=x+off[1],z+off[2]
            local clear
            if tower or land then clear=Stride.clear(s,xx,zz,Stride.position(s))
            elseif current then clear=RealmArt.walkable(xx,zz,.22)
            else clear=TowerArt.walkable(xx,zz,s.outside,.22) end
            if clear then c.x,c.z=xx,zz;break end
        end
    else
        local trail=c.trail;local last=trail[#trail]
        if (last[1]-x)^2+(last[2]-z)^2>=.13 then trail[#trail+1]={x,z} end
        if #trail>3 then
            local dx,dz=trail[1][1]-c.x,trail[1][2]-c.z
            local distance=math.sqrt(dx*dx+dz*dz)
            local step=math.min(3.1*dt,distance)
            if distance>0 then c.x,c.z=c.x+dx*step/distance,c.z+dz*step/distance end
            if distance<=step then table.remove(trail,1) end
        end
    end
    c.scene,c.outside,c.stair=RealmArt.points,s.outside,s.stair~=nil
    c.zone=zone
    local stair_y=s.stair and not f.won and Stair.floor(c.stair_angle)
    c.y=stair_y or Practice.floor_height(s,c.x,c.z)
    c.yaw=math.deg(math.atan2(x-c.x,z-c.z))
    local pocket=s.stair and not f.won and StairArt.pocket()
        or tower and GreatTowerArt.pocket() or land and OverlandArt.pocket() or TowerArt.view_pocket(s)
    if c.pocket~=pocket then eng.scene.set_pocket(c.id,pocket);c.pocket=pocket end
    eng.scene.set_pos(c.id,c.x,c.y,c.z)
    RealmArt.person_injured(c,FieldMagic.person(s,"traveller_"..kin).health==0)
end

function RealmArt.update(time)
    if motion then
        if current_axis=="mundane" then eng.scene.set_rot_deg(motion,0,0,(time*8)%360)
        elseif current_axis=="order" then eng.scene.set_rot_deg(motion,0,0,14*math.sin(time*2.6))
        elseif current_axis=="magic" then eng.scene.set_rot_deg(motion,0,(time*24)%360,11)
        else
            eng.scene.set_pos(motion,origin_x+5.78,baseline+1.18+.15*math.sin(time*1.03),origin_z-2.40)
            eng.scene.set_rot_deg(motion,0,(time*13)%360,9*math.sin(time*.42))
        end
    elseif emission then
        local f=1+.08*math.sin(time*5.02)+.05*math.sin(time*7.87)
        eng.render.set_light(lamps[2],{color={emission[1]*f,emission[2]*f,emission[3]*f}})
    end
end
