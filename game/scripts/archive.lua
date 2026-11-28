-- People, objects and written sources exist at named sites in the generated world.
Archive={}
local roads={"bridge","keeper","bank"}
local aims={rescue={"hell"},rule={"order","mundane"},research={"magic","chaos"},defend={"heaven","hell"}}

function Archive.stores()
    return {wood=4,tinder=3,water=.75,grain=3,frostsalt=3,emberseed=3,
        frostsalt_fine=2,emberseed_fine=2,binder=2,chalk=3,distillate=0,linen=2}
end

function Archive.propose(w)
    local draw=World.stream(w.seed,113)
    local placement={condenser="keeper",backup=roads[draw(3)],charters={},returns={}}
    if draw(2)==1 then placement.backup="frontier."..Atlas.axes[draw(6)] end
    for _,axis in ipairs(Atlas.axes) do
        local choice=draw(6)
        local source=choice<=2 and "frontier."..axis or choice<=4 and roads[draw(3)] or "realm."..Atlas.axes[draw(6)]
        placement.charters[axis]=source
        placement.returns[axis]=true
    end
    return placement
end

-- Construct a feasible novice itinerary using the same consumables, loan, trade,
-- harvest, hand wheel and return paths available through the game's controls.
function Archive.solve(w,layout,inventory)
    local stock={}
    for key,count in pairs(inventory) do stock[key]=count end
    local path={}
    local function take(key,amount)
        if (stock[key] or 0)+1e-8<amount then return false end
        stock[key]=stock[key]-amount
        return true
    end
    if not (take("wood",1) and take("tinder",1) and take("grain",1) and take("water",.45)) then return nil,"breakfast" end
    path[#path+1]="breakfast"
    local spell=w.laws[1]
    if not take(spell.ingredient,1) then return nil,"cast" end
    path[#path+1]="folio+plate"
    local reached={tower=true,folio=true,plate=true,keeper=true,bank=true,bridge=true}
    if not reached[layout.condenser] then return nil,"condenser" end
    path[#path+1]="borrow"
    stock.wood=stock.wood+2;stock.water=stock.water+.75;stock.grain=stock.grain+1
    stock.binder=(stock.binder or 0)+1
    for _,material in ipairs(World.materials) do
        local fine=material.."_fine";stock[fine]=(stock[fine] or 0)+1
    end
    if not (take("wood",1) and take("water",.2) and take("binder",1)) then return nil,"still" end
    for _,material in ipairs(w.laws[2].order) do if not take(material.."_fine",1) then return nil,"samples" end end
    path[#path+1]="winter bank"
    -- The hand wheel starts with two kilograms in the well. Raising water consumes travel and labour time.
    local needed= #aims[w.vow]*.4
    local strokes=math.max(0,math.ceil((needed-stock.water)/CraftCatalog.lift.stroke_kg))
    if strokes*CraftCatalog.lift.stroke_kg>2 then return nil,"flask" end
    stock.water=stock.water+strokes*CraftCatalog.lift.stroke_kg
    if not take("water",needed) or not take("grain",w.vow=="defend" and 1 or 0) then return nil,"provisions" end
    for _,axis in ipairs(Atlas.axes) do reached["frontier."..axis]=true end
    -- A charter behind a different threshold is recoverable once that realm opens.
    for round=1,#Atlas.axes do
        local progress=false
        for _,axis in ipairs(Atlas.axes) do
            local realm="realm."..axis
            if not reached[realm] and reached[layout.charters[axis]] and layout.returns[axis] then
                reached[realm]=true;path[#path+1]=axis;progress=true
            end
        end
        if not progress then break end
    end
    for _,axis in ipairs(Atlas.axes) do
        if not layout.returns[axis] then return nil,"return."..axis end
        if not reached["realm."..axis] then return nil,"charter."..axis end
    end
    if not reached[layout.backup] then return nil,"backup" end
    if not take("chalk",1) then return nil,"ritual" end
    path[#path+1]="home"
    return path,nil,stock
end

function Archive.repair(w,layout,inventory)
    local changes={}
    layout.charters=layout.charters or {};layout.returns=layout.returns or {}
    for attempt=1,2*#Atlas.axes+4 do
        local path,reason=Archive.solve(w,layout,inventory)
        if path then return path,changes end
        local charter=reason:match("^charter%.(%a+)$")
        local route=reason:match("^return%.(%a+)$")
        if reason=="condenser" then layout.condenser="keeper"
        elseif reason=="backup" then layout.backup="bank"
        elseif charter then layout.charters[charter]="frontier."..charter
        elseif route then layout.returns[route]=true
        else return nil,changes,reason end
        changes[#changes+1]=reason
    end
end

function Archive.generate(w)
    if w.archive then return end
    local layout=Archive.propose(w)
    assert(Archive.repair(w,layout,Archive.stores()),"Unreachable archive")
    w.archive=layout
end

function Archive.install(s)
    Archive.generate(s.world)
    if not s.manuscript then
        local owner=s.rival_claim and s.opponents[1].id or 0
        s.manuscript={owner=owner,relationship=0,rubbing=false,fee=0}
    end
    s.manuscript.maps=s.manuscript.maps or {}
    if s.carrying_condenser==nil then s.carrying_condenser=s.tools.condenser and s.outside and not s.connected or false end
end

function Archive.owner(s)
    local loan=s.manuscript
    return loan.owner~=0 and not loan.rubbing and not (s.copied and s.copied.register)
end

function Archive.claim(s,id,when)
    if s.manuscript.owner==0 then
        s.manuscript.owner=id
        local entry=Practice.note(s,"archive_claim",tostring(id))
        entry.origin="register";entry.seconds=math.floor(when or s.life.seconds)
    end
end

function Archive.source_label(source,t)
    local names={bridge="loc.bridge",keeper="loc.custodian",bank="loc.specimen"}
    return t(names[source] or source)
end

function Archive.chart(s,source,axis)
    if s.world.archive.charters[axis]~=source then return "wrong_shelf",0 end
    if s.manuscript.maps[axis] then return "already_copied",0 end
    s.manuscript.maps[axis]=true
    Practice.note(s,"chart_copied",axis)
    return "chart_copied",120
end

function Archive.recover(s,where,pay)
    local loan=s.manuscript
    if loan.rubbing then return "already_copied",0 end
    if pay then
        if not Archive.owner(s) then return "not_ready",0 end
        if not Practice.take(s.stock,"binder",1) then return "empty",0 end
        loan.fee=loan.fee+1;loan.relationship=loan.relationship+1
    elseif where~=s.world.archive.backup then return "wrong_shelf",0 end
    loan.rubbing=true;loan.source=where
    Practice.note(s,"archive_rubbing",where)
    return "archive_rubbing",pay and 2100 or 180
end
