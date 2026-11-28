-- The original expedition saved a working condenser and its contact distillate at revision 39.
function playtest_frame(f)
    local s=assert(Interface.run)
    assert(s.id=="297401376_1" and s.world.vow=="rescue" and s.world.village==2)
    assert(s.tools.anchor and s.tools.condenser and s.discoveries.cast and s.discoveries.alchemy)
    assert(s.rev==39 and s.version==2 and s.life.charge==4323800 and s.life.meal)
    local note=Notebook.recent(s,1,eng.save)
    assert(note.kind=="blue_ring" and note.value=="emberseed,frostsalt;2;2;3;62")
    assert(s.works.beds[1] and s.works.serving and s.lab.measure.tare_g==72 and s.manuscript)
    local original=eng.save.read("living_a");assert(original:sub(1,2)=="Z1")
    assert(Interface.choose(-3))
    for i,label in ipairs(Interface.view().options) do
        if label==Words["do.save"] then assert(Interface.choose(i));break end
    end
    assert(s.rev==40 and eng.save.read("living_b"):sub(1,2)=="Z2")
    assert(eng.save.read("living_a")==original)
    assert(eng.save.write("release_migration",Codec.json({id=s.id,vow=s.world.vow,village=s.world.village,
        old_revision=39,revision=s.rev,reading=note.value,charge=s.life.charge,artifacts=2,
        liquids_g=math.floor(s.batch.yield*1000+.5)})))
    game.state.playtest_done=true
end
function playtest_verify() assert(game.state.playtest_done) end
