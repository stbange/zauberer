-- Care, lost material and a physical remedy after an actual process restart.
local function bed_from_still()
    walk(.95,0);walk(.95,2.52);inspect(2.45,2.30,"bed")
end
local function still_from_bed()
    walk(.95,0);walk(1.92,-.35);inspect(3.04,-1.3,"bench");label("loc.alchemy")
end
local function trial()
    label("do.clean");label("do.prime")
    local batch=ui.run.batch
    assert(math.abs(batch.mass+batch.spill-.2)<1e-7)
    return math.floor(batch.water*1000+.5)
end
local function exercise()
    local s,b=ui.run,ui.run.life
    if care_stage=="scald" then
        walk(.95,-.2);walk(-1.4,-.2);walk(-1.65,1.98);inspect(-2.6,2.25,"pantry")
        assert(Life.temperature(b.pot)>60);label("do.lift_pot");assert(b.wound=="scald");choose(-2)
        walk(-1.4,-.2);walk(.8,-.2);walk(.45,-2.65);inspect(0,-3.75,"window")
        label("do.shutters");choose(-2);walk(.95,-.25);bed_from_still()
        label("do.sleep");assert(not b.dead and b.injury>0 and b.injury<172800)
        assert(eng.save.write("post_sleep",Codec.save({id=s.id,seconds=b.seconds,injury=b.injury})))
    else
        local first=assert(Codec.load(eng.save.read("post_sleep")))
        assert(s.id==first.id and b.seconds==first.seconds and b.injury==first.injury and b.wound=="scald")
        assert(not Life.supported(b));inspect(2.45,2.30,"bed");choose(-2);still_from_bed()
        local bare=trial();choose(-3)
        assert(ui.view().body:find(Words["msg.unsteady_pour"],1,true))
        choose(-2);bed_from_still()
        local cloth,water=s.stock.linen,s.stock.water
        label("do.dress");assert(s.stock.linen==cloth-1 and math.abs(water-s.stock.water-.1)<1e-7)
        choose(-2);still_from_bed();local dressed=trial()
        label("loc.thermal");label("do.clamp");choose(-2);local supported=trial()
        assert(bare==180 and dressed==190 and supported==200)
        local result={id=s.id,recovery_hours=math.ceil(first.injury/3600),bare_g=bare,linen_g=dressed,
            clamped_g=supported,remaining_linen=s.stock.linen,remaining_water_g=math.floor(s.stock.water*1000+.5)}
        assert(eng.save.write("care_trial",Codec.json(result)))
    end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Unfinished hand care trial") end
