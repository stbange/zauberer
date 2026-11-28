-- Working dimensions on the slate are in millimetres. North points down negative Z.
Circle={}
local radians=math.pi/180
local root3=math.sqrt(3)
local blank={radii={400,400,400},arrows={1,1,1},joins={true,true,true},hand=1,x=0,z=0}

function Circle.install(s)
    if not s.slate then
        s.slate={radii={400,400,400},arrows={1,1,1},joins={true,true,true},hand=1,x=0,z=0}
    end
end

function Circle.design(seed)
    local pick=World.stream(seed,101)
    return {radius=360+20*pick(3),tolerance=7,hand=pick(2)==1 and 1 or -1,
        arrows={pick(2)==1 and 1 or -1,pick(2)==1 and 1 or -1,pick(2)==1 and 1 or -1},
        compass=pick(3)~=1}
end

function Circle.nodes(s)
    local slate=s.slate or blank
    local nodes={}
    for i=1,3 do
        local angle=((s.facing-1)*90+slate.hand*(i-1)*120)*radians
        local dx,dz=math.sin(angle),-math.cos(angle)
        local radius=slate.radii[i]
        nodes[i]={x=slate.x+radius*dx,z=slate.z+radius*dz,
            dx=slate.arrows[i]*dx,dz=slate.arrows[i]*dz,angle=angle/radians}
    end
    return nodes
end

function Circle.side(a,b)
    return math.sqrt((a.x-b.x)^2+(a.z-b.z)^2)
end

function Circle.check(s,law)
    local geometry=law.geometry
    if (not geometry or geometry.compass) and s.facing~=law.facing then return "bearing" end
    if not geometry then return nil end
    local slate=s.slate or blank
    local p=Circle.nodes(s)
    local signed=(p[2].x-p[1].x)*(p[3].z-p[1].z)-(p[2].z-p[1].z)*(p[3].x-p[1].x)
    if signed*geometry.hand<=0 then return "mirror" end
    local cx,cz=(p[1].x+p[2].x+p[3].x)/3,(p[1].z+p[2].z+p[3].z)/3
    for i=1,3 do
        if not slate.joins[i] then return "open_arc_"..i end
        if math.abs(Circle.side(p[i],p[i%3+1])-geometry.radius*root3)>geometry.tolerance then return "spacing" end
        local dx,dz=p[i].x-cx,p[i].z-cz
        local dot=(dx*p[i].dx+dz*p[i].dz)/math.sqrt(dx*dx+dz*dz)
        if dot*geometry.arrows[i]<.98 then return "direction_"..i end
    end
end

function Circle.distance(s)
    if s.field.kind~="valley" then return s.world.sites[s.field.axis].km*1000 end
    local height=s.stair and Stair.floor(s.stair.angle) or s.outside and -8 or 0
    return math.sqrt((s.x+3.2)^2+(s.z+.7)^2+height^2)
end

function Circle.edit(s,action,index)
    local slate=s.slate
    if action=="slate_mirror" then slate.hand=-slate.hand
    elseif action=="slate_turn" then s.facing=s.facing%4+1
    elseif action=="slate_x" or action=="slate_z" then
        local key=action=="slate_x" and "x" or "z"
        slate[key]=math.max(-80,math.min(80,slate[key]+index))
    elseif index and type(index)=="number" and index>=1 and index<=3 then
        if action=="slate_reverse" then slate.arrows[index]=-slate.arrows[index]
        elseif action=="slate_join" then slate.joins[index]=not slate.joins[index]
        elseif action=="slate_outer" or action=="slate_inner" then
            local step=action=="slate_outer" and 20 or -20
            slate.radii[index]=math.max(320,math.min(480,slate.radii[index]+step))
        else return "not_ready",0 end
    else return "not_ready",0 end
    return "slate_adjusted",12
end
