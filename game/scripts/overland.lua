-- SPDX-License-Identifier: MIT
-- Chunk coordinates are stable integers. Metres near the active origin are small.
Overland={chunk=128,district=4096,region=65536}
local L=Overland
local prime=2147483647
local gate_z=21.5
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

function L.region_at(w,rx,rz)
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
    return {x=rx,z=rz,rank=rank,outlet=outlet,influence=influence}
end

function L.sky(w,x,z)
    local lat=clamp(w.orbit.latitude-z/111120,-72,72)
    return lat,(x/1666000)%24
end

function L.sky_world(s)
    local w=s.world
    if not L.active(s) then return w end
    local x,z=L.position(s)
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

function L.ground(w,x,z)
    -- Rendered slabs and footsteps agree at the same canonical 8 m cells.
    local step=8
    local height=surface(w,math.floor(x/step)*step+step/2,math.floor(z/step)*step+step/2)
    return math.floor((height-w.landscape.datum)*5+.5)/5-Parish.tower_height
end

local function segment(x,z,a,b)
    local dx,dz=b[1]-a[1],b[2]-a[2]
    local phase=clamp(((x-a[1])*dx+(z-a[2])*dz)/(dx*dx+dz*dz),0,1)
    local px,pz=a[1]+phase*dx,a[2]+phase*dz
    return (x-px)^2+(z-pz)^2
end

local roads
local road_pairs={{"parish","market"},{"parish","capital"},{"market","port"},
    {"port","province"},{"capital","port"},{"market","province"}}

local function network(w)
    if roads and roads.world==w then return roads end
    local nodes,paths,distances={"gate"},{},{}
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
    end
    link("gate","parish",w.landscape.road)
    for i,pair in ipairs(road_pairs) do
        local a,b=L.site(w,pair[1]),L.site(w,pair[2])
        local dx,dz=b.x-a.x,b.z-a.z
        local lean=(L.hash(w.seed,754,i,0)%181-90)/1000
        link(a.id,b.id,{{a.x,a.z},{a.x+.38*dx+dz*lean,a.z+.38*dz-dx*lean},
            {a.x+.71*dx-dz*lean*.6,a.z+.71*dz+dx*lean*.6},{b.x,b.z}})
    end
    for _,site in ipairs(w.landscape.places) do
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
    roads={world=w,paths=paths,distances=distances}
    return roads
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

local drainage={}

local flow_world,flows,flow_count=nil,{},0
local function runoff(w,x,z)
    -- One tenth to one millimetre per day after evaporation and soil storage.
    local tenths=1+L.hash(w.seed,762,x,z)%10
    return math.floor(L.region*L.region*tenths/10)
end

function L.water_balance(w,rx,rz)
    local key=rx.."/"..rz
    if flow_world==w and flows[key] then return flows[key] end
    if flow_world~=w or flow_count==32 then flow_world,flows,flow_count=w,{},0 end
    local incoming,soil=0,0
    local function collect(x,z,depth)
        if depth==6 then
            soil=soil+runoff(w,x,z)
            return
        end
        for _,d in ipairs(cardinal) do
            local ux,uz=x+d[1],z+d[2]
            local outlet=L.region_at(w,ux,uz).outlet
            if outlet and outlet.x==x and outlet.z==z then
                incoming=incoming+runoff(w,ux,uz)
                collect(ux,uz,depth+1)
            end
        end
    end
    collect(rx,rz,0)
    local rain=runoff(w,rx,rz)
    local outlet=L.region_at(w,rx,rz).outlet
    local sink
    if not outlet then
        sink=L.biome(w,(rx+.5)*L.region,(rz+.5)*L.region)=="coast" and "sea" or "lake"
    end
    local outgoing=outlet and rain+incoming-soil or 0
    local result={rain=rain,incoming=incoming,outgoing=outgoing,soil=soil,
        terminal=rain+incoming-outgoing-soil,sink=sink}
    flows[key]=result
    flow_count=flow_count+1
    return result
end

local function channel_width(w,rx,rz)
    if w.landscape.version<2 then return 110 end
    local flow=L.water_balance(w,rx,rz).outgoing
    return (4.2+math.min(9.4,4.4*math.sqrt(flow/1e9)))^2
end

