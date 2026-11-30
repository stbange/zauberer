-- Survey coordinates are sampled from the scene used by the first-person camera.
Survey={}

function Survey.place(s)
    if not s then return "bedchamber" end
    local f=s.field
    if f and f.kind~="valley" then
        if f.level>0 then return "passage."..f.level end
        if f.kind=="road" then return "road.cairn" end
        return (f.kind=="realm" and "realm." or "frontier.")..f.axis
    end
    if s.stair then return "loc.stair" end
    if GreatTower.inside(s) then
        if not s.tower.flight then
            for _,room in ipairs(TowerRooms.rooms(s)) do
                if TowerRooms.contains(room,s.x,s.z) then return "loc."..room.name end
            end
        end
        return s.tower.flight and "loc.tower_landing" or "floor."..GreatTower.level(s)[1]
    end
    if Overland.active(s) then
        if not s.land.physical then return "loc.overland" end
        if s.land.ward then return "loc.land_ward_"..s.land.ward end
        if s.land.room=="parish" then return "loc.parish_hall" end
        local site=Overland.site(s.world,s.land.room)
        return site.region and "loc.land_remote" or "loc.land_"..site.id
    end
    return s.outside and "place."..s.world.village or "tower"
end
local rooms={{"window",0,-3.75},{"hearth",-3.2,-.7},{"bench",3.04,-1.3},{"case",0,1},
    {"pantry",-2.6,2.25},{"bed",2.45,2.3},{"door",0,3.78},{"circle",1.77,-2.62},{"inkbench",3.26,.46}}
local survey_road={r_entry="road.homeward",r_record="road.station",r_gate="road.onward"}

function Survey.label(s,id)
    return s and s.field.kind=="road" and survey_road[id] or "loc."..id
end

local octants={"n","ne","e","se","s","sw","w","nw"}

function Survey.bearing(dx,dz)
    return octants[math.floor((math.deg(math.atan2(dx,-dz))+22.5)/45)%8+1]
end

