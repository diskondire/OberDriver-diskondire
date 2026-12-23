local old=vise.native.call
local count,velocity=0,5
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="ENTITY::GET_ENTITY_SPEED" then return velocity end
    if n=="TASK::TASK_ENTER_VEHICLE" then count+=1 return end
    return old(n,s,a,b,c,d,...)
end
open() selectRow() close()
for i=1,500 do frame() if Offer.peek() and Offer.peek().started then break end end
local o=assert(Offer.peek())
pickup,dest=o.pickup,o.dest
frame() buttons[1]=true frame() buttons[1]=false
local origin=point
for i=1,50 do
    point={x=origin.x+(pickup.x-origin.x)*i/50,y=origin.y+(pickup.y-origin.y)*i/50,z=pickup.z}
    frame()
end
check(count==0,"no entry at road speed")
velocity=0.6
for i=1,40 do frame() if count>0 then break end end
check(count==1,"entry while creeping")
for i=1,70 do
    point={x=pickup.x,y=pickup.y+i*0.06,z=pickup.z}
    frame()
end
check(count==1 and Ride.trip().phase=="board","retain entry through 4.2m")
point={x=pickup.x,y=pickup.y+7,z=pickup.z}
velocity=1.4 frame()
check(Ride.trip().phase=="wait" and not Ride.trip().walking,"no walk back")
velocity=0 frame()
check(count==2,"recheck and board after rolling")
seated=true frame() frame()
check(Ride.doing()=="ride: ride" and credits==0,"single trip after retry")
unload()
