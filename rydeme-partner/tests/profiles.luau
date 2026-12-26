local P=require("rydeme/career/profiles")
local J=require("rydeme/notifications/journal")
local C=require("rydeme/career/career")
local Pref=require("rydeme/storage/preferences")
-- Keep the cheap text recorder, but use the real surface and binding protocol.
local surface=loaders["rydeme/ui/phone"]()
surface.load()
phoneDraw.frame,phoneDraw.detach,phoneDraw.binding=surface.frame,surface.detach,surface.binding
phoneDraw.tripSurface=surface.tripSurface
local handset,target,linkFault,links="phone-a",7,nil,0
local restores=0
local heldKey,heldPad=false,false
vise.input.is_down=function(k) return k==13 and heldKey end
vise.input.pad_is_down=function(k) return k=="A" and heldPad end
vise.native.handle_valid=function(p) return p~=nil and p~=0 end
local previousCall=vise.native.call
vise.native.call=function(n,sig,a,b,c,...)
    if n=="MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED" then return 42 end
    if n=="ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND" then return handset end
    if n=="ENTITY::GET_ENTITY_MODEL" and a==handset then return 42 end
    if n=="GRAPHICS::_ALLOCATE_RENDER_TARGET" then return 5 end
    if n=="HUD::_GET_ENTITY_RENDER_TARGET_ID" then return target end
    if n=="GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY" then
        if c==5 then
            links+=1
            if linkFault=="throw" then error("bind failure") end
            if linkFault=="wrong" then return 1 end
        end
        if c==7 then restores+=1 end
        target=c
        return 1
    end
    return previousCall(n,sig,a,b,c,...)
end
local function profiles()
    tabs(-1)
    for i=1,6 do move(40) end
    selectRow()
    check(lines["Select Driver"] and lines["Continue"] and (lines["Manage active profile"] or lines["Return to Home"]),"shared driver cards in Career")
end
do
    -- The update native can throw or report constant success without linking.
    for _,fault in {"throw","wrong"} do
        linkFault,links=fault,0
        for i=1,12 do
            U.clock+=.3
            check(not surface.frame("player",noop) and not surface.binding("player"),"no visible frame on "..fault)
        end
        check(links==3 and target==7,"bounded bind retries, original display retained")
        check(surface.tripSurface("player")== (fault=="wrong"),"only a submitted trip surface can accept actions")
        target=9
        check(not surface.tripSurface("player"),"third party target cannot authorize trip input")
        target=7
        handset="phone-b"
        check(not surface.tripSurface("player"),"reject changed handset on trip input")
        handset="phone-a"
        surface.detach()
    end
    -- A successful submission can still report the old target. Keep the
    -- framebuffer current while waiting, without authorizing a reset.
    linkFault,links="wrong",0
    local paints=0
    local function paint() paints+=1 end
    for i=1,32 do
        U.clock+=.04
        check(not surface.frame("player",paint) and not surface.binding("player"),"unverified display stays untrusted")
        check(paints==i,"paint continues between retries and beyond the third submission")
    end
    check(links==3,"unconfirmed display does not spin on bind")
    target=5
    for i=1,18 do U.clock+=.04 surface.frame("player",paint) end
    check(surface.binding("player") and links==3,"late readback recovers without another update")
    surface.detach()
    check(target==7,"late bind restores the original display")
    links=0
    for i=1,3 do U.clock+=.04 surface.frame("player",paint) end
    target=5
    U.clock+=.04
    check(surface.frame("player",paint) and surface.binding("player") and links==1,"next-frame readback avoids duplicate submission")
    surface.detach()
    local before=restores
    for i=1,3 do U.clock+=.04 surface.frame("player",paint) end
    surface.detach()
    check(restores==before+1 and target==7,"close during delayed bind reasserts the original display")
    for i=1,3 do U.clock+=.04 surface.frame("player",paint) end
    target=9
    for i=1,4 do
        U.clock+=.04
        local verified,painted=surface.frame("player",paint)
        check(not verified and not painted,"foreign target stays ineligible between probes")
    end
    surface.detach()
    check(restores==before+1 and target==9,"unconfirmed close leaves a replacement display alone")
    target=7
    linkFault=nil
    check(not surface.frame("player",noop) and not surface.frame("player",noop),"two warm-up frames")
    check(surface.frame("player",noop) and surface.binding("player"),"third frame independently verified")
    surface.detach()
    check(target==7 and not surface.binding("player"),"close restores original display")
end
frame()
Stats.add(500,123,0,5)
local main=Stats.now
local count=writes
local function reviewLucia()
    profiles()
    for i=1,4 do move(40) end
    selectRow() move(40)
