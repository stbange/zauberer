-- MIT. Each call to a named stream is isolated from scene decoration and NPC activity.
World = {}
World.vows = {"rescue", "rule", "research", "defend"}
World.prices = {"favour", "comfort", "renown"}
World.words = {"kindle", "lend", "carry"}
World.gestures = {"cup", "sweep", "turn"}
World.patterns = {"ring", "star", "coil"}
World.materials = {"frostsalt", "emberseed"}
World.glyphs = {"source", "gate", "return"}
World.classes = {"word", "gesture", "focus", "ingredient"}

function World.stream(seed, salt)
    local value = (seed % 2147483646 + salt * 65537) % 2147483646 + 1
    return function(count)
        value = value * 48271 % 2147483647
        return value % count + 1
    end
end

function World.shuffle(list, pick)
    local copy = {}
    for i, value in ipairs(list) do copy[i] = value end
    for i = #copy, 2, -1 do
        local j = pick(i)
        copy[i], copy[j] = copy[j], copy[i]
    end
    return copy
end

-- Law identity uses physical outputs. Range is resolved to millimetres, time to
-- milliseconds, and luminous flux or delivered power to thousandths of its unit.
local function quantity(e,base,multiplier,alternate,conversion,period)
    local a,b=e[base],e[alternate]
    local function ticks(value,scale)
        assert(type(value)=="number" and (period or value>=0) and math.abs(value*scale)<9e12,"Invalid "..base)
        local raw=value*scale
        local rounded=math.floor(raw+.5)
        assert(math.abs(rounded-raw)<.0001,"Unrepresentable "..base)
        return period and rounded%period or rounded
    end
    local original=a~=nil and ticks(a,multiplier) or nil
    local converted=b~=nil and ticks(b,conversion) or nil
    assert(original or converted,"Missing "..base)
    assert(not original or not converted or original==converted,"Disagreeing units for "..base)
    return original or converted
end

function World.physical(effect)
    local d={reach_mm=quantity(effect,"reach_mm",1,"reach_m",1000),
        onset_s=quantity(effect,"onset_s",1000,"onset_min",60000)/1000,
        duration_s=quantity(effect,"duration_s",1000,"duration_min",60000)/1000}
    if effect.family=="illumination" then
        d.lumens=quantity(effect,"lumens",1000,"kilolumens",1000000)/1000
        d.colour_k=quantity(effect,"colour_k",1,"colour_mk",.001)
    else d.watts=quantity(effect,"watts",1000,"power_kw",1000000)/1000 end
    if effect.family=="polarization" then
        -- Linear polarization has a 180 degree period. A half turn leaves the same axis.
        d.rotation_mdeg=quantity(effect,"axis_deg",1000,"rotation_mdeg",1,180000)
    end
    if effect.family=="resonance" then
        d.frequency_millihertz=quantity(effect,"frequency_hz",1000,"frequency_millihertz",1)
        assert(d.frequency_millihertz>0,"Invalid resonance frequency")
    end
    if effect.family=="footing" then
        assert(type(effect.uses)=="number" and effect.uses>0 and effect.uses==math.floor(effect.uses),"Invalid number of interventions")
        d.uses=effect.uses
    end
    if effect.family=="track" then
        d.turn_us=quantity(effect,"turn_s",1000000,"turn_ms",1000)
        assert(d.turn_us>0 and (effect.sense=="west" or effect.sense=="east"),"Invalid tracking motion")
    end
    return d
end

function World.signature(effect)
    local key={}
    for _,field in ipairs({"family","target","targeting"}) do
        assert(type(effect[field])=="string" and effect[field]:match("^[a-z][a-z0-9_]*$"),"Invalid "..field)
        key[#key+1]=effect[field]
    end
    local d=World.physical(effect)
    for _,value in ipairs({d.reach_mm,d.onset_s*1000,d.duration_s*1000,(d.lumens or d.watts)*1000,d.colour_k or 0}) do
        key[#key+1]=string.format("%.0f",value)
    end
    if d.rotation_mdeg then key[#key+1]=string.format("%.0f",d.rotation_mdeg) end
    if d.uses then key[#key+1]=string.format("%.0f",d.uses) end
    if d.frequency_millihertz then key[#key+1]=string.format("%.0f",d.frequency_millihertz) end
    if d.turn_us then
        key[#key+1]=string.format("%.0f",d.turn_us);key[#key+1]=effect.sense
    end
    return table.concat(key,"/")
end

function World.index(laws)
    local registry = {}
    for _, effect in ipairs(laws) do
        local key = World.signature(effect)
        if registry[key] then return nil, key end
        registry[key] = effect
    end
    return registry
end

function World.generate(seed, vow, price, tower_version)
    local origin
    for i, id in ipairs(World.vows) do if id == vow then origin = i end end
    assert(origin, "Unknown vow")
    local history = World.stream(seed, 11 + origin)
    local magic = World.stream(seed, 27)
    local spell = {family="heat", target="vessel", watts=200, reach_mm=6000,
        targeting="sight", onset_s=0, duration_s=5, art="cast",
        order=World.shuffle(World.classes, magic), word=World.words[magic(#World.words)],
        gesture=World.gestures[magic(#World.gestures)], focus=World.patterns[magic(#World.patterns)],
        ingredient=World.materials[magic(2)]}
    local distill = {family="heat", target="vessel", watts=20, reach_mm=0,
        targeting="contact", onset_s=0, duration_s=60, art="alchemy",
        order=World.shuffle(World.materials, magic), fraction=magic(2), turns=magic(3)}
    local ritual = {family="heat", target="hearth", watts=200, reach_mm=1000000,
        targeting="anchor", onset_s=1200, duration_s=21600, art="circle",
        sockets=World.shuffle(World.glyphs, magic), facing=magic(4),geometry=Circle.design(seed)}
    local preservation = {family="preserve", target="specimen", watts=0, reach_mm=0,
        targeting="contact", onset_s=30, duration_s=86400, art=magic(2)==1 and "rune" or "enchant",
        sign=World.glyphs[magic(3)]}
    local laws = {spell, distill, ritual, preservation}
    assert(World.index(laws))
    local world={version=3, seed=seed, vow=vow, price=price, village=history(8),
        witness=history(8), faction=history(8), rival=history(4), scenery=history(1000000),
        laws=laws, axes={heaven=0, order=0, magic=0}}
    world.tower_version=tower_version
    Parish.install(world)
    if tower_version==GreatTower.version then
        Overland.init(world)
        Civilization.generate(world)
    end
    CraftCatalog.extend(world);Packs.extend(world)
    Atlas.generate(world);Archive.generate(world);Scriptorium.extend(world);Waypact.extend(world);Inkbench.extend(world)
    return world
end