local function fixed_landmarks(s)
    if s and s.stair then return Stair.landmarks(s) end
    if GreatTower.inside(s) then return GreatTower.landmarks(s) end
    if Overland.active(s) then return Overland.landmarks(s) end
    if s and s.field.kind~="valley" then
        local p=RealmArt.points
        return {{"r_entry",p.entrance.x,p.entrance.z},{"r_record",p.record.x,p.record.z},{"r_gate",p.threshold.x,p.threshold.z}}
    end
    if s and s.outside then
        local sites={}
        for _,id in ipairs({"entrance","bridge","custodian","specimen","priority_board","moon_staff","scriptorium"}) do
            local p=TowerArt.landmarks[id]
            sites[#sites+1]={id,p.x,p.z}
        end
        for i=1,3 do
            local x,z=Inkbench.marker(s,i);sites[#sites+1]={"ink_stone_"..i,x,z}
        end
        if FieldMagic.state(s) then
            local chapel=TowerArt.landmarks.chapel
            if chapel then sites[#sites+1]={"field_chapel",chapel.x,chapel.z+2.65} end
            local x,z=FieldMagic.habitat(s)
            if x then sites[#sites+1]={"field_fox",x,z} end
        end
        return sites
    end
    return rooms
end

function Survey.landmarks(s)
    local fixed=fixed_landmarks(s)
    local guide,keeper=WayArt.landmark(s)
    if not guide and not keeper then return fixed end
    local result={unpack(fixed)}
    if guide then result[#result+1]=guide end
    if keeper then result[#result+1]=keeper end
    return result
end

function Survey.read(s,ui,t)
    local points,road=Survey.landmarks(s),{}
    local x0,x1,z0,z1=-4.6,4.6,-4.5,4.5
    if s.stair then
        x0,x1,z0,z1=Stair.x-4.2,Stair.x+4.2,Stair.z-4.2,Stair.z+4.2
        for i=0,Stair.steps do road[#road+1]={Stair.point(i*Stair.turn/Stair.steps)} end
    elseif GreatTower.inside(s) then
        local r=GreatTower.level(s)[3]
        x0,x1,z0,z1=-r,r,-r,r
        if s.tower.flight then
            local f=GreatTower.flight(s.tower.flight.lower,s.tower.flight.lane)
            for i=0,20 do road[i+1]={GreatTower.point(f,i/20)} end
        end
    elseif Overland.active(s) then
        local x,z=Overland.position(s)
        local ox,oz=x-ui.x,z-ui.z
        x0,x1,z0,z1=ui.x-80,ui.x+80,ui.z-80,ui.z+80
        local goal=ui.land_destination
        local trail=goal and goal.frontier and Trail.frontier(s.world,goal.frontier)
        local path=trail and trail.points or goal and goal.survey or s.world.landscape.road
        for i,node in ipairs(path) do road[i]={node[1]-ox,node[2]-oz} end
    elseif s.field.kind~="valley" then
        local p=RealmArt.points
        road={{p.entrance.x,p.entrance.z},{150,-174},{150,-184},{p.threshold.x,p.threshold.z}}
        x0,x1,z0,z1=144,156,-194,-168
    elseif s.outside then
        local p=TowerArt.landmarks

        road={{0,5.9},{-6.6,5.9},{-6.6,-12.5},{-5,-13.7},{-5,-20.3},{.1,-24.4},
            {.1,p.custodian.z+.8},{-.5,-40},{-.5,-56},{p.specimen.x,p.specimen.z},
            {p.specimen.x,-59.8},{p.scriptorium.x+.24,-59.8},{p.scriptorium.x+.24,p.scriptorium.z+.9}}
        x0,x1,z0,z1=math.min(-17,p.scriptorium.x-3),math.max(16,p.scriptorium.x+3),-69,12
    end
    local function position(x,z)
        return {x=math.max(0,math.min(1,(x-x0)/(x1-x0))),y=math.max(0,math.min(1,(z-z0)/(z1-z0)))}
    end
    local markers,lines,readings={},{},{t("map.player")}
    if s.field.kind=="valley" then
        readings[#readings+1]=string.format(t("parish.map"),s.world.distance.village/1000,Parish.tower_height)
    end
    if s.stair then
        local y=Stair.floor(s.stair.angle)
        readings[#readings+1]=string.format(t("stair.plan"),-y,CraftCatalog.lift.height_m+y)
    end
    if GreatTower.inside(s) then
        readings[#readings+1]=string.format(t("tower.level_reading"),t(Survey.place(s)),
            GreatTower.height(s)+Parish.tower_height,TowerHouse.temperature(s))
    end
    if Overland.active(s) then
        local x,z=Overland.position(s)
        readings[#readings+1]=string.format(t("land.survey"),x,z,t("biome."..Overland.biome(s.world,x,z)),Overland.danger(s))
        if x*x+z*z>15000^2 and s.world.landscape.version>=2 then
            local day=Overland.water_day(s)
            local flow=Overland.water_balance(s.world,math.floor(x/Overland.region),math.floor(z/Overland.region),day)
            readings[#readings+1]=string.format(t("land.water_balance"),flow.rain/1e9,flow.incoming/1e9,
                flow.outgoing/1e9,flow.soil/1e9,flow.terminal/1e9)
            local season=flow.season
            if season then
                readings[#readings+1]=string.format(t("land.water_season"),season.rain/1e9,
                    season.evaporation/1e9,season.snow/1e9,season.snow_change/1e9)
            end
        end
    end
    for _,node in ipairs(points) do
        local mark=position(node[2],node[3])
        mark.name=t(Survey.label(s,node[1]));markers[#markers+1]=mark
        local dx,dz=node[2]-ui.x,node[3]-ui.z
        readings[#readings+1]=string.format(t("map.distance"),#markers,mark.name,math.sqrt(dx*dx+dz*dz),t("map."..Survey.bearing(dx,dz)))
    end
    for _,p in ipairs(road) do lines[#lines+1]=position(p[1],p[2]) end
    local player=position(ui.x,ui.z);player.yaw=ui.yaw
    return {markers=markers,road=lines,player=player,north=t("map.n")},table.concat(readings,"\n")
end
