local pref=require("rydeme/storage/preferences")
local U=require("rydeme/core/util")
local voice=require("rydeme/passengers/voice")
local talk=require("rydeme/passengers/speech")
check(not pref.values.smallTalk and pref.items[#pref.items][1]=="smallTalk","opt in")
local old=pref.policy("Economy")
check(pref.configure(#pref.items,1) and not old.smallTalk and loaders["rydeme/storage/preferences"]().values.smallTalk,"persist and snapshot")
local function trip(kind)
    return {record={policy=pref.policy("Economy")},ticket={name="Economy"},info={kind=kind},
        cab=cab,phase="ride",fare="A",first=if kind=="Group" then "B" else nil}
end
local conversation,prompt,mission,held,unseated,speaking,refuse=false,0,false,false,false,nil,false
local calls,plays=0,{}
vise.native.call=function(n,sig,a,b)
    calls+=1
    if n=="AUDIO::_IS_ANY_SCRIPTED_CONVERSATION_ONGOING" then return conversation end
    if n=="HUD::_UI_PROMPT_GET_ACTIVE_PROMPT_TEXT" then return prompt end
    if n=="HUD::_UI_IS_MISSION_HUD_TRACKER_PROMPT_VISIBLE" then return mission end
    if n=="PED::IS_PED_SITTING_IN_VEHICLE" then return not unseated end
    if n=="MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED" then return if held then 0 else -1 end
    if n=="AUDIO::IS_ANY_SPEECH_PLAYING" then return a==speaking end
    if n=="AUDIO::_GET_PLAYING_SPEECH_CONTEXT" then return 0 end
    if n=="AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE" then
        table.insert(plays,{a,buffer.readu32(b,16)})
        return not refuse
    end
    error(n)
end
local short=trip("Solo")
talk.plan(short,999)
check(not short.record.chat,"too short")
short.ticket.name="Moto"
talk.plan(short,1500)
check(not short.record.chat,"motorbike")
short.ticket.name="Economy" short.record.policy=old
talk.plan(short,1500)
check(not short.record.chat,"disabled")
local function start(kind)
    voice.clear()
    talk=loaders["rydeme/passengers/speech"]()
    local j=trip(kind)
    talk.plan(j,2000)
    U.clock+=16
    table.clear(plays)
    return j
end
local function step(j,dt,left,speed)
    U.clock+=dt
    voice.tick()
    talk.travel(j,left or 900,speed or 14,true)
    voice.ambientTick()
end
local j=start("Group")
for _=1,600 do step(j,1/60,1800) end
check(calls==0,"no polling outside window")
local function open(j)
    step(j,.1)
    check(#plays==1 and plays[1][1]=="A" and plays[1][2]==voice.FARE_ASKS,"one opener")
    speaking="A" step(j,.1)
    speaking=nil step(j,.2) step(j,.3)
end
math.randomseed(128)
local expected=math.random()
math.randomseed(128)
open(j)
step(j,1)
check(#plays==2 and plays[2][1]=="B" and plays[2][2]==voice.FARE_AGREES,"group reply")
check(math.random()==expected,"independent RNG")
for _=1,600 do step(j,1/60) end
check(#plays==2 and not voice.busy(),"limit one exchange")
local nextTrip=trip("Solo")
talk.plan(nextTrip,2000)
check(not nextTrip.record.chat,"skip recent")
j=start("Solo")
open(j) step(j,1)
check(#plays==2 and plays[2][1]=="player" and plays[2][2]==voice.DRIVER_ANSWERS,"driver reply")
for _,reason in {"call","phone","prompt","mission","passenger","speaking","seat","missing native","refusal"} do
    j=start("Solo")
    conversation=reason=="call"
    phone=reason=="phone"
    prompt=if reason=="prompt" then "0x0000000000001111" elseif reason=="missing native" then nil else "0x0000000000000000"
    mission=reason=="mission"
    held=reason=="passenger"
    speaking=if reason=="speaking" then "A" else nil
    unseated=reason=="seat"
    refuse=reason=="refusal"
    step(j,1) step(j,4)
    check(#plays==(if refuse then 1 else 0) and not voice.busy(),reason)
    local nextJob=trip("Solo")
    talk.plan(nextJob,2000)
    check(nextJob.record.chat~=nil,"blocked attempt cannot skip next job: "..reason)
    conversation,phone,prompt,mission,held,speaking,unseated=false,false,"0x0",false,false,nil,false
    local before=calls
    step(j,1)
    check(calls==before,"bounded retry / "..reason)
    if not refuse then
        step(j,2.1)
        check(#plays==1 and voice.busy(),"resume after "..reason)
    end
end
refuse=false
for _,reason in {"cancel","speed","incident","late","exit","phone","unload","speech","stop","passenger changed","reboard"} do
    j=start("Group")
    open(j)
    if reason=="cancel" then j.record.closed=true
    elseif reason=="incident" then j.record.hitUntil=U.clock+3
    elseif reason=="exit" then j.exiting="B"
    elseif reason=="phone" then j.phone_out=true
    elseif reason=="unload" then voice.clear()
    elseif reason=="speech" then speaking="player"
    elseif reason=="passenger changed" then j.first="C"
    elseif reason=="reboard" then j.phase="wait" end
    step(j,1,if reason=="late" then 500 elseif reason=="stop" then 70 else 900,if reason=="speed" then 56 else 15)
    check(#plays==1 and not voice.busy(),"drop pending reply "..reason)
    speaking=nil
end
j=start("Solo")
voice.say("player",voice.DRIVER_THANKS,2)
step(j,.1)
voice.stopAmbient()
check(voice.busy() and #plays==0,"preserve existing speech")
step(j,3,1800)
check(#plays==1 and plays[1][2]==voice.DRIVER_THANKS,"original speech priority")
print("Conversation checks",checks)
