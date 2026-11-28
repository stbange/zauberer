-- MIT. Known procedures and copied claims share the same folio.
Notebook = {}

-- Bind completed quires before the checkpoint that refers to them. The
-- content-derived slot can be reused after a retry or an older checkpoint.
local leaves=24
function Notebook.bind(s,store)
    while #s.notes>leaves+8 do
        local page,remaining={},{}
        for i,entry in ipairs(s.notes) do
            if i<=leaves then page[i]=entry else remaining[#remaining+1]=entry end
        end
        local bytes=Codec.save(page)
        local books=s.volumes or {}
        local slot="paper_"..s.id.."_"..(#books+1).."_"..bytes:sub(3,10)
        if not store.write(slot,bytes) or store.read(slot)~=bytes then return false end
        books[#books+1]=slot;s.volumes=books;s.notes=remaining
    end
    return true
end

function Notebook.count(s) return #(s.volumes or {})*leaves+#s.notes end

local last_slot,last_page
function Notebook.recent(s,index,store)
    if index<=#s.notes then return s.notes[#s.notes-index+1] end
    local offset=index-#s.notes-1
    local books=s.volumes or {}
    local slot=books[#books-math.floor(offset/leaves)]
    if not slot then return nil end
    if slot~=last_slot then
        last_page=Codec.load(store.read(slot));last_slot=slot
    end
    return last_page and last_page[leaves-offset%leaves]
end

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
    if l.geometry then
        local g=l.geometry
        local arrow={}
        for i=1,3 do arrow[i]=t("part."..l.sockets[i]).." · "..t(g.arrows[i]==1 and "slate.out" or "slate.in") end
        local bearing=g.compass and string.format(t("slate.compass"),t("bearing."..l.facing)) or t("slate.relative")
        return string.format(t("slate.clue"),table.concat(arrow," / "),g.radius,t(g.hand==1 and "slate.cw" or "slate.ccw"),bearing)
    end
    return string.format(t("clue.circle"),t("part."..l.sockets[1]),t("part."..l.sockets[2]),
        t("part."..l.sockets[3]),t("bearing."..l.facing))
end

function Notebook.history(s,t)
    local w=s.world
    return string.format(t("history."..w.vow),t("person."..w.witness),t("faction."..w.faction))
end

function Notebook.reading(entry,t)
    local value=entry.value
    if entry.kind=="predicted" then return string.format(t("note.hour"),tonumber(value))
    elseif entry.kind=="found_kin" then return string.format(t("note.person"),t("kin."..value))
    elseif entry.kind=="seal_given" or entry.kind=="vow_kept" then return string.format(t("note.vow"),t("vow."..value..".name"))
    elseif entry.kind=="frontier_reached" or entry.kind=="road_home" or entry.kind=="frontier_return" or entry.kind=="field_measured" then
        return string.format(t("notes.region"),t("frontier."..value))
    elseif entry.kind=="realm_entered" or entry.kind=="realm_evidence" then return string.format(t("notes.region"),t("realm."..value))
    elseif entry.kind=="observation" and tonumber(value) then return t("place."..value)
    elseif entry.kind=="sky_read" then
        local a,z,l=value:match("^([%d%.%-]+),([%d%.%-]+),([%d%.%-]+)$")
        if a then return string.format(t("note.sky"),tonumber(a),tonumber(z),tonumber(l)) end
    elseif entry.kind=="blue_ring" or entry.kind=="clouded" then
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
