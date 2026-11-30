-- SPDX-License-Identifier: MIT
-- Continue a proven great-tower experiment through its realm and vow.
local T,L=GreatTower,Overland

local function approach(id,mode)
    local p=RealmArt.points[id]
    walk(150,ui.z);walk(150,p.z);walk(p.x,p.z)
    inspect(p.x,p.z,mode)
end

local function town()
    local s=ui.run
    local home=L.site(s.world,"parish")
    local x,z=home.x-s.land.cx*L.chunk,home.z-s.land.cz*L.chunk
    if (x-ui.x)^2+(z-ui.z)^2>=9 then
        prepare_settlement("parish")
        x,z=home.x-s.land.cx*L.chunk,home.z-s.land.cz*L.chunk
    end
    inspect(x,z,"land_parish")
end

local function crossing(s,axis)
    -- Stage the road approach so the vow fixtures can concentrate on the realm and evidence.
    local route=Trail.frontier(s.world,axis)
    L.place(s,unpack(route.entry))
    ui.x,ui.z=s.x,s.z
    walk_overland(route.record[1]+route.dx,route.record[2]+route.dz)
    assert(s.field.kind=="frontier",ui.notice)
    inspect(route.record[1]-s.land.cx*L.chunk,route.record[2]-s.land.cz*L.chunk,"r_record")
    local text=ui.view().body
    label("do.inspect_sky");choose(-2)
    walk_overland(route.gate[1]-route.dx*1.2,route.gate[2]-route.dz*1.2)
    inspect(route.gate[1]-s.land.cx*L.chunk,route.gate[2]-s.land.cz*L.chunk,"r_gate")
    if axis=="heaven" then label("do.offer")
    elseif axis=="order" then
        label("loc.gate_signs")
        for _,sign in ipairs(World.glyphs) do
            if text:find(Words["part."..sign],1,true) then label("part."..sign);break end
        end
        while not text:find(Words["bearing."..s.field.bearing],1,true) do label("do.gate_turn") end
    elseif axis=="mundane" then label("do.hand_release") end
    label("do.enter_gate");assert(s.field.kind=="realm",ui.notice)
    approach("record","r_record");label("do.inspect_sky");label("do.take_proof")
    if axis=="order" then
        label("do.history_seal");label("faith.copy.order")
        assert(Traditions.read(s,"order").root=="order")
    end
    choose(-2)
    if axis=="hell" and s.world.vow=="rescue" then
        for level=1,3 do
            approach("threshold","r_gate");label("do.open_hell_stair")
            assert(s.field.level==level-1 and Hell.open(s,level-1),ui.notice)
            choose(-2)
            local passage=Hell.passage(level-1)
            walk(Hell.x,ui.z);walk(Hell.x,(passage.upper+passage.lower)*.5)
            assert(Hell.on_stair(s) and s.field.level==level-1)
            walk(Hell.x,passage.lower-.55)
            assert(s.field.level==level and not Hell.on_stair(s))
            if level==2 then
                approach("record","r_record")
                local mark=ui.view().body
                for i,glyph in ipairs(World.glyphs) do
                    local named=string.format(Words["passage.impression"],Words["part."..glyph])
                    if mark:find(named,1,true) then choose(i);break end
                end
                assert(s.field.imprint);choose(-2)
            end
        end
        approach("threshold","r_gate");label("loc.travellers")
        local memory=ui.view().body
        for i=1,4 do
            if memory:find(Words["kin."..i],1,true) then label("kin."..i);break end
        end
        assert(s.field.companion)
        choose(-2);choose(-2)
        while s.field.level>0 do
            local level=s.field.level
            local passage=Hell.passage(level-1)
            approach("entrance","r_entry");choose(-2)
            walk(Hell.x,ui.z);walk(Hell.x,passage.upper+.55)
            assert(s.field.level==level-1 and not Hell.on_stair(s))
        end
    end
    approach("entrance","r_entry");label("do.leave_realm")
    assert(L.active(s) and s.field.walkable and s.field.evidence[axis] and not s.life.dead)
    prepare_settlement("parish")
end

local function exercise()
    local s=assert(ui.run)
    assert(s.discoveries.circle and s.tools.anchor)
    if s.world.vow=="defend" then
        prepare_floor(GreatTower.stillhouse)
        walk(1.62,-.55);inspect(3.04,-1.3,"bench")
        label("do.charge");assert(ui.notice==Words["msg.charged"],ui.notice);choose(-2)
    end
    prepare_floor(GreatTower.foot)
    walk(0,16);walk_gate(true)
    prepare_settlement("parish")
    local g=L.poi(s,"custodian")
    walk(g.x,g.z+1.2);inspect(g.x,g.z,"custodian")
    label("do.trade");label("loc.delegation");label("do.petition");choose(-2);choose(-2)
    local home=L.site(s.world,"parish")
    walk(home.x-s.land.cx*L.chunk,home.z-s.land.cz*L.chunk+1)
    town();label("loc.satchel");label("do.coat")
    for _=1,4 do label("do.pack_water") end
    choose(-2)
    local paths={rescue={"hell"},rule={"order","mundane"},defend={"heaven","hell"}}
    for _,axis in ipairs(paths[s.world.vow]) do crossing(s,axis) end
    town();label("loc.delegation")
    if s.world.vow=="rule" then
        label("do.council")
        for _=1,3 do label("do.watch") end
        label("do.council")
    elseif s.world.vow=="defend" then
        label("do.ward");assert(s.field.wards==1,ui.notice)
        label("do.watch");assert(s.field.wards==3,ui.notice)
    end
    label("do.fulfil");assert(s.field.won and s.civil.vow_complete and ui.mode=="victory",ui.notice)
    label("do.continue")
    prepare_settlement("gate")
    walk_gate(false)
    assert(T.inside(s) and s.tower.floor==T.foot and not s.life.dead)
    local evidence={vow=s.world.vow,witness=s.civil.vow_complete.witness,event=s.civil.vow_complete.event,
        field=s.field.evidence,estate=s.tower.floor}
    assert(eng.save.write("expanded_ending",Codec.json(evidence)))
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The expansion vow is incomplete") end
