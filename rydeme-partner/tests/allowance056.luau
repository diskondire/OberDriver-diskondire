-- No gameplay, persistence or clock dependencies. Months in the date code start at zero.
local A=require("rydeme/career/allowance")
local function limits(index,daily,weekly,declines)
    return table.freeze({index=index,daily=daily,weekly=weekly,declines=declines})
end
local bronze=limits(1,0,0,0)
local silver=limits(2,1,1,0)
local gold=limits(3,1,2,0)
local platinum=limits(4,2,3,0)
local diamond=limits(5,2,5,1)
local first=table.freeze(A.empty())
local mon=20240001
local function denied(tier,usage,day,kind,why)
    local result,reason=A.spend(tier,usage,day,kind)
    check(result==nil and reason==why,"deny "..kind.." for "..why)
end
local function blocked(tier,usage,day,why)
    local result,reason=A.balance(tier,usage,day)
    check(result==nil and reason==why,"unavailable balance: "..why)
    denied(tier,usage,day,"cancel",why)
    denied(tier,usage,day,"decline",why)
end

-- Gregorian boundaries, including century exceptions and both kinds of year change.
check(A.week(10001)==1 and A.week(10007)==1 and A.week(10008)==2,"Monday origin")
check(A.week(mon)==105556 and A.week(mon+6)==A.week(mon),"Sunday belongs to the old week")
check(A.week(mon+7)==A.week(mon)+1 and A.week(20231131)+1==A.week(mon),"Monday rollover")
check(A.week(20241131)==A.week(20250001),"same week across years")
check(A.week(20240129)>0 and A.week(20240129)==A.week(20240201),"valid leap day")
check(A.week(20000129)>0 and A.week(21000129)==0 and A.week(19000129)==0,"Gregorian centuries")
for _,day in {0,-1,101,mon+0.5,20240000,20240032,20230129,20240130,20240331,
        20241132,20241201,100000001,math.huge,0/0,"20240001",false} do
    check(A.week(day)==0,"invalid calendar date")
    blocked(diamond,first,day,"clock")
end
blocked(diamond,first,nil,"clock")

-- Exhaust every tier with repeated shifts on the same date. The next use is always
-- checked against both limits, including when they run out at the same time.
for _,tier in {bronze,silver,gold,platinum,diamond} do
    local u=first
    for day=mon,mon+6 do
        local available=math.min(tier.daily,tier.weekly-u.weekly)
        local view=A.balance(tier,u,day)
        check(view.remaining==available and view.daily==tier.daily,"new daily limit within week")
        for n=1,available do
            local nextUsage=A.spend(tier,u,day,"cancel")
            check(nextUsage.daily==n and nextUsage.weekly==u.weekly+1,"one use from each limit")
            check(nextUsage.declines==0,"cancellation does not use a decline")
            u=table.freeze(nextUsage)
        end
        denied(tier,u,day,"cancel",if u.weekly==tier.weekly then "weekly" else "daily")
        if tier~=diamond then denied(tier,u,day,"decline","declines") end
    end
    check(u.weekly==tier.weekly,"weekly limit")
    local monday=A.balance(tier,u,mon+7)
    check(monday.daily==tier.daily and monday.weekly==tier.weekly and monday.declines==tier.declines,
        "Monday restores the current tier without banking")
end

