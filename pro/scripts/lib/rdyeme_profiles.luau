--!nonstrict
-- Always start on Main. Test overrides never survive a script reload.
local P={id=1,epoch=0, names={"Main","Profile 2","Developer"}}
local key="rdyeme_profiles_v1"
local ok,raw=pcall(vise.storage.get,key)
local data=if ok and type(raw)=="table" then raw else {}
local valid=ok and (raw==nil or type(raw)=="table")
local aliases={"Main","Profile 2","Day shift","Night shift","Weekend","City","Airport","Coast"}
for slot=1,2 do
    local name=data["name"..slot]
    if table.find(aliases,name) then P.names[slot]=name end
end
function P.update(changes)
    if not valid then return false end
    local copy=table.clone(data)
    for k,v in changes do copy[k]=v end
    local success,result=pcall(vise.storage.set,key,copy)
    if success and result==true then data=copy return true end
    return false
end
function P.rename()
    local i=P.id
    if i==3 then return false end
    local n=table.find(aliases,P.names[i])
    repeat n=n%#aliases+1 until aliases[n]~=P.names[3-i] and (n>2 or n==i)
    if not P.update({["name"..i]=aliases[n]}) then return false end
    P.names[i]=aliases[n]
    return true
end
function P.exists() return data.created==true end
function P.secondary() return data.stats end
function P.revision(i) return tonumber(data["rev"..i]) or 0 end
function P.dev() return P.id==3 end
function P.name() return P.names[P.id] end
function P.select(id)
    P.id=id
    P.epoch+=1
end
P.tools={
    {"Membership",{"Bronze","Silver","Gold","Platinum","Diamond"},3},
    {"Rating",{"1.00","2.00","3.00","4.00","4.20","4.49","4.50","4.80","5.00"},9},
    {"Booking",{"Random","Solo","Group","Shared"},1},
    {"Service",{"Any","Saver","Moto","Economy","Economy XL","Comfort","Premium","Premium XL","Executive"},1},
    {"Distance",{"Auto","Any","Short","Long"},1},
    {"Demand",{"Live","Normal","Peak","Surge"},1},
    {"Dispatch",{"Normal","Instant"},1},
    {"Timing logs",{"On","Off"},1},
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
function P.cycle(i)
    if P.dev() then choices[i]=choices[i]%#P.tools[i][2]+1 end
end
function P.seed(s,field)
    if field~=2 then s.rides=require("rdyeme_config").career.levels[choices[1]][2] end
    if field==1 then return end
    s.reviews=100
    s.stars=math.floor(tonumber(P.tools[2][2][choices[2]])*100+0.5)
end
return P
