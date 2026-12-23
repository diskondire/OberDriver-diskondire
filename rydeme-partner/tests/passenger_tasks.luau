-- Exercise decisions hidden behind the normal world's voice and movement stubs.
local behaviour=require("rydeme/passengers/behaviour")
local speech=require("rydeme/passengers/speech")
local voice=loaded["rydeme/passengers/voice"]
local talks,said={},{}
voice.say=function(...) table.insert(said,{...}) end
voice.talk=function(name,turns) talks[name]=turns end
local original=vise.native.call
vise.native.call=function(name,sig,...)
    if name=="ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY" then return true end
    return original(name,sig,...)
end
local j={cab=cab,fare="A",hails=true,route_m=2000,phone_ride=true}
speech.hail(j,"A",cab,10)
speech.hail(j,"A",cab,9)
check(#said==1 and said[1][1]=="A" and j.hailed_at==U.clock,"hail once")
math.randomseed(521)
for i=1,20 do
    speech.greet(j,"A")
    if talks.hello then break end
end
local hello=assert(talks.hello)
check(hello[#hello-1].after==j.hailed_at+10.5 and hello[#hello].who=="fare","hail memory and reply")
speech.goodbye("A",50,10)
check(talks.goodbye[1].out=="A" and talks.goodbye[2].gap==.3,"exit dialogue")
local before=#said
speech.cancel("A",false)
check(#said==before+2 and said[#said][3]==1.5,"cancellation answer")
behaviour.ride_begins(j)
check(j.phone_at>=50 and j.phone_at<=70,"phone plan")
j.rolled=71
voice.busy=yes
behaviour.phone_tick(j,"A",.1,500)
check(not j.phone_out,"wait for speech")
voice.busy=noop
for i=1,2 do behaviour.phone_tick(j,"A",.1,500) end
check(j.phone_out and natives["MOBILE::_CREATE_MOBILE_PHONE_FOR_PED"]==1,"one phone")
behaviour.phone_tick(j,"A",.1,79)
behaviour.phone_off(j)
check(j.phone_over and not j.phone_out and natives["MOBILE::_DESTROY_MOBILE_PHONE_FOR_PED"]==1,"put away once")
j.spot=pickup
j.spawn_at=pickup
j.variant="door"
loaded["rydeme/passengers/walk"].start=yes
check(behaviour.start(j,"A","spawned")=="comes out of the door" and j.walking,"door approach")
loaded["rydeme/passengers/walk"].start=noop
j.walking=false
check(behaviour.start(j,"A","spawned")=="waiting" and not j.walking,"walk fallback")
