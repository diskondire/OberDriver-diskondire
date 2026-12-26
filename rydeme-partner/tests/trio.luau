local cfg=require("rydeme/core/config")
cfg.groups.weights.Economy={0,100,0}
Pick.pavement=function(q) return q end
local board=loaders["rydeme/passengers/boarding"]()
local proxy=loaded["rydeme/passengers/boarding"]
proxy.atDoor,proxy.groupRoute,proxy.seen_from=board.atDoor,board.groupRoute,board.seen_from
proxy.groupDoor=board.groupDoor
proxy.groupDistance=board.groupDistance
loaded["rydeme/locations/doors"].offset=function(_,r,f,z) return {x=x+r,y=f,z=z} end
local positions,goals,entered,requests,block={},{},{},{},{}
local doorReads={}
local velocity=0
local missed,walkCount=0,0
local failSpawn=false
loaded.vise_helpers.entity_coords=function(p)
    local q=positions[p]
    if q and not seatOf[p] then return true,q.x,q.y,0 end
    return true,x,0,0
end
loaded["rydeme/passengers/walk"].start=function(p,q) goals[p]=q return true end
loaded["rydeme/passengers/walk"].tick=function(p)
    if block[p]=="door" then return "stuck" end
    if p=="A" and missed>0 then
        walkCount+=1
        missed-=1
        positions[p]={x=goals[p].x,y=0.1,z=0}
        return "there"
    end
    positions[p]=goals[p]
    return "there"
end
local original=vise.native.call
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,1,0 end
    if n=="ENTITY::GET_ENTITY_SPEED" and a==cab then return velocity end
    if n=="VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO" then
        doorReads[b]=(doorReads[b] or 0)+1
        if b==3 then return nil end
        return if b==2 or doorReads[b]>=2 then 0.5 else 0
    end
    if n=="VISE::_CREATE_PED" then
        if failSpawn and #roster==2 then return 0 end
        for i,q in requests do
            local separate=(q.x-b)^2+(q.y-c)^2>=1.25^2
            local recycled=i==1 and #requests==2 and b==q.x and c==q.y
                and (positions.A.x-b)^2+(positions.A.y-c)^2>=1.25^2
            check(U.clock-q.t>=1.5 and (separate or recycled),"staggered distinct spawn or vacated lead spot")
        end
        table.insert(requests,{x=b,y=c,t=U.clock})
    elseif n=="TASK::TASK_ENTER_VEHICLE" then
        check(velocity<1 and d>=0 and not entered[a] and board.atDoor(cab,a,d),"one entry at assigned door")
        for _,seat in entered do check(seat~=d,"independent seat reservations") end
        entered[a]=d
        if block[a] then return end
    end
    return original(n,s,a,b,c,d,...)
end
local function start(failures)
    block=failures or {}
    positions={A={x=96,y=-2},B={x=102,y=-2},C={x=104,y=1}}
    goals,entered,requests={},{},{}
    ready()
    local o=Offer.peek().info
    check(o.kind=="Group" and o.pax==3 and not o.via and lines["3 riders"],"trio offer")
    local count=Journal.count
    take()
    x=100
    local j=Ride.trip()
    check(j and j.record.row.riders==3 and Journal.count==count+1,"one ticket and receipt")
    return j
end
local function aboard(j,n)
    runUntil(function() return j.phase=="ride" end,"boarding",350)
    check(j.record.row.riders==n and j.record.row.gross==j.info.gross and (j.info.test or j.record.row.gross==58) and target==dest,"same quote and route")
    check((n==1 or Group.together(j)) and (n==3)==(j.third~=nil),"confirmed passengers")
end
local function clean()
    for _,ped in roster do check(releases[ped]==1,"released once "..ped) end
end
local function deliver(j,n)
    local count,paid,reviews=Journal.count,credits,Stats.now.reviews
    for pos=200,2100,100 do x=pos frame() end
    frame()
    check(not Ride.on_ride() and credits==paid+1 and Stats.now.reviews==reviews+1,"single payment and review")
    check(Journal.count==count and Journal.read(count).riders==n and not Pay.finish(j.ticket,cab,0,j.record,true),"one receipt without replay")
    clean()
