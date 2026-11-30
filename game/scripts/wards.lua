-- SPDX-License-Identifier: MIT
Wards={}
local W,L=Wards,Overland
local plans={
    market={"guild","granary","chapel"},
    capital={"court","granary","guild"},
    port={"quay","granary","chapel"},
    province={"granary","court","chapel"},
}
W.kinds={"guild","granary","chapel","court","quay"}
local directions={{-1,-.78},{1,-.78},{0,1}}
local weight={guild=32,granary=42,chapel=14,court=22,quay=36}

function W.generate(w)
    local roll=World.stream(w.seed,768)
    for _,site in ipairs(w.landscape.places) do
        local plan=plans[site.id]
        if plan then
            local turn=math.rad(roll(35)-18)
            local c,sn=math.cos(turn),math.sin(turn)
            local total=0
            for _,kind in ipairs(plan) do total=total+weight[kind] end
            site.wards={}
            local left=site.households
            for index,kind in ipairs(plan) do
                local axis=directions[index]
                local x,z=axis[1]*c-axis[2]*sn,axis[1]*sn+axis[2]*c
                local r=43+roll(12)
                local lots=index==#plan and left or math.floor(site.households*weight[kind]/total)
                local length=math.sqrt(x*x+z*z)
                site.wards[index]={id=site.id.."_"..kind,kind=kind,x=site.x+x*r,z=site.z+z*r,
                    dx=x/length,dz=z/length,keeper=roll(24),lots=lots}
                left=left-lots
            end
        end
    end
end

function W.plot(site,i,seed)
    local ward=site.wards[1]
    for _,candidate in ipairs(site.wards) do
        ward=candidate
        if i<=ward.lots then break end
        i=i-ward.lots
    end
    local row,slot=math.floor((i-1)/11),(i-1)%11
    local rank=ward.kind=="quay" and 6.4 or 7.1
    local cross=(slot-5)*5.9+seed%49*.04-.96
    local far=12+row*rank+math.floor(seed/49)%49*.04
    return ward.x+ward.dx*far-ward.dz*cross,ward.z+ward.dz*far+ward.dx*cross
end

function W.at(site,kind)
    for _,ward in ipairs(site.wards or {}) do if ward.kind==kind then return ward end end
end

function W.near(s,kind,metres)
    if not L.active(s) then return end
    local x,z=L.position(s)
    for _,site in ipairs(s.world.landscape.places) do
        local ward=W.at(site,kind)
        if ward and (ward.x-x)^2+(ward.z-z)^2<metres^2 then return site,ward end
    end
end

function W.room(s,kind)
    if s.land.room then return "route_closed",0 end
    local site,ward=W.near(s,kind,2.16)
    if not ward then return "route_closed",0 end
    s.land.room,s.land.ward=site.id,ward.kind
    s.x=ward.x-s.land.cx*L.chunk
    s.z=ward.z-s.land.cz*L.chunk+3
    return "land_room",4
end

function W.landmarks(s,list)
    local x,z=L.position(s)
    local ox,oz=x-s.x,z-s.z
    for _,site in ipairs(s.world.landscape.places) do
        for _,ward in ipairs(site.wards or {}) do
            if math.abs(ward.x-x)<165 and math.abs(ward.z-z)<165 then
                local sx,sz=L.building_point(L.building(site,ward),-2.65,L.hall.half_depth+1.15)
                list[#list+1]={"land_ward_"..ward.kind,sx-ox,sz-oz}
            end
        end
    end
end
