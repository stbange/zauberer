-- SPDX-License-Identifier: MIT
-- Chunk coordinates are stable integers. Metres near the active origin are small.
Overland={chunk=128,district=4096,region=65536}
local L=Overland
local prime=2147483647
local gate_z=21.5
L.hall={half_width=4.2,half_depth=5,door_width=1.8,door_height=2.35}
local cardinal={{0,-1},{1,0},{0,1},{-1,0}}

local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function lerp(a,b,u) return a+(b-a)*u end
local function ease(u) return u*u*(3-2*u) end

function L.hash(seed,stream,x,z)
    local a=((seed+stream*65537)%prime+(x%prime)*48271)%prime
    a=(a*69621+(z%prime)*104729)%prime
    return (a*48271+1)%prime
end

local function noise(seed,stream,x,z,side)
    local a,b=math.floor(x/side),math.floor(z/side)
    local u,v=ease(x/side-a),ease(z/side-b)
    local north=lerp(L.hash(seed,stream,a,b),L.hash(seed,stream,a+1,b),u)
    local south=lerp(L.hash(seed,stream,a,b+1),L.hash(seed,stream,a+1,b+1),u)
    return lerp(north,south,v)/prime
end

local region_world,regions,region_count=nil,{},0
function L.region_at(w,rx,rz)
    local key=rx.."/"..rz
    if region_world==w and regions[key] then return regions[key] end
    if region_world~=w or region_count==256 then region_world,regions,region_count=w,{},0 end
    local rank=L.hash(w.seed,711,rx,rz)%4096
    local outlet,low
    for _,d in ipairs(cardinal) do
        local x,z=rx+d[1],rz+d[2]
        local value=L.hash(w.seed,711,x,z)%4096
        if value<rank and (not low or value<low) then
            outlet={x=x,z=z,rank=value}
            low=value
        end
    end
    local influence={}
    for i=1,3 do influence[i]=(L.hash(w.seed,718+i,rx,rz)%2001-1000)/1000 end
    local region={x=rx,z=rz,rank=rank,outlet=outlet,influence=influence}
    regions[key]=region
    region_count=region_count+1
    return region
end

function L.sky(w,x,z)
    local lat=clamp(w.orbit.latitude-z/111120,-72,72)
    return lat,(x/1666000)%24
end

function L.sky_world(s,x,z)
    local w=s.world
    if not L.active(s) then return w end
    if not x then x,z=L.position(s) end
    local latitude,hours=L.sky(w,x,z)
    return {orbit={latitude=latitude,epoch=w.orbit.epoch,moon_day=w.orbit.moon_day,offset_hours=hours},
        elevation=(w.elevation or 0)+L.ground(w,x,z)+Parish.tower_height}
end

function L.biome(w,x,z)
    local depth=math.sqrt(x*x+z*z)
    if depth<5100 then return w.landscape.home.biome end
    local lat=L.sky(w,x,z)
    local damp=noise(w.seed,729,x,z,6400)
    local bedrock=noise(w.seed,730,x,z,8300)
    if math.abs(lat)>66 or (damp>.57 and bedrock>.62) then return "upland" end
    if bedrock<.32 then return "coast" end
    if damp<.24 then return math.abs(lat)<48 and "salt" or "steppe" end
    if damp>.72 then return math.abs(lat)<32 and "delta" or "bog" end
    return math.abs(lat)<38 and "terrace" or "forest"
end

function L.river_x(w,z)
    return w.landscape.home.river+85*math.sin(z/710)
end

local function surface(w,x,z)
    local dist=math.sqrt(x*x+z*z)
    local blend=ease(clamp((dist-3400)/2000,0,1))
    local xpart=x-L.river_x(w,z)
    local valley=-math.min(26,dist*.009)+math.min(14,(xpart*.020)^2)
    local total=valley
    if blend>0 then
        local big=noise(w.seed,731,x,z,1024)*55-27
        local detail=noise(w.seed,732,x,z,176)*10
        total=lerp(valley,big+detail,blend)
    end
    local scar=w.landscape.scar
    if scar and math.abs(z-scar.centre_z)<950 then
        local fade=1-math.abs(z-scar.centre_z)/950
        local shift=math.abs(x-scar.centre_x)
        if scar.kind=="river" or scar.kind=="canal" then
            total=total-math.max(0,1-shift/18)*fade*3
        elseif scar.kind=="ash" then
            total=total+math.max(0,1-shift/75)*fade*.6
        end
    end
    return total
end

local carve_channel

local function ground(w,x,z,channels)
    -- Rendered slabs and footsteps agree at the same canonical 8 m cells.
    local step=8
    local cx,cz=math.floor(x/step)*step+step/2,math.floor(z/step)*step+step/2
    local height=surface(w,cx,cz)-w.landscape.datum
    -- A level apron reaches through the great gate, then meets the valley grade.
    local slope=ease(clamp((math.sqrt(cx*cx+cz*cz)-26)/24,0,1))
    local channel=channels and w.landscape.version>=3 and carve_channel(w,cx,cz) or 0
    return math.floor((height*slope-channel)*5+.5)/5-Parish.tower_height
end

function L.ground(w,x,z) return ground(w,x,z,true) end

local function segment(x,z,a,b)
    local dx,dz=b[1]-a[1],b[2]-a[2]
    local phase=clamp(((x-a[1])*dx+(z-a[2])*dz)/(dx*dx+dz*dz),0,1)
    local px,pz=a[1]+phase*dx,a[2]+phase*dz
    return (x-px)^2+(z-pz)^2,px,pz
end

local roads
local road_pairs={{"parish","market"},{"parish","capital"},{"market","port"},
    {"port","province"},{"capital","port"},{"market","province"}}

