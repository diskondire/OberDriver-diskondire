-- Run the actual sprite, offer and prompt modules against a recording native.
local sizes={{1920,1080},{3440,1440},{1280,720},{1024,768}}
local view=sizes[1]
local nativeCall=vise.native.call
local calls,bar,fault,record,phase=0,nil,false,false,""
local peak=0
local seen={}
local function expect(words)
    check(seen[words],"expected HUD text "..words)
end
vise.gameui.picture_load=function(path,name)
    if name=="rdyeme_labels" and noLabels then return nil end
    return name
end
vise.native.call=function(name,sig,...)
    if name=="GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION" then
        local a,b=...
        buffer.writei32(a,0,view[1])
        buffer.writei32(b,0,view[2])
        return
    end
    if name=="GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV" then
        if fault then error("forced renderer failure") end
        local key,hash,x,y,w,h,rot,r,g,b,a,u,v,uu,vv=...
        calls+=1
        assert(x-w/2>=0 and y-h/2>=0 and x+w/2<=1 and y+h/2<=1,"HUD outside screen")
        if key=="rdyeme_px" and math.abs(h*1080-3)<.01 then
            bar={fraction=w*1080*view[1]/view[2]/282,r=r,g=g,b=b}
        end
        if record then
            print("SPRITE "..phase.." "..table.concat({key,x,y,w,h,r,g,b,a,u,v,uu,vv}," "))
        end
        return
    end
    return nativeCall(name,sig,...)
end
loaded["rydeme/ui/phone"]=loaders["rydeme/ui/phone"]()
loaded["rydeme/notifications/card"]=loaders["rydeme/notifications/card"]()
Offer=loaders["rydeme/dispatch/offer"]()
local Draw=loaded["rydeme/ui/phone"]
Draw.load()
local originalLine=Draw.line
Draw.line=function(x,y,text,...)
    check(not string.find(text,"via game prompts",1,true) and not string.find(text,"Accept / Decline",1,true)
        and not string.find(text,"Open phone",1,true) and not string.find(text,"or phone",1,true),"no answer hint")
    seen[text]=true
    local width=originalLine(x,y,text,...)
    if record then print("TEXT "..phase.." "..text) end
    return width
end
local words="RydePlus XL  Est. $88"
local card={title=words,pickup="JDM International",destination="Frogswater",near="1.1 km",far="1.5 km"}
local function begin()
    Offer.start(words,{}, {},card)
end
local function frame(dt,tag)
    phase=tag or ""
    record=tag~=nil
    calls,bar=0,nil
    local result=Offer.tick(dt,true,cab)
    Line.tick(dt)
    peak=math.max(peak,calls)
    record=false
    return result
end
card.surge,card.bonus,card.extra,card.minutes=2.20,144,240,8
card.heading,card.amount,card.pax="RydePlus XL","$88",1
for i,size in sizes do
    view=size
    begin()
    frame(0)
    check(bar and math.abs(bar.fraction-1)<0.001 and calls>45,"HUD visible and full")
    check(outcome==nil,"no duplicate objective")
    frame(6,if i==1 then "green" else nil)
    check(math.abs(bar.fraction-.8)<.001 and bar.g>bar.r,"green")
    paused=true frame(90) check(calls==0,"no paint paused")
    paused=false frame(0) check(math.abs(bar.fraction-.8)<.001,"no reset on resume")
    phone=true frame(8) check(calls==0,"no sprites behind phone")
    phone=false frame(6,if i==1 then "amber" else nil)
    check(math.abs(bar.fraction-1/3)<.001 and bar.r==255 and bar.g==196,"amber")
    frame(6,if i==1 then "red" else nil)
    check(math.abs(bar.fraction-4/30)<.001 and bar.g==128,"red")
    buttons[1]=true
    check(frame(4)=="expired" and calls==0,"close before key")
    buttons[1]=false
end
card.heading,card.pax="RydeXL",2
card.amount="$125"
card.footer="Group  /  1 pickup"
for _,size in sizes do
    view=size begin() frame(0)
    check(bar and calls>65 and not outcome,"new group quote with surge")
    Offer.stop() frame(0)
