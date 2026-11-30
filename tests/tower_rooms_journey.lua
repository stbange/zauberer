-- SPDX-License-Identifier: MIT
local T,R=GreatTower,TowerRooms

local function exercise()
    if room_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,T.version)
        T.arrive(s,5)
        Life.injure(s.life,"strain",120000)
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local r=assert(R.plan(s))
    local function walk_door_side(distance,offset)
        offset=offset or 0
        walk(r.x+r.nx*distance+r.tx*offset,r.z+r.nz*distance+r.tz*offset)
    end
    local function wait_for_leaf(target)
        for _=1,90 do
            if R.position(s,r)==target then return end
            tick()
        end
        error("The infirmary door stopped while moving")
    end
    if room_phase=="enter" then
        walk_door_side(-.92)
        assert(not R.contains(r,s.x,s.z))
        face(r.x,r.z)
        eng.input.inject("up",true)
        for _=1,29 do tick() end
        eng.input.inject("up",false)
        assert(not R.contains(r,s.x,s.z) and R.position(s,r)==0)
        walk_door_side(-.95)
        inspect(r.x,r.z,r.id);label("do.open_room_door")
        assert(R.position(s,r)>0 and R.position(s,r)<.55)
        wait_for_leaf(1)
        choose(-2);walk_door_side(.63)
        assert(R.contains(r,s.x,s.z) and s.tower.floor==5 and T.height(s)==-94)
        local linen=s.stock.linen
        inspect(4,2,"infirmary");label("do.dress")
        assert(s.stock.linen==linen-1 and Life.supported(s.life));choose(-2)
        inspect(r.x,r.z,r.id);label("do.close_room_door")
        assert(ui.notice==Words["msg.room_door_clear"]);choose(-2)
        walk_door_side(.84,1.15)
        inspect(r.x,r.z,r.id);label("do.close_room_door")
        assert(ui.notice==Words["msg.room_door_closing"],ui.notice)
        wait_for_leaf(0)
        choose(-2);assert(ui.flush())
        assert(eng.save.write("infirmary_pose",Codec.save({x=s.x,z=s.z,yaw=s.yaw})))
    else
        local pose=assert(Codec.load(eng.save.read("infirmary_pose")))
        assert(s.x==pose.x and s.z==pose.z and math.abs(s.yaw-pose.yaw)<.0001)
        assert(R.contains(r,s.x,s.z) and R.position(s,r)==0 and Life.supported(s.life))
        inspect(r.x,r.z,r.id);label("do.open_room_door")
        wait_for_leaf(1)
        choose(-2)
        walk_door_side(.63)
        walk_door_side(-1.2)
        assert(not R.contains(r,s.x,s.z) and s.tower.floor==5 and ui.flush())
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The infirmary visit did not finish") end
