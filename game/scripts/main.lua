-- MIT. The host loads the ordered external modules before this entry point.
function init() Interface.init() end
function update(dt) Interface.update(dt) end
function draw()
    if Interface.run and Interface.run.stair then return end
    if GreatTower.inside(Interface.run) then
        GreatTowerArt.draw(Interface.run,Interface.elapsed)
        ObservatoryArt.sky(Interface.run,Interface)
    elseif Overland.active(Interface.run) then
        OverlandArt.draw(Interface.run)
    elseif Interface.run and Interface.run.field and Interface.run.field.kind~="valley" then
        if RealmArt.draw then RealmArt.draw() end
    else TowerArt.draw();ObservatoryArt.sky(Interface.run,Interface) end
end
