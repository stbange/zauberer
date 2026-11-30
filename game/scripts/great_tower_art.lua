-- SPDX-License-Identifier: MIT
GreatTowerArt={}
local T,A=GreatTower,GreatTowerArt
local Rooms=TowerRooms
local pi=math.pi
local pieces,meshes={},{}
local key,space,cube,disc,stone_tex,sun,lamplight,chandelier_light,glyph_plane
local gallery_lamps={}
local room_lamps={}
local flames,glyphs,cages={},{},{}
local stair_leaves,room_leaves={},{}
local joining,viewer,working
local gate_view
local smoke,sparks
local chimney_smoke={}
local walls=48
local tower_pocket="great_tower"
local stone={color={.78,.80,.79,1},roughness=.93,cast_shadow=true}
local dark={color={.62,.64,.65,1},roughness=.95,cast_shadow=true}
local wood={color={.24,.135,.083,1},roughness=.81,cast_shadow=true}
local gold={color={.67,.45,.21,1},metallic=.65,roughness=.48,cast_shadow=true}
local iron={color={.31,.34,.34,1},metallic=.48,roughness=.64,cast_shadow=true}
local bench={roughness=.83,cast_shadow=true}
local fittings={metallic=.46,roughness=.38,cast_shadow=true}
local glass={color={.71,.81,.82,.33},roughness=.14,cast_shadow=false}
local wax={color={.96,.68,.32,1},emissive={1.4,.78,.3},cast_shadow=false}
local ink={color={.22,.32,.34,1},roughness=.85,cast_shadow=false}
local linen={color={.76,.68,.48,1},roughness=.96,cast_shadow=false}
local gauze={color={.76,.68,.48,.30},roughness=.96,cast_shadow=false}
local enchanted_linen={color={.48,.63,.60,1},emissive={.055,.12,.096},roughness=.95,cast_shadow=true}
local chalk={color={.8,.77,.60,1},emissive={.08,.065,.044},cast_shadow=false}
local live_chalk={color={.25,.77,.65,1},emissive={.06,.77,.44},cast_shadow=false}
local water={color={.16,.31,.35,1},metallic=.35,roughness=.22,cast_shadow=false}
local tile={color={.39,.43,.42,1},roughness=.88,cast_shadow=false}
local wet_tile={color={.38,.42,.44,1},roughness=.68,cast_shadow=false}
local velvet={color={.28,.086,.074,1},roughness=.98,cast_shadow=false}

function A.pocket()
    space=space or eng.scene.register_pocket(tower_pocket)
    return space
end

local function asset(name)
    if not meshes[name] then meshes[name]=eng.asset.load_mesh("assets/meshes/"..name..".glb") end
    return meshes[name]
end

