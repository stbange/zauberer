-- Appended to the normal player journey for cross-runtime comparison.
local verify_journey=playtest_verify
local function quantized(value)
    if type(value)=="number" then return math.floor(value*1000+.5) end
    if type(value)~="table" then return value end
    local copy={}
    for key,item in pairs(value) do copy[key]=quantized(item) end
    return copy
end

function playtest_verify()
    verify_journey()
    local s=Interface.run
    local facts={world=quantized(s.world),oath=s.world.vow,alive=not s.life.dead,
        discoveries=s.discoveries,home=not s.outside,won=s.field.won,
        evidence=s.field.evidence,companions=s.field.companion,deepest=s.field.depth,counterseal=s.field.imprint,council=s.field.council,
        reproduced=s.field.reproduced,wards=s.field.wards,loans=s.loans,
        opponents=quantized(s.opponents),manuscript=s.manuscript,kettle_deci_c=math.floor(Life.temperature(s.kettle)*10+.5)}
    assert(eng.save.write("campaign_witness",Codec.json(facts)))
end
