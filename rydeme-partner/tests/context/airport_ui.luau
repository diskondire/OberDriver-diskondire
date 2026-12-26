-- Model the real order: the zero-delay plan starts before the donor is held.
local heldDonor=nil
loaded["rydeme/passengers/donor"].get=function() return heldDonor end
loaded["rydeme/passengers/donor"].tick=function() heldDonor="donor" end
local P=require("rydeme/career/profiles")
point={x=-2280,y=-780,z=2}
frame()
local hotel=P.dev() and P.value(8)=="Hospitality"
if P.dev() then
    check(P.value(3)=="Solo" and P.value(7)==(if hotel then "Off" else "From Central") and P.value(10)=="Instant","preset")
    open()
else
    open() tabs(-1)
    for i=1,6 do move(40) end
    selectRow()
    move(40) move(40) selectRow() selectRow()
    check(P.dev() and lines["Developer profile"] and lines["Start testing"] and lines["Overview"] and lines["Edit scenario"],"Developer Home")
    move(40) selectRow()
    check(P.dev() and lines["Scenario"] and lines["Quick test presets"] and lines["Airport test"],"Developer screen")
    local function nextChoice()
        move(40) selectRow() move(40) selectRow()
    end
    move(40) nextChoice()
    check(P.value(3)=="Solo","solo")
    for i=1,3 do move(40) end
    nextChoice()
    check(P.value(8)=="Airport transfer" and lines["Purpose"],"purpose")
    nextChoice()
    check(P.value(9)=="Outbound" and lines["Direction"],"direction")
    move(37) move(37) nextChoice()
    check(P.value(10)=="Normal" and lines["Timing"],"normal timing")
    selectRow() move(38) selectRow()
    nextChoice()
    check(P.value(11)=="Detailed" and lines["Diagnostics"],"diagnostics")
    move(39) move(39)
    for i=1,8 do move(40) end
    selectRow() move(40) move(40) selectRow()
    check(P.value(7)=="From Central" and lines["From Central"],"airport selector")
    back() move(38) -- Back restores the scenario summary. Move up to Start testing.
end
if not hotel then
    check(lines["Edit scenario"] and lines["Auto · From Central"] and lines["Simulation only"] and lines["No real game money"],"Developer reminder")
end
selectRow() close()
for i=1,240 do frame() if Offer.peek() and Offer.peek().started then break end end
local o=Offer.peek()
if not o then print(table.concat(logs," | ",math.max(1,#logs-8))) end
check(o and (if hotel then o.info.context and (o.info.purpose==o.info.context.accommodation.." Transfer" or o.info.purpose=="Airport transfer") else o.info.purpose=="Airport transfer") and o.info.test and o.info.kind=="Solo","simulation")
if hotel then
    check(o.pickup.tag==2 or o.dest.tag==2,"hotel endpoint")
    print("Hotel booking",o.pickup.slot,o.dest.slot)
else check(o.pickup.slot==5585 and o.dest.slot==8841,"terminal to condo") end
frame() buttons[1]=true frame() buttons[1]=false
local trip=Ride.trip()
check(trip and trip.ticket,"standard trip")
pickup,dest=o.pickup,o.dest
point=pickup
for i=1,120 do frame() if seated then break end end
check(spawned and seated and credits==0,"normal boarding without baggage or boot interaction")
unload()
check(not natives["TASK::TASK_CARRIABLE"] and not natives["VISE::_GIVE_ITEM_TO_PED"]
    and not natives["VISE::_CREATE_OBJECT"],"no item or object requests")
check(not next(roads) and credits==0,"cleanup")
