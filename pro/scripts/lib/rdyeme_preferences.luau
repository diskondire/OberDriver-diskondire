--!nonstrict
local Profiles=require("rdyeme_profiles")
-- Presentation changes immediately. Driving policy is copied into each job.
local P={}
P.items={
    {"hitDetails","Impact details",true,"Show total damage on the comfort meter"},
    {"speed","Speeding",true,"Sustained speed above the limit"},
    {"turns","Cornering",true,"Sustained turns only. One penalty per bend."},
    {"damage","Damage penalties",true,"Severe damage still ends the ride"},
    {"hud","Comfort meter",true,"Appears after boarding or a driving event"},
    {"recover","Comfort recovery",true,"Smooth driving restores comfort"},
    {"strict","Sensitivity",false,"Strict increases driving penalties"},
    {"card","Booking card",true,"Off uses the standard text offer"},
    {"journey","Journey performance",false,"Smooth, timely rides earn up to 15% extra"},
    {"humour","Corporate humour",true,"Use playful messages for routine updates"},
    {"chooseEveryOpen","Choose driver",false,"Ask on every idle, offline opening or once per session"},
}
P.booking={
    {"group","Group bookings",true,"Two riders at one stop"},
    {"shared","RydePool bookings",true,"Gold and above can skip two-pickup jobs"},
}
local key="pro_settings_v1"
local ok,t=pcall(function() return vise.storage.get(key) end)
P.values={}
for _,list in {P.items,P.booking} do
    for _,item in ipairs(list) do
        local k=item[1]
        P.values[k]=item[3]
        if ok and type(t)=="table" and type(t[k])=="boolean" then P.values[k]=t[k] end
    end
end
local length=if ok and type(t)=="table" then t.length else nil
P.values.length=if length=="Short" or length=="Long" then length else "Any"
local normal=P.values
local testing=nil
local mainBooking={group=normal.group,shared=normal.shared,length=normal.length}
local function snapshot()
    return {group=normal.group,shared=normal.shared,length=normal.length}
end
local extraKey="rdyeme_second_preferences"
local read,second=pcall(vise.storage.get,extraKey)
local secondary=if read and type(second)=="table" then second else {}
local function setBooking(v)
    normal.group=v.group~=false
    normal.shared=v.shared~=false
    normal.length=if v.length=="Short" or v.length=="Long" then v.length else "Any"
end
local function save()
    if Profiles.dev() then return true end
    local copy=table.clone(normal)
    if Profiles.id==2 then
        secondary=snapshot()
        local ok2,result=pcall(vise.storage.set,extraKey,secondary)
        if not ok2 or result~=true then return false end
        for k,v in mainBooking do copy[k]=v end
    else mainBooking=snapshot() end
    local success,result=pcall(vise.storage.set,key,copy)
    return success and result==true
end
function P.switch(old,reset)
    if old==1 then mainBooking=snapshot() elseif old==2 then secondary=snapshot() end
    if reset then
        if old==3 then testing=nil
        elseif old==2 then secondary={} pcall(vise.storage.set,extraKey,{group=true,shared=true,length="Any"})
        else mainBooking={group=true,shared=true,length="Any"} end
    end
    if Profiles.dev() then
        if not testing then
            testing=table.clone(normal)
            testing.group,testing.shared,testing.length=true,true,"Any"
        end
        P.values=testing
    else
        P.values=normal
        setBooking(if Profiles.id==1 then mainBooking else secondary)
        if reset then save() end
    end
end
function P.toggle(i,booking)
    if booking and i==3 then
        local nextLength={Any="Short",Short="Long",Long="Any"}
        P.values.length=nextLength[P.values.length]
    else
        local list=if booking then P.booking else P.items
        local k=list[i][1]
        P.values[k]=not P.values[k]
    end
    return save()
end
function P.label(k)
    if k=="chooseEveryOpen" then return P.values[k] and "Every open" or "Once per session" end
    if k=="strict" then return P.values[k] and "Strict" or "Relaxed" end
    return P.values[k] and "On" or "Off"
end
function P.feeling(n)
    if n>=95 then return "Excellent" end
    if n>=85 then return "Satisfied" end
    if n>=70 then return "Uneasy" end
    if n>=50 then return "Uncomfortable" end
    if n>=30 then return "Upset" end
    return "Distressed"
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
