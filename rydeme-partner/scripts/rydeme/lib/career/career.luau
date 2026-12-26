--!nonstrict
-- Pure progression rules plus persistent dispatch holds. No money natives here.
local U=require("rydeme/core/util")
local H=require("vise_helpers")
local C=require("rydeme/core/config").career
local P=require("rydeme/career/profiles")
local M={}

-- Immutable policy shared by dispatch and both benefits views. Limits are
-- capacities, never remaining balances. Reading a tier must not seed or save it.
local tiers={}
for i,level in C.levels do
    local nextLevel=C.levels[i+1]
    tiers[i]=table.freeze({
        index=i, name=level[1], minimum=level[2], discount=level[3],
        nextName=nextLevel and nextLevel[1], nextMinimum=nextLevel and nextLevel[2],
        daily=({0,1,1,2,2})[i], weekly=({0,1,2,3,5})[i],
        declines=if i==5 then 1 else 0, holdPercent=(i-1)*10,
        reducedPool=i>=2, poolOff=i>=3, lengthChoice=i>=3,
        secondDraw=i>=4, priorityPurposes=i>=4,
        presets=if i==5 then 2 else 0, preferredPurpose=i==5,
    })
end

function M.benefits(s)
    for i=#tiers,2,-1 do
        if s.rides>=tiers[i].minimum then return tiers[i] end
    end
    return tiers[1]
end

function M.gold(s) return M.benefits(s).lengthChoice end
function M.silver(s) return M.benefits(s).reducedPool end
function M.platinum(s) return M.benefits(s).secondDraw end

function M.membership(s)
    local tier=M.benefits(s)
    local left=if tier.nextMinimum then tier.nextMinimum-s.rides else 0
    local goal=if left>0 then string.format("%d more %s to %s",left,if left==1 then "trip" else "trips",tier.nextName) else "Top membership reached"
    return tier.name,goal,tier.discount
end

-- VISE clock months start at zero. Day zero is Monday, 1 January 1.
function M.week(day)
    local y,m,d=math.floor(day/10000),math.floor(day/100)%100,day%100
    if y<1 or m>11 or d<1 or d>31 then return 0 end
    local n=y-1
    local leap=y%4==0 and (y%100~=0 or y%400==0)
    local prior=({0,31,59,90,120,151,181,212,243,273,304,334})[m+1]
    local ordinal=n*365+math.floor(n/4)-math.floor(n/100)+math.floor(n/400)+prior+d-1
    if leap and m>=2 then ordinal+=1 end
    return 1+math.floor(ordinal/7)
end

-- Only advance on confirmed settlement. Never re-open an earlier reward period.
function M.progress(s,day)
    local week=M.week(day)
    local daily=if day==s.goalDay then s.daily else 0
    local weekly=if week==s.week then s.weekly else 0
    local bonus=0
    if week>0 and day>=s.goalDay and week>=s.week then
        if daily+1==C.daily[1] then bonus+=C.daily[2] end
        if weekly+1==C.weekly[1] then bonus+=C.weekly[2] end
    end
    return daily,weekly,bonus,week
end

function M.advance(s,day)
    local daily,weekly,_,week=M.progress(s,day)
    if week==0 or day<s.goalDay or week<s.week then return end
    s.goalDay,s.daily,s.week,s.weekly=day,daily+1,week,weekly+1
end

-- Shared across save slots like trip history. Persist remaining active time, never a wall clock.
local key="rdyeme_safety_v1"
local function bounded(x,cap)
    return if type(x)=="number" and x>=0 then math.min(x,cap) else 0
end
local ok,raw=pcall(function() return vise.storage.get(key) end)
local data=if ok and type(raw)=="table" then raw else {}
local wanted,nextCheck=data.wanted==true,0
local remaining=bounded(data.left,C.maxHold)
local untilAt=if remaining>0 then U.clock+remaining else 0
local strikes=bounded(data.strikes,5)
local window=U.clock+bounded(data.window,C.repeatWindow)
local reason=if type(data.reason)=="string" then data.reason else "Dispatch"
local history={}
for i=1,5 do
    local entry=data["event"..i]
    if type(entry)=="string" then table.insert(history,entry) end
end
local checkpoint=0
local warned=false
local normal=nil
function M.switch(old,reset)
    if old~=3 and P.dev() then
        normal={wanted,untilAt,strikes,window,reason,history,checkpoint}
    elseif old==3 and not P.dev() then
        wanted,untilAt,strikes,window,reason,history,checkpoint=table.unpack(normal)
        normal=nil
    end
    if P.dev() and (old~=3 or reset) then
        wanted,untilAt,strikes,window,reason,history,checkpoint=false,0,0,0,"Dispatch",{},0
    end
    M.reset()
end
function M.flush()
    if P.dev() then return end
    if not wanted and #history==0 and not data.wanted then return end
    local d={wanted=wanted,left=math.max(0,untilAt-U.clock),reason=reason,
        strikes=strikes,window=math.max(0,window-U.clock)}
    for i,line in history do d["event"..i]=line end
    local saved,result=pcall(function() return vise.storage.set(key,d) end)
    if not (saved and result==true) and not warned then
        warned=true
        U.log("Suspension storage unavailable, session only")
    end
    checkpoint=U.clock+(if d.left>0 then 5 else 30)
