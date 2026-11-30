-- SPDX-License-Identifier: MIT
HistoryRecords={}
local R=HistoryRecords
local L=Overland
local exposure_world,exposure

function R.install(w)
    local c=w.civilization
    if (c.version or 1)<2 or c.records then return end
    local year=c.epoch
    local anchors={}
    for _,event in ipairs(c.chronicle) do anchors[event.id]=event.year end
    local epochs={common=1,tides=anchors.covenant,hearths=anchors.covenant-53,order=year-471}
    local documents={
        silt={site="parish",calendar="common",medium="strata",dated=year,written=year},
        beam={site="market",calendar="hearths",medium="timber",dated=year,written=year},
        copy={site="parish",calendar="common",medium="copy",dated=year-9,written=anchors.port_grant},
        palace={site="capital",calendar="common",medium="affidavit",dated=year,written=anchors.dispute},
        seal={site="order",calendar="order",medium="seal",dated=year,written=year},
        tide_marks={site="port",calendar="tides",medium="gauge",dated=year,written=year},
        port_tide={site="port",calendar="tides",medium="rubbing",dated=year,written=anchors.port_grant,source="tide_marks"},
        hill_notches={site="province",calendar="hearths",medium="gauge",dated=year,written=year+1},
        province_stone={site="province",calendar="hearths",medium="stone",dated=year,
            written=anchors.foundation,source="hill_notches"},
    }
    c.records={documents=documents,epochs=epochs}

    local episodes={
        {id="granary_covenant",site="market",year=anchors.port_grant+14,cause="exodus",second="port_grant"},
        {id="hill_assize",site="province",year=anchors.foundation+8,cause="foundation",second="survey"},
        {id="winter_jurisdiction",site="capital",year=math.min(c.year-1,anchors.rites+49),
            cause="hill_assize",second="granary_covenant"},
    }
    for _,event in ipairs(episodes) do c.chronicle[#c.chronicle+1]=event end
    table.sort(c.chronicle,function(a,b) return a.year<b.year or a.year==b.year and a.id<b.id end)
end

local function details(w,id)
    local records=w.civilization.records
    local document=records and records.documents[id]
    if not document then return end
    return document,document.dated-records.epochs[document.calendar]+1,
        document.source and records.documents[document.source]
end

function R.passages(w,id)
    local document,year,source=details(w,id)
    if not document then return {} end
    local lines={{"history.source_date","history.medium."..document.medium,year,"history.calendar."..document.calendar,document.written}}
    if source then lines[#lines+1]={"history.copy_source","history.source."..document.source,source.written} end
    return lines
end

function R.record(s,id,claim,note)
    local document,year=details(s.world,id)
    if not document then return end
    claim.calendar,claim.local_year=document.calendar,year
    claim.document_year,claim.root=document.written,document.source or id
    for _,line in ipairs(R.passages(s.world,id)) do note.passages[#note.passages+1]=line end
end

local observations={"silt","beam","seal","port_tide","province_stone"}

function R.independent(s)
    local proof,w=s.civil.proof,s.world.civilization
    if not w.records then
        if proof.silt and (proof.beam or proof.seal or proof.port_tide or proof.province_stone) then
            for i=2,#observations do if proof[observations[i]] then return "silt",observations[i] end end
        elseif proof.port_tide and proof.province_stone then return "port_tide","province_stone" end
        return
    end
    local first,root
    for _,id in ipairs(observations) do
        local claim=proof[id]
        if claim and claim.year==w.epoch then
            local document=w.records.documents[id]
            local origin=claim.root or document.source or id
            if not first then first,root=id,origin
            elseif origin~=root then return first,id end
        end
    end
end

function R.outcrop(w)
    local land=w.landscape
    if not land or (land.version or 1)<3 or not land.scar then return end
    if exposure_world~=w then
        local scar=land.scar
        local z=scar.centre_z
        local home=L.site(w,"parish")
        local river=L.river_x(w,z)
        local side=home.x<L.river_x(w,home.z) and -1 or 1
        local x=river+side*math.max(14,side*(scar.centre_x-river)+11)
        for _=1,4 do
            if not L.on_road(w,x,z,true) then break end
            x=x+8*side
        end
        exposure={x=x,z=z,kind=scar.kind,mm=160+L.hash(w.seed,776,math.floor(x),math.floor(z))%241}
        exposure_world=w
    end
    return exposure
end

function R.measure_outcrop(s,step)
    local point=R.outcrop(s.world)
    if not point or not L.active(s) or s.land.room or FieldMagic.height(s)>0 then return "history_out_of_reach",0 end
    local x,z=L.position(s)
    if (x-point.x)^2+(z-point.z)^2>=2.16^2 then return "history_out_of_reach",0 end
    local reading=s.civil.outcrop
    if step=="base" then
        if reading then return "history_already",0 end
        s.civil.outcrop={x=point.x,z=point.z,base=s.life.seconds}
        return "history_cut_staff",35
    end
    if step~="upper" then return "not_ready",0 end
    if not reading then return "history_cut_need_staff",0 end
    if reading.mm then return "history_already",0 end
    reading.mm,reading.kind,reading.read=point.mm,point.kind,s.life.seconds
    local note=Practice.note(s,"history_cut_measured")
    note.tag,note.origin="observation","land_outcrop"
    note.passages={{"history.cut_measure",point.mm,"history.cut_layer."..point.kind}}
    return "history_cut_measured",55
end

function R.compare_outcrop(s)
    if not GreatTower.at_station(s,"record_desk") then return "history_out_of_reach",0 end
    local reading=s.civil.outcrop
    if not reading or not reading.mm then return "history_cut_need_measure",0 end
    if reading.reference then return "history_already",0 end
    local proof=s.civil.proof
    local source=proof.port_tide and "port_tide" or proof.province_stone and "province_stone"
    if not source then return "history_cut_need_record",0 end
    reading.reference,reading.year=source,proof[source].year
    local note=Practice.note(s,"history_cut_compared")
    note.tag,note.origin="inference","record_desk"
    note.passages={{"history.cut_match",reading.year,"history.source."..source}}
    return "history_cut_compared",180
end
