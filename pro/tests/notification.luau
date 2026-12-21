-- Run the actual sprite, offer and prompt modules against a recording native.
local sizes={{1920,1080},{3440,1440},{1280,720},{1024,768}}
local view=sizes[1]
local nativeCall=vise.native.call
local calls,ring,fault,record,phase=0,nil,false,false,""
local peak=0
vise.gameui.picture_load=function(path,name) return name end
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
        if key=="rdyeme_timer" then
            assert(math.abs(w*view[1]-h*view[2])<0.1,"ellipse")
            ring={frame=u*8+v*64,r=r,g=g,b=b}
        end
        if record then
            print("SPRITE "..phase.." "..table.concat({key,x,y,w,h,r,g,b,a,u,v,uu,vv}," "))
        end
        return
    end
    return nativeCall(name,sig,...)
end
loaded.rdyeme_phone=loaders.rdyeme_phone()
loaded.rdyeme_notification=loaders.rdyeme_notification()
Offer=loaders.rdyeme_offer()
local Draw=loaded.rdyeme_phone
Draw.load()
local words="RydePlus XL  Est. $88"
local card={title=words,pickup="JDM International",destination="Frogswater",near="1.1 km",far="1.5 km"}
local function begin()
    Offer.start(words,{}, {},card)
end
local function frame(dt,tag)
    phase=tag or ""
    record=tag~=nil
    calls,ring=0,nil
    local result=Offer.tick(dt,true,cab)
    Line.tick(dt)
    peak=math.max(peak,calls)
    record=false
    return result
end
card.note="Surge 2.20x +$144 / Stop +240s"
for i,size in sizes do
    view=size
    begin()
    frame(0)
    check(ring and ring.frame==63 and calls>45,"HUD visible and full")
    check(outcome==nil,"no duplicate objective")
    frame(6,if i==1 then "green" else nil)
    check(ring.frame==51 and ring.g>ring.r,"green")
    paused=true frame(90) check(calls==0,"no paint paused")
    paused=false frame(0) check(ring.frame==51,"no reset on resume")
    phone=true frame(8) check(calls==0,"no sprites behind phone")
    phone=false frame(6,if i==1 then "amber" else nil)
    check(ring.frame==21 and ring.r==255 and ring.g==178,"amber")
    frame(6,if i==1 then "red" else nil)
    check(ring.frame==9 and ring.g==83,"red")
    buttons[1]=true
    check(frame(4)=="expired" and calls==0,"close before key")
    buttons[1]=false
end
card.heading="RydeXL / 2 PAX"
card.amount="$125"
card.footer="Group booking / 1 pickup"
for _,size in sizes do
    view=size begin() frame(0)
    check(ring and calls>65 and not outcome,"new group quote with surge")
    Offer.stop() frame(0)
end
card.footer="RydePool booking / 2 pickups"
card.via="Red Rocks Meditation"
card.leg="0.7 km"
for _,size in sizes do
    view=size begin() frame(0)
    check(ring and calls>65 and not outcome,"group card with surge and two stops")
    Offer.stop() frame(0)
end
card.via,card.leg,card.heading,card.amount,card.footer=nil,nil,nil,nil,nil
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
local cfg=require("rdyeme_config")
cfg.bookingCard=false
begin() frame(0) check(calls==0,"configured fallback") Offer.stop()
cfg.bookingCard=true
card.pickup=string.rep("M",80)
begin() frame(0) check(calls>0 and #card.pickup==80,"long HUD label shortened without mutating phone") Offer.stop()
model="0x5003005B5D442414" class=29 doors=4 seats=3
card.pickup="247 (Convenience Store)"
card.destination="Cody's Famous Fresh Road Grill - Gellhorn"
begin() frame(0)
check(ring and calls>45 and card.destination:find("Gellhorn"),"reported long destination renders")
Offer.stop()
local bob=Tiers.check(cab)
check(bob.rank=="Economy" and #bob.enabled==1 and string.find(bob.name,"Bobcat XL"),"live pickup model")
full=true check(Tiers.check(cab).reason~=nil,"pickup full")
full=false blocked=true check(Tiers.check(cab).reason~=nil,"police pickup")
blocked=false model="unknown" check(Tiers.check(cab).rank=="Economy","unlisted pickup")
check(peak<154,"HUD sprite ceiling")
for _,size in sizes do
    view=size
    U.clock+=4
    calls=0
    check(loaded.rdyeme_notification.pageControls() and calls>20 and calls<50,"bumper HUD remains in bounds")
end
print("Card and pickup checks",checks,"passed | peak sprites",peak)
