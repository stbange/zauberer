-- SPDX-License-Identifier: MIT
-- Shared movement collision and thresholds. Coordinates are in game metres.
Stride = {}
local radius=.18

function Stride.clear(s,x,z,angle)
    if GreatTower.inside(s) then return GreatTower.clear(s,x,z,angle,radius) end
    if Overland.active(s) then return Overland.clear(s,x,z,radius) end
    if s and s.stair then
        local a=Stair.step(angle,x,z,radius)
        return a~=nil,a
    end
    if Hell.on_stair(s) then return Hell.clear(s,x,z,radius) end
    if s and s.field and s.field.kind~="valley" then return RealmArt.walkable(x,z,radius) end
    return TowerArt.walkable(x,z,s and s.outside or false,radius,s and (s.swimming or FieldMagic.crosses_water(s)))
end

function Stride.position(s)
    if s and s.stair then return s.stair.angle end
    if GreatTower.inside(s) and s.tower.flight then return s.tower.flight.t end
end

function Stride.set_position(s,value)
    if s.stair then s.stair.angle=value
    else s.tower.flight.t=value end
end

function Stride.walk(s,x,z,xx,zz)
    if x==xx and z==zz then return true end
    local hell=Hell.walk(s,x,z,xx,zz,radius)
    if hell~=nil then return hell end
    if s and s.tower then
        local crossed=Overland.step_gate(s,x,z,xx,zz,radius)
        if crossed~=nil then return crossed end
        local entered=Overland.step_hall(s,x,z,xx,zz,radius)
        if entered~=nil then return entered end
        if GreatTower.inside(s) then return GreatTower.walk(s,x,z,xx,zz,radius) end
    end
    local clear,position=Stride.clear(s,xx,zz,Stride.position(s))
    if clear and position then Stride.set_position(s,position) end
    return clear
end
