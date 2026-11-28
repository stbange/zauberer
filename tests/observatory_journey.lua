-- Read the clockmaker's leaf in the village, then track a real sidereal interval.
local function option(text)
    for i,v in ipairs(ui.view().options) do if v==text then choose(i);return end end
    error("Missing "..text.." in "..ui.mode)
end
local function window()
    walk(.95,-.25);walk(.45,-2.65);inspect(0,-3.75,"window")
end
local function sight()
    label("loc.armillary");label("loc.star_sight")
end
local function shop(m)
    walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
    local k=m.custodian;walk(.1,k.z+.8);walk(k.x,k.z+.8);inspect(k.x,k.z,"custodian")
end
local function chart()
    label("loc.star_chart")
    local ra,dec=ui.view().body:match("Right ascension ([%d%.]+) h, declination ([%+%-%d%.]+)°")
    assert(ra and dec,ui.view().body);choose(-2);return tonumber(ra),tonumber(dec)
end
local function centre()
    local ra,dec=chart()
    for _,axis in ipairs({"dec","hour"}) do
        label("loc.star_"..axis)
        local aligned=false
        for _=1,35 do
            local body=ui.view().body
            local hour,declination=body:match("Hour circle ([%d%.]+)° west · Declination ([%+%-%d%.]+)°")
            local lst=assert(tonumber(body:match("Local sidereal time ([%d%.]+) h")),body)
            local delta=axis=="hour" and ((lst-ra)*15-tonumber(hour)+180)%360-180 or dec-tonumber(declination)
            if math.abs(delta)<.53 then aligned=true;break end
            local coarse=axis=="hour" and 15 or 10
            local step=math.abs(delta)>coarse*.60 and coarse or 1
            option(string.format(Words["star.turn"],delta<0 and -step or step))
        end
        assert(aligned,"Could not reach the printed vernier reading")
        choose(-2)
    end
    local n=ui.run.scope.sightings;label("do.star_observe")
    assert(ui.run.scope.sightings==n+1,ui.view().body)
end
local function read_leaf(s)
    label("loc.patternbook");label("loc.star_drawing")
    local text=ui.view().body
    local data={}
    if text:find("Cut ",1,true) then
        data.art="rune"
        for _,id in ipairs(World.glyphs) do if text:find("Cut "..Words["part."..id],1,true) then data.first=id end end
        for b=1,4 do if text:find("toward "..Words["bearing."..b],1,true) then data.second=b end end
    else
        data.art="enchant"
        for _,id in ipairs(World.words) do if text:find("the word "..Words["part."..id],1,true) then data.first=id end end
        for _,id in ipairs(World.patterns) do if text:find("the pattern "..Words["part."..id],1,true) then data.second=id end end
    end
    assert(data.first and data.second,text)
    assert(eng.save.write("observer_leaf",Codec.save(data)));choose(-2);choose(-2)
end
local function prepare(s)
    window();sight();label("do.star_observe");assert(s.scope.sightings==0)
    choose(-2);choose(-2);choose(-2)
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
    local m=TowerArt.landmarks;shop(m);read_leaf(s)
    label("loc.delegation")
    for _=1,11 do label("do.watch") end
    assert(not s.life.dead);choose(-2);choose(-2)
    local k=m.custodian;walk(.1,k.z+.8);walk(.1,-24.4);walk(-5,-20.3);walk(-5,-13.7)
    walk(-6.6,-12.5);walk(-6.6,5.9);walk(0,5.9);inspect(m.entrance.x,m.entrance.z,"entrance");choose(1)
    walk(.95,2.65);window();sight();centre()
    choose(-2);choose(-2);choose(-2);assert(ui.flush())
end
local function plate(art,first,second)
    label(art=="rune" and "do.star_rune" or "do.star_enchant")
    label("loc.star_first");label("part."..first)
    label("loc.star_second");label((art=="rune" and "bearing." or "part.")..second)
    label("do.star_fit")
end

local function tower_check()
    choose(-1);label("vow.research.token");label("price.comfort.name");label("do.vow_tower")
    choose(-8);label("loc.tower_index");label("floor.clockroom")
    walk(1.81,2.5);walk(1.81,-2.7);walk(.95,-2.7);inspect(0,-4,"armillary")
    local s=ui.run
    label("loc.star_sight")
    for _=1,24 do
        if Sky.read(s.world,s.life.seconds).altitude>0 then break end
        label("do.star_wait")
    end
    assert(Sky.read(s.world,s.life.seconds).altitude>0)
    choose(-2)
    label("do.log_sky")
    assert(ui.notice==Words["msg.sky_read"])
    label("loc.star_sight")
    assert(not Observatory.sight(s).dark)
    label("do.star_observe");assert(ui.notice==Words["msg.star_day"] and s.scope.sightings==0)
    local daylight=math.floor(Sky.read(s.world,s.life.seconds).altitude*1000+.5)
    for _=1,80 do
        if Observatory.sight(s).dark then break end
        label("do.star_wait")
    end
    assert(Observatory.sight(s).dark and not s.life.dead)
    centre()
    label("do.star_shutter");assert(Observatory.shutter(s))
    label("do.star_observe");assert(ui.notice==Words["msg.star_shutter"] and s.scope.sightings==1)
    label("do.star_shutter");assert(not Observatory.shutter(s))
    local result={daylight=daylight,star=Observatory.star(s).name,sightings=s.scope.sightings,
        night=math.floor(s.scope.last.alt*1000+.5),error=math.floor(s.scope.last.error*1000+.5)}
    assert(eng.save.write("tower_astronomy",Codec.json(result)))
    assert(ui.flush())
end

local function exercise()
    if stars_leg=="tower_check" then tower_check();game.state.playtest_done=true;return end
    local s=ui.run;local a=s.scope
    if stars_leg=="prepare" then prepare(s)
    else
        inspect(0,-3.75,"window");sight()
        local clues=assert(Codec.load(eng.save.read("observer_leaf")))
        if stars_leg=="wind" then
            label("loc.clockwork")
            if clues.art=="rune" then plate("enchant","kindle","ring") else plate("rune","source",1) end
            assert(not a.fitted);plate(clues.art,clues.first,clues.second);assert(a.fitted)
            choose(-2);centre();label("loc.clockwork");label("do.star_engage")
            assert(a.start);choose(-2);label("do.star_wait")
            choose(-2);choose(-2);choose(-2);assert(ui.flush())
        else
            local driven=stars_leg=="finish";local hand=stars_leg=="hand"
            if driven then assert(a.start and Observatory.travel(s)>=600) end
            for _=1,(driven and 2 or 3) do label("do.star_wait");if hand then centre() end end
            local residual=Observatory.sight(s).error
            local before=a.sightings;label("do.star_observe")
            assert((a.sightings>before)==(hand or driven))
            if driven then label("loc.clockwork");label("do.star_release");assert(not a.start) end
            local result={id=s.id,art=clues.art,star=Observatory.star(s).name,driven=driven,hand=hand,
                seen=a.sightings,error_mdeg=math.floor(residual*1000+.5),spent_mj=math.floor(a.spent_j*1000+.5),
                fitted=a.fitted or false,alive=not s.life.dead}
            assert(eng.save.write("star_outcome",Codec.json(result)))
        end
    end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The night at the equatorial sight is incomplete") end
