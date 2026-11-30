-- Editable workshop materials and apparatus. Add new law descriptors through this catalog.
-- Original code MIT. Distances use millimetres, times seconds, power watts.
CraftCatalog={
    substrates={
        clay={cycles=8,charge=72000},
        copper={cycles=24,charge=216000}
    },
    herbs={
        emberseed={threshold=108,establish_h=24,water_kg=.20,base_c=2,cap_c=23,frost_c=-2,half_h=24,dry_g=5,moisture_g=2.5},
        silverfrond={threshold=32,establish_h=12,water_kg=.15,base_c=-1,cap_c=15,frost_c=-5,half_h=3,dry_g=4,moisture_g=8}
    },
    lift={stroke_kg=.25,height_m=8,efficiency=.40},
    laws={
        {family="drive",target="bellows",watts=8,reach_mm=0,targeting="linkage",onset_s=1,duration_s=900,art="rune"},
        {family="invite",target="keeper",watts=12,reach_mm=1000,targeting="boundary",onset_s=60,duration_s=3600,art="summon"},
        {family="lift",target="well",watts=16,reach_mm=8000,targeting="linkage",onset_s=2,duration_s=3600,art="artifact"},
        {family="seal_cell",target="test_plate",watts=0,reach_mm=0,targeting="contact",onset_s=60,duration_s=3600,art="enchant"},
        {family="sustain",target="diner",watts=4,reach_mm=0,targeting="contact",onset_s=0,duration_s=30,art="enchant"}
    }
}
function CraftCatalog.extend(world)
    if not world.orbit then world.orbit=Sky.orbit(world.seed) end
    local draw=World.stream(world.seed,71)
    world.spirit=world.spirit or World.stream(world.seed,73)(4)
    local installed=assert(World.index(world.laws))
    local declared={}
    for _,recipe in ipairs(CraftCatalog.laws) do
        local key=World.signature(recipe)
        assert(not declared[key],"Duplicate workshop law "..key)
        declared[key]=true
        local glyph=World.glyphs[draw(#World.glyphs)]
        if not installed[key] then
            local law={}
            for field,value in pairs(recipe) do law[field]=value end
            law.sign=glyph
            world.laws[#world.laws+1]=law
            installed[key]=law
        else assert(installed[key].art==recipe.art,"Conflicting workshop law "..key) end
    end
    Observatory.extend(world)
end
