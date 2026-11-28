-- MIT. Text checkpoints use typed, length-prefixed values and a checksum.
Codec = {}

local function sorted_keys(t)
    local keys = {}
    for key in pairs(t) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b)
        if type(a) == type(b) then return a < b end
        return type(a) < type(b)
    end)
    return keys
end

local function pack(value, out)
    local kind = type(value)
    if kind == "table" then
        local keys = sorted_keys(value)
        out[#out + 1] = "T" .. #keys .. ":"
        for _, key in ipairs(keys) do
            pack(key, out)
            pack(value[key], out)
        end
    elseif kind == "boolean" then
        out[#out + 1] = value and "Y" or "N"
    else
        assert(kind == "string" or kind == "number")
        local data = kind == "number" and string.format("%.17g", value) or value
        out[#out + 1] = (kind == "number" and "D" or "S") .. #data .. ":" .. data
    end
end

local function checksum(s)
    local a, b = 1, 0
    local i = 1
    while i+7 <= #s do
        local p,q,r,t,u,v,w,x = s:byte(i,i+7)
        b = (b+8*a+8*p+7*q+6*r+5*t+4*u+3*v+2*w+x)%65521
        a = (a+p+q+r+t+u+v+w+x)%65521
        i = i+8
    end
    for j = i, #s do
        a = (a + s:byte(j)) % 65521
        b = (b + a) % 65521
    end
    return string.format("%08x", b * 65536 + a)
end

local function encoded(value)
    local parts={}
    pack(value,parts)
    return table.concat(parts)
end

function Codec.save(value)
    local data=encoded(value)
    return "Z1"..checksum(data)..data
end

-- The revision is only a sorting hint until the checksum and payload agree.
-- This lets startup try the most recent full checkpoint before unpacking an older one.
function Codec.checkpoint(s)
    local data=tostring(s.rev)..":"..encoded(s)
    return "Z2"..checksum(data)..data
end

function Codec.rank(bytes)
    if type(bytes)~="string" then return -1 end
    local version=bytes:sub(1,2)
    if version=="Z1" then return math.huge end
    if version=="Z2" then return tonumber(bytes:match("^Z2%x%x%x%x%x%x%x%x(%d+):")) or -1 end
    return -1
end

local function read(s, p, depth)
    assert(depth < 32)
    local tag = s:sub(p, p)
    if tag == "Y" or tag == "N" then return tag == "Y", p + 1 end
    local start, finish, count = s:find("^(%d+):", p + 1)
    assert(start and count)
    count = tonumber(count)
    assert(count <= #s)
    p = finish + 1
    if tag == "T" then
        local result = {}
        for _ = 1, count do
            local key, value
            key, p = read(s, p, depth + 1)
            assert(type(key) == "number" or type(key) == "string")
            value, p = read(s, p, depth + 1)
            result[key] = value
        end
        return result, p
    end
    assert((tag == "D" or tag == "S") and p + count <= #s + 1)
    local data = s:sub(p, p + count - 1)
    if tag == "D" then data = assert(tonumber(data)) end
    return data, p + count
end

function Codec.load(bytes)
    local rank=Codec.rank(bytes)
    if rank<0 then return nil end
    local data=bytes:sub(11)
    if bytes:sub(3,10)~=checksum(data) then return nil end
    local start=rank==math.huge and 1 or data:match("^%d+:()")
    local ok,value,ending=pcall(read,data,start,0)
    if ok and ending==#data+1 and (rank==math.huge or (type(value)=="table" and value.rev==rank)) then return value end
end

local escapes = {['"']='\\"', ['\\']='\\\\', ['\n']='\\n', ['\r']='\\r', ['\t']='\\t'}
local function quote(s)
    return '"' .. s:gsub('[%z\1-\31\\"]', function(c)
        return escapes[c] or string.format("\\u%04x", c:byte())
    end) .. '"'
end

function Codec.json(value)
    local kind = type(value)
    if kind == "string" then return quote(value) end
    if kind ~= "table" then return tostring(value) end
    local items = {}
    if #value > 0 or next(value) == nil then
        for i, v in ipairs(value) do items[i] = Codec.json(v) end
        return "[" .. table.concat(items, ",") .. "]"
    end
    for _, k in ipairs(sorted_keys(value)) do items[#items + 1] = quote(k) .. ":" .. Codec.json(value[k]) end
    return "{" .. table.concat(items, ",") .. "}"
end
