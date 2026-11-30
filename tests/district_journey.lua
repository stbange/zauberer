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

local function exercise()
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
        assert(ui.view().notice:find(Words["history.place."..goal.name],1,true))
        walk_overland(goal.x,goal.z+6.3)
        local hall=L.building(goal)
        walk_door(hall,true)
        assert(s.land.room==goal.id and not s.life.dead and s.trip==1)
        walk_door(hall,false)
        assert(ui.flush())
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The district journey did not finish") end
