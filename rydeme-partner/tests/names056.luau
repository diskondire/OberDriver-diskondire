-- Service IDs, display copy and route-specific labels must stay independent.
local config=require("rydeme/core/config")
local help=require("rydeme/ui/help")
local phone=require("rydeme/ui/phone")
local expected={
    Moto={"RydeBike","Motorcycle ride"},Saver={"RydeLite","Budget ride"},
    Economy={"RydeGo","Everyday ride"},["Economy XL"]={"RydeXL","Extra room"},
    Premium={"RydePlus","Premium ride"},["Premium XL"]={"RydePlus XL","Premium ride with extra room"},
    Executive={"RydeBlack","Executive ride"},
}
check(#config.services==7 and config.rideName("Comfort")=="RydeGo","seven services and legacy ID")
-- Trace one real offer through the simulated phone and trip lifecycle.
config.groups.enabled=false
open()
tabs(1)
check(lines["RydeGo"] and lines["Everyday ride"],"service subtitle on Ride Types")
tabs(-1)
selectRow()
close()
for _=1,400 do
    frame()
    if Offer.peek() and Offer.peek().started then break end
end
local info=assert(Offer.peek()).info
check(info.rideId=="Economy" and info.kind=="Solo" and info.purpose=="Business","booking IDs")
check(lines["RydeGo"] and lines["Solo / 1 drop"],"service and party on HUD")
local journal=require("rydeme/notifications/journal")
check(string.find(journal.messages[1].body,"RydeGo / Business",1,true),"booking alert")
open()
check(lines["RydeGo"] and lines["Business"] and lines["Solo, 1 rider"],"phone offer")
selectRow()
close()
x=100
for _=1,20 do frame() if Ride.doing()=="ride: ride" then break end end
check(Ride.doing()=="ride: ride","boarded")
for i=200,2100,100 do x=i frame() end
frame()
open()
selectRow()
tabs(2)
check(lines["RydeGo"] and lines["Completed"],"history")
table.clear(lines)
selectRow()
check(lines["RydeGo"] and lines["Total"] and journal.read(1).service=="Economy","receipt retains service ID")
local shown={}
phone.line=function(_,y,text,face,size)
    shown[text]=true
    if string.find(text,"^Ryde") then
        check(y<1100 and phone.width(text,face,size)<=552.01,"Help line fits")
    end
    return 0
end
phone.rect,phone.round_rect,phone.menu=noop,noop,noop
help.open(true)
help.move(1,0)
help.select()
help.move(0,1)
help.select()
help.draw(1,noop,noop)
check(help.pool=="2 or 3 pickups, up to 3 destinations.","supported pool limits")
help.move(0,1)
help.select()
help.draw(1,noop,noop)
for _,item in config.services do
    local pair=expected[item.name]
    check(config.rideName(item.name)==pair[1] and help.descriptions[item.name]==pair[2],"ride type "..item.name)
    check(shown[pair[1].." / "..pair[2]],"Help subtitle "..item.name)
end
help.move(0,1)
help.select()
check(help.active() and not help.back(),"return from service list to direct Help entry")
local tiers=require("rydeme/dispatch/tiers")
local car=tiers.classify({model="0x0000000000000001",class=1,bike=false,doors=6,free=5,usable=5,condition=100})
check(car.rows[7].why=="Requires a higher vehicle class","vehicle class lock")
check(car.rows[1].why=="Bike only","preserve other locks")
-- The standard boarding fixture substitutes a synthetic route planner.
local context=loaders["rydeme/dispatch/context"]()
for _,stay in {"Hotel","Motel","Inn","Resort"} do
    local booking={purpose=stay.." Transfer",context={accommodation=stay}}
    check(context.displayPurpose(booking)==stay.." transfer" and booking.purpose==stay.." Transfer","display only")
    booking.purpose="Airport transfer"
    check(context.displayPurpose(booking)=="Airport transfer","airport precedence")
end
check(context.displayPurpose({purpose="Hospitality"})=="Hotels and lodging","category avoids invented destination")
check(context.displayPurpose({purpose="Standard"})=="Standard","unresolved standard")
print("Service wording",checks)
