-- SPDX-License-Identifier: MIT
local T,R=GreatTower,TowerRooms

local function door_side(r,distance,offset)
    offset=offset or 0
    walk(r.x+r.nx*distance+r.tx*offset,r.z+r.nz*distance+r.tz*offset)
end

local function wait_for_leaf(s,room,target)
    for _=1,90 do
        if R.position(s,room)==target then return end
        tick()
    end
    error(room.id.." stopped while moving")
end

local function open_door(s,room)
    inspect(room.x,room.z,room.id)
    label("do.open_room_door")
    wait_for_leaf(s,room,1)
    choose(-2)
end

local function exercise()
    if room_phase=="setup" then
        local s=Campaign.birth(493,"research","comfort",eng.save,T.version)
        T.arrive(s,5)
        Life.injure(s.life,"strain",120000)
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local r=assert(R.find(s,"infirmary"))
    local bath,privy=assert(R.find(s,"bath_room")),assert(R.find(s,"privy"))
    if room_phase=="enter" then
        door_side(r,-.92)
        assert(not R.contains(r,s.x,s.z))
        face(r.x,r.z)
        eng.input.inject("up",true)
        for _=1,29 do tick() end
        eng.input.inject("up",false)
        assert(not R.contains(r,s.x,s.z) and R.position(s,r)==0)
        door_side(r,-.95)
        inspect(r.x,r.z,r.id);label("do.open_room_door")
        assert(R.position(s,r)>0 and R.position(s,r)<.55)
        wait_for_leaf(s,r,1)
        choose(-2);door_side(r,.63)
        assert(R.contains(r,s.x,s.z) and s.tower.floor==5 and T.height(s)==-94)
        local linen=s.stock.linen
        inspect(4,2,"infirmary");label("do.dress")
        assert(s.stock.linen==linen-1 and Life.supported(s.life));choose(-2)
        inspect(r.x,r.z,r.id);label("do.close_room_door")
        assert(ui.notice==Words["msg.room_door_clear"]);choose(-2)
        door_side(r,.84,1.15)
        inspect(r.x,r.z,r.id);label("do.close_room_door")
        assert(ui.notice==Words["msg.room_door_closing"],ui.notice)
        wait_for_leaf(s,r,0)
        choose(-2);assert(ui.flush())
        assert(eng.save.write("infirmary_pose",Codec.save({x=s.x,z=s.z,yaw=s.yaw})))
    elseif room_phase=="recover" then
        local pose=assert(Codec.load(eng.save.read("infirmary_pose")))
        assert(s.x==pose.x and s.z==pose.z and math.abs(s.yaw-pose.yaw)<.0001)
        assert(R.contains(r,s.x,s.z) and R.position(s,r)==0 and Life.supported(s.life))
        open_door(s,r)
        door_side(r,.63)
        door_side(r,-1.2)
        assert(not R.contains(r,s.x,s.z) and s.tower.floor==5)
        walk(0,0);door_side(bath,-.95)
        assert(not R.visible(s,s.x,s.z,.30,-5,"wash"))
        open_door(s,bath)
        door_side(bath,.63)
        assert(R.contains(bath,s.x,s.z))
        inspect(.30,-5,"wash");label("do.bath_cold");label("do.bath_hot")
        assert(s.tower.bath.cold==.25 and s.tower.bath.hot==.25)
        choose(-2);assert(ui.flush())
        assert(eng.save.write("bath_pose",Codec.save({x=s.x,z=s.z,yaw=s.yaw,water=TowerHouse.bath_temperature(s)})))
    else
        local pose=assert(Codec.load(eng.save.read("bath_pose")))
        assert(s.x==pose.x and s.z==pose.z and math.abs(s.yaw-pose.yaw)<.0001)
        assert(R.position(s,bath)==1 and R.position(s,r)==1 and R.position(s,privy)==0)
        local held=TowerHouse.bath_temperature(s)
        assert(held==pose.water and held>23 and held<24)
        inspect(.30,-5,"wash");label("do.wait")
        local cooled=TowerHouse.bath_temperature(s)
        assert(held-cooled>4 and cooled>TowerHouse.temperature(s,5))
        assert(eng.save.write("bath_temperature",Codec.json({held=held,cooled=cooled})))
        label("do.bath_wash")
        assert(s.tower.bath.waste==.5 and s.tower.bath.cold+s.tower.bath.hot==0)
        choose(-2);door_side(bath,-.95);walk(0,0);door_side(privy,-.95)
        open_door(s,privy);door_side(privy,.63)
        assert(R.contains(privy,s.x,s.z) and not R.contains(bath,s.x,s.z) and ui.flush())
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The infirmary visit did not finish") end
