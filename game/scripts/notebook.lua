-- MIT. Known procedures and copied claims share the same folio.
Notebook = {}

function Notebook.cast_clue(s, t, second)
    local law = s.world.laws[1]
    local i = second and 3 or 1
    local a, b = law.order[i], law.order[i+1]
    return string.format(t(second and "clue.copper" or "clue.book"), t("class."..a),
        t("part."..law[a]), t("class."..b), t("part."..law[b]))
end

function Notebook.still_clue(s,t)
    local l=s.world.laws[2]
    return string.format(t("clue.still"),t("part."..l.order[1]),t("part."..l.order[2]),
        t(l.fraction==1 and "early" or "late"),l.turns)
end

function Notebook.circle_clue(s,t)
    local l=s.world.laws[3]
    return string.format(t("clue.circle"),t("part."..l.sockets[1]),t("part."..l.sockets[2]),
        t("part."..l.sockets[3]),t("bearing."..l.facing))
end

function Notebook.history(s,t)
    local w=s.world
    return string.format(t("history."..w.vow),t("person."..w.witness),t("faction."..w.faction))
end

function Notebook.reading(entry,t)
    local value=entry.value
    if entry.kind=="blue_ring" or entry.kind=="clouded" then
        local a,b,grade,cut,shakes,grams=value:match("^([^,;]+),([^;]+);(%d+);(%d+);(%d+);(%d+)$")
        if a then return string.format(t("note.batch"),t("part."..a),t("part."..b),
            tonumber(grade),tonumber(cut),tonumber(shakes),tonumber(grams)) end
    elseif entry.kind=="ritual_ok" then
        local glyphs={}
        for id in value:gmatch("[^,]+") do glyphs[#glyphs+1]=t("part."..id) end
        return table.concat(glyphs," / ")
    elseif value:find("=",1,true) then
        local chosen={}
        for class,part in value:gmatch("([%a_]+)=([%a_]+)") do
            chosen[#chosen+1]=t("class."..class).." · "..t("part."..part)
        end
        return table.concat(chosen," / ")
    end
    return value
end
