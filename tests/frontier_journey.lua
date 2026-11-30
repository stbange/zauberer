-- SPDX-License-Identifier: MIT
local L=Overland
local axis=frontier_axis or "mundane"
local index
for i,kind in ipairs(Atlas.axes) do if kind==axis then index=i;break end end

local function read_gate(s,route)
    local text
    if axis=="order" or axis=="chaos" then
        walk_overland(route.record[1]+route.dx,route.record[2]+route.dz)
        inspect(route.record[1]-s.land.cx*L.chunk,route.record[2]-s.land.cz*L.chunk,"r_record")
        label("do.inspect_sky")
        text=ui.view().body
        choose(-2)
    end
    walk_overland(route.gate[1]-route.dx*1.25,route.gate[2]-route.dz*1.25)
    assert(L.active(s) and s.field.walkable and s.field.visited[axis])
    inspect(route.gate[1]-s.land.cx*L.chunk,route.gate[2]-s.land.cz*L.chunk,"r_gate")
    if axis=="mundane" then
        label("do.enter_gate");assert(s.field.kind=="frontier")
        label("do.hand_release")
    elseif axis=="heaven" then label("do.offer")
    elseif axis=="order" or axis=="chaos" then
        if axis=="order" then
            label("loc.gate_signs")
            for _,glyph in ipairs(World.glyphs) do
                if text:find(Words["part."..glyph],1,true) then label("part."..glyph);break end
            end
        end
        for _=1,3 do
            if text:find(Words["bearing."..s.field.bearing],1,true) then break end
            label("do.gate_turn")
        end
    end
end

local function exercise()
    if frontier_phase=="setup" then
        local s=Campaign.birth(493,"rule","comfort",eng.save,GreatTower.version)
        local parish=L.site(s.world,"parish")
        L.enter(s);L.place(s,parish.x,parish.z)
        s.life.seconds=12600;s.life.coat=true;s.field.coat=true
        -- These walks begin after the tower trials that earn the seal and the proven heat spell.
        s.field.seal=axis=="hell"
        s.discoveries.cast=axis=="magic" or nil
        assert(Campaign.persist(s,eng.save))
        return
    end
    local s=assert(ui.run)
    local route=Trail.frontier(s.world,axis)
    if frontier_phase=="out" then
        local x,z=L.position(s)
        local time=s.life.seconds
        choose(-8);label("loc.land_routes");label("loc.routes");label("loc.scout_routes");choose(index)
        local dx,dz=L.position(s)
        assert(x==dx and z==dz and time==s.life.seconds and s.field.kind=="valley")
        assert(ui.view().notice:find(Words["frontier."..axis],1,true))
        walk_overland(unpack(route.points[2]))
        walk_overland(unpack(route.points[3]))
        inspect(route.station[1]-s.land.cx*L.chunk,route.station[2]-s.land.cz*L.chunk,"frontier_cairn")
        label("do.observe_staff")
        assert(s.field.sun_forecast.axis==axis and s.field.sun_forecast.time>s.life.seconds)
        label("loc.routes");choose(index)
        read_gate(s,route)
        local wx,wz=L.position(s)
        local pose={x=wx,z=wz,yaw=ui.yaw,pitch=ui.pitch}
        label("do.enter_gate")
        assert(s.field.kind=="realm" and not L.active(s) and s.field.portal_return.x==wx)
        assert(eng.save.write("frontier_pose",Codec.save(pose)))
    else
        local pose=assert(Codec.load(eng.save.read("frontier_pose")))
        assert(s.field.kind=="realm" and s.field.portal_return.x==pose.x)
        local exit=RealmArt.points.entrance
        inspect(exit.x,exit.z,"r_entry");label("do.leave_realm")
        local x,z=L.position(s)
        assert(s.field.kind=="frontier" and s.field.walkable and x==pose.x and z==pose.z)
        assert(math.abs(ui.yaw-pose.yaw)<.0001 and math.abs(ui.pitch-pose.pitch)<.0001)
        walk_overland(route.entry[1]+route.dx*1.1,route.entry[2]+route.dz*1.1)
        inspect(route.entry[1]-s.land.cx*L.chunk,route.entry[2]-s.land.cz*L.chunk,"r_entry")
        label("do.frontier_home")
        assert(ui.view().notice:find(Words["loc.land_parish"],1,true))
        walk_overland(route.gate[1]-route.dx*72,route.gate[2]-route.dz*72)
        assert(s.field.kind=="valley" and not s.field.walkable and s.field.visited[axis])
        if frontier_round_trip then
            for i=#route.points-1,1,-1 do walk_overland(unpack(route.points[i])) end
        end
        assert(not s.life.dead and ui.flush())
    end
end

function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The frontier journey did not finish") end
