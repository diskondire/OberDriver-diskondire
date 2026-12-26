local C=require("rydeme/passengers/cleanup")
-- T3: count helper boundaries separately from direct native calls. Keep
-- the exit worker running even while the driver has no riders on foot.
do
    local H=loaded.vise_helpers
    local player,coords,host=H.player_ped,H.entity_coords,vise.native.call
    local players,positions,calls=0,0,0
    local ped=string.rep("x",16)
    local Fare=loaders["rydeme/passengers/fare"]()
    H.player_ped=function() players+=1 return player() end
    H.entity_coords=function(p)
        positions+=1
        return true,if p==ped then 12 else 0,0,0
    end
    vise.native.call=function(...) calls+=1 return host(...) end
    for _=1,600 do Fare.tick(1/60) end
    print("3E control empty exit worker player/coords/native",players,positions,calls)
    check(players==0 and positions==0,"empty exit worker requires no location")
    Fare.release(ped,nil,nil,nil,nil,nil,true)
    Fare.tick(0.01)
    players,positions,calls=0,0,0
    for _=1,60 do Fare.tick(1/60) end
    print("3E control active exit worker player/coords/native",players,positions,calls)
    check(positions==182 and calls==138,"reuse position without dropping danger checks")
    check(Fare.on_foot()==1,"active exit retained")
    local mind=require("rydeme/passengers/mind")
    local original,answer,enough,confront=mind.pressed,mind.answer,mind.enough,mind.confront
    local moved,refreshed=false,false
    mind.pressed=function() return "pushed" end
    mind.enough=yes
    mind.answer=function() return "confront" end
    mind.confront=function() moved=true return true end
    H.entity_coords=function(p)
        if p==ped and moved then refreshed=true end
        return true,if p==ped then (if moved then 15 else 12) else 0,0,0
    end
    Fare.tick(1/60)
    check(moved and refreshed,"reread after confrontation starts")
    mind.pressed,mind.answer,mind.enough,mind.confront=original,answer,enough,confront
    Fare.detach(ped)
    H.player_ped,H.entity_coords,vise.native.call=player,coords,host
