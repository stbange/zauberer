-- SPDX-License-Identifier: MIT
Polities={version=1}
local P=Polities
P.rolls={"kingdom","league","quays","province","empire"}
local cached_world,cached_history,registry

local function empire_seat(w)
    local L=Overland
    local port=L.site(w,"port")
    local dx,dz=math.floor(port.x/L.district)+1,math.floor(port.z/L.district)-1
    local strongest
    for x=dx,dx+3 do
        for z=dz-3,dz do
            local site=L.district_at(w,x,z)
            if site and (not strongest or site.households>strongest.households) then strongest=site end
        end
    end
    return strongest and strongest.id or "port"
end

local function reigns(name,first,last,rule,house,pick)
    local result={}
    for i=1,4 do
        local year=first+math.floor((last-first)*(i-1)/4)
        local born=year-(23+pick(17))
        local predecessor=result[i-1]
        local appointment=i==1 and "founding" or rule
        local parent
        if predecessor then
            predecessor.ended=year
            if rule=="inheritance" then
                born=math.max(born,predecessor.born+17)
                if born<=year-16 then parent=predecessor.id
                else born,appointment=year-27,"ratification" end
            end
        end
        result[i]={id=name.."-"..i,name=i==4 and house or pick(24),began=year,born=born,
            predecessor=predecessor and predecessor.id,parent=parent,appointment=appointment}
    end
    return result
end

function P.government(w)
    local history=w.civilization
    if cached_world==w and cached_history==history.version then return registry end
    -- Only manuscript copies belong to campaign state. Derive the static registry from the survey and chronicle.
    assert(history.government_version==P.version,"Unknown government generator")
    local anchor={}
    for _,event in ipairs(history.chronicle) do anchor[event.id]=event.year end
    local pick=World.stream(w.seed,772)
    local empire=empire_seat(w)
    local harbour_event=anchor.port_grant and "port_grant" or "settlement"
    local founding=anchor.covenant+39+pick(29)
    local accord=math.max(anchor[harbour_event],anchor.foundation)+3+pick(21)
    local charter=anchor[harbour_event]+1+pick(6)
    local term=history.year
    registry={version=P.version,accord=accord,levy=4+pick(9),
        kingdom={seat="capital",since=anchor.foundation,cause="foundation",
            reigns=reigns("royal",anchor.foundation,term,history.succession,history.houses.crown,pick)},
        empire={seat=empire,since=founding,cause="covenant",
            reigns=reigns("imperial",founding,term,"inheritance",history.houses.empire,pick)},
        league={seat="market",since=charter,cause=harbour_event,
            reigns=reigns("league",charter,term,"election",pick(24),pick)},
        documents={
            kingdom={site="capital",ward="court",dated=anchor.foundation,written=term-2,polity="kingdom"},
            league={site="market",ward="guild",dated=charter,written=term-3,polity="league"},
            quays={site="port",ward="quay",dated=accord,written=accord+15,source="compact"},
            province={site="province",ward="court",dated=accord,written=accord+9,source="compact"},
            empire={site=empire,dated=founding,written=term-4,polity="empire"},
        },
        compact={id="compact",dated=accord,written=accord,cause=harbour_event,parties={"empire","kingdom","league"}},
    }
    cached_world,cached_history=w,history.version
    return registry
end

function P.known_seat(s)
    local archive=s.civil and s.civil.rolls
    if archive and (archive.quays or archive.province or archive.empire) then
        return Overland.site(s.world,P.government(s.world).empire.seat)
    end
end

function P.at_desk(s)
    if not Overland.active(s) or not s.land.physical then return end
    local gov=P.government(s.world)
    for _,id in ipairs(P.rolls) do
        local document=gov.documents[id]
        if s.land.room==document.site and s.land.ward==document.ward then
            local x,z=Overland.position(s)
            local qx,qz=Overland.room_point(s,0,-3)
            if (x-qx)^2+(z-qz)^2<2.8^2 then return id end
        end
    end
end

local function place_name(w,id)
    return "history.place."..assert(Overland.site(w,id)).name
end

function P.passages(w,id)
    local g=P.government(w)
    local d=g.documents[id]
    local lines={{"polity.manuscript","loc.roll_"..id,place_name(w,d.site),d.written,d.dated}}
    if d.source then
        lines[#lines+1]={"polity.counterpart",g.compact.written}
        lines[#lines+1]={"polity.terms."..id,g.levy,place_name(w,g.empire.seat)}
    else
        local country=g[d.polity]
        lines[#lines+1]={"polity.foundation."..d.polity,country.since,"history.event."..country.cause}
        for _,r in ipairs(country.reigns) do
            local kind=r.ended and "polity.tenure" or "polity.incumbent"
            local person="history.person."..r.name
            local manner="polity.accession."..r.appointment
            if r.ended then lines[#lines+1]={kind,r.began,r.ended,person,manner}
            else lines[#lines+1]={kind,r.began,person,manner} end
        end
    end
    return lines
end

function P.copy(s,id)
    if type(id)~="string" or P.at_desk(s)~=id then return "history_out_of_reach",0 end
    s.civil.rolls=s.civil.rolls or {}
    if s.civil.rolls[id] then return "history_already",0 end
    local document=P.government(s.world).documents[id]
    s.civil.rolls[id]={at=s.life.seconds,root=document.source or id,dated=document.dated}
    local note=Practice.note(s,"history_roll_copied",id)
    note.tag="claim"
    note.origin=document.ward and "land_ward_"..document.ward or "land_remote"
    note.passages=P.passages(s.world,id)
    return "history_roll_copied",90
end
