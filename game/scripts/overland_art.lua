-- SPDX-License-Identifier: MIT
OverlandArt={}
local A,L,T=OverlandArt,Overland,GreatTower
local pocket,cube,disc,atlas,masonry,sun,lantern,key,rival,loading,fir,yard
local wagon
local courier,dispatch_case
local plume
local woods={}
local meshes,pieces={},{}
local door_entities={}
local tiles={}
local hall
local tile_world,tile_x,tile_z,tile_day
local gate_preview={land={cx=0,cz=0},outside=true}
local tile_radius=5
local outer_span=8*(2*tile_radius+1)
local outlook_scale=1/12
local outlook_pivot=1.62*(1-outlook_scale)
local outlook_bank=outlook_pivot-(Parish.tower_height+Parish.relief)*outlook_scale
local soil={
    forest={.74,.78,.78,1},upland={.82,.86,.88,1},bog={.25,.32,.29,1},
    coast={.57,.57,.52,1},salt={.82,.77,.66,1},steppe={.60,.56,.43,1},
    delta={.34,.43,.36,1},terrace={.52,.49,.39,1},
}
local surface_names={forest="snow",upland="snow",bog="peat",coast="shingle",
    salt="crust",steppe="turf",delta="silt",terrace="terrace"}
local surfaces={}
local material={roughness=.93,cast_shadow=true}
local water={color={.24,.43,.49,1},roughness=.24,metallic=.39,cast_shadow=false}
local ice_floor={color={.66,.80,.85,1},roughness=.35,metallic=.22,cast_shadow=false}
local road={color={.48,.43,.35,1},roughness=.94,cast_shadow=false}
local satchel={color={.26,.15,.086,1},roughness=.91,cast_shadow=true}

function A.pocket()
    pocket=pocket or eng.scene.register_pocket("overland")
    return pocket
end

local function mesh(id)
    if not meshes[id] then meshes[id]=eng.asset.load_mesh("assets/meshes/"..id..".glb") end
    return meshes[id]
end

local function spawn(id,model,mat,x,y,z,sx,sy,sz,yaw)
    local entity=eng.scene.spawn(id)
    eng.scene.set_pocket(entity,A.pocket())
    eng.scene.set_mesh(entity,model,mat)
    eng.scene.set_pos(entity,x,y,z)
    if sx then eng.scene.set_scale(entity,sx,sy,sz) end
    if yaw then eng.scene.set_rot_deg(entity,0,yaw,0) end
    return entity
end

