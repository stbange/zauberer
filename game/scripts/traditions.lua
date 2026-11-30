-- SPDX-License-Identifier: MIT
Traditions={version=1,sources={"parish","port","province","order"}}
local T,L=Traditions,Overland
local cached_world,registry

function T.enabled(w)
    return w.civilization and w.landscape and (w.landscape.version or 1)>=3
end

function T.records(w)
    if cached_world==w then return registry end
    local history=w.civilization
    assert(history.tradition_version==T.version,"Unknown traditions generator")
    local years={}
    for _,event in ipairs(history.chronicle) do years[event.id]=event.year end
    local contact
    for _,delegation in ipairs(history.contacts) do
        if delegation.id=="order" then contact=delegation;break end
    end
    local pick=World.stream(w.seed,775)
    local split=math.max(years.rites,years.hill_assize)
    registry={
        parish={year=history.year-10-pick(12),root="parish",cult=history.cults[1]},
        port={year=years.port_grant+pick(9),root="port",cult=history.cults[2],
            keeper=Wards.at(L.site(w,"port"),"chapel").keeper},
        province={year=math.min(history.year-1,split+pick(8)),root="province",split=split,patron=history.houses.empire,
            keeper=Wards.at(L.site(w,"province"),"chapel").keeper,rule=pick(3)},
        order={year=contact.year,root="order",keeper=contact.house},
    }
    cached_world=w
    return registry
end

function T.at_record(s)
    if not T.enabled(s.world) or FieldMagic.height(s)>0 then return end
    if s.field.kind=="realm" and s.field.axis=="order" then
        local point=RealmArt.points.record
        if point and (s.x-point.x)^2+(s.z-point.z)^2<2.16^2 then return "order" end
    elseif L.active(s) and s.land.physical then
        local room,ward=s.land.room,s.land.ward
        if room=="parish" and not ward or (room=="port" or room=="province") and ward=="chapel" then
            local x,z=L.position(s)
            local px,pz=L.room_point(s,0,-3)
            if (x-px)^2+(z-pz)^2<2.16^2 then return room end
        end
    end
end

function T.at_archive(s)
    if not T.enabled(s.world) or not GreatTower.inside(s) or s.tower.flight
        or GreatTower.level(s)[1]~="archive" then return false end
    for _,node in ipairs(GreatTower.level(s)[4]) do
        if node[1]=="record_desk" then return (s.x-node[2])^2+(s.z-node[3])^2<2.16^2 end
    end
end

function T.passages(w,id)
    local records=T.records(w)
    local document=records[id]
    local lines={{"faith.document","faith.source."..id,document.year}}
    local cult=document.cult
    local observance="faith.mark."..records.parish.cult.form
    if cult then
        local place=L.site(w,cult.site)
        lines[2]={"history.cult."..cult.form,"history.person."..cult.god,"history.place."..place.name,cult.founded}
        if document.keeper then lines[3]={"faith.keeper","history.person."..document.keeper} end
        if id=="parish" then lines[3]={"faith.parish_rule."..records.province.rule,observance} end
    elseif id=="province" then
        lines[2]={"faith.split",document.split,"history.person."..document.patron}
        lines[3]={"faith.rule."..document.rule,observance,"history.person."..document.keeper}
    else
        lines[2]={"faith.witness","history.person."..document.keeper,"history.event."..w.civilization.event,observance}
    end
    return lines
end

function T.read(s,id)
    local account=s.civil.traditions
    return account and account[id]
end

function T.copy(s,id)
    if not id or T.at_record(s)~=id then return "history_out_of_reach",0 end
    if T.read(s,id) then return "history_already",0 end
    local source=T.records(s.world)[id]
    local account=s.civil.traditions or {}
    s.civil.traditions=account
    account[id]={root=source.root,year=source.year,at=s.life.seconds}
    local note=Practice.note(s,"faith_copied",id)
    note.tag="claim"
    note.origin=id=="parish" and "land_parish" or id=="order" and "r_record" or "land_ward_chapel"
    note.passages=T.passages(s.world,id)
    return "faith_copied",90
end

function T.compare(s)
    if not T.at_archive(s) then return "history_out_of_reach",0 end
    local parish,province=T.read(s,"parish"),T.read(s,"province")
    if not parish or not province or parish.root==province.root then return "faith_need_records",0 end
    if T.read(s,"comparison") then return "history_already",0 end
    local split=T.records(s.world).province.split
    s.civil.traditions.comparison={year=split,at=s.life.seconds}
    local note=Practice.note(s,"faith_compared")
    note.tag,note.origin="inference","record_desk"
    note.passages={{"faith.conclusion",split}}
    return "faith_compared",180
end
