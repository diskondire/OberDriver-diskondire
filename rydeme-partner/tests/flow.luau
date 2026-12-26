require("rydeme/core/config").groups.enabled=false
open()
move(40) selectRow()
check(lines["Fuel & repair"] and lines["Requests   /   Smart"],"service menu")
move(40) move(40) selectRow()
check(services.mode==2,"pause mode")
selectRow() selectRow()
check(services.mode==1,"cycle all modes")
move(38) selectRow()
check(services.active and services.active.point.kind=="Repair","repair gps")
move(40) selectRow() move(38) selectRow()
check(not services.active,"cancel gps")
table.clear(lines)
tabs(1) selectRow()
check(lines["Ride Types"] and not lines["Fuel & repair"],"Ride Types has no GPS shortcut")
back()
check(lines["Fuel & repair"],"vehicle back home")
tabs(-1) selectRow()
check(lines["Your benefits"] and lines["Compare memberships"],"career preview")
back() check(lines["Perks & Rewards"] and lines["YOUR MEMBERSHIP"] and lines["Career earnings"] and not lines["Fuel & repair"],"back from career preview")
back() check(lines["Go online"],"back home")
back() check(not lines["Go online"],"back exits at home")
close() open()
check(lines["Go online"] and lines["New driver"],"Home")
tabs(1) check(lines["RydeGo"] and lines["RydeLite"],"services")
move(40) move(40) selectRow()
check(#Tiers.check(cab).enabled==0,"disable")
selectRow() check(#Tiers.check(cab).enabled==1,"enable")
check(#require("rydeme/notifications/journal").queue==0,"quiet service changes")
tabs(1) check(lines["Rides"] and lines["Earnings"] and lines["Insights"],"activity")
move(39) selectRow() check(lines["No trips yet"],"empty")
selectRow() tabs(-2)
selectRow() close()
check(Ride.on_shift(),"online")
local function waitPrompt()
    for i=1,400 do
        frame()
        if Offer.peek() and Offer.peek().started then
            check(natives["HUD::_UI_PROMPT_REGISTER_BEGIN"],"HUD prompts registered")
            return
        end
    end
    print(table.concat(logs," | ",#logs-10)) error("No request "..Ride.doing())
end
waitPrompt()
check(lines["RydeGo"] and lines["1 rider"] and lines["Est."] and lines["Solo / 1 drop"] and lines["$52"] and lines["30s"],"HUD quote")
check(lines["Pick-Up (100, 0)"] and lines["Destination (2100, 0)"]
    and lines["0.1 mi"] and lines["1.2 mi"],"locations and distances")
for i=1,301 do frame() end
check(not Ride.on_ride() and credits==0,"timeout skipped")
waitPrompt()
open() move(40) selectRow() close()
check(not Ride.on_ride(),"declined")
waitPrompt()
open() full=true selectRow() full=false close()
check(not Ride.on_ride(),"seat lost")
local function accept()
    x=-90
    waitPrompt()
    frame() buttons[1]=true frame() buttons[1]=false
    check(Ride.doing()=="ride: pickup","accepted "..Ride.doing())
end
local function board()
    x=100
    for _,phase in {"find","wait","board","choose_dest","ride"} do
        frame()
        if Ride.doing()~="ride: "..phase then print(table.concat(logs," | ",#logs-7)) end check(Ride.doing()=="ride: "..phase,"wanted "..phase.." got "..Ride.doing())
    end
end
accept()
local helper=loaded.vise_helpers
local playerRead=helper.player_ped
local playerReads=0
helper.player_ped=function() playerReads+=1 return playerRead() end
board()
local pickupReads=playerReads
playerReads=0
check(spawned and seated and credits==0,"spawn and board")
for i=200,2100,100 do x=i frame() end
helper.player_ped=playerRead
print("3E control player helpers pickup/driving",pickupReads,playerReads)
-- Final settlement revalidates the active cab and samples wanted status again.
check(pickupReads<=18 and playerReads<=64,"bounded player reads including two final settlement checks")
local paid=require("rydeme/notifications/journal").messages[1]
check(paid.title=="Ride complete" and paid.body=="+$"..money.." / Payment confirmed","actual payment wording")
check(Ride.doing()=="ride: leave" and credits==1 and money==52+require("rydeme/notifications/journal").read(1).tip and not seated,"paid and exit")
frame()
check(not Ride.on_ride() and Stats.now.best==1 and Stats.now.rides==1,"complete")
open() tabs(2) move(39) selectRow()
check(lines["Paid on this page"],"table")
selectRow() check(lines["Fare breakdown"],"detail")
back() check(lines["Paid on this page"],"return to list")
back() check(lines["Earnings"] and lines["Ride summary"],"return to activity")
move(39) move(40) selectRow()
check(lines["Driving insights"] and lines["Last 1 ride   /   1 completed"],"insights")
back() back()
move(38) move(38)
selectRow()
check(not logs[#logs]:find("notice Rapid"),"quiet settings")
close()
for i=2000,0,-100 do x=i frame() end spawned=false x=0
accept() board()
dead=true frame()
check(not Ride.busy() and credits==1 and Stats.now.reviews==2,"wreck after boarding")
dead=false x=0 spawned=false
local career=require("rydeme/career/career")
check(career.status():find("03:00") and career.reason()=="Vehicle destroyed","wreck hold")
open() selectRow() frame()
check(lines["Safety history"] and lines["Vehicle destroyed"] and lines["Suspension active"],"safety status via Home")
move(40)
check(lines["Recent suspensions"] and lines["3:00"] and lines["Back to Home"],"formatted incident history")
back()
check(lines["Fuel & repair"],"return to Home after suspension")
close()
for i=1,181 do frame(1) end
check(not career.status() and not Ride.on_shift(),"wreck timer ends offline")
open() selectRow() close() accept()
cab="other" frame()
check(not Ride.busy() and credits==1,"vehicle change")
cab="cab" open() selectRow() close() accept()
gen+=1 frame()
check(not Ride.busy() and credits==1,"load abort")
open() selectRow() close() accept()
unload("reload")
check(not Ride.busy() and credits==1,"unload cancelled")
loaders.rdyeme_partner() frame()
check(not Ride.busy() and credits==1,"restarted offline")
spawned=false hour=18 rain=0.3 demand.reset()
local stop={x=-180,y=0,z=0,kind="Fuel",name="Mock fuel"}
local routed=nil
loaded["rydeme/locations/marks"].target=function(_,p) routed=p end
loaded["rydeme/locations/marks"].clear=function() routed=nil end
services.start(cab,stop)
services.mode=2
open() selectRow() close()
for i=1,300 do frame() end
check(not Offer.pending() and routed==stop,"pause keeps GPS")
services.mode=1
x=-90
waitPrompt()
local info=Offer.peek().info
check(info.surge==1.75 and info.bonus==39 and info.extra==77,"peak detour quote")
check(lines["Surge 1.75x  +$39"] and lines["Stop +77s"],"quoted on HUD")
hour=11 rain=0 demand.reset()
frame() buttons[1]=true frame() buttons[1]=false
check(Ride.trip().ticket.surge==1.75 and Ride.trip().record.row.extra==77 and routed==stop,"keep detour")
open() move(40) selectRow() back()
check(lines["Skip stop and go to pickup"] and Ride.on_ride(),"back aborts cancellation")
close()
x=-180
for i=1,8 do frame() end
check(not services.active and routed==pickup,"GPS resumes")
x=-90 frame()
board()
health=.88
for i=200,2100,100 do x=i frame() end
local gain=Ride.trip().record.row
check(gain.gross==91 and gain.bonus==39 and gain.damage==14 and gain.stars<=3 and credits==2,"discount locked surged fare")
frame()
health=1
open() selectRow() close()
check(not Ride.busy(),"offline after surge")
-- Exercise the full opt-in path. Repair must hold the route until health improves.
local pref=require("rydeme/storage/preferences")
open() tabs(-1)
check(not lines["RydePool bookings"],"outside settings")
-- Navigate two additional rows between ticks to keep the passenger replay timing.
keys[40]=true
for _=1,2 do require("rydeme/ui/screen").tick() end
table.clear(keys)
move(40) selectRow() move(40)
check(lines["RydePool bookings"] and lines["Gold"] and lines["Basic controls"],"shared control locked")
selectRow() check(pref.values.shared and lines["Unlocks at Gold"],"cannot skip before Gold")
-- Close the new dialog between ticks to keep the existing trip replay timing.
require("rydeme/ui/screen").back()
back() frame(.25) back() move(38) move(38) selectRow() move(40)
check(lines["Corporate humour"] and pref.values.humour,"tone setting defaults on")
local pendingBefore=#require("rydeme/notifications/journal").queue
selectRow()
check(not pref.values.humour and #require("rydeme/notifications/journal").queue<=pendingBefore,"quiet tone preference")
move(38) move(38) move(38) selectRow()
check(lines["Journey performance"] and pref.values.journey,"enable challenge")
back() close()
x=0 spawned=false health=.90
local shop={x=-180,y=0,z=0,kind="Repair",name="Mock shop"}
services.mode=1
services.start(cab,shop)
open() selectRow() close()
accept()
x=-180
for i=1,13 do frame() end
check(services.active and services.active.waiting and routed==shop and not spawned,"repair still required")
health=1
for i=1,6 do frame() end
check(not services.active and routed==pickup,"repair switches to pickup")
x=-90 frame()
board()
check(Ride.trip().record.journey and Ride.trip().record.journey.base==160,"journey starts at drop route")
pref.toggle(9)
local before=money
for i=200,2100,100 do x=i frame() end
local receipt=Ride.trip().record.row
check(receipt.reward==5 and receipt.total==57+receipt.tip and money==before+receipt.total and credits==3,"challenge paid once after changing setting")
frame()
open() tabs(2) selectRow()
check(lines["Journey bonus"] and lines["+$5"],"receipt reflects bonus")
back() back() selectRow() close()
check(not Ride.busy(),"offline after challenge")
-- Run the skip action through the phone and check that two real impacts
-- consume the payment token before the drop-off callback.
x=0 spawned=false health=.92
services.start(cab,shop)
open() selectRow() close()
accept()
open() selectRow() close()
check(not services.active and routed==pickup,"manual skip")
health=1
if Ride.trip().phase=="pickup" then board()
else
    x=100
    for i=1,8 do if Ride.trip().phase=="ride" then break end frame() end
end
check(Ride.trip().phase=="ride","board after skip")
local interrupted=Ride.trip()
health=.97
for i=1,16 do frame() end
health=.94
for i=1,4 do frame() end
check(interrupted.record.row.status=="Damage cancellation" and interrupted.record.row.stars==1,"two hits recorded")
check(not Ride.on_ride() and credits==3 and not Pay.finish(interrupted.ticket,cab,0,interrupted.record),"exit with no credit")
open() selectRow() close()
local probes=natives["VEHICLE::GET_VEHICLE_CLASS"]
local began=os.clock()
for i=1,10000 do frame(1/60) end
check(probes==natives["VEHICLE::GET_VEHICLE_CLASS"],"offline native regression")
print(string.format("Lifecycle checks %d passed | 10000 idle ticks %.2f ms",checks,(os.clock()-began)*1000))

health=1 x=0 spawned=false seated=false
local heat=0
loaded.vise_helpers.get_wanted_level=function() return true,heat end
open() selectRow() close()
accept() board()
local during=Ride.trip()
heat=1 frame(.6)
check(not Ride.busy() and not Offer.pending() and credits==3,"wanted stops shift")
check(during.record.row.status=="Interrupted" and not Pay.finish(during.ticket,cab,0,during.record),"interrupted ticket invalidated")
open() selectRow() close()
check(not Ride.on_shift(),"no wanted dispatch")
heat=0 frame(.6)
paused=true frame(30) paused=false
check(require("rydeme/career/career").status():find("01:00")~=nil,"paused cooldown")
for i=1,61 do frame(1) end
check(not Ride.busy() and not require("rydeme/career/career").status(),"cooldown does not auto start")

x=0 spawned=false seated=false
open() selectRow() close() accept() board()
local live=Ride.trip()
local reviews=Stats.now.reviews
local airborne=true
local roll=175
vise.native.call=function(n,s,...)
    if n=="ENTITY::IS_ENTITY_IN_AIR" then return airborne end
    if n=="ENTITY::GET_ENTITY_ROTATION" then return 0,roll,0 end
    return native(n,s,...)
end
for i=1,10 do frame(.2) end
check(Ride.on_ride(),"airborne stunt")
airborne=false
for i=1,3 do frame(.2) end
roll=55
for i=1,8 do frame(.2) end
check(Ride.on_ride(),"brief inversion or steep corner")
roll=180 health=.60
for i=1,6 do frame(.2) end
check(not Ride.busy() and live.record.row.reason=="Rollover" and live.record.row.stars==1,"rollover")
check(Stats.now.reviews==reviews+1 and not Pay.finish(live.ticket,cab,0,live.record) and credits==3,"one review, zero payout")
check(career.status():find("04:00")~=nil,"repeat within thirty minutes")
career.flush()
local restored=loaders["rydeme/career/career"]()
check(restored.status()==career.status() and #restored.history()>=2,"reload safety")
for i=1,241 do frame(1) end
roll=0 health=1 x=0 spawned=false seated=false
open() selectRow() close()
roll=180
for i=1,8 do frame(.2) end
check(Ride.on_shift() and not career.status() and Stats.now.reviews==reviews+1,"empty cab warning only")
print("Safety and lifecycle checks",checks)