end
card.footer="RydePool  /  2 pickups"
card.via="Red Rocks Meditation"
card.leg="0.7 km"
for _,size in sizes do
    view=size begin() frame(0)
    check(bar and calls>65 and not outcome,"group card with surge and two stops")
    Offer.stop() frame(0)
end
card.drops={{name="Market",km="1.2 km"},{name="Downtown",km="1.1 km"}}
card.distanceBonus=5
for _,size in sizes do
    view=size begin() frame(0)
    expect("Market") expect("Downtown")
    check(bar and not outcome,"separate Pool destinations")
    Offer.stop() frame(0)
end
card.via,card.leg,card.footer=nil,nil,nil
card.pax=3
table.insert(card.drops,{name="Marina",km="0.8 km"})
for _,size in sizes do
    view=size begin() frame(0)
    expect("Marina")
    check(bar and not outcome,"three Group destinations")
    Offer.stop() frame(0)
end
card.test=true
card.drops[1].name="Fircroft Capital"
card.drops[2].name="Nauticus Condos"
card.drops[3].name="Washed Ashore"
card.distanceBonus=15
begin() frame(0)
expect("No payout / +240s / Dist max $15")
Offer.stop() frame(0)
card.via,card.via3="Second pickup","Third pickup"
for _,size in sizes do
    view=size begin() frame(0)
    check(seen["+2 pickups   +2 drops"] or seen["+ 2 pickups / 2 earlier drops"],"intermediate counts") expect("RydePool / 3 drops")
    check(bar and not outcome,"six-stop Pool offer")
    Offer.stop() frame(0)
end
card.via,card.via3=nil,nil
card.test=nil
card.drops,card.distanceBonus,card.pax=nil,nil,2
for k,answer in {"accept","decline"} do
    begin() frame(0) frame(0.1)
    Offer.respond(Offer.peek(),answer)
    check(frame(0.1)==answer and calls==0,"action clears frame")
    buttons[k]=false check(frame(1)==nil and calls==0,"cleared")
