-- SPDX-License-Identifier: MIT
local L,T=Overland,GreatTower

local function tower(i)
    choose(-8);label("loc.tower_index");label("floor."..T.floors[i][1])
    assert(T.inside(ui.run) and ui.run.tower.floor==i)
end

local function road(id)
    choose(-8);label("loc.land_routes");label("loc.land_"..id)
    local scene=L.site(ui.run.world,id)
    local x,z=L.position(ui.run)
    assert(ui.mode=="walk" and x==scene.x and z==scene.z,ui.notice)
end

local function local_point(x,z)
    return x-ui.run.land.cx*L.chunk,z-ui.run.land.cz*L.chunk
end

local function office(place,kind,enter)
    local site=L.site(ui.run.world,place)
    local ward=Wards.at(site,kind)
    local mode="land_ward_"..kind
    if enter then
        local dx,dz=ward.x-site.x,ward.z-site.z
        local d=math.sqrt(dx*dx+dz*dz)
        local gx,gz=ward.x-dx/d,ward.z-dz/d
        local start=frame
        while true do
            local x,z=local_point(gx,gz)
            if (ui.x-x)^2+(ui.z-z)^2<.075^2 then break end
            assert(frame-start<4500,"The approach to "..place.." "..kind.." is blocked")
            face(x,z);eng.input.inject("up",true);tick()
        end
        eng.input.inject("up",false)
        local wx,wz=local_point(ward.x,ward.z)
        inspect(wx,wz,mode);label("do.land_ward")
        local ax,az=local_point(ward.x,ward.z-1.75)
        walk(ax,az)
    end
    local tx,tz=local_point(ward.x,ward.z-3)
    inspect(tx,tz,mode)
    return ward
end

local function leave(ward)
    choose(-2)
    local x,z=local_point(ward.x,ward.z+3.15)
    walk(x,z);inspect(x,z+.85,"land_hall_exit");label("do.land_hall_exit")
end

local function exercise()
    local s=assert(ui.run)
    assert(s.civil.reproduction and s.field.won)
    if assembly_phase=="dispatch" then
        tower(T.kitchen)
        walk(-1.8,-.66);inspect(-3.2,-.7,"hearth");label("do.wood");label("do.light");choose(-2)
        walk(-.9,2.20);inspect(-2.6,2.25,"pantry");label("do.grain");label("do.wait");label("do.wait")
        label("do.eat");label("do.drink");label("do.drink");choose(-2)
        tower(T.foot)
        walk(0,16);inspect(0,17,"tower_gate");label("do.land_walk")
        road("capital")
        local site=L.site(s.world,"capital")
        local x,z=local_point(site.x,site.z)
        inspect(x,z,"land_capital")
        label("do.history_palace");label("do.history_petition")
        label("do.history_province_paid");assert(s.civil.cargo and s.civil.cargo.paid,ui.notice);choose(-2)
        local court=office("capital","court",true)
        label("do.history_assembly_call");label("do.history_assembly_seal")
        assert(ui.notice==Words["msg.history_assembly_wait"])
        leave(court);road("market")
        office("market","guild",true)
        label("do.history_assembly_market_regency")
        assert(ui.notice==Words["msg.history_assembly_need_wagon"])
        while s.civil.cargo do label("do.wait") end
        local treasury=s.civil.supply.capital
        local silver=treasury.credit
        label("do.history_assembly_market_regency")
        local vote=assert(s.civil.assembly.votes.market)
        assert(vote.choice=="regency" and not vote.arrived and treasury.credit==silver)
    else
        local open=assert(s.civil.assembly)
        local vote=assert(open.votes.market)
        assert(not vote.arrived and s.life.seconds<vote.eta)
        local purse=s.civil.supply.market.credit
        local guild=office("market","guild",false)
        label("loc.satchel");label("do.drink");choose(-2)
        leave(guild);road("capital")
        office("capital","court",true)
        while not vote.arrived do label("do.wait") end
        label("do.history_assembly_seal")
        assert(open.result=="regency" and s.civil.regency.ruler==s.world.civilization.houses.crown,ui.notice)
        assert(vote.arrived==vote.eta and s.civil.supply.market.credit==purse)
        assert(eng.save.write("charter_assembly",Codec.json({winner=open.result,ruler=s.civil.regency.ruler,
            grain=s.civil.receipts[1].kg,wait=vote.arrived-vote.dispatched,keeper=vote.keeper})))
    end
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The assize journey is incomplete") end
