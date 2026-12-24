--!nonstrict
local Profiles=require("rydeme/career/profiles")
-- Presentation changes immediately. Driving policy is copied into each job.
local P={}
local config=require("rydeme/core/config")
P.items={
    {"hitDetails","Impact details",true,"Show total damage on the comfort meter"},
    {"speed","Speeding",true,"Sustained speed above the limit"},
    {"turns","Cornering",true,"Sustained turns only. One penalty per bend."},
    {"damage","Damage penalties",true,"Severe damage still ends the ride"},
    {"hud","Comfort meter",true,"Appears after boarding or a driving event"},
    {"recover","Comfort recovery",true,"Smooth driving restores comfort"},
    {"strict","Sensitivity",false,"Strict increases driving penalties"},
    {"card","Booking card",true,"Off uses the standard text offer"},
    {"journey","Journey performance",false,"Smooth, timely rides earn up to 10% extra"},
    {"humour","Corporate humour",true,"Use playful messages for routine updates"},
    {"chooseEveryOpen","Choose driver",false,"Ask on every idle, offline opening or once per session"},
    {"daylight","Daylight contrast",true,"Reduce glare during daylight hours"},
    {"developer","Developer profile",true,"Show the separate test profile"},
    -- Integer settings use the same bounds in the installer and the phone.
    {"baseFare","Base fare",24,"Starting price before multipliers",0,100,1,"$"},
    {"perKm","Distance rate",14,"Price per kilometre",1,100,1,"$"},
    {"minimum","Minimum fare",40,"Lowest quoted price",1,100,1,"$"},
    {"farePercent","Fare multiplier",100,"Scale the base and distance charges",10,500,10,"%"},
    {"tipMax","Maximum tip",25,"Tip ceiling for highly rated rides",0,100,5,"%"},
    {"waitPercent","Dispatch interval",100,"Lower values shorten the wait for requests",25,400,25,"%"},
    {"window","Offer duration",30,"Time to respond to new requests",5,120,5,"s"},
    {"boardLimit","Boarding time",90,"Boarding allowance at each group stop",30,300,15,"s"},
    {"latePercent","Late pickup fee",10,"Percentage deducted for a late pickup",0,100,5,"%"},
    {"cancelBefore","Cancel before pickup",2,"Rating after cancelling before boarding",1,5,1," stars"},
    {"cancelAboard","Cancel during ride",1,"Rating after cancelling with riders aboard",1,5,1," stars"},
    {"cooldown","Wanted cooldown",60,"Initial suspension after a wanted level",15,600,15,"s"},
    {"rollover","Rollover hold",120,"Initial suspension for a rollover",15,600,15,"s"},
    {"destroyed","Destroyed vehicle",180,"Initial suspension for vehicle loss",15,600,15,"s"},
}
-- Phone-only toggle. Keep existing INI files and companion snapshots compatible.
table.insert(P.items,{"smallTalk","Passenger conversation",false,"Occasional conversation on longer trips"})
P.booking={
    {"group","Group bookings",true,"2 or 3 riders at one stop"},
    {"shared","RydePool bookings",true,"Gold and above can skip two-pickup jobs"},
}
local key="pro_settings_v1"
local ok,t=pcall(function() return vise.storage.get(key) end)
-- Upgrade only a complete legacy default economy. Keep custom pricing intact.
if ok and type(t)=="table" and not t.economy6 and t.baseFare==5 and t.perKm==8
    and t.minimum==8 and t.tipMax==50 and t.farePercent==100 then
    t=table.clone(t)
    t.baseFare,t.perKm,t.minimum,t.tipMax=nil,nil,nil,nil
end
P.values={economy6=true}
for _,list in {P.items,P.booking} do
    for _,item in ipairs(list) do
        local k=item[1]
        P.values[k]=item[3]
        local v=if ok and type(t)=="table" then t[k] else nil
        if item[5] then
            if type(v)=="number" and v%1==0 and v>=item[5] and v<=item[6] then P.values[k]=v end
        elseif type(v)=="boolean" then P.values[k]=v end
    end
end
local length=if ok and type(t)=="table" then t.length else nil
P.values.length=if length=="Short" or length=="Long" then length else "Any"
local normal=P.values
-- External changes are session overrides until closed-game synchronization.
local underlying={}
local applied={}
local function applyRules()
    local f,c=config.fares,config.career
    f.base,f.perKm,f.minimum=normal.baseFare,normal.perKm,normal.minimum
    f.multiplier,f.tipMax=normal.farePercent/100,normal.tipMax/100
    config.demand.waitScale=normal.waitPercent/100
    config.window,config.groups.boardLimit=normal.window,normal.boardLimit
    config.pickup.latePercent=normal.latePercent
    config.cancelBefore,config.cancelAboard=normal.cancelBefore,normal.cancelAboard
    c.cooldown,c.rollover,c.destroyed=normal.cooldown,normal.rollover,normal.destroyed
