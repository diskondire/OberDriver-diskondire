open()
if ruralRecovery then
    point=sparse
    Stats.now.rides,Stats.now.reviews,Stats.now.stars=10,10,39
end
local origin=point
local previous=Stats.now.rides
selectRow() close()
check(Ride.on_shift(),"shift")
for i=1,400 do
    frame()
    if Offer.peek() and Offer.peek().started then break end
end
local o=Offer.peek()
if not o then print(table.concat(logs," | ",math.max(1,#logs-10))) end
check(o and o.info.purpose and o.info.rideId and o.info.pax==1 and o.info.displayPurpose and o.info.heading:find(o.info.displayPurpose,1,true),"offer")
pickup,dest=o.pickup,o.dest
check(pickup.slot and dest.slot and pickup.slot~=dest.slot,"context stops")
frame() buttons[1]=true frame() buttons[1]=false
check(Ride.doing()=="ride: pickup","accepted")
if ruralRecovery then
    local trip=Ride.trip()
    check(trip.ticket.meters>3000 and trip.ticket.meters<=5000 and trip.record.row.limit<=330,"rural offer caps")
    print("Rural journey metres",trip.ticket.meters,"pickup allowance",trip.record.row.limit)
end
for i=1,50 do
    point={x=origin.x+(pickup.x-origin.x)*i/50,y=origin.y+(pickup.y-origin.y)*i/50,z=pickup.z}
    frame()
end
point=pickup
for i=1,40 do
    frame()
    if Ride.doing()=="ride: ride" then break end
end
if not seated then print(table.concat(logs," | ",math.max(1,#logs-10))) end
check(spawned and seated and credits==0,"board")
for i=1,70 do
    point={x=pickup.x+(dest.x-pickup.x)*i/70,y=pickup.y+(dest.y-pickup.y)*i/70,z=dest.z}
    frame()
    if credits>0 then break end
end
frame()
check(credits==1 and money>0 and not seated and Stats.now.rides==previous+1,"settled")
unload()
check(credits==1 and not next(roads),"unload")
print("simulated trip",o.info.heading,credits,money)
