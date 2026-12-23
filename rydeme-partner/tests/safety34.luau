-- Verify first-use selection, pump interaction, real settlement and timeouts.
local P=require("rydeme/career/profiles")
local Pref=require("rydeme/storage/preferences")
local J=require("rydeme/notifications/journal")
local C=require("rydeme/driving/condition")
local pump=false
loaded["rydeme/economy/pump"].at=function() return pump end
local previous=vise.native.call
vise.native.call=function(name,...)
    if name=="ENTITY::GET_ENTITY_SPEED" then return 0 end
    return previous(name,...)
end
check(Pref.feeling(75)=="Uneasy" and Pref.feeling(85)=="Satisfied","comfort thresholds")
phone=true event(0xE15DE0A1) frame(2.6)
check(lines["Select Driver"] and not lines["Go online"],"choose before Home")
move(40) selectRow() selectRow() frame(.3)
check(P.id==2 and lines["Go online"] and lines["Jason"] and lines["You're Offline"],"secondary opens on Home")
pump=true
move(40) selectRow()
check(lines["At fuel station"],"pump hides repair")
move(40) selectRow()
check(services.mode==2 and not services.active,"skip hidden repair")
services.mode=1
back() move(38)
pump=false
require("rydeme/core/config").groups.enabled=false
selectRow() close()
x=-90
for i=1,400 do frame() if Offer.peek() and Offer.peek().started then break end end
frame() buttons[1]=true frame() buttons[1]=false
x=100
for i=1,10 do frame() if Ride.doing()=="ride: ride" then break end end
check(seated,"fuel fixture boarding")
local job=Ride.trip()
pump=true
for i=1,35 do frame() end
check(not job.record.fuelStarted,"no drive-by penalty")
for i=1,610 do frame() end
check(Ride.on_ride() and job.record.fuelLeft and not job.record.fuelFee,"economy survives ordinary idle deadline")
for i=1,275 do frame() end
check(job.record.fuelFee==10 and job.record.comfort==90,"overdue once")
pump=false
for i=200,2100,100 do x=i frame() end
frame()
check(credits==1 and job.record.row.fuel==2 and job.record.row.gross==21,"receipt and payment")
check(not Pay.finish(job.ticket,cab,0,job.record),"no second payment")
for name,fee in {Economy=10,["Economy XL"]=10,Comfort=15,Premium=20,["Premium XL"]=20,Executive=25,Saver=5} do
    local s={row={service=name},damage=0}
    health=1 C.start(s,cab)
    health=.985 C.tick(s,cab,true)
    U.clock+=.3 health=.97 C.tick(s,cab,true)
    check(s.majors==1 and s.damage==fee and not s.pull,"split hit "..name)
    U.clock+=2 health=.94 C.tick(s,cab,true)
    if name=="Saver" then
        check(not s.pull,"Saver tolerates two")
        U.clock+=2 health=.91 C.tick(s,cab,true)
    end
    check(s.pull,"strike cancellation "..name)
end
local stop={row={service="Executive"},damage=0}
health=1 C.start(stop,cab)
pump=true
C.fuel(stop,cab,true)
U.clock+=32 C.fuel(stop,cab,true)
check(stop.fuelLeft==28 and stop.fuelFee==10,"executive overtime")
U.clock+=28 C.fuel(stop,cab,true)
check(stop.pull and stop.fuelExpired,"fuel timeout")
print("Safety 0.3.4 checks",checks)
