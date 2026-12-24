--!nonstrict
-- Always start on Lucia. Test overrides never survive a script reload.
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
    {"Distance",{"Auto","Any","Short","Long"},1},
    {"Demand",{"Live","Normal","Peak","Surge"},1},
    {"Airport test",{"Off","To Central","From Central","To North","From North","To South","From South"},1},
    {"Purpose",{"Auto","Airport transfer","Hospitality","Nightlife","Business","Shopping","Residential commute","Transport connection","Leisure","Standard"},1},
    {"Direction",{"Auto","Outbound","Return"},1},
    {"Timing",{"Instant","Normal"},1},
    {"Diagnostics",{"Basic","Detailed","Off"},1},
}
local choices={}
function P.defaults()
    for i,t in P.tools do choices[i]=t[3] end
end
P.defaults()
function P.value(i)
    if not P.dev() then return nil end
    return P.tools[i][2][choices[i]]
end
-- Filters are session-only Developer choices, never new booking types.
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
function P.cycle(i)
    if not P.dev() then return end
    choices[i]=choices[i]%#P.tools[i][2]+1
    if i==3 and P.dropRange() then choices[7]=1 end
    if i==7 and P.dropRange() then choices[3]=3 end
    if i==7 then choices[8],choices[9]=1,1 end
    if i==8 or i==9 then choices[7]=1 end
end
function P.seed(s,field)
    if field~=2 then s.rides=require("rydeme/core/config").career.levels[choices[1]][2] end
    if field==1 then return end
    s.reviews=100
    s.stars=math.floor(tonumber(P.tools[2][2][choices[2]])*100+0.5)
end
return P
