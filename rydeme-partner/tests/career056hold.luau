-- Exercise reload through the actual safety key and a fresh module instance.
local P=require("rydeme/career/profiles")
local config=require("rydeme/core/config").career
local H=loaded.vise_helpers
local key="rdyeme_safety_v1"
local loadCareer=loaders["rydeme/career/career"]
local get,set=vise.storage.get,vise.storage.set
local heat,valid,reads=0,true,0
H.get_wanted_level=function() reads+=1 return valid,heat end
local function fresh(rides,seconds,data)
    vise.storage.get,vise.storage.set=get,set
    P.select(1)
    Stats.now.rides=rides
    U.clock,heat,valid=0,0,true
    kv[key],config.cooldown=data,seconds
    return loadCareer()
end
local function expect(c,kind,seconds)
    local state,left=c.safety()
    check(state==kind and left==seconds,string.format("expected %s %d, got %s %d",kind,seconds,state,left))
end
local function incident(c)
    heat=2
    check(c.poll(true,true)=="wanted","one on-duty incident")
end
local function clear(c)
    heat=0
    check(c.poll(false,true)=="cooldown","clearance while offline")
end
local function switch(c,id)
    local old=P.id
    P.select(id)
    c.switch(old)
end

for i,rides in {0,10,30,75,150} do
    local c=fresh(rides,60)
    incident(c)
    U.clock+=73
    Stats.now.rides=if rides==0 then 150 else 0
    switch(c,2)
    c=loadCareer()
    valid=false
    check(not c.canSignIn("player") and not c.poll(false,true),"unknown stars cannot clear")
    valid=true
    check(not c.canSignIn("player") and not c.poll(false,true),"positive stars cannot clear")
    expect(c,"wanted",0)
    clear(c)
    local seconds=({60,54,48,42,36})[i]
    expect(c,"cooldown",seconds)
    U.clock+=11.25
    c.flush()
    U.clock=0
    c=loadCareer()
    expect(c,"cooldown",seconds-11)
    U.clock=seconds-11.25
    check(c.poll(false,true)=="clear" and #c.history()==1,"elapsed time retained without reapplying reduction")
    expect(loadCareer(),"clear",0)
end
local c=fresh(150,61)
heat=1
check(c.paymentGate()=="Wanted level","last-moment incident")
switch(c,3)
local before=reads
heat=0
U.clock+=50
check(not c.poll(true,true) and reads==before and kv[key].wanted,"Developer cannot clear pending incident")
switch(c,1)
clear(c)
expect(c,"cooldown",37)
for _,duration in {15,0} do
    c=fresh(150,duration)
    incident(c)
    clear(c)
    expect(c,if duration==0 then "clear" else "cooldown",duration)
end
for _,data in {{wanted=true},{wanted=true,holdPercent=80}} do
    c=fresh(150,60,data)
    clear(c)
    expect(c,"cooldown",60)
end

-- R17: no normal poll or unload write before either restart.
c=fresh(150,60)
c.suspend("Rollover")
switch(c,3)
before=reads
for i=1,90 do
    U.clock+=1
    check(not c.poll(true,false,"player"),"no simulated suspension notice")
end
c.suspend("Vehicle destroyed")
check(not c.status() and #c.history()==0 and reads==before,"normal state hidden, no Developer incident")
local during=table.clone(kv[key])
check(during.left==30 and during.strikes==1 and during.window==1710,"checkpointed in Developer")
switch(c,2)
local after=kv[key]
for _,snapshot in {during,after} do
    kv[key]=snapshot
    U.clock=0
    c=loadCareer()
    expect(c,"timed",30)
    check(snapshot.strikes==1 and snapshot.window==1710 and #c.history()==1,"repeat window survives both restarts")
    c.suspend("Vehicle destroyed")
    expect(c,"timed",360)
    incident(c)
    clear(c)
    expect(loadCareer(),"timed",360)
    check(c.reason()=="Vehicle destroyed","wanted cannot replace longer hold")
end
c=fresh(150,60,{left=12,reason="Rollover"})
switch(c,3)
U.clock+=13
check(not c.poll(true,false,"player") and kv[key].left==0,"legacy hold without events expires silently")
switch(c,1)
expect(loadCareer(),"clear",0)

-- A switch between the periodic checkpoints must persist the exact remainder.
c=fresh(150,60)
incident(c)
clear(c)
U.clock=3.25
switch(c,3)
check(kv[key].left==32.75,"checkpoint on entry")
U.clock=12.5
switch(c,1)
check(kv[key].left==23.5,"checkpoint on return")
expect(loadCareer(),"cooldown",24)

-- Never overwrite unreadable safety data. Retry the read before dispatch.
fresh(150,60,{left=123,reason="Vehicle destroyed"})
vise.storage.get=function() error("unavailable") end
c=loadCareer()
c.flush()
check(c.status() and kv[key].left==123,"read failure leaves previous penalty intact")
vise.storage.get=get
c.poll(false,true)
expect(c,"timed",123)
for _,phase in {"incident","clearance","checkpoint"} do
    for _,fault in {"throw","reject","stale","readback","altered"} do
        c=fresh(150,60)
        if phase~="incident" then incident(c) end
        if phase=="checkpoint" then clear(c) U.clock+=9 end
        local failed=false
        vise.storage.set=function(k,v)
            if not failed and fault~="readback" then
                failed=true
                if fault=="throw" then error("failed") end
                if fault=="altered" then v.left=99 return set(k,v) end
                return fault=="stale"
            end
            return set(k,v)
        end
        vise.storage.get=function(k)
            if not failed and fault=="readback" then failed=true error("readback") end
            return get(k)
        end
        if phase=="incident" then incident(c) end
        if phase=="checkpoint" then c.poll(false,true) else clear(c) end
        check(failed,"injected "..phase.." "..fault)
        local left=if phase=="checkpoint" then 51 else 60
        expect(c,"cooldown",left)
        expect(loadCareer(),"cooldown",left)
        if phase=="clearance" then check(kv[key].event1:find("60s"),"history reflects fallback") end
    end
end
c=fresh(150,60)
incident(c)
vise.storage.set=function() return false end
clear(c)
expect(c,"cooldown",60)
check(kv[key].wanted,"unverified clearance cannot erase the durable incident")
vise.storage.set=set
U.clock=8
c.poll(false,true)
expect(loadCareer(),"cooldown",52)
U.clock=61
c.poll(false,true)
incident(c)
clear(c)
expect(c,"cooldown",60)
check(credits==0 and writes==0,"no cash or story writes")
print("Career hold checks",checks)
