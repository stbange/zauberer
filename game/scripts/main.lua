-- MIT. The host loads the ordered external modules before this entry point.
function init() Interface.init() end
function update(dt) Interface.update(dt) end
function draw() TowerArt.draw() end
