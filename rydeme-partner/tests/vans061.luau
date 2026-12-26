local V=require("rydeme/vans/control")
local P=require("rydeme/career/profiles")
local function see(word)
    table.clear(lines)
    frame(.35)
    check(lines[word],"missing "..word)
end
open()
vise.input.is_down=function() return false end
vise.input.pad_is_down=vise.input.is_down
local main=Stats.now
local money=main.money
check(not lines["RydeVans Test"],"normal profile")
tabs(-1)
for i=1,6 do move(40) end
selectRow() move(40) move("DPAD_DOWN") selectRow() selectRow()
see("RydeVans Test")
check(P.dev(),"Developer activated")
local rides=Stats.now.rides
for i=1,5 do move(40) end
selectRow()
see("Parked")
selectRow() see("Journey")
move(40) selectRow() see("Banner to VCIA lower")
move(40) selectRow() see("5") selectRow()
local mode,route,n,side=V.options()
check(mode==1 and route==2 and n==4 and side==1,"reverse four")
move(40) selectRow()
see("Left")
move(40) move(40) selectRow()
check(not V.active(),"no unsurveyed run")
local N=require("rydeme/vans/vehicle")
local surveys,starts,cleans=0,0,0
vise.native.available=function() return true end
vise.native.resolve=function() return true end
N.census=function(pin)
    surveys+=1
    return pin or {model="0xC38702A78B32861B",v="van",code="FFFFF"}
end
N.pos=function() return {x=0,y=0,z=0} end
N.vehicle=function() return "van" end
N.parked=function() return true end
loaded["rydeme/vans/trial"]={
    begin=function(c,o,t)
        assert(o.bayClear and o.load==4 and #o.order==4 and o.order[1]==3 and o.side==2)
        starts+=1
        c.phase="Board"
        c.riders={{}}
    end,
    step=function() end,
    clean=function() cleans+=1 return 0 end,
}
move(38) selectRow()
for i=1,9 do frame(.25) end
see("Bay clear / Start test")
check(surveys==2 and starts==0,"seat check never starts a trip")
move(40) selectRow()
for i=1,9 do frame(.25) end
check(V.active() and starts==1 and surveys==4,"explicit start")
close() open()
see("Cancel test")
move(38) selectRow() frame(.5)
check(not V.active() and cleans==1,"cancel clears owned riders")
back() see("Developer profile")
check(main.money==money and Stats.now.rides==rides and not Ride.busy() and not Offer.pending(),"isolated")
