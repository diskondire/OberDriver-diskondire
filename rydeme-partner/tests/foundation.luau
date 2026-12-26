for k in loaded do if (k:find("^rdyeme_") or k:find("^rydeme/")) and k~="rydeme/locations/marks" and k~="rydeme/economy/pump" then loaded[k]=nil end end
local config=require("rydeme/core/config")
config.unifiedFixture=true
local empty='{"v":3,"stars":0,"reviews":0,"rides":0,"meters":0,"money":0,"best":0,"day":0,"day_rides":0,"day_money":0,"day_seconds":0,"accepted":0,"declined":0,"expired":0,"cancelled":0,"goalDay":0,"daily":0,"week":0,"weekly":0,"areas":""}'
kv.rdyeme_profiles_v1={schema=1,migration="complete",lucia=empty,stats=empty,created=true}
kv.rdyeme_second_preferences={group=false,length="Long"}
kv.rdyeme_safety_v1={left=55,reason="Safety"}
local S=require("rydeme/storage/stats")
local P=require("rydeme/career/profiles")
local C=require("rydeme/career/career")
local Pref=require("rydeme/storage/preferences")
local J=require("rydeme/notifications/journal")
local function switch(id,action)
    local old=P.id
    check(S.activate(id,action),"activate")
    C.switch(old,action~=nil)
    Pref.switch(old,action~=nil)
    J.switch(old,action~=nil)
end
S.tick()
S.add(200,45,0,4,1)
local before=P.primary()
local original=S.generation()
gen+=1
blobs["Ober Pro Stats"]=empty
check(S.tick() and S.now.rides==1 and S.now.money==45 and not S.current(original),"story switch")
check(C.status() and S.rating():find("4.00"),"safety and rating")
switch(2)
check(C.status() and not Pref.values.group and Pref.values.length=="Long","shared hold, Jason prefs")
S.add(400,51,0,5,1)
local other=P.secondary()
switch(3)
S.add(200,800,0,5,1)
check(P.primary()==before and P.secondary()==other,"developer excluded")
switch(1)
check(S.now.money==45 and Pref.values.group and C.status(),"Lucia preserved")
switch(1,"reset")
check(P.primary()==empty and P.secondary()==other and C.status(),"independent reset")
switch(2)
switch(1,"delete")
check(not P.exists() and C.status() and credits==0 and writes==0,"delete, no cash or save writes")

local events={}
vise.events={on=function(k,f) events[k]=f end,emit=function(k,v)
    if events[k] then events[k](v) return 1 end
    return 0
end}
Pref.listen()
local packet={settings={},messages={waiting={"Hi","There","Hello"}}}
local iniCount=0
for _,item in Pref.items do
    if item[1]=="smallTalk" then continue end
    packet.settings[item[1]]={old=item[3],value=item[3]}
    iniCount+=1
end
check(iniCount==27 and Pref.configure(#Pref.items,1) and Pref.values.smallTalk,"existing companion schema")
packet.settings.baseFare.value=70
packet.settings.window.value=60
packet.settings.cancelBefore.value=4
events["rdyeme.reload.v1"]=function() events["rdyeme.config.v1"](packet) end
Pref.reload()
local pay=require("rydeme/economy/pay")
local quote=pay.estimate(1000,1)
Pref.refresh(10,true)
check(quote==pay.estimate(1000,1) and config.window==30 and S.cancelStars(false)==2,"active quote frozen")
Pref.refresh(11,false)
check(pay.estimate(1000,1)==84 and config.window==60 and S.cancelStars(false)==4,"future quotes")
check(Pref.values.smallTalk,"companion preserves phone-only setting")
check(Pref.lastReload=="11s into session" and config.version==expectedVersion,"diagnostics")
local sample={info={kind="Solo"},phase="wait"}
math.randomseed(77)
local expected=math.random()
math.randomseed(77)
local last=nil
for i=1,100 do
    J.passenger(sample)
    local body=J.messages[1].body
    check(body~=last and table.find(packet.messages.waiting,body),"variant")
    last=body
end
check(math.random()==expected,"dispatch random sequence")
packet.messages={payment_bonus={"Missing amount"}}
Pref.reload() Pref.refresh(11,false)
check(Pref.status=="Invalid configuration","required notification field")
packet.messages={waiting={"{unknown}"}}
Pref.reload() Pref.refresh(12,false)
check(Pref.status=="Invalid configuration" and Pref.messages.waiting[1]=="Hi","placeholder validation")
packet.messages={waiting={""}}
Pref.reload() Pref.refresh(20,false)
check(Pref.values.smallTalk,"companion preserves phone-only setting")
check(Pref.lastReload=="11s into session" and Pref.messages.waiting[1]=="Hi","bad edit")
packet.messages={waiting={"New"}}
Pref.reload() Pref.refresh(21,false)
check(J.messages[1].body==last,"future only")
J.passenger(sample)
check(J.messages[1].body=="New","future message")
Pref.configure(1,1)
check(kv.pro_settings_v1.baseFare==24,"phone save excludes unrelated overrides")
Pref.configure(14,1)
packet.settings.baseFare.value=80
Pref.reload() Pref.refresh(25,false)
check(Pref.status=="Conflict: baseFare" and config.fares.base==71,"phone conflict")
local stale=pay.accept(cab,{name="Economy",rate=1},2000)
pay.start(stale)
gen+=1
check(not pay.finish(stale,cab,0) and credits==0,"no cash after story switch")
S.tick()
local ticket=pay.accept(cab,{name="Economy",rate=1},2000)
pay.start(ticket)
local settled=pay.finish(ticket,cab,0)
check(settled and credits==1 and not pay.finish(ticket,cab,0) and credits==1,"one settlement")
gen+=1
S.tick()
check(credits==1 and writes==0 and S.now.rides==1 and S.now.money==money,"no replay after load")
vise.storage.set=function() return false end
S.offer("accept")
check(not S.current(gen) and S.storageStatus()=="Write failed","failed writes stop further payment")
