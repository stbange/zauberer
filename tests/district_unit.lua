-- SPDX-License-Identifier: MIT
local L,R=Overland,DistrictRoad

local function survey(w,path)
    assert(path and #path>=2)
    for i=2,#path do
        local a,b=path[i-1],path[i]
        local count=math.max(1,math.ceil(math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)/11))
        for j=0,count do
            local x,z=a[1]+(b[1]-a[1])*j/count,a[2]+(b[2]-a[2])*j/count
            assert(L.on_road(w,x,z) and not L.water(w,x,z),"Gap in the survey at "..x..", "..z)
        end
    end
end

local function expedition(seed,dx,dz)
    local w=World.generate(seed,"research","comfort",GreatTower.version)
    local start,finish=assert(L.district_at(w,dx,dz)),assert(L.district_at(w,dx-1,dz))
    local s={world=w,outside=true,field={kind="valley"}}
    L.place(s,start.x,start.z)
    local neighbours=L.district_destinations(s)
    assert(L.remote(s).id==start.id and neighbours[1].site.id==start.id and #neighbours>1)
    assert(L.select_road(s,"unmapped")==nil)
    assert(R.on_trunk(w,unpack(finish.road)))
    for _,p in ipairs(L.plots(w,finish)) do assert(not R.on_trunk(w,p.x,p.z)) end
    local path=L.select_road(s,finish.id)
    survey(w,path)
    local tx,tz,length=L.road_direction(s,path)
    assert(math.abs(tx-start.x)<.001 and tz<start.z and length>3000)
    L.place(s,finish.x,finish.z)
    assert(select(3,L.road_direction(s,path))==0)
    local home=L.select_road(s,"gate")
    survey(w,home)
    assert(home[#home][1]==0 and home[#home][2]==GreatTower.gate.z)
    local province=L.site(w,"province")
    L.place(s,province.x,province.z)
    assert(L.select_road(s,"gate")==nil)
    local near=L.remote(s)
    local named=L.select_road(s,near.id)
    survey(w,named)
    L.place(s,near.x+14,near.z-50)
    assert(L.select_road(s,near.id))
end

expedition(52,16,-7)
expedition(493,-16,-1)

local w=World.generate(21,"research","comfort",GreatTower.version)
local function row(x,z) return R.approaches(w,x,z)[2] end
local a,b=row(9200,5),row(-9700,37)
local paved=assert(R.between(w,a,b))
survey(w,paved)
assert(#paved>=4)
