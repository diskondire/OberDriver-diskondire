-- Missing close event after Home returns to the phone grid.
open() selectRow() back()
for i=1,12 do frame() end
check(not Ride.on_shift(),"wait while phone is open")
phone=false
for i=1,3 do frame() end
phone=true frame()
check(not Ride.on_shift(),"ignore transient phone state")
phone=false
for i=1,18 do frame() end
check(Ride.on_shift(),"confirmed phone close must start online shift even without ACTION_CLOSE")
for i=1,600 do frame() if Offer.peek() and Offer.peek().up then break end end
check(Offer.peek() and Offer.peek().up,"HUD without reopening")
-- Leaving while an offer is pending must clear it. Return to the same car.
local old=Offer.peek()
cab=nil
for i=1,5 do frame() end
check(not Offer.pending() and not Ride.on_ride(),"no stale offer after exit")
cab="cab"
for i=1,650 do frame() if Offer.peek() and Offer.peek().up then break end end
check(Offer.peek() and Offer.peek()~=old and Offer.peek().up,"dispatch after eligible re-entry")
unload()
