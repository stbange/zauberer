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

function Notebook.copy(s,source)
    s.copied=s.copied or {}
    if s.copied[source] then return "already_copied",0 end
    local laws=s.world.laws
    local excerpt
    if source=="folio" or source=="plate" then excerpt={[1]=laws[1]}
    elseif source=="register" then excerpt={[2]=laws[2],[3]=laws[3]}
    else return "not_ready",0 end
    local note=Practice.note(s,"quotation",source)
    note.tag="claim";note.origin=source;note.excerpt=Codec.load(Codec.save(excerpt))
    s.copied[source]=true
    return "quotation",90
end

function Notebook.title(entry,t)
    local title=t("msg."..entry.kind)
    if not entry.tag then return title end
    return string.format(t("note.provenance"),t("note."..entry.tag),t("loc."..entry.origin),title)
end

-- Store quotations as translation keys and measured values so they survive a change of language.
function Notebook.passages(lines,t)
    local text={}
    for _,line in ipairs(lines) do
        local values={}
        for i=2,#line do values[i-1]=type(line[i])=="string" and t(line[i]) or line[i] end
        text[#text+1]=string.format(t(line[1]),unpack(values))
    end
    return table.concat(text,"\n")
end

function Notebook.reading(entry,t)
    if entry.passages then return Notebook.passages(entry.passages,t) end
    if entry.kind:sub(1,6)=="field_" and entry.readings then return Notebook.passages(entry.readings,t) end
    if entry.kind:sub(1,4)=="ink_" then return InkUI.note(entry,t) end
    if entry.kind:sub(1,4)=="way_" then return WayUI.read(entry,t) end
    local value=entry.value
    if entry.kind=="quotation" then
        local copy={world={laws=entry.excerpt}}
        if value=="register" then return Notebook.still_clue(copy,t).."\n"..Notebook.circle_clue(copy,t) end
        return Notebook.cast_clue(copy,t,value=="plate")
    elseif entry.kind=="proof_reading" then return Proof.line(entry,t)
    elseif entry.kind=="measure_charge" then return string.format(t("measure.note"),entry.tare,entry.measured,entry.received)
    elseif entry.kind=="serving_read" then
        return string.format(t("stand.record"),t("stand."..entry.by),entry.grams,t("stand."..value),entry.before*100,entry.after*100,entry.joules)
    elseif entry.kind=="scribe_exchanged" then
        return string.format(t("scribe.exchange_note"),t("rival."..entry.person),entry.joules).."\n"..ScriptoriumUI.leaf(entry.law,t)
    elseif entry.kind=="chord_heard" then
        local text=string.format(t("chord.measure_note"),entry.length,entry.lever,entry.frequency)
        if entry.beats then text=text.." · "..string.format(t("chord.beats"),entry.beats) end
        return text
    elseif entry.kind=="chord_answered" or entry.kind=="chord_quiet" then
        return string.format(t("chord.return_note"),t("rival."..entry.person),entry.seconds/3600)
    elseif entry.kind=="moon_forecast" then
        return string.format(t("moon.crossings"),Lunar.table_time(entry.rise,t),Lunar.table_time(entry.set,t))
    elseif entry.kind=="moon_measured" then
        return string.format(t("moon.note"),entry.mark,entry.az,entry.alt,entry.lux)
    elseif entry.kind=="star_centered" then
        return string.format(t("star.note"),t("star."..value),entry.hour,entry.declination,entry.alt,entry.az,entry.error)
    elseif entry.kind=="star_fitted" or entry.kind=="star_inert" then
        return string.format(t("star.impression"),t("discipline."..value),t("part."..entry.first),
            t(value=="rune" and "bearing."..entry.second or "part."..entry.second))
    elseif entry.kind=="calorimeter_observed" then
        return string.format(t("priority.measurement"),entry.grams,entry.initial,entry.final,entry.joules)
    elseif entry.kind=="archive_claim" then return string.format(t("archive.claim_note"),t("rival."..value))
    elseif entry.kind=="archive_rubbing" then return string.format(t("archive.copy_note"),Archive.source_label(value,t))
    elseif entry.kind=="chart_copied" then return t("charter."..value)
    elseif entry.kind=="plate_coated" then
        return string.format(t("plates.film"),entry.plate,t(entry.grade),Herbs.origin(value,t),entry.quality*100)
    elseif entry.kind=="sealed" and entry.origin then return t("herb."..value).." · "..t(entry.grade).." · "..Herbs.origin(entry.origin,t)
    elseif entry.kind=="plate_reading" then
        return string.format(t("plates.result"),t(entry.a_grade),100*entry.a_live,entry.a_ohm/1000,entry.a,
            t(entry.b_grade),100*entry.b_live,entry.b_ohm/1000,entry.b)
    elseif entry.degree then
        return string.format(t("garden.harvest"),t("herb."..value),t(entry.grade),Herbs.origin(entry.origin,t),entry.degree,entry.dry,entry.frost)
    elseif entry.kind=="parish_travel" then
        return string.format(t("parish.journal"),entry.metres/1000,t("parish."..value),entry.minutes)
    elseif entry.kind=="trail_forecast" then
        return string.format(t("road.prediction"),t("frontier."..value),entry.shadow,entry.hour,entry.altitude)
    elseif entry.metres and (entry.kind=="road_home" or entry.kind=="frontier_reached" or entry.kind=="cairn_reached" or entry.kind=="lost_on_road") then
        local text=string.format(t("road.receipt"),t("frontier."..value),entry.metres,entry.minutes,entry.water_g,entry.food_g,entry.altitude)
        if entry.forecast then text=text.."\n"..string.format(t("road.check"),entry.forecast,entry.altitude-entry.forecast) end
        return text
    elseif entry.kind=="unsteady_pour" then
        return string.format(t("care.trial"),t("wound."..value),entry.lost_g,entry.retained_g)
    elseif entry.kind=="dressed" then return t("wound."..value)
    elseif entry.kind=="night_reading" then
        local reading=string.format(t("night.read"),t("source."..value),entry.hours,entry.low,entry.high,entry.warm,
            entry.fuel,entry.energy,entry.charge,entry.morning)
        if entry.reserve_kj then reading=reading.."\n"..string.format(t("night.reserve"),entry.stock_kg,entry.reserve_kj) end
        return reading
    elseif entry.kind=="predicted" then return string.format(t("note.hour"),tonumber(value))
    elseif entry.kind=="found_kin" then return string.format(t("note.person"),t("kin."..value))
    elseif entry.kind=="sealed_imprint" then return string.format(t("passage.impression"),t("part."..value))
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
        if a then
            local reading=string.format(t("note.batch"),t("part."..a),t("part."..b),
                tonumber(grade),tonumber(cut),tonumber(shakes),tonumber(grams))
            if not entry.heat_kj then return reading end
            local origins={}
            for i,source in ipairs(entry.origins) do
                origins[i]=t(source:find(".",1,true) and source or "lot."..source)
            end
            return reading.."\n"..string.format(t("note.still"),entry.heat_kj,entry.waste_g,table.concat(origins," / "))
        end
    elseif entry.kind=="ritual_ok" then
        local glyphs={}
        for id in value:gmatch("[^,]+") do glyphs[#glyphs+1]=t("part."..id) end
        return table.concat(glyphs," / ")
    elseif value:find("=",1,true) then
        local chosen={}
        for class,part in value:gmatch("([^,=]+)=([^,]+)") do
            chosen[#chosen+1]=t("class."..class).." · "..t("part."..part)
        end
        local sequence=table.concat(chosen," / ")
        if entry.readings then return sequence.."\n"..Notebook.passages(entry.readings,t) end
        if entry.delivered then
            return sequence.."\n"..string.format(t("note.vessel_heat"),entry.grams,entry.initial,entry.final,entry.delivered)
        end
        return sequence
    end
    return value
end
