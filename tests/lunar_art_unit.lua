local actual=eng
local things,where,materials,rotation,scale={},{},{},{},{}
local eye,pocket
local function asset(path)
    local f=assert(io.open("game/"..path,"rb"));local h=f:read(4);f:close();assert(h=="glTF" or h:sub(2)=="PNG")
    return 1
end
eng={asset={load_texture=asset,load_mesh=asset},scene={
    spawn=function(name) things[#things+1]=name;return #things end,
    set_mesh=function(id,_,mat) materials[id]=mat end,set_pos=function(id,x,y,z)where[id]={x,y,z} end,
    set_rot_deg=function(id,x,y,z)rotation[id]={x,y,z} end,set_scale=function(id,x,y,z)scale[id]={x,y,z} end,
    set_pocket=function(id,value)assert(id==3);pocket=value end},
    camera={look_at=function(...)eye={...} end}}
LunarArt.build();LunarArt.build();assert(#things==3 and things[3]=="winter_moon")
local s=Campaign.birth(16,"rescue","comfort",{read=function()end})
s.world.orbit={epoch=350,latitude=49,moon_day=14};s.life.seconds=17*3600
local ui={x=4,z=-18}
LunarArt.sync(s,ui);assert(where[3][2]>30 and materials[3].metallic==-2 and materials[2].metallic==-3)
local function near(x,y) assert(math.abs(x-y)<1e-7) end
local function distance(p,x,y,z) return math.sqrt((p[1]-x)^2+(p[2]-y)^2+(p[3]-z)^2) end
near(distance(where[3],ui.x,1.62,ui.z),240)
near(2*math.deg(math.atan(scale[3][1]/480)),.52)
local light=materials[3].emissive;near(light[1]^2+light[2]^2+light[3]^2,1)
local v=Sky.moon(s.world,s.life.seconds);near(rotation[3][1],v.alt);near(rotation[3][2],-v.az)
s.outside=true;ui.x=11;ui.z=-31;LunarArt.sync(s,ui);near(distance(where[3],ui.x,-8+1.62,ui.z),240)
assert(pocket==TowerArt.pocket());LunarArt.look_sky(s,ui);assert(eye[7]==pocket)
s.field.kind="road";LunarArt.sync(s,ui);near(distance(where[3],ui.x,RealmArt.ground(ui.x,ui.z)+1.62,ui.z),240)
LunarArt.look();assert(eye[7]==0 and pocket==0);LunarArt.look_sky(s,ui);assert(eye[1]==11 and eye[6]~=ui.z)
s.field.kind="realm";LunarArt.sync(s,ui);assert(where[3][2]==-480 and where[2][2]==-480)
s.field.kind="valley";s.life.seconds=5*3600;LunarArt.sync(s,ui);assert(where[3][2]==-480 and where[2][2]>0)
LunarArt.sync(nil,ui);LunarArt.sync(nil,ui)
eng=actual
