-- MIT. All instrument settings use the same actions on keyboard, touch and controllers.
ScriptoriumUI={}
local function sample(timbre,length,lever) return string.format("%s_%d_%d",timbre,length,lever) end
function ScriptoriumUI.sound(s,msg)
    if not Sounds or not s.scriptorium then return end
    local c=s.scriptorium
    local ref=Scriptorium.law(s).reference
    local function play(id) if Sounds[id] then eng.audio.play(Sounds[id]) end end
    if msg=="chord_heard" or msg=="chord_compared" or msg=="chord_sent" or msg=="chord_muted" then
        play(sample("string",c.length,c.lever))
    end
    if msg=="chord_compared" or (msg=="chord_listened" and c.last and c.last.reply
        and s.life.seconds-c.last.seconds<65) then play(sample("pipe",ref.length,ref.lever)) end
end

function ScriptoriumUI.leaf(l,t)
    local text=string.format(t("scribe.treatise"),l.frequency_hz)
    if l.art=="rune" then return text.."\n"..string.format(t("scribe.rune"),t("part."..l.sign),t("bearing."..l.bearing)) end
    return text.."\n"..string.format(t("scribe.enchant"),t("part."..l.word),t("part."..l.focus))
end

function ScriptoriumUI.attach(m,ui,t,fmt,link,action,button,menu,act)
    function m.scriptorium()
        local s=ui.run;local c=s.scriptorium
        local home,r=Scriptorium.resident(s)
        local text=fmt("scribe.house",t("rival."..r.id),t("vow."..r.goal..".name"),t("frontier."..r.site))
        if not home then
            return t("loc.scriptorium"),text.."\n"..fmt("scribe.absent",t("rival.phase."..r.phase)),{}
        end
        text=text.."\n"..t(Scriptorium.original(s) and "scribe.open_book" or "scribe.no_book")
        text=text.."\n"..fmt("scribe.loan",t("scribe.where."..c.where),s.stock.binder,c.deposit)
        return t("loc.scriptorium"),text,{action("scribe_share"),link("chord_leaf"),action("scribe_copy"),
            action("scribe_borrow"),action("scribe_return")}
    end
    function m.chord_leaf()
        local s=ui.run
        return t("loc.chord_leaf"),s.scriptorium.exchanged and ScriptoriumUI.leaf(Scriptorium.law(s),t) or t("scribe.exchange"),{}
    end
    function m.monochord()
        local s=ui.run;local c=s.scriptorium
        if c.where~="bench" then
            return t("loc.monochord"),fmt("scribe.window",t("scribe.where."..c.where)),{action("chord_mount")}
        end
        local text=fmt("chord.instrument",c.length,.2*9.80665*c.lever,c.lever)
        if c.acoustic then
            text=text.."\n"..fmt("chord.pitch",c.acoustic.frequency)
            if c.acoustic.beats then text=text.." · "..fmt("chord.beats",c.acoustic.beats) end
        end
        if c.last then text=text.."\n"..t(c.last.reply and "msg.chord_answered" or "msg.chord_quiet") end
        return t("loc.monochord"),text,{link("chord_length"),link("chord_lever"),action("chord_pluck"),action("chord_compare"),
            link("chord_work"),action("chord_listen"),action("chord_pack")}
    end
    local function scale(id,choices)
        local opts={}
        for _,value in ipairs(choices) do
            local v=value
            opts[#opts+1]=button(fmt("chord."..id,v),function() act("chord_"..id,v);menu("monochord") end)
        end
        return t("loc.chord_"..id),t("chord.physics"),opts
    end
    function m.chord_length() return scale("length",Scriptorium.lengths) end
    function m.chord_lever() return scale("lever",Scriptorium.levers) end
    function m.chord_work()
        local c=ui.run.scriptorium
        local function choice(index)
            local v=c[index]
            if v=="" then return t("star.blank") end
            return t(c.art=="rune" and index=="second" and "bearing."..v or "part."..v)
        end
        return t("loc.chord_work"),fmt("chord.setting",t("discipline."..c.art),choice("first"),choice("second"),c.rings,c.replies),
            {action("chord_art","do.star_rune","rune"),action("chord_art","do.star_enchant","enchant"),
            link("chord_first"),link("chord_second"),action("chord_strike")}
    end
    local function components(first)
        local c=ui.run.scriptorium;local opts={}
        local vals=c.art=="rune" and (first and World.glyphs or {1,2,3,4}) or (first and World.words or World.patterns)
        for _,value in ipairs(vals) do
            local v=value
            opts[#opts+1]=button(t(c.art=="rune" and not first and "bearing."..v or "part."..v),function()
                act(first and "chord_first" or "chord_second",v);menu("chord_work")
            end)
        end
        return t(first and "loc.chord_first" or "loc.chord_second"),t("star.blank_label"),opts
    end
    function m.chord_first() return components(true) end
    function m.chord_second() return components(false) end
end