-- Promotion allows the difference only. The new limits never erase earlier usage.
local one=table.freeze(A.spend(silver,first,mon,"cancel"))
local up=A.balance(gold,one,mon)
check(up.daily==0 and up.weekly==1 and up.remaining==0,"Silver to Gold")
denied(gold,one,mon,"cancel","daily")
local two=table.freeze(A.spend(gold,one,mon+1,"cancel"))
check(A.balance(platinum,two,mon+1).remaining==1,"Gold to Platinum")
local three=table.freeze(A.spend(platinum,two,mon+1,"cancel"))
local top=A.balance(diamond,three,mon+1)
check(top.daily==0 and top.weekly==2 and top.declines==1,"Platinum to Diamond")
local pass=table.freeze(A.spend(diamond,three,mon+1,"decline"))
check(pass.daily==2 and pass.weekly==3 and pass.declines==1,"decline is independent")
denied(diamond,pass,mon+1,"decline","declines")
local four=A.spend(diamond,pass,mon+2,"cancel")
local five=table.freeze(A.spend(diamond,four,mon+2,"cancel"))
denied(diamond,five,mon+2,"cancel","weekly")
local sixth=A.spend(diamond,five,mon+2,"decline")
check(sixth.declines==1 and sixth.weekly==5,"decline survives exhausted weekly cancellations")
local tomorrow=A.balance(diamond,sixth,mon+3)
check(tomorrow.remaining==0 and tomorrow.daily==2 and tomorrow.weekly==0 and tomorrow.declines==1,
    "decline renews even with no cancellations left")
denied(diamond,tomorrow.usage,mon+3,"cancel","weekly")

local declined=table.freeze(A.spend(diamond,first,mon,"decline"))
local cancelled=A.spend(diamond,declined,mon,"cancel")
check(cancelled.daily==1 and cancelled.weekly==1 and cancelled.declines==1,
    "declining first does not consume either cancellation counter")
denied(diamond,cancelled,mon,"decline","declines")
check(A.balance(diamond,first,mon).declines==1,"unrelated usage remains independent")

-- Reload and preview are pure reads. The caller keeps the latest verified date.
local copy=table.clone(pass)
local preview=A.balance(diamond,copy,mon+28)
check(preview.usage~=copy and preview.usage.day==mon+28 and preview.remaining==2,"skip inactive weeks")
check(copy.day==mon+1 and copy.daily==2 and copy.weekly==3 and copy.declines==1,"no preview mutation")
check(A.balance(diamond,copy,mon+1).declines==0,"same-day reload cannot restore a decline")
check(first.day==0 and first.week==0 and first.weekly==0 and first~=A.empty(),"fresh records are independent")
blocked(diamond,pass,mon,"rollback")
blocked(diamond,preview.usage,mon+27,"rollback")
local sunday=A.spend(diamond,first,mon+6,"cancel")
check(A.balance(diamond,sunday,mon+7).weekly==5,"Sunday to Monday resets the week")
local newYear=A.spend(diamond,first,20241131,"cancel")
check(A.balance(diamond,newYear,20250001).weekly==4,"January first does not imply Monday")
local feb=A.spend(gold,first,20240128,"cancel")
local leap=A.spend(gold,feb,20240129,"cancel")
check(leap.daily==1 and leap.weekly==2,"leap day resets only the daily counter")
blocked(gold,leap,20240128,"rollback")
blocked(gold,leap,20240130,"clock")
denied(gold,leap,20240201,"cancel","weekly")

-- Unknown or corrupt state cannot silently grant a fresh budget.
blocked(diamond,nil,mon,"usage")
blocked(diamond,{},mon,"usage")
blocked(nil,first,mon,"benefits")
blocked(limits(5,2,1,1),first,mon,"benefits")
blocked(limits(5,2,5,0/0),first,mon,"benefits")
blocked(limits(5,2,math.huge,1),first,mon,"benefits")
for k,bad in {day=20240130,week=0,daily=-1,weekly=1.5,declines=math.huge} do
    local broken=table.clone(pass)
    broken[k]=bad
    blocked(diamond,broken,mon+1,"usage")
end
local mismatch=table.clone(one)
mismatch.week+=1
blocked(diamond,mismatch,mon+7,"usage")
local undated=A.empty()
undated.declines=1
blocked(diamond,undated,mon,"usage")
local impossible=table.clone(one)
impossible.daily=2
blocked(diamond,impossible,mon,"usage")
for k,bad in {daily=3,weekly=6,declines=2} do
    local overspent=table.clone(pass)
    overspent[k]=bad
    blocked(diamond,overspent,mon+1,"usage")
    blocked(diamond,overspent,mon+7,"usage")
end
denied(diamond,first,mon,"expiry","action")
