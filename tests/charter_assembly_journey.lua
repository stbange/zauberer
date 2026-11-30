-- SPDX-License-Identifier: MIT
local L,T=Overland,GreatTower

local function tower(i)
    prepare_floor(i)
    assert(T.inside(ui.run) and ui.run.tower.floor==i)
end

local function road(id)
    prepare_settlement(id)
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
    local building=L.building(site,ward)
    local mode="land_ward_"..kind
    if enter then
        walk_door(building,true)
        walk_overland(L.room_point(ui.run,0,-1.75))
    end
    local tx,tz=local_point(L.room_point(ui.run,0,-3))
    inspect(tx,tz,mode)
    return building
end

local function leave(building)
    choose(-2)
    walk_door(building,false)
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
        walk(0,16);walk_gate(true)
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
