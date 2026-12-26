local Pref=require("rydeme/storage/preferences")
local cfg=require("rydeme/core/config")
local names={"Moto","Saver","Economy","Economy XL","Comfort","Premium","Premium XL","Executive"}
for i,v in {{100,0,0},{25,20,55},{45,30,25},{10,70,20},{65,35,0},{70,30,0},{10,90,0},{85,15,0}} do
    local count={Solo=0,Group=0,Shared=0}
    for n=1,100 do
        local k=Group.draw(names[i],{rides=0},(n-.5)/100)
        count[k]+=1
    end
    check(count.Solo==v[1] and count.Group==v[2] and count.Shared==v[3],"mix "..names[i])
end
check(Pay.estimate(0,.6)==8 and Pay.estimate(3000,1)==29,"minimum and normal fare")
check(Group.draw("Economy XL",{rides=9},.85)=="Shared" and Group.draw("Economy XL",{rides=10},.85)=="Group","Silver halves shared weight")
local tiers=require("rydeme/dispatch/tiers")
local choices={model="test",enabled={{name="Economy",rate=1},{name="Premium",rate=2}}}
local function premiumCount(trips)
    Stats.now.rides=trips
    math.randomseed(928)
    local n=0
    for i=1,1000 do
        if tiers.choose(choices).rate==2 then n+=1 end
    end
    return n
end
local standard,priority=premiumCount(74),premiumCount(75)
check(standard>425 and standard<575 and priority>675 and priority<825,"Platinum priority within enabled services")
open()
Stats.now.rides=30 Stats.now.stars=3 Stats.now.reviews=3
tabs(-1)
-- Navigate two additional rows between ticks to keep the passenger replay timing.
keys[40]=true
for _=1,2 do require("rydeme/ui/screen").tick() end
table.clear(keys)
move(40) selectRow()
check(lines["Booking preferences"] and lines["Gold Partner"] and lines["Controls unlocked"],"partner preferences")
selectRow()
check(Group.draw("Premium XL",Stats.now,.99)=="Solo","group disabled")
selectRow() move(40) selectRow()
check(not Pref.values.shared and not loaders["rydeme/storage/preferences"]().values.shared,"Gold toggle persists at low rating")
check(Group.draw("Saver",Stats.now,.99)=="Group","Gold with one star skips shared")
check(Group.draw("Saver",{rides=29},.99)=="Shared","other saves remain locked")
check(Group.draw("Economy XL",Stats.now,.11)=="Group" and Group.draw("Economy XL",Stats.now,.99)=="Group","XL opt out keeps groups")
selectRow() move(40) selectRow()
check(Group.length(Stats.now)=="Short" and Group.length({rides=29})=="Any","distance gate")
move(39)
check(loaders["rydeme/storage/preferences"]().values.length=="Long","distance persisted")
selectRow() back() frame(.25)
Stats.now.rides=0 Stats.now.stars=0 Stats.now.reviews=0
back() close()
cfg.groups.weights.Economy={0,100,0}
loaded["rydeme/passengers/boarding"].groupRoute=function() return {{x=100,y=0,z=0}} end
loaded["rydeme/passengers/boarding"].atDoor=yes
loaded["rydeme/passengers/walk"].start=yes
loaded["rydeme/passengers/walk"].tick=function() return "there" end
local measured=1
local original=vise.native.call
local block=nil
local movingX=102
local entered,requested={},{}
Pick.pavement=function(q) return q end
loaded.vise_helpers.entity_coords=function(p)
    return true,if seatOf[p] then x elseif p=="A" then 100 elseif p=="B" then movingX else x,0,0
end
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="VISE::_CREATE_PED" then
        measured+=.013
        table.insert(requested,{x=b,y=c,time=U.clock})
    elseif n=="TASK::TASK_ENTER_VEHICLE" then
        table.insert(entered,{name=a,seat=d,time=U.clock})
        if block==a or block=="both" then return end
    end
    return original(n,s,a,b,c,d,...)
end
vise.time.clock=function() return measured end
local function startGroup(failure)
    block=failure
    table.clear(entered) table.clear(requested)
    ready()
    local o=Offer.peek().info
    check(o.kind=="Group" and o.pax==2 and o.via==nil,"group offer one stop")
    check(lines["RydeGo"] and lines["2 riders"] and lines["Group / 1 drop"],"booking HUD")
    take()
    x=100
    return Ride.trip()
