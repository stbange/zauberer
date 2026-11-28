local function near(x,y,tol) assert(math.abs(x-y)<tol,tostring(x).." / "..tostring(y)) end
local function mage(seed) return Campaign.birth(seed,"research","comfort",{read=function()end}) end
local function t(key) return assert(Words[key],key) end
local reference=mage(9)
reference.world.orbit={epoch=355,latitude=50,moon_day=0}
local cases={}
for age=0,29 do
    reference.world.orbit.moon_day=age
    for hour=0,23 do
        local time=(hour-7)%24*3600
        local sun=Sky.read(reference.world,time);local m=Sky.moon(reference.world,time,sun)
        assert(m.lit>=0 and m.lit<=1 and m.az>=0 and m.az<360 and m.lux>=0 and m.lux<=.25)
        near(m.right^2+m.up^2+m.front^2,1,1e-7)
        if m.alt<=0 then assert(not m.shadow and m.lux==0) end
        if m.shadow then near(m.shadow*math.tan(math.rad(m.alt)),1,1e-7) end
        if hour==0 and age==14 then assert(m.alt>55 and m.lux>.12) end
        if hour==0 and age==0 then assert(m.alt<0 and m.lux==0) end
        if sun.altitude< -6 and m.alt>10 and m.lit>.32 and m.lit<.68 then
            if m.waxing then cases.evening=m;assert(sun.hour>12 or sun.hour<1)
            else cases.morning=m;assert(sun.hour<12 or sun.hour>22) end
        end
        reference.life.seconds=time
        local status=Lunar.field(reference)
        cases[status]=cases[status] or {age=age,time=time}
    end
end
assert(cases.evening and cases.morning)
for _,age in ipairs({0,7,15,23}) do
    reference.world.orbit.moon_day=age
    local rise,set=Sky.moon_crossings(reference.world,3578)
    assert(rise and set and rise~=set and math.min(rise,set)>3578)
    assert(Sky.moon(reference.world,rise+1).alt>0 and Sky.moon(reference.world,rise-2).alt<0)
    assert(Sky.moon(reference.world,set+1).alt<0 and Sky.moon(reference.world,set-2).alt>0)
end
reference.world.orbit.latitude=90
local a,b=Sky.moon_crossings(reference.world,0);assert(not a or not b)
assert(Lunar.table_time(nil,t)==Words["moon.no_crossing"] and Lunar.table_time(17*3600,t)=="day 2, 00:00")
reference.world.orbit.latitude=50
assert(Lunar.act(reference,"not-a-moon-action")==nil and Lunar.act(reference,"moon_observe")=="not_ready")
assert(Lunar.act(reference,"moon_predict")=="moon_forecast")
assert(Notebook.reading(reference.notes[#reference.notes],t):find("Moonrise day"))
reference.outside=true;assert(Lunar.act(reference,"moon_predict")=="not_ready")
for _,id in ipairs({"moon_below","moon_twilight","moon_faint","moon_off_rule","moon_short","moon_long"}) do
    local sample=assert(cases[id],id)
    reference.world.orbit.moon_day=sample.age;reference.life.seconds=sample.time
    assert(Lunar.act(reference,"moon_observe")==id)
end
reference.field.kind="realm";assert(Lunar.act(reference,"moon_mark",5)=="not_ready");reference.field.kind="valley"
assert(Lunar.act(reference,"moon_mark",13)=="not_ready")
for i=1,10 do Lunar.act(reference,"moon_mark",50) end;assert(reference.scope.moon_cm==400)
for i=1,10 do Lunar.act(reference,"moon_mark",-50) end;assert(reference.scope.moon_cm==0)
local s=cases.moon_short;reference.world.orbit.moon_day=s.age;reference.life.seconds=s.time
for i=1,80 do
    if Lunar.field(reference)=="moon_aligned" then break end
    Lunar.act(reference,"moon_mark",5)
end
assert(Lunar.act(reference,"moon_observe")=="moon_measured")
assert(Lunar.act(reference,"moon_observe")=="moon_measured" and reference.notes[#reference.notes].tag=="confirmation")
local observed=reference.notes[#reference.notes]
assert(Notebook.reading(observed,t):find("One%-metre staff"))
near(observed.alt,Sky.moon(reference.world,s.time).alt,1.5)
Lunar.act(reference,"moon_mark",-5)
