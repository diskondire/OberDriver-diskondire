local C=require("rydeme/driving/condition")
local P=require("rydeme/storage/preferences")
local S=require("rydeme/economy/services")
local D=require("rydeme/dispatch/demand")
local M=require("rydeme/driving/journey")
local J=require("rydeme/notifications/journal")
Stats.tick()
local function init(service)
    local s={row={service=service},policy=P.policy(service),damage=0,late=0}
    health=1
    C.start(s,cab)
    return s
end
for name,limit in pairs({Economy=25,["Economy XL"]=25,Saver=30,Moto=15,Comfort=22,
    Premium=18,["Premium XL"]=18,Executive=15}) do
    local s=init(name)
    health=1-(limit-0.1)/100
    check(not C.tick(s,cab,true),name.." below")
    health=1-limit/100
    check(C.tick(s,cab,true) and s.pull,name.." threshold")
end
local s=init("Economy")
health=.96 C.tick(s,cab,true)
U.clock+=.2 health=.92 C.tick(s,cab,true)
check(s.majors==1,"split 8 point impact")
U.clock+=1.25 health=.84
check(C.tick(s,cab,true) and s.damageReason=="Two major impacts","separate impact")
local shop={x=0,y=0,z=0,name="Garage",kind="Repair"}
health=0.81 S.start(cab,shop)
U.clock+=1
check(not S.tick(cab,shop) and S.active.waiting,"hold at garage")
health=0.83 U.clock+=1
check(S.tick(cab,shop) and not S.active,"partial recovery")
health=nil S.start(cab,shop)
U.clock+=1
check(not S.tick(cab,shop) and S.active,"missing health holds")
S.stop()
health=1 S.start(cab,shop)
U.clock+=1
check(S.tick(cab,shop),"already healthy")
check(not P.values.journey,"opt in")
local off=init("Comfort")
P.toggle(9)
M.start(off,1000,1000)
check(not off.journey and M.reward(off,100)==0,"frozen off")
check(loaders["rydeme/storage/preferences"]().values.journey,"stored preference")
local function challenge()
    local r=init("Economy")
    M.start(r,2000,2000)
    return r
end
hour=18 rain=.55 D.reset()
local wet=challenge()
check(wet.journey.base==216,"rain and rush")
hour=11 rain=0 D.reset()
s=challenge()
check(s.journey.base==160 and wet.journey.base==216,"target fixed at boarding")
for i=1,25 do M.tick(s,1,0,2000,true) end
check(s.journey.traffic==0,"stationary no progress")
M.tick(s,1,15,1900,true)
for i=1,24 do M.tick(s,1,0,1900,true) end
check(s.journey.traffic<=12,"limited relief")
M.tick(s,1,13,1860,true)
check(s.journey.traffic>0,"traffic relief")
for i=1,18 do
    M.tick(s,1,14,1860-i*60,true)
    for k=1,14 do M.tick(s,1,2,1860-i*60-k,true) end
end
check(s.journey.traffic<=40 and s.journey.status=="Excessive delay","capped delay")
s=challenge()
for i=1,8 do M.tick(s,1,60,2000-i*60,true) end
check(M.reward(s,100)==0,"no reward sustained speeding")
s=challenge()
s.journey.elapsed=160
check(M.reward(s,100)==10,"excellent")
s.incidents=1 s.comfort=85
check(M.reward(s,100)==5,"on time")
s.journey.elapsed=170
check(M.reward(s,100)==0,"slight delay")
s.journey.elapsed=200
check(M.reward(s,100)==0,"delayed")
s.journey.elapsed=100 s.late=10
check(M.reward(s,100)==0,"late pickup")
s.late=0 s.worstLoss=2
check(M.reward(s,100)==0,"damage")
local q={name="Economy",rate=1}
local t=Pay.accept(cab,q,2000,1.5)
s=challenge()
Pay.start(t)
Pay.tick(120,10)
local paid=Pay.finish(t,cab,0,s)
check(paid.reward==8 and money==86+paid.tip and credits==1,"reward follows surge")
check(not Pay.finish(t,cab,0,s) and credits==1,"duplicate blocked")
t=Pay.accept(cab,q,2000)
Pay.start(t)
Pay.driverCancel(t,true)
check(not Pay.finish(t,cab,0,s) and credits==1,"cancelled")
print("Journey and tolerance checks",checks)
