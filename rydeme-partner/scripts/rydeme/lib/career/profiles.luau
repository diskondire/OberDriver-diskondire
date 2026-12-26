--!nonstrict
-- Always start on Lucia. Only Developer tool preferences survive, never simulated progress.
local P={id=1,epoch=0, names={"Lucia","Jason","Developer"}}
local key="rdyeme_profiles_v1"
local ok,raw=pcall(vise.storage.get,key)
local data=if ok and type(raw)=="table" then raw else {}
-- Never mix fixture data with legacy story authority, including during rollback.
if data.schema~=nil or data.migration~=nil or data.lucia~=nil then
    assert(require("rydeme/core/config").unifiedFixture,"Migrated fixture detected. Restore the legacy backup.")
end
local valid=ok and (raw==nil or type(raw)=="table")
function P.primary()
    assert(valid and data.schema==1 and data.migration=="complete","Missing verified profile migration")
    return data.lucia
end
function P.update(changes)
    if not valid then return false end
    local copy=table.clone(data)
    for k,v in changes do copy[k]=v end
    local success,result=pcall(vise.storage.set,key,copy)
    if success and result==true then data=copy return true end
    return false
end
function P.readable() return valid end
function P.exists() return data.created==true end
function P.secondary() return data.stats end
function P.revision(i) return tonumber(data["rev"..i]) or 0 end
function P.dev() return P.id==3 end
function P.name() return P.names[P.id] end
function P.select(id)
    P.id=id
    P.epoch+=1
end
local rideTypes={"Any"}
for _,item in require("rydeme/core/config").services do table.insert(rideTypes,item.name) end
P.tools={
    {"Membership",{"Bronze","Silver","Gold","Platinum","Diamond"},3},
    {"Rating",{"1.00","2.00","3.00","4.00","4.20","4.49","4.50","4.80","5.00"},9},
    {"Booking",{"Random","Solo","Group","Shared","Group 2-3 drops","Group 2 drops","Group 3 drops","RydePool 2 drops","Pool 3P / 1D","Pool 3P / 2D","Pool 3P / 3D"},1},
    {"Ride type",rideTypes,1},
    {"Distance",{"Auto","Any","Short","Long"},3},
    {"Demand",{"Live","Normal","Peak","Surge"},1},
    {"Airport test",{"Off","To Central","From Central","To North","From North","To South","From South"},1},
    {"Purpose",{"Auto","Airport transfer","Hospitality","Nightlife","Business","Shopping","Residential commute","Transport connection","Leisure","Standard"},1},
    {"Direction",{"Auto","Outbound","Return"},1},
    {"Timing",{"Instant","Normal"},1},
    {"Diagnostics",{"Basic","Detailed","Off"},1},
    {"Passengers",{"Strict","Unrestricted"},1},
}
local choices={}
-- Store labels independently of story data so reordered options cannot change meaning.
local toolsKey="rydeme_dev_tools_v1"
local function saveTools()
    local snapshot={}
    for i,tool in P.tools do snapshot[tool[1]]=tool[2][choices[i]] end
    local success,result=pcall(vise.storage.set,toolsKey,snapshot)
    if not success or result~=true then vise.log("Developer settings unavailable / session only") end
end
local read,saved=pcall(vise.storage.get,toolsKey)
for i,tool in P.tools do
    local value=if read and type(saved)=="table" then saved[tool[1]] else nil
    choices[i]=(type(value)=="string" and table.find(tool[2],value)) or tool[3]
end
if read and type(saved)=="table" then
    vise.log("[RydeME Partner] Developer preferences restored / "..P.tools[3][2][choices[3]]
        .." / "..P.tools[5][2][choices[5]].." / "..P.tools[8][2][choices[8]].." / "..P.tools[12][2][choices[12]])
end
function P.defaults()
    for i,t in P.tools do choices[i]=t[3] end
    if P.dev() then saveTools() end
end
function P.value(i)
    if not P.dev() then return nil end
    return P.tools[i][2][choices[i]]
end
-- Filters are Developer choices, never new booking types.
local ranges={
    ["Pool 3P / 1D"]={1,1,pickups=3},["Pool 3P / 2D"]={2,2,pickups=3},["Pool 3P / 3D"]={3,3,pickups=3},
    ["RydePool 2 drops"]={2,2,pickups=2},["Group 2-3 drops"]={2,3},["Group 2 drops"]={2,2},["Group 3 drops"]={3,3}}
function P.dropRange()
    return ranges[P.value(3)]
end
function P.booking()
    local range=P.dropRange()
    if range and range.pickups then return "Shared" end
    return if range then "Group" else P.value(3)
end
function P.choose(i,index)
    if not P.dev() or not P.tools[i] or not P.tools[i][2][index] then return end
    choices[i]=index
    if i==3 and P.dropRange() then choices[7]=1 end
    if i==7 and P.dropRange() then choices[3]=3 end
    if i==7 then choices[8],choices[9]=1,1 end
    if i==8 or i==9 then choices[7]=1 end
    saveTools()
end
function P.cycle(i)
    P.choose(i,choices[i]%#P.tools[i][2]+1)
end
-- Apply the entire scenario in one write, retaining driver and runtime overrides.
local scenarios={"Solo","Group 3 drops","Pool 3P / 3D","Random"}
function P.preset(index)
    if not P.dev() or not scenarios[index] then return end
    for i=3,9 do choices[i]=P.tools[i][3] end
    choices[3]=table.find(P.tools[3][2],scenarios[index])
    choices[5]=table.find(P.tools[5][2],"Auto")
    if index==4 then choices[7]=table.find(P.tools[7][2],"From Central") end
    saveTools()
end
function P.seed(s,field)
    if field~=2 then s.rides=require("rydeme/core/config").career.levels[choices[1]][2] end
    if field==1 then return end
    s.reviews=100
    s.stars=math.floor(tonumber(P.tools[2][2][choices[2]])*100+0.5)
end
return P
