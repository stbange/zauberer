-- Branch the same ordinary post-expedition checkpoint at the hearth regulator.
local ui=Interface
local frame,task
local function tick() coroutine.yield() end
local function choose(i)
    assert(ui.choose(i),tostring(i).." in "..ui.mode);tick()
    while ui.run.pending do tick() end
end
local function label(key)
    local wanted=assert(Words[key],key)
    for i,v in ipairs(ui.view().options) do if v==wanted then choose(i);return end end
    error("Missing "..key.." in "..ui.mode)
end
local function face(x,z) ui.look(ui.yaw-math.deg(math.atan2(ui.x-x,ui.z-z)),0) end
local function walk(x,z)
    local start=frame
    while (ui.x-x)^2+(ui.z-z)^2>.075^2 do
        assert(frame-start<850,"Blocked toward the bed");face(x,z);eng.input.inject("up",true);tick()
    end
    eng.input.inject("up",false)
end
local function exercise()
    local s=ui.run
    assert(s and s.discoveries.circle and s.life.ritual_seconds>0 and not s.outside)
    face(3.04,-1.3);choose(-1);assert(ui.mode=="bench")
    if heating_plan=="supplied" then
        label("do.charge");label("do.charge")
        label("loc.workshop");label("loc.controller");label("do.shutters");label("do.heat_source")
        label("do.prime_clock");label("do.prime_clock");label("do.thermostat")
        assert(s.works.primed==2 and s.life.shutters and s.works.autoheat)
        choose(-2);assert(ui.mode=="hearth");choose(-2)
        walk(.95,0);walk(.95,2.65);face(0,3.78);choose(-1);label("do.depart")
        local k=TowerArt.landmarks.custodian
        walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
        walk(.1,k.z+.8);walk(k.x,k.z+.8);face(k.x,k.z);choose(-1)
        label("do.trade");for i=1,5 do label("do.woodlot") end
        assert(s.field.logs==5 and math.abs(Atlas.load(s)-3)<1e-7);choose(-2)
        walk(.1,k.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7);walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9)
        local door=TowerArt.landmarks.entrance;face(door.x,door.z);choose(-1);choose(1)
        assert(s.field.logs==0 and not s.outside)
        walk(.95,2.65);walk(.95,0);walk(1.92,-.35);face(3.04,-1.3);choose(-1)
        while s.stock.wood>0 do label("do.charge") end
        choose(-2)
    else choose(-2) end
    walk(.95,.15);walk(.95,2.53);face(2.45,2.30);choose(-1);assert(ui.mode=="bed")
    label("do.dusk");assert(not s.life.dead)
    local sunset=Sky.read(s.world,s.life.seconds)
    assert(math.abs(sunset.hour-sunset.sunset)<.07)
    label("do.sunrise")
    local night=Notebook.recent(s,1,eng.save)
    assert(night.kind=="night_reading",night.kind)
    local morning_work=0
    if not s.life.dead then
        local sun=Sky.read(s.world,s.life.seconds)
        assert(math.abs(sun.hour-sun.sunrise)<.09)
        choose(-3);local page=ui.view().body;assert(page:find(Words["msg.night_reading"],1,true))
        choose(-2);walk(.95,-.5);walk(.45,-2.65);face(0,-3.75);choose(-1);label("loc.armillary")
        local before=s.life.seconds;label("do.log_sky");morning_work=math.floor(s.life.seconds-before)
        assert(Notebook.recent(s,1,eng.save).kind=="sky_read")
    else assert(ui.mode=="death" and not ui.choose(-3)) end
    local function deci(n) return math.floor(n*10+.5) end
    local data={id=s.id,alive=not s.life.dead,source=night.value,morning_research_seconds=morning_work,weather=deci(s.life.outdoor),
        minimum_deci_c=deci(night.low),morning_deci_c=deci(night.morning),warm_minutes=math.floor(night.warm*60+.5),
        rest_minutes=math.floor(night.hours*60+.5),dusk_wood_g=math.floor(night.stock_kg*1000+.5),
        dusk_charge_kj=math.floor(night.reserve_kj+.5),fuel_g=math.floor(night.fuel*1000+.5),
        heat_kj=math.floor(night.energy+.5),charge_kj=math.floor(night.charge+.5)}
    assert(eng.save.write("night_trial",Codec.json(data)));game.state.playtest_done=true
end
function playtest_frame(f)
    frame=f;if not task then task=coroutine.create(exercise) end
    local ok,err=coroutine.resume(task);assert(ok,err)
end
function playtest_verify()assert(game.state.playtest_done,"Unfinished winter night") end
