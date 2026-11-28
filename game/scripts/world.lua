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

local function shuffle(list, pick)
    local copy = {}
    for i, value in ipairs(list) do copy[i] = value end
    for i = #copy, 2, -1 do
        local j = pick(i)
        copy[i], copy[j] = copy[j], copy[i]
    end
    return copy
end

function World.signature(effect)
    return table.concat({effect.family, effect.target, effect.watts, effect.reach_mm,
        effect.targeting, effect.onset_s, effect.duration_s}, "/")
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

function World.generate(seed, vow, price)
    local origin
    for i, id in ipairs(World.vows) do if id == vow then origin = i end end
    assert(origin, "Unknown vow")
    local history = World.stream(seed, 11 + origin)
    local magic = World.stream(seed, 27)
    local spell = {family="heat", target="vessel", watts=200, reach_mm=6000,
        targeting="sight", onset_s=0, duration_s=5, art="cast",
        order=shuffle(World.classes, magic), word=World.words[magic(#World.words)],
        gesture=World.gestures[magic(#World.gestures)], focus=World.patterns[magic(#World.patterns)],
        ingredient=World.materials[magic(2)]}
    local distill = {family="heat", target="vessel", watts=20, reach_mm=0,
        targeting="contact", onset_s=0, duration_s=60, art="alchemy",
        order=shuffle(World.materials, magic), fraction=magic(2), turns=magic(3)}
    local ritual = {family="heat", target="hearth", watts=200, reach_mm=1000000,
        targeting="anchor", onset_s=1200, duration_s=21600, art="circle",
        sockets=shuffle(World.glyphs, magic), facing=magic(4),geometry=Circle.design(seed)}
    local preservation = {family="preserve", target="specimen", watts=0, reach_mm=0,
        targeting="contact", onset_s=30, duration_s=86400, art=magic(2)==1 and "rune" or "enchant",
        sign=World.glyphs[magic(3)]}
    local laws = {spell, distill, ritual, preservation}
    assert(World.index(laws))
    local world={version=3, seed=seed, vow=vow, price=price, village=history(8),
        witness=history(8), faction=history(8), rival=history(4), scenery=history(1000000),
        laws=laws, distance={village=42, bank=76}, axes={heaven=0, order=0, magic=0}}
    CraftCatalog.extend(world)
    Atlas.generate(world);Archive.generate(world)
    return world
end
