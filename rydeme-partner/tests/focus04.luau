-- Drive the real app event reader and check a fresh phone frame after every input.
local P=require("rydeme/career/profiles")
local function pagesActive()
    local left,right=0,0
    for handle,id in ids do
        if id==3 then
            check(words[promptLabels[handle]]=="Previous page","native left label")
            left+=1
        elseif id==4 then
            check(words[promptLabels[handle]]=="Next page","native right label")
            right+=1
        end
    end
    check(left==right and left<=1,"no partial or duplicate page prompts")
    return left==1
end
local styles={}
local thumb=nil
phoneDraw.round_rect=function(x,y,w,h)
    if x==669 and w==12 and h<761 then thumb={y=y,h=h} end
    assert(y<1118 or h<=5,"footer is never a focused control")
end
local menu=phoneDraw.menu
phoneDraw.menu=function(style,x,y,...)
    styles[y]=style
    return menu(style,x,y,...)
end
local function press(input,visible)
    table.clear(lines)
    table.clear(styles)
    thumb=nil
    if input=="select" then selectRow()
    elseif input=="back" then back()
    else move(input) end
    check(not lines["Left / Right   Change section"] and not lines["Down   Booking performance and achievements"]
        and not lines["Down for driver benefits"],"no navigation captions")
    check(lines[visible],tostring(input).." expected "..visible)
end

phone=true event(0xE15DE0A1) frame(2.6)
check(not pagesActive(),"chooser hides native page prompts")
press("DPAD_DOWN","Select Driver")
press(40,"Select Driver")
check(styles[674]=="selected" and styles[925]=="panel","Developer alone highlighted")
press("select","Continue as Developer")
check(styles[674]=="panel" and styles[925]=="primary" and P.id==1,"only Continue highlighted, Main still active")
press("back","Select Driver")
check(styles[674]=="selected" and styles[925]=="panel","Back restores driver focus")
press(40,"Continue as Developer")
press("select","TEST MODE")
check(P.dev() and lines["Developer profile"] and lines["Offline"],"confirmed Developer Home")
check(pagesActive(),"main page advertises both bindings")
paused=true frame()
check(not pagesActive(),"pause removes page prompts")
paused=false
local hostCall=vise.native.call
local attempts=0
vise.native.call=function(name,...)
    if name=="HUD::_UI_PROMPT_REGISTER_BEGIN" then
        attempts+=1
        if attempts==2 then return 0 end
    end
    return hostCall(name,...)
end
frame()
check(attempts==2 and not pagesActive(),"partial registration cleaned up")
frame(.5)
check(attempts==2,"prompt retry is throttled")
vise.native.call=hostCall
frame(2)
check(pagesActive(),"native prompts recover after temporary failure")

