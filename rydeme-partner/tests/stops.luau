-- Use the real ride, receipt, seat validation and payment paths.
local cfg=require("rydeme/core/config")
local pay=cfg.longDistance
check(not pay.enabled and Pay.distanceBonus(10000,1,1)==0,"default unchanged")
pay.enabled=true
check(Pay.distanceBonus(4999,1,1)==0 and Pay.distanceBonus(5000,1,1)==5,"first tier")
check(Pay.distanceBonus(7999,1,1)==7 and Pay.distanceBonus(8000,1,1)==11,"highest only")
check(Pay.distanceBonus(10000,4,1)==15 and Pay.distanceBonus(8000,1,0.5)==5,"cap and deductions")
local ctx=loaded["rydeme/dispatch/context"]
local originalTick=ctx.tick
local n=3
local triple=false
local originalLeg=Line.leg
local objective
Line.leg=function(words) objective=words originalLeg(words) end
local park=place(3700,"Park")
local tower=place(5300,"Tower")
ctx.tick=function(p)
    originalTick(p)
    if not p.done or not p.dest then return end
    if triple or p.dropRange and p.dropRange.pickups==3 then
        p.via3={done=true,result=place(1100,"Station"),length=500}
        p.dest.length-=500
    end
    if n==1 then return end
    p.chain={p.dest,{done=true,result=park,length=1600}}
    if n==3 then table.insert(p.chain,{done=true,result=tower,length=1600}) end
end
local board=loaded["rydeme/passengers/boarding"]
board.groupRoute=function() return {{x=100,y=0,z=0}} end
board.atDoor=yes
-- The front passenger door is on the right in this fixture.
board.side_of=function(_,p) return if p=="B" then "left" else "right",true end
loaded["rydeme/passengers/walk"].start=yes
loaded["rydeme/passengers/walk"].tick=function() return "there" end
Pick.pavement=function(q) return q end
loaded.vise_helpers.entity_coords=function(p)
    return true,if seatOf[p] or p=="cab" or p=="player" then x elseif p=="B" then (if Ride.trip() and Ride.trip().info.via then 600 else 102) elseif p=="C" then (if Ride.trip() and Ride.trip().info.via3 then 1100 else 98) else 100,0,0
end
local function drive(goal)
    while x~=goal do
        x+=math.clamp(goal-x,-100,100)
        frame()
    end
