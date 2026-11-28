-- SPDX-License-Identifier: MIT
StairUI={}
function StairUI.attach(m,ui,t,fmt,action,button,enter,leave)
    local upstairs=m.door
    function m.door()
        local title,body,opts=upstairs()
        opts[#opts+1]=button(t("do.stair_down"),function() enter(false) end)
        return title,body,opts
    end
    local yard=m.entrance
    function m.entrance()
        local title,body,opts=yard()
        opts[#opts+1]=button(t("do.stair_up"),function() enter(true) end)
        return title,body,opts
    end
    function m.upper_stair()
        return t("loc.upper_stair"),t("stair.upper"),{button(t("do.stair_room"),function() leave(false) end)}
    end
    function m.lower_stair()
        return t("loc.lower_stair"),t("stair.lower"),{button(t("do.stair_yard"),function() leave(true) end)}
    end
    function m.well_hoist()
        local s=ui.run;local h=s.hoist
        local below=s.stair and s.stair.angle>math.pi or not s.stair and s.tower.floor==2
        local body=t(below and "stair.lower_rule" or "stair.upper_rule").."\n"..
            fmt("stair.reading",h.height,h.water,Stair.empty_kg,h.falls,Stair.force(h),h.rope,h.work).."\n"..
            fmt("stair.reservoir",s.works.well,s.stock.water,h.delivered).."\n"..
            fmt("stair.air",s.stair and Stair.temperature(s) or TowerHouse.temperature(s))
        local opts={action("hoist_haul"),action("hoist_lower")}
        if below then
            opts[#opts+1]=action("hoist_fill")
            opts[#opts+1]=action("hoist_rig","do.hoist_single",1)
            opts[#opts+1]=action("hoist_rig","do.hoist_double",2)
        else opts[#opts+1]=action("hoist_empty") end
        return t("loc.well_hoist"),body,opts
    end
end
