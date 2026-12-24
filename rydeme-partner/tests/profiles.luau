local P=require("rydeme/career/profiles")
local J=require("rydeme/notifications/journal")
local C=require("rydeme/career/career")
local Pref=require("rydeme/storage/preferences")
local function profiles()
    open() tabs(-1)
    for i=1,6 do move(40) end
    selectRow()
    check(lines["Select Driver"] and lines["Continue"] and (lines["Manage active profile"] or lines["Developer tools"]),"shared driver cards in Career")
end
frame()
Stats.add(500,123,0,5)
local main=Stats.now
local count=writes
profiles()
move(40) selectRow()
check(P.id==1 and lines["Continue as Jason"],"focus alone does not switch")
back()
check(P.id==1,"Back keeps the active driver")
selectRow() selectRow()
check(P.id==2 and Stats.now.rides==0,"new secondary")
Stats.add(1500,41,0,4)
Pref.toggle(1,true)
check(writes==count and not Pref.values.group and P.exists(),"separate persistence")
move(40) selectRow() selectRow()
check(P.dev() and lines["TEST MODE"] and lines["DEVELOPER TOOLS"],"developer controls")
check(P.value(5)=="Short","Developer starts with short rides")
P.cycle(5)
check(P.value(5)=="Long","Developer can override distance")
local restored=loaders["rydeme/career/profiles"]()
check(restored.id==1 and restored.value(5)==nil,"saved tools inactive on startup")
restored.select(3)
check(restored.value(5)=="Long","Developer preference survives reload")
P.defaults()
restored=loaders["rydeme/career/profiles"]()
restored.select(3)
check(restored.value(5)=="Short","reset persisted")
check(P.value(5)=="Short","reset restores short rides")
check(C.gold(Stats.now) and Stats.rating():find("5.00") and Pref.values.group,"default Gold")
selectRow()
check(C.platinum(Stats.now),"cycle membership")
move(40) selectRow()
check(Stats.now.stars==100 and Stats.now.reviews==100,"cycle rating")
for i=1,8 do selectRow() end
move(40) selectRow()
check(P.value(3)=="Solo","force solo")
move(40) move(40) move(40) selectRow()
check(demand.current().rate==1,"normal demand")
check(#P.tools==12 and P.tools[7][1]=="Airport test" and P.value(7)=="Off" and P.value(12)=="Strict","developer tools available")
back() back() back()
selectRow() close()
check(Ride.on_shift(),"dev online")
check(P.dev(),"developer active")
x=-90
for i=1,150 do frame() if Offer.peek() and Offer.peek().started then break end end
check(Offer.peek() and Offer.peek().info.kind=="Solo","dev request")
local first=Offer.peek()
check(Offer.peek().info.note:find("No payout"),"test warning on booking")
frame() buttons[1]=true frame() buttons[1]=false
check(Ride.trip() and Ride.trip().ticket.meters<=2000,"Developer short Solo passenger route capped at 2 km")
x=100
for i=1,15 do frame() if Ride.doing()=="ride: ride" then break end end
check(seated,"dev seated")
for i=200,2100,100 do x=i frame() end
frame()
check(credits==0 and not natives["VISE::_ADD_CASH"] and writes==count,"no native payment or story writes")
check(Stats.now.money>0 and J.count==1 and J.read(1).total==Stats.now.money,"simulated receipt")
check(J.messages[1].title=="Ride complete" and J.messages[1].body=="Test fare $"..Stats.now.money.." / No payout","simulated payment wording")
check(not kv.pro_trip_1 and not kv.pro_history_count,"no receipt leak")
local function replacement(previous,reason)
    for i=1,650 do
        frame()
        check(P.dev() and Ride.on_shift(),reason.." keeps Developer online")
        local nextOffer=Offer.peek()
        if nextOffer and nextOffer~=previous and nextOffer.started then
            check(not Ride.trip() and nextOffer.info.kind=="Solo" and nextOffer.info.test,reason.." requires a fresh response")
            return nextOffer
        end
    end
    check(false,"missing offer after "..reason)
end
x=-90
local second=replacement(first,"completion")
frame() buttons[2]=true frame() buttons[2]=false
check(not Offer.peek(),"decline clears current offer")
local third=replacement(second,"decline")
local fourth=replacement(third,"expiry")
frame() buttons[1]=true frame() buttons[1]=false
check(Ride.trip() and Ride.driverCancel(Ride.trip()),"cancel test job")
local fifth=replacement(fourth,"cancellation")
Offer.respond(fifth,"decline") frame()
check(not Offer.peek(),"phone decline clears current offer")
table.clear(lines)
open() check(lines["Go offline"],"manual sign out between requests") selectRow() close()
for i=1,350 do frame() end
check(not Ride.busy() and not Offer.peek(),"manual sign out stops dispatch")
check(credits==0 and not natives["VISE::_ADD_CASH"] and writes==count and not kv.pro_history_count,"repeat offers stay isolated")
-- Changing Shared is permitted in test mode even below Gold.
P.defaults()
P.cycle(1) P.cycle(1) P.cycle(1) P.seed(Stats.now)
check(not C.gold(Stats.now),"Bronze seed")
open() tabs(-1) selectRow() selectRow() move(40) selectRow()
check(not Pref.values.shared and not require("rydeme/dispatch/group").sharedAllowed(Stats.now),"test override honoured below Gold")
selectRow() close()
P.cycle(3) P.cycle(3) P.cycle(3)
local choice=Tiers.choose({enabled={{name="Premium",rate=2},{name="Economy",rate=1}}})
check(choice.name=="Economy","forced shared selects compatible enabled service")
local helpers=loaded.vise_helpers
local originalWanted=helpers.get_wanted_level
helpers.get_wanted_level=function() return true,3 end
check(not C.poll(true) and not C.status(),"Developer dispatch ignores wanted stars")
helpers.get_wanted_level=function() return true,0 end
check(not C.poll(true) and not C.status(),"Developer has no wanted cooldown")
helpers.get_wanted_level=originalWanted
C.suspend("Vehicle destroyed")
C.suspend("Rollover")
check(C.safety()=="clear" and not C.status() and #C.history()==0,"Developer incidents do not suspend")
profiles() move(38) selectRow() selectRow()
local persisted=loaders["rydeme/career/profiles"]()
check(persisted.id==1 and persisted.exists() and persisted.secondary():find('"money":41',1,true),"reload restores Main and retains second totals")
check(P.id==2 and Stats.now.money==41 and not C.status() and not Pref.values.group and J.count==0,"restore secondary")
C.suspend("Rollover")
move(38) selectRow() selectRow()
check(P.id==1 and Stats.now==main and Stats.now.money==123 and C.status() and Pref.values.group,"restore main and shared hold")
move(40) selectRow() selectRow() move(40) move(40) move(40) selectRow()
selectRow()
check(P.name()=="Jason" and lines["Help Centre"],"fixed profile and help")
back()
move(40) selectRow() selectRow()
check(Stats.now.money==41,"cancel reset safe")
move(40) selectRow() move(40) selectRow()
check(Stats.now.rides==0 and Pref.values.group and C.status(),"confirmed secondary reset")
move(40) move(40) move(40) selectRow() move(40) move(40) selectRow() move(40) selectRow()
check(P.id==1 and not P.exists() and main.money==123 and writes==count,"delete only second")
local oldrev=P.revision(1)
failedWrites=true
check(not Stats.activate(1,"reset") and P.revision(1)==oldrev and Stats.now==main,"Main reset refuses failed save")
failedWrites=false
check(Stats.activate(1,"reset") and Stats.now.money==0 and C.status(),"reset keeps normal hold")
print("Profile checks",checks)
