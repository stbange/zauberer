-- Each stage starts the actual application again on the same profile and command-line seed.
local ui=Interface
local worker
local function step() coroutine.yield() end
local function choose(i)
    assert(ui.choose(i),ui.mode)
    step()
    while ui.run and ui.run.pending do step() end
end
local function oath()
    assert(not ui.run and ui.mode=="walk")
    choose(-1);choose(1);choose(1)
    assert(ui.view().options[3]==Words["do.vow"])
    choose(3)
end
local function look(x,z)
    local yaw=math.deg(math.atan2(ui.x-x,ui.z-z))
    ui.look(ui.yaw-yaw,0)
end
local function exercise()
    if mortality_stage=="before" then
        oath()
        while (ui.x-.95)^2+(ui.z-2.55)^2>.075^2 do
            look(.95,2.55);eng.input.inject("up",true);step()
        end
        eng.input.inject("up",false);look(2.45,2.3);choose(-1);assert(ui.mode=="bed")
        local s=ui.run
        assert(eng.save.write("first_identity",Codec.save({id=s.id,seed=s.world.seed,
            scenery=s.world.scenery,laws=s.world.laws,person=s.world.witness})))
        choose(-3);choose(#ui.view().options)
    elseif mortality_stage=="die" then
        assert(ui.run and not ui.run.life.dead)
        choose(-1);assert(ui.mode=="bed")
        for i=1,8 do if ui.mode=="death" then break end;choose(1) end
        assert(ui.run.life.dead and ui.mode=="death")
        assert(eng.save.read("ended_"..ui.run.id))
    else
        assert(ui.mode=="death" and ui.run.life.dead)
        local before=assert(Codec.load(eng.save.read("first_identity")))
        assert(ui.run.id==before.id)
        choose(1);assert(not ui.run and ui.mode=="walk");oath()
        local s=ui.run
        assert(not s.life.dead and s.world.vow=="rescue" and s.id~=before.id)
        assert(s.world.seed~=before.seed and s.world.scenery~=before.scenery)
        assert(Codec.save(s.world.laws)~=Codec.save(before.laws) and Notebook.count(s)==0)
        assert(not s.discoveries.cast and not s.field.won and eng.save.read("ended_"..before.id))
    end
    game.state.playtest_done=true
end

function playtest_frame()
    if not worker then worker=coroutine.create(exercise) end
    local ok,why=coroutine.resume(worker);assert(ok,tostring(why))
end
function playtest_verify()
    assert(game.state.playtest_done,"Incomplete mortality stage "..mortality_stage.." in "..ui.mode)
end