end
open()
do
    local rev=P.revision(1)
    local function safe(reason)
        check(Stats.now==main and main.money==123 and P.revision(1)==rev and writes==count,reason)
        close() open()
    end
    local drawLine=phoneDraw.line
    phoneDraw.line=function() error("dropped Home frame") end
    frame(.3)
    phoneDraw.line=drawLine
    table.clear(lines) selectRow()
    check(lines["You're Offline"] and not lines["You're Online"],"failed paint cannot start a shift")
    close()
    linkFault,links="wrong",0
    open()
    for i=1,20 do frame(.04) end
    table.clear(lines) selectRow()
    check(lines["You're Online"] and links==3 and not surface.binding("player"),"pending readback still paints shift change")
    frame(.6) table.clear(lines) selectRow()
    check(lines["You're Offline"],"sign-out repaints without reopening")
    reviewLucia() selectRow() move(40) selectRow()
    linkFault=nil
    safe("unconfirmed paint cannot authorize a reset")
    reviewLucia()
    local failures=0
    phoneDraw.line=function() failures+=1 error("lost paint") end
    frame(.3) selectRow() move(40) selectRow()
    phoneDraw.line=drawLine
    check(failures==4,"four failed paints reached the phone")
    safe("no blind reset")
    for _,key in {40,"DPAD_DOWN"} do
        reviewLucia()
        heldKey,heldPad=key==40,key=="DPAD_DOWN"
        selectRow() move(key) selectRow()
        heldKey,heldPad=false,false
        safe("held Select cannot confirm "..tostring(key))
    end
    reviewLucia() selectRow() move(40)
    target=9
    selectRow()
    safe("wrong target between paint and Select")
    check(target==9,"detach respects a replacement target")
    reviewLucia() selectRow() move(40)
    handset="phone-b"
    selectRow()
    safe("replaced phone rejects the old confirmation")
    reviewLucia() selectRow() move(40)
    local original=gen
    gen=false frame(.25) gen=original
    frame(.25) selectRow()
    safe("transient unreadable generation disarms the dialog")
    reviewLucia() selectRow() move(40)
    P.select(P.id)
    selectRow()
    safe("same driver in a new profile epoch requires a new choice")
    reviewLucia() selectRow() move(40)
    local revision=P.revision
    P.revision=function(i) return revision(i)+1 end
    selectRow()
    P.revision=revision
    safe("a changed history revision invalidates consent")
    reviewLucia() selectRow() move(40)
    local get=vise.gameui.save_get
    vise.gameui.save_get=function() return false end
    selectRow()
    vise.gameui.save_get=get
    safe("generation lost immediately before Select")
    reviewLucia() selectRow() move(40)
    local previous=Stats.blocked
    Stats.blocked=yes
    selectRow()
    Stats.blocked=previous
    safe("unresolved settlement blocks confirmation")
    reviewLucia() selectRow() move(40)
    phone=false frame(.25) phone=true frame(.25) selectRow()
    safe("lost close cannot leave a live confirmation")
    reviewLucia() selectRow() move(40)
    phoneDraw.line=function() error("dropped confirmation frame") end
    frame(.25)
    phoneDraw.line=drawLine
    frame(.25) selectRow()
    safe("repainting cannot re-arm invalid consent")
end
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
profiles() move(40) selectRow() selectRow()
check(P.dev() and lines["Developer profile"] and lines["Start testing"],"switch lands on Developer Home")
move(40) selectRow()
check(P.dev() and lines["TEST MODE"] and lines["Scenario"] and lines["Quick test presets"],"developer controls")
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
move("DPAD_RIGHT") move(40) selectRow()
check(lines["Select a value for the Developer profile."],"membership sheet")
move(40) selectRow()
check(C.platinum(Stats.now),"choose membership")
move(40) selectRow() move(40) move(40) selectRow()
check(Stats.now.stars==100 and Stats.now.reviews==100,"choose rating")
selectRow() move(38) move(38) selectRow()
check(Stats.now.stars==500,"wrap rating past cancel")
move(39) move(38) selectRow()
check(lines["Test setup"] and lines["Back to workspace"],"review")
back()
for i=1,5 do move(40) end
selectRow()
check(lines["Reset simulation?"],"reset sheet")
selectRow()
check(C.platinum(Stats.now),"cancel selected by default")
selectRow() move(38) selectRow()
check(Stats.now.rides==30 and P.value(1)=="Gold" and main.money==123 and writes==count,"reset simulation only")
move(39) move(40) selectRow() move(40) selectRow()
move(39) move(40) move(40)
move(40) selectRow() move(40) selectRow()
check(P.value(12)=="Unrestricted","live passenger policy")
selectRow() move(38) selectRow()
move(39) move(39) move(40)
for i,expected in {"Solo","Group 3 drops","Pool 3P / 3D","Random"} do
    selectRow()
    for j=2,i do move(40) end
    selectRow()
    check(P.value(3)==expected and P.value(7)==(if i==4 then "From Central" else "Off"),"preset "..i)
    check(P.value(1)=="Platinum" and P.value(10)=="Instant" and P.value(12)=="Strict","preserve overrides")
