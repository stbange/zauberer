-- Return to the kitchen after the ritual and measure the thaw with the grate cold.
local function exercise()
    local s=ui.run
    local b=s.life
    if snow_stage=="first" then
        walk(.95,0);walk(.95,1.98);walk(-1.65,1.98)
        inspect(-2.6,2.25,"pantry")
        while b.lit do label("do.wait") end
        label("do.snow")
    else
        inspect(-2.6,2.25,"pantry")
    end
    local function read()
        local water=Life.liquid(b.pot)
        local text=string.format(Words["pantry.phase"],1000*water,1000*(b.pot.mass-water))
        assert(ui.view().body:find(text,1,true))
        return {liquid_g=math.floor(1000*water+.5),ice_g=math.floor(1000*(b.pot.mass-water)+.5),
            pot_deci_c=math.floor(10*Life.temperature(b.pot)+.5),room_deci_c=math.floor(10*b.room+.5),
            clock=math.floor(b.seconds),source_kj=math.floor(b.hearth_j/1000+.5)}
    end
    local before=read()
    assert(not b.lit and b.ritual_seconds>900)
    if snow_stage=="first" then
        local seconds=b.seconds
        label("do.drink_pot");assert(ui.notice==Words["msg.pot_short"] and b.seconds==seconds)
    end
    for i=1,3 do label("do.wait") end
    local after=read()
    assert(not b.lit and after.liquid_g>before.liquid_g and after.ice_g<before.ice_g)
    assert(after.pot_deci_c==0 and after.room_deci_c>0 and after.clock-before.clock==900)
    assert(after.source_kj-before.source_kj==180)
    local trial={before=before,after=after}
    if snow_stage=="resumed" then
        local mass,stock,hydration=b.pot.mass,s.stock.water,b.hydration
        label("do.drink_pot");assert(ui.notice==Words["msg.pot_drunk"] and b.hydration>hydration)
        assert(math.abs(mass-b.pot.mass-.1)<1e-7 and stock==s.stock.water)
        trial.cup=read()
    end
    assert(ui.flush() and eng.save.write("snow_"..snow_stage,Codec.json(trial)))
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done) end
