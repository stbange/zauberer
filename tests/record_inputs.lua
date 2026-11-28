-- Appended only to automated journeys. The executable sees normal rules and controls.
do
    local ui=Interface
    local events,held={},{}
    local frame=0
    local function point(v) return math.floor((v or 0)*100+.5)/100 end
    local function add(row)
        row.frame=frame;row.mode=ui.mode;row.x=point(ui.x);row.z=point(ui.z);row.yaw=point(ui.yaw)
        if #events>=48 then table.remove(events,1) end
        events[#events+1]=row
    end
    local function save(key,reason)
        local s=ui.run
        eng.save.write(key,Codec.json({frame=frame,reason=reason,mode=ui.mode,inputs=events,
            x=point(ui.x),z=point(ui.z),world=s and s.world.seed,vow=s and s.world.vow or ui.vow,
            campaign=s and s.id,seconds=s and point(s.life.seconds),revision=s and s.rev}))
    end
    local choose,inject=ui.choose,eng.input.inject
    ui.choose=function(index)
        add({control="choose",index=index,focus=ui.focus})
        return choose(index)
    end
    eng.input.inject=function(name,down)
        if held[name]~=down then add({control=name,down=down});held[name]=down end
        return inject(name,down)
    end
    local run,verify=playtest_frame,playtest_verify
    local function checked(callback,...)
        local ok,reason=pcall(callback,...)
        if not ok then save("qa_failure",tostring(reason));error(reason) end
    end
    function playtest_frame(f)
        frame=f
        if f==1 or f%240==0 then save("qa_last_input","last completed input interval") end
        checked(run,f)
    end
    function playtest_verify() checked(verify) end
end
