-- Drive the Home shortcuts through the same UI events as the installed app.
local P=require("rydeme/career/profiles")
local C=require("rydeme/career/career")
local J=require("rydeme/notifications/journal")
local function chooser()
    tabs(-1)
    for i=1,6 do move(40) end
    selectRow()
    check(lines["Select Driver"],"Career driver chooser")
end
local function refresh(label)
    table.clear(lines)
    frame(.85)
    check(lines[label],"expected "..label)
end
open()
local main=Stats.now
local saved=main.money
chooser()
move(40) move("DPAD_DOWN") selectRow() selectRow()
refresh("Developer profile")
check(lines["Overview"] and lines["Scenario"] and lines["Driver"] and lines["Runtime"] and not lines["Open Developer Tools"],"unified Home tabs")
check(P.dev() and lines["Simulation only"] and lines["No real game money"] and lines["Gold"],"Developer only")
local storyWrites=writes
local heat,valid,mission=0,true,false
loaded.vise_helpers.get_wanted_level=function() return valid,heat end
vise.gameui.mission_flag=function() return mission end
local function denied(reason)
    refresh(reason)
    check(lines["Blocked"] and lines["Unable to start"],"disabled start")
    selectRow()
    close()
    check(not C.status() and not Ride.busy() and not Offer.pending() and not kv.rdyeme_safety_v1,"no work or incident")
    open()
end
heat=2 denied("Lose your wanted level")
heat,valid=0,false denied("Wanted status unavailable")
valid,mission=true,true denied("Mission in progress")
mission,cab=false,nil denied("Get in the driver seat")
cab,passengerSeat="cab",true denied("Get in the driver seat")
passengerSeat,blocked=false,true denied("Restricted vehicle")
blocked,dead=false,true denied("Vehicle destroyed")
dead,full=false,true denied("No accessible free seat")
full=false
refresh("Offline")
-- A change between paints must be rechecked on Select.
heat=1 selectRow()
check(not lines["Sign-in pending"] and not C.status(),"fresh gate before sign-in")
heat=0
P.choose(1,2) P.seed(Stats.now)
P.preset(3) P.choose(11,2) P.choose(12,2)
refresh("Silver")
check(lines["10"] and lines["Pool 3P / 3D"] and lines["Instant · Unrestricted"],"saved setup")
Stats.now.rides,Stats.now.money,Stats.now.stars=30,872,476
refresh("Gold")
check(P.value(1)=="Silver" and lines["30"] and lines["$872"] and lines["4.76"],"resolved record overrides saved tier")
move(40) move(40) move(40)
check(lines["Detailed · Runtime"],"diagnostics preference")
selectRow() selectRow() move(40) selectRow() back()
check(lines["Off · Runtime"] and P.value(11)=="Off","return to refreshed diagnostics")
for i=1,3 do move(38) end
selectRow()
refresh("Sign-in pending")
check(lines["Locked"] and not Ride.busy(),"close required")
move(40) selectRow()
refresh("Online / edits locked")
move(40) selectRow()
refresh("Test setup")
check(not lines["Select a value for the Developer profile."],"locked tools")
back()
check(lines["Quick test presets"] and lines["Scenario"],"review returns to Scenario")
back()
check(lines["Locked"] and lines["Stop testing"],"locked Scenario returns to Overview")
move(38) selectRow()
refresh("Stop testing?")
selectRow()
refresh("Sign-in pending")
selectRow() move("DPAD_UP") selectRow()
refresh("Offline")
close()
check(not Ride.busy() and not Offer.pending(),"stop before phone closes")
open()
for i=1,4 do move(40) end
selectRow() move(40) selectRow()
refresh("Service navigation active")
move(40) selectRow()
refresh("Service stop / edits locked")
back() move(38) selectRow()
check(not services.active and not Ride.busy(),"end navigation only")
check(credits==0 and not natives["VISE::_ADD_CASH"] and writes==storyWrites and main.money==saved and J.count==0,"no real payment, receipt or story change")
-- Exercise every directed pair via the actual Career cards and Continue events.
-- The very first paint after Select must already be the destination dashboard.
local simulated=Stats.now
local seen={}
for _,target in {2,1,3,1,2,3} do
    local old=P.id
    local pair=P.names[old].." to "..P.names[target]
    chooser()
    for i=1,math.abs(target-old) do
        move(if target>old then "DPAD_DOWN" else 38)
    end
    selectRow()
    check(P.id==old and lines["Continue as "..P.names[target]],pair.." awaits confirmation")
    table.clear(lines)
    selectRow()
    check(P.id==target and not lines["Select Driver"] and not lines["Continue"] and not lines["Developer tools"],pair.." leaves chooser")
    check(lines["Home"] and lines["Ride Types"] and lines["Activity"] and lines["Career"],pair.." main tabs")
    if target==3 then
        check(lines["Developer profile"] and lines["Start testing"] and not lines["Go online"],pair.." testing dashboard")
        check(Stats.now==simulated and Stats.now.money==872 and P.value(11)=="Off",pair.." retains simulated state")
        -- Leave a Runtime choice sheet and restore its shortcut before switching away.
        move(40) move(40) move(40) selectRow() selectRow()
        check(lines["Select a value for the Developer profile."],pair.." diagnostics focus")
        back() back()
    else
        check(lines[P.name()] and lines["Go online"] and not lines["TEST MODE"] and not lines["Developer profile"],pair.." normal Home")
        check(if target==1 then Stats.now==main else Stats.now.money==0,pair.." normal record")
    end
    print("Immediate Home",pair)
    seen[old*10+target]=true
end
for _,id in {12,13,21,23,31,32} do check(seen[id],"directed profile switch "..id) end
check(main.money==saved and credits==0,"normal totals and payment isolation")
print("Developer Home checks",checks)
