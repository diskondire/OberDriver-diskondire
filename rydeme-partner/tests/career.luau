local C=require("rydeme/career/career")
local H=require("vise_helpers")
Stats.tick()
local s=Stats.now
for i,name in {"Bronze","Silver","Gold","Platinum","Diamond"} do
    s.rides=({0,10,30,75,150})[i]
    check(C.membership(s)==name,"membership "..name)
end
do
    for i,minimum in {0,10,30,75,150} do
        local record={rides=minimum}
        local b=C.benefits(record)
        check(b.index==i and b.minimum==minimum and b.name==C.membership(record),"live tier "..i)
        check(b.daily==({0,1,1,2,2})[i] and b.weekly==({0,1,2,3,5})[i],"combined caps "..i)
        check(b.holdPercent==({0,10,20,30,40})[i] and b.discount==math.min(i-1,3),"delays "..i)
        check(b.declines==(if i==5 then 1 else 0) and b.presets==2*b.declines and b.preferredPurpose==(i==5),"Diamond "..i)
        check(b.poolOff==(i>=3) and C.gold(record)==(i>=3) and C.silver(record)==(i>=2),"dispatch choices "..i)
        check(C.platinum(record)==(i>=4) and b.priorityPurposes==(i>=4),"priority "..i)
        check(not pcall(function() b.daily=99 end),"immutable policy "..i)
        if i>1 then
            record.rides-=1
            local prev=C.benefits(record)
            local _,goal=C.membership(record)
            check(prev.index==i-1 and prev.nextMinimum==minimum and goal=="1 more trip to "..b.name,"promotion boundary "..i)
        end
    end
    local simulated={rides=10}
    local old=C.benefits(simulated)
    simulated.rides=30
    check(old.name=="Silver" and C.benefits(simulated).name=="Gold" and simulated.rides==30,"live simulation never reseeded")
end
s.reviews=10 s.stars=43
check(Stats.delay()==0,"Diamond covers standard wait")
s.stars=39
check(Stats.delay()==7,"membership cannot bypass low rating")
s.stars=50
check(Stats.delay()==0,"high priority")
check(C.week(20240001)==C.week(20240007) and C.week(20240008)==C.week(20240001)+1,"Monday reset")
check(C.week(20231131)+1==C.week(20240001) and C.week(20240129)==C.week(20240201),"calendar boundaries")
local today=10101
s.goalDay=today s.week=C.week(today) s.daily=4 s.weekly=19
check(Stats.incentive()==125,"both goals")
local _,_,nextDay=C.progress(s,today+1)
check(nextDay==100,"daily reset")
local _,_,otherWeek=C.progress(s,today+7)
check(otherWeek==0,"weekly reset")
Stats.offer("decline") Stats.offer("expired") Stats.offer("unavailable")
local function start()
    local t=Pay.accept(cab,{name="Economy",rate=1},2000)
    Stats.offer("accept")
    Pay.start(t) Pay.tick(1,10)
    return t
end
local a=start()
check(Pay.driverCancel(a,false) and not Pay.driverCancel(a,false),"cancel once")
check(s.cancelled==1 and s.accepted==1 and s.declined==1 and s.expired==1,"offer stats")
check(Stats.incentive()==125 and credits==0,"cancellation leaves goals unchanged")
local b=start()
mode="ambiguous"
check(not Pay.finish(b,cab,0) and Stats.incentive()==125,"unconfirmed")
mode="bank"
local t=start()
reenter=function() check(not Pay.finish(t,cab,0),"reentry") end
local r=Pay.finish(t,cab,0)
check(r.incentive==125 and money==157 and credits==1,"stacked goals in one payment")
check(s.daily==5 and s.weekly==20 and Stats.incentive()==0,"one crossing")
check(not Pay.finish(t,cab,0) and credits==1,"duplicate refused")
local restart=loaders["rydeme/storage/stats"]()
restart.tick()
check(restart.now.accepted==3 and restart.now.daily==5 and restart.incentive()==0,"save and reload")
s.rides=0 -- exercise the default Bronze hold
local wanted=2
H.get_wanted_level=function() return true,wanted end
check(C.poll(true,true)=="wanted" and C.status()~=nil,"suspend")
U.clock+=100
check(C.poll(false)==nil and C.status()~=nil,"wait until cleared")
wanted=0
check(C.poll(true,true)=="cooldown" and C.status():find("01:00"),"countdown")
U.clock+=59
check(C.status():find("00:01")~=nil,"remaining")
wanted=1 C.poll(true,true)
wanted=0 C.poll(true,true)
check(C.status():find("01:00")~=nil,"renewed wanted restarts timer")
U.clock+=60
check(C.poll(false)=="clear" and not C.status(),"eligible again")
print("Career checks",checks)

C.suspend("Vehicle destroyed")
C.suspend("Vehicle destroyed")
C.suspend("Vehicle destroyed")
check(C.status():find("10:00"),"suspensions capped")
wanted=1 C.poll(true,true) wanted=0 C.poll(true,true)
check(C.status():find("10:00"),"wanted cannot shorten suspension")
U.clock+=1801 C.poll(true,true) C.suspend("Rollover")
check(C.status():find("02:00") and #C.history()==5,"repeat expires and history stays bounded")
