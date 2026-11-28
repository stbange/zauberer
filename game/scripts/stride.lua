-- SPDX-License-Identifier: MIT
-- Short point-to-floor movement for immersive play. Coordinates are in game metres.
Stride = {}
local radius, reach, spacing = .18, 3.5, .075

function Stride.clear(s,x,z,angle)
    if GreatTower.inside(s) then return GreatTower.clear(s,x,z,angle,radius) end
    if Overland.active(s) then return Overland.clear(s,x,z,radius) end
    if s and s.stair then
        local a=Stair.step(angle,x,z,radius)
        return a~=nil,a
    end
    if s and s.field and s.field.kind~="valley" then return RealmArt.walkable(x,z,radius) end
    return TowerArt.walkable(x,z,s and s.outside or false,radius,s and FieldMagic.crosses_water(s))
end

function Stride.position(s)
    if s and s.stair then return s.stair.angle end
    if GreatTower.inside(s) and s.tower.flight then return s.tower.flight.t end
end

function Stride.set_position(s,value)
    if s.stair then s.stair.angle=value
    else s.tower.flight.t=value end
end

local function floor_at(s,x,z)
    if GreatTower.inside(s) and s.tower.flight then
        if Stride.clear(s,x,z,Stride.position(s)) then return GreatTower.height(s,x,z) end
        return nil
    end
    if s.stair then
        local angle=Stair.step(s.stair.angle,x,z,radius)
        if angle then return Stair.floor(angle) end
        return nil
    end
    return Practice.floor_height(s,x,z)
end

-- Sweep the mage's full footprint from the standing position, including the space
-- between the head and an outstretched controller. An open endpoint alone is insufficient.
local function destination(s,x,z)
    local dx,dz=x-s.x,z-s.z
    local distance=math.sqrt(dx*dx+dz*dz)
    if distance<.25 or distance>reach then return end
    local steps=math.ceil(distance/spacing)
    local a=Stride.position(s)
    for i=1,steps do
        local clear,angle=Stride.clear(s,s.x+dx*i/steps,s.z+dz*i/steps,a)
        if not clear then return end
        a=angle
    end
    return {x=x,z=z,y=floor_at(s,x,z),steps=steps}
end

function Stride.landing(s,x,y,z,dx,dy,dz)
    local length=math.sqrt(dx*dx+dy*dy+dz*dz)
    if length<.001 or dy/length>-.10 or y<=0 then return end
    local angle=math.rad(s.yaw)
    local c,sn=math.cos(angle),math.sin(angle)
    local ox,oz=s.x+c*x+sn*z,s.z-sn*x+c*z
    local vx,vz=(c*dx+sn*dz)/length,(-sn*dx+c*dz)/length
    local vy=dy/length
    local oy=Practice.floor_height(s,s.x,s.z)+y
    local last=floor_at(s,ox,oz)
    if not last or oy<=last then return end
    local above=oy-last
    for i=1,80 do
        local t=i*spacing
        local px,pz=ox+vx*t,oz+vz*t
        local floor=floor_at(s,px,pz)
        if not floor then return end
        local gap=oy+vy*t-floor
        if gap<=0 then
            local hit=t-spacing+spacing*above/(above-gap)
            return destination(s,ox+vx*hit,oz+vz*hit)
        end
        above=gap
    end
end

local marker, mesh
local paint={color={.32,.88,.77,1},emissive={.12,.73,.52},roughness=.65,cast_shadow=false}
function Stride.mark(point,s)
    if not point then
        if marker then eng.scene.despawn(marker);marker=nil end
        return
    end
    if not marker then
        mesh=mesh or eng.asset.load_mesh("assets/meshes/landing-ring.glb")
        marker=eng.scene.spawn("xr_landing_ring")
        eng.scene.set_mesh(marker,mesh,paint)
        local pocket=s.stair and StairArt.pocket() or GreatTower.inside(s) and GreatTowerArt.pocket()
            or Overland.active(s) and OverlandArt.pocket() or TowerArt.view_pocket(s)
        eng.scene.set_pocket(marker,pocket)
    end
    -- The parish road's packed snow is 41 mm above the surrounding terrain mesh.
    local lift=s.stair and .12 or (s.outside and s.field.kind=="valley" and .055 or .035)
    eng.scene.set_pos(marker,point.x,point.y+lift,point.z)
end
