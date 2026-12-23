local J=require("rdyeme_journal")
local P=require("rdyeme_profiles")
local calls,lookups={},0
local old=vise.native.call
local broken=false
vise.native.resolve=function(name)
    lookups+=1
    return if name=="VISE::_PHONE_NOTIFY" then "hash" else nil
end
vise.native.call=function(name,sig,id,sender,title,body,...)
    if name=="VISE::_PHONE_NOTIFY" then
        if broken then error("missing phone hook") end
        table.insert(calls,{title=buffer.readstring(title,0,buffer.len(title)-1),body=buffer.readstring(body,0,buffer.len(body)-1)})
        return 1
    end
    return old(name,sig,id,sender,title,body,...)
end
open()
J.message("Passenger","Waiting by the entrance")
move(38) table.clear(lines) selectRow() frame()
check(lines["Driver updates"] and lines["Passenger"] and lines["Waiting by the entrance"],"app inbox")
check(#calls==0,"phone open suppresses native request")
back() close()
check(#calls==0,"close transition")
for i=1,8 do frame() end
check(#calls==1 and calls[1].body==J.messages[1].body,"matching banner")
open() selectRow() close()
for i=1,500 do frame() if Offer.peek() and Offer.peek().started then break end end
local o=assert(Offer.peek())
check(#calls==1 and J.messages[1].title=="New booking" and J.messages[1].body==o.info.title,"UI-only booking")
local t=o.t
Offer.visible(o) Offer.visible(o)
check(#calls==1 and o.t==t and not o.phoneAnswer,"no redisplay or auto response")
pickup,dest=o.pickup,o.dest
frame() buttons[1]=true frame() buttons[1]=false
point=pickup
for i=1,80 do frame() if seated then break end end
check(seated and calls[2] and calls[2].title=="Passenger" and calls[2].body==J.messages[1].body,"pickup")
check(not string.find(calls[2].body," / ",1,true),"no location prefix")
check(lookups==1,"native lookup cached")
unload()
P.select(3) J.switch(1,false)
check(#J.messages==0,"switch clears feed")
J.message("Passenger","At the door")
J.tickBanner(false,nil)
check(calls[3].title=="Test / Passenger","Developer label")
J.booking("Another offer")
J.tickBanner(false,nil)
check(#calls==3 and J.messages[1].title=="Test / New booking","no Developer offer banner")
local rider={phase="wait"}
J.message("Passenger","Waiting",rider)
J.tickBanner(true,rider)
rider.phase="board"
J.tickBanner(false,rider)
require("rdyeme_util").clock+=1
J.tickBanner(false,rider)
check(#calls==3,"stale booking and passenger dropped")
local sample={info={kind="Solo"},phase="wait",pickup={name="Home"}}
for _,mode in {"waiting","door","walking","group"} do
    sample.porch=mode=="door"
    sample.walking=mode=="walking"
    sample.info.kind=if mode=="group" then "Group" else "Solo"
    local seen={}
    for i=1,3 do
        J.passenger(sample)
        J.tickBanner(false,sample)
        local body=J.messages[1].body
        check(body==calls[#calls].body and not seen[body] and not string.find(body,"Home"),mode)
        seen[body]=true
    end
end
local Pref=require("rdyeme_preferences")
Pref.messages.waiting={"Hello {driver}!"}
sample.info.kind="Solo"
J.passenger(sample)
J.tickBanner(false,sample)
check(calls[#calls].body=="Hello Developer!" and J.messages[1].body==calls[#calls].body,"same expanded text")
broken=true
for i=1,4 do J.message("Passenger","Message "..i) J.tickBanner(false,nil) end
check(#J.messages==3 and J.messages[1].body=="Message 4" and J.messages[3].body=="Message 2","fallback and cap")
check(not natives["VISE::_ADD_TEXT_MESSAGE"] and credits==0,"no save SMS or extra credit")
