-- Three decisions, one forecast and the same saved mage at the halfway cairn.
local function approach(name,panel)
    local p=RealmArt.points[name];walk(150,ui.z);walk(150,p.z);walk(p.x,p.z);inspect(p.x,p.z,panel)
end
local function village_path(m,outbound)
    local route={{-6.6,5.9},{-6.6,-12.5},{-5,-13.7},{-5,-20.3},{.1,-24.4},
        {.1,m.custodian.z+.8},{-.5,-40},{-.5,-56},{m.specimen.x,m.specimen.z}}
    if outbound then
        for _,p in ipairs(route) do walk(p[1],p[2]) end
    else
        for i=#route-1,1,-1 do walk(route[i][1],route[i][2]) end
        walk(0,5.9);inspect(m.entrance.x,m.entrance.z,"entrance");choose(1)
    end
end
local function get_to_cairn(s)
    walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("loc.satchel")
    label("do.pack_water");label("do.pack_food");choose(-2);inspect(0,3.78,"door");label("do.depart")
    local m=TowerArt.landmarks;village_path(m,true)
    inspect(m.specimen.x,m.specimen.z,"specimen");label("loc.routes");label("loc.scout_routes");choose(4)
    local f=s.field;assert(f.kind=="road" and not s.life.dead and s.life.injury==0)
    assert(f.last_leg.water_g==100 and f.last_leg.food_g==80 and not f.visited.chaos)
    approach("record","r_record");label("do.observe_staff");assert(f.sun_forecast and f.sun_forecast.axis=="chaos",ui.notice)
end
local function exercise()
    local s,f=ui.run,ui.run.field
    local result={id=s.id}
    if road_stage=="scout" then get_to_cairn(s)
    elseif road_stage=="terminal" then
        assert(s.life.dead and ui.mode=="death" and eng.save.read("ended_"..s.id) and f.last_leg.dead)
    elseif road_stage=="press_on" then
        assert(f.kind=="road" and f.sun_forecast)
        approach("threshold","r_gate");label("do.onward");assert(f.kind=="frontier" and f.visited.chaos and s.life.wound=="strain")
        local leg=f.last_leg
        assert(leg.forecast and math.abs(leg.forecast-leg.altitude)<.55)
        result.predicted_deci=math.floor(leg.forecast*10+.5);result.arrival_deci=math.floor(leg.altitude*10+.5)
        result.onward_water_g=math.floor(leg.water_g+.5);result.onward_food_g=math.floor(leg.food_g+.5)
        approach("entrance","r_entry");label("do.valley");assert(f.kind=="valley" and not s.life.dead)
        result.return_metres=math.floor(f.last_leg.distance*1000+.5);result.return_minutes=math.floor(f.last_leg.elapsed/60+.5)
        village_path(TowerArt.landmarks,false);walk(.95,2.65);walk(.95,0);walk(1.92,-.35)
        inspect(3.04,-1.3,"bench");label("loc.alchemy");label("do.clean");label("do.prime")
        assert(ui.notice==Words["msg.unsteady_pour"] and s.life.wound=="strain")
        result.free_pour_g=math.floor(s.batch.water*1000+.5)
        label("loc.thermal");label("do.clamp");choose(-2);label("do.clean");label("do.prime")
        result.vise_pour_g=math.floor(s.batch.water*1000+.5)
        assert(result.free_pour_g==190 and result.vise_pour_g==200)
    else
        assert(f.kind=="road")
        if road_stage=="wait_out" then
            inspect(RealmArt.points.record.x,RealmArt.points.record.z,"r_record")
            while s.life.exposure<.94 do label("do.road_wait");assert(not s.life.dead,"Lost the mage before departure") end
            choose(-2)
        end
        approach("entrance","r_entry");label("do.early_return")
        local leg=f.last_leg
        result.net_metres=math.floor(leg.distance*1000+.5);result.elapsed_s=math.floor(leg.elapsed+.5)
        result.planned_s=leg.duration;result.dead=s.life.dead
        result.water_g=math.floor(leg.water_g+.5);result.food_g=math.floor(leg.food_g+.5)
        if road_stage=="wait_out" then
            assert(s.life.exposure>=1 and leg.dead and ui.mode=="death" and leg.elapsed<leg.duration)
        else
            assert(not s.life.dead and s.life.injury==0 and not f.visited.chaos and f.kind=="valley")
            assert(leg.elapsed==leg.duration);village_path(TowerArt.landmarks,false);assert(not s.outside)
        end
    end
    if road_stage~="scout" and road_stage~="terminal" then assert(eng.save.write("road_trial",Codec.json(result))) end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Unfinished " .. road_stage .. " on the parish road") end