end
ready()
occupants[0]="visitor" take()
check(not Ride.on_ride() and Journal.count==0,"lost third seat invalidates stale offer")
-- Replay the Business pickup: 5.3 seconds to arrival, failed opposite
-- point, sibling reservation, wide walk off target, then a valid wide walk.
do
    local party=require("rydeme/rides/party")
    local nav=loaded["rydeme/locations/nav"]
    local clear=loaded["rydeme/passengers/clear"]
    local ask,read,drop,release=nav.ask,nav.read,nav.drop,clear.release
    local clock=U.clock
    local origin={x=100,y=0,z=0}
    local at={x=-60,y=0,z=0}
    local function booking()
        return {ticket={id=22},info={kind="Group",pax=3},cab=cab,pickup=origin,spot_cand=origin}
    end
    local j=booking()
    local last,id,walks=clock,-1,{}
    nav.ask=function(a,b)
        if U.clock-last<1.1 then return nil end
        id+=1
        last=U.clock
        walks[id]={a,b}
        return id
    end
    nav.read=function(i)
        local q=assert(walks[i])
        walks[i]=nil
        if i==1 then q[2]={x=99,y=0,z=0} end
        if i==2 then q[2]={x=94,y=0,z=0} end
        return "found",{points=q,length=U.distance(q[1],q[2])}
    end
    local function plan(n)
        for _=1,n do U.clock+=0.033 party.prepare(j,at) end
    end
    plan(10)
    check(j.party.seed and j.party.previewThird.seed and id==-1,"both aims during lead walk, no competing request")
    j.spot,j.door_done=origin,true
    plan(42)
    local second=j.party
    check(second.spot and second.spot.x==101.5 and second.waited==0,"rider 2 reserved during lead acquisition")
    plan(98)
    local third=second.previewThird
    check(third.spot and third.spot.x>103 and third.wide and id==3,"wide reservation before arrival at live query cadence")
    check(not next(walks) and third.waited==0 and not next(requests) and #second.members==2,"plans cannot create or start timers")
    party.close(j)

    -- Cancellation while both walks are pending, including request zero.
    local dropped,released={},{}
    nav.read=function() return "pending" end
    nav.drop=function(i) check(walks[i] and not dropped[i],"release each navigation query once") dropped[i]=true end
    clear.release=function(k) released[k]=true end
    id,last=-1,U.clock-2
    j=booking()
    j.spot,j.door_done=origin,true
    plan(40)
    check(id==1 and j.party.plan.spot_ask==0 and j.party.previewThird.plan.spot_ask==1,"two live navigation handles")
    party.close(j)
    check(dropped[0] and dropped[1] and released["pickup companion"] and released["pickup companion 3"],"independent cancellation")
    nav.ask,nav.read,nav.drop,clear.release=ask,read,drop,release
    U.clock=clock
end

-- Companions can be ready outside the old 100 m gate, without starting boarding.
local early=start()
x=-60
runUntil(function() return early.party and early.party.members[3] and early.party.members[3].fare end,"trio ready at 160 m",120)
check(#requests==3 and not next(entered),"all waiting before pickup")
x=100
aboard(early,3)
deliver(early,3)

-- Downtown regression: opposite pavement blocked by car, other side
-- reserved for rider 2. The third must walk-check a wider location.
local scans=loaded["rydeme/passengers/peds"]
local scan=scans.scan
local near,wide=0,0
scans.scan=function(px,py,pz,radius,kind,...)
    if #roster==2 and kind==2 then
        if math.abs(px-100)<2 then near+=1 return {size=1} end
        wide+=1
    end
    return scan(px,py,pz,radius,kind,...)
end
local regression=start()
runUntil(function() return regression.party and regression.party.previewThird and regression.party.previewThird.spot end,"early reservation",60)
check(#requests==1 and regression.party.spot,"both spots validated before creating rider 2")
aboard(regression,3)
check(near==1 and wide==1 and math.abs(requests[3].x-100)>3,"wide checked pavement")
deliver(regression,3)
scans.scan=function(px,py,pz,radius,kind,...)
    if #roster==2 and kind==2 then return {size=1} end
    return scan(px,py,pz,radius,kind,...)
end
regression=start()
aboard(regression,2)
check(#requests==2,"no unsafe third spawn")
deliver(regression,2)
-- A late car forces the second rider to swap sides. The third rider must
-- discard the old reservation and move across before any more creation.
local blocked=false
scans.scan=function(px,py,pz,radius,kind,...)
    if not blocked and #roster==1 and kind==2 then blocked=true return {size=1} end
    return scan(px,py,pz,radius,kind,...)
end
regression=start()
aboard(regression,3)
check(blocked and requests[2].x<100 and requests[3].x>100,"reservations move after final traffic check")
deliver(regression,3)
scans.scan=scan
-- Hotel Transfer: every alternative for the third passenger is blocked.
-- The lead must leave the phone scenario and move before the original
-- position is allowed, even when the cab stops before normal early approach.
do
    local fare=loaded["rydeme/passengers/fare"]
    local unwait=fare.unwait
    for _,mode in {"phone","direct stop","stays busy","vehicle","cancel"} do
        local trip=start()
        x=60 velocity=12
        trip.spotReached=true
        positions.A={x=100,y=0,z=0}
        local since=nil
        fare.unwait=function(ped)
            if ped=="A" then
                since=since or U.clock
                if (mode=="stays busy" and U.clock-since<5.3) or (mode=="phone" and U.clock-since<2) then return false end
            end
            return unwait(ped)
        end
        scans.scan=function(px,py,pz,radius,kind,...)
            if #roster==2 and kind==2 and (px~=100 or mode=="vehicle") then return {size=1} end
            return scan(px,py,pz,radius,kind,...)
        end
        runUntil(function() return trip.party and trip.party.members[3] and trip.party.members[3].awaitingLead end,"third needs original",110)
        local third=trip.party.members[3]
        if mode=="phone" then
            for _=1,24 do frame() end
            check(since and third.waited==0 and not goals.A,"end phone scenario before stopping without walking into traffic")
        end
        check(not next(entered) and #requests==2,"no premature boarding or overlap")
        x=90 velocity=0
        if mode=="cancel" then
            check(Ride.driverCancel(trip),"cancel while waiting for clearance")
            clean()
        elseif mode=="vehicle" or mode=="stays busy" then
            aboard(trip,2)
            check(third.waited==5 and #requests==2,"occupied original remains blocked until deadline")
            deliver(trip,2)
        else
            runUntil(function() return #requests==3 end,"reclaimed lead spot",55)
            check(requests[3].x==100 and requests[3].y==0 and third.waited<5
                and not next(entered) and not trip.party.started,"clear original before entry")
            aboard(trip,3)
            deliver(trip,3)
        end
        fare.unwait,scans.scan=unwait,scan
    end
end
-- Rider 2 can need the original point while the cab is already parked.
local spawn=require("rydeme/passengers/spawn")
local canLead=spawn.canStartLead
local probes=0
spawn.canStartLead=function(r) probes+=1 return true end
local delayed=start()
runUntil(function() return probes>0 end,"parked lead opportunity",70)
check(not delayed.party.started and not next(entered),"three-rider boarding waits for companion list")
spawn.canStartLead=canLead
aboard(delayed,3)
deliver(delayed,3)
local j=start()
velocity=4
runUntil(function() return #requests==3 end,"third request",70)
for _=1,5 do frame() end
check(not next(entered),"no entry while moving")
velocity=0
aboard(j,3)
open() frame() check(lines["Group of 3"],"trip detail") close()
deliver(j,3)
check(exits.A==1 and exits.B==1 and exits.C==1,"all exit")
for _,failure in {{A=true},{B=true},{C="door"},{A=true,B=true}} do
    j=start(failure)
    local n=if failure.A and failure.B then 1 else 2
    aboard(j,n)
    check(j.reduced and j.record.row.boardSeconds>=25,"bounded partial recovery")
    deliver(j,n)
end
j=start()
failSpawn=true
aboard(j,2)
check(#roster==2 and j.reduced and j.record.row.boardIssue,"failed acquisition")
failSpawn=false
deliver(j,2)
j=start()
runUntil(function() return #roster==1 end,"lead")
occupants[0]="visitor"
aboard(j,2)
check(#roster==2 and occupants[0]=="visitor","occupied seat left alone")
deliver(j,2)
-- Shuttle regression. The lead reaches the final waypoint too far forward
-- for rear right. Never issue entry from the wrong zone or change seats.
for _,mode in {"recover","repeat","occupied"} do
    j=start()
    positions={A={x=104,y=-2},B={x=104,y=2},C={x=96,y=-2}}
    walkCount,missed=0,if mode=="repeat" then 2 else 1
    runUntil(function() return walkCount==1 end,"lead missed rear right",90)
    check(j.seat==2 and not entered.A and j.doorRetry and j.path,"replan same rear door while parked")
    if mode=="occupied" then occupants[2]="visitor" end
    if mode=="recover" then
        velocity=4
        for _=1,5 do frame() end
        check(not entered.A,"no entry while rolling on retry")
        velocity=0
        aboard(j,3)
        check(entered.A==2 and not j.reduced,"lead recovered reserved rear seat")
        deliver(j,3)
    else
        aboard(j,2)
        check(not entered.A and j.reduced and j.record.row.boardSeconds>=25,"no forced or repeated entry "..mode)
        if mode=="occupied" then check(occupants[2]=="visitor","visitor kept seat") end
        deliver(j,2)
    end
end
-- Three riders on the left. The one behind the bumper has the shortest
-- crossing to the right front. Straight-line scoring sends the one in front.
j=start()
positions={A={x=96,y=-2},B={x=98,y=-6},C={x=97,y=2}}
aboard(j,3)
check(entered.B==0 and entered.C==1 and entered.A==2,"balance actual rear-corner route distances")
deliver(j,3)
local paid=credits
j=start()
check(Ride.driverCancel(j),"before acquisition")
j=start()
runUntil(function() return #roster==2 and j.party and j.party.fare end,"before third")
check(Ride.driverCancel(j),"cancel during acquisition") clean()
j=start({A=true,B=true,C=true})
runUntil(function() return not Ride.on_ride() end,"all blocked",350)
check(j.record.row.total==0 and credits==paid,"no boarding no payment") clean()
j=start() aboard(j,3)
check(Ride.driverCancel(j),"cancel during ride") clean()
j=start() aboard(j,3)
for pos=200,2000,100 do x=pos frame() end
vacate("C") x=2100
runUntil(function() return not Ride.on_ride() end,"missing third",40)
check(credits==paid,"settlement refused") clean()
j=start() aboard(j,3)
loaded.vise_helpers.get_wanted_level=function() return true,1 end
frame(.6)
check(not Ride.busy() and credits==paid and j.record.closed,"safety stops trio") clean()
loaded.vise_helpers.get_wanted_level=function() return true,0 end
for _=1,62 do frame(1) end
open() tabs(-1)
for _=1,6 do move(40) end
selectRow() move(40) move(40) selectRow() selectRow()
local P=require("rydeme/career/profiles")
check(P.dev(),"Developer selected")
P.cycle(3) P.cycle(3)
back() back() back() close()
local savedWrites=writes
local savedTrips=kv.pro_history_count
check(not next(doorReads),"no group door sampling on story profiles")
j=start() aboard(j,3)
local log=table.concat(logs,"\n")
check(doorReads[1]==2 and doorReads[2]==1 and doorReads[3]==1,"stop polling after opening or unavailable baseline")
check(log:find("door=1 command_s=[%d.]+ open_after_s=0%.%d+ seated_after_s=")~=nil,"front opening timestamp")
check(log:find("open_after_s=already_open",1,true) and log:find("open_after_s=unavailable",1,true),"no fabricated opening times")
for pos=200,2100,100 do x=pos frame() end
frame()
check(credits==paid and writes==savedWrites and kv.pro_history_count==savedTrips,"Developer trio does not credit or save")
check(Journal.messages[1].body:find("No payout") and Journal.read(1).riders==3,"simulated trio receipt")
clean()
print("Three-rider checks",checks)
