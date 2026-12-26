local Pref=require("rydeme/storage/preferences")
local Config=require("rydeme/core/config")
local P=require("rydeme/career/profiles")
local Pay=require("rydeme/economy/pay")
Config.groups.enabled=false
local function press(key,text)
    table.clear(lines)
    if key=="select" then selectRow() elseif key=="back" then back() else move(key) end
    if text then check(lines[text],"Expected "..text.." after "..tostring(key)) end
end
local shade=0
phoneDraw.rect=function(x,y,w,h,c,a)
    if w==690 and a and a<1 and c[1]==0 then shade=a end
end
cab=nil
open()
check(P.names[1]=="Lucia" and P.names[2]=="Jason" and not P.rename,"locked identities")
check(shade>0,"daylight filter")
hour=23 shade=0 frame(1.1)
check(shade==0,"night palette")
press("X","Configuration")
press(40) press(40) press("select","Browse by topic")
for i,title in {"Getting started","Rides and vehicles","Earnings and payments","Ratings and membership","Dispatch and demand","Safety and restrictions","Settings and preferences"} do
    if i%2==0 then press(39)
    elseif i>1 then press(40) press(37) end
    press("select",title)
    press("select","All topics")
    press(40) press("select","All topics")
    if i==7 then press(40) press("select","Browse by topic")
    else press("back","Browse by topic") end
end
press("back","General")
press(40) press("select","Base fare")
press(40) press(40) press(39)
check(Pay.estimate(2000,1)==53 and kv.pro_settings_v1.baseFare==25,"new fare persisted")
press(37)
check(Pay.estimate(2000,1)==52,"left restores previous value")
press(39)
for i=1,3 do press(38) end
press("select","Confirm") press("back")
check(Config.fares.base==25,"cancel restore")
-- This suite uses the simulated display in world.luau. The profile suite
-- covers the real phone binding and independent target readback.
local held,binding=true,1
phoneDraw.binding=function() return binding end
vise.input.is_down=function(k) return k==13 and held end
vise.input.pad_is_down=function() return false end
press("select") frame(.25) press("select")
check(Config.fares.base==25,"held Select cannot restore defaults")
held=false
press("select") frame(.25) binding=2 press("select")
check(Config.fares.base==25,"global reset rejected on replacement display")
press("select") frame(.25) press("select")
check(Config.fares.base==24 and Pref.values.group,"confirmed restore")
press("back") press("back","Go online")
selectRow() close()
for i=1,400 do frame() end
check(not Ride.busy() and not Offer.pending(),"walking cannot receive requests")
open() check(lines["Dispatch paused"],"browse on foot with dispatch paused") close()
cab="cab" passengerSeat=true
for i=1,400 do frame() end
check(not Ride.busy() and not Offer.pending(),"passenger seat blocked")
passengerSeat=false
local function waitOffer()
    for i=1,600 do
        frame()
        if Offer.peek() and Offer.peek().started then return end
    end
    error("dispatch failed to resume")
end
waitOffer()
local old=Offer.peek()
Offer.respond(old,"accept")
cab=nil frame()
check(not Offer.pending() and not Ride.on_ride(),"withdraw queued acceptance on exit")
cab="cab" waitOffer()
passengerSeat=true frame()
check(not Offer.pending(),"withdraw on seat change")
passengerSeat=false waitOffer()
blocked=true
for i=1,10 do frame() end
check(not Offer.pending(),"ineligible vehicle loses pending request")
blocked=false waitOffer()
Offer.respond(Offer.peek(),"accept") frame()
check(Ride.on_ride(),"accept in driver seat")
cab=nil frame()
check(Ride.on_ride(),"existing trip not withdrawn")
kv.pro_settings_v1={baseFare=-1,window=999,perKm="invalid",farePercent=150}
local stored=loaders["rydeme/storage/preferences"]().values
check(stored.baseFare==24 and stored.window==30 and stored.perKm==14 and stored.farePercent==150,"validate persisted values")
print("Combined dev.9 checks",checks)
