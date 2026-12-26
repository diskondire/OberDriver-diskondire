local receive
local saved,written,fail=nil,0,false
local partner=vise.storage
local driver={get=function() return saved end,set=function(key,value)
    assert(key=="drivers")
    if fail then return false end
    saved=value written+=1 return true
end}
vise.events={on=function(name,f) assert(name=="rdyeme.drivers.v2") receive=f end,
    emit=function(name,value)
        assert(name=="rdyeme.drivers.v2")
        vise.storage=driver
        receive(value)
        vise.storage=partner
        return 1
    end}
local function start()
    vise.storage=driver
    receive=nil
    loaders.rdyeme_drivers()
    vise.storage=partner
end
saved={version=9}
start()
check(receive==nil and saved.version==9,"incompatible mirror preserved")
saved="broken"
start()
check(receive==nil,"malformed mirror preserved")
saved={version=1,Lucia="edited"}
start()
-- Older v3 secondary records omit day_seconds. Their bytes must never be rewritten on read.
local legacy='{"v":3,"stars":4,"reviews":1,"rides":1,"meters":300,"money":23,"best":0,"day":1,"day_rides":1,"day_money":23,"accepted":1,"declined":0,"expired":0,"cancelled":0,"goalDay":1,"daily":1,"week":0,"weekly":0,"areas":""}'
local profiles=require("rydeme/career/profiles")
local secondary,exists=profiles.secondary,profiles.exists
profiles.secondary=function() return legacy end
profiles.exists=yes
local S=require("rydeme/storage/stats")
S.tick()
check(written==1 and saved.Jason and saved.Jason.completedRides==1 and saved.Jason.lastDay.drivingSeconds==nil
    and not kv.drivers and not kv.rdyeme_profiles_v1 and credits==0,"legacy secondary has unknown duration")
legacy=legacy:gsub('"money":23','"money":-5')
gen+=1 S.tick()
check(written==1,"malformed legacy counter never replaces mirror")
profiles.secondary,profiles.exists=secondary,exists
gen+=1 S.tick()
check(written==2 and saved.Jason==nil,"clean story only")
S.add(1200,50,123,5,1,90)
local original=saved.Lucia
check(saved.version==2 and original.id==1 and original.name=="Lucia" and original.completedRides==1
    and original.earningsDollars==50 and original.distanceMeters==1200 and original.lastDay.drivingSeconds==90
    and original.dropOffsByAreaHash["0000007B"]==1 and original.career.membership=="Bronze"
    and original.rating.display=="5.00 / 5","structured story mirror")
check(S.activate(2),"Jason create")
S.add(300,23,0,4,1)
check(saved.Jason.id==2 and saved.Jason.name=="Jason" and saved.Jason.earningsDollars==23
    and saved.Lucia.earningsDollars==50,"Jason isolated")
local count=written
start()
S.activate(1) S.activate(2)
check(count==written,"disk dedup across listener restart")
S.activate(3) S.add(100,800,0,5,1)
check(written==count,"Developer excluded")
S.activate(2) S.activate(1,"delete")
check(saved.Jason==nil and saved.Lucia.completedRides==1,"remove deleted record")
fail=true
S.add(400,34,0,5,1)
check(saved.Lucia.completedRides==1 and string.find(blobs["Ober Pro Stats"],'"rides":2'),"failure isolated")
fail=false
status="not_read" gen+=1 S.tick()
check(saved.Lucia.completedRides==1,"unreadable save preserved")
saved.Lucia.earningsDollars=99999
start()
status=nil gen+=1 S.tick()
check(saved.Lucia.earningsDollars==84 and S.now.money==84 and credits==0,"edits never imported or paid")
blobs["Ober Pro Stats"]=nil gen+=1 S.tick()
check(saved.Lucia.completedRides==0 and credits==0,"empty story is authoritative")

-- Recreate the storage modules independently of process-local guards.
vise.events=nil
local store,save=vise.storage.set,vise.gameui.save_set
local function boot(restart)
    if not restart then table.clear(kv) table.clear(blobs) end
    gen+=1 status=nil failedWrites=false
    vise.storage.set=store vise.gameui.save_set=save
    for _,name in {"career/profiles","storage/stats","notifications/journal"} do
        loaded["rydeme/"..name]=nil
    end
    local stats=require("rydeme/storage/stats")
    stats.tick()
    return stats,require("rydeme/career/profiles"),require("rydeme/notifications/journal")
end
local stats,p,j=boot()
local function reserve(receipt)
    local t={epoch=p.epoch,generation=stats.generation(),gross=63,id=1,name="Economy",rate=1,meters=2000}
    local r=if receipt then j.begin(t,{pickup="A",destination="B"},1000,5,1) else nil
    local reward,day=stats.incentive()
    return stats.reserve(t,r,63+reward,day,reward),r
end
local function post(c)
    return stats.confirm(c,c.due,true) and stats.add(1000,c.due,1,5,c.day,40,c)
