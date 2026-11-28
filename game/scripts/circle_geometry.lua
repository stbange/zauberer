-- Working dimensions on the slate are in millimetres. North points down negative Z.
Circle={tower_x=1.77,tower_z=-2.62}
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

-- One step conducts through a glyph, the next across its outgoing strip.
function Circle.check(s,law,inscriptions)
    local geometry,slate=law.geometry,s.slate or blank
    local p=Circle.nodes(s)
    local cx,cz=(p[1].x+p[2].x+p[3].x)/3,(p[1].z+p[2].z+p[3].z)/3
    local alignment
    if (not geometry or geometry.compass) and s.facing~=law.facing then alignment="bearing"
    elseif geometry then
        local signed=(p[2].x-p[1].x)*(p[3].z-p[1].z)-(p[2].z-p[1].z)*(p[3].x-p[1].x)
        if signed*geometry.hand<=0 then alignment="mirror" end
    end
    for i=1,3 do
        local entering=2*(i-1)
        if inscriptions and inscriptions[i]~=law.sockets[i] then return "arc_"..i,entering end
        if alignment then return alignment,0 end
        if geometry then
            local dx,dz=p[i].x-cx,p[i].z-cz
            local dot=(dx*p[i].dx+dz*p[i].dz)/math.sqrt(dx*dx+dz*dz)
            if dot*geometry.arrows[i]<.98 then return "direction_"..i,entering end
            if not slate.joins[i] then return "open_arc_"..i,entering+1 end
            if math.abs(Circle.side(p[i],p[i%3+1])-geometry.radius*root3)>geometry.tolerance then
                return "spacing",entering+1
            end
        end
    end
    return nil,6
end

function Circle.distance(s)
    if s.field.kind~="valley" then return s.world.distance.village+s.world.sites[s.field.axis].km*1000 end
    local x,z,height=s.x,s.z,0
    if s.stair then height=Stair.floor(s.stair.angle)
    elseif Overland.active(s) then
        x,z=Overland.position(s)
        height=Overland.ground(s.world,x,z)-GreatTower.base(GreatTower.kitchen)
    elseif GreatTower.inside(s) then height=GreatTower.height(s)-GreatTower.base(GreatTower.kitchen)
    elseif s.outside then x,height,z=Parish.from_tower(s.world,x,TowerArt.ground(x,z),z)
    else
        local slate=s.slate or blank
        x,z=Circle.tower_x+slate.x/1000,Circle.tower_z+slate.z/1000
    end
    return math.sqrt((x+3.2)^2+(z+.7)^2+height^2)
end

function Circle.record(s,result,steps,test_joules)
    local slate=s.slate
    slate.impression=steps
    local note=Practice.note(s,result,table.concat(s.circle,","))
    note.tag=(result=="ritual_ok" and s.discoveries.circle) and "confirmation" or "trial"
    note.origin="circle"
    local pins=Circle.nodes(s)
    note.passages={
        {"slate.impression",math.ceil(steps/2),math.floor(steps/2)},
        {"slate.trial_frame",slate.hand==1 and "slate.cw" or "slate.ccw","bearing."..s.facing,Circle.distance(s)}}
    if test_joules then note.passages[#note.passages+1]={"slate.test_draw",test_joules} end
    for i=1,3 do
        local glyph=s.circle[i]
        note.passages[#note.passages+1]={"slate.trial_pin",i,glyph=="" and "blank" or "part."..glyph,
            slate.arrows[i]==1 and "slate.out" or "slate.in",slate.radii[i],Circle.side(pins[i],pins[i%3+1]),
            slate.joins[i] and "slate.linked" or "slate.open"}
    end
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
    slate.impression=false
    return "slate_adjusted",12
end
