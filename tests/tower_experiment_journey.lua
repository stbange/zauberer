-- SPDX-License-Identifier: MIT
-- Read two actual clues, borrow an instrument and work across the dedicated floors.
local T,L=GreatTower,Overland

local function route(floor)
    prepare_floor(floor)
    assert(ui.mode=="walk" and ui.run.tower.floor==floor)
end

local function components()
    local text=ui.view().body
    local found={}
    local choices={word=World.words,gesture=World.gestures,focus=World.patterns,ingredient=World.materials}
    for class,items in pairs(choices) do
        for _,part in ipairs(items) do
            local p=text:find(Words["class."..class].." · "..Words["part."..part],1,true)
            if p then found[#found+1]={pos=p,class=class,part=part} end
        end
    end
    table.sort(found,function(a,b) return a.pos<b.pos end)
    assert(#found==2,text)
    return found
end

local function cast_pair(pair)
    for _,part in ipairs(pair) do label("class."..part.class);label("part."..part.part) end
end

local function receiver(s)
    local x,z=ui.x,ui.z
    label("loc.gauge")
    assert(ui.view().body:find(Words["tower.inspection_reach"],1,true))
    local bx,_,bz=eng.camera.get()
    assert(math.abs(bx-x)<.001 and math.abs(bz-z)<.001)
    choose(-2);choose(-2);choose(-2)

    walk(1.86,-1.43);tick()
    inspect(3.04,-1.3,"bench");label("loc.alchemy")
    local yaw,seconds=ui.yaw,s.life.seconds
    x,z=ui.x,ui.z
    label("loc.gauge")
    assert(not ui.view().body:find(Words["tower.inspection_reach"],1,true))
    local start=eng.camera.get()
    local ex,ey,ez=InstrumentArt.receiver_view(s.batch.receiver,T.base(T.stillhouse))
    assert(math.abs(start-x)<.03 and math.abs(start-ex)>.4)
    for _=1,6 do tick() end
    local middle=eng.camera.get()
    assert(middle>start+.02 and middle<ex-.02)
    for _=1,19 do tick() end
    local rx,ry,rz=eng.camera.get()
    assert(math.abs(rx-ex)<.002 and math.abs(ry-ey)<.002 and math.abs(rz-ez)<.002)
    assert(ui.x==x and ui.z==z and ui.yaw==yaw and s.life.seconds==seconds)
    choose(-2)
    assert(math.abs(eng.camera.get()-ex)<.03)
    for _=1,25 do tick() end
    assert(math.abs(eng.camera.get()-x)<.002 and s.life.seconds==seconds)
end

local function exercise()
    choose(-1);label("vow."..(expansion_vow or "research")..".token");label("price.comfort.name");label("do.vow_tower")
    local s=ui.run
    route(13)
    walk(1.85,2);walk(1.85,-2.65);walk(.9,-2.65)
    inspect(0,-4,"folio");local first=components();label("do.quote");choose(-2)
    walk(1.71,-1.5);inspect(3.04,-1.3,"plate");local last=components();label("do.quote");choose(-2)
    route(12)
    walk(1.8,-2.0);inspect(3.04,-1.3,"spell")
    local seconds=s.life.seconds
    cast_pair(first);cast_pair(last)
    assert(s.life.seconds==seconds)
    label("do.cast")
    assert(s.discoveries.cast,ui.notice)
    choose(-2)
    route(T.foot)
    walk(0,16);walk_gate(true)
    prepare_settlement("parish");assert(L.active(s))
    local keeper=L.poi(s,"custodian")
    walk(keeper.x,keeper.z+1.2);inspect(keeper.x,keeper.z,"custodian")
    label("do.borrow");assert(s.tools.condenser and s.loan_record)
    label("loc.register");local tracing=ui.view().body;label("do.quote")
    assert(s.copied.register)
    choose(-2);choose(-2)
    prepare_settlement("gate")
    walk_gate(false)
    route(6)
    walk(-1.8,-.65);inspect(-3.2,-.7,"lab_fire");label("do.wood");label("do.light");choose(-2)
    walk(1.62,-.55);inspect(3.04,-1.3,"bench");label("loc.alchemy")
    receiver(s)
    local law=s.world.laws[2]
    for _,material in ipairs(law.order) do
        assert(tracing:find(Words["part."..material],1,true));label("loc.samples")
        for i,value in ipairs(World.materials) do if value==material then choose(i*2);break end end
    end
    label("do.prime");label("do.connect");label("do.collect");label("do.swap");label("do.collect")
    label("do.mix"..law.fraction)
    for _=1,law.turns do label("do.shake") end
    label("do.redistil");assert(s.discoveries.alchemy,ui.notice)
    local yield=s.batch.yield
    choose(-2);label("do.use_distillate");assert(s.tools.anchor);choose(-2)
    route(T.hall)
    walk(0,1);inspect(0,0,"floor_circle");label("loc.circle")
    local ritual=s.world.laws[3]
    for i,glyph in ipairs(ritual.sockets) do
        assert(tracing:find(Words["part."..glyph],1,true));choose(i);label("part."..glyph)
    end
    if ritual.geometry.compass then while s.facing~=ritual.facing do choose(4) end end
    label("loc.slate")
    if ritual.geometry.hand<0 then label("do.slate_mirror") end
    for i=1,3 do
        choose(i)
        if ritual.geometry.radius~=400 then
            label(ritual.geometry.radius<400 and "do.slate_inner" or "do.slate_outer")
        end
        if ritual.geometry.arrows[i]<0 or i==2 then label("do.slate_reverse") end
        if i==2 and ritual.geometry.arrows[i]<0 then label("do.slate_reverse") end
        choose(-2)
    end
    choose(-2);label("do.ritual")
    assert(not s.discoveries.circle and ui.notice==Words["msg.direction_2"],ui.notice)
    label("loc.slate");choose(2);label("do.slate_reverse");choose(-2);choose(-2)
    label("do.ritual");assert(s.discoveries.circle and s.slate.impression==6,ui.notice)
    assert(eng.save.write("tower_experiment",Codec.json({seed=s.world.seed,grams=math.floor(yield*1000+.5),
        margin=s.slate.impression,minutes=math.floor(s.life.seconds/60),loan=s.loan_record.owner})))
    assert(ui.flush());game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The tower experiment is incomplete") end
