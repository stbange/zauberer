-- A fresh process should parse the newest healthy payload once, including a
-- byte-identical browser recovery copy. Legacy slots and torn writes remain readable.
local files={}
local store={read=function(key)return files[key] end,write=function(key,bytes)files[key]=bytes;return true end}
local s=Campaign.birth(3091,"rescue","comfort",store)
s.rev=10;local older=Codec.save(s);s.rev=11;local a=Codec.checkpoint(s);s.rev=12;local b=Codec.checkpoint(s)
assert(Codec.rank(older)==math.huge and Codec.rank(a)==11 and Codec.rank(b)==12)
assert(Codec.load(a).rev==11 and not Codec.load(Codec.checkpoint({rev="11"})))
files.living_a=a;files.living_b=b;files.living_recovery=b
local unpacked,load_value=0,Codec.load
Codec.load=function(bytes) unpacked=unpacked+1;return load_value(bytes) end
local resumed,initial_slot=Campaign.resume(store);assert(initial_slot=="living_b" and resumed.rev==12 and unpacked==1)
files.living_b=b:sub(1,-4);files.living_recovery=files.living_b;unpacked=0
assert(Campaign.resume(store).rev==11 and unpacked<=2)
files.living_a=older;assert(Campaign.resume(store).rev==10)
files.living_b=b;files.living_recovery=nil
resumed=Campaign.resume(store);assert(resumed.rev==12)
resumed.life.room=9;assert(Campaign.resume(store).life.room~=9)
files.living_b=older;files.living_recovery=b
local recovered,source=Campaign.resume(store);assert(recovered.rev==12 and source=="living_recovery")
files.living_recovery=nil
files.living_b="Z2ffffffff999:string";files.living_a=a
resumed=Campaign.resume(store);assert(resumed.rev==11 and Campaign.persist(resumed,store) and resumed.rev==12)
files["ended_"..resumed.id]="ended";assert(Campaign.resume(store).life.dead)
Codec.load=load_value