end
applyRules()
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
local function save(global)
    if Profiles.dev() and not global then return true end
    local copy=table.clone(normal)
    for key,value in underlying do copy[key]=value end
    if Profiles.id==2 then
        secondary=snapshot()
        local ok2,result=pcall(vise.storage.set,extraKey,secondary)
        if not ok2 or result~=true then return false end
        for k,v in mainBooking do copy[k]=v end
    elseif Profiles.id==1 then mainBooking=snapshot()
    else for k,v in mainBooking do copy[k]=v end end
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
function P.configure(i,direction)
    local function set(k,v)
        underlying[k]=nil
        normal[k]=v
        if testing then testing[k]=v end
    end
    if i==0 then
        for _,item in P.items do set(item[1],item[3]) end
    else
        local item=P.items[i]
        local k=item[1]
        if item[5] then
            set(k,math.clamp(normal[k]+direction*item[7],item[5],item[6]))
        else
            set(k,not normal[k])
        end
    end
    applyRules()
    return save(true)
end
function P.toggle(i,booking,direction)
    if not booking then return P.configure(i,1) end
    if booking and i==3 then
        local nextLength=if direction==-1 then {Any="Long",Long="Short",Short="Any"} else {Any="Short",Short="Long",Long="Any"}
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
-- The optional settings VM only supplies data. Never read live profile edits here.
P.status="Phone defaults / saved"
P.lastReload="Never"
P.messages={}
local pending=nil
local function valid(item,v)
    if not item[5] then return type(v)=="boolean" end
    return type(v)=="number" and v%1==0 and item[5]<=v and v<=item[6]
end
local messageFields={
    passenger_title="",
    second_passenger_title="",
    booking_title="",
    booking="{offer}",
    second_pickup_title="",
    second_pickup="{pickup}",
    rider_waiting_title="",
    rider_waiting="{seconds}",
    dispatch_suspended_title="",
    wanted="",
    cooldown="{time}",
    suspension_ended_title="",
    suspension_ended="",
    ride_complete_title="",
    payment="",
    payment_bonus="{bonus}",
    payment_incentive="{incentive}",
    payment_deductions="{fees}",
    test_fare="{fare}",
    waiting="",
    door="",
    group="",
    walking="",
}
local function validate(data)
    if type(data)~="table" or type(data.settings)~="table" or type(data.messages)~="table" then return false end
    local keys={}
    for _,item in P.items do if item[1]~="smallTalk" then keys[item[1]]=item end end
    for k,pair in data.settings do
        local item=keys[k]
        if not item or type(pair)~="table" or not valid(item,pair.old) or not valid(item,pair.value) then return false end
    end
    if next(data.settings) then
        for key in keys do if not data.settings[key] then return false end end
    end
    for key,lines in data.messages do
        local token=messageFields[key]
        if not token then return false end
        if type(lines)~="table" or #lines<1 or #lines>12 then return false end
        local seen={}
        for i,line in lines do
            if type(i)~="number" or i%1~=0 or i<1 or i>#lines or type(line)~="string" or #line>96
                or not line:find("%S") or line:find("[^ -~]") or seen[line] then return false end
            local expanded=line:gsub("{driver}","Developer")
            if #expanded>(if key:sub(-6)=="_title" then 32 else 96) then return false end
            if token~="" then
                local stripped,count=expanded:gsub(token,"")
                if count~=1 then return false end
                expanded=stripped
            end
            if expanded:find("[{}]") then return false end
            seen[line]=true
        end
        for i=1,#lines do if not lines[i] then return false end end
    end
    return true
end
function P.listen()
    if not vise.events or not vise.events.on then return end
    vise.events.on("rdyeme.config.v1",function(data)
        if not validate(data) then
            if P.status~="Invalid configuration" then vise.log("[RydeME] Invalid configuration") end
            P.status="Invalid configuration"
            pending=nil
            return
        end
        pending=data
        P.status="Pending safe reload"
    end)
    P.reload()
end
function P.reload()
    if not vise.events or not vise.events.emit then P.status="No companion" return end
    local ok,n=pcall(vise.events.emit,"rdyeme.reload.v1",true)
    if not ok or n==0 then P.status="No companion response" end
end
function P.refresh(now,busy)
    if not pending or busy then return end
    local data=pending
    pending=nil
    local changes={}
    for key,pair in data.settings do
        local current=normal[key]
        local prior=applied[key]
        if pair.value~=pair.old or prior~=nil then
            if current==pair.old or current==pair.value or current==prior then
                changes[key]=pair.value
            else
                P.status="Conflict: "..key
                return
            end
        end
    end
    for k,v in changes do
        if data.settings[k].old~=v then
            if underlying[k]==nil then underlying[k]=normal[k] end
            applied[k]=v
        else
            underlying[k],applied[k]=nil,nil
        end
        normal[k]=v
        if testing then testing[k]=v end
    end
    applyRules()
    P.messages=data.messages
    P.status="Companion loaded"
    P.lastReload=math.floor(now).."s into session"
end
return P