end
local function deliver(j)
    local initial=credits
    for pos=200,2100,100 do x=pos frame() end
    check(j.phase=="leave" and j.record.row.gross==21 and credits==initial+1,"single original fare")
    frame()
    check(not Ride.on_ride() and not Pay.finish(j.ticket,cab,0,j.record,true),"payment consumed")
    check(releases.A==1 and releases.B==1,"release both handles once")
end
local j=startGroup(nil)
runUntil(function() return j.phase=="ride" end,"concurrent pickup",45)
check(#requested==2 and requested[2].time-requested[1].time>=1.5,"staggered creates")
check(requested[2].x~=requested[1].x,"distinct coordinates")
check(#entered==2 and entered[1].time==entered[2].time and entered[1].seat~=entered[2].seat,"parallel enter tasks")
check(Group.together(j) and target==dest and credits==0,"common destination")
local trace=table.concat(logs,"\n")
for rider=1,2 do
    check(trace:find("rider="..rider.." attempt=1 prep=0.00ms create_ped=13.00ms queued=1",1,true),"isolated creation time")
    check(trace:find("rider="..rider.." gap=",1,true),"separate async gap")
end
open()
check(lines["Drive to "..j.info.destination] and lines["Group of 2"],"named destination and separate group count")
close()
check(j.record.row.riders==2 and j.record.row.kind=="Group","receipt")
deliver(j)
check(exits.A==1 and exits.B==1,"normal group exits")
for _,failure in {"B","A"} do
    j=startGroup(failure)
    runUntil(function() return j.phase=="ride" end,"one rider fallback",320)
    check(j.reduced and j.record.row.riders==1 and j.fare~=failure and #entered==2,"keep seated rider without retargeting")
    check(j.record.row.boardSeconds>=25 and releases[failure]==1,"recovery recorded")
    deliver(j)
end
j=startGroup("B")
runUntil(function() return j.boarded end,"first seated",45)
check(lines["One seated, one boarding"],"live boarding status")
for i=1,140 do frame() end
check(#entered==2,"no retry")
occupants[entered[2].seat]="B" seatOf.B=entered[2].seat
runUntil(function() return j.phase=="ride" end,"late entry",15)
check(j.both and not j.reduced and #entered==2,"late rider kept seat")
deliver(j)
j=startGroup(nil)
runUntil(function() return #roster==1 end,"lead creation",12)
occupants[0]="other" occupants[1]="visitor"
runUntil(function() return j.phase=="ride" end,"seat taken in flight",330)
check(j.reduced and occupants[0]=="other" and occupants[1]=="visitor","no bystander removed")
deliver(j)
j=startGroup("both")
runUntil(function() return #entered==2 end,"separate retry test",45)
for i=1,140 do
    movingX=118-i*.1
    frame()
end
check(#entered==2,"no cross-seat reassignment")
movingX=102
runUntil(function() return not Ride.on_ride() end,"neither rider boards",320)
check(j.record.row.total==0 and j.record.row.stars==0 and releases.A==1 and releases.B==1,"both blocked no penalty")
local normal=Pick.pavement
local normalRead=loaded["rydeme/locations/nav"].read
for _,fails in {0,1,2} do
    j=startGroup(nil)
    runUntil(function() return #roster==1 end,"first spawned",15)
    local probes=0
    Pick.pavement=function(q)
        probes+=1
        if probes<=fails then return nil end
        return q
    end
    loaded["rydeme/locations/nav"].read=function()
        if probes<=fails then return "nopath" end
        return normalRead()
    end
    runUntil(function() return j.phase=="ride" end,"bounded second spawn",85)
    check(probes==math.min(fails+1,2),"two pavement aims at most")
    if fails==2 then
        check(j.reduced and #requested==1 and j.record.row.boardSeconds<5,"no boarding timeout for absent ped")
        for pos=200,2100,100 do x=pos frame() end
        frame()
    else
        check(j.both and #requested==2 and #entered==2,"rider recovered")
        deliver(j)
    end
    Pick.pavement=normal
    loaded["rydeme/locations/nav"].read=normalRead
end
j=startGroup("both")
runUntil(function() return #entered==2 end,"waiting to board",40)
check(Ride.driverCancel(j) and releases.A==1 and releases.B==1 and credits==8,"cancel concurrently")
j=startGroup("B")
runUntil(function() return j.boarded end,"one seated",40)
unload("test")
check(releases.A==1 and releases.B==1 and not Ride.busy() and credits==8,"unload mid boarding")
print("One-stop group checks",checks)