for _,arrows in {{37,38,39,40},{"DPAD_LEFT","DPAD_UP","DPAD_RIGHT","DPAD_DOWN"}} do
    local left,up,right,down=table.unpack(arrows)
    press(left,"Execution")
    press(left,"Driver overrides")
    press(left,"Booking setup")
    press(left,"Start testing")
    press(up,"Overview")
    press(up,"Review")
    press("select","Test setup")
    check(not pagesActive(),"Review owns focus")
    press("RB","Test setup")
    press("back","Review")
    press(up,"Driver updates")
    press(right,"Settings")
    press(right,"Settings")
    press(left,"Driver updates")
    press("select","Back")
    check(lines["Driver updates"] and not lines["Developer profile"],"updates open")
    press("back","Developer profile")
    press(up,"Driver updates")
    press(up,"Settings")
    press(up,"Settings")
    press(left,"Driver updates")
    press(right,"Settings")
    press("select","General")
    press("back","Developer profile")
    check(styles[288]=="crown","Home retains the driver badge")
    press(down,"Overview")
    press(down,"Start testing")
    press(down,"Edit scenario")
    press("select","Quick test presets")
    check(pagesActive(),"Scenario keeps the global footer")
    press(down,"Quick test presets")
    press("select","Only scenario filters change.")
    press("RB","Only scenario filters change.")
    check(not pagesActive(),"selection sheet captures navigation")
    press("back","Quick test presets")
    press("back","Developer profile")
    check(styles[668]=="rowOn","Back restores scenario summary focus")
    press(down,"Session activity")
    press("select","Your rides, earnings and progress.")
    press("back","Session activity")
    check(styles[819]=="rowOn","Back restores Activity focus")
    press(down,"Diagnostics")
    press("select","Execution")
    press("select","Select a value for the Developer profile.")
    press("back","Execution")
    press("back","Diagnostics")
    check(styles[877]=="rowOn","Back restores Diagnostics focus")
    press(down,"Fuel & repair")
    press("select","Requests   /   Smart")
    press(left,"Requests   /   Smart")
    press("back","Fuel & repair")
    check(styles[935]=="rowOn","Back restores Fuel focus")
    press(down,"RydeVans Test")
    press(down,"RydeVans Test")
    check(styles[993]=="rowOn" and pagesActive() and not thumb,"Session holds at last shortcut")
    local registrations=natives["HUD::_UI_PROMPT_REGISTER_BEGIN"]
    press("RB","RydeBike")
    check(pagesActive() and registrations==natives["HUD::_UI_PROMPT_REGISTER_BEGIN"],"retain native handles between tabs")
    check(thumb and thumb.y==289,"first ride type at start of track")
    press(left,"RydeBike")
    press(right,"RydeBike")
    for i=1,7 do move(down) end
    press(right,"RydeBlack")
    check(thumb and thumb.y+thumb.h==1050,"ride type at end of track")
    press("RB","Rides")
    press("RB","Perks & Rewards")
    check(thumb and thumb.y==289,"Career overview at top")
    press("LB","Rides")
    press(down,"Your rides, earnings and progress.")
    press(right,"Ride summary")
    press(down,"Ride summary")
    check(lines["Your rides, earnings and progress."] and not thumb,"Down keeps Activity content focused")
    press(down,"Ride summary")
    press(right,"Ride performance")
    press(down,"Driving insights")
    press(left,"Ride summary")
    press(left,"Rides")
    press(left,"Ride performance")
    press(right,"Rides")
    press(down,"Rides")
    press("RB","Perks & Rewards")
    check(not styles[316] and styles[437.5]=="crown" and lines["YOUR MEMBERSHIP"],"only the membership card shows a crown in Career")
    press("select","Compare memberships")
    check(not pagesActive() and thumb,"scrollable read-only benefits")
    press("back","Perks & Rewards")
    press(right,"Perks & Rewards")
    for i=1,8 do move(down) end
    press(right,"Driver benefits")
    check(thumb and thumb.y+thumb.h==1050,"Career bottom holds at last control")
    press("back","Developer profile")
end
press("RB","RydeBike")
press("DPAD_UP","Top   /   1 of 7")
press(38,"Top   /   1 of 7")
press("select","RydeBike")
check(not lines["Settings"] and not lines["General"],"top of catalogue stays on first card")
press("DPAD_DOWN","Ride Types   /   2 of 7")
local function rideSheet(key,position,a,b,c)
    press(key,a)
    local visible=0
    for _,name in {"RydeBike","RydeLite","RydeGo","RydeXL","RydePlus","RydePlus XL","RydeBlack"} do
        if lines[name] then
            visible+=1
            check(name==a or name==b or name==c,"no cards from neighbouring pages")
        end
    end
    check(visible==(if b then 3 else 1),"fixed service page size")
    check(thumb and math.abs(thumb.y-(289+(position-1)*(761-thumb.h)/2))<=0.5,"page scrollbar position")