local function object(name,mesh,mat,x,y,z,sx,sy,sz,yaw)
    local id=eng.scene.spawn("tower_"..name)
    eng.scene.set_pocket(id,working and viewer.pocket or A.pocket())
    eng.scene.set_mesh(id,mesh,mat)
    eng.scene.set_pos(id,x,y,z)
    if sx then eng.scene.set_scale(id,sx,sy,sz) end
    if yaw then eng.scene.set_rot_deg(id,0,yaw,0) end
    local group=working and working.pieces or pieces
    group[#group+1]=id
    if working then
        working.quota=working.quota-1
        if working.quota==0 then coroutine.yield() end
    end
    return id
end

local function box(name,mat,x,y,z,w,h,d,a)
    return object(name,cube,mat,x,y,z,w,h,d,a)
end

local function plank(name,mat,x,z,xx,zz,y,h,w)
    local dx,dz=xx-x,zz-z
    return box(name,mat,(x+xx)/2,y,(z+zz)/2,w,h,math.sqrt(dx*dx+dz*dz)+.025,
        math.deg(math.atan2(dx,dz)))
end

local function table_at(x,y,z,w,d)
    local height=.92
    box("tabletop",wood,x,y+height,z,w,.12,d)
    for _,dx in ipairs({-.41,.41}) do
        for _,dz in ipairs({-.37,.37}) do
            box("table_leg",wood,x+dx*w,y+.44,z+dz*d,.14,.88,.14)
        end
    end
end

local function hearth(x,y,z,lit)
    box("hearth_back",dark,x-.42,y+1,z,.25,2,1.65)
    box("hearth_base",stone,x,y+.1,z,1.08,.2,1.76)
    for _,dz in ipairs({-.79,.79}) do box("fire_jamb",stone,x,y+.73,z+dz,.92,1.35,.20) end
    box("fire_lintel",stone,x,y+1.43,z,1.14,.24,1.87)
    box("flue",dark,x-.17,y+2.26,z,.71,1.43,1.04)
    if lit then
        for i=1,5 do
            object("ember",cube,wax,x+.03*(i%2),y+.26+i%3*.07,z+.18*(i-3),.23,.14+i%3*.07,.14,i*17)
        end
    end
end

local function shelf(x,y,z)
    for _,a in ipairs({-1.46,1.46}) do box("shelf_end",wood,x+a,y+1.31,z,.14,2.62,.46) end
    for tier=0,4 do
        local h=y+.23+tier*.52
        box("shelf_board",wood,x,h,z,2.95,.075,.46)
        for i=0,8 do
            local mat=(i+tier)%3==0 and linen or (i+tier)%3==1 and ink or gold
            local height=.24+(i*3+tier)%4*.046
            box("volume",mat,x-1.2+i*.265,h+.047+height/2,z-.02,.17,height,.32)
        end
    end
end

local function fitting(kind,x,y,z,index,s)
    if kind=="hearth" then
        local fire=T.fire(s,index)
        hearth(x,y,z,fire and fire.lit)
        box("damper_handle",iron,x+.21,y+1.57,z+.47,.27,.045,.043,fire.flue.open and 0 or 90)
    elseif kind=="flue_bank" then
        box("chimney_plinth",dark,x,y+.13,z,3.86,.26,1.24)
        for i,outlet in ipairs(T.flues) do
            local xx,zz=outlet[2],outlet[3]
            local height=1.22+i*.16
            box("chimney_stack",stone,xx,y+height/2,zz,.83,height,.83)
            box("chimney_cap",dark,xx,y+height,zz,.99,.13,.99)
            object("chimney_mouth",disc,wood,xx,y+height+.076,zz,.32,.017,.32)
        end
    elseif kind=="shelf" or kind=="rack" then
        shelf(x,y,z)
    elseif kind=="still" then
        object("still_bench",asset("laboratory"),bench,0,y,0)
        object("copperwork",asset("instruments"),fittings,0,y,0)
        object("receivers",asset("flasks"),glass,0,y,0)
    elseif kind=="sight" then
        table_at(x,y,z,1.22,.72)
        object("celestial_sight",asset("armillary"),gold,x-.03,y+.23,z+3.91,.95,.95,.95)
    elseif kind=="windlass" then
        table_at(x,y,z,1.7,.8)
        object("windlass",asset("windlass-drum"),iron,x,y+.8,z)
        object("bucket",asset("cistern-bucket"),wood,x+.96,y,z)
        if index==T.kitchen then
            object("header_tank",disc,wood,x-.36,y+.39,z,.36,.77,.36)
            local kg=s.tower.waterworks.kitchen
            if kg>0 then object("header_water",disc,water,x-.36,y+.10+.15*kg,z,.31,.012,.31) end
            box("kitchen_riser",gold,x+.48,y+.40,z,.064,.8,.064)
        end
    elseif kind=="lower_cage" or kind=="upper_cage" then
        for _,dx in ipairs({-.69,.69}) do
            box("cargo_guide",wood,x+dx,y+1.33,z,.13,2.65,.12)
            box("cargo_guide",wood,x+dx,y+1.33,z+.48,.13,2.65,.12)
        end
        box("shaft_head",stone,x,y+2.59,z+.24,1.66,.26,.82)
        object("windlass",asset("windlass-drum"),iron,x,y+2.20,z+.11,.51,.51,.51)
        local d={x=x,y=y,z=z}
        d.deck=box("goods_cradle",wood,x,y+.19,z+.25,1.18,.26,.76)
        d.load=box("covered_tray",linen,x,y+.40,z+.25,.46,.14,.32)
        local place=working and working.cages or cages
        place[kind=="lower_cage" and "transfer" or "solar"]=d
    elseif kind=="tub" then
        local r=.87
        object("tub_bottom",disc,wood,x,y+.09,z,r,.18,r)
        for i=0,15 do
            local a,b=i*2*pi/16,(i+1)*2*pi/16
            plank("tub_stave",wood,x+r*math.sin(a),z-r*math.cos(a),x+r*math.sin(b),z-r*math.cos(b),y+.34,.56,.08)
        end
        local bath=s.tower.bath
        local kg=index==5 and bath.cold+bath.hot or 2
        if kg>0 then
            local surface=r*.88
            local depth=index==5 and kg/(1000*pi*surface^2) or .42*kg/12
            object("bath_water",disc,water,x,y+.19+depth,z,surface,.009,surface)
        end
        if index==5 then
            for column=-2,2 do
                for row=-2,2 do
                    box("bath_slate",wet_tile,x+column*.50,y+.013,z+row*.49,.485,.026,.476)
                end
            end
            box("bath_drain",iron,x+.98,y+.038,z+.43,.24,.018,.32)
            for i=-1,1 do box("bath_drain_slot",dark,x+.98+i*.056,y+.049,z+.43,.029,.006,.245) end
            for i=1,5 do
                box("bath_duckboard",wood,x,y+.035,z+.78+i*.14,1.28,.07,.115)
            end
            box("bath_wall_peg",iron,x-.86,y+1.70,z-.54,.28,.09,.09)
            box("bath_folded_towel",linen,x-.84,y+1.35,z-.52,.41,.70,.10)
            box("bath_riser",gold,x,y+.53,z-.83,.07,1.05,.075)
            box("bath_spout",gold,x,y+1.0,z-.67,.079,.08,.36)
            local yaw=s.tower.waterworks.valve and 0 or 90
            box("bath_stopcock",iron,x,y+1.12,z-.79,.27,.06,.055,yaw)
            box("rain_rinse_pipe",iron,x+.36,y+.39,z-.74,.078,.78,.08)
            box("rain_rinse_spout",iron,x+.36,y+.72,z-.60,.08,.08,.33)
        elseif index==T.stillhouse then
            local still=s.tower.waterworks.still
            local hx,hz,r=x+.56,z-.61,.31
            object("header_bottom",disc,wood,hx,y+1.06,hz,r,.10,r)
            for i=0,11 do
                local a,b=i*2*pi/12,(i+1)*2*pi/12
                local ax,az=hx+r*math.sin(a),hz-r*math.cos(a)
                local bx,bz=hx+r*math.sin(b),hz-r*math.cos(b)
                plank("header_stave",wood,ax,az,bx,bz,y+1.24,.38,.045)
                plank("header_band",iron,ax,az,bx,bz,y+1.33,.037,.050)
            end
            if still.kg>0 then
                object("still_header_surface",disc,water,hx,y+1.12+.16*still.kg,hz,.279,.013,.279)
            end
            box("cooling_riser",gold,x+.59,y+.79,z-.93,.065,1.58,.063)
            box("cooling_spout",gold,x+.59,y+.80,z-.55,.076,.07,.76)
            box("cooling_stopcock",iron,x+.59,y+.91,z-.79,.26,.051,.043,still.open and 0 or 90)
            box("piston_lever",wood,x-.53,y+.75,z-.53,.13,.085,.93,15)
        end
    elseif kind=="barrel" or kind=="spring" then
        local r=.57
        object(kind,disc,wood,x,y+.33,z,r,.66,r)
        if kind~="barrel" then object("water",disc,water,x,y+.66,z,r*.89,.02,r*.89) end
        if index==#T.floors then
            box("roof_rinse_outlet",iron,x-.37,y+.12,z,.68,.098,.09)
            box("roof_rinse_stopcock",gold,x-.57,y+.20,z,.09,.12,.29)
        end
    elseif kind=="bed" then
        box("bedframe",wood,x,y+.24,z,1.24,.46,2.0)
        box("mattress",linen,x,y+.49,z,1.15,.14,1.82)
        box("pillow",linen,x,y+.60,z-.63,1.0,.12,.35)
        box("coverlet",ink,x,y+.585,z+.34,1.18,.09,1.2)
        box("headboard",wood,x,y+.79,z-.97,1.30,1.54,.12)
        if index==T.bedroom then
            for _,dx in ipairs({-.605,.605}) do
                for _,dz in ipairs({-.93,.93}) do
                    box("bed_post",wood,x+dx,y+1.17,z+dz,.105,2.32,.105)
                    box("bed_finial",gold,x+dx,y+2.405,z+dz,.11,.17,.11)
                end
            end
            box("bed_canopy",velvet,x,y+2.29,z,1.39,.11,2.01)
            box("bed_valance",velvet,x,y+2.18,z+.97,1.39,.23,.076)
        end
    elseif kind=="chest" or kind=="crate" or kind=="keepsake" then
        local scale=kind=="keepsake" and .65 or 1
        local base=y
        if kind=="keepsake" then table_at(x,y,z,.96,.66);base=base+.98 end
        box("chest",wood,x,base+.32*scale,z,1.18*scale,.64*scale,.69*scale)
        for _,dx in ipairs({-.35,.35}) do box("band",iron,x+dx*scale,base+.66*scale,z,.072*scale,.04,.74*scale) end
    elseif kind=="gate" then
        local gate=T.gate
        local length=gate.z-gate.approach+1
        local centre=gate.z-length/2
        for _,side in ipairs({-1,1}) do
            box("gate_jamb",dark,side*(gate.width/2+.22),y+gate.height/2,centre,.44,gate.height,length)
        end
        box("gate_lintel",stone,0,y+gate.height+.35,centre,gate.width+.9,.7,length)
        box("gate_sill",dark,0,y-.075,centre,gate.width,.15,length)
    elseif kind=="screen" then
        box("linen_screen",T.screen_opaque(s,s.z) and enchanted_linen or gauze,x,y+.92,z,1.8,1.75,.10)
        for _,dx in ipairs({-.91,.91}) do box("screen_pole",wood,x+dx,y+1,z,.12,2,.12) end
    elseif kind=="privy_seat" then
        box("privy_chute",dark,x,y+.28,z,.89,.56,.65)
        box("privy_seat",wood,x,y+.58,z,.96,.11,.71)
        object("privy_lid",disc,iron,x,y+.65,z,.22,.036,.22)
    elseif kind=="anvil" then
        box("anvil_block",wood,x,y+.31,z,.71,.62,.59)
        box("anvil",iron,x,y+.71,z,.83,.22,.45)
        hearth(x-2,y,z,false)
    elseif kind=="drying_rack" then
        local rack=s.works.drying
        table_at(x,y,z,1.48,.76)
        box("drying_box_back",wood,x,y+1.38,z-.33,1.3,.77,.09)
        for _,side in ipairs({-1,1}) do box("drying_box_end",wood,x+side*.61,y+1.38,z,.085,.77,.68) end
        box("drying_box_lid",wood,x,y+1.79,z,1.34,.085,.72)
        for i=-4,4 do box("drying_tray_slat",linen,x+i*.12,y+1.12,z,.09,.042,.59) end
        local opened=rack and rack.vent
        for i=1,4 do
            box("drying_louver",iron,x,y+1.32+i*.092,z+.32,1.14,opened and .037 or .087,.046)
        end
        box("drying_vent_handle",gold,x+.53,y+1.64,z+.38,.115,.06,.075)
        local sample=rack and rack.sample
        if sample then
            local leaves=sample.species=="silverfrond" and ink or gold
            for i=1,5 do box("drying_specimen",leaves,x+i*.105-.37,y+1.177,z+.05*(i%3),.13,.04,.24,i*37) end
        end
    elseif kind=="bell_shelf" then
        table_at(x,y,z,1.48,.76)
        local bx,bz=x+.47,z-.18
        box("bell_bracket",wood,bx,y+1.17,bz,.24,.46,.12)
        box("bell_pin",iron,bx,y+1.38,bz+.10,.06,.06,.27)
        object("bell_crown",disc,gold,bx,y+1.29,bz+.18,.092,.09,.092)
        object("bell_lip",disc,gold,bx,y+1.235,bz+.18,.127,.048,.127)
        object("bell_clapper",disc,iron,bx,y+1.197,bz+.18,.023,.068,.023)
        if s.tower.breakfast then
            box("received_tray",wood,x-.12,y+1.004,z,.52,.05,.36)
            box("tray_cover",linen,x-.12,y+1.075,z,.44,.10,.30)
            local receipt=s.tower.experiments and s.tower.experiments.bell_receipt
            if receipt and receipt.parcel==s.tower.breakfast.id then
                box("brass_parcel_tag",gold,x+.09,y+1.07,z+.16,.115,.021,.084,-14)
            end
        end
    elseif kind=="proof_bench" then
        table_at(x,y,z,1.48,.76)
        box("proof_baffle",iron,x,y+1.26,z-.28,1.32,.62,.11)
        box("proof_slide",gold,x,y+1.035,z,.91,.08,.16)
        for _,side in ipairs({-1,1}) do
            box("proof_head",iron,x+side*.49,y+1.20,z,.18,.26,.31)
        end
        object("proof_cuvette",disc,glass,x,y+1.14,z,.102,.20,.102)
    elseif kind=="altar" then
        box("altar_foot",dark,x,y+.13,z,1.41,.26,.71)
        box("altar_stone",stone,x,y+.52,z,1.18,.60,.62)
        box("altar_slab",dark,x,y+.87,z,1.45,.15,.74)
        box("altar_cloth",velvet,x-.24,y+1.005,z,.63,.07,.70)
        object("offering_basin",disc,gold,x+.31,y+1.01,z+.045,.20,.13,.20)
        object("offering_basin_interior",disc,water,x+.31,y+1.082,z+.045,.15,.012,.15)
        for _,side in ipairs({-1,1}) do
            box("oratory_candle",linen,x+side*.48,y+1.09,z-.23,.07,.21,.07)
            box("oratory_flame",wax,x+side*.48,y+1.23,z-.23,.042,.08,.041)
        end
    elseif kind and kind~="window" then
        table_at(x,y,z,kind=="wide_table" and 2.86 or 1.48,.76)
        box("working_surface",kind=="garden" and ink or linen,x+.13,y+1.01,z,.82,.07,.52)
        if kind=="desk" or kind=="pact" then box("candle",wax,x-.42,y+1.16,z,.047,.26,.047) end
    end
end

local function shell(index,y,height,sealed)
    local radius=T.inner(index)+.19
    local cap=index==#T.floors
    local wall_height=cap and 1.18 or height
    for j=0,walls-1 do
        local a,b=(j-.5)*2*pi/walls,(j+.5)*2*pi/walls
        local x,z,xx,zz=radius*math.sin(a),-radius*math.cos(a),radius*math.sin(b),-radius*math.cos(b)
        local opening=not cap and index>=T.foot and (j==0 or index==T.bedroom and (j==1 or j==walls-1))
        local gate=index==T.foot and T.gate_wall(x,z,xx,zz,function(ax,az,bx,bz,header)
            local h=header and height-T.gate.height or height
            plank("gate_wall",stone,ax,az,bx,bz,y+height-h/2,h,.43)
        end)
        if opening then
            plank("window_seat",stone,x,z,xx,zz,y+.38,.76,.71)
            plank("window_head",stone,x,z,xx,zz,y+(height+2.9)/2,height-2.9,.71)
            if sealed then plank("closed_shutter",wood,x,z,xx,zz,y+1.83,2.14,.28) end
        elseif not gate then
            plank("outer_wall",j%7==0 and dark or stone,x,z,xx,zz,y+wall_height/2,wall_height,.43)
        end
        if not cap and j%4==2 then
            local angle=(a+b)*.5
            local r=radius-.22
            box("bonded_pier",dark,r*math.sin(angle),y+height*.5,-r*math.cos(angle),.37,height,.57,-math.deg(angle))
        end
    end
end

local function swing_stair_leaf(s,leaf)
    local d=leaf.door
    local fraction=T.door_fraction(s,d)
    if fraction==leaf.fraction then return end
    local half=.76
    local angle=fraction*math.pi/2
    local along=half*math.sin(angle)
    local side=half*(1-math.cos(angle))
    local x,z=d.x+d.nz*side-d.nx*along,d.z-d.nx*side-d.nz*along
    local yaw=leaf.yaw-math.deg(angle)
    eng.scene.set_pos(leaf.panel,x,leaf.y+1.13,z)
    eng.scene.set_rot_deg(leaf.panel,0,yaw,0)
    local turn=math.rad(yaw)
    eng.scene.set_pos(leaf.bar,x-math.sin(turn)*.09,leaf.y+1.04+.29*fraction,z-math.cos(turn)*.09)
    eng.scene.set_rot_deg(leaf.bar,0,yaw,fraction*71)
    leaf.fraction=fraction
end

local function threshold(d,y,s)
    local yaw=math.deg(math.atan2(d.nx,d.nz))
    local x,z=d.x,d.z
    for _,side in ipairs({-1,1}) do
        box("door_pier",dark,x+d.nz*side*.88,y+1.18,z-d.nx*side*.88,.24,2.36,.33,yaw)
    end
    box("door_head",wood,x,y+2.40,z,1.96,.19,.38,yaw)
    box("door_threshold",gold,x,y+.014,z,1.52,.025,.28,yaw)
    local panel=box("stair_door",wood,x,y+1.13,z,1.50,2.24,.10,yaw)
    local bar=box("stair_door_bar",iron,x,y+1.04,z,1.38,.091,.12,yaw)
    local leaf={door=d,panel=panel,bar=bar,y=y,yaw=yaw}
    local group=working and working.leaves or stair_leaves
    group[#group+1]=leaf
    swing_stair_leaf(s,leaf)
end

local function swing_room_leaf(s,leaf)
    local room=leaf.room
    local fraction=Rooms.position(s,room)
    if fraction==leaf.fraction then return end
    local x,z,xx,zz=Rooms.leaf(room,fraction)
    local yaw=math.deg(math.atan2(zz-z,x-xx))
    eng.scene.set_pos(leaf.panel,(x+xx)/2,leaf.y+room.height/2,(z+zz)/2)
    eng.scene.set_rot_deg(leaf.panel,0,yaw,0)
    eng.scene.set_pos(leaf.handle,x+(xx-x)*.87,leaf.y+1.06,z+(zz-z)*.87)
    eng.scene.set_rot_deg(leaf.handle,0,yaw,0)
    leaf.fraction=fraction
    return true
end

local function room_lamp_point(room,y)
    return room.nx*6.0+room.tx*.63,y+1.84,room.nz*6.0+room.tz*.63
end

local function light_room(s,room,y)
    local x,h,z=room_lamp_point(room,y)
    local swing=Rooms.position(s,room)
    local color=room.dark and {1.6*swing,1.3*swing,.91*swing} or {9.2,5.51,2.69}
    eng.render.set_light(room_lamps[room.slot],{pos={x,h,z},range=10,color=color,
        dir={room.nx,room.nz,Rooms.light_marker(room,swing)}})
end

local function room_door(s,room,y,ceiling)
    local x,z=room.x,room.z
    local yaw=math.deg(math.atan2(room.nx,room.nz))
    local half=room.width/2
    box("room_wall_head",stone,x,y+(ceiling+room.height)/2,z,room.width+.07,ceiling-room.height,.25,yaw)
    for _,side in ipairs({-1,1}) do
        local offset=side*(half+.09)
        box("oak_jamb",wood,x+offset*room.tx,y+room.height/2,z+offset*room.tz,.17,room.height,.29,yaw)
    end
    box("oak_lintel",wood,x,y+room.height+.09,z,room.width+.34,.18,.33,yaw)
    box("worn_sill",dark,x,y+.015,z,room.width,.03,.32,yaw)
    local panel=box(room.id,wood,x,y+room.height/2,z,room.width-.03,room.height-.04,.11,yaw)
    local handle=box("room_door_handle",gold,x,y+1.06,z,.13,.073,.26,yaw)
    if not room.dark then
        local lx,lh,lz=room_lamp_point(room,y)
        box("lamp_bracket",iron,lx+room.nx*.28,lh-.18,lz+room.nz*.28,.23,.11,.77,yaw)
        object("lamp_bowl",disc,gold,lx,lh-.13,lz,.19,.11,.19)
        box("lamp_wick",wax,lx,lh,lz,.058,.16,.065,yaw)
    end
    local leaf={room=room,y=y,panel=panel,handle=handle}
    local group=working and working.room_leaves or room_leaves
    group[#group+1]=leaf
    swing_room_leaf(s,leaf)
end

local function circle_gallery(y)
    box("chandelier_rod",iron,0,y+9.99,0,.08,3.97,.08)
    object("chandelier_rim",disc,iron,0,y+7.99,0,1.12,.07,1.12)
    for i=0,7 do
        local a=i*2*pi/8
        local x,z=.86*math.sin(a),-.86*math.cos(a)
        box("chandelier_candle",gold,x,y+8.14,z,.15,.29,.15)
        box("chandelier_flame",wax,x,y+8.36,z,.075,.18,.075)
    end
    for i=0,11 do
        local a=(i+.5)*2*pi/12
        local x,z=14*math.sin(a),-14*math.cos(a)
        box("gallery_corbel",dark,x,y+5.39,z,.54,.52,.77,-math.deg(a))
        box("gallery_pillar",stone,x,y+2.68,z,.44,5.36,.44,-math.deg(a))
        box("gallery_shoe",dark,x,y+.25,z,.64,.50,.61,-math.deg(a))
        if i%3==1 then
            box("brass_sconce",gold,x,y+2.96,z,.43,.19,.38)
            box("sconce_flame",wax,x,y+3.19,z,.15,.39,.17)
            box("wool_tapestry",velvet,x,y+5,z,1.32,2.20,.08,-math.deg(a))
        end
    end
    for i=0,23 do
        local a,b=i*pi/24,(i+1)*pi/24
        local x,z=14.65*math.sin(a),-14.65*math.cos(a)
        local xx,zz=14.65*math.sin(b),-14.65*math.cos(b)
        if i<8 or i>=12 then
            plank("gallery_walk",wood,x,z,xx,zz,y+5.875,.25,2.83)
        else
            for _,strip in ipairs({{13.49,.50},{15.6,.90}}) do
                local r=strip[1]
                plank("gallery_walk",wood,r*math.sin(a),-r*math.cos(a),r*math.sin(b),-r*math.cos(b),
                    y+5.875,.25,strip[2])
            end
        end
        local ix,iz=13.15*math.sin(a),-13.15*math.cos(a)
        local jx,jz=13.15*math.sin(b),-13.15*math.cos(b)
        plank("gallery_rail",gold,ix,iz,jx,jz,y+6.9,.10,.11)
        box("gallery_baluster",wood,ix,y+6.43,iz,.13,.94,.13)
    end
    local f=T.gallery_stair
    for i=0,f.count do
        local p=i/f.count
        local x,z=T.point(f,p)
        box("gallery_stair_tread",wood,x,y+i*f.dy/f.count-.10,z,1.16,.20,.29,90-math.deg(f.a+f.run*p))
    end
end

local function bedroom_finish(y)
    box("woven_runner",velvet,0,y+.018,-3.4,1.53,.036,7.5)
    for _,x in ipairs({-.693,.693}) do box("runner_binding",linen,x,y+.037,-3.4,.061,.015,7.38) end
    local z=-T.inner(T.bedroom)-.05
    for _,x in ipairs({-.74,.74}) do
        box("window_mullion",wood,x,y+1.83,z,.12,2.16,.24)
    end
    box("window_transom",wood,0,y+2.60,z,4.06,.145,.23)
    box("copper_candle_base",gold,-1.08,y+.80,z+.30,.29,.085,.23)
    box("sill_candle",linen,-1.08,y+.932,z+.30,.088,.21,.081)
    box("sill_flame",wax,-1.08,y+1.092,z+.30,.056,.109,.054)
end

local function floor(s,index)
    local y=T.base(index)
    local cap=index==#T.floors
    local height=cap and 1.18 or T.base(index+1)-y
    local r=T.inner(index)+.35
    object("pavement",disc,dark,0,y-.09,0,r,.18,r)
    if not cap then object("vault",disc,stone,0,y+height+.12,0,r,.24,r) end
    shell(index,y,height,index==T.bedroom and s.tower.bedfire.shutters)
    for _,line in ipairs(T.partitions(s,index)) do
        plank("radial_wall",stone,line.x,line.z,line.xx,line.zz,y+height*.5,height,.25)
    end
    for _,room in ipairs(Rooms.rooms(s,index)) do room_door(s,room,y,height) end
    for _,d in ipairs(T.doors(index)) do threshold(d,y,s) end
    for _,node in ipairs(T.floors[index][4]) do fitting(node[4],node[2],y,node[3],index,s) end
    if index==T.bedroom then bedroom_finish(y)
    elseif index==T.kitchen then
        local _,where=TowerHouse.worker(s)
        if where=="kitchen" then
            object("household_cook",asset("rival-scholar"),bench,-2.35,y,-2.40,.93,.93,.93,42)
        end
    elseif index==T.forge then
        local _,where=TowerRepairs.worker(s)
        if where=="forge" then object("household_fitter",asset("rival-scholar"),bench,-1.46,y,-3.46,.97,.97,.97,112) end
    end
    if index==T.hall then
        circle_gallery(y)
        object("clear_field",disc,tile,0,y+.011,0,12,.019,12)
        for i=0,47 do
            local a,b=i*2*pi/48,(i+1)*2*pi/48
            plank("circle_reference",gold,12*math.sin(a),-12*math.cos(a),12*math.sin(b),-12*math.cos(b),y+.035,.008,.042)
        end
        object("datum_pin",disc,chalk,0,y+.025,0,.11,.027,.11)
        local pins=T.circle_nodes(s)
        local cursor=s.slate.impression or 0
        local active=s.discoveries.circle and cursor==6
        for i,pin in ipairs(pins) do
            local pattern=glyphs[s.circle[i]]
            local reached=cursor>=i*2-1
            local hue=reached and (active and live_chalk or wax) or chalk
            object("ritual_pin",disc,dark,pin.x,y+.028,pin.z,.20,.046,.20)
            local sign=s.slate.arrows[i]
            if pattern then
                local material=pattern[reached and (active and 2 or 3) or 1]
                object("ritual_glyph",glyph_plane,material,pin.x,y+.064,pin.z,1.40,1,1.40,
                    -pin.angle-(sign<0 and 180 or 0))
            end
            local tip_x,tip_z=pin.x+pin.dx*.88,pin.z+pin.dz*.88
            plank("ritual_bearing",hue,pin.x,pin.z,tip_x,tip_z,y+.039,.027,.08)
            for _,side in ipairs({-1,1}) do
                plank("ritual_arrow",hue,tip_x,tip_z,tip_x-(pin.dx+side*pin.dz)*.20,
                    tip_z-(pin.dz-side*pin.dx)*.20,y+.039,.027,.065)
            end
            local next_pin=pins[i%3+1]
            if s.slate.joins[i] and s.circle[i]~="" and s.circle[i%3+1]~="" then
                local strip=cursor>=i*2 and (active and live_chalk or wax) or chalk
                plank("chalk_join",strip,pin.x,pin.z,next_pin.x,next_pin.z,y+.041,.009,.041)
            end
        end
    end
    if index>=T.foot and s.world and s.world.landscape then
        OverlandArt.outlook(s,object)
    elseif index>=T.foot then
        -- The current outlook is shared with the first-release exterior. It is
        -- scaled around the bedroom sight point to fit the renderer's far plane.
        local distance=s.world and s.world.distance.village or 3000
        object("winter_valley_beyond",asset("winter-overlook"),stone,0,1.47,0,1,1,distance/3000)
        if s.world then object("parish_roofs",asset("parish-horizon"),wood,0,1.47-(104+24)/12,-distance/12) end
    end
end

local function stairs(s,flight)
    local i,lane=flight.lower,flight.lane
    local f=T.flight(i,lane)
    for j=0,f.count do
        local p=j/f.count
        local x,z=T.point(f,p)
        local h=T.stair_height(i,f,p)
        local angle=f.a+math.rad(151)*p
        box("stone_tread",j%5==0 and stone or dark,x,h-.12,z,1.68,.24,f.arc/f.count+.09,-math.deg(angle)+90)
        if j<f.count then
            local xx,zz=T.point(f,(j+1)/f.count,.83)
            local ax,az=T.point(f,p,.83)
            plank("stair_wall",stone,ax,az,xx,zz,h+1.34,3.2,.27)
            if j%5==0 then
                local rx,rz=T.point(f,p,-.83)
                box("rail_post",wood,rx,h+.49,rz,.11,1.0,.11)
            end
            local bx,bz=T.point(f,p,-.83)
            local cx,cz=T.point(f,(j+1)/f.count,-.83)
            if j>0 and j<f.count-2 then
                plank("stair_inner_wall",dark,bx,bz,cx,cz,h+1.34,3.2,.23)
                plank("stair_rail",wood,bx,bz,cx,cz,h+1,.13,.32)
            end
            local tx,tz=T.point(f,(j+.5)/f.count)
            box("stair_vault",stone,tx,h+2.81,tz,1.91,.23,f.arc/f.count+.25,-math.deg(angle)+90)
        end
    end
    for _,p in ipairs({.23,.75}) do
        local x,z=T.point(f,p,-.65)
        local y=T.stair_height(i,f,p)
        box("stair_sconce",iron,x,y+1.64,z,.18,.24,.18)
        box("stair_candle",wax,x,y+1.82,z,.09,.27,.09)
    end
    for _,end_floor in ipairs({i,i+1}) do
        local door=T.door(end_floor,lane,end_floor==i)
        threshold(door,T.base(end_floor),s)
    end
end

-- Reuse one clipped sightline to the closest open threshold. While its
-- destination builds behind the aperture, the current room stays intact.
local function release_join()
    if not joining then return end
    for _,id in ipairs(joining.pieces) do eng.scene.despawn(id) end
    eng.scene.set_pos(viewer.entry,0,-4096,0)
    eng.scene.set_pos(viewer.exit,0,-4096,0)
    joining=nil
end

local function near_door(s)
    local current=s.tower
    if current.gallery or current.gallery_step then return end
    if current.flight then
        local door,endpoint=T.landing(s)
        if (door.x-s.x)^2+(door.z-s.z)^2<6.4^2 and T.door_fraction(s,door)>.15 then
            return door,endpoint
        end
        return
    end
    local candidate,nearest=nil,6.4^2
    for _,door in ipairs(T.doors(current.floor)) do
        local d=(door.x-s.x)^2+(door.z-s.z)^2
        if d<nearest and T.door_fraction(s,door)>.15 then
            candidate,nearest=door,d
        end
    end
    return candidate
end

local function open_viewer()
    local name="tower_through_door"
    local pocket=eng.scene.register_pocket(name)
    local function anchor(name,where)
        local id=eng.scene.spawn(name)
        eng.scene.set_pocket(id,where)
        eng.scene.set_pos(id,0,-4096,0)
        return id
    end
    local entry=anchor("tower_sightline_source",A.pocket())
    local exit=anchor("tower_sightline_destination",pocket)
    eng.portal.link(entry,exit,1.52,2.26,1,false,false)
    eng.render.add_light({type="dir",pocket=name,dir={.14,-.56,-.34},color={1.57,1.48,1.39}})
    viewer={pocket=pocket,entry=entry,exit=exit,
        lamp=eng.render.add_light({type="point",pocket=name,color={0,0,0},range=25}),
        doorway=eng.render.add_light({type="point",pocket=name,color={0,0,0},range=19})}
end

local function stream_join(s)
    if s.opening then return end
    local door,index=near_door(s)
    if not door then release_join();return end
    local wanted=door.id.."/"..(index or s.tower.floor).."/"..tostring(index)
    if joining and joining.key~=wanted then release_join() end
    if not joining then
        if not viewer then open_viewer() end
        joining={key=wanted,pieces={},cages={},leaves={},room_leaves={},index=index,thread=coroutine.create(function()
            if index then floor(s,index) else stairs(s,door) end
        end)}
    end
    if joining.ready then
        for _,leaf in ipairs(joining.leaves) do swing_stair_leaf(s,leaf) end
        for _,leaf in ipairs(joining.room_leaves) do swing_room_leaf(s,leaf) end
        return
    end
    working=joining
    working.quota=40
    local ok,err=coroutine.resume(working.thread)
    working=nil
    assert(ok,err)
    if coroutine.status(joining.thread)~="dead" then return end
    local y=T.base(index or s.tower.floor)
    local x,z=door.x,door.z
    local yaw=math.deg(math.atan2(door.nx,door.nz))+(index and 0 or 180)
    eng.scene.set_pos(viewer.entry,x,y+1.14,z)
    eng.scene.set_rot_deg(viewer.entry,0,yaw,0)
    eng.scene.set_pos(viewer.exit,x,y+1.14,z)
    eng.scene.set_rot_deg(viewer.exit,0,yaw+180,0)
    eng.render.set_light(viewer.lamp,{pos=index and {-3.4,y+2,-.7} or {door.x,y+1.7,door.z},
        color={3.6,2.53,1.56}})
    eng.render.set_light(viewer.doorway,{pos={door.x*.78,y+2.4,door.z*.78},color={5.1,4.2,3.0}})
    joining.ready=true
    joining.thread=nil
end

function A.draw_gate(s)
    local visible=Overland.gate_near(s,14)
    if not visible and not gate_view then return end
    if not gate_view then
        local mesh=eng.asset.box(1,1,1)
        local function view(name,pocket,yaw)
            local frame=eng.scene.spawn("great_gate_"..name)
            eng.scene.set_pocket(frame,pocket)
            eng.scene.set_rot_deg(frame,0,yaw,0)
            local leaves={}
            for _,side in ipairs({-1,1}) do
                local leaf=eng.scene.spawn("great_gate_leaf")
                eng.scene.set_pocket(leaf,pocket)
                eng.scene.set_mesh(leaf,mesh,wood)
                eng.scene.set_scale(leaf,T.gate.width/2-.025,T.gate.height-.04,.18)
                leaves[side]=leaf
            end
            return {frame=frame,leaves=leaves}
        end
        gate_view={view("hall",A.pocket(),180),view("road",OverlandArt.pocket(),0)}
        eng.portal.link(gate_view[1].frame,gate_view[2].frame,T.gate.width,T.gate.height,1,false,true)
    end
    local fraction=visible and (s.tower.gate_fraction or (s.tower.gate and 1 or 0)) or 0
    local gate=T.gate
    local y=T.base(T.foot)+gate.height/2
    local aperture=visible and fraction>.01 and y or -4096
    local angle=math.pi/2*fraction
    local half=gate.width/2
    for _,view in ipairs(gate_view) do
        eng.scene.set_pos(view.frame,0,aperture,gate.z)
        for side,leaf in pairs(view.leaves) do
            local x=side*half*(1-math.cos(angle)/2)
            local z=gate.z+half*math.sin(angle)/2
            eng.scene.set_pos(leaf,x,visible and y or -4096,z)
            eng.scene.set_rot_deg(leaf,0,side*math.deg(angle),0)
        end
    end
end

function A.reset()
    release_join()
    if not key then return end
    for _,id in ipairs(pieces) do eng.scene.despawn(id) end
    pieces,cages,stair_leaves,room_leaves={},{},{},{}
    if smoke then eng.particles.set_rate(smoke,0);eng.particles.set_rate(sparks,0) end
    for _,emitter in ipairs(chimney_smoke) do eng.particles.set_rate(emitter,0) end
    key=nil
end

function A.sync(s)
    local indoors=T.inside(s)
    if (not indoors and not Overland.gate_near(s,14)) or (s and s.life.dead) then A.reset();return end
    local tower=s.tower
    local index=indoors and tower.floor or T.foot
    local flight=indoors and tower.flight
    local lit=indoors and T.visible_fire(s)
    local place=flight and ("stair/"..flight.lower.."/"..flight.lane) or ("floor/"..index)
    local wanted=s.id.."/"..place.."/"..tostring(lit).."/"..tostring(lit and T.fire(s,lit).draft)
    local fire=T.fire(s,tower.floor)
    if fire then wanted=wanted.."/"..tostring(fire.flue.open) end
    if not flight and tower.floor==T.hall then
        wanted=wanted.."/"..Codec.save({s.slate,s.circle,s.facing})
    elseif not flight and tower.floor==5 then
        wanted=wanted.."/"..tostring(not not T.screen_opaque(s,s.z)).."/"..(tower.bath.cold+tower.bath.hot)
            .."/"..tostring(tower.waterworks.valve)
    elseif not flight and tower.floor==T.kitchen then
        local _,where=TowerHouse.worker(s)
        wanted=wanted.."/"..tower.waterworks.kitchen.."/"..where
    elseif not flight and tower.floor==T.stillhouse then
        local still=tower.waterworks.still
        wanted=wanted.."/"..still.kg.."/"..tostring(still.open)
    elseif not flight and tower.floor==T.forge then
        local _,where=TowerRepairs.worker(s)
        wanted=wanted.."/"..tostring(where)
    elseif not flight and tower.floor==T.herbarium then
        local rack=s.works.drying
        wanted=wanted.."/"..tostring(rack and rack.vent).."/"..tostring(rack and rack.sample and rack.sample.species)
    elseif not flight and tower.floor==17 then
        wanted=wanted.."/"..tostring(tower.breakfast and tower.breakfast.id)
    elseif not flight and tower.floor==T.bedroom then
        wanted=wanted.."/"..tostring(tower.bedfire.shutters)
    end
    if key==wanted then
        for _,leaf in ipairs(stair_leaves) do swing_stair_leaf(s,leaf) end
        for _,leaf in ipairs(room_leaves) do
            if swing_room_leaf(s,leaf) then light_room(s,leaf.room,leaf.y) end
        end
        if indoors then stream_join(s) else release_join() end
        return
    end
    A.reset()
    if not cube then
        cube=eng.asset.box(1,1,1)
        disc=eng.asset.cylinder(1,1,1,walls)
        stone_tex=eng.asset.load_texture("assets/textures/tower-masonry.png",true)
        stone.tex,dark.tex=stone_tex,stone_tex
        bench.tex=eng.asset.load_texture("assets/textures/tower-atlas.png",true)
        fittings.tex=bench.tex
        for i=1,6 do flames[i]=eng.asset.load_texture("assets/textures/flame-"..i..".png",true) end
        glyph_plane=eng.asset.load_mesh("assets/workbench/chalk-plane.glb")
        for _,name in ipairs({"source","gate","return"}) do
            local tex=eng.asset.load_texture("assets/workbench/glyph-"..name..".png",true)
            glyphs[name]={}
            for i,material in ipairs({chalk,live_chalk,wax}) do
                glyphs[name][i]={tex=tex,color=material.color,emissive=material.emissive,cast_shadow=false}
            end
        end
        sun=eng.render.add_light({type="dir",pocket=tower_pocket,dir={.14,-.56,-.34},color={.92,.94,1.03},shadow=true})
        lamplight=eng.render.add_light({type="point",pocket=tower_pocket,color={0,0,0},range=11})
        chandelier_light=eng.render.add_light({type="point",pocket=tower_pocket,color={0,0,0},range=37})
        room_lamps[1]=chandelier_light
        for i=1,2 do
            gallery_lamps[i]=eng.render.add_light({type="point",pocket=tower_pocket,color={0,0,0},range=23})
            room_lamps[i+1]=gallery_lamps[i]
        end
    end
    if flight then stairs(s,flight) else floor(s,index) end
    local height=flight and (T.base(flight.lower)+T.flight(flight.lower,flight.lane).dy*.5) or T.base(index)
    eng.render.set_light(sun,{color=flight and {1.5,1.38,1.27} or {1.94,1.88,1.80}})
    eng.render.set_light(lamplight,{pos=flight and {0,height+4,0} or {-3.42,height+1.47,-.73},
        color={3.6,2.53,1.56},range=flight and 25 or 16})
    local hall=not flight and tower.floor==T.hall
    local bedroom=not flight and index==T.bedroom
    local candle=bedroom and {-1.08,height+1.10,-T.inner(T.bedroom)+.25} or {0,height+8,0}
    eng.render.set_light(chandelier_light,{pos=candle,range=bedroom and 8 or 37,dir={0,0,0},
        color=hall and {23,18,13} or bedroom and {3.6,2.10,1.0} or {0,0,0}})
    for i,id in ipairs(gallery_lamps) do
        if flight then
            local f=T.flight(flight.lower,flight.lane)
            local p=i==1 and .23 or .75
            local x,z=T.point(f,p,-.62)
            eng.render.set_light(id,{pos={x,T.stair_height(flight.lower,f,p)+1.85,z},range=12,
                color={4.8,3.1,1.55},dir={0,0,0}})
        else
            eng.render.set_light(id,{pos={i==1 and -7 or 7,height+4.5,i==1 and -8 or 5},
                range=30,color=hall and {18,12,6.7} or {0,0,0},dir={0,0,0}})
        end
    end
    if not flight then
        for _,room in ipairs(Rooms.rooms(s,index)) do light_room(s,room,height) end
    end
    if lit then
        local y=T.base(lit)
        local pocket=A.pocket()
        if not smoke then
            smoke=eng.fx.spawn(eng,"smoke",-3.39,y+.63,-.74,pocket,
                {rate=0,speed=.48,life=.94,size_start=.096,size_end=.23})
            sparks=eng.fx.spawn(eng,"sparks",-3.20,y+.33,-.69,pocket,
                {rate=0,speed=.97,life=.57,size_start=.025,size_end=.007})
        end
        eng.particles.set_pos(smoke,-3.39,y+.63,-.74,pocket)
        eng.particles.set_pos(sparks,-3.20,y+.33,-.69,pocket)
        local fire=T.fire(s,lit)
        eng.particles.set_rate(smoke,fire.flue.open and (fire.draft and 6 or 2) or 19)
        eng.particles.set_rate(sparks,4)
    end
    key=wanted
    stream_join(s)
end

local function cargo_at(s,group)
    for leg,d in pairs(group) do
        local height=TowerHouse.cage_height(s,leg)
        local seen=math.abs(height-d.y)<2.4
        local cargo=s.tower.delivery
        eng.scene.set_pos(d.deck,d.x,seen and height+.19 or -446,d.z+.25)
        eng.scene.set_pos(d.load,d.x,seen and cargo and cargo.shelf==leg and height+.40 or -446,d.z+.25)
    end
end

function A.draw(s,seconds)
    if not T.inside(s) or s.life.dead then return end
    if s.world then OverlandArt.draw_outlook(s,A.pocket()) end
    cargo_at(s,cages)
    if joining and joining.ready then cargo_at(s,joining.cages) end
    if not s.tower.flight and s.tower.floor==#T.floors then
        for i,outlet in ipairs(T.flues) do
            if not chimney_smoke[i] then
                chimney_smoke[i]=eng.fx.spawn(eng,"smoke",outlet[2],T.base(#T.floors)+1.30+i*.16,
                    outlet[3],A.pocket(),{rate=0,speed=.9,life=3.2,size_start=.21,size_end=.72})
            end
            eng.particles.set_rate(chimney_smoke[i],15*TowerHouse.flue_rate(T.fire(s,outlet[1])))
        end
    end
    local i=T.visible_fire(s)
    if not i then return end
    local y=T.base(i)
    local frame=math.floor(seconds*9)%6+1
    local flicker=1+.085*math.sin(seconds*9.3)+.057*math.sin(seconds*14.8)
    local light={pos={-3.05,y+.83,-.73},color={7.2*flicker,3.9*flicker,1.5*flicker},range=13}
    eng.render.set_light(lamplight,light)
    local pocket=A.pocket()
    if joining and joining.ready and joining.index==i then
        eng.render.set_light(viewer.lamp,light)
        pocket=viewer.pocket
    end
    eng.render.draw_sprite(-3.19,y+.38,-.84,.62,.64,flames[frame],1,.74,.51,pocket,true)
    eng.render.draw_sprite(-3.18,y+.34,-.57,.43,.47,flames[(frame+2)%6+1],1,.62,.38,pocket,true)
end