local function put(...)
    pieces[#pieces+1]=spawn(...)
end

local function roofs(w,site,emit)
    for _,plot in ipairs(L.plots(w,site)) do emit(plot) end
end

function A.outlook(s,emit)
    local w=s.world
    local site=L.site(w,"parish")
    local snow={tex=atlas or eng.asset.load_texture("assets/textures/tower-atlas.png",true),roughness=.92,cast_shadow=false}
    local roofs={tex=snow.tex,color={.69,.72,.74,1},roughness=.93,cast_shadow=false}
    local packed_snow={color={.57,.60,.62,1},roughness=.98,cast_shadow=false}
    emit("basin_horizon",mesh("winter-overlook"),snow,0,outlook_pivot,0,1,1,w.distance.sight/3000)
    -- Roofs below one raster pixel still belong to a visible cluster of yards.
    yard=yard or eng.asset.box(1,1,1)
    for i=1,math.min(site.households,36) do
        local p=L.plot(w,site,i)
        local size=p.scale*outlook_scale
        local x,z=p.x*outlook_scale,p.z*outlook_scale
        emit("snow_in_the_valley_yard",yard,packed_snow,x,outlook_bank,z,13*size,.055,11*size,p.angle)
        emit("roof_in_the_valley",mesh("village-house"),roofs,x,outlook_bank+.0275,z,size,size,size,p.angle)
    end
end

function A.draw_outlook(s,view_pocket)
    if not s.world.landscape or s.tower.flight or s.tower.floor<T.foot then return end
    plume=plume or eng.asset.load_texture("assets/textures/parish-chimney-plume.png",true)
    local plots=L.plots(s.world,L.site(s.world,"parish"))
    for i=3,21,9 do
        local p=plots[i]
        local width=3.5+p.scale*.6
        eng.render.draw_sprite(p.x*outlook_scale+width*.28,outlook_bank+.36,p.z*outlook_scale,
            width,2.30,plume,1,1,1,view_pocket)
    end
end

local poi_assets={custodian="glassmaker",priority_board="guild-notice",specimen="specimen-shrine",
    scriptorium="copying-house",field_chapel="village-chapel",bridge="footbridge",moon_staff="lunar-staff"}

local function frontier_survey(s,x,z,ox,oz)
    local w=s.world
    local stone={color={.68,.73,.73,1},tex=masonry,roughness=.96,cast_shadow=true}
    local brass={color={.72,.48,.23,1},roughness=.54,metallic=.34,cast_shadow=true}
    for _,route in ipairs(Trail.frontiers(w)) do
        local sx,sz=unpack(route.station)
        if (sx-x)^2+(sz-z)^2<85^2 then
            local y=L.ground(w,sx,sz)
            put("survey_cairn",disc,stone,sx-ox,y+.31,sz-oz,.43,.62,.43)
            put("sun_staff",cube,brass,sx-ox,y+1.31,sz-oz,.064,1.44,.066)
            put("sun_staff_gauge",cube,stone,sx-ox,y+.67,sz-oz,.68,.11,.68)
        end
        local gx,gz=unpack(route.gate)
        if (gx-x)^2+(gz-z)^2<85^2 then
            local heading=math.deg(math.atan2(route.dx,route.dz))
            local y=L.ground(w,gx,gz)
            for _,side in ipairs({-1,1}) do
                local ax,az=gx-side*route.dz*1.62,gz+side*route.dx*1.62
                local ground=math.min(y,L.ground(w,ax,az))
                put("frontier_gate_pier",cube,stone,ax-ox,(y+3.15+ground)/2,az-oz,.68,y+3.15-ground,.66,heading)
                put("frontier_gate_cap",cube,brass,ax-ox,y+3.14,az-oz,.82,.14,.78,heading)
            end
            put("frontier_gate_architrave",cube,stone,gx-ox,y+3.42,gz-oz,3.95,.58,.62,heading)
            local rx,rz=unpack(route.record)
            local ry=L.ground(w,rx,rz)
            put("frontier_record_stone",cube,stone,rx-ox,ry+.72,rz-oz,1.05,1.44,.42,heading)
            put("frontier_record_rim",cube,brass,rx-ox,ry+1.33,rz-oz,1.11,.090,.47,heading)
        end
    end
end

local layer_colours={river={.36,.29,.19,1},ash={.28,.28,.26,1},tide={.70,.62,.49,1},canal={.52,.34,.25,1}}
local function exposed_bank(s,x,z,ox,oz)
    local w=s.world
    local cut=HistoryRecords.outcrop(w)
    if not cut or (cut.x-x)^2+(cut.z-z)^2>=72^2 then return end
    local px,pz=cut.x-ox,cut.z-oz
    local base=L.ground(w,cut.x,cut.z)+.29
    local thickness=cut.mm/1000
    local reading=s.civil and s.civil.outcrop
    local zero=base+(reading and 0 or .16)
    local floor={color={.72,.63,.49,1},tex=masonry,roughness=.93,cast_shadow=true}
    local deposit={color=layer_colours[cut.kind],tex=masonry,roughness=.95,cast_shadow=true}
    local cap={color={.82,.85,.88,1},tex=masonry,roughness=.97,cast_shadow=true}
    local wood={color={.46,.36,.21,1},roughness=.89,cast_shadow=true}
    local brass={color={.80,.63,.33,1},roughness=.61,metallic=.40,cast_shadow=true}
    put("exposed_stone_floor",cube,floor,px,base-.145,pz,1.65,.29,.47)
    put("deposit",cube,deposit,px,base+thickness/2,pz,1.65,thickness,.43)
    put("soil_cap",cube,cap,px,base+thickness+.065,pz,1.65,.13,.44)
    put("staff_foot",cube,wood,px+.59,base-.18,pz+.31,.23,.22,.23)
    put("survey_rule",cube,wood,px+.59,zero+.235,pz+.26,.075,.60,.041)
    for i=0,5 do
        put("depth_mark",cube,brass,px+.60,zero+i*.1,pz+.284,i%2==0 and .06 or .038,.012,.009)
    end
    local mark=reading and reading.mm or 0
    put("staff_slider",cube,brass,px+.53,zero+mark/1000,pz+.299,.16,.028,.037)
end

local function sites(s,x,z)
    local w=s.world
    local ox,oz=s.land.cx*L.chunk,s.land.cz*L.chunk
    for _,site in ipairs(L.near_sites(w,x,z)) do
        if math.abs(site.x-x)<(site.wards and 225 or 150) and math.abs(site.z-z)<site.households*1.5+150 then
            local model=mesh("village-house")
            roofs(w,site,function(p)
                if math.abs(p.x-x)<65 and math.abs(p.z-z)<65 then
                    put(p.id,model,material,p.x-ox,L.ground(w,p.x,p.z),p.z-oz,p.scale,p.scale,p.scale,p.angle)
                end
            end)
        end
    end
    for _,building in ipairs(L.near_buildings(w,x,z)) do
        if (building.x-x)^2+(building.z-z)^2<92^2 then hall(s,building) end
    end
    frontier_survey(s,x,z,ox,oz)
    exposed_bank(s,x,z,ox,oz)
    local parcel=s.land_parcel
    if parcel and math.abs(parcel.x-x)<80 and math.abs(parcel.z-z)<80 then
        put("marked_parcel",mesh("parish-billet"),material,parcel.x-ox,L.ground(w,parcel.x,parcel.z)+.13,parcel.z-oz)
    end
    for id,shape in pairs(poi_assets) do
        local p=L.poi(s,id)
        if math.abs(p.x-s.x)<80 and math.abs(p.z-s.z)<80 then
            put(id,mesh(shape),material,p.x,p.y,p.z)
        end
    end
end

local function tower(ox,oz)
    local colour={color={.69,.69,.66,1},tex=eng.asset.load_texture("assets/textures/tower-masonry.png",true),
        roughness=.93,cast_shadow=true}
    local start=0
    while start<16 do
        local i=T.foot+start
        local level=T.floors[i]
        if not level then break end
        local next_floor=T.floors[i+1]
        local height=next_floor and next_floor[2]-level[2] or 1.18
        local y=T.base(i)
        if i==T.foot then
            local r=level[3]-.15
            local function span(x,z,xx,zz,header)
                local h=header and height-T.gate.height or height
                local dx,dz=xx-x,zz-z
                put("round_tower_wall",cube,colour,(x+xx)/2-ox,y+height-h/2,(z+zz)/2-oz,
                    .44,h,math.sqrt(dx*dx+dz*dz)+.04,math.deg(math.atan2(dx,dz)))
            end
            for j=0,47 do
                local a,b=(j-.5)*math.pi/24,(j+.5)*math.pi/24
                local x,z,xx,zz=r*math.sin(a),-r*math.cos(a),r*math.sin(b),-r*math.cos(b)
                if not T.gate_wall(x,z,xx,zz,span) then span(x,z,xx,zz) end
            end
        else
            put("round_tower_storey",disc,colour,-ox,y+height/2,-oz,level[3],height,level[3])
        end
        start=start+1
    end
end

local function outer_ground(w,x,z)
    return L.ground(w,x,z)-1.5
end

local function millrace(s,x,z,ox,oz)
    local w=s.world
    if not Millrace.enabled(w) then return end
    local upstream,meadow=Millrace.read(s)
    local wood={color={.35,.23,.14,1},roughness=.91,cast_shadow=true}
    local brass={color={.61,.43,.17,1},roughness=.63,metallic=.31,cast_shadow=true}
    for i,mark in ipairs(Millrace.points(w)) do
        local wx,wz=mark[2],mark[3]
        if (x-wx)^2+(z-wz)^2<78^2 then
            local y=L.ground(w,wx,wz)
            local px,pz=wx-ox,wz-oz
            put(mark[1],cube,i==1 and brass or wood,px,y+.61,pz,.15,1.22,.15)
            for j=1,4 do put("water_gauge_rule",cube,brass,px,y+.18+.17*j,pz,.26,.026,.17) end
            if i==2 then
                for _,side in ipairs({-1,1}) do
                    put("mill_box_bank",cube,wood,px+side*1.57,y+.35,pz,.13,.70,3.24)
                    put("mill_box_end",cube,wood,px,y+.35,pz+side*1.57,3,.70,.13)
                end
                if upstream>0 then put("mill_box_water",cube,water,px,y+upstream/9000,pz,3,.012,3) end
            elseif i==3 and meadow>0 then
                local span=math.sqrt(meadow/150)
                put("meadow_water",cube,water,px,y+.074,pz,span,.11,span)
            end
        end
    end
end

local function finish_ground(s,cellx,cellz)
    local w=s.world
    local ox,oz=s.land.cx*L.chunk,s.land.cz*L.chunk
    local x,z=L.position(s)
    local biome=L.biome(w,x,z)
    local base=soil[biome]
    -- Low detail ground extends past the occupied cells. The eight-metre
    -- surface inside the ring is the authoritative walking surface.
    local distant={color={base[1]*.89,base[2]*.92,base[3]*.93,1},roughness=.98,cast_shadow=false}
    local centre_x,centre_z=cellx*8+4,cellz*8+4
    for a=-1,1 do for b=-1,1 do
        if a~=0 or b~=0 then
            local wx,wz=centre_x+a*outer_span,centre_z+b*outer_span
            put("distant_ground",cube,distant,wx-ox,outer_ground(w,wx,wz)-4,wz-oz,outer_span,8,outer_span)
        end
    end end
    if math.abs(x)<170 and math.abs(z)<170 then tower(ox,oz) end
    sites(s,x,z)
    millrace(s,x,z,ox,oz)
    local fx,fz=Ford.site(w)
    if math.abs(fx-x)<80 and math.abs(fz-z)<80 then
        local wood={color={.29,.16,.09,1},roughness=.88,cast_shadow=true}
        for _,bank in ipairs(Ford.banks(w)) do
            local y=L.ground(w,bank[1],bank[2])
            put("ford_gauge_post",cube,wood,bank[1]-ox,y+.58,bank[2]-oz,.16,1.16,.16)
            put("ford_gauge_board",cube,wood,bank[1]-ox,y+.99,bank[2]-oz,.55,.23,.08)
        end
        local ice=Ford.ice(s)
        if ice and ice.solid>0 then
            local seam={color={.38,.57,.64,1},roughness=.47,cast_shadow=false}
            for i=-1,1 do
                local px=fx+i*6
                local y=L.ground(w,px,fz)+.015
                put("ford_ice",cube,ice_floor,px-ox,y,fz-oz,6.03,.11,3.6)
                local pitch=L.hash(w.seed,763,i,0)%57-28
                put("ice_seam",cube,seam,px-ox+.8,y+.057,fz-oz,.043,.008,2.65,pitch)
            end
        end
    end
    if biome=="forest" or biome=="upland" then
        for u=math.floor(x/27)-3,math.floor(x/27)+3 do
            for v=math.floor(z/27)-3,math.floor(z/27)+3 do
                local seed=L.hash(w.seed,759,u,v)
                local wx,wz=u*27+seed%21,v*27+math.floor(seed/21)%22
                if seed%3~=0 and not L.on_road(w,wx,wz) and not L.wet(s,wx,wz)
                    and wx*wx+wz*wz>45^2 then
                    local height=3+seed%22*.29
                    local a=math.floor((wx-centre_x)/outer_span+.5)
                    local b=math.floor((wz-centre_z)/outer_span+.5)
                    local base=a==0 and b==0 and L.ground(w,wx,wz)
                        or outer_ground(w,centre_x+a*outer_span,centre_z+b*outer_span)
                    -- Sink the billboard's transparent bottom margin into the ground.
                    woods[#woods+1]={wx-ox,base-.035*height,wz-oz,height*.60,height}
                end
            end
        end
    end
end

local function clear_tiles()
    for _,tile in pairs(tiles) do eng.scene.despawn(tile.id) end
    tiles={}
    tile_world=nil
end

local function begin_ground(s,cx,cz,day)
    local cells,keep={},{}
    local ox,oz=s.land.cx*L.chunk,s.land.cz*L.chunk
    if tile_world~=s.world or tile_day~=day then clear_tiles() end
    for r=0,tile_radius do
        for x=-r,r do for z=-r,r do
            if math.max(math.abs(x),math.abs(z))==r then
                local ix,iz=cx+x,cz+z
                local id=ix.."/"..iz
                keep[id]=true
                local old=tiles[id]
                if not old then cells[#cells+1]={ix,iz,id}
                elseif tile_x~=ox or tile_z~=oz then
                    eng.scene.set_pos(old.id,old.x-ox,old.y,old.z-oz)
                end
            end
        end end
    end
    for id,old in pairs(tiles) do
        if not keep[id] then eng.scene.despawn(old.id);tiles[id]=nil end
    end
    tile_world,tile_x,tile_z,tile_day=s.world,ox,oz,day
    return {cells=cells,cursor=1,cx=cx,cz=cz}
end

local function stream_ground(s)
    local batch=loading
    local ox,oz=s.land.cx*L.chunk,s.land.cz*L.chunk
    local w=s.world
    if batch.cursor>#batch.cells then
        finish_ground(s,batch.cx,batch.cz)
        loading=nil
        return
    end
    local last=math.min(#batch.cells,batch.cursor+23)
    for i=batch.cursor,last do
        local cell=batch.cells[i]
        local wx,wz=8*cell[1]+4,8*cell[2]+4
        local h=L.building_ground(w,wx,wz)
        local biome=L.biome(w,wx,wz)
        local c=soil[biome]
        local hue=.95+(L.hash(w.seed,734,cell[1],cell[2])%13)*.005
        local mat={color={c[1]*hue,c[2]*hue,c[3]*hue,1},roughness=.98,cast_shadow=false}
        if L.wet(s,wx,wz) then mat=water
        elseif L.on_road(w,wx,wz) then mat=road
        else
            local surface=surface_names[biome]
            surfaces[surface]=surfaces[surface] or eng.asset.load_texture("assets/textures/silverplate-"..surface..".png",true)
            mat.tex=surfaces[surface]
        end
        local id=spawn("ground_cell",cube,mat,wx-ox,h-2,wz-oz,8.011,4,8.011)
        tiles[cell[3]]={id=id,x=wx,y=h-2,z=wz}
    end
    batch.cursor=last+1
end

local function clear()
    for _,id in ipairs(pieces) do eng.scene.despawn(id) end
    pieces={}
    door_entities={}
    woods={}
    key,loading=nil,nil
end

function A.draw(s)
    if not L.active(s) or (s.land.room and not s.land.physical) or #woods==0 then return end
    fir=fir or eng.asset.load_texture("assets/textures/snow-fir.png",true)
    for _,tree in ipairs(woods) do
        eng.render.draw_sprite(tree[1],tree[2],tree[3],tree[4],tree[5],fir,1,1,1,A.pocket())
    end
end

local function door_art(s,door)
    local fraction=L.door_position(s,door.building)
    if door.fraction==fraction then return end
    local angle=fraction*math.pi/2
    local half=L.hall.door_width/2
    local x,z=L.building_point(door.building,half*(1-math.cos(angle)),L.hall.half_depth-half*math.sin(angle))
    eng.scene.set_pos(door.entity,x-door.ox,door.y,z-door.oz)
    eng.scene.set_rot_deg(door.entity,0,door.yaw-math.deg(angle),0)
    door.fraction=fraction
end

hall=function(s,building)
    if building and door_entities[building.id] then return end
    local site=building or L.room_centre(s)
    local ox,oz=s.land.cx*L.chunk,s.land.cz*L.chunk
    local y=building and L.sill_height(s.world,building) or L.ground(s.world,site.x,site.z)
    local yaw=building and math.deg(math.atan2(building.nx,building.nz)) or 0
    local kind=building and building.ward or not building and s.land.ward
    local width,depth=L.hall.half_width,L.hall.half_depth
    local function within(name,model,mat,x,height,z,sx,sy,sz,angle)
        local wx,wz=site.x+x,site.z+z
        if building then wx,wz=L.building_point(building,x,z) end
        local entity=spawn(name,model,mat,wx-ox,y+height,wz-oz,sx,sy,sz,yaw+(angle or 0))
        pieces[#pieces+1]=entity
        return entity
    end
    local wood={color={.29,.18,.11,1},roughness=.82,cast_shadow=true}
    local wall={color={.78,.73,.64,1},tex=masonry,roughness=.95,cast_shadow=true}
    local tile={color={.45,.35,.24,1},roughness=.92}
    within("hall_floor",cube,tile,0,-.1,0,width*2+.2,.2,depth*2+.2)
    within("hall_ceiling",cube,wood,0,3.9,0,width*2+.2,.18,depth*2+.2)
    for _,direction in ipairs({-1,1}) do
        within("hall_long_wall",cube,wall,(width+.06)*direction,1.9,0,.14,3.8,depth*2)
        if direction==-1 or not building then
            within("hall_end_wall",cube,wall,0,1.9,depth*direction,width*2+.2,3.8,.14)
        end
    end
    for i=-2,2 do within("hall_beam",cube,wood,0,3.75,i*2,width*2+.2,.22,.19) end
    within("counter",cube,wood,0,.87,-3.55,3.25,.34,.65)
    for _,dx in ipairs({-1.22,1.22}) do
        within("counter_leg",cube,wood,dx,.36,-3.55,.17,.72,.48)
    end
    within("roll_of_obligations",mesh("loaned-register"),material,-.34,1.04,-3.55)
    if building and Traditions.enabled(s.world) then
        local source=building.site
        if source=="parish" and not kind then
            within("household_book",mesh("loaned-register"),material,.72,1.04,-3.55,.78,.78,.78,18)
        elseif kind=="chapel" and (source=="port" or source=="province") then
            within("chapel_register",mesh("loaned-register"),material,.72,1.04,-3.55,1.08,1.08,1.08,-12)
        end
    end
    if building then
        local leaf,height=L.hall.door_width,L.hall.door_height
        local jamb=(width*2+.2-leaf)/2
        for _,direction in ipairs({-1,1}) do
            within("hall_front",cube,wall,direction*(leaf+jamb)/2,1.9,depth,jamb,3.8,.14)
            local roof=within("hall_roof",cube,wood,direction*2.18,4.58,0,4.85,.20,11)
            eng.scene.set_rot_deg(roof,0,yaw,-direction*21)
        end
        within("hall_door_head",cube,wall,0,(3.8+height)/2,depth,leaf,3.8-height,.14)
        within("hall_step",cube,wall,0,-.09,depth+.265,2.56,.18,.6)
        if kind then within("ward_board",mesh("guild-notice"),material,-2.65,0,depth+1.15) end
        local entity=within("hall_door",cube,wood,0,height/2,depth,leaf-.035,height-.035,.10)
        local door={building=building,entity=entity,y=y+height/2,yaw=yaw,ox=ox,oz=oz}
        door_entities[building.id]=door
        door_art(s,door)
    else
        within("door_leaf",cube,wood,0,1.1,4.91,1.5,2.2,.12)
    end
    within("lantern_stem",cube,wood,-.8,2.67,-.76,.07,1.05,.07)
    within("lantern_flame",cube,{color={1,.82,.45,1},emissive={2.2,1.0,.22},cast_shadow=false},
        -.8,2.12,-.76,.08,.20,.08)
    if not building or (site.x-ox-s.x)^2+(site.z-oz-s.z)^2<17^2 then
        local ax,az=site.x-.8,site.z-.76
        if building then ax,az=L.building_point(building,-.8,-.76) end
        eng.render.set_light(lantern,{pos={ax-ox,y+2.12,az-oz},color={11.5,8.2,5.3},range=11})
    end
    if kind=="granary" or kind=="quay" then
        for i=1,4 do
            local offset=(i-2.5)*1.22
            within("store_barrel",disc,wood,-3.25,.49,offset,.35,.98,.35)
            within("barrel_hoop",disc,material,-3.25,.66,offset,.36,.08,.36)
            within("accounted_sack",cube,tile,3.25,.35,offset,.67,.69,.84)
        end
    elseif kind=="chapel" then
        within("shrine",mesh("specimen-shrine"),material,0,0,-1.9)
    elseif kind then
        for i=1,4 do
            within("bench",cube,wood,i%2==0 and 2.9 or -2.9,.52,i>2 and 1.5 or -.2,.62,.19,1.3)
        end
    elseif site.id=="parish" then
        local cloth={color={.78,.70,.60,1},tex=atlas,roughness=.91,cast_shadow=true}
        within("ferrier_at_the_counter",mesh("rival-scholar"),cloth,1.6,0,-4.15,1,1,1,180)
    end
    if kind then
        local cloth={color={.73,.61,.49,1},tex=atlas,roughness=.87,cast_shadow=true}
        local height=FieldMagic.person(s,site.id).health==0 and .37 or 1
        within("ward_clerk",mesh("rival-scholar"),cloth,1.6,0,-4.1,1,height,1,180)
    end
end

local function travellers(s)
    local x,z=Civilization.rival_pose(s)
    if x and (x-s.x)^2+(z-s.z)^2<60^2 then
        if not rival then
            rival=eng.scene.spawn("the_travelling_copyist")
            eng.scene.set_pocket(rival,A.pocket())
            eng.scene.set_mesh(rival,mesh("rival-scholar"),material)
        end
        eng.scene.set_pos(rival,x,Practice.floor_height(s,x,z),z)
        eng.scene.set_rot_deg(rival,0,s.civil.rival.stage=="journey" and 90 or -90,0)
    elseif rival then
        eng.scene.despawn(rival)
        rival=nil
    end
end

local function clear_wagon()
    if not wagon then return end
    for _,part in ipairs(wagon) do eng.scene.despawn(part.entity) end
    wagon=nil
end

local function draw_wagon(s)
    local x,z,yaw=Civilization.wagon_pose(s)
    if not x or (x-s.land.cx*L.chunk-s.x)^2+(z-s.land.cz*L.chunk-s.z)^2>=72^2 then
        clear_wagon();return
    end
    if not wagon then
        wagon={}
        local timber={color={.37,.24,.15,1},roughness=.91,cast_shadow=true}
        local iron={color={.25,.27,.25,1},roughness=.69,cast_shadow=true}
        local sack={color={.75,.61,.43,1},roughness=.99,cast_shadow=true}
        local horse={color={.38,.23,.15,1},roughness=.86,cast_shadow=true}
        local function piece(id,model,mat,px,py,pz,sx,sy,sz,roll)
            local entity=spawn(id,model,mat,0,-1200,0,sx,sy,sz)
            wagon[#wagon+1]={entity=entity,x=px,y=py,z=pz,roll=roll or 0}
        end
        piece("grain_cart_bed",cube,timber,0,.89,0,1.63,.21,2.14)
        piece("grain_cart_axle",cube,iron,0,.57,0,2.05,.11,.12)
        for _,side in ipairs({-1,1}) do
            piece("grain_cart_wheel",disc,timber,side*.98,.58,0,.58,.12,.58,90)
            piece("grain_cart_hub",disc,iron,side*1.06,.58,0,.16,.10,.16,90)
            piece("grain_cart_rail",cube,timber,side*.74,1.11,0,.11,.37,2.16)
            piece("grain_cart_shaft",cube,timber,side*.49,.84,1.55,.105,.10,1.92)
            for _,row in ipairs({-.64,0,.64}) do
                piece("grain_sack",cube,sack,side*.34,1.12,row,.56,.35,.53)
            end
            for _,row in ipairs({1.72,2.64}) do
                piece("draught_horse_leg",cube,horse,side*.23,.51,row,.17,1.02,.19)
            end
        end
        piece("draught_horse_body",cube,horse,0,1.15,2.15,.61,.60,1.47)
        piece("draught_horse_neck",cube,horse,0,1.38,2.76,.31,.69,.46)
        piece("draught_horse_head",cube,horse,0,1.66,3.03,.32,.29,.52)
        piece("draught_horse_tack",cube,iron,0,1.24,2.72,.36,.10,.49)
        piece("grain_carrier",mesh("rival-scholar"),material,-1.18,0,1.10,.89,.89,.89)
    end
    local angle=math.rad(yaw)
    local cs,sn=math.cos(angle),math.sin(angle)
    local ox,oz=s.land.cx*L.chunk,s.land.cz*L.chunk
    local ground=L.building_ground(s.world,x,z)
    for _,part in ipairs(wagon) do
        local px,pz=x+cs*part.x+sn*part.z,z-sn*part.x+cs*part.z
        eng.scene.set_pos(part.entity,px-ox,ground+part.y,pz-oz)
        eng.scene.set_rot_deg(part.entity,0,yaw,part.roll)
    end
end

local function clear_courier()
    if not courier then return end
    eng.scene.despawn(courier)
    eng.scene.despawn(dispatch_case)
    courier,dispatch_case=nil,nil
end

local function draw_courier(s)
    local x,z,yaw=Civilization.courier_pose(s)
    if not x then clear_courier();return end
    local ox,oz=s.land.cx*L.chunk,s.land.cz*L.chunk
    local lx,lz=x-ox,z-oz
    if (lx-s.x)^2+(lz-s.z)^2>=70^2 then clear_courier();return end
    local y=L.building_ground(s.world,x,z)
    if not courier then
        courier=spawn("court_courier",mesh("vigil-scholar"),material,lx,y,lz,.93,.93,.93)
        dispatch_case=spawn("leather_dispatch_case",cube,satchel,lx,y+1,lz,.26,.34,.16)
    end
    local angle=math.rad(yaw)
    local step=math.abs(math.sin(s.life.seconds*4.4))*.026
    eng.scene.set_pos(courier,lx,y+step,lz)
    eng.scene.set_rot_deg(courier,0,yaw,0)
    eng.scene.set_pos(dispatch_case,lx+.25*math.cos(angle),y+.91+step,lz-.25*math.sin(angle))
    eng.scene.set_rot_deg(dispatch_case,0,yaw,-12)
end

function A.sync(s)
    if T.inside(s) and L.gate_near(s,14) then
        gate_preview.id,gate_preview.x,gate_preview.z=s.id,s.x,s.z
        gate_preview.world,gate_preview.life,gate_preview.tower=s.world,s.life,s.tower
        gate_preview.field,gate_preview.packs,gate_preview.civil=s.field,s.packs,s.civil
        gate_preview.land_parcel=s.land_parcel
        s=gate_preview
    end
    if not L.active(s) or s.life.dead then
        if key then clear();clear_tiles() end
        if rival then eng.scene.despawn(rival);rival=nil end
        clear_wagon()
        clear_courier()
        return
    end
    local x,z=L.position(s)
    local cx,cz=math.floor(x/8),math.floor(z/8)
    local day=x*x+z*z>14900^2 and L.water_day(s) or nil
    local separate_room=s.land.room and not s.land.physical
    local place=separate_room and (s.land.ward or s.land.room) or (cx.."/"..cz)
    local wanted=s.id.."/"..place.."/"..s.land.cx.."/"..s.land.cz.."/"..tostring(s.land_parcel).."/"..tostring(day)
    local strata=s.civil and s.civil.outcrop
    if strata then wanted=wanted.."/"..(strata.mm or "staff") end
    local parish=L.site(s.world,"parish")
    if Millrace.enabled(s.world) and math.abs(x-parish.x)<350 and math.abs(z-parish.z)<130 then
        local _,kg=Millrace.read(s)
        wanted=wanted.."/"..math.floor(kg/100)
    end
    local clerk=Civilization.clerk(s)
    if clerk then wanted=wanted.."/"..tostring(FieldMagic.person(s,clerk.id).health==0) end
    local ice=Ford.ice(s)
    if ice and ice.solid>0 then wanted=wanted.."/ice/"..ice.start end
    if not cube then
        cube=eng.asset.box(1,1,1)
        disc=eng.asset.cylinder(1,1,1,48)
        atlas=eng.asset.load_texture("assets/textures/tower-atlas.png",true)
        masonry=eng.asset.load_texture("assets/textures/tower-masonry.png",true)
        material.tex=atlas
        sun=eng.render.add_light({type="dir",pocket=A.pocket(),dir={.38,-.61,.29},color={1.18,1.15,1.11},shadow=true})
        lantern=eng.render.add_light({type="point",pocket=A.pocket(),color={0,0,0},range=11})
    end
    travellers(s)
    draw_wagon(s)
    draw_courier(s)
    if key==wanted then
        if loading then stream_ground(s) end
        for _,door in pairs(door_entities) do door_art(s,door) end
        return
    end
    clear()
    if separate_room then clear_tiles();hall(s)
    else
        eng.render.set_light(lantern,{color={0,0,0}})
        -- Show a resumed room immediately. Give the surrounding terrain its own frame budget.
        if s.land.physical then hall(s,L.indoor_building(s)) end
        loading=begin_ground(s,cx,cz,day)
    end
    eng.render.set_light(sun,{color={1.18,1.15,1.11}})
    key=wanted
end
