local busy=false
local call=vise.native.call
local attempts=0
vise.native.call=function(name,...)
    if name=="HUD::_UI_PROMPT_REGISTER_BEGIN" and busy then attempts+=1 return 0 end
    return call(name,...)
end
open() selectRow() close()
busy=true
for i=1,600 do frame() if Offer.peek() and Offer.peek().up then break end end
local c=assert(Offer.peek())
check(c.started and c.up and c.shortcuts==false,"visible card while registration blocked")
for i=1,18 do frame() end
check(attempts<=4,"rate limited registration")
busy=false buttons[1]=true
for i=1,15 do frame() end
check(c.shortcuts and c==Offer.peek() and c.t>3 and not Ride.on_ride(),"retry on same deadline without held acceptance")
table.clear(ids)
for i=1,15 do frame() end
check(next(ids)~=nil and c==Offer.peek(),"invalidated handles restored")
buttons[1]=false frame()
buttons[2]=true frame() buttons[2]=false
local q=require("rydeme/notifications/journal").queue
check(q[#q].title=="Booking declined" and q[#q].detail=="","decline title alone")
check(not Offer.pending() and not Ride.on_ride(),"fresh decline")
for i=1,650 do frame() if Offer.peek() and Offer.peek().up then break end end
check(Offer.peek() and Offer.peek()~=c and Offer.peek().up,"next HUD without phone")
unload()
