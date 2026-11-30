-- SPDX-License-Identifier: MIT
-- Both sides of a district boundary use the same surveyed road lines.
DistrictRoad={}
local R=DistrictRoad
local east,north=.035,.04
local rim=5200

local function tilt(w) return Overland.hash(w.seed,752,0,0)%113-56 end

local function coordinates(w,x,z)
    local t=tilt(w)
    return x-east*z+t,z+north*x-t
end

local function point(w,u,v)
    local t=tilt(w)
    local x=(u-t+east*(v+t))/(1+east*north)
    return {x,v+t-north*x}
end

local function snap(n)
    local side=Overland.district
    return math.floor(n/side+.5)*side
end

function R.on_trunk(w,x,z)
    if x*x+z*z<=rim^2 then return false end
    local u,v=coordinates(w,x,z)
    return math.abs(u-snap(u))<4.5 or math.abs(v-snap(v))<4.5
end

function R.clear_plot(w,x,z)
    local u,v=coordinates(w,x,z)
    local function verge(n)
        local line=snap(n)
        if math.abs(n-line)>=7.5 then return n end
        return line+(n<line and -7.5 or 7.5)
    end
    local p=point(w,verge(u),verge(v))
    return p[1],p[2]
end

local function access(w,u,v,axis)
    local p=point(w,u,v)
    p.u,p.v,p.axis=u,v,axis
    return p
end

function R.spur(w,site)
    local _,v=coordinates(w,site.x,site.z)
    local side=Overland.district
    local rail=math.floor(v/side)*side
    -- The plots lie behind the square. Approach from the open side.
    local z=site.z+(rail-v)
    local u=coordinates(w,site.x,z)
    return access(w,u,rail,2)
end

function R.approaches(w,x,z)
    local u,v=coordinates(w,x,z)
    local found={}
    for _,a in ipairs({access(w,snap(u),v,1),access(w,u,snap(v),2)}) do
        if a[1]^2+a[2]^2>rim^2 then found[#found+1]=a end
    end
    return found
end

function R.junctions(w,a,b)
    local au,av=coordinates(w,a[1],a[2])
    local bu,bv=coordinates(w,b[1],b[2])
    local side=Overland.district
    local hits={}
    local function sample(x,y,axis)
        if x==y then return end
        for line=math.ceil(math.min(x,y)/side)*side,math.floor(math.max(x,y)/side)*side,side do
            local t=(line-x)/(y-x)
            local u,v=au+t*(bu-au),av+t*(bv-av)
            if axis==1 then u=line else v=line end
            local p=access(w,u,v,axis)
            if p[1]^2+p[2]^2>(rim+32)^2 then hits[#hits+1]={p=p,t=t} end
        end
    end
    sample(au,bu,1);sample(av,bv,2)
    return hits
end

local function metres(a,b)
    return math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)
end

local function outside(a,b)
    local dx,dz=b[1]-a[1],b[2]-a[2]
    local span=dx*dx+dz*dz
    if span==0 then return true end
    local t=math.max(0,math.min(1,-(a[1]*dx+a[2]*dz)/span))
    return (a[1]+t*dx)^2+(a[2]+t*dz)^2>rim^2
end

function R.between(w,a,b)
    local best,length
    local function consider(path)
        local d=0
        for i=2,#path do
            if not outside(path[i-1],path[i]) then return end
            d=d+metres(path[i-1],path[i])
        end
        if not length or d<length then best,length=path,d end
    end
    local boundary=2*Overland.district
    if a.axis==b.axis then
        if (a.axis==1 and a.u==b.u) or (a.axis==2 and a.v==b.v) then consider({a,b}) end
        local middle=a.axis==1 and snap((a.v+b.v)/2) or snap((a.u+b.u)/2)
        for _,line in ipairs({middle,-boundary,boundary}) do
            if a.axis==1 then consider({a,point(w,a.u,line),point(w,b.u,line),b})
            else consider({a,point(w,line,a.v),point(w,line,b.v),b}) end
        end
        if not best then
            for _,turn in ipairs({-boundary,boundary}) do
                if a.axis==1 then
                    local first=a.v<0 and -boundary or boundary
                    local last=b.v<0 and -boundary or boundary
                    consider({a,point(w,a.u,first),point(w,turn,first),point(w,turn,last),point(w,b.u,last),b})
                else
                    local first=a.u<0 and -boundary or boundary
                    local last=b.u<0 and -boundary or boundary
                    consider({a,point(w,first,a.v),point(w,first,turn),point(w,last,turn),point(w,last,b.v),b})
                end
            end
        end
    else
        local start,last=a,b
        if a.axis==2 then start,last=b,a end
        consider({start,point(w,start.u,last.v),last})
        if not best then
            for _,v in ipairs({-boundary,boundary}) do
                for _,u in ipairs({-boundary,boundary}) do
                    consider({start,point(w,start.u,v),point(w,u,v),point(w,u,last.v),last})
                end
            end
        end
        if best and start~=a then
            for i=1,math.floor(#best/2) do best[i],best[#best-i+1]=best[#best-i+1],best[i] end
        end
    end
    return best,length
end
