ArchiveUI={}
function ArchiveUI.attach(m,ui,t,fmt,link,action,button,menu)
    ui.shelf_link=function(source)
        return button(t("loc.shelf"),function()
            ui.shelf_source=source;ui.shelf_parent=ui.mode
            menu("shelf")
        end)
    end
    function m.shelf()
        local s=ui.run;local source=ui.shelf_source
        local lines={Archive.source_label(source,t)};local opts={}
        for _,axis in ipairs(Atlas.axes) do
            if s.world.archive.charters[axis]==source then
                lines[#lines+1]=fmt("charter.read",t("frontier."..axis),t("charter."..axis))
                if not s.manuscript.maps[axis] then
                    opts[#opts+1]=action("copy_chart","charter.copy."..axis,{source=source,axis=axis})
                end
            end
        end
        if source==s.world.archive.backup then
            lines[#lines+1]=t("archive.backplate")
            if not s.manuscript.rubbing then opts[#opts+1]=action("rubbing","do.rubbing",source) end
            if s.manuscript.rubbing then opts[#opts+1]=link("register") end
        end
        if source==s.world.archive.condenser and not s.tools.condenser then opts[#opts+1]=action("borrow",nil,source) end
        if #lines==1 then lines[#lines+1]=t("archive.empty") end
        return t("loc.shelf"),table.concat(lines,"\n\n"),opts
    end
end