end
function M.history() return history end
local function record(why,duration)
    table.insert(history,1,string.format("%s   /   %ds",why,duration))
    if #history>5 then table.remove(history) end
    if U.clock+duration>=untilAt then reason,untilAt=why,U.clock+duration end
    U.log("suspension "..history[1])
    M.flush()
end
function M.suspend(why)
    if P.dev() then return end
    if U.clock>=window then strikes=0 end
    local seconds=math.min(C.maxHold,(if why=="Vehicle destroyed" then C.destroyed else C.rollover)*2^strikes)
    strikes=math.min(5,strikes+1)
    window=U.clock+C.repeatWindow
    record(why,seconds)
end
function M.safety()
    if wanted then return "wanted",0 end
    if untilAt<=U.clock then return "clear",0 end
    return if reason=="Wanted level" then "cooldown" else "timed",math.max(1,math.ceil(untilAt-U.clock-0.00001))
end
function M.status()
    local state,left=M.safety()
    if state=="wanted" then return "Suspended  /  Lose wanted level" end
    if untilAt>U.clock then return string.format("Suspended  /  %02d:%02d",math.floor(left/60),left%60) end
    return nil
end
function M.reason() return if wanted then "Wanted level" else reason end
local watched,nextSample,since,lastSample,latched=nil,0,nil,0,false
function M.reset()
    watched,nextSample,since,latched=nil,0,nil,false
    nextCheck=0
end

-- In ZYX order the vertical component of local up is cos(pitch)*cos(roll).
-- Never infer an accident from missing handles, an airborne stunt or a single sample.
function M.inspect(cab)
    if cab~=watched then watched,nextSample,since,latched=cab,0,nil,false end
    if not cab or U.clock<nextSample then return nil end
    nextSample=U.clock+0.15
    if not U.exists(cab) then since=nil return nil end
    if U.clock-lastSample>0.55 then since=nil end
    lastSample=U.clock
    local wheelsOk,wheels=U.call("VEHICLE::IS_VEHICLE_ON_ALL_WHEELS","h->b",cab)
    if not wheelsOk or wheels~=false then
        if wheelsOk and wheels==true then latched=false end
        since=nil
        return nil
    end
    local airOk,air=U.call("ENTITY::IS_ENTITY_IN_AIR","h->b",cab)
    if not airOk or air~=false then since=nil return nil end
    local rotOk,x,y=U.call("ENTITY::GET_ENTITY_ROTATION","h,i32->v3",cab,2)
    if not rotOk or type(x)~="number" or type(y)~="number" then since=nil return nil end
    local up=math.cos(math.rad(x))*math.cos(math.rad(y))
    if not (up< -0.5) then
        if up>0.6 then latched=false end
        since=nil
        return nil
    end
    since=since or U.clock
    if not latched and U.clock-since>=C.invertedTime then
        latched=true
        return "Rollover"
    end
    return nil
end
-- If the damage policy wants to close a ride on the very frame it lands on
-- the roof, allow the inversion test to finish. A normal impact still ends immediately.
function M.pendingImpact(cab)
    if not since and not latched then
        nextSample=0
        M.inspect(cab)
    end
    return watched==cab and since~=nil and not latched
end

-- Sign-in is a read-only eligibility check. Unknown heat cannot authorize dispatch.
local function stars(ped)
    if not H.get_wanted_level or not ped then return nil end
    local ok,valid,level=pcall(H.get_wanted_level,ped)
    if ok and valid==true and type(level)=="number" and level>=0 and level<=6 then return level end
    return nil
end

function M.canSignIn(ped)
    local level=stars(ped)
    if level==nil then return nil end
    return level==0
end

local function suspend()
    wanted=true
    M.flush()
end

-- Fresh sample immediately before settlement, independent of the background timer.
function M.paymentGate()
    if wanted then return "Wanted level" end
    local ok,ped=pcall(H.player_ped)
    local level=if ok then stars(ped) else nil
    if level==nil then return "Wanted status unavailable" end
    if level>0 then
        suspend()
        return "Wanted level"
    end
    return nil
end

-- A signed-out driver can finish a previously incurred hold, never start one.
function M.poll(active,force,ped)
    if P.dev() then return end
    if not force and U.clock<nextCheck then return nil end
    nextCheck=U.clock+0.5
    if active or wanted then
        local level=stars(if force then H.player_ped() else ped)
        if level and level>0 and active and not wanted then
            suspend()
            return "wanted"
        elseif level==0 and wanted then
            wanted=false
            record("Wanted level",C.cooldown)
            return "cooldown"
        end
    end
    if untilAt>0 and U.clock>=untilAt then
        untilAt=0
        M.flush()
        if not wanted then return "clear" end
    elseif strikes>0 and U.clock>=window then
        strikes=0
        M.flush()
    elseif (untilAt>0 or strikes>0) and U.clock>=checkpoint then M.flush() end
    return nil
end
return M