end
local function archive(r)
    return j.finish(r,"Completed","OK",{fare=63,tip=0,reward=0,incentive=r.claim.incentive,late=0,damage=0,stars=5})
end
local key="rdyeme_settlement_v1_1"
failedWrites=true
check(not reserve(),"no intent with failed story save")
failedWrites=false
vise.storage.set=function() return false end
check(not reserve(),"no intent with full storage")
vise.storage.set=store
kv[key]={version=2}
check(not reserve() and kv[key].version==2,"unsupported claim preserved")
kv[key]=nil
local c=reserve()
check(c and stats.ready(c) and stats.abort(c) and not stats.blocked(),"verified no-submission abort")
blobs["Ober Pro Stats"]=nil
check(not reserve(),"same-generation disappearance detected")
stats,p,j=boot()
check(reserve()~=nil,"intent persisted")
stats,p,j=boot(true)
check(stats.blocked() and not reserve() and not stats.activate(1,"reset"),"restart after reservation locks retries")
for _,amount in {0,1,64,-1} do
    stats,p,j=boot()
    c=reserve()
    check(not stats.confirm(c,amount,true) and kv[key].phase=="uncertain","ambiguous or wrong amount")
    stats,p,j=boot(true)
    check(stats.blocked() and not reserve() and stats.now.money==0,"uncertain survives restart")
end

stats,p,j=boot()
check(stats.activate(2),"new Jason profile")
j.switch(1,false)
local _,day=stats.incentive()
stats.now.goalDay=day stats.now.week=require("rydeme/career/career").week(day)
stats.now.daily=4 stats.now.weekly=19 stats.now.rides=29
stats.offer("accept")
status="not_read" gen+=1 stats.tick()
check(not reserve(),"Jason cannot miss simultaneous milestones on unreadable story")
status=nil gen+=1 stats.tick()
c=reserve()
check(c and c.incentive==600,"Jason milestones preserved")
vise.storage.set=function(k,v)
    if k=="rdyeme_profiles_v1" then return true end
    return store(k,v)
end
check(not post(c) and stats.now.rides==29,"silent Jason stats loss does not complete")
vise.storage.set=store
check(stats.activate(1),"return to Lucia")
j.switch(2,false)
check(not stats.blocked(),"Jason claim isolated during current session")
stats,p,j=boot(true)
check(not stats.blocked() and stats.activate(2),"Lucia unaffected by Jason intent")
j.switch(1,false)
check(stats.blocked() and not reserve() and not stats.activate(1,"delete"),"Jason cannot repeat or delete unresolved milestone")

stats,p,j=boot()
stats.now.goalDay=day stats.now.week=require("rydeme/career/career").week(day)
stats.now.daily=4 stats.now.weekly=4 stats.now.rides=4
stats.offer("accept")
c=reserve()
check(c and c.incentive==100,"fifth ride daily award")
vise.gameui.save_set=function() return true end
check(not post(c) and stats.now.rides==4,"silent story loss restores local counters")
stats,p,j=boot(true)
check(stats.blocked() and stats.now.daily==4 and not reserve(),"posted claim blocks repeat daily bonus after lost counters")
check(stats.paymentReview().due==163 and stats.paymentReview().bonus==100 and not stats.allowances(),"show paused amount and bonus without granting uses")
stats,p,j=boot()
vise.storage.set=function(k,v)
    if k=="pro_history_count" then return false end
    return store(k,v)
end
check(not reserve(true),"orphaned first receipt prevented submission")
stats,p,j=boot(true)
check(stats.blocked(),"orphaned receipt detected after restart")
kv.pro_history_count={n=1}
stats,p,j=boot(true)
check(not stats.blocked(),"verified index repair restores availability")
local claim,record=reserve(true)
check(post(claim),"money and stats confirmed before history")
vise.storage.set=function(k,v)
    if k=="pro_trip_2" then return false end
    return store(k,v)
end
check(not archive(record) and record.row.status=="Unconfirmed","failed final receipt remains unresolved")
stats,p,j=boot(true)
check(stats.blocked() and stats.now.money==63 and not reserve(),"confirmed money cannot replay after archive fault")
for _,phase in {"posted","recorded","done"} do
    stats,p,j=boot()
    claim,record=reserve(true)
    vise.storage.set=function(k,v)
        if k==key and v.phase==phase then return false end
        return store(k,v)
    end
    local added=post(claim)
    check(added==(phase=="done"),"stop at missing marker "..phase)
    if added then check(not archive(record),"cannot complete missing terminal marker") end
    stats,p,j=boot(true)
    check(stats.blocked() and not reserve() and j.read(1).status~="Completed","restart at marker "..phase)
    check(stats.now.rides==(if phase=="posted" then 0 else 1),"no replay during recovery")
end
stats,p,j=boot()
claim,record=reserve(true)
check(post(claim) and archive(record) and kv[key].phase=="done","receipt closes exact claim")
stats,p,j=boot(true)
check(not stats.blocked() and stats.now.money==63 and reserve().serial==2,"verified receipt permits next operation")