local function rivers(w,rx,rz)
    if drainage.world==w and drainage.x==rx and drainage.z==rz then return drainage.lines,drainage.lake end
    local here=L.region_at(w,rx,rz)
    local hub={(rx+.5)*L.region,(rz+.5)*L.region}
    local lines={}
    if here.outlet then
        lines[#lines+1]={hub,L.edge(w,rx,rz,here.outlet.x,here.outlet.z),channel_width(w,rx,rz)}
    end
    for _,d in ipairs(cardinal) do
        local x,z=rx+d[1],rz+d[2]
        local neighbour=L.region_at(w,x,z)
        local out=neighbour.outlet
        if out and out.x==rx and out.z==rz then
            lines[#lines+1]={hub,L.edge(w,x,z,rx,rz),channel_width(w,x,z)}
        end
    end
    local lake
    if not here.outlet and w.landscape.version>=2 then
        local basin=L.water_balance(w,rx,rz)
        if basin.sink=="lake" then lake={hub[1],hub[2],36+math.min(70,math.sqrt(basin.terminal/2e6))} end
    end
    drainage={world=w,x=rx,z=rz,lines=lines,lake=lake}
    return lines,lake
end

function L.on_road(w,x,z)
    for _,road in ipairs(network(w).paths) do
        for i=1,#road-1 do
            local a,b=road[i],road[i+1]
            if x>math.min(a[1],b[1])-6 and x<math.max(a[1],b[1])+6
                and z>math.min(a[2],b[2])-6 and z<math.max(a[2],b[2])+6 and segment(x,z,a,b)<33 then return true end
        end
    end
    local step=L.district
    if x*x+z*z>5200^2 then
        local tilt=(L.hash(w.seed,752,0,0)%113)-56
        local dx=((x-z*.035+tilt+step/2)%step)-step/2
        local dz=((z+x*.04-tilt+step/2)%step)-step/2
        return math.abs(dx)<4.5 or math.abs(dz)<4.5
    end
    return false
end

function L.water(w,x,z)
    if math.abs(z)<9800 and math.abs(x-L.river_x(w,z))<9 then return not L.on_road(w,x,z) end
    if x*x+z*z>15000^2 then
        local lines,lake=rivers(w,math.floor(x/L.region),math.floor(z/L.region))
        for _,line in ipairs(lines) do
            if segment(x,z,line[1],line[2])<line[3] then return not L.on_road(w,x,z) end
        end
        if lake and (x-lake[1])^2+(z-lake[2])^2<lake[3]^2 then return not L.on_road(w,x,z) end
    end
    -- The engine's coordinate origin is the bedroom. Sea level is ten
    -- metres below the gate, and an existing road can form a causeway.
    local sea=-Parish.tower_height-10
    return L.biome(w,x,z)=="coast" and L.ground(w,x,z)<sea and not L.on_road(w,x,z)
end

function L.init(w)
    local rnd=World.stream(w.seed,710)
    local distance=2660+rnd(436)
    local deviation=45+rnd(103)
    local direction=rnd(2)==1 and -1 or 1
    local road={{0,17},{deviation*direction,-763},{-deviation*.62*direction,-1700},{0,-distance}}
    local metres=17
    for i=2,#road do
        local a,b=road[i-1],road[i]
        metres=metres+math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
    end
    local layouts={"ferry","roadside","hamlets"}
    local layout=rnd(#layouts)
    local places={
        {id="parish",x=0,z=-distance,style=layouts[layout],households=24+rnd(22),name=rnd(12)},
        {id="market",x=3350+rnd(1800),z=-7400-rnd(2500),style="market",households=84+rnd(52),name=rnd(12)},
        {id="capital",x=-6500-rnd(5000),z=-15100-rnd(4500),style="capital",households=320+rnd(80),name=rnd(12)},
        {id="port",x=14200+rnd(4800),z=-20500-rnd(6300),style="port",households=260+rnd(92),name=rnd(12)},
        {id="province",x=25700+rnd(4100),z=-12400-rnd(4500),style="market",households=95+rnd(66),name=rnd(12)},
    }
    w.landscape={version=2,road=road,places=places,
        home={biome=layout==3 and "upland" or "forest",river=direction*(60+rnd(96)),layout=layout}}
    w.landscape.datum=surface(w,4,4)
    w.distance={sight=distance,village=math.floor(metres+.5),bank=math.floor(metres+.5)+43}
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
    return {id=site.id.."_"..i,x=site.x+x,z=site.z+z,angle=h%60-30,scale=.88+(h%23)*.012}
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
    if x*x+z*z<12000^2 or seed%5==0 or L.water(w,x,z) then return end
    for _,place in ipairs(w.landscape.places) do
        if (place.x-x)^2+(place.z-z)^2<1800^2 then return end
    end
    local kinds={"market","hamlets","port","capital"}
    local rank=1+seed%4
    local terrain=L.biome(w,x,z)
    local style=terrain=="coast" and "port" or terrain=="salt" and "market" or kinds[rank]
    return {id="district_"..dx.."_"..dz,x=x,z=z,name=1+seed%12,style=style,
        households=17+rank*21+seed%19,region=L.region_at(w,math.floor(x/L.region),math.floor(z/L.region))}
end

local nearby={}
function L.near_sites(w,x,z)
    local ix,iz=math.floor(x/L.district),math.floor(z/L.district)
    if nearby.world==w and nearby.x==ix and nearby.z==iz then return nearby.sites end
    local sites={unpack(w.landscape.places)}
    for dx=ix-1,ix+1 do
        for dz=iz-1,iz+1 do
            local site=L.district_at(w,dx,dz)
            if site then sites[#sites+1]=site end
        end
    end
    nearby={world=w,x=ix,z=iz,sites=sites}
    return sites
end

function L.position(s,x,z)
    return s.land.cx*L.chunk+(x or s.x),s.land.cz*L.chunk+(z or s.z)
end

function L.active(s)
    return s and s.land and s.outside and s.field.kind=="valley"
end

function L.place(s,x,z)
    local cx,cz=math.floor((x+64)/L.chunk),math.floor((z+64)/L.chunk)
    s.land={cx=cx,cz=cz}
    s.x,s.z=x-cx*L.chunk,z-cz*L.chunk
end

function L.rebase(s)
    if s.x>=-64 and s.x<64 and s.z>=-64 and s.z<64 then return false end
    local room,ward=s.land.room,s.land.ward
    L.place(s,L.position(s))
    s.land.room,s.land.ward=room,ward
    return true
end

function L.height(s,x,z)
    if s.land.room then
        local room=L.room_centre(s)
        return L.ground(s.world,room.x,room.z)
    end
    return L.ground(s.world,L.position(s,x,z))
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

function L.landmarks(s)
    if s.land.room then
        local site=L.site(s.world,s.land.room)
        local room=L.room_centre(s,site)
        local x,z=room.x-s.land.cx*L.chunk,room.z-s.land.cz*L.chunk
        local id=s.land.ward and "land_ward_"..s.land.ward or site.region and "land_remote" or "land_"..site.id
        return {{id,x,z-3},{"land_hall_exit",x,z+4}}
    end
    local w=s.world
    local cx,cz=s.land.cx*L.chunk,s.land.cz*L.chunk
    local list={{"land_gate",-cx,gate_z-cz}}
    for _,site in ipairs(w.landscape.places) do
        list[#list+1]={"land_"..site.id,site.x-cx,site.z-cz}
    end
    Wards.landmarks(s,list)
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
    local rx,rz=Civilization.rival_pose(s)
    if rx then list[#list+1]={"land_rival",rx,rz} end
    local home=w.landscape.places[1]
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
        s.land.room,s.land.ward=nil,nil
        s.z=site.z-s.land.cz*L.chunk+1.5
    end
    s.x=site.x-s.land.cx*L.chunk
    return "land_room",4
end

function L.room_centre(s,site)
    site=site or L.site(s.world,s.land.room)
    return s.land.ward and Wards.at(site,s.land.ward) or site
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
        return math.abs(wx-site.x)<4.2-margin and math.abs(wz-site.z)<5-margin
    end
    if wx*wx+wz*wz<(GreatTower.floors[GreatTower.foot][3]+margin)^2 then return false end
    if not airborne and L.water(s.world,wx,wz) and not FieldMagic.crosses_water(s)
        and not Ford.supports(s,wx,wz,margin) then return false end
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
