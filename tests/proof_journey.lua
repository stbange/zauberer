-- Both continuations start with the same paid first cut and its water-blank reading.
local function read_fork(target)
    local key=({"do.proof_first","do.proof_second"})[target] or "do.proof_water"
    label(key)
    local s=ui.run
    local time,charge=s.life.seconds,s.life.charge
    label("do.proof_read")
    assert(s.life.seconds-time==4 and charge-s.life.charge==2)
    local body=ui.view().body
    local last=assert(tonumber(body:match("([%d.]+)%% of the water blank")),body)
    local note=s.notes[#s.notes]
    assert(note.kind=="proof_reading" and note.receiver==target and note.reading==math.floor(last*10+.5))
    return note.reading
end

local function picture(name)
    assert(ui.flush())
    local slot=ui.run.rev%2==0 and "living_b" or "living_a"
    assert(eng.save.write("proof_image_"..name,assert(eng.save.read(slot))))
end

local function add_material(name)
    label("loc.samples")
    local prefix=name.." · "..Words.fine.." ·"
    for i,option in ipairs(ui.view().options) do
        if option:sub(1,#prefix)==prefix then choose(i);return end
    end
    error("Missing weighed material "..name)
end

local function prepare(s)
    visit_glassmaker();label("do.borrow");assert(s.tools.condenser)
    label("loc.register")
    local text=ui.view().body
    local a,b=text:match("Weigh fine (.-) before fine (.-)%.")
    local turns=assert(tonumber(text:match("Mark (%d+)")),text)
    assert(a and b,text);choose(-2);label("loc.proof_card")
    local card=ui.view().body
    local target=assert(tonumber(card:match("passed ([%d.]+)%%")),card)
    local before=Atlas.load(s)
    label("do.proof_trade");assert(s.lab.proof.papers==2 and math.abs(Atlas.load(s)-before-.740)<1e-6)
    return_from_glassmaker()
    walk(-1.3,2.7);walk(-1.4,-.58);inspect(-3.2,-.7,"hearth");label("do.wood");label("do.light");choose(-2)
    walk(1.92,-.35);at_bench();label("loc.alchemy");label("do.connect");label("do.prime")
    add_material(a);add_material(b);label("loc.proof");label("do.proof_mount");assert(s.lab.proof.where=="bench")
    label("do.proof_dose")
    assert(read_fork(0)==1000);choose(-2)
    if proof_early_receiver==2 then label("do.swap") end
    label("do.collect");assert(s.batch.stage==1)
    local r=s.batch.receiver
    label("loc.proof");local short=read_fork(r);label("do.proof_path");local long=read_fork(r)
    assert(short==832 and long==692)
    label("do.proof_path");read_fork(r);picture("early")
    assert(eng.save.write("proof_observed",Codec.save({target=math.floor(target*10+.5),early=r,short=short,long=long,turns=turns})))
end

local function finish(s,branch)
    local seen=assert(Codec.load(eng.save.read("proof_observed")))
    assert(s.batch.stage==1 and s.lab.proof.last.reading==seen.short and s.lab.proof.zeroed)
    local before=s.life.seconds
    choose(-3);local page=ui.view().body
    local line=string.format(Words["proof.result"],Words["proof.target"..seen.early],10,seen.short/10)
    assert(page:find(line,1,true),page);choose(-2);assert(s.life.seconds==before)
    at_bench();label("loc.alchemy")
    if branch=="split" then label("do.swap")
    elseif branch=="drained" then
        label("loc.thermal");for i=1,6 do label("do.decant") end;choose(-2)
        assert(s.batch.collected[s.batch.receiver]==0 and s.batch.cuts[s.batch.receiver]==0)
    end
    label("do.collect");assert(s.batch.stage==2)
    local r=s.batch.receiver;label("loc.proof");local measured=read_fork(r)
    picture(branch)
    label("do.proof_path");local long=read_fork(r)
    assert(math.abs(long/1000-(measured/1000)^2)<.002)
    local choose_r=r
    if branch=="split" then
        assert(measured==575 and long==331)
        choose_r=math.abs(seen.short-seen.target)<math.abs(measured-seen.target) and seen.early or r
    elseif branch=="drained" then assert(measured==575 and measured==seen.target)
    else assert(measured==667 and math.abs(measured-seen.target)>50) end
    choose(-2);label("do.mix"..choose_r)
    for i=1,seen.turns do label("do.shake") end
    label("do.redistil")
    local result=s.experiments[#s.experiments]
    assert(result.kind==(branch=="pooled" and "clouded" or "blue_ring"),result.kind)
    local tracer=s.batch.tracer
    local function nmol(v) return math.floor(1000*v+.5) end
    local data={id=s.id,branch=branch,target=seen.target,early_receiver=seen.early,early=seen.short,
        early_long=seen.long,measured=measured,long=long,bound=choose_r,result=result.kind,
        yield_g=math.floor(1000*s.batch.yield+.5),fixed_nmol=nmol(tracer.fixed),retort_nmol=nmol(tracer.retort),
        caught_nmol=nmol(tracer.receivers[1]+tracer.receivers[2]),waste_nmol=nmol(tracer.waste)}
    assert(data.fixed_nmol+data.retort_nmol+data.caught_nmol+data.waste_nmol==2000)
    assert(eng.save.write("proof_outcome",Codec.json(data)))
end

local function exercise()
    if proof_stage=="prepare" then prepare(ui.run) else finish(ui.run,proof_stage) end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The fork trial did not finish") end
