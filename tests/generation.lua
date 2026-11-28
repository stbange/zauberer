-- Validate a reproducible corpus. Supply a seed count and an optional JSON report path.
for file in io.lines("game/scripts/modules.list") do
    if file~="" and file:sub(1,1)~="#" then assert(loadfile("game/"..file))() end
end
local count=assert(tonumber(arg[1] or 96))
local special={42,1234567,1,2,2147483645,2147483646,1000000000,923711}
local next_seed=World.stream(194311,19)
local report={seeds=count,campaigns=0,repaired_candidates=0,archive_sources={},arts={},compact_arts={},ink_arts={},ink_marks={}}
local function validate(seed,vow)
    local w=World.generate(seed,vow,"favour")
    assert(World.index(w.laws),"duplicate law")
    assert(w.vow==vow and w.sites[w.lead].person==w.witness and w.sites[w.lead].faction==w.faction,"missing vow connection")
    local compact=w.laws[w.waylaw]
    assert(compact.uses==1 and compact.reach_m==6000 and compact.duration_s==10800 and compact.onset_s==30)
    local seats={}
    for _,token in ipairs(compact.order) do assert(not seats[token]);seats[token]=true end
    assert(seats.bell and seats.stone and seats.knot and compact.facing>=1 and compact.facing<=4)
    report.compact_arts[compact.art]=(report.compact_arts[compact.art] or 0)+1
    local deed=w.laws[w.inklaw]
    assert(deed.duration_s==300 and deed.watts==.10 and deed.reach_mm==150 and deed.onset_s==10)
    assert(deed.turns>=2 and deed.turns<=4 and (deed.solvent=="water" or deed.solvent=="brine"))
    assert((deed.lot==1 and deed.band=="amber" and deed.sign=="gate") or (deed.lot==2 and deed.band=="blue" and deed.sign=="return"))
    local carving=assert(Inkbench.carvings[w.inkcache])
    report.ink_arts[deed.art]=(report.ink_arts[deed.art] or 0)+1
    report.ink_marks[carving]=(report.ink_marks[carving] or 0)+1
    local cast,ritual=w.laws[1],w.laws[3]
    assert(cast.targeting=="sight" and cast.onset_s==0 and cast.duration_s<=10,"cast constraints")
    assert(ritual.targeting=="anchor" and ritual.onset_s>=600 and ritual.duration_s>3600 and ritual.reach_mm>cast.reach_mm,"ritual constraints")
    for _,axis in ipairs(Atlas.axes) do
        local site=w.sites[axis]
        assert(site.id==axis and site.person>=1 and site.person<=8 and site.faction>=1 and site.faction<=8,"invalid historical person or faction")
        assert(site.dated<w.year and #site.influence==3 and site.km>0,"dated site or coordinates")
        for _,second in pairs(w.sites) do
            assert(site.km>=second.km or site.baseline<=second.baseline,"inverted danger gradient")
        end
    end
    local plan,reason,remaining=Archive.solve(w,w.archive,Archive.stores())
    assert(plan,reason);assert(plan[#plan]=="home","no return")
    for key,n in pairs(remaining) do assert(n>=-1e-8,"negative "..key) end
    local proposed=Archive.propose(w)
    local _,changed=Archive.repair(w,proposed,Archive.stores())
    assert(Codec.save(w.archive)==Codec.save(proposed),"nondeterministic repair")
    if #changed>0 then report.repaired_candidates=report.repaired_candidates+1 end
    local art=w.laws[4].art
    report.arts[art]=(report.arts[art] or 0)+1
    local place=w.archive.backup
    report.archive_sources[place]=(report.archive_sources[place] or 0)+1
    report.campaigns=report.campaigns+1
end
for i=1,count do
    local seed=special[i] or next_seed(2000000000)
    for _,vow in ipairs(World.vows) do
        local ok,why=pcall(validate,seed,vow)
        if not ok then
            io.stderr:write(string.format("Generation failure at seed %d, vow %s: %s\n",seed,vow,tostring(why)))
            os.exit(1)
        end
    end
end
if count>=8 then assert(report.arts.rune and report.arts.enchant and report.repaired_candidates>0)
    assert(report.compact_arts.summon and report.compact_arts.ritual)
    assert(report.ink_arts.alchemy and report.ink_arts.rune and report.ink_marks.wheel and report.ink_marks.fish and report.ink_marks.sheaf) end
if arg[2] then local f=assert(io.open(arg[2],"w"));f:write(Codec.json(report),"\n");f:close() end
print(string.format("%d seeds, %d campaigns, %d proposed layouts repaired and checked",count,report.campaigns,report.repaired_candidates))
