-- SPDX-License-Identifier: MIT
-- Capillary distances are in millimetres, water is in kilograms and colourant in milligrams.
Inkbench={baseline=10,sheet_mm=85,water_kg=.020,solvents={"water","brine"},colours={"blue","amber"},
    carvings={"wheel","fish","sheaf"},x=3.36,z=.46}

-- Reference lots are measured on the same sized cellulose strips, with the same two eluents.
local reference={
    {water={blue=.32,amber=.75},brine={blue=.23,amber=.61}},
    {water={blue=.57,amber=.78},brine={blue=.44,amber=.68}}
}

function Inkbench.extend(w)
    if w.inklaw then return end
    local d=World.stream(w.seed,340)
    local law={family="reveal",target="parish_deed",targeting="surface",reach_mm=150,onset_s=10,duration_s=300,
        watts=.10,art=d(2)==1 and "alchemy" or "rune",lot=d(2),solvent=Inkbench.solvents[d(2)],turns=1+d(3)}
    law.band=law.lot==1 and "amber" or "blue"
    law.sign=law.lot==1 and "gate" or "return"
    assert(not assert(World.index(w.laws))[World.signature(law)],"Duplicate deed revelation")
    w.laws[#w.laws+1]=law;w.inklaw=#w.laws
    w.inkcache=World.stream(w.scenery,341)(3)
end

function Inkbench.install(s)
    Inkbench.extend(s.world)
    s.ink=s.ink or {where="guild",pledge=0,threads=3,strips=4,salt_g=1.2,solvent="water",depth=2,lid=true,
        issued=0,waste=0,spent=0,dug={},lens="cache",lifts=0,mark="",method="",visible_until=0}
end

function Inkbench.law(s) return s.world.laws[s.world.inklaw] end
function Inkbench.weight(s)
    local j=s.ink
    return j and ((j.where=="pack" and .085 or 0)+(j.lens=="pack" and .110 or 0)) or 0
end

function Inkbench.visible(s)
    return s.ink.visible_until>s.life.seconds
end

function Inkbench.marker_at(house,i)
    local side=house.x<0 and -1 or 1
    return side*(4.3+(i-1)*4.7),-60.9
end
function Inkbench.marker(s,i) return Inkbench.marker_at(s.world.copyhouse,i) end

function Inkbench.at(s,site)
    if site=="bench" then
        local distance=math.min((s.x-3.04)^2+(s.z+1.3)^2,(s.x-3.26)^2+(s.z-.46)^2)
        return not s.outside and not s.stair and s.field.kind=="valley" and distance<2.22^2
    end
    if site=="guild" then
        local h=s.world.copyhouse
        return s.outside and s.field.kind=="valley" and (s.x-h.x+.24)^2+(s.z-h.z+.24)^2<2.22^2 and Scriptorium.resident(s)
    end
    if not s.outside or s.field.kind~="valley" then return false end
    local x,z=Inkbench.marker(s,site)
    return (s.x-x)^2+(s.z-z)^2<=2.22^2
end

function Inkbench.front(run)
    return math.min(Inkbench.sheet_mm,run.depth+math.sqrt(run.wick))
end

function Inkbench.band(run,colour)
    local fraction=reference[run.lot][run.solvent][colour]
    return Inkbench.baseline+fraction*math.max(0,Inkbench.front(run)-Inkbench.baseline)
end

function Inkbench.advance(s,dt)
    local j=s.ink;local r=j and j.run
    if not r or r.phase~="wet" then return end
    -- Effective wicking coefficient at 20 C, scaled by the viscosity change near room temperature.
    local coefficient=(r.solvent=="water" and 16 or 13)*math.exp(.023*(math.max(-2,math.min(32,s.life.room))-20))
    local rate=coefficient*(j.lid and 1 or .70)
    local limit=(Inkbench.sheet_mm-r.depth)^2
    local remaining=(limit-r.wick)/rate
    r.elapsed=r.elapsed+math.min(dt,remaining)
    r.wick=math.min(limit,r.wick+rate*dt)
    if dt>=remaining then r.phase="edge" end
end

local function record(s,kind)
    local n=Practice.note(s,kind);n.tag="trial";n.origin="inkbench";return n
end

local function abandon(j)
    if j.run then j.waste=j.waste+j.run.blue+j.run.amber end
    if j.extract then j.waste=j.waste+j.extract.mg end
    j.run=nil;j.extract=nil
end

local function source(s,id)
    if not Inkbench.at(s,"guild") then return "ink_lender_away",0 end
    local j=s.ink
    if id=="ink_loan" then
        if j.where~="guild" then return "ink_out",0 end
        if Atlas.load(s)+.085>Atlas.capacity(s) then return "pack_full",0 end
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        j.pledge=1;j.where="pack";return "ink_borrowed",20
    elseif id=="ink_return" then
        if j.where~="pack" then return "ink_not_carried",0 end
        j.where="guild";s.stock.binder=s.stock.binder+j.pledge;j.pledge=0;return "ink_returned",20
    elseif id=="ink_supply" then
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        j.strips=j.strips+3;j.threads=j.threads+3;j.salt_g=j.salt_g+.6;return "ink_restocked",25
    end
end

local function dig(s,i)
    if type(i)~="number" or i~=math.floor(i) or i<1 or i>3 or not Inkbench.at(s,i) then return "ink_far",0 end
    local j=s.ink
    if not j.dug[i] then j.dug[i]=true;j.lifts=j.lifts+1;return "ink_opened",180 end
    if i~=s.world.inkcache or j.lens~="cache" then return "ink_stone_empty",0 end
    if Atlas.load(s)+.110>Atlas.capacity(s) then return "pack_full",0 end
    j.lens="pack";s.stock.binder=s.stock.binder+2;record(s,"ink_cache_found").origin="ink_stone_"..i
    return "ink_cache_found",20
end

local function strip(s,id,v)
    local j=s.ink;local r=j.run
    if id=="ink_strip" then
        if j.strips<=0 then return "ink_no_strip",0 end
        abandon(j);j.strips=j.strips-1;j.run={phase="blank",blue=0,amber=0,wick=0,elapsed=0,depth=j.depth}
        return "ink_mounted",5
    elseif id=="ink_spot" then
        if not r or r.phase~="blank" or j.where~="bench" then return "ink_need_blank",0 end
        if j.threads<=0 then return "ink_no_thread",0 end
        j.threads=j.threads-1;j.issued=j.issued+2;r.lot=Inkbench.law(s).lot
        r.blue=.8;r.amber=1.2;r.phase="spotted";return "ink_spotted",5
    elseif id=="ink_dip" then
        if not r or r.phase~="spotted" then return "ink_need_spot",0 end
        if j.solvent=="brine" and j.salt_g+.000001<.20 then return "ink_no_salt",0 end
        if not Practice.take(s.stock,"water",Inkbench.water_kg) then return "empty",0 end
        if j.solvent=="brine" then j.salt_g=math.max(0,j.salt_g-.20) end
        r.depth=j.depth;r.solvent=j.solvent
        if r.depth>=Inkbench.baseline then
            j.waste=j.waste+r.blue+r.amber;r.blue=0;r.amber=0;r.phase="washed";return "ink_washed",3
        end
        r.phase="wet";return "ink_wicking",3
    elseif id=="ink_stop" then
        if not r or (r.phase~="wet" and r.phase~="edge") then return "ink_dry",0 end
        r.phase=r.phase=="edge" and "overrun" or "dry";return "ink_blotted",4
    elseif id=="ink_read" then
        if not r or (r.phase~="dry" and r.phase~="overrun") then return "ink_dry",0 end
        local travel=Inkbench.front(r)-Inkbench.baseline
        if travel<18 or r.phase=="overrun" or r.blue<=0 or r.amber<=0 then return "ink_no_reading",0 end
        local scale=j.lens=="bench" and 10 or 1
        local function read(mm) return math.floor(mm*scale+.5)/scale end
        local n=record(s,"ink_reading");n.front=read(Inkbench.front(r));n.blue=read(Inkbench.band(r,"blue"))
        n.amber=read(Inkbench.band(r,"amber"));n.solvent=r.solvent;n.elapsed=r.elapsed
        r.read=true;j.last=n;return "ink_reading",3
    elseif id=="ink_cut" then
        if not r or not r.read or (v~="blue" and v~="amber") or r[v]<=0 then return "ink_no_cut",0 end
        if j.extract then j.waste=j.waste+j.extract.mg end
        j.extract={band=v,mg=r[v],solvent=r.solvent,turns=0,eluted=false};r[v]=0
        return "ink_cut",6
    end
end

function Inkbench.act(s,id,v)
    if id:sub(1,4)~="ink_" then return nil end
    if id=="ink_loan" or id=="ink_supply" or id=="ink_return" then return source(s,id) end
    if id=="ink_dig" then return dig(s,v) end
    if not Inkbench.at(s,"bench") then return "ink_far",0 end
    local j,l=s.ink,Inkbench.law(s)
    if id=="ink_mount" then
        if j.where~="pack" then return "ink_not_carried",0 end
        j.where="bench";return "ink_unfolded",8
    elseif id=="ink_pack" then
        if j.where~="bench" then return "ink_not_carried",0 end
        if Atlas.load(s)+.085>Atlas.capacity(s) then return "pack_full",0 end
        j.where="pack";return "ink_packed",8
    elseif id=="ink_loupe" then
        if j.lens~="pack" then return "ink_lens_missing",0 end
        j.lens="bench";return "ink_lens_fitted",8
    elseif id=="ink_focus" and (v==25 or v==45 or v==65) then
        if j.lens~="bench" then return "ink_lens_missing",0 end
        j.focus=v;return "ink_setting",2
    elseif id=="ink_solvent" and (v=="water" or v=="brine") then j.solvent=v;return "ink_setting",2
    elseif id=="ink_depth" and (v==2 or v==5 or v==12) then j.depth=v;return "ink_setting",2
    elseif id=="ink_lid" then j.lid=not j.lid;return "ink_setting",2
    elseif id=="ink_wait" then return "ink_waited",30
    elseif id=="ink_elute" then
        if not j.extract or j.extract.eluted then return "ink_no_cut",0 end
        if not Practice.take(s.stock,"water",.025) then return "empty",0 end
        j.extract.eluted=true;return "ink_eluted",5
    elseif id=="ink_rock" then
        if not j.extract or not j.extract.eluted then return "ink_need_eluent",0 end
        j.extract.turns=j.extract.turns+1;return "ink_rocked",3
    elseif id=="ink_mark" and (v=="source" or v=="gate" or v=="return") then j.mark=v;return "ink_setting",4
    elseif id=="ink_method" and (v=="alchemy" or v=="rune") then j.method=v;return "ink_setting",3
    elseif id=="ink_reveal" then
        if j.where~="bench" or not j.run or not j.run.read then return "ink_no_reading",0 end
        if Inkbench.visible(s) then return "ink_already_lit",0 end
        if j.method~="rune" and j.method~="alchemy" then return "ink_select",0 end
        if s.life.charge<l.watts*l.duration_s then return "no_charge",0 end
        local valid=j.method==l.art and j.run.solvent==l.solvent
        if j.method=="alchemy" then
            local x=j.extract
            if not x or not x.eluted then return "ink_need_eluent",0 end
            valid=valid and x.band==l.band and x.turns==l.turns
            j.spent=j.spent+x.mg;j.extract=nil
        else
            if not Practice.take(s.stock,"chalk",1) then return "empty",0 end
            valid=valid and j.mark==l.sign
        end
        if not valid then return "ink_silent",l.onset_s end
        s.life.charge=s.life.charge-l.watts*l.duration_s
        j.visible_until=s.life.seconds+l.onset_s+l.duration_s;return "ink_visible",l.onset_s
    elseif id=="ink_copy" then
        if not Inkbench.visible(s) or j.where~="bench" then return "ink_faded",0 end
        if j.deed_note then return "already_copied",0 end
        if j.visible_until-s.life.seconds<20 then return "ink_fading",0 end
        local n=record(s,"ink_deed");local site=s.world.sites[s.world.lead]
        n.tag="claim";n.origin="vellum";n.carving=Inkbench.carvings[s.world.inkcache];n.year=site.dated;n.person=site.person;n.faction=site.faction
        j.deed_note=n;return "ink_deed",20
    else
        local msg,cost=strip(s,id,v)
        if msg then return msg,cost end
        return "not_ready",0
    end
end
