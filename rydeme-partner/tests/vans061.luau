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
check(not lines["RydeVans only"],"normal profile")
tabs(-1)
for i=1,6 do move(40) end
selectRow() move(40) move("DPAD_DOWN") selectRow() selectRow()
see("RydeVans only")
local N=require("rydeme/vans/vehicle")
local at={x=-2303.6,y=-781.2,z=1.9}
N.vehicle=function() return cab end
N.pos=function() return at end
local parked=false
N.parked=function() return parked end
N.census=function(pin) return pin or {v=cab,model="0xC38702A78B32861B",code="FFFFF"} end
vise.native.available=function() return true end
vise.native.resolve=function() return true end
local starts,cleans=0,0
loaded["rydeme/vans/trial"]={
 approach=function(c) c.waiting=2 end,
 begin=function(c,o,t)
    assert(o.bayClear and o.load==4 and o.route==1 and o.mode==1)
    starts+=1 c.phase="Board" c.riders={{}}
 end,
 step=function(c) c.phase="Drive" c.goal={name="Banner"} c.remaining=600 end,
 clean=function() cleans+=1 return 0 end,
}
for i=1,5 do move(40) end
selectRow()
check(V.enabled(),"van filter")
selectRow()
see("Sign-in pending")
close()
for i=1,30 do frame(.25) if Offer.peek() then break end end
local card=Offer.peek()
check(card and card.info.title=="RydeVans","dispatcher offered van")
frame(.3)
Offer.respond(card,"accept")
frame(.25)
check(V.trip() and V.trip().phase=="pickup","accepted by dispatcher")
at.x+=90
for i=1,6 do frame(.25) end
check(starts==0 and V.trip().tracker:find("2 of 4 waiting"),"approach before stop")
at.x-=90
parked=true
for i=1,25 do frame(.25) end
check(starts==1 and V.trip().phase=="ride","boarding and GPS")
open()
see("Drive to Banner")
check(V.cancel(),"cancel")
frame(.5) frame(.5)
check(not V.active() and cleans==1 and not V.trip(),"clean")
check(main.money==money,"isolated")
