-- Real phone renderer and input routes. Use controlled balances, purpose and host surfaces.
local P=require("rydeme/career/profiles")
local Pref=require("rydeme/storage/preferences")
local journal=require("rydeme/notifications/journal")
local native=vise.native.call
local words,count,peak={},0,0
vise.gameui.picture_load=function(_,name)
    if name=="rdyeme_labels" or name=="rdyeme_menu" then return nil end
    return name
end
vise.native.call=function(name,sig,...)
    if name=="GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV" then
        local _,_,x,y,w,h=...
        assert(x-w/2>=-.001 and x+w/2<=1.001 and y-h/2>=-.001 and y+h/2<=1.001,"off-screen sprite")
        count+=1
        return
    end
    return native(name,sig,...)
end
loaded["rydeme/ui/phone"]=nil
local phoneUI=require("rydeme/ui/phone")
phoneUI.frame=function(_,paint) paint() return true end
phoneUI.game_image,phoneUI.game_ready=noop,noop
local drawLine=phoneUI.line
phoneUI.line=function(x,y,text,...)
    words[text]=true
    return drawLine(x,y,text,...)
end
local rowDraw={}
local rect,menu=phoneUI.round_rect,phoneUI.menu
phoneUI.round_rect=function(x,y,w,h,...)
    local result=rect(x,y,w,h,...)
    if w==610 and h==78 then rowDraw.outer=count rowDraw.y=y end
    if w==606 and h==74 then rowDraw.inner=count end
    return result
end
phoneUI.menu=function(name,...)
    local result=menu(name,...)
    if name=="crown" or name=="chevron" then rowDraw[name]=count end
    return result
end
local screen=require("rydeme/ui/screen")
local function step(key)
    U.clock+=.5
    if key=="select" then screen.select(noop)
    elseif key=="back" then check(screen.back(),"Back consumed")
    elseif key then keys[key]=true end
    table.clear(words)
    table.clear(rowDraw)
    count=0
    screen.tick()
    table.clear(keys)
    if words["Simulation only  /  Read-only"] or words["Perks & Rewards"]
        or words["Compare tiers"] or words["Tier benefits"] or words["Benefit details"] then
        check(count<480,"benefits sprite budget: "..count)
        peak=math.max(count,peak)
    end
end
local function down(n)
    for i=1,n do step("DPAD_DOWN") end
end
local function see(...)
    for _,caption in {...} do check(words[caption],"missing "..caption) end
end
local available={daily=1,weekly=2,remaining=1,declines=1}
local actualBalance=Stats.allowances
Pref.preferredPurpose=function(s) return if P.dev() then "None" else "Business" end
Stats.tick()
screen.show(true,false)
step() U.clock+=3 step()
step("select") step("select")
step("LB")
local s=Stats.now
s.rides=9 step() see("Silver at 10. Rating may limit ride types.")
s.rides,s.stars,s.reviews=42,485,100
local set=vise.storage.set
local attempts=0
local function watch()
    vise.storage.set=function() attempts+=1 return false end
end
watch()
step("select")
see("Perks & Rewards","Your benefits","Gold","33 to Platinum","1 today  /  2 this week","Active")
Stats.allowances=function() return available,"Unavailable" end
step("select") see("Compare tiers","Locked","Current","Included")
for i,name in {"Bronze","Silver","Gold","Platinum","Diamond"} do
    if i>1 then down(1) end
    step("select")
    see("Tier benefits",name,"All memberships")
    if i==4 then see("33 to unlock") end
    step("select") see("Compare tiers")