end
-- T2: three adjacent exit positions. Keep each real 40 m item-set search
-- and count explosion, enumeration and crowd checks separately from player checks.
do
    local H=loaded.vise_helpers
    local coords,host,valid=H.entity_coords,vise.native.call,vise.native.handle_valid
    local riders={string.rep("a",16),string.rep("b",16),string.rep("c",16)}
    local nobody=string.rep("\0",16)
    local function run(case)
        local Fare=loaders["rydeme/passengers/fare"]()
        local searches,sets,calls,shots,fights,playerChecks,explosions=0,0,0,0,0,0,0
        local centre,changed=0,false
        H.entity_coords=function(p)
            local n=table.find(riders,p)
            return true,if n then n+10 else 0,0,if case=="distant" and n then n*90 else 0
        end
        vise.native.handle_valid=function(p) return type(p)=="string" and #p==16 end
        vise.native.call=function(name,sig,a,b,c,d,...)
            if name=="FIRE::IS_EXPLOSION_IN_SPHERE" then
                explosions+=1
                calls+=1
                return case=="explosion" and b==12
            elseif name=="PED::IS_PED_SHOOTING" and a=="player" then
                playerChecks+=1
                return case=="player" and playerChecks==2
            elseif name=="PED::IS_PED_IN_MELEE_COMBAT" and a=="player" then
                return case=="melee" and playerChecks==2
            elseif name=="PED::IS_PED_SHOOTING" then
                shots+=1
                calls+=1
                if case=="failed" and tonumber(a)==1 and searches==1 then return nil end
                return (case=="failed" and tonumber(a)==1 and searches==2)
                    or (case=="edge" and tonumber(a)==65) or (changed and tonumber(a)==1)
            elseif name=="PED::IS_PED_IN_COMBAT" and b==nobody then
                fights+=1
                calls+=1
                return case=="combat" and tonumber(a)==1
            elseif name=="ENTITY::IS_ENTITY_A_PED" or name=="PED::IS_PED_HUMAN" or name=="ENTITY::IS_ENTITY_VISIBLE" then
                return true
            elseif name=="ITEMSETS::CREATE_ITEMSET" then
                calls+=1 sets+=1 return 23
            elseif name=="ENTITY::_GET_ENTITIES_NEAR_POINT" then
                assert(d==40 and sets==1)
                centre=a
                calls+=1 searches+=1
                return if (case=="partial" or case=="truncated") and searches==2 then 65 else 64
            elseif name=="ITEMSETS::GET_ITEMSET_SIZE" then
                calls+=1 return if case=="truncated" and searches==2 then 65 else 64
            elseif name=="ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET" then
                calls+=1 return a+1
            elseif name=="MISC::_GET_PED_FROM_INDEXED_ITEM" then
                calls+=1
                local offset=if case=="disjoint" then 64*(centre-11)
                    elseif case=="half" then 32*(centre-11)
                    elseif case=="edge" and centre==12 then 1 else 0
                if case=="duplicate" and searches==2 and a==64 then a=1 end
                return string.format("%016d",a+offset)
            elseif name=="ITEMSETS::DESTROY_ITEMSET" then
                calls+=1 sets-=1 return
            elseif name=="TASK::CLEAR_PED_TASKS" and case=="explosion" then
                changed=true
            end
            return host(name,sig,a,b,c,d,...)
        end
        for _,p in riders do Fare.release(p,nil,nil,nil,nil,nil,true) end
        Fare.tick(0.01)
        Fare.tick(0.5)
        check(sets==0 and explosions==3 and shots==fights,"independent coverage and item-set cleanup")
        local remaining,measured=Fare.on_foot(),calls
        if case=="dense" then
            check(playerChecks==3 and searches==3 and remaining==3,"all origins and player checks")
            changed=true
            check(Fare.danger({x=12,y=0,z=0},"player")=="someone shooting","waiting fare gets fresh observations")
            Fare.tick(0.5)
            check(Fare.on_foot()==0,"new threat detected on next scheduled batch")
        end
        for _,p in riders do Fare.detach(p) end
        print("3F control",case,measured,remaining)
        return measured,remaining
    end
    for case,expected in {dense=527,half=655,disjoint=783,distant=783,partial=783,truncated=783,duplicate=783} do
        local calls,left=run(case)
        check(calls==expected and left==3,"coverage and call budget: "..case)
    end
    for case,expected in {failed=2,edge=2,combat=0,player=2,melee=2,explosion=1} do
        local _,left=run(case)
        check(left==expected,"immediate threat response: "..case)
    end
    H.entity_coords,vise.native.call,vise.native.handle_valid=coords,host,valid
