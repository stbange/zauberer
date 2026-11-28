-- MIT. The host loads the ordered external modules before this entry point.
function init() Interface.init() end
function update(dt) Interface.update(dt) end
function draw()
    if Interface.run and Interface.run.stair then return end
    if Interface.run and Interface.run.field and Interface.run.field.kind~="valley" then
        if RealmArt.draw then RealmArt.draw() end
    else TowerArt.draw();ObservatoryArt.sky(Interface.run,Interface) end
end
