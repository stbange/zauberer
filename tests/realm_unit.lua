-- SPDX-License-Identifier: MIT
-- Invoke from the repository root with Lua 5.1. The fixture validates real art
-- signatures, world-space elevations, route clearance and renderer ownership.
local before_eng,before_realm,before_world,before_tower=eng,RealmArt,World,TowerArt
local by_name,entities,assets,lamps={}, {}, {}, {}
local next_id,spawns,edits=0,0,0
local sky,fog
local function id() next_id=next_id+1;return next_id end
local function asset(path,sig)
    local f=assert(io.open('game/'..path,'rb'),path);assert(f:read(#sig)==sig,path);f:close()
    local i=id();assets[i]=path;return i
end
local function named(s) return by_name['crossing_'..s] end
local function equal(a,b) return math.abs(a-b)<.00001 end
eng={
    asset={load_mesh=function(p)return asset(p,'glTF') end,load_texture=function(p,n)assert(n);return asset(p,'\137PNG') end},
    scene={
        spawn=function(s) assert(not by_name[s],s); local i=id();local e={name=s};by_name[s]=e;entities[i]=e;spawns=spawns+1;return i end,
        set_pocket=function(i,space) entities[i].pocket=space end,
        set_pos=function(i,x,y,z) assert(entities[i]);entities[i].x=x;entities[i].y=y;entities[i].z=z;edits=edits+1 end,
        set_scale=function(i,x,y,z)assert(entities[i] and math.min(x,y,z)>.005 and math.max(x,y,z)<500);edits=edits+1 end,
        set_rot_deg=function(i,x,y,z) assert(entities[i]);entities[i].rot={x,y,z};edits=edits+1 end,
        set_mesh=function(i,shape,material) assert(entities[i] and assets[shape] and material.tex);entities[i].shape=assets[shape] end,
        despawn=function(i) assert(entities[i]);by_name[entities[i].name]=nil;entities[i]=nil end
    },
    render={
        add_light=function(config) lamps[#lamps+1]=config;return #lamps end,
        set_light=function(i,config) assert(lamps[i]);for k,v in pairs(config)do lamps[i][k]=v end;edits=edits+1 end,
        set_sky_fx=function(config) sky=config end,set_retro=function(config) fog=config end
    }
}
if not World then dofile('game/scripts/world.lua') end
dofile('game/scripts/realm_art.lua')
TowerArt={realm_light=function(color) assert(color and color[3]>0) end}
local function night() return sky and sky.zenith[1]==.018 end
local function cross(x,z,xx,zz)
    local steps=math.max(1,math.ceil(math.max(math.abs(xx-x),math.abs(zz-z))*5))
    for j=0,steps do
        local t=j/steps;assert(RealmArt.walkable(x+(xx-x)*t,z+(zz-z)*t,.22),'Blocked crossing')
    end
end
assert(not RealmArt.walkable(150,-180) and RealmArt.ground(150,-180)==-8)
assert(not RealmArt.show('invalid','hell',2) and not RealmArt.show('realm','invalid',2));RealmArt.hide();RealmArt.update(0)
local names={'heaven','hell','order','chaos','magic','mundane'}
local count=tonumber(os.getenv('ZA_REALM_TEST_SEEDS')) or 8
local samples={}
for seed=1,count do
    for _,axis in ipairs(names) do
        for _,kind in ipairs({'frontier','realm'}) do
            local p=RealmArt.show(kind,axis,seed);local initial=spawns
            assert(RealmArt.show(kind,axis,seed)==p and spawns==initial and RealmArt.points==p)
            assert(named('land') and named('record') and named('gate') and named('gate_seal'))
            if kind=='frontier' then
                assert(named('wayside').shape:match('/'..axis..'%-wayside'))
                assert(not RealmArt.walkable(named('wayside').x,named('wayside').z))
            else assert(not named('wayside')) end
            assert(named('land').shape:match('/'..(kind=='realm' and axis or 'frontier')..'%-land'))
            for _,loc in pairs(p) do
                assert(RealmArt.walkable(loc.x,loc.z,.22));assert(equal(RealmArt.ground(loc.x,loc.z),loc.y))
            end
            assert(p.entrance.z-p.threshold.z>19 and p.entrance.z-p.threshold.z<22)
            cross(p.entrance.x,p.entrance.z,150,p.record.z)
            cross(150,p.record.z,p.record.x,p.record.z)
            cross(150,p.record.z,p.threshold.x,p.threshold.z)
            assert(not RealmArt.walkable(named('record').x,named('record').z,.22))
            assert(not RealmArt.walkable(named('gate').x+1.66,named('gate').z,.22))
            assert(not RealmArt.walkable(named('marker_east1').x,named('marker_east1').z,.22))
            assert(not RealmArt.walkable(158,-181) and not RealmArt.walkable(150,-199))
            if kind=='realm' and axis=='magic' then assert(night()) end
            if kind=='frontier' and seed>1 then assert(fog and equal(fog.fog_density,.003)) end
            local hit=edits;RealmArt.update(1.2)
            if kind=='realm' and axis~='heaven' then assert(edits>hit) else assert(edits==hit) end
            local key=axis..kind
            if seed==1 then samples[key]={p.record.x,p.record.z,p.threshold.x}
            elseif seed==2 then assert(p.record.x~=samples[key][1] or p.record.z~=samples[key][2] or p.threshold.x~=samples[key][3]) end
        end
    end
end
for seed=1,count do
    local p=RealmArt.show('road','chaos',seed)
    assert(named('land').shape:match('survey%-road') and named('staff').shape:match('parish%-gnomon'))
    assert(named('mileposts') and not named('gate') and RealmArt.show('road','chaos',seed)==p)
    cross(p.entrance.x,p.entrance.z,150,p.record.z);cross(150,p.record.z,p.record.x,p.record.z)
    cross(p.record.x,p.record.z,150,p.record.z);cross(150,p.record.z,p.threshold.x,p.threshold.z)
    assert(not RealmArt.walkable(named('staff').x,named('staff').z))
end
local p=RealmArt.show('realm','magic',1)
assert(equal(p.record.x,samples.magicrealm[1]) and equal(p.record.z,samples.magicrealm[2]))
assert(not RealmArt.show('bad','heaven',3) and RealmArt.points==p)
assert(#lamps==2 and lamps[1].color[1]>0)
RealmArt.hide();assert(next(entities)==nil and next(RealmArt.points)==nil and not RealmArt.walkable(150,-180))
assert(equal(sky.zenith[1],.16) and equal(fog.fog_density,.003) and lamps[1].color[1]==0 and lamps[2].color[3]==0)
RealmArt.show('frontier','order');RealmArt.hide();RealmArt.hide()
for seed=1,count do
    for level=0,3 do
        local p=RealmArt.show('realm','hell',seed,level)
        assert(RealmArt.show('realm','hell',seed,level)==p)
        assert(equal(p.entrance.y,-8-level*3.4))
        assert(named('land').shape:find(level>0 and ('hell-circle-'..level..'.glb') or 'hell-land.glb',1,true))
        assert((named('traveller_3')~=nil)==(level==3))
        cross(p.entrance.x,p.entrance.z,150,p.record.z);cross(150,p.record.z,p.record.x,p.record.z)
        cross(150,p.record.z,p.threshold.x,p.threshold.z)
        cross(p.threshold.x,p.threshold.z,150,p.entrance.z)
    end
end
TowerArt={realm_light=TowerArt.realm_light,landmarks={custodian={x=4,z=-32}},ground=function()return -5.72 end,walkable=function()return true end,
    view_pocket=function(s)return s.outside and s.field.kind=="valley" and 2 or 0 end}
local rescued={field={kind='realm',companion=true},world={kin=3},life={},outside=true}
RealmArt.guide(rescued,150,-188,.016)
assert(not named('traveller_3') and named('traveller_1'))
local guide=assert(by_name.returning_traveller)
assert(guide.shape:find('traveller-3.glb',1,true) and guide.y<-18)
for frame=1,240 do RealmArt.guide(rescued,150,-188+frame/36,1/60) end
assert(guide.z>-184 and guide.z<-181)
local p=RealmArt.show('realm','hell',42,2);RealmArt.guide(rescued,p.entrance.x,p.entrance.z,.016)
assert(equal(guide.y,RealmArt.ground(guide.x,guide.z)))
RealmArt.hide();rescued.field.kind='valley';RealmArt.guide(rescued,4,-32,.1);assert(equal(guide.y,-5.72))
Stair.enter(rescued,false);local ax,az=Stair.point(rescued.stair.angle);RealmArt.guide(rescued,ax,az,.1)
assert(guide.pocket==1 and guide.y==0)
for j=1,24 do rescued.stair.angle=j*math.pi/24;ax,az=Stair.point(rescued.stair.angle);RealmArt.guide(rescued,ax,az,.12) end
assert(guide.y< -3 and guide.y> -4)
for j=23,12,-1 do rescued.stair.angle=j*math.pi/24;ax,az=Stair.point(rescued.stair.angle);RealmArt.guide(rescued,ax,az,.12) end
assert(guide.y> -2.5 and guide.y< -1.8)
rescued.stair=nil;rescued.outside=true;RealmArt.guide(rescued,4,-32,.1);assert(guide.pocket==2)
rescued.field.won=true;RealmArt.guide(rescued,4,-32,.1);assert(equal(guide.x,3.05))
rescued.outside=false;RealmArt.guide(rescued,0,0,.1);assert(equal(guide.x,-1.32) and guide.y==0)
rescued.field.kind='realm';RealmArt.guide(rescued,0,0,.1);assert(not by_name.returning_traveller)
RealmArt.guide(nil,0,0,.1)
RealmArt.hide()
dofile('game/scripts/realm_art.lua')
RealmArt.streaming=true
local site=RealmArt.show('realm','hell',5,3)
local job=assert(RealmArt.transfer)
local shape_count={}
for _,shape in ipairs(job.names) do assert(not shape_count[shape]);shape_count[shape]=true end
assert(shape_count['hell-circle-3'] and shape_count['hell-arms'] and shape_count['traveller-3'])
assert(site.entrance.y < -18 and not named('land').shape and job.attempt==1)
assert(not RealmArt.complete_stream(false) and job.failed)
local original=eng.asset.load_mesh
local loaded={}
eng.asset.load_mesh=function(path)
    loaded[path]=(loaded[path] or 0)+1
    if path:find('hell-arms',1,true) then return 0 end
    return original(path)
end
assert(not RealmArt.complete_stream(true) and job.invalid=='hell-arms' and not named('land').shape)
local kin={field={kind='realm',axis='hell',level=3,companion=true},world={kin=3},life={},outside=true}
assert(#RealmArt.people(kin)==4)
local person=RealmArt.people(kin)[3]
assert(person.x>152 and person.y < -18 and person.z < -188)
RealmArt.person_injured(person,true)
RealmArt.guide(kin,150,-188,.02);assert(not named('traveller_3') and not by_name.returning_traveller.shape)
assert(RealmArt.people(kin)[3].id and not RealmArt.people(kin)[3].entity)
eng.asset.load_mesh=original
assert(RealmArt.complete_stream(true) and not RealmArt.transfer and not RealmArt.complete_stream(true))
assert(named('land').shape:find('hell-circle-3',1,true) and by_name.returning_traveller.shape:find('traveller-3',1,true))
assert(loaded['assets/realms/visual/hell-circle-3.glb']==1)
RealmArt.hide();RealmArt.guide(nil,0,0,.02);RealmArt.show('realm','hell',5,3);assert(not RealmArt.transfer)
RealmArt.hide()
dofile('game/scripts/realm_art.lua')
RealmArt.streaming=true
eng.asset.box=function() local i=id();assets[i]="primitive";return i end
local connected={field={kind="realm",axis="hell",level=0,hell={open={}}}}
local plan=Hell.passage(0)
RealmArt.show("realm","hell",71,0,connected.field.hell)
local next_chamber=false
for _,name in ipairs(assert(RealmArt.transfer).names) do if name=="hell-circle-3" then next_chamber=true end end
assert(next_chamber and RealmArt.complete_stream(true))
assert(equal(by_name.hell_stair_tread_0_0.y+.13,plan.high))
local grate=assert(by_name.hell_stair_grate_0_0)
local closed_y=grate.y
RealmArt.sync_passages(connected);assert(grate.y==closed_y)
connected.field.hell.open[1]=true
RealmArt.sync_passages(connected);assert(grate.y>closed_y+2)
local chamber=RealmArt.show("realm","hell",71,1,connected.field.hell)
assert(not RealmArt.transfer and equal(chamber.entrance.z,Hell.centre(1)+9.11))
assert(equal(RealmArt.ground(Hell.x,plan.lower),plan.low))
RealmArt.hide()
eng,RealmArt,World,TowerArt=before_eng,before_realm,before_world,before_tower
