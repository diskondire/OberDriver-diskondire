local J=require("rydeme/notifications/journal")
local P=require("rydeme/career/profiles")
local calls,lookups={},0
local old=vise.native.call
local broken=false
local loads=0
vise.gameui.picture_load=function(path,name)
    if name=="rdyeme_icon" then
        loads+=1
        check(path=="rydeme/media/icons/rdyeme_icon.png","launcher art")
        return "0xD1F11D7D08443327"
    end
    return name
end
vise.native.resolve=function(name)
    lookups+=1
    return if name=="VISE::_PHONE_NOTIFY" then "hash" else nil
end
vise.native.call=function(name,sig,id,sender,title,body,...)
    if name=="VISE::_PHONE_NOTIFY" then
        local cue,icon,ms=...
        check(sig=="u32,buf,buf,buf,u32,u64,u32->u32" and cue==0 and icon=="0xD1F11D7D08443327" and ms==4000,"cached banner picture")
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
check(calls[3].title=="Passenger","Developer label")
J.booking("Another offer")
J.tickBanner(false,nil)
check(#calls==3 and J.messages[1].title=="New booking","no Developer offer banner")
local rider={phase="wait"}
J.message("Passenger","Waiting",rider)
J.tickBanner(true,rider)
rider.phase="board"
J.tickBanner(false,rider)
require("rydeme/core/util").clock+=1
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
local Pref=require("rydeme/storage/preferences")
Pref.messages.waiting={"Hello {driver}!"}
sample.info.kind="Solo"
J.passenger(sample)
J.tickBanner(false,sample)
check(calls[#calls].body=="Hello Developer!" and J.messages[1].body==calls[#calls].body,"same expanded text")
Pref.messages.booking_title={"Offer for {driver}"}
Pref.messages.booking={"New: {offer}"}
local n=#calls
J.booking("RydeGo $22")
J.tickBanner(false,nil)
check(#calls==n and J.messages[1].title=="Offer for Developer" and J.messages[1].body=="New: RydeGo $22","custom offer stays in app")
Pref.messages.second_passenger_title={"Next rider"}
sample.first=true
J.passenger(sample)
J.tickBanner(false,sample)
check(calls[#calls].title=="Next rider","second sender")
for _,case in {
    {"Dispatch suspended","dispatch_suspended_title","wanted","Lose stars"},
    {"Dispatch suspended","dispatch_suspended_title","cooldown","Wait {time}","01:02"},
    {"Suspension ended","suspension_ended_title","suspension_ended","Ready"},
    {"Second pickup","second_pickup_title","second_pickup","Next {pickup}","100% Mall"},
    {"Rider waiting","rider_waiting_title","rider_waiting","Go in {seconds}","20"},
    {"Ride complete","ride_complete_title","payment_bonus","Bonus {bonus}","$4","+$60"},
} do
    Pref.messages[case[2]]={"Update"}
    Pref.messages[case[3]]={case[4]}
    J.notify(case[1],case[3],false,case[6],case[3],case[5])
    J.tickBanner(false,nil)
    local expected=case[4]:gsub("{%w+}",function() return case[5] end)
    if case[6] then expected=case[6].." / "..expected end
    check(calls[#calls].title=="Update" and calls[#calls].body==expected and J.messages[1].body==expected,case[3])
end
check(loads==1,"one launcher registration")
Pref.messages.test_fare={"Paid {fare}"}
J.notify("Ride complete","Test fare $42 / No payout",false,nil,"test_fare","$42")
J.tickBanner(false,nil)
check(calls[#calls].body=="Test fare $42 / No payout","simulation disclosure survives custom text")
sample.info.kind,sample.info.pax,sample.first="Group",3,nil
Pref.messages.group={"Hey, we're both here!"}
J.passenger(sample)
check(J.messages[1].body=="Hey, we're all here!" and Pref.messages.group[1]=="Hey, we're both here!","legacy group wording without mutation")
Pref.messages.group={"Welcome {driver}!"}
J.passenger(sample)
check(J.messages[1].body=="Welcome Developer!","preserve custom group wording")
broken=true
for i=1,4 do J.message("Passenger","Message "..i) J.tickBanner(false,nil) end
check(#J.messages==3 and J.messages[1].body=="Message 4" and J.messages[3].body=="Message 2","fallback and cap")
check(not natives["VISE::_ADD_TEXT_MESSAGE"] and credits==0,"no save SMS or extra credit")
