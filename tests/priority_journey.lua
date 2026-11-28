-- Two mages submit the same measurements on either side of a rival's filing.
local function at_bench()
    while ui.mode~="bench" and ui.mode~="walk" do choose(-2) end
    if ui.mode=="walk" then inspect(3.04,-1.3,"bench") end
end
local function read_sheet(key)
    at_bench();label(key)
    local paper=ui.view().body
    local options={word=World.words,gesture=World.gestures,focus=World.patterns,ingredient=World.materials}
    local found={}
    for class,values in pairs(options) do
        for _,id in ipairs(values) do
            local pos=paper:find(Words["class."..class].." · "..Words["part."..id],1,true)
            if pos then found[#found+1]={pos=pos,class=class,id=id} end
        end
    end
    table.sort(found,function(a,b)return a.pos<b.pos end);assert(#found==2,paper)
    return found
end
local function run_charge(size)
    local first,second=read_sheet("loc.folio"),read_sheet("loc.plate")
    at_bench();label("loc.calorimeter");label("do.sample_"..size);at_bench()
    label("loc.spell")
    for _,half in ipairs({first,second}) do
        for _,part in ipairs(half) do label("class."..part.class);label("part."..part.id) end
    end
    label("do.cast");assert(ui.run.priority.shots[size],"Calorimeter received no pulse")
    at_bench()
end
local function save_board(name)
    if not capture_guild_views then return end
    assert(ui.flush());local s=ui.run
    local bytes=assert(eng.save.read(s.rev%2==0 and "living_b" or "living_a"))
    assert(eng.save.write("guild_"..name,bytes))
end
local function exercise()
    local s=ui.run
    if priority_leg=="small" then
        at_bench();label("loc.workshop");label("loc.tools");label("do.wheel")
        run_charge("small")
        assert(math.abs(s.priority.shots.small.joules-1000)<.001)
        choose(-2);assert(ui.flush())
    else
        assert(s.priority.shots.small and not s.priority.shots.large)
        run_charge("large");choose(-2)
        walk(.95,0);walk(.95,2.65);inspect(0,3.78,"door");label("do.depart")
        local k,b=TowerArt.landmarks.custodian,TowerArt.landmarks.priority_board
        walk(-6.6,5.9);walk(-6.6,-12.5);walk(-5,-13.7);walk(-5,-20.3);walk(.1,-24.4)
        walk(.1,k.z+.8)
        if priority_leg=="late" then
            walk(k.x,k.z+.8);inspect(k.x,k.z,"custodian");label("loc.delegation")
            for _=1,9 do label("do.watch") end
            assert(s.priority.first==s.opponents[1].id and not s.life.dead)
            choose(-2);choose(-2)
        end
        walk(b.x,b.z+1.1);inspect(b.x,b.z,"priority_board")
        local frozen=s.life.seconds;local sheets=assert(ui.view().body);tick();tick();assert(s.life.seconds==frozen)
        save_board("unsealed")
        local binder=s.stock.binder;label("do.priority_file");label("do.priority_collect")
        label("do.priority_collect")
        local p=s.priority
        assert((p.first==0)==(priority_leg=="early"))
        local data={id=s.id,first=p.first,first_second=math.floor(p.first_at+.5),filed=math.floor(p.filed+.5),
            small_milli_c=math.floor(p.shots.small.final*1000+.5),large_milli_c=math.floor(p.shots.large.final*1000+.5),
            small_j=math.floor(p.shots.small.joules+.5),large_j=math.floor(p.shots.large.joules+.5),
            binder=s.stock.binder-binder,opponent=s.opponents[1].id,read_sheets=sheets:find("1000.0 J",1,true)~=nil,
            rival_binder=p.crews[s.opponents[1].id].binder or 0,
            rival_trials=p.crews[s.opponents[1].id].shots.large and 2 or 0}
        assert(data.binder==(priority_leg=="early" and 1 or 0))
        assert(eng.save.write("guild_entry",Codec.json(data)))
        save_board("sealed")
    end
    game.state.playtest_done=true
end
function playtest_frame(f) advance(exercise,f) end
function playtest_verify() assert(game.state.playtest_done,"The winter commission is still outstanding") end
