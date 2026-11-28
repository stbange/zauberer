local actual=eng
local ids,things,positions,rotations={}, {}, {}, {}
local function resource(path)
    local f=assert(io.open("game/"..path,"rb"));local header=f:read(4);f:close()
    assert(header=="glTF" or header:sub(2)=="PNG")
    ids[#ids+1]=path;return #ids
end
local sprite,eye
eng={asset={load_texture=resource,load_mesh=resource,sphere=function()return 8 end},
    scene={spawn=function(name)things[#things+1]=name;return #things end,set_mesh=function()end,
        set_pos=function(id,x,y,z)positions[id]={x,y,z} end,set_scale=function()end,
        set_rot_deg=function(id,x,y,z)rotations[id]=z end},
    camera={look_at=function(...)eye={...} end},render={draw_sprite=function(...)sprite={...} end}}
ObservatoryArt.build();ObservatoryArt.build();assert(#things==4)
local s=Campaign.birth(42,"rescue","comfort",{read=function()end})
s.life.seconds=16*3600;s.scope.hour=Observatory.sight(s).hour;s.scope.dec=Observatory.star(s).dec
ObservatoryArt.sync(s);ObservatoryArt.sync(s)
assert(positions[4][2]>1 and math.abs(rotations[2]+s.scope.hour)<.001 and rotations[3]==-s.scope.dec)
s.scope.hour=(s.scope.hour+5)%360;ObservatoryArt.sync(s)
assert(math.abs(positions[4][1]+1.18)>.004)
ObservatoryArt.look();assert(#eye==6)
ObservatoryArt.sky(s,{x=0,z=0});assert(sprite and sprite[2]>1.62)
s.outside=true
local old_tower=TowerArt;TowerArt={ground=function()return -8 end,view_pocket=function()return 2 end}
local high=sprite[2];ObservatoryArt.sky(s,{x=0,z=0});assert(math.abs(high-sprite[2]-8)<.001 and sprite[10]==2)
TowerArt=old_tower;s.life.shutters=true;ObservatoryArt.sync(s);assert(positions[4][2]==-100)
s.life.seconds=5*3600;sprite=nil;ObservatoryArt.sync(s);ObservatoryArt.sky(s,{x=0,z=0});assert(not sprite)
ObservatoryArt.sync(nil);ObservatoryArt.sync(nil);ObservatoryArt.sky(nil,{x=0,z=0})
eng=actual