end
rideSheet(40,1,"RydeBike","RydeLite","RydeGo")
rideSheet(40,2,"RydeXL","RydePlus","RydePlus XL")
rideSheet(40,2,"RydeXL","RydePlus","RydePlus XL")
rideSheet(40,2,"RydeXL","RydePlus","RydePlus XL")
rideSheet(40,3,"RydeBlack")
rideSheet("DPAD_UP",2,"RydeXL","RydePlus","RydePlus XL")
check(lines["Ride Types   /   6 of 7"],"returns to last item on previous page")
rideSheet("DPAD_DOWN",3,"RydeBlack")
check(lines["End   /   7 of 7"],"bottom position")
press("X","General")
press("LB","General")
check(not pagesActive(),"no bumpers on Settings")
press("back","RydeBlack")
press("Y","Back")
press("RB","Back")
press("back","RydeBlack")
keys.LB=true
press("RB","RydeBlack")
press("RB","Earnings")
press("RB","Perks & Rewards")
for i=1,4 do move(40) end
press("select","Ride goals")
press("RB","CURRENT MEMBERSHIP")
check(thumb and thumb.y==289 and not pagesActive(),"Milestones first view")
local driver=Stats.now
driver.rides,driver.best,driver.meters=29,3,63000
driver.accepted,driver.declined,driver.expired,driver.cancelled=40,17,0,9
press(38,"1 ride left")
check(lines["Silver"] and lines["Next   Gold"],"membership progress")
press(40,"1 / 3 earned")
check(thumb and thumb.y+thumb.h==1050,"Milestones second view")
check(lines["70%"] and lines["22%"] and lines["63 / 100 km"],"live rates and distance")
driver.rides,driver.best,driver.meters=150,12,340000
press(38,"Top membership reached")
press(40,"3 / 3 earned")
driver.accepted,driver.declined,driver.expired,driver.cancelled=0,0,0,0
press(40,"--")
press(40,"Achievements")
press("select","Booking preferences")
press("back","Booking performance")
press(38,"Ride goals")
press("back","Driver benefits")
move(40)
press("select","Safety history")
press("X","No active suspension")
check(thumb and thumb.y==289,"safety overview")
press(40,"Back to Career")
check(thumb and thumb.y+thumb.h==1050,"safety incidents")
press("select","Driver benefits")
press("RB","Developer profile")
press("LB","Perks & Rewards")
press("RB","Developer profile")
local career=require("rydeme/career/career")
local wanted=2
require("vise_helpers").get_wanted_level=function() return true,wanted end
check(P.dev() and not career.poll(true,true) and not career.status(),"Developer bypasses wanted gate")
-- Exercise the timed safety screen on a regular driver.
assert(Stats.activate(1)) career.switch(3)
career.poll(true,true)
press("select","Wanted level active")
check(lines["No countdown yet"] and not lines["TIME REMAINING"],"no premature timer")
wanted=0
career.poll(true,true)
press("LB","Safety cooldown")
check(lines["1:00"] and lines["Wanted level cleared."],"cooldown starts after clearing")
press(40,"Back to Home")
check(lines["Wanted level"] and lines["Most recent"],"wanted history recorded")
press(38,"Safety cooldown")
for i=1,61 do frame(1) end
press(38,"Dispatch available")
press("back","Fuel & repair")
assert(Stats.activate(3)) career.switch(1)
-- Browse the three-row Activity pages and inspect the selected receipt.
local journal=require("rydeme/notifications/journal")
local read,count=journal.read,journal.count
journal.count=17
journal.read=function(n)
    return {id=n,status="Completed",total=n,service="Economy",stars=5,drop="Stop "..n}
end
press("RB","Ride Types")
press("RB","Recent rides")
press(40,"Ride history")
check(thumb and lines["Your rides, earnings and progress."],"three recent rides per page")
check(lines["$48"] and lines["3"] and lines["completed rides"] and lines["Simulated fares"],"current page totals")
press("select","Trip #16")
press(38,"Trip #17")
check(thumb and thumb.y==289 and not pagesActive(),"newest receipt")
press(40,"Trip #16")
check(thumb and thumb.y>289,"receipt scrolls toward older trips")
press("back","Recent rides")
press(39,"Ride summary")
press("select","1 / 17")
check(thumb and thumb.y==289,"first three summary rows")
press(39,"Driving recommendation")
press(37,"Ride history")
for i=1,7 do move(40) end
press(40,"9 / 17")
check(thumb and thumb.y>289 and thumb.y+thumb.h<1050,"middle summary rows")
press("select","Trip #9")
press("select","Driving record")
check(lines["Ride performance"] and lines["Trip #9"] and lines["Lowest --"],"performance for selected trip")
press("back","View ride performance")
check(thumb and thumb.y>289 and thumb.y+thumb.h<1050,"receipt detail scrolls by trip")
press("back","9 / 17")
for i=1,7 do move(40) end
press(40,"17 / 17")
check(thumb and thumb.y+thumb.h==1050,"partial last summary page")
press("back","Ride summary")
journal.count=3
press("select","1 / 3")
check(not thumb,"a single summary page needs no scrollbar")
press("back","Ride summary")
journal.count,journal.read=count,read
table.clear(lines)
close()
check(not pagesActive(),"closing phone hides page controls")
check(not words[0xBF03BCA5] and not words[0x26806143],"Settings labels restored on close")
check(credits==0 and not Ride.busy() and not Offer.pending(),"navigation has no ride or payout side effects")
print("Phone focus checks",checks)
