--!nonstrict
-- Supplementary only. Never send data back to the career or payment VM.
local events=vise.events
if not events or not events.on then return end
local ok,last=pcall(vise.storage.get,"drivers")
if not ok or (last~=nil and (type(last)~="table" or (last.version~=1 and last.version~=2))) then
    vise.log("[RydeME Partner] Unknown driver snapshot. Original preserved.")
    return
end

local function same(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for key,value in a do if not same(value,b[key]) then return false end end
    for key in b do if a[key]==nil then return false end end
    return true
end

local function driver(row,id,name)
    if type(row)~="table" or row.id~=id or row.name~=name or type(row.areas)~="string"
        or type(row.completedRides)~="number" or row.completedRides<0
        or type(row.rating)~="table" or type(row.career)~="table" then return nil end
    local copy=table.clone(row)
    local areas={}
    for label,count in row.areas:gmatch("(%x+):(%d+)") do areas[label]=tonumber(count) end
    copy.areas=nil
    if next(areas) then copy.dropOffsByAreaHash=areas end
    return copy
end

local function receive(data)
    if type(data)~="table" then return end
    local record={version=2, Lucia=driver(data.Lucia,1,"Lucia"), Jason=driver(data.Jason,2,"Jason")}
    if not record.Lucia or (data.Jason~=nil and not record.Jason) or same(last,record) then return end
    local success,saved=pcall(vise.storage.set,"drivers",record)
    if success and saved then
        if not last or last.version==1 then vise.log("[RydeME Partner] Driver snapshot saved") end
        last=record
    else
        vise.log("[RydeME Partner] Driver snapshot unavailable")
    end
end
events.on("rdyeme.drivers.v2",receive)
