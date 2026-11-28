-- Match an actual shadow to the movable marker, using only the station's visible readings.
local function at_staff()
    local p=TowerArt.landmarks.moon_staff
    walk(-.5,-40);walk(-.5,-56);walk(p.x,p.z+1.15)
    inspect(p.x,p.z,"moon_staff")
end
local function chart()
    walk(.95,-.25);walk(.45,-2.65);inspect(0,-3.75,"window")
    label("loc.armillary");label("loc.moon_table")
    local s=ui.run
    local when=s.life.seconds
    for i=1,20 do ui.view();tick() end
    assert(s.life.seconds==when)
    label("do.moon_predict")
    assert(s.scope.moon_chart and ui.view().body:find("Moonrise day ",1,true))
    choose(-2);choose(-2);choose(-2)
end
local function winter_evening()
    chart()
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    local k=TowerArt.landmarks.custodian
    walk(.1,k.z+.8);walk(k.x,k.z+.8);inspect(k.x,k.z,"custodian")
    label("loc.delegation")
    for i=1,(moon_watch or 11) do label("do.watch") end
    choose(-2);choose(-2)
    walk(.1,k.z+.8);at_staff()
end
local function move(cm)
    local target=string.format(Words["moon.slide"],cm)
    for i,text in ipairs(ui.view().options) do if text==target then choose(i);return end end
    error(target)
end
local function exercise()
    local s=ui.run
    if moon_leg=="resume" then
        local p=TowerArt.landmarks.moon_staff
        inspect(p.x,p.z,"moon_staff")
        assert(s.scope.moon_last and s.scope.moon_cm==s.scope.moon_last.mark)
        label("do.moon_observe")
        assert(s.notes[#s.notes].tag=="confirmation");return
    end
    winter_evening()
    local status,moon=Lunar.field(s)
    if status=="moon_aligned" then
        move((s.scope.moon_cm or 100)>=350 and -50 or 50)
        status,moon=Lunar.field(s)
    end
    local before=s.scope.moon_last
    label("do.moon_observe");assert(s.scope.moon_last==before)
    if status=="moon_short" or status=="moon_long" then
        for i=1,82 do
            local body=ui.view().body
            if body:find(Words["msg.moon_aligned"],1,true) then break end
            move(body:find(Words["msg.moon_short"],1,true) and 5 or -5)
        end
        label("do.moon_observe")
        assert(s.scope.moon_last and math.abs(s.scope.moon_last.alt-moon.alt)<1)
    else assert(status=="moon_faint" or status=="moon_below",status) end
    local last=s.scope.moon_last
    local result={id=s.id,status=status,lux_milli=math.floor(moon.lux*1000+.5),
        alt_centideg=math.floor(moon.alt*100+.5),inferred_centideg=last and math.floor(last.alt*100+.5) or 0,
        mark_cm=last and last.mark or 0,sunlit_permille=math.floor(moon.lit*1000+.5),
        rise=math.floor(s.scope.moon_chart.rise),set=math.floor(s.scope.moon_chart.set)}
    assert(eng.save.write("moon_trial",Codec.json(result)))
    choose(-2);assert(ui.flush())
end
function playtest_frame(f)
    advance(function() exercise();game.state.playtest_done=true end,f)
end
function playtest_verify() assert(game.state.playtest_done,"The lunar rule trial is incomplete") end
