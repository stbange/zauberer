-- SPDX-License-Identifier: MIT
-- Every circle keeps its own chamber, on one continuous surveyed descent.
Hell={x=150}
local span,count=34,15
local passages={}

function Hell.centre(level) return -180-span*level end
function Hell.base(level) return -8-3.4*level end

function Hell.passage(level)
    if level<0 or level>=3 then return end
    if not passages[level] then
        passages[level]={upper=Hell.centre(level)-11.65,lower=Hell.centre(level+1)+10.25,
            high=Hell.base(level)-1.08,low=Hell.base(level+1),width=2.46,treads=count}
    end
    return passages[level]
end

function Hell.active(s)
    local f=s and s.field
    return f and f.kind=="realm" and f.axis=="hell" and f.hell
end

function Hell.on_stair(s)
    return Hell.active(s) and s.field.hell.stair~=nil
end

function Hell.height(p,z)
    local phase=math.max(0,math.min(1,(p.upper-z)/(p.upper-p.lower)))
    return p.high+(p.low-p.high)*math.floor(phase*p.treads+1e-9)/p.treads
end

function Hell.floor(s,z) return Hell.height(Hell.passage(s.field.hell.stair),z) end

function Hell.clear(s,x,z,radius)
    local p=Hell.passage(s.field.hell.stair)
    return math.abs(x-Hell.x)<p.width/2-radius and z>=p.lower and z<=p.upper
end

function Hell.open(s,level) return s.field.hell.open[level+1] end

function Hell.restore(s)
    local f=s.field
    if f.hell then return end
    local open={}
    for level=1,math.max(f.level,f.depth or 0) do open[level]=true end
    f.hell={open=open}
    s.z=s.z-span*f.level
end

function Hell.at_gate(s)
    local z=Hell.centre(s.field.level)-10.5
    return (s.x-Hell.x)^2+(s.z-z)^2<2.45^2
end

function Hell.walk(s,x,z,xx,zz,radius)
    if not Hell.active(s) then return end
    local f,h=s.field,s.field.hell
    if h.stair~=nil then
        local p=Hell.passage(h.stair)
        if math.abs(xx-Hell.x)>=p.width/2-radius then return false end
        if zz>p.upper then
            f.level,h.stair=h.stair,nil
        elseif zz<p.lower then
            f.level,h.stair=h.stair+1,nil
            f.depth=math.max(f.depth or 0,f.level)
        end
        return true
    end
    local down,up=Hell.passage(f.level),Hell.passage(f.level-1)
    if down and z>=down.upper and zz<down.upper then
        if not Hell.open(s,f.level) or FieldMagic.height(s)>0 or math.abs(xx-Hell.x)>=down.width/2-radius then return false end
        h.stair=f.level
        return true
    elseif up and z<=up.lower and zz>up.lower then
        if not Hell.open(s,f.level-1) or FieldMagic.height(s)>0 or math.abs(xx-Hell.x)>=up.width/2-radius then return false end
        h.stair=f.level-1
        return true
    end
end
