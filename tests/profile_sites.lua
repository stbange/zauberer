-- Form each reference camera by walking and turning an existing mage in the public game.
local function remember(name,x,z)
    face(x,z);tick();assert(ui.flush())
    local s=ui.run;local bytes=assert(eng.save.read(s.rev%2==0 and "living_b" or "living_a"))
    assert(eng.save.write("view_"..name,bytes))
end
local function exercise()
    local s=ui.run;local m=TowerArt.landmarks
    if site_name=="valley" then
        walk(.95,-.25);remember("tower",-2.8,-1.1)
        walk(.95,2.65);inspect(0,3.78,"door");label("loc.satchel");label("do.pack_water");label("do.pack_food")
        if not s.field.coat then label("do.coat") end
        choose(-2);inspect(0,3.78,"door");label("do.depart")
        walk(-6.6,5.9);walk(-6.6,-12.5);remember("bridge",.1,-28)
        walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4);remember("village",0,-42)
        walk(.1,m.custodian.z+.8);walk(-.5,-40);walk(-.5,-56);walk(m.specimen.x,m.specimen.z)
        remember("bank",.2,-35)
    else
        inspect(m.specimen.x,m.specimen.z,"specimen");label("loc.routes")
        local index;for i,axis in ipairs(Atlas.axes) do if axis==site_name then index=i end end
        choose(assert(index));assert(s.field.kind=="frontier" and s.field.axis==site_name and not s.life.dead)
        local gate=RealmArt.points.threshold;remember(site_name,gate.x,gate.z)
    end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"Failed to reach reference site") end
