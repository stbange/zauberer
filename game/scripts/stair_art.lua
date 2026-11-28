-- SPDX-License-Identifier: MIT
StairArt={}
local items,mesh={},{}
local space,load_height,load_water,last_falls,well_level
local last_frame,display_height

function StairArt.pocket()
    space=space or eng.scene.register_pocket("tower_stair")
    return space
end

local function spawn(name,shape,mat,x,y,z)
    if not mesh[shape] then mesh[shape]=eng.asset.load_mesh("assets/meshes/"..shape..".glb") end
    assert(mesh[shape]>0,"Missing stair model "..shape)
    local id=eng.scene.spawn(name)
    eng.scene.set_pocket(id,StairArt.pocket())
    eng.scene.set_mesh(id,mesh[shape],mat)
    eng.scene.set_pos(id,Stair.x+x,y,Stair.z+z)
    items[name]=id
    return id
end

local function window_frame(a,height)
    local inside=eng.scene.spawn("stair_window")
    local outside=eng.scene.spawn("yard_window")
    eng.scene.set_pocket(inside,StairArt.pocket())
    local ix,iz=Stair.point(a,4.01);local ox,oz=Stair.point(a,4.45)
    eng.scene.set_pos(inside,ix,height,iz);eng.scene.set_pos(outside,ox,height,oz)
    eng.scene.set_rot_deg(inside,0,math.deg(a)+180,0);eng.scene.set_rot_deg(outside,0,math.deg(a),0)
    eng.portal.link(inside,outside,.62,1.15,1,false,false)
end

function StairArt.sync(s,time)
    if not s or not s.stair or s.life.dead then last_frame=nil;return end
    if not items.shaft then
        local atlas=eng.asset.load_texture("assets/textures/tower-atlas.png",true)
        local stone={tex=atlas,roughness=.90,cast_shadow=true}
        local wood={tex=atlas,roughness=.66,cast_shadow=true}
        spawn("shaft","tower-stair",stone,0,0,0)
        spawn("stair_wicks","stair-wicks",{tex=atlas,emissive={1,.46,.12}},0,0,0)
        spawn("cistern_bucket","cistern-bucket",wood,0,-7.78,1.24)
        spawn("lower_drum","windlass-drum",wood,0,-7.14,1.58)
        spawn("upper_drum","windlass-drum",wood,0,.86,1.58)
        local water={color={.19,.36,.41,1},metallic=.36,roughness=.21}
        spawn("bucket_water","bucket-water",water,0,-7.59,1.24)
        spawn("well_surface","bucket-water",water,0,-7.97,1.24)
        eng.scene.set_scale(items.well_surface,1.66,1,1.66)
        spawn("hoist_rope","hoist-line",wood,0,.97,1.24)
        spawn("return_fall","hoist-line",wood,0,.97,1.24)
        spawn("reeved_pulley","moving-sheave",wood,0,-400,1.24)
        for quarter=0,3 do
            local a=(quarter+.5)*Stair.turn/4
            local x,z=Stair.point(a,3.30)
            eng.render.add_light({type="point",pocket="tower_stair",pos={x,Stair.floor(a)+1.65,z},
                color={4.05,2.51,1.29},range=7})
        end
        StairArt.windows={}
        for i,a in ipairs({Stair.turn/4,Stair.turn/2,3*Stair.turn/4}) do
            local x,z=Stair.point(a,3.65)
            window_frame(a,Stair.floor(a)+1.50)
            StairArt.windows[i]=eng.render.add_light({type="point",pocket="tower_stair",
                pos={x,Stair.floor(a)+1.45,z},color={.12,.18,.26},range=7})
        end
    end
    local h=s.hoist
    if last_frame and time>=last_frame then
        local step=(time-last_frame)*3.2
        display_height=display_height+math.max(-step,math.min(step,h.height-display_height))
    else display_height=h.height end
    last_frame=time
    if display_height~=load_height or h.water~=load_water or last_falls~=h.falls then
        eng.scene.set_pos(items.cistern_bucket,Stair.x,-7.78+display_height,Stair.z+1.24)
        eng.scene.set_pos(items.bucket_water,Stair.x,h.water>.0001 and -7.766+display_height+.10*h.water or -400,Stair.z+1.24)
        local double=h.falls==2
        eng.scene.set_pos(items.hoist_rope,Stair.x+(double and -.044 or 0),.97,Stair.z+1.24)
        eng.scene.set_pos(items.return_fall,Stair.x+.044,double and .97 or -400,Stair.z+1.24)
        eng.scene.set_pos(items.reeved_pulley,Stair.x,double and -7.51+display_height or -400,Stair.z+1.24)
        local length=(double and 8.48 or 8.55)-display_height
        eng.scene.set_scale(items.hoist_rope,1,length,1);eng.scene.set_scale(items.return_fall,1,length,1)
        local angle=math.deg(display_height*h.falls/.128)%360
        eng.scene.set_rot_deg(items.lower_drum,angle,0,0);eng.scene.set_rot_deg(items.upper_drum,angle,0,0)
        load_height,load_water,last_falls=display_height,h.water,h.falls
    end
    if well_level~=s.works.well then
        well_level=s.works.well
        eng.scene.set_pos(items.well_surface,Stair.x,well_level>0 and -7.97+.036*well_level or -400,Stair.z+1.24)
    end
    local minute=math.floor(s.life.seconds/60)
    if StairArt.minute~=minute or StairArt.world~=s.world then
        StairArt.minute,StairArt.world=minute,s.world
        local altitude=Sky.read(s.world,s.life.seconds).altitude
        local day=math.max(0,math.min(1,(altitude+8)/25))
        for _,id in ipairs(StairArt.windows) do
            eng.render.set_light(id,{color={.06+1.05*day,.09+1.52*day,.15+2.00*day}})
        end
    end
end
