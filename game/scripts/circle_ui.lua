CircleUI={}
function CircleUI.attach(m,ui,t,fmt,link,action,button,menu)
    function m.slate()
        local s=ui.run
        local slate=s.slate
        local nodes=Circle.nodes(s)
        local edges={}
        local options={}
        for i=1,3 do
            local id=i
            edges[i]=string.format("%.0f",Circle.side(nodes[i],nodes[i%3+1]))
            options[i]=button(fmt("slate.socket",i),function() ui.socket=id;menu("slate_socket") end)
        end
        options[#options+1]=action("slate_mirror")
        options[#options+1]=action("slate_turn")
        for _,move in ipairs({{"x",20,"east"},{"x",-20,"west"},{"z",-20,"north"},{"z",20,"south"}}) do
            options[#options+1]=action("slate_"..move[1],"shift."..move[3],move[2])
        end
        return t("loc.slate"),fmt("slate.read",table.concat(edges," / "),t(slate.hand==1 and "slate.cw" or "slate.ccw"),
            t("bearing."..s.facing),slate.x,slate.z),options
    end
    function m.slate_socket()
        local s=ui.run.slate;local i=ui.socket
        return fmt("slate.socket",i),fmt("slate.socket_read",s.radii[i],t(s.arrows[i]==1 and "slate.out" or "slate.in"),
            t(s.joins[i] and "slate.linked" or "slate.open"),i%3+1),{
            action("slate_inner",nil,i),action("slate_outer",nil,i),action("slate_reverse",nil,i),action("slate_join",nil,i)}
    end
end
