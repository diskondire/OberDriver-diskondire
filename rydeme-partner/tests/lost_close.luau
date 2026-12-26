-- Missing close event after Home returns to the phone grid.
open()
-- Replay the nine Select messages in the recorded Go Online burst.
for _,dt in {.25,.2,.1,.2,.2,.1,.1,.2,.2} do
    table.clear(lines)
    action=0xE4985CC2 pending=true frame(dt)
    check(lines["You're Online"] and not lines["You're Offline"],"repeat Select must not reverse sign-in")
end
frame(.5) selectRow()
check(lines["You're Offline"],"a later intentional Select can sign out")
frame(.5) selectRow() back()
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
-- Reproduce the phone offer after a submitted frame still reports the
-- original display. A failed paint and a lost phone cannot accept it.
local offer=Offer.peek()
local paintOK=false
phoneDraw.frame=function(_,paint)
    if paintOK then paint() end
    return false,paintOK
end
open() selectRow()
check(Offer.peek()==offer and not Ride.on_ride(),"failed frame cannot answer")
paintOK=true frame(.1)
phone=false selectRow()
check(Offer.peek()==offer and not Ride.on_ride(),"closed handset cannot answer")
phone=true frame(.1) selectRow() frame(.1)
check(Ride.on_ride() and not Offer.pending(),"Accept works on a freshly painted pending display")
check(credits==0,"accepting a request cannot settle it")
local active=assert(Ride.trip())
local sameHandset=false
phoneDraw.tripSurface=function(me) return me~=nil and sameHandset end
frame(.4) move(40) selectRow()
check(not lines["Confirm cancellation"] and Ride.trip()==active,"wrong target blocks ride actions")
sameHandset=true
paintOK=false frame(.1) selectRow()
check(not lines["Confirm cancellation"] and Ride.trip()==active,"failed paint blocks ride actions")
paintOK=true frame(.1) selectRow()
check(lines["Confirm cancellation"] and Ride.trip()==active,"submitted ride frame can open cancellation")
move(40) phone=false selectRow()
check(Ride.trip()==active,"closed phone blocks confirmation")
phone=true frame(.1) sameHandset=false selectRow()
check(Ride.trip()==active,"changed handset blocks confirmation")
sameHandset=true selectRow()
check(not Ride.trip() and credits==0,"explicit second choice cancels once without payout")
unload()
