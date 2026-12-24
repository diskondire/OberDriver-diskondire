local cfg=require("rydeme/core/config")
cfg.groups.weights.Economy={0,100,0}
Pick.pavement=function(q) return q end
local board=loaders["rydeme/passengers/boarding"]()
local proxy=loaded["rydeme/passengers/boarding"]
proxy.atDoor,proxy.groupRoute,proxy.seen_from=board.atDoor,board.groupRoute,board.seen_from
loaded["rydeme/locations/doors"].offset=function(_,r,f,z) return {x=x+r,y=f,z=z} end
local positions,goals,entered,requests,block={},{},{},{},{}
local velocity=0
local failSpawn=false
loaded.vise_helpers.entity_coords=function(p)
    local q=positions[p]
    if q and not seatOf[p] then return true,q.x,q.y,0 end
    return true,x,0,0
end
loaded["rydeme/passengers/walk"].start=function(p,q) goals[p]=q return true end
loaded["rydeme/passengers/walk"].tick=function(p)
    if block[p]=="door" then return "stuck" end
    positions[p]=goals[p]
    return "there"
end
local original=vise.native.call
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,1,0 end
    if n=="ENTITY::GET_ENTITY_SPEED" and a==cab then return velocity end
    if n=="VISE::_CREATE_PED" then
        if failSpawn and #roster==2 then return 0 end
        for _,q in requests do
            check(U.clock-q.t>=1.5 and (q.x-b)^2+(q.y-c)^2>=1.25^2,"staggered distinct spawn")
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
scans.scan=scan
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
j=start() aboard(j,3)
for pos=200,2100,100 do x=pos frame() end
frame()
check(credits==paid and writes==savedWrites and kv.pro_history_count==savedTrips,"Developer trio does not credit or save")
check(Journal.messages[1].body:find("No payout") and Journal.read(1).riders==3,"simulated trio receipt")
clean()
print("Three-rider checks",checks)
