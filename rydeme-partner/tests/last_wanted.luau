-- Heat arrives inside the background poll interval, at the final stop.
require("rydeme/core/config").groups.enabled=false
local C=require("rydeme/career/career")
local H=loaded.vise_helpers
local heat=0
H.get_wanted_level=function() return true,heat end
open() selectRow() close()
for i=1,400 do
    frame()
    if Offer.peek() and Offer.peek().started then break end
end
frame() buttons[1]=true frame() buttons[1]=false
x=100
for i=1,5 do frame() end
local j=Ride.trip()
check(j and j.phase=="ride","boarded")
for i=200,2000,100 do x=i frame() end
C.poll(true,true)
local reviews=Stats.now.reviews
heat=2 x=2100 frame(.001)
check(credits==0 and not Ride.busy() and C.safety()=="wanted","heat on final tick prevents settlement")
check(Stats.now.reviews==reviews and j.record.row.status=="Interrupted","no completion or penalty")
heat=0 frame(.6)
check(C.safety()=="cooldown" and #C.history()==1,"one wanted hold")
print("Last moment wanted checks",checks)
