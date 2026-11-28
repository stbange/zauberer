-- MIT. A one-metre staff and a four-metre brass rule share a level platform.
Lunar={}
function Lunar.table_time(seconds,t)
    if not seconds then return t("moon.no_crossing") end
    local civil=math.floor((seconds+7*3600)/60+.5)
    return string.format(t("moon.date"),1+math.floor(civil/1440),math.floor(civil/60)%24,civil%60)
end

function Lunar.field(s)
    local b=s.life
    local sun=Sky.read(s.world,b.seconds)
    local moon=Sky.moon(s.world,b.seconds,sun)
    local mark=s.scope.moon_cm or 100
    local status
    if sun.altitude>-6 then status="moon_twilight"
    elseif moon.alt<=0 then status="moon_below"
    elseif moon.lux<.010 then status="moon_faint"
    elseif moon.shadow>4 then status="moon_off_rule"
    elseif mark/100<moon.shadow-.045 then status="moon_short"
    elseif mark/100>moon.shadow+.045 then status="moon_long"
    else status="moon_aligned" end
    return status,moon,mark
end

function Lunar.act(s,id,amount)
    if id=="moon_predict" then
        if s.outside then return "not_ready",0 end
        local time=s.life.seconds
        local rise,set=Sky.moon_crossings(s.world,time)
        local note=Practice.note(s,"moon_forecast","")
        note.tag="claim";note.origin="moon_table";note.rise=rise;note.set=set
        s.scope.moon_chart={rise=rise,set=set}
        return "moon_forecast",120
    end
    if id~="moon_mark" and id~="moon_observe" then return nil,0 end
    if not s.outside or s.field.kind~="valley" then return "not_ready",0 end
    if id=="moon_mark" then
        if amount~=-50 and amount~=-5 and amount~=5 and amount~=50 then return "not_ready",0 end
        s.scope.moon_cm=math.min(400,math.max(0,(s.scope.moon_cm or 100)+amount))
        return "moon_moved",2
    end
    local status,moon,mark=Lunar.field(s)
    if status~="moon_aligned" then return status,8 end
    local note=Practice.note(s,"moon_measured","")
    note.tag=s.scope.moon_last and "confirmation" or "trial";note.origin="moon_staff"
    note.mark=mark;note.alt=math.deg(math.atan2(1,mark/100));note.lux=moon.lux
    note.az=(moon.az+180)%360
    s.scope.moon_last={seconds=s.life.seconds,alt=note.alt,mark=mark}
    return "moon_measured",30
end

function Lunar.attach(m,ui,t,fmt,link,action,button,act)
    function m.moon_table()
        local s=ui.run;local v=Sky.moon(s.world,s.life.seconds)
        local text=fmt("moon.ephemeris",v.lit*100,t(v.waxing and "moon.waxing" or "moon.waning"),v.alt,v.az,v.lux)
        local chart=s.scope.moon_chart
        if chart then text=text.."\n"..fmt("moon.crossings",Lunar.table_time(chart.rise,t),Lunar.table_time(chart.set,t)) end
        return t("loc.moon_table"),text,{action("moon_predict")}
    end
    function m.moon_sky()
        local v=Sky.moon(ui.run.world,ui.run.life.seconds)
        return t("loc.moon_sky"),fmt("moon.sighting",v.alt,v.az),{}
    end
    function m.moon_staff()
        local status,_,mark=Lunar.field(ui.run)
        local opts={}
        for _,step in ipairs({-50,-5,5,50}) do
            local cm=step
            opts[#opts+1]=button(fmt("moon.slide",cm),function() act("moon_mark",cm) end)
        end
        opts[#opts+1]=action("moon_observe");opts[#opts+1]=link("moon_sky")
        return t("loc.moon_staff"),fmt("moon.rule",mark).."\n"..t("msg."..status),opts
    end
end
