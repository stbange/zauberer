-- Repeat one working while looking above the target, under a hood, and with a clear sightline.
local function remember(name)
    if capture_sight_views then
        assert(ui.flush())
        local slot=ui.run.rev%2==0 and "living_b" or "living_a"
        assert(eng.save.write("sight_image_"..name,assert(eng.save.read(slot))))
    end
end

local function exercise()
    local s=ui.run
    local order={read_sheet("loc.folio"),read_sheet("loc.plate")}
    local ingredient
    for _,half in ipairs(order) do
        for _,entry in ipairs(half) do if entry.class=="ingredient" then ingredient=entry.id end end
    end
    local function release(expected,success)
        label("loc.spell")
        assert(ui.view().body:find(Words[expected],1,true),ui.view().body)
        local clock,energy,charge,stock=s.life.seconds,s.kettle.energy,s.life.charge,s.stock[ingredient]
        for _,half in ipairs(order) do
            for _,entry in ipairs(half) do label("class."..entry.class);label("part."..entry.id) end
        end
        assert(s.life.seconds==clock)
        label("do.cast")
        assert(ui.notice==Words[success and "msg.cast_ok" or "msg.sight"],ui.notice)
        local trial={seconds=s.life.seconds-clock,heat_j=s.kettle.energy-energy,charge_j=charge-s.life.charge,
            portions=stock-s.stock[ingredient]}
        assert(trial.seconds==5 and trial.portions==1)
        assert(trial.heat_j==(success and 1000 or 0) and trial.charge_j==trial.heat_j)
        at_bench()
        return trial
    end
    at_bench();choose(-2);ui.look(0,ui.pitch-80);tick();at_bench()
    local away=release("hidden",false)
    choose(-2);ui.look(0,ui.pitch+24);tick();at_bench()
    label("do.cover");remember("covered")
    local covered=release("sight.screened",false)
    label("do.cover");remember("open")
    local clear=release("visible",true)
    local record={away=away,covered=covered,clear=clear,mass_g=math.floor(s.kettle.mass*1000+.5),
        final_millidegrees=math.floor(Life.temperature(s.kettle)*1000+.5)}
    assert(eng.save.write("sight_witness",Codec.json(record)))
    game.state.playtest_done=true
end

function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Bench sight trial did not finish") end