end
begin() frame(0) Offer.stop() frame(1)
check(calls==0,"unload cleanup")
begin() frame(0) fault=true frame(1) fault=false
check(string.find(outcome,"29s",1,true),"fallback on draw error")
frame(1) check(calls==0 and string.find(outcome,"28s",1,true),"fallback has same deadline")
check(frame(28)=="expired","fallback expiry")
local cfg=require("rydeme/core/config")
cfg.bookingCard=false
begin() frame(0) check(calls==0,"configured fallback") Offer.stop()
cfg.bookingCard=true
card.pickup=string.rep("M",80)
begin() frame(0) check(calls>0 and #card.pickup==80,"long HUD label shortened without mutating phone") Offer.stop()
model="0x5003005B5D442414" class=29 doors=4 seats=3
card.pickup="247 (Convenience Store)"
card.destination="Cody's Famous Fresh Road Grill - Gellhorn"
begin() frame(0)
check(bar and calls>45 and card.destination:find("Gellhorn"),"reported long destination renders")
Offer.stop()
local bob=Tiers.check(cab)
check(bob.rank=="Economy" and #bob.enabled==1 and string.find(bob.name,"Bobcat XL"),"live pickup model")
full=true check(Tiers.check(cab).reason~=nil,"pickup full")
full=false blocked=true check(Tiers.check(cab).reason~=nil,"police pickup")
blocked=false model="unknown" check(Tiers.check(cab).rank=="Economy","unlisted pickup")
-- Render the same runtime cards with the example routes from the HTML.
local N=loaded["rydeme/notifications/card"]
local J=require("rydeme/notifications/journal")
view=sizes[1]
local function snapshot(tag,fn)
    calls,record,phase=0,recordScreens,tag
    table.clear(seen)
    fn()
    record=false
    check(calls>1 and calls<160,"bounded HUD pass "..tag.." "..calls)
end
local example={heading="RydeXL",amount="$80",pickup="Port Gellhorn",destination="Ambrosia",
    near="0.8 km",far="4.1 km",pax=1,surge=1.5,bonus=27,footer="Solo  /  1 pickup"}
snapshot("solo",function() assert(N.draw(N.prepare(example),27,30)) end)
expect("$80") expect("Surge 1.50x  +$27") expect("ETA --")
example.heading,example.amount,example.pax,example.footer="RydePlus XL","$112",2,"Group  /  1 pickup"
example.minutes,example.surge=8,1
snapshot("group",function() assert(N.draw(N.prepare(example),12,30)) end)
expect("ETA 8 min") check(not seen["Surge 1.50x  +$27"],"hide absent surge")
example.heading,example.amount,example.minutes="RydeGo","$96",12
example.via,example.leg,example.extra,example.footer="Little Haiti","1.5 km",240,"RydePool  /  2 pickups"
example.surge,example.bonus,example.far=1.5,32,"6.2 km"
snapshot("pool",function() assert(N.draw(N.prepare(example),5,30)) end)
expect("Little Haiti") expect("Stop +240s") expect("ETA 12 min")
local function bookingPreview(tag,names)
    local sample={rideId="Saver",amount="$160",pickup=names[1],destination=names[2],near="1.3 km",far="10.0 km",
        via="Second",via3="Third",pax=3,minutes=12,test=true,drops={{name=names[2]},{name=names[3]},{name=names[4]}}}
    for _,size in sizes do
        view=size
        local prepared=N.prepare(sample)
        local c=prepared.info
        check(c.collapsed==(if tag=="short" then nil else true),"route layout "..tag)
        for _,row in c.rows do
            check(#row.lines<=2 and #row.lines>0,"line count")
            for _,words in row.lines do
                check(Draw.width(words,"semibold",14)<=(if row.km=="" then 258 else 252-Draw.width(row.km,"semibold",13)),"distance column clear")
            end
        end
        snapshot(if size==sizes[1] then tag else "check",function() assert(N.draw(prepared,13,30)) end)
        if tag=="long" then
            check(table.concat(c.rows[1].lines," ")==names[1] and table.concat(c.rows[#c.rows].lines," ")==names[4],"long endpoints fit")
        end
        peak=math.max(peak,calls)
        expect("No payout") expect("RydePool / 3 drops")
        check(sample.pickup==names[1] and sample.drops[3].name==names[4],"phone copy preserved")
        if tag=="short" then expect("Vice City Airport") expect("+ 2 pickups")
        else expect("+2 pickups   +2 drops") end
    end
end
bookingPreview("short",{"Port Gellhorn","Vice City Airport","Little Haiti","Montana Vista"})
bookingPreview("long",{"Port Gellhorn Marina & Convention Center","Vice City International Airport (Terminal 3)","Little Haiti Cultural District","Montana Vista Hills Estates"})
bookingPreview("stress",{"Port Gellhorn International Marina and Waterfront Convention Center - North Entrance","Vice City International Airport (Terminal 3) - International Arrivals and Ground Transport","Little Haiti Cultural District and Community Arts Exhibition Centre","Montana Vista Hills Residential Estates - South Visitor Entrance"})
view=sizes[1]
local s={row={pickup="Port Gellhorn",limit=135,riders=2,service="Economy XL"},left=102,graceTime=30,cancelTime=30,late=0}
local trip={record=s,phase="pickup",info={kind="Group"}}
local function stage(tag,title,value)
    table.clear(J.queue)
    snapshot(tag,function() N.events(trip) end)
    expect(title)
    if value then expect(value) end
end
stage("pickup","Head to pickup","1:42")
for i,name in {"First pickup","Second pickup","Third pickup"} do
    s.row.via,s.row.via3="Stop B","Stop C"
    s.pickupStart,s.thirdPickup=if i>1 then 1 else nil,i==3
    calls=0
    table.clear(seen)
    N.events(trip)
    expect(name)
end
s.row.via,s.row.via3,s.pickupStart,s.thirdPickup=nil,nil,nil,nil
local services=require("rydeme/economy/services")
services.active={waiting=true}
stage("repair","Awaiting repair","1:42")
services.active=nil
s.left=24
stage("due","Pickup due soon","0:24")
s.left=-12
stage("grace","Pickup grace period","0:18")
s.left,s.late=-48,10
stage("late","Late pickup","0:12")
s.arrived,trip.phase=true,"wait"
stage("waiting","At pickup")
trip.phase="board"
trip.party={started=1,fare="B",seat=2}
trip.fare="A"
stage("boarding","Passengers boarding","Wait for both passengers to enter.")
trip.phase="wait"
stage("party-start","Passengers boarding","Wait for both passengers to enter.")
trip.party.a=1
stage("one-seated","Passenger boarding","Wait for the passenger to enter.")
trip.party.a,trip.party.failed=nil,"unavailable"
stage("failed","Passenger boarding","Wait for the passenger to enter.")
trip.reduced=true
trip.party=nil
trip.phase="board"
stage("reduced","Passenger boarding","Wait for the passenger to enter.")
trip.reduced=nil
trip.info.kind="Solo"
stage("single","Passenger boarding","Wait for the passenger to enter.")
trip.info.kind="Shared"
stage("pool-first","Passenger boarding","Wait for the first passenger to enter.")
trip.first="A"
stage("pool-second","Passenger boarding","Wait for the second passenger to enter.")
trip.phase="wait"
trip.tracker="One seated, one delayed"
stage("delay-prep","At pickup","One seated, one delayed")
trip.tracker=nil
table.clear(seen)
N.events(trip)
check(not seen["At pickup"],"no replacement arrival popup")
local pool={row={kind="Shared",via="Second",limit=100},start=U.clock,graceTime=0,cancelTime=30}
for stop=1,2 do
    table.clear(J.queue)
    check(not J.approach(pool,true) and pool.arrived and #J.queue==0,"no routine pool arrival")
    if stop==1 then J.nextPickup(pool,500) end
end
pool.arrived=false pool.pickupStart=U.clock-pool.row.limit-1
J.approach(pool,true)
check(pool.late>0 and J.current().warning,"late charge preserved")
trip.first=nil
trip.phase="ride"
s.comfort,s.meterUntil=96,U.clock+5
stage("comfort","Passenger comfort","96%")
s.comfort=42
stage("rough","Drive smoothly to recover","42%")
s.fuelLeft=30
stage("fuel","Fuel stop","0:30")
s.fuelFee,s.fuelLeft=10,15
stage("penalty","Leave pump  -10%","0:15")
s.fuelLeft,s.meterUntil=nil,0
s.journey={status="On time",showUntil=U.clock+5,traffic=0}
stage("journey","On time")
s.journey.status="Delayed"
stage("delayed","Delayed")
s.closed,trip.phase=true,"leave"
stage("exit","Drop-off")
local function message(tag,title,detail,warning,value)
    table.clear(J.queue)
    J.notify(title,detail,warning,value)
    snapshot(tag,function() N.events(nil) end)
    expect(title)
    if value then expect(value) end
end
message("accepted","Booking accepted","Head to Port Gellhorn")
message("earned","Ride complete","Payment confirmed",false,"+$80")
message("rating","Driver rating","Passenger review",false,"5 / 5")
message("storage","History storage unavailable","New receipts are session only",true)
message("cancelled","Ride cancelled","Pull over for a safe exit",true)
message("missed","Booking missed","No rating penalty")
message("declined","Booking declined","")
message("unavailable","Booking unavailable","No rating penalty")
message("second","Second pickup","1 rider aboard, head to Little Haiti")
message("onboard","Passenger onboard","Drive to Ambrosia")
message("rider","Rider 2 unavailable","One rider, original fare kept",true)
message("skipped","Stop skipped","Drive to pickup")
message("rider-waiting","Rider waiting","Move within 20 seconds",true)
message("rollover","Rollover warning","Drive carefully  /  No penalty",true)
message("offline","Unable to start","Check vehicle eligibility",true)
local C=require("rydeme/career/career")
local H=require("vise_helpers")
H.get_wanted_level=function() return true,2 end
C.poll(true,true)
message("wanted","Dispatch suspended","Lose your wanted level",true)
H.get_wanted_level=function() return true,0 end
C.poll(true,true)
message("cooldown","Dispatch suspended",C.status(),true)
expect("1:00")
U.clock+=61
C.poll(true,true)
message("clear","Suspension ended","Go online when ready")
C.suspend("Vehicle destroyed")
message("destroyed","Vehicle destroyed",C.status(),true)
expect("Dispatch suspended")
check(peak<154,"HUD sprite ceiling "..peak)
print("Card and pickup checks",checks,"passed | peak sprites",peak)
