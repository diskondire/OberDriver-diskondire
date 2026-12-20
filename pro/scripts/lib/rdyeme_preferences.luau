--!nonstrict
-- Presentation changes immediately. Driving policy is copied into each job.
local P={}
P.items={
    {"hitDetails","Impact details",true,"Show total damage on the comfort meter"},
    {"speed","Speeding",true,"Sustained speed above the limit"},
    {"turns","Cornering",true,"Sustained lateral acceleration"},
    {"damage","Damage penalties",true,"Severe damage still ends the ride"},
    {"hud","Comfort meter",true,"Appears after boarding or a driving event"},
    {"recover","Comfort recovery",true,"Smooth driving restores comfort"},
    {"strict","Sensitivity",false,"Strict restores the original driving limits"},
    {"card","Booking card",true,"Off uses the standard text offer"},
    {"journey","Journey performance",false,"Smooth, timely rides earn up to 15% extra"},
    {"humour","Corporate humour",true,"Use playful messages for routine updates"},
}
local key="pro_settings_v1"
local ok,t=pcall(function() return vise.storage.get(key) end)
P.values={}
for _,item in ipairs(P.items) do
    local k=item[1]
    P.values[k]=item[3]
    if ok and type(t)=="table" and type(t[k])=="boolean" then P.values[k]=t[k] end
end
function P.toggle(i)
    local k=P.items[i][1]
    P.values[k]=not P.values[k]
    local saved,result=pcall(function() return vise.storage.set(key,P.values) end)
    return saved and result==true
end
function P.label(k)
    if k=="strict" then return P.values[k] and "Strict" or "Relaxed" end
    return P.values[k] and "On" or "Off"
end
function P.feeling(n)
    if n>=90 then return "Excellent" end
    if n>=75 then return "Satisfied" end
    if n>=50 then return "Uncomfortable" end
    if n>=25 then return "Upset" end
    return "Critical"
end
local rules={
    -- Rating, cancellation floor, discomfort multiplier
    Saver={0,0,0.5}, Moto={0,10,0.75}, Economy={2,10,0.75},
    ["Economy XL"]={3,15,0.9}, Comfort={3.5,20,1},
    Premium={4,25,1.1}, ["Premium XL"]={4.5,25,1.25}, Executive={4.8,35,1.5},
}
function P.lock(name,stats)
    local min=rules[name] and rules[name][1] or 0
    if stats.rides<10 or stats.reviews<1 or min==0 then return nil end
    local rating=tonumber(string.format("%.2f",stats.stars/stats.reviews)) or 0
    if rating<min then return string.format("Rating %.2f+",min) end
    return nil
end
function P.policy(name)
    local rule=rules[name] or rules.Comfort
    local p={}
    for k,v in pairs(P.values) do p[k]=v end
    p.floor=rule[2]
    p.factor=rule[3]
    return table.freeze(p)
end
return P