end
local function start(pool,stops,partial,twoSeats)
    n=stops
    cfg.groups.weights.Economy=if pool then {0,0,100} else {0,100,0}
    drive(0)
    local capacity=Group.capacity
    if twoSeats then Group.capacity=function(car) return math.min(2,capacity(car)) end end
    ready()
    local o=Offer.peek()
    -- Developer can draw RydeLite even when the story driver disabled it.
    local rate=if o.info.rideId=="Saver" then 0.85 else 1
    local meters=2000+1600*(n-1)
    check((if n==1 then not o.info.drops else #o.info.drops==n and o.words:find("Drop 2")) and o.info.distanceBonus==Pay.distanceBonus(meters,rate,1),"offer stops and bonus")
    open() frame() check(lines["Drop-off 1"],"phone route") close()
    take()
    Group.capacity=capacity
    if twoSeats then check(o.info.pax==2,"two-seat offer") end
    x=100
    if pool then
        check(objective:find("first passenger") and objective:find(o.info.pickup,1,true),"first pickup instructions")
        runUntil(function() return Ride.trip().first end,"pickup 1",30)
        check(objective:find("second passenger") and objective:find(o.info.via,1,true),"second pickup instructions")
        drive(600)
        if o.info.via3 then
            runUntil(function() return Ride.trip().third end,"pickup 2",40)
            check(target.x==1100 and Journal.messages[1].title=="Third pickup" and Ride.trip().record.thirdPickup,"third pickup GPS")
            check(objective:find("third passenger") and objective:find(o.info.via3,1,true),"third pickup instructions")
            drive(1100)
        end
    end
    local j=Ride.trip()
    if partial then occupants[0]="visitor" end
    runUntil(function() return j.phase=="ride" end,"boarding",if pool and partial then 140 else 120)
    if o.info.via3 then check(Journal.messages[1].title=="Third passenger","third greeting") end
    check(j.ticket.meters==meters and j.dest==dest and target==dest,"first GPS")
    return j
end
local function done(j,count,bonus)
    local before,stars,trips=credits,Stats.now.reviews,Journal.count
    local total=money
    for i=1,count do
        check(objective:find("Drop off") and objective:find(j.info.destination,1,true),"current drop objective")
        if j.info.via3 and count==2 and i==2 and not j.reduced then check(objective:find("passengers 2 and 3"),"shared exit") end
        drive(j.dest.x)
        if i<count then
            check(not Pay.finish(j.ticket,cab,0,j.record,true),"early settlement rejected")
            check(j.exiting and credits==before and Stats.now.reviews==stars,"no mid-route settlement")
            runUntil(function() return not j.exiting end,"exit",10)
            check(target==(if i==1 then park else tower) and j.stopIndex==i+1,"next GPS")
        end
    end
    frame()
    local row=Journal.read(trips)
    check(not Ride.on_ride() and Journal.count==trips and (row.completedStops or 1)==count,"one receipt")
    check(Stats.now.reviews==stars+1 and credits==before+1 and money-total==row.total,"one payment and review")
    check((row.distanceBonus or 0)==bonus and row.total==row.gross+row.tip+row.reward+row.incentive+bonus,"bonus once")
    check(not Pay.finish(j.ticket,cab,0,j.record,true),"no replay")
    for _,ped in roster do check(exits[ped]==1 and releases[ped]==1,"exit and release once") end
end
local j=start(false,3)
done(j,3,5)
done(start(false,2),2,0)
done(start(false,2,false,true),2,0)
j=start(false,3,true)
check(#j.chain==2 and j.record.row.km==3.6,"reduction drops unused leg")
done(j,2,0)
j=start(true,2)
done(j,2,0)
-- One pickup in the middle is still paid service. Exclude the 100 m
-- approach and all actual detours from the 3.6 km tier decision.
pay.tiers={{3600,5},{3700,10}}
j=start(true,2)
drive(1800) drive(1400)
done(j,2,4)
pay.tiers={{5000,5},{8000,8}}
local before=credits
-- The host may report outside while a seat is unreadable or still occupied.
-- Neither the route nor the receipt may advance until both sources agree.
do
    j=start(true,2)
    waitAtExit=true
    drive(2100)
    local slot,original,pending=seatOf.A,vise.native.call,j.record.pendingDrops
    local thrown,signature=0,false
    vise.native.call=function(name,sig,a,b,c,d,e,...)
        if name=="PED::IS_PED_IN_VEHICLE" and a=="A" then
            signature=sig=="h,h,b,b,b->b" and b==cab and c==false and d==false and e==false
            return false
        end
        if name=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" and b==slot then thrown+=1 error("seat unavailable") end
        return original(name,sig,a,b,c,d,e,...)
    end
    frame()
    check(thrown>0 and signature and j.exiting=="A" and j.first=="A" and j.stopIndex==1
        and j.record.pendingDrops==pending and not releases.A and target==dest,"unreadable seat freezes drop")
    vise.native.call=original
    vacate("A") occupants[slot]="visitor"
    frame(.2)
    check(j.exiting=="A" and target==dest and not releases.A,"replacement occupant blocks exit proof")
    occupants[slot]=nil
    frame(.2) frame(.2)
    check(not j.exiting and j.stopIndex==2 and target==park and releases.A==1
        and j.record.pendingDrops==pending-1 and credits==before,"delayed exit advances once")
    check(Ride.driverCancel(j),"stop fixture closed")
    waitAtExit=false
end
j=start(true,2)
waitAtExit=true
drive(2100) frame()
check(j.exiting=="A" and not exits.B,"Pool pickup 1 exits first")
runUntil(function() return not Ride.on_ride() end,"exit timeout",120)
check(credits==before and releases.A==1 and releases.B==1,"safe timeout")
waitAtExit=false
j=start(false,3)
drive(2100) frame()
check(Ride.driverCancel(j) and j.record.row.completedStops==1 and j.record.row.total==0,"cancel after first stop")
for _,ped in roster do check(releases[ped]==1,"release after cancellation") end
j=start(false,3)
drive(2100)
vacate("C") frame()
check(not Ride.on_ride() and credits==before,"remaining rider lost")
-- Both survivors still sit, but changing seats invalidates the frozen roster.
j=start(false,3)
drive(2100)
local lead,other=j.fare,j.third
local x1,x2=seatOf[lead],seatOf[other]
seatOf[lead],seatOf[other]=x2,x1
occupants[x1],occupants[x2]=other,lead
frame()
check(not Ride.on_ride() and credits==before and j.stopIndex==1,"survivor seat swap interrupts without credit")
triple=true
for drops=1,3 do
    j=start(true,drops)
    check(j.info.pax==3 and j.record.thirdPickup and #roster==3,"three separate pickups")
    done(j,drops,if drops==3 then 5 else 0)
end
j=start(true,3,true)
check(j.reduced and j.record.row.riders==2 and #j.chain==2 and j.record.row.km==3.6,"blocked third seat retains two")
check(releases.C==1 and not exits.C,"unboarded third passenger released")
table.remove(roster)
done(j,2,0)
triple=false
before=credits
-- Developer mode must never credit or persist even with the proposal on.
loaded.vise_helpers.get_wanted_level=function() return true,1 end
frame(.6)
loaded.vise_helpers.get_wanted_level=function() return true,0 end
for _=1,62 do frame(1) end
open() tabs(-1)
for _=1,6 do move(40) end
selectRow() move(40) move(40) selectRow() selectRow()
local P=require("rydeme/career/profiles")
check(P.dev(),"Developer selected")
for _=1,4 do P.cycle(3) end
check(P.booking()=="Group" and P.dropRange()[1]==2 and P.dropRange()[2]==3,"multi only")
P.cycle(3)
check(P.dropRange()[2]==2,"two only")
P.cycle(3)
check(P.dropRange()[1]==3,"three only")
local offerPlan=ctx.tick
local attempts=0
ctx.tick=function(p)
    offerPlan(p)
    if p.done then
        attempts+=1
        if attempts==1 then p.chain=nil elseif attempts==2 then table.remove(p.chain) end
    end
end
back() back() back() close()
local savedWrites=writes
j=start(false,3)
check(attempts>=3,"reject common and two-drop offers in three-only mode")
for _,stop in {2100,3700,5300} do drive(stop) frame() end
check(not Ride.on_ride() and j.record.row.distanceBonus==(if j.ticket.name=="Saver" then 4 else 5) and j.record.row.completedStops==3,"simulated stops")
check(credits==before and writes==savedWrites and Journal.messages[1].body:find("No payout"),"no cash or persistence")
P.cycle(3)
check(P.value(3)=="RydePool 2 drops" and P.booking()=="Shared" and P.dropRange()[1]==2 and P.dropRange()[2]==2,"split pool only")
attempts=0
j=start(true,2)
check(attempts>=3 and j.info.via and j.info.kind=="Shared" and #j.chain==2,"reject shared destination Pool offers")
drive(2100) frame()
check(exits.A==1 and not exits.B and target==park,"Pool first exit and second route")
drive(3700) frame()
check(j.record.row.completedStops==2 and j.record.closed and credits==before and writes==savedWrites,"Pool simulation only")
for count=1,3 do
    P.cycle(3)
    check(P.booking()=="Shared" and P.dropRange().pickups==3 and P.dropRange()[1]==count,"three pickup filter")
    j=start(true,count)
    check(j.info.pax==3 and j.first=="A" and j.third=="B" and j.fare=="C" and Group.together(j),"3 confirmed riders")
    for i=1,count do
        check(objective:find("Drop off") and objective:find(j.info.destination,1,true),"current drop objective")
        if j.info.via3 and count==2 and i==2 and not j.reduced then check(objective:find("passengers 2 and 3"),"shared exit") end
        drive(j.dest.x)
        if i<count then
            check(j.exiting==(if i==1 then "A" else "B") and not j.record.closed,"pickup order exits")
            runUntil(function() return not j.exiting end,"intermediate exit",10)
        end
    end
    frame()
    check(j.record.closed and j.record.row.status=="Completed" and j.record.row.via3==j.info.via3 and j.record.row.km==2+1.6*(count-1),"pool receipt")
    check(not Ride.on_ride() and credits==before and writes==savedWrites,"simulation only")
    for _,ped in roster do check(exits[ped]==1 and releases[ped]==1,"pool cleanup") end
end
P.cycle(3)
check(P.booking()=="Random" and not P.dropRange(),"restore normal dispatch")

-- Simulate a missed first frame without creating another passenger.
local scans=0
local peds=loaded["rydeme/passengers/peds"]
local originalScan=peds.of_model
peds.of_model=function() scans+=1 return {} end
local waiting={phase="find",info={kind="Shared"},spot=pickup,timer=0}
local manager=require("rydeme/passengers/manager")
local now=U.clock
for _,dt in {0,0.016,0.032,0.064,0.11} do
    U.clock=now+dt
    manager.find_spawn(waiting)
end
check(scans==2 and waiting.spawnChecks==2,"one extra next-frame check, then backoff")
U.clock=now+0.12
manager.find_spawn(waiting)
check(scans==3,"normal 100 ms checks resume")
U.clock=now
peds.of_model=originalScan
print("Multi-stop and distance checks",checks)