end
-- An exit request never changes the fake seat. Keep identity, host errors
-- and vehicle motion independent of the worker's clock and retry budget.
do
    local saved,host=U.clock,vise.native.call
    local ped,empty=string.rep("x",16),string.rep("\0",16)
    local Fare=loaders["rydeme/passengers/fare"]()
    local Exit=loaders["rydeme/passengers/exit"]()
    local where,hash,mission,alive,speed,fail="cab","human",true,true,0,nil
    local times,probes,writes={},0,0
    vise.native.call=function(name,sig,a,b,...)
        if name==fail then error("unknown") end
        if name=="ENTITY::GET_ENTITY_SPEED" then return speed end
        if name=="ENTITY::DOES_ENTITY_EXIST" then return a=="cab" or alive end
        if name=="ENTITY::GET_ENTITY_MODEL" and a==ped then return hash end
        if name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" then return mission end
        if name=="PED::IS_PED_IN_ANY_VEHICLE" then return where~=empty end
        if name=="PED::GET_VEHICLE_PED_IS_USING" then return where end
        if name=="PED::IS_PED_IN_VEHICLE" then probes+=1 return where==b end
        if name=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" then return if b==2 and where=="cab" then ped else empty end
        if name=="TASK::TASK_LEAVE_VEHICLE" then table.insert(times,U.clock) return end
        if name:find("TASK::TASK_") or name:find("::SET_") or name:find("::DELETE_") or name:find("::CLEAR_") then writes+=1 end
        return host(name,sig,a,b,...)
    end
    local function tick(n)
        for _=1,n do U.clock+=.1 Fare.tick(.1) end
    end
    local function claim(paid)
        C.claim(ped,"cab","human",{id=1})
        check(C.reserve(ped,"cab",2),"seat retained")
        if paid then C.paid(ped,1,1) end
        Exit.start(ped,"cab",nil,nil)
        Fare.release(ped,"cab",nil,nil,nil,nil,where==empty)
    end
    for _,paid in {false,true} do
        times,probes,writes={},0,0
        claim(paid)
        tick(6600)
        check(#times==3 and times[2]-times[1]>=3 and times[3]-times[2]>=3,"three spaced requests including foreground")
        check(probes<300 and writes==0 and C.guard(ped).compact and not C.reserve("other","cab",2),"bounded pending exit protects seat")
        hash="replacement"
        tick(42)
        check(not C.guard(ped) and Fare.on_foot()==0 and writes==0,"identity loss releases bookkeeping only")
        hash="human"
    end
    times,probes,writes={},0,0
    fail="PED::IS_PED_IN_VEHICLE"
    claim(true)
    tick(30)
    fail=nil speed=3 tick(30)
    speed=0 where="other" tick(30)
    check(#times==0 and writes==0 and Fare.on_foot()==1,"unknown, moving cab and other vehicle permit observation only")
    where="cab" mission=false tick(10)
    check(not C.guard(ped) and #times==0 and writes==0,"same model without mission ownership")
    mission=true alive=false claim(false) tick(5)
    check(not C.guard(ped) and writes==0,"disappeared rider detached")
    alive=true fail="VEHICLE::GET_PED_IN_VEHICLE_SEAT" claim(false)
    tick(10) Fare.let_all_go()
    check(not C.guard(ped) and writes==0 and #times==0,"unload cannot release on unreadable seat")
    fail=nil speed=3 claim(true)
    C.reset() tick(5)
    check(Fare.on_foot()==0 and writes==0 and #times==0,"world change discards queue authority")
    -- Exit proven once, then the passenger re-enters before disposition.
    where=empty speed=0 claim(false) tick(1)
    check(C.guard(ped) and C.guard(ped).exited,"on-foot worker started")
    where="cab" writes=0 tick(70)
    check(writes==0 and #times==0 and Fare.on_foot()==1,"reentry pauses worker and never reissues leave")
    Fare.let_all_go()
    check(writes==0 and #times==0,"seated reentry survives unload untouched")
    for i=1,12 do C.claim("queued"..i,"cab","human",{id=i}) end
    check(C.full() and C.guard("queued1") and C.guard("queued12"),"capacity blocks acquisition without eviction")
    U.clock,vise.native.call=saved,host
    C.reset()
end
local far={x=310,y=0,z=0}
local guard=nil
local exists=true
loaded.vise_helpers.entity_exists=function() return exists end
vise.native.call=function(name)
    if name==guard then return true end
    if name=="ENTITY::GET_ENTITY_MODEL" then return "human" end
    return name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY"
end
local function step(t)
    U.clock=t C.tick()
    return C.distant("A",far)
end
U.clock=0
check(not C.distant("A",far),"untracked")
C.paid("A",34,1)
check(not C.distant("A",{x=0,y=0,z=0}),"near")
for i,n in {"PED::IS_PED_A_PLAYER","PED::IS_PED_IN_ANY_VEHICLE","PED::IS_PED_IN_COMBAT","PED::IS_PED_DEAD_OR_DYING","ENTITY::IS_ENTITY_ON_SCREEN","CAMERA::IS_SPHERE_VISIBLE"} do
    guard=n
    check(not step(i),n)
end
guard=nil
check(not step(7) and not step(8) and not step(9) and step(10),"far grace")
C.handoff("A",true)
check(not step(11),"no repeat")
exists=false
step(12)
check(not C.tracked("A"),"confirmed")
exists=true
C.paid("A",35,1)
C.handoff("A",false)
for i=13,131 do check(not step(i),"game owned") end
check(C.tracked("A") and not step(132) and not C.tracked("A"),"watch limit")
C.paid("A",36,1)
guard="ENTITY::GET_ENTITY_MODEL"
step(133)
check(not C.tracked("A"),"model changed")
guard=nil
C.paid("A",37,2)
C.reset()
check(not C.tracked("A"),"reset")

local owner={ped="A",ticket={id=42},look={model="human"}}
local stale=table.clone(owner)
check(C.attach(owner) and C.hasOwners() and C.owner("A")==owner,"acquisition registered")
check(not C.attach(stale) and not C.detach(stale),"duplicate owner and stale release refused")
C.forget("A")
C.paid("A",41,1)
check(not C.tracked("A") and C.owner("A")==owner,"unrelated payment cannot advance ownership")
check(not C.distant("A",far) and not C.handoff("A",true),"unpaid rider protected")
C.paid("A",42,1)
check(C.tracked("A") and C.owner("A")==owner,"payment preserves owner")
check(not step(750) and not C.handoff("A",false) and C.owner("A")==owner,"exit still pending")
check(C.detach(owner) and not C.hasOwners() and C.tracked("A"),"handoff keeps paid record")
check(C.handoff("A",true) and not C.distant("A",far),"released rider observation only")
check(not C.attach(stale),"no reuse during paid cleanup observation")
exists=false
step(751)
check(not C.tracked("A"),"confirmed cleanup retires record")
exists=true
check(C.attach(owner),"new generation")
C.reset()
check(C.detach(owner) and not C.detach(owner) and not C.hasOwners(),"reset preserves outstanding release")

-- M5: recycle the same handle after disappearance, including before exit planning.
do
    local Fare=require("rydeme/passengers/fare")
    local Mind=require("rydeme/passengers/mind")
    local Walk=require("rydeme/passengers/walk")
    local ped=string.rep("a",16)
    local restored,commands=0,0
    vise.native.call=function(name,_,p)
        if p==ped or typeof(p)=="buffer" then commands+=1 end
        if name=="PED::SET_PED_RELATIONSHIP_GROUP_HASH" then restored+=1 end
        return name=="PED::IS_PED_USING_ANY_SCENARIO"
    end
    for i=1,500 do
        exists=true
        Mind.remember(ped,42)
        check(not Fare.unwait(ped) and Walk.start(ped,far,1,true),"seed old passenger state")
        if i%4==0 then Fare.release(ped,nil,nil,nil,nil,nil,false) end
        local before=commands
        exists=false
        if i%4==0 then Fare.tick(0.1)
        elseif i%4==1 then Fare.release(ped,nil,nil,nil,nil,nil,false)
        elseif i%4==2 then Fare.dragged(ped,nil)
        else Fare.lost(ped) end
        check(commands==before and Fare.on_foot()==0,"disappearance is bookkeeping only")
        exists=true
        U.clock+=7
        Mind.itself(ped)
        check(restored==0 and Walk.tick(ped,0)=="none","no inherited relationship or walk")
        check(not Fare.unwait(ped),"replacement gets a fresh wait")
        Fare.detach(ped)
    end
    Mind.remember(ped,42)
    Mind.itself(ped)
    check(restored==1,"live rider still restores its group")
    check(not Fare.unwait(ped) and Walk.start(ped,far,1,true),"live state before handoff")
    Fare.own(ped)
    U.clock+=7
    Mind.itself(ped)
    check(restored==1 and Walk.tick(ped,0)=="none" and not Fare.unwait(ped),"normal handoff retires state")
    Fare.detach(ped)
end

-- M4: new world, same numeric ids. No old-world navigation, donor or scenario calls.
do
    local Fare=require("rydeme/passengers/fare")
    local Nav=require("rydeme/locations/nav")
    local Scen=require("rydeme/passengers/scenarios")
    local Donor=require("rydeme/passengers/donor")
    local Peds=require("rydeme/passengers/peds")
    local Walk=require("rydeme/passengers/walk")
    local ped=string.rep("p",16)
    local prior=Peds.passer_by
    Peds.passer_by=function() return ped end
    local calls=0
    vise.native.call=function(name)
        calls+=1
        if name=="PATH::NAVMESH_REQUEST_PATH" or name=="STREAMING::_REQUEST_SCENARIO_TYPE_FOR_PED" then return 41 end
        if name=="ENTITY::GET_ENTITY_MODEL" then return "model" end
        return false
    end
    Donor.tick("cab",4)
    check(Donor.get()==ped,"held donor")
    Fare.release(ped,nil,nil,nil,nil,nil,true)
    check(Fare.on_foot()==1 and Scen.state(ped,Scen.PHONE)~="not loaded ahead","queued exit and scenario")
    check(Nav.ask(far,far)==41 and Walk.start(ped,far,1,true),"queued navigation")
    local before=calls
    Donor.forget_world()
    Fare.forget_world()
    Donor.release()
    Scen.tick()
    Nav.drop(41)
    check(calls==before and not Donor.get() and Fare.on_foot()==0 and Walk.tick(ped,0)=="none"
        and Scen.state(ped,Scen.PHONE)=="not loaded ahead" and Nav.read(41)=="none","old queues retired silently")
    check(Nav.ask(far,far)==41,"new world can reuse path id")
    Nav.drop(41)
    Peds.passer_by=prior
end

-- M1: independent void releases. A lost response may follow a successful call.
do
    local resources={set=1,sample=2,collection=3,request=string.rep("r",16),streaming="model"}
    for field,target in resources do
        for _,fault in {"once","persistent","unknown","after dispatch","unrelated"} do
            local W=loaders["rydeme/passengers/wardrobe"]()
            local r=table.clone(resources)
            local calls,completed={},{}
            vise.native.call=function(name,_,value)
                calls[value]=(calls[value] or 0)+1
                if value==target then
                    if fault=="persistent" or (fault=="once" and calls[value]==1) then
                        error("vise.native.call resolve failed for '"..name.."': unavailable")
                    end
                    if fault=="unknown" then error("native failed") end
                end
                completed[value]=(completed[value] or 0)+1
                if value==target and fault=="after dispatch" then error("response lost") end
                if value==target and fault=="unrelated" then error("vise.native.call resolve failed for 'OTHER': unavailable") end
            end
            check(not W.release(r) and W.hasReleases(),"failed field remains accountable: "..field)
            check(not W.release(r) and calls[target]==1,"repeat cleanup cannot bypass retry schedule")
            for i=1,20 do U.clock+=0.25 W.retryReleases() end
            local recovered=fault=="once"
            check(W.release(r)==recovered and W.hasReleases()~=recovered,"terminal release status: "..fault)
            for _,value in resources do
                local attempts=if value~=target then 1 elseif recovered then 2 elseif fault=="persistent" then 3 else 1
                check(calls[value]==attempts,"bounded calls: "..field.." / "..fault)
                local done=value~=target or recovered or fault=="after dispatch" or fault=="unrelated"
                check((completed[value] or 0)==(if done then 1 else 0),"no duplicate completion")
            end
        end
    end
end
