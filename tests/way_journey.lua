-- Two ways to hear the same 5.2 km Hell road. The player reads the parish's own winter waybill.
local function winter_yard()
    local k=TowerArt.landmarks.custodian
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3)
    walk(.1,-24.4);walk(.1,k.z+.8);walk(k.x,k.z+.8)
    return k
end
local function go_in()
    local k=TowerArt.landmarks.custodian
    walk(.1,k.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
    inspect(0,5.9,"entrance");label("do.stair_up")
end
local function midway()
    for i=23,12,-1 do walk(Stair.point(i*Stair.turn/24)) end
    inspect(Waypact.x,Waypact.z,"way_altar")
end
local function photo(id)
    if not way_images then return end
    local s=ui.run;assert(ui.flush())
    assert(eng.save.write("way_image_"..id,eng.save.read(s.rev%2==0 and "living_b" or "living_a")))
end
local function paper()
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("loc.satchel")
    label("do.pack_water");label("do.pack_food");choose(-2);inspect(0,3.78,"door");label("do.depart")
    local k=winter_yard();inspect(k.x,k.z,"custodian");label("do.trade");label("loc.patternbook");label("loc.waybill")
    local body=ui.view().body;local learned={order={}}
    local marks=assert(body:match("this order%. (.-)%. Turn the arrow"),body)
    for token in marks:gmatch("[^/]+") do
        for _,v in ipairs(Waypact.tokens) do if token:find(Words["way.token."..v],1,true) then learned.order[#learned.order+1]=v end end
    end
    for i=1,4 do
        if body:find("towards "..Words["bearing."..i]..".",1,true) then learned.bearing=i end
        if body:find("Address the "..Words["spirit."..i],1,true) then learned.name=i end
    end
    learned.art=learned.name and "summon" or "ritual"
    for _,v in ipairs(World.glyphs) do if body:find("sign "..Words["part."..v],1,true) then learned.mark=v end end
    assert(#learned.order==3 and learned.bearing and (learned.name or learned.mark),body)
    label("do.way_copy");assert(eng.save.write("compact_clues",Codec.save(learned)))
    choose(-2);choose(-2);choose(-2);choose(-2);go_in();midway();choose(-2);assert(ui.flush())
end

local function terms()
    local s=ui.run;local c=assert(Codec.load(eng.save.read("compact_clues")))
    inspect(Waypact.x,Waypact.z,"way_altar")
    label("loc.way_method");label("discipline."..c.art)
    label("loc.way_clause");label(c.name and "spirit."..c.name or "part."..c.mark)
    label("loc.way_bearing");label("bearing."..c.bearing)
    for seat=1,3 do choose(seat);label("way.token."..c.order[seat]) end
    label("loc.way_terms");label("loc.way_route");label("frontier.hell");choose(-2)
    local item=c.art=="summon" and "grain" or "chalk";local start=s.stock[item]
    label("do.way_call");assert(s.waypact.answered and s.stock[item]==start-1)
    label("do.way_call");assert(s.stock[item]==start-1);photo("audience")
    if way_leg=="audience" then choose(-2);assert(ui.flush());return end
    label("loc.way_terms");label("do.way_sign");assert(s.waypact.bond.remaining==21590)
    choose(-2);choose(-2);assert(ui.flush())
end

local function crossing()
    local s=ui.run
    local c=s.waypact;assert(c.bond and c.bond.axis=="hell")
    if way_control then
        inspect(Waypact.x,Waypact.z,"way_altar");label("loc.way_terms");label("do.way_release")
        assert(not c.bond and c.last.refund>21550);choose(-2);choose(-2)
    end
    for i=13,24 do walk(Stair.point(math.min(Stair.turn-.1,i*Stair.turn/24))) end
    inspect(0,3.68,"lower_stair");label("do.stair_yard")
    winter_yard()
    local k=TowerArt.landmarks.custodian;walk(.1,k.z+.8);walk(-.5,-40);walk(-.5,-56)
    local p=TowerArt.landmarks.specimen;walk(p.x,p.z)
    photo("outdoors")
    inspect(p.x,p.z,"specimen");label("loc.routes")
    local option=ui.view().options[2];assert(option:find("5.2",1,true),option)
    assert(ui.choose(2));assert(s.pending and s.field.passage and s.field.passage.elapsed>0)
    assert((s.field.passage.guarded or false)==not way_control)
    assert(ui.flush())
end

local function finish()
    local s=ui.run;local c=s.waypact
    while s.pending do tick() end
    local leg=s.field.last_leg
    assert(leg and leg.axis=="hell" and s.field.visited.hell and math.abs(leg.distance-5.2)<.000001)
    if way_control then assert(s.life.wound=="strain" and c.last.reason=="way_released" and c.uses==0)
    else assert(not s.life.wound and c.last.reason=="way_kept" and c.uses==1) end
    assert(not c.bond and c.last.taken+c.last.refund==21600)
    local row={id=s.id,art=Waypact.law(s).art,axis=leg.axis,metres=math.floor(leg.distance*1000+.5),
        wounded=s.life.wound=="strain",uses=c.uses,paid_joules=math.floor(c.last.taken+.5),
        returned_joules=math.floor(c.last.refund+.5),water_grams=math.floor(leg.water_g+.5),food_grams=math.floor(leg.food_g+.5)}
    if not way_control then
        local home=RealmArt.points.entrance
        inspect(home.x,home.z,"r_entry");label("do.valley")
        assert(s.life.wound=="strain" and c.uses==1 and not s.field.last_leg.guarded)
        row.return_strain=true
    end
    assert(eng.save.write("way_result",Codec.json(row)))
end
local function test()
    if way_leg=="paper" then paper() elseif way_leg=="terms" or way_leg=="audience" then terms()
    elseif way_leg=="road" then crossing() else finish() end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(test,f) end
function playtest_verify() assert(game.state.playtest_done,"Unfinished road compact") end
