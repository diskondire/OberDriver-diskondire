local C=require("rydeme/career/career")
local H=require("vise_helpers")
Stats.tick()
local s=Stats.now
for i,name in {"Bronze","Silver","Gold","Platinum","Diamond"} do
    s.rides=({0,10,30,75,150})[i]
    check(C.membership(s)==name,"membership "..name)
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
