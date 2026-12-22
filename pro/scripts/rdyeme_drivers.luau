--!nonstrict
-- Dedicated VISE store in scripts/.data/rdyeme_drivers.json. Never used
-- to pay fares or overwrite story progress when a different save loads.
local events=vise.events
if not events or not events.on then return end
local lastLucia,lastJason
local function valid(s)
    return type(s)=="string" and #s<=8192 and string.match(s,'^{"v":%d+,') and string.find(s,'"rides":%d+') and string.match(s,'}%s*$')
end
local function receive(data)
    if type(data)~="table" or not valid(data.Lucia) or (data.Jason~="" and not valid(data.Jason)) then return end
    if data.Lucia==lastLucia and data.Jason==lastJason then return end
    local record={version=1,Lucia=data.Lucia}
    if data.Jason~="" then record.Jason=data.Jason end
    local ok,saved=pcall(vise.storage.set,"drivers",record)
    if ok and saved then
        if not lastLucia then vise.log("[RydeME Partner] Driver snapshot saved") end
        lastLucia,lastJason=data.Lucia,data.Jason
    else
        vise.log("[RydeME Partner] Driver snapshot unavailable")
    end
end
events.on("rdyeme.drivers.v1",receive)
