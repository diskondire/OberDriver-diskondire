model,class,doors,bike,seats,warp="0x5CC62112F58B4E42",8,0,true,1,true
local old=vise.native.call
local mounts,placements=0,0
local blockedSeat=false
local speedNow=0
vise.native.handle_valid=function(h) return h=="rider" or h=="other" end
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" and b>=0 then
        if b==0 and seated then return "rider" end
        return if blockedSeat then "other" else string.rep("\0",16)
    elseif n=="TASK::TASK_ENTER_VEHICLE" then
        mounts+=1
        check(d==0 and a=="rider" and b==cab,"mount target")
        seated=scenario=="bike_mount"
        return
    elseif n=="ENTITY::GET_ENTITY_SPEED" then return speedNow
    elseif n=="PED::SET_PED_INTO_VEHICLE" then
        placements+=1
        check(c==0 and a=="rider" and b==cab and mounts==1 and not blockedSeat and speedNow==0,"placement target")
        seated=scenario=="bike_place"
        return
    end
    return old(n,s,a,b,c,d,...)
end
open() selectRow() close()
for i=1,500 do
    frame()
    if Offer.peek() and Offer.peek().started then break end
end
local o=Offer.peek()
if not o then print(table.concat(logs," | ",math.max(1,#logs-7))) end
check(o and o.info.pax==1 and o.info.heading:find("RydeBike"),"Moto offer")
pickup,dest=o.pickup,o.dest
frame() buttons[1]=true frame() buttons[1]=false
local origin=point
speedNow=5
for i=1,50 do
    point={x=origin.x+(pickup.x-origin.x)*i/50,y=origin.y+(pickup.y-origin.y)*i/50,z=pickup.z}
    frame()
end
speedNow=0
point=pickup
for i=1,50 do frame() if mounts>0 then break end end
if mounts~=1 then print(table.concat(logs," | ",math.max(1,#logs-10))) end
check(mounts==1 and placements==0,"normal mount first")
if scenario=="bike_block" then blockedSeat=true end
if scenario=="bike_place" then speedNow=1.5 end
for i=1,60 do frame() end
if scenario=="bike_place" then
    check(placements==0,"no placement while moving")
    speedNow=0
end
for i=1,80 do frame() end
if scenario=="bike_block" or scenario=="bike_fail" then
    check(not seated and credits==0 and placements==(if scenario=="bike_block" then 0 else 1),"no false boarding")
    for i=1,180 do frame() end
    check(credits==0 and placements<=1 and Ride.doing()~="ride: board","timeout")
else
    if not seated then print(table.concat(logs," | ",math.max(1,#logs-10))) end
    check(seated and Ride.doing()=="ride: ride" and placements==(if scenario=="bike_mount" then 0 else 1),"board")
    for i=1,70 do
        point={x=pickup.x+(dest.x-pickup.x)*i/70,y=pickup.y+(dest.y-pickup.y)*i/70,z=dest.z}
        frame()
        if credits>0 then break end
    end
    frame()
    check(credits==1 and money>0 and not seated,"payment and exit")
end
unload()
print(scenario,"mounts",mounts,"placements",placements,"payments",credits)
