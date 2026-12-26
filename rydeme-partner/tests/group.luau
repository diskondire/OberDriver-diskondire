require("rydeme/core/config").groups.weights.Economy={0,0,100}
local function first()
    ready()
    local offer=Offer.peek()
    check(offer.info.via and offer.info.legMeters==500,"two pickup card")
    take()
    local trip=Ride.trip()
    check(trip and trip.via==second and trip.ticket.pair and target==pickup,"first route")
    check(trip.info.title=="RydeGo  Est. $21" and trip.ticket.meters==2000,"one estimate for 500 + 1500")
    x=100
    runUntil(function() return Ride.trip() and Ride.trip().first end,"first boarding",18)
    local j=Ride.trip()
    check(j.ticket==trip.ticket and j.record==trip.record and j.record.row.via,"one booking")
    check(j.first=="A" and seatOf.A and #roster==1 and target==second,"first remains aboard")
    check(not j.record.arrived and j.record.pickupStart and j.record.left>0,"fresh timer")
    check(not Pay.finish(j.ticket,cab,0,j.record),"partial settlement blocked")
    return j
end
local function approach()
    for i=200,600,100 do x=i frame() end
end
local function both()
    local j=first()
    approach()
    runUntil(function() return Ride.trip() and Ride.trip().phase=="ride" end,"second boarding",18)
    check(j.both and j.fare=="B" and #roster==2 and Group.together(j),"both seated")
    check(seatOf.A~=seatOf.B and target==dest,"distinct seats and common destination")
    return j
end
check(Group.eligible(cab),"regular car")
doors=4 check(not Group.eligible(cab),"two door") doors=6
bike=true check(not Group.eligible(cab),"motorbike") bike=false
class=12 check(not Group.eligible(cab),"cargo van") class=1
warp=true check(not Group.eligible(cab),"warp seats") warp=false
occupants[2]="X" occupants[1]="Y" check(not Group.eligible(cab),"one usable seat")
occupants[1]=nil check(Group.eligible(cab),"exactly two available")
ready()
open() frame()
check(lines["New ride request"] and lines["RydePool, 2 riders"] and lines[Offer.peek().info.via],"both stops on phone")
close()
occupants[2]="X" occupants[1]="Y" take()
check(not Ride.on_ride() and Journal.count==0,"seat lost before acceptance")
local j=both()
check(credits==0 and Journal.count==1,"no early payment")
waitAtExit=true
for i=700,2100,100 do x=i frame() end
check(credits==1 and j.record.row.total==money and j.record.row.gross==21,"single credit")
check(exits.A==1 and exits.B==1 and Stats.now.rides==1,"two exits one trip")
frame() check(Ride.on_ride(),"wait for both exits")
vacate("A") frame()
check(not Ride.on_ride() and releases.A==1 and releases.B==1,"both cleaned")
check(not Pay.finish(j.ticket,cab,0,j.record,true) and credits==1,"no replay")
check(Journal.read(1).riders==2 and Journal.read(1).via,"one receipt")
waitAtExit=false
local a=first()
check(Ride.driverCancel(a) and releases.A==1 and a.record.row.stars==1,"cancel between pickups")
local b=first()
occupants[0]="X" occupants[1]="Y" approach()
runUntil(function() return b.reduced end,"recover after seat loss",150)
check(b.record.row.riders==1 and b.ticket.gross==21,"recovery keeps quote")
check(not releases.A and releases.B==1,"missing companion released in original world")
gen+=1 frame()
check(b.record.row.stars==0 and not releases.A and releases.B==1 and not Ride.busy(),"load forgets remaining passenger")
local c=both()
for i=700,2000,100 do x=i frame() end
vacate("A") x=2100
runUntil(function() return not Ride.on_ride() end,"missing first",35)
check(c.record.row.total==0 and credits==1 and releases.B==1,"missing rider cannot pay")
local d=first()
denySpawn=true approach()
for i=1,96 do frame(1) end
check(d.reduced and d.record.row.boardIssue=="Second pickup timed out","spawn failure bounded")
gen+=1 frame()
local late=first()
local lateLimit=late.record.row.limit
check(lateLimit==105,"500 m second pickup allowance")
for i=1,lateLimit+late.record.graceTime+31 do frame(1) end
check(not Ride.on_ride() and late.record.row.status=="Passenger cancelled" and credits==1,"second deadline")
local hold=first()
local r=hold.record
local start=U.clock
for i=1,60 do frame(1/60) end
check(math.abs(U.clock-start-1)<.001 and r.left<lateLimit,"countdown with first rider")
paused=true frame(20) paused=false
check(math.abs(U.clock-start-1)<.001,"pickup two pauses")
health=.60
for i=1,6 do frame(.2) end
check(not Ride.on_ride() and hold.record.row.status=="Damage cancellation" and releases.A==1,"damage after first pickup")
health=1
local e=both()
gen+=1 frame()
check(not Ride.on_ride() and not releases.A and not releases.B and credits==1,"save change never commands old riders")
check(e.record.closed and not Pay.finish(e.ticket,cab,0,e.record,true) and credits==1,"generation change blocks settlement")
local f=both()
unload("test")
check(not Ride.busy() and releases.A==1 and releases.B==1 and credits==1,"unload both")
check(not Pay.finish(f.ticket,cab,0,f.record,true),"no payment after unload")
loaders.rdyeme_partner() frame()
local wreck=both()
dead=true frame()
check(not Ride.busy() and wreck.record.row.reason=="Vehicle destroyed" and releases.A==1 and releases.B==1,"wreck releases pair")
dead=false
for i=1,181 do frame(1) end
direct=true ready()
check(not Offer.peek().info.via,"no second route falls back to solo")

local synthetic={row={limit=60,wait=73,via="B"},start=U.clock-73,late=10,graceTime=0,cancelTime=30}
Journal.nextPickup(synthetic,500)
check(not Journal.approach(synthetic,false) and synthetic.late==10,"first deduction survives new timer")
U.clock+=109
check(not Journal.approach(synthetic,true) and synthetic.late==10,"two late pickups do not stack")
local net=Journal.net({late=synthetic.late,damage=0},100,0,5)
check(net==90,"one late deduction")
local saved=vise.native.call
local calls=0
vise.native.call=function(...) calls+=1 return saved(...) end
local probe={first="A",cab=cab,both=true}
seatOf.A=2 occupants[2]="A"
for i=1,3600 do
    U.clock+=1/60
    assert(not Group.watch(probe,function() end),"first rider monitor")
end
check(calls<=480,"no per-frame first rider scan")
print("One minute, first rider probes",calls)
print("Two-stop checks",checks)
