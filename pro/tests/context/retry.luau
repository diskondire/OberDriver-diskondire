-- A normal shift must survive a completely unrouteable cycle.
fault="gap"
open() selectRow() close()
local retryAt,wait
for i=1,650 do
    frame()
    for _,msg in logs do
        local delay=string.match(msg,"Context waiting (%d+)s")
        if delay then retryAt,wait=U.clock,tonumber(delay) break end
    end
    if retryAt then break end
    table.clear(logs)
end
check(retryAt and wait>=10 and wait<=20 and Ride.on_shift(),"retry scheduled")
check(not Offer.peek() and not next(roads) and credits==0,"no invalid offer, handle leak or credit")
local before=issued
fault=nil
while U.clock-retryAt<wait-0.12 do frame() end
check(issued==before and Ride.on_shift(),"no polling during backoff")
for i=1,240 do
    frame()
    if Offer.peek() and Offer.peek().started then break end
end
check(Offer.peek() and Ride.on_shift() and credits==0,"recovered with no sign-in")
Ride.stop_shift(nil)
check(not Ride.on_shift() and not next(roads),"sign out")
fault="timeout"
frame()
Ride.start_shift()
check(Ride.on_shift(),"second shift")
for i=1,500 do frame() if next(roads) then break end end
check(next(roads),"unresolved road probe")
Ride.stop_shift(nil)
check(not next(roads) and not Ride.on_shift(),"sign out cancels pending probes")
unload()
check(credits==0,"no settlement on failed search")
print("Retry recovered after",wait,"s")
