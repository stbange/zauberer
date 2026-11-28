-- MIT. Optional external modules register before the interface attaches.
Packs={ordered={},by_id={}}

function Packs.register(pack)
    assert(type(pack.id)=="string" and pack.id:match("^[a-z][a-z0-9_]*$"),"Invalid pack identifier")
    assert(not Packs.by_id[pack.id],"Duplicate pack "..pack.id)
    Packs.ordered[#Packs.ordered+1]=pack
    Packs.by_id[pack.id]=pack
end

function Packs.extend(world)
    local registry,duplicate=World.index(world.laws)
    assert(registry,"Duplicate world law "..tostring(duplicate))
    local saved,additions={},{}
    for _,law in ipairs(world.laws) do
        if law.pack then
            local id=law.pack.."/"..law.variant
            assert(not saved[id],"Duplicate saved variant "..id);saved[id]=true
        end
    end
    for _,pack in ipairs(Packs.ordered) do
        local declared={}
        for _,law in ipairs(pack.design(world)) do
            local id=pack.id.."/"..law.variant
            assert(not declared[id],"Duplicate declared variant "..id);declared[id]=true
            if not saved[id] then
                local key=World.signature(law)
                assert(not registry[key],"Two procedures for "..key)
                for field,value in pairs(World.physical(law)) do law[field]=value end
                law.pack=pack.id;registry[key]=law;additions[#additions+1]=law
            end
        end
    end
    for _,law in ipairs(additions) do world.laws[#world.laws+1]=law end
end

function Packs.install(s)
    Packs.extend(s.world)
    s.packs=s.packs or {}
    for _,pack in ipairs(Packs.ordered) do
        if not s.packs[pack.id] then s.packs[pack.id]=pack.start and pack.start(s) or {}
        elseif pack.restore then pack.restore(s,s.packs[pack.id]) end
    end
end

function Packs.law(s,id,variant)
    for _,law in ipairs(s.world.laws) do
        if law.pack==id and law.variant==variant then return law end
    end
end

-- Keep the starter vocabulary first and preserve the order in which each pack teaches its alternatives.
function Packs.components(s,class)
    local choices={word=World.words,gesture=World.gestures,focus=World.patterns,ingredient=World.materials}
    local list,seen={},{}
    local function add(id)
        if not seen[id] then list[#list+1]=id;seen[id]=true end
    end
    for _,id in ipairs(choices[class]) do add(id) end
    for _,pack in ipairs(Packs.ordered) do
        local extra=pack.component and pack.component(s,class)
        if type(extra)=="table" then
            for _,id in ipairs(extra) do add(id) end
        elseif extra then add(extra) end
    end
    return list
end

function Packs.act(s,action,value)
    local id,name=action:match("^([%w_]+)%.([%w_]+)$")
    local pack=Packs.by_id[id]
    if pack and pack.act then return pack.act(s,s.packs[id],name,value) end
    return nil,0
end

function Packs.elapse(s,dt)
    for _,pack in ipairs(Packs.ordered) do if pack.elapse then pack.elapse(s,s.packs[pack.id],dt) end end
end

function Packs.weight(s)
    local kg=0
    for _,pack in ipairs(Packs.ordered) do
        if pack.carried_kg and s.packs and s.packs[pack.id] and s.packs[pack.id].carried then kg=kg+pack.carried_kg end
    end
    return kg
end

function Packs.scene(s,ui)
    for _,pack in ipairs(Packs.ordered) do if pack.scene then pack.scene(s,ui) end end
end
