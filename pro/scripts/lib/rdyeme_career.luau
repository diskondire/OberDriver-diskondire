--!nonstrict
-- Pure progression rules plus a session-local dispatch hold. No money natives here.
local U=require("rdyeme_util")
local H=require("vise_helpers")
local C=require("rdyeme_config").career
local M={}

function M.membership(s)
    local i=1
    while C.levels[i+1] and s.rides>=C.levels[i+1][2] do i+=1 end
    local level=C.levels[i]
    local nextLevel=C.levels[i+1]
    local goal=if nextLevel then string.format("%d more trips to %s",nextLevel[2]-s.rides,nextLevel[1]) else "Top membership reached"
    return level[1],goal,level[3]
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

local wanted,untilAt,nextCheck=false,0,0
function M.status()
    if wanted then return "Suspended  /  Lose wanted level" end
    local left=math.ceil(untilAt-U.clock)
    if left>0 then return string.format("Suspended  /  %02d:%02d",math.floor(left/60),left%60) end
    return nil
end

function M.reset()
    wanted,untilAt,nextCheck=false,0,0
end

function M.poll(force)
    if not force and U.clock<nextCheck then return nil end
    nextCheck=U.clock+0.5
    if not H.get_wanted_level then return nil end
    local ped=H.player_ped()
    if not ped then return nil end
    local ok,level=H.get_wanted_level(ped)
    if not ok or type(level)~="number" or level<0 then return nil end
    if level>0 then
        if not wanted then
            wanted,untilAt=true,0
            U.log("dispatch suspended / wanted level "..level)
            return "wanted"
        end
    elseif wanted then
        wanted,untilAt=false,U.clock+C.cooldown
        return "cooldown"
    elseif untilAt>0 and U.clock>=untilAt then
        untilAt=0
        return "clear"
    end
    return nil
end
return M
