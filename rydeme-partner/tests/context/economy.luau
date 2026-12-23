-- Development-only dispatch, progression and settlement probes.
Stats.tick()
local Group=require("rydeme/dispatch/group")
local Pref=require("rydeme/storage/preferences")
local cfg=require("rydeme/core/config")
math.randomseed(605)
for _,row in {{9,10,7000},{10,41,3000},{10,42,7000},{10,45,8000},{10,48,10000}} do
    check(Group.range({rides=row[1],stars=row[2],reviews=10})==row[3],"route threshold")
end
local driver={rides=75,stars=39,reviews=10}
check(Pref.lock("Premium",driver) and not Pref.lock("Saver",driver),"rating beats Platinum")
driver.stars=47
check(not Pref.lock("Premium XL",driver) and Pref.lock("Executive",driver),"tier recovery")
local all={enabled={}}
for i=2,7 do table.insert(all.enabled,cfg.services[i]) end
check(Tiers.premiumOnly({enabled={cfg.services[5],cfg.services[7]}}) and not Tiers.premiumOnly(all),"premium demand")
Stats.now.rides=0
local mix={}
for i=1,20000 do
    local v=Tiers.choose(all).name
    mix[v]=(mix[v] or 0)+1
end
for i,weight in {30,35,15,12,5,3} do
    local count=mix[all.enabled[i].name]
    check(math.abs(count/200-weight)<1,"service weighting")
end
check(Group.draw("Economy",driver,.65,1)=="Group" and Group.draw("Economy",driver,.65,4)=="Solo","purpose changes party")
check(Pay.extra(500,"Solo")==0 and Pay.extra(1500,"Group")==12 and Pay.extra(5000,"Shared")==34,"supplements")
for stars,odds in {0,0,15,45,75} do
    local n=0
    for roll=0,99 do if Pay.tip(100,stars,roll,.5)>0 then n+=1 end end
    check(n==odds,"tip odds")
end
check(Pay.tip(100,5,0,1)==25 and Pay.tip(100,4,0,0)==5 and Pay.tip(100,3,0,1)==8,"tip ranges")
local Demand=require("rydeme/dispatch/demand")
check(Demand.quote(18,30,.99).rate==2 and Demand.quote(11,30,0).rate==1,"surge limits")
local Journey=require("rydeme/driving/journey")
local rec={journey={base=100,traffic=0,elapsed=95},comfort=100,minComfort=100}
check(Journey.reward(rec,100)==10,"excellent")
rec.minComfort=80
check(Journey.reward(rec,100)==5,"on time")
rec.journey.elapsed=105
check(Journey.reward(rec,100)==0,"no late bonus")
local q={name="Economy",rate=1}
check(not Pay.accept(cab,q,2000,2,true,34,137) and not Pay.accept(cab,q,2000,2.1),"quote drift or excess surge")
for _,runCount in {5,6,10,11} do
    local ticket=Pay.accept(cab,q,2000,2,true,34,138)
    check(ticket.gross==138,"flat extras outside surge")
    Pay.start(ticket) Pay.tick(100,12)
    local before=credits
    local r=Pay.finish(ticket,cab,1,nil,true,runCount)
    check(r.incentive==(if runCount==5 then 50 elseif runCount==10 then 150 else 0),"streak")
    check(not Pay.finish(ticket,cab,1,nil,true,runCount) and credits==before+1,"once")
end
kv.pro_settings_v1={baseFare=5,perKm=8,minimum=8,farePercent=100,tipMax=50}
check(loaders["rydeme/storage/preferences"]().values.baseFare==24,"migrate defaults")
kv.pro_settings_v1.perKm=9
local custom=loaders["rydeme/storage/preferences"]().values
check(custom.baseFare==5 and custom.perKm==9,"preserve custom rates")
for _,limit in {3000,7000,8000,10000} do
    local paired,long,peak=0,0,0
    local rural,urban,extended,far=0,0,0,0
    for i=1,500 do
        local from=if i%2==0 then dense else sparse
        local kind=if i%3==0 then "Shared" else "Solo"
        local cap,approach=C.limits(from,limit)
        if limit==3000 then
            if from==sparse then check(cap==5000 and approach==3000,"rural recovery")
            else check(cap==3000 and approach==1500,"urban recovery") end
        else check(cap==limit and not approach,"ordinary range unchanged") end
        local p=C.new(from,({8,13,19,23})[i%4+1],true,kind,500,cap,cap)
        p.maxRide,p.maxPickup=cap,approach
        p.priority=limit>=8000
        run(p)
        if p.dest and p.dest.result then
            local meters=p.dest.length+(if p.via then p.via.length else 0)
            check(meters<=cap and meters>=500,"combined ride cap")
            check(not approach or p.pick.length<=approach,"local approach")
            if from==sparse then rural+=1 else urban+=1 end
            if meters>3000 then extended+=1 end
            if p.pick.length>1500 then far+=1 end
            paired+=1
            peak=math.max(peak,meters)
            if meters>7000 then long+=1 end
        end
    end
    if limit==3000 then
        print("Recovery urban",urban,"rural",rural,"over 3 km",extended,"pickup over 1.5 km",far)
        check(urban==250 and rural>234 and extended>0 and far>0,"rural coverage improves")
    end
    print("Range",limit,"paired",paired,"over 7 km",long,"max",peak)
    check(paired>=450 and (limit<=7000 or long>0),"reachable offers")
end
print("Economy checks",checks)