local function network(w)
    if roads and roads.world==w and roads.sites==w.sites then return roads end
    local nodes,paths,distances,legs={"gate"},{},{},{}
    for _,site in ipairs(w.landscape.places) do nodes[#nodes+1]=site.id end
    for _,id in ipairs(nodes) do distances[id]={[id]=0} end
    local function link(a,b,waypoints)
        local metres=0
        for i=1,#waypoints-1 do
            local p,q=waypoints[i],waypoints[i+1]
            metres=metres+math.sqrt((p[1]-q[1])^2+(p[2]-q[2])^2)
        end
        distances[a][b],distances[b][a]=metres,metres
        paths[#paths+1]=waypoints
        legs[#legs+1]={a=a,b=b,points=waypoints,length=metres}
    end
    link("gate","parish",w.landscape.road)
    if w.sites then
        for _,route in ipairs(Trail.frontiers(w)) do paths[#paths+1]=route.points end
    end
    for i,pair in ipairs(road_pairs) do
        local a,b=L.site(w,pair[1]),L.site(w,pair[2])
        local dx,dz=b.x-a.x,b.z-a.z
        local lean=(L.hash(w.seed,754,i,0)%181-90)/1000
        link(a.id,b.id,{{a.x,a.z},{a.x+.38*dx+dz*lean,a.z+.38*dz-dx*lean},
            {a.x+.71*dx-dz*lean*.6,a.z+.71*dz+dx*lean*.6},{b.x,b.z}})
    end
    for _,site in ipairs(w.landscape.places) do
        local approach=site.z+L.hall.half_depth+2
        paths[#paths+1]={{site.x,site.z},{site.x,approach},{site.x+10,approach},{site.x+10,site.z}}
        for _,ward in ipairs(site.wards or {}) do
            paths[#paths+1]={{site.x,site.z},{ward.x+ward.dx*2,ward.z+ward.dz*2}}
        end
    end
    for _,via in ipairs(nodes) do
        for _,a in ipairs(nodes) do
            for _,b in ipairs(nodes) do
                local first,second=distances[a][via],distances[via][b]
                if first and second then distances[a][b]=math.min(distances[a][b] or math.huge,first+second) end
            end
        end
    end
    roads={world=w,sites=w.sites,paths=paths,distances=distances,legs=legs}
    return roads
end

function L.direction(s,destination)
    local w=s.world
    local site=L.site(w,destination)
    if not site and destination~="gate" then return end
    local x,z=L.position(s)
    local goal_x,goal_z=site and site.x or 0,site and site.z or gate_z
    local crow=math.sqrt((x-goal_x)^2+(z-goal_z)^2)
    if crow<3 then return goal_x,goal_z,0 end
    local survey=network(w)
    if not survey.distances[destination] then return goal_x,goal_z,crow end
    local best,tx,tz,metres
    for _,leg in ipairs(survey.legs) do
        local walked=0
        for i=1,#leg.points-1 do
            local a,b=leg.points[i],leg.points[i+1]
            local d,px,pz=segment(x,z,a,b)
            local step=math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)
            local part=walked+math.sqrt((px-a[1])^2+(pz-a[2])^2)
            local forward=leg.length-part+survey.distances[leg.b][destination]
            local back=part+survey.distances[leg.a][destination]
            local off=math.sqrt(d)
            local remain=math.min(forward,back)
            local cost=remain+off*2
            local next_point=forward<=back and b or a
            -- The current junction is already underfoot. Prefer its onward leg.
            local distance=(next_point[1]-x)^2+(next_point[2]-z)^2
            if (not best or cost<best) and (off>4 or distance>2^2) then
                best,metres=cost,remain+off
                if off>4 then tx,tz=px,pz else tx,tz=next_point[1],next_point[2] end
            end
            walked=walked+step
        end
    end
    return tx or goal_x,tz or goal_z,metres or crow
end

function L.road_distance(w,a,b)
    local row=network(w).distances[a]
    return row and row[b]
end

-- A shared edge owns the coordinates of a crossing in both adjacent regions.
function L.edge(w,x,z,xx,zz)
    local base_x,base_z=math.min(x,xx),math.min(z,zz)
    local along=L.region*.25+L.hash(w.seed,751,base_x,base_z)%(L.region/2)
    if x==xx then return {x*L.region+along,math.max(z,zz)*L.region} end
    return {math.max(x,xx)*L.region,z*L.region+along}
end

local drainage_world,drainage,drainage_count=nil,{},0

local flow_world,flows,flow_count=nil,{},0
local basin_world,basins,basin_count=nil,{},0
local function runoff(w,x,z,day)
    -- One tenth to one millimetre per day after evaporation and soil storage.
    local tenths=1+L.hash(w.seed,762,x,z)%10
    local rate=math.floor(L.region*L.region*tenths/10)
    if day then
        local latitude=L.sky(w,(x+.5)*L.region,(z+.5)*L.region)
        return Watershed.measure(latitude,rate,day)
    end
    return rate
end

local function upstream(w,rx,rz)
    local key=rx.."/"..rz
    if basin_world==w and basins[key] then return basins[key] end
    if basin_world~=w or basin_count==32 then basin_world,basins,basin_count=w,{},0 end
    local sources={}
    local function collect(x,z,depth)
        for _,d in ipairs(cardinal) do
            local ux,uz=x+d[1],z+d[2]
            local outlet=L.region_at(w,ux,uz).outlet
            if outlet and outlet.x==x and outlet.z==z then
                sources[#sources+1]={ux,uz,depth==5}
                if depth<5 then collect(ux,uz,depth+1) end
            end
        end
    end
    collect(rx,rz,0)
    basins[key]=sources
    basin_count=basin_count+1
    return sources
end

function L.water_balance(w,rx,rz,day)
    local key=rx.."/"..rz.."/"..(day or "average")
    if flow_world==w and flows[key] then return flows[key] end
    if flow_world~=w or flow_count==32 then flow_world,flows,flow_count=w,{},0 end
    local incoming,soil=0,0
    for _,source in ipairs(upstream(w,rx,rz)) do
        local amount=runoff(w,source[1],source[2],day)
        incoming=incoming+amount
        if source[3] then soil=soil+amount end
    end
    local rain,season=runoff(w,rx,rz,day)
    local outlet=L.region_at(w,rx,rz).outlet
    local sink
    if not outlet then
        sink=L.biome(w,(rx+.5)*L.region,(rz+.5)*L.region)=="coast" and "sea" or "lake"
    end
    local outgoing=outlet and rain+incoming-soil or 0
    local result={rain=rain,incoming=incoming,outgoing=outgoing,soil=soil,
        terminal=rain+incoming-outgoing-soil,sink=sink,season=season}
    flows[key]=result
    flow_count=flow_count+1
    return result
end

local function channel_width(w,rx,rz,day)
    if w.landscape.version<2 then return 110 end
    local flow=L.water_balance(w,rx,rz,day).outgoing
    return (4.2+math.min(9.4,4.4*math.sqrt(flow/1e9)))^2
end

local function rivers(w,rx,rz,day)
    local key=rx.."/"..rz.."/"..(day or "average")
    if drainage_world==w and drainage[key] then return unpack(drainage[key]) end
    if drainage_world~=w or drainage_count==16 then drainage_world,drainage,drainage_count=w,{},0 end
    local here=L.region_at(w,rx,rz)
    local hub={(rx+.5)*L.region,(rz+.5)*L.region}
    local lines={}
    if here.outlet then
        lines[#lines+1]={hub,L.edge(w,rx,rz,here.outlet.x,here.outlet.z),channel_width(w,rx,rz,day)}
    end
    for _,d in ipairs(cardinal) do
        local x,z=rx+d[1],rz+d[2]
        local neighbour=L.region_at(w,x,z)
        local out=neighbour.outlet
        if out and out.x==rx and out.z==rz then
            lines[#lines+1]={hub,L.edge(w,x,z,rx,rz),channel_width(w,x,z,day)}
        end
    end
    local lake
    if not here.outlet and w.landscape.version>=2 then
        local basin=L.water_balance(w,rx,rz,day)
        if basin.sink=="lake" then lake={hub[1],hub[2],36+math.min(70,math.sqrt(basin.terminal/2e6))} end
    end
    drainage[key]={lines,lake}
    drainage_count=drainage_count+1
    return lines,lake
end

carve_channel=function(w,x,z)
    if x*x+z*z<=15000^2 then return 0 end
    local lines,lake=rivers(w,math.floor(x/L.region),math.floor(z/L.region))
    local depth=0
    for _,line in ipairs(lines) do
        local distance=segment(x,z,line[1],line[2])
        if distance<line[3]*2.25 then
            depth=math.max(depth,2.5*ease(1-math.sqrt(distance/line[3])/1.5))
        end
    end
    if lake then
        local distance=((x-lake[1])^2+(z-lake[2])^2)/lake[3]^2
        if distance<1.44 then depth=math.max(depth,3.4*ease(1-math.sqrt(distance)/1.2)) end
    end
    return depth>0 and not L.on_road(w,x,z) and depth or 0
end

function L.on_road(w,x,z,without_spurs)
    for _,road in ipairs(network(w).paths) do
        for i=1,#road-1 do
            local a,b=road[i],road[i+1]
            if x>math.min(a[1],b[1])-6 and x<math.max(a[1],b[1])+6
                and z>math.min(a[2],b[2])-6 and z<math.max(a[2],b[2])+6 and segment(x,z,a,b)<33 then return true end
        end
    end
    if DistrictRoad.on_trunk(w,x,z) then return true end
    if not without_spurs and x*x+z*z>(12000-L.district-8)^2 then
        for _,site in ipairs(L.near_sites(w,x,z)) do
            if site.road and math.abs(x-site.x)<5.75 and z>site.road[2]-5.75 and z<site.z+5.75 then return true end
        end
    end
    return false
end

function L.water(w,x,z,without_spurs,day)
    if math.abs(z)<9800 and math.abs(x-L.river_x(w,z))<9 then return not L.on_road(w,x,z,without_spurs) end
    if x*x+z*z>15000^2 then
        local lines,lake=rivers(w,math.floor(x/L.region),math.floor(z/L.region),day)
        for _,line in ipairs(lines) do
            if segment(x,z,line[1],line[2])<line[3] then return not L.on_road(w,x,z,without_spurs) end
        end
        if lake and (x-lake[1])^2+(z-lake[2])^2<lake[3]^2 then return not L.on_road(w,x,z,without_spurs) end
    end
    -- The engine's coordinate origin is the bedroom. Sea level is ten
    -- metres below the gate, and an existing road can form a causeway.
    local sea=-Parish.tower_height-10
    return L.biome(w,x,z)=="coast" and ground(w,x,z,false)<sea and not L.on_road(w,x,z,without_spurs)
end

function L.water_day(s)
    if s.world.landscape.version>=3 then return Watershed.day(s.world,s.life.seconds) end
end

function L.wet(s,x,z) return L.water(s.world,x,z,false,L.water_day(s)) end

function L.connect_gate_road(w)
    local land=w.landscape
    if not land or land.gate_road then return end
    local road=land.road
    local sign=road[2][1]>0 and 1 or -1
    road[1]={0,GreatTower.gate.z}
    table.insert(road,2,{0,27})
    table.insert(road,3,{26*sign,27})
    table.insert(road,4,{32*sign,0})
    table.insert(road,5,{33*sign,-36})
    land.gate_road=true
    local metres=0
    for i=2,#road do
        local a,b=road[i-1],road[i]
        metres=metres+math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
    end
    w.distance.village=math.floor(metres+.5)
    w.distance.bank=w.distance.village+43
end

function L.init(w)
    local rnd=World.stream(w.seed,710)
    local distance=2660+rnd(436)
    local deviation=45+rnd(103)
    local direction=rnd(2)==1 and -1 or 1
    local road={{0,17},{deviation*direction,-763},{-deviation*.62*direction,-1700},{0,-distance}}
    local layouts={"ferry","roadside","hamlets"}
    local layout=rnd(#layouts)
    local places={
        {id="parish",x=0,z=-distance,style=layouts[layout],households=24+rnd(22),name=rnd(12)},
        {id="market",x=3350+rnd(1800),z=-7400-rnd(2500),style="market",households=84+rnd(52),name=rnd(12)},
        {id="capital",x=-6500-rnd(5000),z=-15100-rnd(4500),style="capital",households=320+rnd(80),name=rnd(12)},
        {id="port",x=14200+rnd(4800),z=-20500-rnd(6300),style="port",households=260+rnd(92),name=rnd(12)},
        {id="province",x=25700+rnd(4100),z=-12400-rnd(4500),style="market",households=95+rnd(66),name=rnd(12)},
    }
    w.landscape={version=3,road=road,places=places,
        home={biome=layout==3 and "upland" or "forest",river=direction*(60+rnd(96)),layout=layout}}
    w.landscape.datum=surface(w,4,4)
    w.distance={sight=distance}
    L.connect_gate_road(w)
end

local function reserve_road(x,z,a,b)
    local distance,px,pz=segment(x,z,a,b)
    if distance>=36 then return x,z end
    if distance<.000001 then
        local dx,dz=b[1]-a[1],b[2]-a[2]
        local scale=6/math.sqrt(dx*dx+dz*dz)
        return px+dz*scale,pz-dx*scale
    end
    local scale=6/math.sqrt(distance)
    return px+(x-px)*scale,pz+(z-pz)*scale
end

function L.plot(w,site,i)
    local h=L.hash(w.seed,722,site.name,i)
    local spread=(h%401)/100-2
    local jitter=(math.floor(h/401)%361)/100-1.8
    local row,column=math.floor((i-1)/8),(i-1)%8
    local x,z
    if site.style=="ferry" then
        local orient=i*math.pi*.238
        local r=13+row*14
        x,z=r*math.cos(orient)+spread,r*math.sin(orient)+jitter
    elseif site.style=="roadside" then
        x,z=(i%2==0 and 13 or -13)+spread,(i-1)*6-40+jitter
    elseif site.style=="hamlets" then
        local center=(i-1)%3
        x,z=(center-1)*55+(column-3)*4+spread,row*10+15+jitter
    elseif site.wards then
        x,z=Wards.plot(site,i,h)
        return {id=site.id.."_"..i,x=x,z=z,angle=h%36-18,scale=.88+(h%23)*.012}
    else
        x,z=(column-3.5)*10+spread,row*10+15+jitter
    end
    x,z=site.x+x,site.z+z
    if site.id=="parish" then
        -- A survey road reserves a clear lane before any house footprint is placed.
        local road=w.landscape.road
        local a,b=road[#road-1],road[#road]
        x,z=reserve_road(x,z,a,b)
        if w.sites then
            local path=Trail.frontiers(w)[1].points
            x,z=reserve_road(x,z,path[1],path[2])
        end
        local hall_x,hall_z=site.x+10,site.z
        if math.abs(x-hall_x)<7 and math.abs(z-hall_z)<9 then
            x=hall_x+7
        end
    elseif site.road then
        x,z=DistrictRoad.clear_plot(w,x,z)
    end
    return {id=site.id.."_"..i,x=x,z=z,angle=h%60-30,scale=.88+(h%23)*.012}
end

-- Collision rays share the same small plot cache as the visible district.
local plot_world,plots,plot_count=nil,{},0
function L.plots(w,site)
    if plot_world==w and plots[site.id] then return plots[site.id] end
    if plot_world~=w or plot_count==16 then plot_world,plots,plot_count=w,{},0 end
    local result={}
    for i=1,site.households do result[i]=L.plot(w,site,i) end
    plots[site.id]=result
    plot_count=plot_count+1
    return result
end

function L.site(w,id)
    for _,site in ipairs(w.landscape.places) do if site.id==id then return site end end
    if type(id)~="string" then return end
    local x,z=id:match("^district_(-?%d+)_(-?%d+)$")
    if x then return L.district_at(w,tonumber(x),tonumber(z)) end
end

function L.district_at(w,dx,dz)
    local seed=L.hash(w.seed,737,dx,dz)
    local x=dx*L.district+L.district/2+seed%531-265
    local z=dz*L.district+L.district/2+math.floor(seed/531)%563-281
    -- Select the same settlement even after its approach becomes a causeway.
    if x*x+z*z<12000^2 or seed%5==0 or L.water(w,x,z,true) then return end
    for _,place in ipairs(w.landscape.places) do
        if (place.x-x)^2+(place.z-z)^2<1800^2 then return end
    end
    local kinds={"market","hamlets","port","capital"}
    local rank=1+seed%4
    local terrain=L.biome(w,x,z)
    local style=terrain=="coast" and "port" or terrain=="salt" and "market" or kinds[rank]
    local site={id="district_"..dx.."_"..dz,x=x,z=z,name=1+seed%12,style=style,dx=dx,dz=dz,
        households=17+rank*21+seed%19,region=L.region_at(w,math.floor(x/L.region),math.floor(z/L.region))}
    site.road=DistrictRoad.spur(w,site)
    return site
end

local near_world,nearby,near_count=nil,{},0
function L.near_sites(w,x,z)
    local ix,iz=math.floor(x/L.district),math.floor(z/L.district)
    local key=ix.."/"..iz
    if near_world==w and nearby[key] then return nearby[key] end
    if near_world~=w or near_count==16 then near_world,nearby,near_count=w,{},0 end
    local sites={unpack(w.landscape.places)}
    for dx=ix-1,ix+1 do
        for dz=iz-1,iz+1 do
            local site=L.district_at(w,dx,dz)
            if site then sites[#sites+1]=site end
        end
    end
    nearby[key]=sites
    near_count=near_count+1
    return sites
end

function L.position(s,x,z)
    return s.land.cx*L.chunk+(x or s.x),s.land.cz*L.chunk+(z or s.z)
end

function L.active(s)
    return s and s.land and s.outside and (s.field.kind=="valley" or s.field.kind=="frontier" and s.field.walkable)
end

function L.place(s,x,z)
    local cx,cz=math.floor((x+64)/L.chunk),math.floor((z+64)/L.chunk)
    s.land={cx=cx,cz=cz}
    s.x,s.z=x-cx*L.chunk,z-cz*L.chunk
end

function L.rebase(s)
    if s.x>=-64 and s.x<64 and s.z>=-64 and s.z<64 then return false end
    local room,ward,physical,wading,swimming=s.land.room,s.land.ward,s.land.physical,s.land.wading,s.land.swimming
    local flooded=s.land.flooded
    L.place(s,L.position(s))
    s.land.room,s.land.ward,s.land.physical,s.land.wading,s.land.swimming=room,ward,physical,wading,swimming
    s.land.flooded=flooded
    return true
end

function L.height(s,x,z)
    if s.land.physical then
        return L.sill_height(s.world,L.indoor_building(s))
    end
    if s.land.room then
        local room=L.room_centre(s)
        return L.ground(s.world,room.x,room.z)
    end
    local wx,wz=L.position(s,x,z)
    local ground=L.building_ground(s.world,wx,wz)
    for _,building in ipairs(L.near_buildings(s.world,wx,wz)) do
        local side,front=L.building_coords(building,wx,wz)
        local step=front-L.hall.half_depth
        if math.abs(side)<1.28 and step>=0 and step<1.3 then
            local slope=ease(clamp((step-.55)/.75,0,1))
            return lerp(L.sill_height(s.world,building),ground,slope)
        end
    end
    return ground-Ford.depth(s,wx,wz)
end

function L.enter(s)
    s.outside=true
    s.trip=s.trip+1
    L.place(s,0,gate_z)
    s.yaw,s.pitch=0,-3
    return "land_departed",4
end

function L.danger(s)
    local x,z=L.position(s)
    return 1+math.floor(math.sqrt(x*x+z*z)/5000)
end

local local_weather={upland=-3.4,forest=-.8,bog=-1.1,coast=.5,salt=2.8,steppe=-1.5,delta=3.2,terrace=2.1}
function L.temperature(s)
    local x,z=L.position(s)
    if x*x+z*z<=5100^2 then return end
    local air=Sky.air(L.sky_world(s),s.life.seconds)
    local wind=L.on_road(s.world,x,z) and 0 or math.min(10,L.danger(s))*.35
    return air+local_weather[L.biome(s.world,x,z)]-wind
end

function L.room_air(s)
    local base=s.land.ward=="granary" and 5 or 9
    local outdoors=L.temperature(s) or s.life.outdoor
    return math.max(4,math.min(17,base+.28*(outdoors+8)))
end

local local_sites={custodian={4,-3},priority_board={1,-4},specimen={-24,-14},
    scriptorium={22,-18},field_chapel={-14,11},bridge={-16,7},moon_staff={-20,-14}}

function L.poi(s,id)
    local offset=local_sites[id]
    if not offset then return end
    local home=L.site(s.world,"parish")
    local x,z=home.x+offset[1],home.z+offset[2]
    return {x=x-s.land.cx*L.chunk,z=z-s.land.cz*L.chunk,y=L.ground(s.world,x,z)}
end

function L.journey(s,destination)
    if s.land.room then return "route_closed",0 end
    local site=L.site(s.world,destination)
    if not site and destination~="gate" then return "route_closed",0 end
    local x,z=L.position(s)
    local tx,tz=site and site.x or 0,site and site.z or gate_z
    local direct=math.sqrt((x-tx)^2+(z-tz)^2)
    if direct<3 then return "route_closed",0 end
    local from,approach="gate",math.sqrt(x*x+(z-gate_z)^2)
    for _,stop in ipairs(s.world.landscape.places) do
        local metres=math.sqrt((x-stop.x)^2+(z-stop.z)^2)
        if metres<approach then from,approach=stop.id,metres end
    end
    local route=from~=destination and approach<85 and L.road_distance(s.world,from,destination)
    local distance=route and route+approach or direct*1.1
    local seconds=math.ceil(GreatTower.walk_seconds(s,distance))
    s.land_journey={x=tx,z=tz,metres=distance,seconds=seconds,destination=destination,surveyed=not not route}
    return "land_travel",seconds
end

function L.finish(s)
    local trip=s.land_journey
    s.land_journey=nil
    if s.life.dead then return end
    L.place(s,trip.x,trip.z)
    s.yaw,s.pitch=0,-3
    Atlas.walk_frontier(s)
    s.land_receipt={metres=math.floor(trip.metres+.5),seconds=trip.seconds,surveyed=trip.surveyed or false}
end

function L.cross_gate(s)
    local x,z=L.position(s)
    if x*x+(z-gate_z)^2>2.16^2 then return "route_closed",0 end
    s.land=nil
    s.outside=false
    s.life.field_temperature=nil
    GreatTower.arrive(s,GreatTower.foot)
    return "land_arrived",4
end

function L.gate_near(s,distance)
    if not s or not s.tower or s.life.dead then return false end
    local inside=GreatTower.inside(s)
    if inside and (s.tower.floor~=GreatTower.foot or s.tower.flight) then return false end
    if not inside and (not L.active(s) or s.land.room) then return false end
    local x,z=s.x,s.z
    if not inside then x,z=L.position(s) end
    return x*x+(z-GreatTower.gate.z)^2<distance*distance
end

function L.operate_gate(s)
    if not L.gate_near(s,GreatTower.inside(s) and 5.2 or 3.8) then return "route_closed",0 end
    local x,z=s.x,s.z
    if L.active(s) then x,z=L.position(s) end
    local tower=s.tower
    if tower.gate and math.abs(z-GreatTower.gate.z)<.55 and math.abs(x)<GreatTower.gate.width*.5 then
        return "gate_occupied",0
    end
    tower.gate_fraction=tower.gate_fraction or (tower.gate and 1 or 0)
    tower.gate=not tower.gate
    return tower.gate and "gate_opening" or "gate_closing",1
end

function L.advance_gate(s,dt)
    local tower=s and s.tower
    if not tower or not tower.gate_fraction then return end
    local end_fraction=tower.gate and 1 or 0
    if tower.gate_fraction<end_fraction then
        tower.gate_fraction=math.min(end_fraction,tower.gate_fraction+dt*1.4)
    elseif tower.gate_fraction>end_fraction then
        tower.gate_fraction=math.max(end_fraction,tower.gate_fraction-dt*1.4)
    end
end

-- The hall and road share these coordinates. Only the room membership changes
-- when the mage walks across the sill.
function L.step_gate(s,x,z,xx,zz,margin)
    local T=GreatTower
    local inside=T.inside(s)
    if not L.gate_near(s,5) then return end
    if not inside and (s.land.cx~=0 or s.land.cz~=0) then return end
    local plane=T.gate.z
    if inside then
        if z>plane or zz<=plane then return end
    elseif z<=plane or zz>plane then return end
    local point=x+(xx-x)*(plane-z)/(zz-z)
    if not T.gate_clear(point,plane,margin) then return end
    if not T.gate_open(s) or FieldMagic.height(s)>0 then return false end
    if inside then
        s.outside=true
        s.land={cx=0,cz=0}
        s.trip=s.trip+1
    else
        s.outside=false
        s.land=nil
        s.tower.floor=T.foot
        s.tower.flight,s.tower.gallery,s.tower.gallery_step=nil,nil,nil
        s.tower.seen[T.foot]=true
        s.life.field_temperature=nil
    end
    return true
end

function L.building(site,ward)
    if ward then
        return {id=ward.id,site=site.id,ward=ward.kind,x=ward.x,z=ward.z,nx=-ward.dx,nz=-ward.dz}
    end
    return {id=site.id,site=site.id,x=site.x+10,z=site.z,nx=0,nz=1}
end

function L.parish_hall(w) return L.building(w.landscape.places[1]) end

function L.building_point(b,side,front)
    return b.x+b.nz*side+b.nx*front,b.z-b.nx*side+b.nz*front
end

function L.building_coords(b,x,z)
    local dx,dz=x-b.x,z-b.z
    return dx*b.nz-dz*b.nx,dx*b.nx+dz*b.nz
end

function L.sill_height(w,building)
    local x,z=L.building_point(building,0,L.hall.half_depth)
    return L.ground(w,x,z)
end

function L.indoor_building(s)
    local site=L.site(s.world,s.land.room)
    return L.building(site,Wards.at(site,s.land.ward))
end

local building_world,building_cache,building_count=nil,{},0
local no_buildings={}
function L.near_buildings(w,x,z)
    if x*x+z*z<2400^2 then return no_buildings end
    local cx,cz=math.floor(x/L.chunk),math.floor(z/L.chunk)
    local key=cx.."/"..cz
    if building_world==w and building_cache[key] then return building_cache[key] end
    if building_world~=w or building_count==16 then building_world,building_cache,building_count=w,{},0 end
    local mx,mz=(cx+.5)*L.chunk,(cz+.5)*L.chunk
    local buildings={}
    local function add(building)
        if math.abs(building.x-mx)<180 and math.abs(building.z-mz)<180 then
            buildings[#buildings+1]=building
        end
    end
    for _,site in ipairs(L.near_sites(w,x,z)) do
        add(L.building(site))
        for _,ward in ipairs(site.wards or {}) do add(L.building(site,ward)) end
    end
    building_cache[key]=buildings
    building_count=building_count+1
    return buildings
end

function L.building_ground(w,x,z)
    local natural=L.ground(w,x,z)
    local cx,cz=math.floor(x/8)*8+4,math.floor(z/8)*8+4
    for _,building in ipairs(L.near_buildings(w,cx,cz)) do
        local side,front=L.building_coords(building,cx,cz)
        if math.abs(side)<9.9 and math.abs(front)<10.7 then return L.sill_height(w,building)-.14 end
    end
    return natural
end

function L.door_position(s,building)
    local record=s.land_doors and s.land_doors[building.id]
    return record and record.fraction or 0,record and record.open or false
end

function L.restore_walkable_room(s)
    if s.parish_door_open then
        s.land_doors=s.land_doors or {}
        s.land_doors.parish={open=true,fraction=1}
    end
    s.parish_door_open=nil
    if not L.active(s) or not s.land.room or s.land.physical then return end
    local x,z=L.position(s)
    local site=L.room_centre(s)
    local room,ward=s.land.room,s.land.ward
    local building=L.indoor_building(s)
    L.place(s,L.building_point(building,x-site.x,z-site.z))
    s.yaw=s.yaw+math.deg(math.atan2(building.nx,building.nz))
    s.land.room,s.land.ward,s.land.physical=room,ward,true
end

function L.near_door(s,reach)
    if not L.active(s) or (s.land.room and not s.land.physical) then return end
    local x,z=L.position(s)
    local buildings=s.land.room and {L.indoor_building(s)} or L.near_buildings(s.world,x,z)
    local nearest,best=nil,reach^2
    for _,building in ipairs(buildings) do
        local side,front=L.building_coords(building,x,z)
        local distance=side^2+(front-L.hall.half_depth)^2
        if distance<best then nearest,best=building,distance end
    end
    return nearest
end

function L.hall_door(s)
    local building=L.near_door(s,2.16)
    if not building then return "route_closed",0 end
    local _,front=L.building_coords(building,L.position(s))
    local fraction,open=L.door_position(s,building)
    if open and math.abs(front-L.hall.half_depth)<.42 then return "hall_occupied",0 end
    s.land_doors=s.land_doors or {}
    s.land_doors[building.id]={open=not open,fraction=fraction}
    return open and "hall_closed" or "hall_opened",1
end

function L.advance_doors(s,dt)
    if not s or not s.land_doors then return end
    local changed=false
    for id,door in pairs(s.land_doors) do
        local target=door.open and 1 or 0
        if target~=door.fraction then
            door.fraction=clamp(door.fraction+(door.open and 1 or -1)*dt*2.35,0,1)
            changed=true
        end
        if not door.open and door.fraction==0 then s.land_doors[id]=nil end
    end
    return changed
end

function L.step_hall(s,x,z,xx,zz,margin)
    local building=L.near_door(s,.95)
    if not building then return end
    local wx,wz=L.position(s,x,z)
    local side,front=L.building_coords(building,wx,wz)
    local plane=L.hall.half_depth
    local tx,tz=L.position(s,xx,zz)
    local sx,sz=L.building_coords(building,tx,tz)
    local from_room=s.land.physical
    if from_room then
        if front>plane or sz<=plane then return end
    elseif front<=plane or sz>plane then return end
    local at=lerp(side,sx,(plane-front)/(sz-front))
    if math.abs(at)>=L.hall.door_width/2-margin or FieldMagic.height(s)>0
        or L.door_position(s,building)<.87 then return false end
    if from_room then
        s.land.room,s.land.ward,s.land.physical=nil,nil,nil
    else
        s.land.room,s.land.ward,s.land.physical=building.site,building.ward,true
    end
    return true
end

function L.door_label(building)
    if building.ward then return "land_ward_door" end
    return building.site=="parish" and "parish_hall_door" or "land_hall_door"
end

function L.landmarks(s)
    if s.land.room then
        local site=L.site(s.world,s.land.room)
        local room=L.room_centre(s,site)
        local x,z=room.x-s.land.cx*L.chunk,room.z-s.land.cz*L.chunk
        local id=s.land.ward and "land_ward_"..s.land.ward or site.region and "land_remote" or "land_"..site.id
        if not s.land.physical then return {{id,x,z-3},{"land_hall_exit",x,z+4}} end
        local building=L.indoor_building(s)
        local ix,iz=L.building_point(building,0,-3)
        local dx,dz=L.building_point(building,0,L.hall.half_depth)
        local ox,oz=s.land.cx*L.chunk,s.land.cz*L.chunk
        return {{id,ix-ox,iz-oz},{L.door_label(building),dx-ox,dz-oz}}
    end
    local w=s.world
    local cx,cz=s.land.cx*L.chunk,s.land.cz*L.chunk
    local list={{"land_gate",-cx,GreatTower.gate.z-cz}}
    for _,site in ipairs(w.landscape.places) do
        list[#list+1]={"land_"..site.id,site.x-cx,site.z-cz}
    end
    Wards.landmarks(s,list)
    for _,building in ipairs(L.near_buildings(w,L.position(s))) do
        local x,z=L.building_point(building,0,L.hall.half_depth)
        list[#list+1]={L.door_label(building),x-cx,z-cz}
    end
    for _,bank in ipairs(Ford.banks(w)) do
        local x,z=bank[1]-cx,bank[2]-cz
        if math.abs(x-s.x)<165 and math.abs(z-s.z)<165 then
            list[#list+1]={"land_ford",x,z}
        end
    end
    local site=L.remote(s)
    if site then list[#list+1]={"land_remote",site.x-cx,site.z-cz} end
    local parcel=s.land_parcel
    if parcel then list[#list+1]={"land_parcel",parcel.x-cx,parcel.z-cz} end
    local outcrop=HistoryRecords.outcrop(w)
    if outcrop and (outcrop.x-cx-s.x)^2+(outcrop.z-cz-s.z)^2<72^2 then
        list[#list+1]={"land_outcrop",outcrop.x-cx,outcrop.z-cz}
    end
    local rx,rz=Civilization.rival_pose(s)
    if rx then list[#list+1]={"land_rival",rx,rz} end
    local wx,wz=Civilization.wagon_pose(s)
    if wx and (wx-cx-s.x)^2+(wz-cz-s.z)^2<80^2 then list[#list+1]={"land_wagon",wx-cx,wz-cz} end
    local mx,mz=Civilization.courier_pose(s)
    if mx and (mx-cx-s.x)^2+(mz-cz-s.z)^2<70^2 then list[#list+1]={"land_courier",mx-cx,mz-cz} end
    local station=Trail.near(s,"station",165)
    if station then list[#list+1]={"frontier_cairn",station.station[1]-cx,station.station[2]-cz} end
    if s.field.kind=="frontier" and s.field.walkable then
        local route=Trail.frontier(w,s.field.axis)
        for _,mark in ipairs({{"r_entry",route.entry},{"r_record",route.record},{"r_gate",route.gate}}) do
            list[#list+1]={mark[1],mark[2][1]-cx,mark[2][2]-cz}
        end
    end
    local home=w.landscape.places[1]
    if Millrace.enabled(w) and math.abs(home.x-cx)<380 and math.abs(home.z-cz)<230 then
        for _,mark in ipairs(Millrace.points(w)) do
            list[#list+1]={mark[1],mark[2]-cx,mark[3]-cz}
        end
    end
    if math.abs(home.x-cx)<200 and math.abs(home.z-cz)<200 then
        for _,id in ipairs({"custodian","priority_board","specimen","scriptorium","field_chapel","bridge","moon_staff"}) do
            local p=L.poi(s,id)
            list[#list+1]={id,p.x,p.z}
        end
    end
    return list
end

function L.room(s,enter,id)
    local site=L.site(s.world,enter and id or s.land.room)
    if not site then return "route_closed",0 end
    local x,z=L.position(s)
    if enter then
        if s.land.room or (x-site.x)^2+(z-site.z)^2>2.16^2 then return "route_closed",0 end
        s.land.room=site.id
        s.z=site.z-s.land.cz*L.chunk+3
    else
        site=L.room_centre(s,site)
        s.land.room,s.land.ward,s.land.physical=nil,nil,nil
        s.z=site.z-s.land.cz*L.chunk+1.5
    end
    s.x=site.x-s.land.cx*L.chunk
    return "land_room",4
end

function L.room_centre(s,site)
    site=site or L.site(s.world,s.land.room)
    if s.land.ward then return Wards.at(site,s.land.ward) end
    return s.land.physical and L.building(site) or site
end

function L.room_point(s,side,front)
    if s.land.physical then return L.building_point(L.indoor_building(s),side,front) end
    local centre=L.room_centre(s)
    return centre.x+side,centre.z+front
end

function L.remote(s)
    local x,z=L.position(s)
    local nearest,best
    for _,site in ipairs(L.near_sites(s.world,x,z)) do
        if site.region then
            local d=(x-site.x)^2+(z-site.z)^2
            if not best or d<best then nearest,best=site,d end
        end
    end
    return nearest
end

function L.district_destinations(s)
    local x,z=L.position(s)
    local places={}
    for _,site in ipairs(L.near_sites(s.world,x,z)) do
        if site.road then places[#places+1]={site=site,distance=(x-site.x)^2+(z-site.z)^2} end
    end
    table.sort(places,function(a,b)
        if a.distance==b.distance then return a.site.id<b.site.id end
        return a.distance<b.distance
    end)
    return places
end

local function push_point(points,p)
    local last=points[#points]
    if not last or (last[1]-p[1])^2+(last[2]-p[2])^2>.0001 then points[#points+1]=p end
end

local function append_leg(points,leg,forward,finish)
    local count=#leg.points
    for i=1,finish or count do push_point(points,leg.points[forward and i or count+1-i]) end
end

local function node_path(w,survey,from,to)
    local site=L.site(w,from)
    local path={site and {site.x,site.z} or w.landscape.road[1]}
    while from~=to do
        local current=survey.distances[from][to]
        for _,leg in ipairs(survey.legs) do
            local other=leg.a==from and leg.b or leg.b==from and leg.a
            if other and math.abs(current-leg.length-survey.distances[other][to])<.0001 then
                append_leg(path,leg,leg.a==from)
                from=other
                break
            end
        end
    end
    return path
end

function L.road_path(w,from,to)
    local survey=network(w)
    local row=survey.distances[from]
    if row and row[to] then return node_path(w,survey,from,to),row[to] end
end

local function named_access(w,id)
    local survey=network(w)
    survey.access=survey.access or {}
    if survey.access[id] then return survey.access[id] end
    local entries={}
    for _,leg in ipairs(survey.legs) do
        local from_a,from_b=survey.distances[id][leg.a],survey.distances[id][leg.b]
        local covered=0
        for i=1,#leg.points-1 do
            local a,b=leg.points[i],leg.points[i+1]
            local width=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
            for _,hit in ipairs(DistrictRoad.junctions(w,a,b)) do
                local left=covered+width*hit.t
                local along_a=from_a+left
                local along_b=from_b+leg.length-left
                local forward=along_a<=along_b
                local path=node_path(w,survey,id,forward and leg.a or leg.b)
                append_leg(path,leg,forward,forward and i or #leg.points-i)
                push_point(path,hit.p)
                entries[#entries+1]={entry=hit.p,path=path,length=math.min(along_a,along_b)}
            end
            covered=covered+width
        end
    end
    survey.access[id]=entries
    return entries
end

local function district_access(w,x,z)
    local entries={}
    for _,site in ipairs(L.near_sites(w,x,z)) do
        if site.road and math.abs(x-site.x)<12 and z>=site.road[2]-1 and z<site.z+9 then
            local near={site.x,clamp(z,site.road[2],site.z)}
            local path={{x,z}};push_point(path,near);push_point(path,site.road)
            local off=math.sqrt((x-near[1])^2+(z-near[2])^2)
            entries[#entries+1]={entry=site.road,path=path,length=off+near[2]-site.road[2]}
        end
    end
    local off_spur=#entries==0
    for _,entry in ipairs(DistrictRoad.approaches(w,x,z)) do
        local off=math.sqrt((entry[1]-x)^2+(entry[2]-z)^2)
        if off<=12 or off_spur then
            entries[#entries+1]={entry=entry,path={{x,z},entry},length=off,penalty=off*2}
        end
    end
    return entries
end

function L.select_road(s,destination,exit)
    local w=s.world
    local goal=L.site(w,destination)
    if s.land.room or (not goal and destination~="gate") then return end
    local wx,wz=L.position(s)
    local departure=exit and L.site(w,exit.site)
    local x,z=wx,wz
    local prefix={{x,z}}
    if departure then
        x,z=departure.x,departure.z
        local step_x,step_z=L.building_point(exit,0,L.hall.half_depth+2)
        push_point(prefix,{step_x,step_z})
        if not exit.ward then push_point(prefix,{x,step_z}) end
        push_point(prefix,{x,z})
    end
    local named,away="gate",math.sqrt(x*x+(z-gate_z)^2)
    for _,site in ipairs(w.landscape.places) do
        local distance=math.sqrt((x-site.x)^2+(z-site.z)^2)
        if distance<away then named,away=site.id,distance end
    end
    local distant=goal and goal.road
    if distant and math.abs(goal.x-x)<12 and z>=distant[2] and z<goal.z+9 then
        push_point(prefix,{goal.x,z});push_point(prefix,{goal.x,goal.z})
        return prefix
    end
    if not distant and (away<250 or x*x+z*z<11000^2) then return end
    local starts=district_access(w,x,z)
    local near_lane=false
    for _,a in ipairs(starts) do
        if not a.penalty or a.length<=12 then near_lane=true;break end
    end
    if not distant and not near_lane then return end
    local joining=#starts==0 or (away<=18 and not near_lane)
    if joining then starts=named_access(w,named) end
    local ends=distant and {{entry=distant,path={{goal.x,goal.z},distant},length=goal.z-distant[2]}}
        or named_access(w,destination)
    local best,score
    for _,a in ipairs(starts) do
        for _,b in ipairs(ends) do
            local middle,length=DistrictRoad.between(w,a.entry,b.entry)
            if middle and (not score or a.length+b.length+length+(a.penalty or 0)<score) then
                best,score={a=a,b=b,middle=middle},a.length+b.length+length+(a.penalty or 0)
            end
        end
    end
    if not best then return end
    local path=prefix
    for _,p in ipairs(best.a.path) do push_point(path,p) end
    for _,p in ipairs(best.middle) do push_point(path,p) end
    for i=#best.b.path,1,-1 do push_point(path,best.b.path[i]) end
    return path
end

function L.road_direction(s,path)
    local x,z=L.position(s)
    local goal=path[#path]
    if (goal[1]-x)^2+(goal[2]-z)^2<9 then return goal[1],goal[2],0 end
    local length,dist,tx,tz=0
    local best=math.huge
    for i=#path,2,-1 do
        local a,b=path[i-1],path[i]
        local off,px,pz=segment(x,z,a,b)
        local left=(x-b[1])^2+(z-b[2])^2
        if off<best and (off>16 or left>4) then
            best=off
            dist=length+math.sqrt((px-b[1])^2+(pz-b[2])^2)+math.sqrt(off)
            if off>16 then tx,tz=px,pz else tx,tz=b[1],b[2] end
        end
        length=length+math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
    end
    return tx or goal[1],tz or goal[2],dist or length
end

function L.parcel(s,drop)
    local parcel=s.land_parcel
    local x,z=L.position(s)
    if drop then
        if parcel or not Practice.take(s.stock,"wood",1) then return "land_parcel_unavailable",0 end
        s.land_parcel={x=x,z=z,wood=1}
        return "land_drop",5
    end
    if not parcel or (parcel.x-x)^2+(parcel.z-z)^2>2.16^2 then return "land_parcel_unavailable",0 end
    s.stock.wood=s.stock.wood+parcel.wood
    s.land_parcel=nil
    return "land_pickup",5
end

function L.clear(s,x,z,margin,airborne)
    local wx,wz=L.position(s,x,z)
    if s.land.room then
        local site=L.room_centre(s)
        local side,front=wx-site.x,wz-site.z
        local depth=L.hall.half_depth
        local limit=depth-margin
        if s.land.physical then
            local building=L.indoor_building(s)
            side,front=L.building_coords(building,wx,wz)
            if math.abs(side)<L.hall.door_width/2-margin and L.door_position(s,building)>=.87 then limit=depth end
        end
        return math.abs(side)<L.hall.half_width-margin and front> -depth+margin and front<=limit
    end
    if wx*wx+wz*wz<(GreatTower.floors[GreatTower.foot][3]+margin)^2 then
        if wz<GreatTower.gate.z or not GreatTower.gate_clear(wx,wz,margin) or not GreatTower.gate_open(s) then
            return false
        end
    end
    if not airborne and L.wet(s,wx,wz) and not FieldMagic.crosses_water(s)
        and not Ford.supports(s,wx,wz,margin) and not Ford.wadable(s,wz) then return false end
    local cut=HistoryRecords.outcrop(s.world)
    if not airborne and cut then
        local width,depth=.825+margin,.24+margin
        local penetration=math.min(width-math.abs(wx-cut.x),depth-math.abs(wz-cut.z))
        if penetration>0 then
            -- A mage saved before this section was exposed can step clear.
            local px,pz=L.position(s)
            local current=math.min(width-math.abs(px-cut.x),depth-math.abs(pz-cut.z))
            if penetration>=current then return false end
        end
    end
    if s.field.walkable then
        local route=Trail.frontier(s.world,s.field.axis)
        local g=route.gate
        for _,side in ipairs({-1,1}) do
            local ax,az=g[1]-side*route.dz*1.62,g[2]+side*route.dx*1.62
            if (ax-wx)^2+(az-wz)^2<(.46+margin)^2 then return false end
        end
    end
    for _,building in ipairs(L.near_buildings(s.world,wx,wz)) do
        local side,front=L.building_coords(building,wx,wz)
        if math.abs(side)<L.hall.half_width+margin and math.abs(front)<L.hall.half_depth+margin then
            if front<=L.hall.half_depth or L.door_position(s,building)<.87
                or math.abs(side)>=L.hall.door_width/2-margin then return false end
        end
    end
    for _,site in ipairs(L.near_sites(s.world,wx,wz)) do
        local width=site.wards and 185 or 110
        if math.abs(site.x-wx)<width and math.abs(site.z-wz)<math.max(width,site.households*1.5+90) then
            for _,p in ipairs(L.plots(s.world,site)) do
                if math.abs(wx-p.x)<2.1*p.scale+margin and math.abs(wz-p.z)<1.8*p.scale+margin then
                    return false
                end
            end
        end
    end
    return true
end
