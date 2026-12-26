--!nonstrict
-- Pure quota math. The caller verifies identity, action eligibility and persistence.
local M={}

local function count(n)
    return type(n)=="number" and n>=0 and n<math.huge and n%1==0
end

-- Same date code as career goals: year*10000 + zero-based month*100 + day.
-- Week 1 begins on Monday, 1 January 1. Invalid dates have no week.
local prior={0,31,59,90,120,151,181,212,243,273,304,334,365}
function M.week(day)
    if not count(day) or day<10001 or day>99991131 then return 0 end
    local y,m,d=math.floor(day/10000),math.floor(day/100)%100,day%100
    if m>11 or d<1 then return 0 end
    local leap=y%4==0 and (y%100~=0 or y%400==0)
    local days=prior[m+2]-prior[m+1]+(if leap and m==1 then 1 else 0)
    if d>days then return 0 end
    local n=y-1
    local ordinal=n*365+math.floor(n/4)-math.floor(n/100)+math.floor(n/400)
        +prior[m+1]+(if leap and m>=2 then 1 else 0)+d-1
    return 1+math.floor(ordinal/7)
end

-- Only for verified first activation. A missing or unreadable record is not an empty one.
function M.empty()
    return {day=0,week=0,daily=0,weekly=0,declines=0}
end

local function counters(t)
    return type(t)=="table" and count(t.daily) and count(t.weekly) and count(t.declines)
        and t.daily<=t.weekly
end

-- Balances are remaining uses. Only the nested usage record contains spent counts.
-- Advancing a preview never changes the input record or commits a new date.
function M.balance(benefits,usage,day)
    local week=M.week(day)
    if week==0 then return nil,"clock" end
    if not counters(benefits) then return nil,"benefits" end
    -- Promotions only increase limits. Check the original record before any reset.
    if not counters(usage) or usage.daily>benefits.daily or usage.weekly>benefits.weekly
        or usage.declines>benefits.declines then return nil,"usage" end
    if usage.day==0 then
        if usage.week~=0 or usage.weekly~=0 or usage.declines~=0 then return nil,"usage" end
    elseif not count(usage.week) or usage.week==0 or usage.week~=M.week(usage.day) then
        return nil,"usage"
    end
    if day<usage.day then return nil,"rollback" end
    local sameDay=day==usage.day
    local spent={
        day=day,week=week,
        daily=if sameDay then usage.daily else 0,
        weekly=if week==usage.week then usage.weekly else 0,
        declines=if sameDay then usage.declines else 0,
    }
    local daily=benefits.daily-spent.daily
    local weekly=benefits.weekly-spent.weekly
    local declines=benefits.declines-spent.declines
    return {daily=daily,weekly=weekly,declines=declines,remaining=math.min(daily,weekly),usage=spent}
end

-- Propose one debit against current usage. The caller commits the returned record once.
function M.spend(benefits,usage,day,kind)
    local balance,reason=M.balance(benefits,usage,day)
    if not balance then return nil,reason end
    local spent=balance.usage
    if kind=="cancel" then
        -- A new day cannot restore capacity when the week is already exhausted.
        if balance.weekly==0 then return nil,"weekly" end
        if balance.daily==0 then return nil,"daily" end
        spent.daily+=1
        spent.weekly+=1
    elseif kind=="decline" then
        if balance.declines==0 then return nil,"declines" end
        spent.declines+=1
    else
        return nil,"action"
    end
    return spent
end

return M