end
step("back")
down(1) step("select") see("Remaining protection","Daily reset    Midnight","Weekly reset    Monday 00:00")
step("select") step("back") see("Remaining protection")
step("back")
available={daily=1,weekly=0,remaining=0,declines=0}
step() see("Weekly limit reached","Limit")
step("select") see("Weekly limit reached")
step("back")
available={daily=0,weekly=1,remaining=0,declines=0}
step() see("0 today  /  Resets at midnight")
available=nil
step() see("Balance unavailable")
step("select") see("Balance unavailable")
step("back")
s.stars=449
step() see("Requires a 4.50 rating")
s.stars=450
step() see("30 extra seconds per pickup")
for _,title in {"Pickup grace","Dispatch priority","Booking preferences","After wanted clearance",
    "Higher-value dispatch","Protected decline","Saved presets","Preferred purpose"} do
    down(1) step("select")
    see("Benefit details",title)
    if title=="Preferred purpose" then see("Diamond  /  150 completed bookings") end
    step("back")
end
s.rides=150
step() see("Diamond","Top tier","Balance unavailable","Optional  /  Business")
available={daily=2,weekly=5,remaining=2,declines=0}
step() see("0 today  /  Resets at midnight")
step("back") see("Career earnings")
check(attempts==0 and s.rides==150 and journal.count==0 and credits==0,"read-only Career")
vise.storage.set=set
down(6) step("select") down(2) step("select") step("select")
check(P.dev(),"Developer selected")
P.choose(1,2) P.seed(Stats.now)
check(Stats.now.rides==10,"start simulated Silver")
for i=1,20 do check(Stats.add(3000,52,0,5,nil,240),"simulated completion "..i) end
check(Stats.now.rides==30 and s.rides==150 and credits==0,"Gold without normal payout or progression")
Stats.allowances=actualBalance
step(39) step(39)
down(3) see("Driver overrides","Preview Benefits")
local beforeWrites=writes
watch()
step("select")
see("Preview Benefits","Simulation only  /  Read-only","Simulated benefits","Gold","45 to Platinum")
check(P.value(1)=="Silver","saved override remains Silver")
step("RB") see("Simulated benefits")
step("select") see("Compare tiers","Simulation only  /  Read-only")
step("back") step("back") see("Driver overrides","Preview Benefits")
step("select") see("Simulated benefits")
Stats.allowances=function() return available,"Unavailable" end
for _,rides in {0,10,30,75,150,999999} do
    Stats.now.rides=rides
    local tier=require("rydeme/career/career").benefits(Stats.now)
    available={daily=tier.daily,weekly=tier.weekly,remaining=tier.daily,declines=tier.declines}
    step()
    for i=1,9 do
        down(1) step("select") see("Benefit details","Simulation only  /  Read-only")
        if i==1 then
            see("Protected cancellations","Compare memberships")
            check(rowDraw.outer<rowDraw.inner and rowDraw.inner<=rowDraw.crown
                and rowDraw.crown<rowDraw.chevron and rowDraw.chevron<180,"complete comparison control drawn early")
            check(rowDraw.y==(if rides==0 then 855 else 935),"comparison control below cards")
            print("Protected details",rides,count,rowDraw.chevron)
        end
        step("back")
    end
    for i=1,9 do step(38) end
end
Stats.now.rides=30
down(9) step("select") see("Preferred purpose","Simulation only  /  Read-only")
local peek,visible=Offer.peek,Offer.visible
local incoming={info={rideId="Saver",amount="$135",pax=1,title="Incoming offer",pickup="Avery Pawn",near="0.7 km",destination="Ambrosia",far="4.3 km"}}
Offer.peek=function() return incoming end
Offer.visible=function() return 23 end
step("select")
check(not words["Benefit details"] and not words["Compare tiers"] and not words["Simulated benefits"],"incoming offer has priority")
Offer.peek,Offer.visible=peek,visible
step()
see("Overview")
step(39) step(39) down(3) step("select") see("Simulated benefits")
gen+=1 Stats.tick() step()
check(not words["Simulated benefits"],"save change discards preview")
check(P.value(1)=="Silver" and Stats.now.rides==30 and s.rides==150 and attempts==0 and writes==beforeWrites
    and credits==0 and journal.count==0,"preview cannot seed, pay, save or create receipts")
print("Benefits checks",checks,"peak",peak)