end
selectRow() selectRow()
check(P.value(3)=="Solo" and P.value(5)=="Auto","solo clears airport")
move(40) selectRow() move(40) back()
check(P.value(3)=="Solo","Back cancels selection")
move(40) move(40) selectRow() move(40) move(40) selectRow()
check(P.value(5)=="Short","explicit distance")
move(40) selectRow() move(40) selectRow()
check(demand.current().rate==1,"normal demand")
check(#P.tools==12 and P.tools[7][1]=="Airport test" and P.value(7)=="Off" and P.value(12)=="Strict","developer tools available")
back()
check(lines["Solo"] and lines["Any · Short"],"saved filters on Home")
move(38) selectRow()
check(lines["Sign-in pending"] and not Ride.on_shift(),"wait for phone close")
close()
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
open() back()
check(lines["Offer awaiting response"] and lines["Open booking"] and lines["Locked"],"pending request on Home")
move(40) selectRow()
check(lines["Active booking / edits locked"] and Offer.peek()==fourth,"pending offer locks tools")
back() move(38) selectRow()
check(lines["Accept ride"] and not Ride.trip(),"opening booking never accepts")
selectRow() frame(.4) back()
check(lines["Ride in progress"] and lines["Open booking"] and Ride.trip(),"active ride on Home")
move(40) selectRow()
check(lines["Active booking / edits locked"],"ride locks tools")
back() move(38) selectRow()
-- Exercise the real submitted-but-unconfirmed handset on a live booking.
surface.detach()
linkFault="wrong"
for i=1,12 do frame(.1) end
check(not surface.binding("player") and surface.tripSurface("player"),"trip is on the reported original display")
move(40) selectRow()
check(lines["Confirm cancellation"] and Ride.trip(),"explicit cancellation required")
move(40) selectRow() close()
linkFault=nil
check(not Ride.trip() and credits==0,"cancel test job without payout")
local fifth=replacement(fourth,"cancellation")
Offer.respond(fifth,"decline") frame()
check(not Offer.peek(),"phone decline clears current offer")
table.clear(lines)
open() check(lines["Stop testing"] and lines["Testing online"],"manual sign out between requests")
check(lines[tostring(Stats.now.rides)] and lines[require("rydeme/ui/text").money(Stats.now.money)],"settlement visible on Home")
selectRow() move(38) selectRow() close()
for i=1,350 do frame() end
check(not Ride.busy() and not Offer.peek(),"manual sign out stops dispatch")
check(credits==0 and not natives["VISE::_ADD_CASH"] and writes==count and not kv.pro_history_count,"repeat offers stay isolated")
-- Changing Shared is permitted in test mode even below Gold.
P.defaults()
P.cycle(1) P.cycle(1) P.cycle(1) P.seed(Stats.now)
check(not C.gold(Stats.now),"Bronze seed")
open() tabs(-1) move(40) move(40) move(40) selectRow() move(40) selectRow()
check(not Pref.values.shared and not require("rydeme/dispatch/group").sharedAllowed(Stats.now),"test override honoured below Gold")
selectRow() close()
P.cycle(3) P.cycle(3) P.cycle(3)
local choice=Tiers.choose({enabled={{name="Premium",rate=2},{name="Economy",rate=1}}})
check(choice.name=="Economy","forced shared selects compatible enabled service")
local helpers=loaded.vise_helpers
local originalWanted=helpers.get_wanted_level
helpers.get_wanted_level=function() return true,3 end
check(not C.poll(true,true) and not C.status(),"Developer dispatch ignores wanted stars")
helpers.get_wanted_level=function() return true,0 end
check(not C.poll(true,true) and not C.status(),"Developer has no wanted cooldown")
helpers.get_wanted_level=originalWanted
C.suspend("Vehicle destroyed")
C.suspend("Rollover")
check(C.safety()=="clear" and not C.status() and #C.history()==0,"Developer incidents do not suspend")
open() profiles() move(38) selectRow() selectRow()
local persisted=loaders["rydeme/career/profiles"]()
check(persisted.id==1 and persisted.exists() and persisted.secondary():find('"money":41',1,true),"reload restores Main and retains second totals")
check(P.id==2 and Stats.now.money==41 and not C.status() and not Pref.values.group and J.count==0,"restore secondary")
C.suspend("Rollover")
profiles() move(38) selectRow() selectRow()
check(P.id==1 and Stats.now==main and Stats.now.money==123 and C.status() and Pref.values.group,"restore main and shared hold")
profiles() move(40) selectRow() selectRow()
profiles() move(40) move(40) move(40) selectRow()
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
close() open()
Stats.add(500,123,0,5)
reviewLucia() selectRow() move(40)
local revision,saves=P.revision(1),writes
blobs["Ober Pro Stats"]=blobs["Ober Pro Stats"]:gsub('"money":123','"money":456')
gen+=1
frame(.3) selectRow()
check(Stats.now.money==456 and P.revision(1)==revision and writes==saves,"old dialog cannot clear newly loaded save")
close() open() reviewLucia() selectRow() move("DPAD_DOWN") selectRow()
check(Stats.now.money==0 and P.revision(1)==revision+1 and writes==saves+1,"fresh visible reset commits once")
print("Profile checks",checks)
