-- SPDX-License-Identifier: MIT
local L=Overland
local boundary=65536

local function select_district(site)
    local s=ui.run
    local x,z=L.position(s)
    local seconds=s.life.seconds
    local title=string.format(Words["land.district_destination"],Words["history.place."..site.name],site.dx,site.dz)
    choose(-8);label("loc.land_routes")
    for i,option in ipairs(ui.view().options) do
        if option==title then choose(i);break end
    end
    local xx,zz=L.position(s)
    assert(xx==x and zz==z and seconds==s.life.seconds)
    assert(ui.mode=="walk" and ui.land_destination.id==site.id and ui.land_destination.survey)
    assert(ui.view().notice:find(title,1,true))
    return ui.land_destination.survey
end

local function district_hall(s,site)
    assert(ui.view().notice:find(Words["history.place."..site.name],1,true))
    walk_overland(site.x,site.z+6.3)
    local hall=L.building(site)
    walk_door(hall,true)
    assert(s.land.room==site.id and not s.life.dead and s.trip==1)
    walk_door(hall,false)
    assert(ui.flush())
end

local function corner()
    if district_phase=="setup" then
        local s=Campaign.birth(41,"research","comfort",eng.save,GreatTower.version)
        local start=assert(L.district_at(s.world,15,-17))
        L.enter(s);L.place(s,start.x,start.z)
        s.life.seconds=12600;s.life.coat=true;s.field.coat=true
        s.life.hydration,s.life.nutrition=1,1
        assert(start.region.x==0 and start.region.z==-2 and Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local east=district_phase=="east"
    local destination=assert(L.district_at(s.world,16,east and -17 or -16))
    if not east then
        local previous=assert(Codec.load(eng.save.read("corner_pose")))
        local x,z=L.position(s)
        assert(x==previous.x and z==previous.z and math.abs(s.yaw-previous.yaw)<.0001)
        assert(s.life.seconds==previous.time and x>boundary and z< -boundary)
    end
    local route=select_district(destination)
    local metres=0
    for i=2,#route do
        local a,b=route[i-1],route[i]
        metres=metres+math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)
        walk_overland(unpack(b))
    end
    local x,z=L.position(s)
    assert(x>boundary and (east and z< -boundary or not east and z> -boundary))
    district_hall(s,destination)
    x,z=L.position(s)
    if east then
        assert(eng.save.write("corner_pose",Codec.save({x=x,z=z,yaw=s.yaw,time=s.life.seconds,metres=metres})))
    else
        local previous=Codec.load(eng.save.read("corner_pose"))
        assert(s.life.seconds>previous.time and previous.metres+metres>10000)
        assert(eng.save.write("corner_walk",Codec.json({metres=math.floor(previous.metres+metres+.5),
            x=math.floor(x),z=math.floor(z),time=math.floor(s.life.seconds)})))
    end
end

local function exercise()
    if district_corner then return corner() end
    if district_phase=="setup" then
        local s=Campaign.birth(52,"research","comfort",eng.save,GreatTower.version)
        local a=assert(L.district_at(s.world,15,-7))
        L.enter(s);L.place(s,a.x,a.z)
        s.life.seconds=12600;s.life.coat=true;s.field.coat=true
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local goal=assert(L.district_at(s.world,16,-7))
    if district_phase=="out" then
        local route=select_district(goal)
        assert(#route==4)
        local a,b=route[2],route[3]
        assert(a[1]<boundary and b[1]>boundary)
        walk_overland(unpack(a))
        local x=boundary+7
        local z=a[2]+(b[2]-a[2])*(x-a[1])/(b[1]-a[1])
        walk_overland(x,z)
        local hold_x,hold_z=L.position(s)
        assert(math.floor(hold_x/L.region)==1 and not s.life.dead)
        assert(ui.flush())
        assert(eng.save.write("district_pose",Codec.save({x=hold_x,z=hold_z,yaw=ui.yaw,time=s.life.seconds})))
    else
        local pose=assert(Codec.load(eng.save.read("district_pose")))
        local x,z=L.position(s)
        assert(x==pose.x and z==pose.z and math.abs(ui.yaw-pose.yaw)<.0001 and s.life.seconds==pose.time)
        local route=select_district(goal)
        for i=2,#route do walk_overland(unpack(route[i])) end
        district_hall(s,goal)
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The district journey did not finish") end
