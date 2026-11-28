-- Walk the helix using normal first-person movement, then use the same cistern as the pump.
local X,Z=Stair.x,Stair.z
local function around(first,last)
    local step=first<last and 1 or -1
    for i=first,last,step do
        local a=math.max(.10,math.min(Stair.turn-.10,i*Stair.turn/24))
        walk(Stair.point(a))
    end
end

local function photo(id)
    if not stair_images then return end
    assert(ui.flush());local s=ui.run
    local bytes=assert(eng.save.read(s.rev%2==0 and "living_b" or "living_a"))
    assert(eng.save.write("stair_"..id,bytes))
end

local function store(id,value) assert(eng.save.write(id,Codec.save(value))) end
local function read(id) return assert(Codec.load(eng.save.read(id))) end

local function exercise()
    local s=ui.run;local h=s.hoist
    if stair_leg=="descend" then
        walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.stair_down")
        assert(s.stair and not s.outside and Stair.floor(s.stair.angle)==0)
        local baseline={water=s.stock.water,trip=s.trip};store("stair_baseline",baseline)
        around(1,12);assert(math.abs(Stair.floor(s.stair.angle)+4)<.06)
        local elapsed=s.life.seconds;choose(-8)
        local map=ui.view().map;assert(#map.road==41 and #map.markers==0)
        for i=1,30 do tick() end
        assert(elapsed==s.life.seconds);choose(-2);photo("half")
        store("stair_midway",{angle=s.stair.angle,x=ui.x,z=ui.z})
    elseif stair_leg=="find_windlass" then
        around(13,24);face(X,Z+1.55);assert(ui.view().options[1]==Words["open.well_hoist"])
    elseif stair_leg=="draw" then
        local mid=read("stair_midway");assert(s.stair.angle==mid.angle and ui.x==mid.x and ui.z==mid.z)
        around(11,10);assert(Stair.floor(s.stair.angle)>-3.4)
        around(11,24);assert(Stair.floor(s.stair.angle)==-8)
        inspect(X,Z+1.55,"well_hoist")
        label("do.hoist_single");label("do.hoist_fill")
        assert(math.abs(h.water-1)<1e-7 and h.height==0)
        local single=Stair.force(h);label("do.hoist_double")
        assert(math.abs(Stair.force(h)*2-single)<1e-7)
        for i=1,4 do label("do.hoist_haul") end
        assert(h.height==4 and h.rope==8);photo("loaded");choose(-2)
        inspect(X,Z+3.68,"lower_stair");label("do.stair_yard")
        assert(s.outside and not s.stair and s.trip==read("stair_baseline").trip+1)
        inspect(0,5.9,"entrance");label("do.stair_up")
        assert(not s.outside and s.stair.from_yard and Stair.floor(s.stair.angle)==-8)
        inspect(X,Z+3.68,"lower_stair");label("do.stair_yard")
        assert(s.trip==read("stair_baseline").trip+1)
        inspect(0,5.9,"entrance");label("do.stair_up")
        around(23,12);assert(math.abs(Stair.floor(s.stair.angle)+4)<.06)
        store("stair_raised",{work=h.work,water=h.water})
    else
        local mid=read("stair_raised");assert(h.height==4 and h.work==mid.work and h.water==mid.water)
        around(11,0);assert(Stair.floor(s.stair.angle)==0)
        inspect(X,Z+1.55,"well_hoist");label("do.hoist_empty");assert(h.water==1)
        for i=1,4 do label("do.hoist_haul") end
        assert(h.height==8);photo("crown")
        label("do.hoist_empty");label("do.hoist_empty")
        local baseline=read("stair_baseline")
        assert(h.delivered==1 and h.water==0 and math.abs(s.stock.water-baseline.water-1)<.0001)
        label("do.hoist_lower");assert(h.height==7)
        local result={id=s.id,steps=Stair.steps,height_mm=8000,sheave_falls=h.falls,line_mm=h.rope*1000,
            work_millijoules=math.floor(1000*h.work+.5),water_grams=math.floor(h.delivered*1000+.5),
            total_trips=s.trip-baseline.trip,wrist_force_millinewtons=math.floor(1000*(Stair.empty_kg+1)*9.80665/(.8*2)+.5)}
        choose(-2);inspect(X,Z+3.68,"upper_stair");label("do.stair_room")
        assert(not s.stair and not s.outside and s.z==2.95)
        assert(eng.save.write("stair_outcome",Codec.json(result)))
    end
    assert(ui.flush());game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The tower's water delivery is incomplete") end
