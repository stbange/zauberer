-- SPDX-License-Identifier: MIT
Bailiff={}
local B,T=Bailiff,GreatTower

function B.loan(s)
    local m=s.tower and s.tower.experiments
    return m and m.key and m.key.lower and m.key
end

function B.door(loan)
    return T.door(loan.lower+(loan.upper and 1 or 0),loan.lane,not loan.upper)
end

function B.holds(s,door)
    local loan=B.loan(s)
    return loan and loan.lower==door.lower and loan.lane==door.lane and loan.upper==(door.t==1)
end

local function reach(s,door,metres)
    return (s.x-door.x)^2+(s.z-door.z)^2<metres^2
end

function B.target(s)
    if not T.inside(s) or s.tower.floor~=10 or s.tower.flight then return end
    for _,door in ipairs(T.doors(s.tower.floor)) do
        if T.door_barred(s,door) and reach(s,door,2.16) then return door end
    end
end

function B.borrow(s,law,m)
    local door=B.target(s)
    if not door or m.key then return 0 end
    FieldMagic.bind(s,law,"keykeeper",5)
    m.key={lower=door.lower,lane=door.lane,upper=door.t==1,expires=s.life.seconds+law.duration_s}
    T.set_bar(s,door,false)
    local keeper=FieldMagic.state(s).servant
    keeper.order="guard"
    keeper.x,keeper.z=door.x-door.nx*1.1+door.nz*1.14,door.z-door.nz*1.1-door.nx*1.14
    return 1
end

local function settle(s,loan,door)
    if T.doorway_occupied(s,door) then
        loan.returning=true
        return false
    end
    T.set_bar(s,door,true)
    local p=FieldMagic.state(s)
    if p.servant and p.servant.profile=="keykeeper" then p.servant=nil end
    local m=s.tower.experiments
    m.key_receipt={door=door.id,returned=s.life.seconds,expires=loan.expires,blocked=loan.returning or false}
    m.key=nil
    local note=Practice.note(s,"field_key_returned")
    note.passages={{"field.key_returned","loc."..door.id}}
    return true
end

function B.request(s)
    local loan=B.loan(s)
    if not loan then return "field_no_servant",0 end
    local door=B.door(loan)
    local _,floor=T.doorway_occupied(s,door)
    if not floor or not reach(s,door,2.16) then return "field_key_away",0 end
    if not settle(s,loan,door) then return "field_key_return_blocked",1 end
    return "field_key_returned",4
end

function B.advance(s,loan)
    if loan.returning or s.life.seconds>=loan.expires then settle(s,loan,B.door(loan)) end
end
