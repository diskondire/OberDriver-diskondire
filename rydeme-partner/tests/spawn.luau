local cfg=require("rydeme/core/config")
cfg.groups.weights.Economy={0,100,0}
loaded["rydeme/passengers/boarding"].groupRoute=function() return {{x=100,y=0,z=0}} end
loaded["rydeme/passengers/boarding"].atDoor=yes
loaded["rydeme/passengers/walk"].start=yes
loaded["rydeme/passengers/walk"].tick=function() return "there" end
local original=vise.native.call
local block=nil
local movingX,leadX=102,100
local entered,requested={},{}
Pick.pavement=function(q) return q end
loaded.vise_helpers.entity_coords=function(p)
    return true,if seatOf[p] then x elseif p=="A" then leadX elseif p=="B" then movingX else x,0,0
end
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="VISE::_CREATE_PED" then
        table.insert(requested,{x=b,y=c,z=d,time=U.clock})
    elseif n=="TASK::TASK_ENTER_VEHICLE" then
        table.insert(entered,{name=a,seat=d,time=U.clock})
        if block==a or block=="both" then return end
    end
    return original(n,s,a,b,c,d,...)
end
local function startGroup(failure)
    block=failure
    table.clear(entered) table.clear(requested)
    ready()
    local o=Offer.peek().info
    check(o.kind=="Group" and o.pax==2 and o.via==nil,"group offer one stop")
    check(lines["RydeGo"] and lines["2 riders"] and lines["Group / 1 drop"],"booking HUD")
    take()
    x=100
    return Ride.trip()
end
local function deliver(j)
    local initial=credits
    for pos=200,2100,100 do x=pos frame() end
    check(j.phase=="leave" and j.record.row.gross==21 and credits==initial+1,"single original fare")
    frame()
    check(not Ride.on_ride() and not Pay.finish(j.ticket,cab,0,j.record,true),"payment consumed")
    check(releases.A==1 and releases.B==1,"release both handles once")
    local cleanup=require("rydeme/passengers/cleanup")
    check(cleanup.tracked("A") and cleanup.tracked("B"),"paid pair tracked")
end

-- Test only replaces environmental answers. Group dispatch, placement, pickup,
-- boarding, notices, the receipt and one payment run through the real mod.
local nav=loaded["rydeme/locations/nav"]
local scenario,probes,queries,drops,goal,base,groundCalls,speed,roomCalls
local call=vise.native.call
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
        check(s=="v3,buf,buf->b" and buffer.len(d)==4 and buffer.len((...))==16,"VISE ground signature")
        groundCalls+=1
        if scenario=="unknown" then return false end
        local height=if scenario=="roof" then 6 elseif scenario=="pawn" then 4.8
            elseif string.sub(scenario,1,8)=="gellhorn" then 26.5 elseif scenario=="selkie" then 15.1 else .1
        buffer.writef32(d,0,height)
        return true
    elseif n=="PATH::IS_POINT_ON_ROAD" then
        return scenario=="road" or (scenario=="positive blocked" and a>100)
    elseif n=="INTERIOR::GET_INTERIOR_AT_COORDS" then
        roomCalls+=1
        if scenario=="lookup fail" or scenario=="gellhorn failed" then return nil end
        if scenario=="gellhorn matching" or scenario=="gellhorn unverified" then return 37 end
        if scenario=="gellhorn different" then return if a==-4994.4 then 0 else 37 end
        if scenario=="selkie" then
            return if a==-4518.4 or a< -4519.2 then 403713 else 594689
        end
        if scenario=="gellhorn replay" then
            return if a==-4994.4 then 0 elseif a> -4992.1 then 14081 else 463105
        end
        if scenario=="gellhorn blocked" then return if a==-4992.1 then 463105 else 14081 end
        if scenario=="gellhorn floor" then
            check(c>=27.4,"sample one metre above terrain")
            return if c<27.4 then 54 else 0
        end
        if scenario=="indoors" then return if a==100 then 0 else 15 end
        return 0
    elseif n=="ENTITY::GET_ENTITY_SPEED" and a==cab then return speed or 0
    end
    return call(n,s,a,b,c,d,...)
end
nav.ask=function(start,aim)
    base,goal=table.clone(start),table.clone(aim)
    queries+=1
    return queries-1 -- zero is a valid request id
end
nav.read=function(id)
    check(id==queries-1,"read correct request")
    if scenario=="pending" or scenario=="cancel" or scenario=="unload" then return "pending" end
    if scenario=="disconnected" then return "nopath" end
    if scenario=="off target" then goal.x+=3 end
    return "found",{points={base,goal},length=if scenario=="detour" then 50 else 3}
end
nav.drop=function(id)
    if id~=nil then
        check(id==queries-1,"released correct request")
        drops+=1
    end
end
loaded["rydeme/passengers/clear"].stands_on=function() return if scenario=="prop" then "crate" else nil end
loaded["rydeme/passengers/peds"].scan=function(_,_,_,_,kind)
    if scenario=="scan error" then return {size=0,err="unknown"} end
    local taken=(scenario=="traffic" and kind==2) or (scenario=="other side" and queries==1 and kind==1)
    return {size=if taken then 1 else 0}
end
local function init(mode)
    scenario,probes,queries,drops,leadX,groundCalls,speed,roomCalls=mode,0,0,0,100,0,0,0
    Pick.pavement=function(q)
        probes+=1
        if mode=="pavement" or mode=="gellhorn matching" then return q end
        if mode=="snapped" then return {x=q.x+8,y=q.y,z=q.z} end
        return nil
    end
end

-- Reproduce the two 0.3.4.8 rejections using the logged positions and
-- volume IDs. The nav, ground, occupancy and native responses are simulated.
for _,mode in {"pawn","gellhorn matching","gellhorn different","gellhorn failed","gellhorn floor","selkie","gellhorn replay","gellhorn blocked","gellhorn unverified"} do
    local before,coords=U.clock,loaded.vise_helpers.entity_coords
    local party=require("rydeme/rides/party")
    local j={pickup={x=-4994.4,y=2107.0,z=26.7},spot={x=-4992.1,y=2105.9,z=26.5},
        fare="A",cab=cab,ticket={id=1},info={kind="Group"},spotReached=true,record={arrived=true}}
    if mode=="pawn" then
        j.pickup={x=-6327.2,y=3368.2,z=4.8}
        j.spot={x=-6329.6,y=3367.1,z=4.8}
    elseif mode=="selkie" then
        j.pickup={x=-4518.4,y=2652.5,z=15.1}
        j.spot={x=-4519.2,y=2655.0,z=15.1}
    elseif mode=="gellhorn unverified" then j.spotReached=false end
    local at={x=j.spot.x,y=j.spot.y-60,z=j.spot.z}
    loaded.vise_helpers.entity_coords=function() return true,j.spot.x,j.spot.y,j.spot.z end
    init(mode)
    local chosen
    for _=1,90 do
        U.clock+=.1
        party.tick(j,if j.party and j.party.stage==6 then j.spot else at,true,.1,function(p) chosen=p.spot return true end,noop,noop)
        if chosen or j.party.failed then break end
    end
    if mode=="gellhorn blocked" or mode=="gellhorn failed" or mode=="gellhorn unverified" then
        check(not chosen and j.party.failed=="No safe second spot" and queries==2,"fail closed "..mode)
        check(j.party.waited<=5,"five-second limit")
    else
        local secondSide=mode=="gellhorn replay"
        check(chosen and queries==(if secondSide then 2 else 1) and probes==queries,"recovered "..mode)
        local dx,dy=j.spot.x-j.pickup.x,j.spot.y-j.pickup.y
        local tx,ty=chosen.x-j.spot.x,chosen.y-j.spot.y
        check(math.abs(dx*tx+dy*ty)<.001 and math.abs(U.distance(chosen,j.spot)-1.5)<.001,"perpendicular to kerb approach")
        check(if secondSide then tx<0 else tx>0,"side of pavement")
        check(math.abs(chosen.z-j.spot.z)<.001,"measured Z")
    end
    party.close(j)
    U.clock,loaded.vise_helpers.entity_coords=before,coords
end

local function begin(mode,startingX)
    init(mode)
    local j=startGroup(nil)
    if startingX then x=startingX speed=9 end
    runUntil(function() return j.party~=nil end,"lead created",15)
    j.spotReached=true
    table.clear(lines)
    return j
end
local function singleReceipt(j)
    local initial=credits
    check(j.reduced and j.record.row.riders==1 and #entered==1 and not j.both,"single rider")
    check(lines["Rider 2 unavailable"] and lines["One rider, original fare kept"],"one-rider notice visible")
    for pos=200,2100,100 do x=pos frame() end
    check(j.phase=="leave" and j.record.row.gross==21 and credits==initial+1,"one unchanged fare")
    frame()
    check(not Ride.on_ride() and releases.A==1 and not releases.B and not Pay.finish(j.ticket,cab,0,j.record,true),"single cleanup and idempotence")
end

for _,mode in {"pavement","beside","other side","positive blocked","snapped","approach"} do
    local j=begin(mode)
    if mode=="approach" then
        x=-76
        for _=1,60 do frame() end
        check(queries==0 and probes==0 and not j.reduced,"no distant or premature fallback")
        x=-75
        runUntil(function() return #requested==2 end,"before parking",25)
        check(queries==1 and #entered==0,"nearby recovery while approaching")
        x=100
    elseif mode=="beside" then leadX=100.7 end
    runUntil(function() return j.phase=="ride" end,"recovered "..mode,80)
    check(j.both and #requested==2 and #entered==2 and entered[1].seat~=entered[2].seat,"pair "..mode)
    local q=requested[2]
    local other=mode=="other side" or mode=="positive blocked" or mode=="beside"
    check(probes==(if other then 2 else 1) and groundCalls>=probes and groundCalls<=probes+1,"bounded probes")
    check(queries==probes,"Walk required even for pavement match")
    check(q.x==100+(if other or mode=="beside" then -1.5 else 1.5) and q.y==0 and math.abs(q.z-.1)<.001,"side and ground")
    deliver(j)
end

for _,mode in {"unknown","roof","road","indoors","lookup fail","traffic","prop","scan error","disconnected","detour","off target"} do
    local j=begin(mode)
    local t=U.clock
    runUntil(function() return j.reduced end,"reject "..mode,55)
    check(probes==2 and queries==2 and #requested==1 and j.record.row.boardIssue=="No safe second spot","no unsafe creation "..mode)
    check(U.clock-t<=5.1 and drops==0,"bounded wait "..mode)
    runUntil(function() return j.phase=="ride" end,"continue "..mode,15)
    singleReceipt(j)
end
do
    -- Keep the verified point available until the early approach has a
    -- chance to clear it. Never auto-depart without the real passenger.
    local j=begin("indoors",22)
    local initial=credits
    runUntil(function() return j.party.stage==6 end,"last chance on approach",35)
    check(not j.reduced and not j.party.started and #entered==0 and j.party.waited==0 and credits==initial,"driver still moving")
    for _=1,35 do frame() end
    check(#requested==1 and probes==2 and queries==2 and #entered==0,"no retries after both spots rejected")
    x=100 speed=0 block="A"
    runUntil(function() return #entered==1 end,"one boarding task",8)
    for _=1,61 do frame() end
    check(not j.boarded and j.phase=="wait" and credits==initial,"no invented passenger after five seconds")
    occupants[entered[1].seat]="A" seatOf.A=entered[1].seat
    runUntil(function() return j.phase=="ride" end,"depart immediately after seating",9)
    singleReceipt(j)
end
do
    -- A confirmed second rider always gets the existing boarding window.
    local ofModel=loaded["rydeme/passengers/peds"].of_model
    local j=begin("late lookup")
    loaded["rydeme/passengers/peds"].of_model=function() return {"A"} end
    runUntil(function() return j.party.waited>=4.6 end,"just before deadline",50)
    loaded["rydeme/passengers/peds"].of_model=ofModel
    block="B"
    runUntil(function() return #entered==2 end,"late lookup found",10)
    for _=1,65 do frame() end
    check(not j.reduced and j.boarded and j.phase=="wait","real rider still boarding")
    occupants[entered[2].seat]="B" seatOf.B=entered[2].seat
    runUntil(function() return j.phase=="ride" end,"late pair recovered",12)
    check(j.both and #requested==2 and not j.record.row.boardIssue,"two confirmed riders")
    deliver(j)
end
do
    local j=begin("pending")
    local t=U.clock
    runUntil(function() return j.reduced end,"cap pending lookups",55)
    check(U.clock-t<=5.1 and drops==2 and #requested==1,"bounded pending paths, both released")
    check(j.record.row.boardIssue=="No safe second spot","paths exhausted")
    runUntil(function() return j.phase=="ride" end,"depart after timeout",15)
    singleReceipt(j)
end
do
    local j=begin("refused")
    denySpawn=true
    runUntil(function() return j.phase=="ride" end,"creation refusal",80)
    check(#requested==3 and queries==2 and j.reduced and #entered==1,"only two requests for second ped")
    singleReceipt(j)
end
do
    local ofModel=loaded["rydeme/passengers/peds"].of_model
    local j=begin("slow create")
    loaded["rydeme/passengers/peds"].of_model=function() return {"A"} end
    runUntil(function() return j.party.phase=="find" end,"queued lookup",40)
    speed=4
    for _=1,10 do frame() end
    local held=j.party.waited
    for _=1,10 do frame() end
    check(not j.reduced and j.party.waited==held,"pause missing timer while moving")
    speed=0
    runUntil(function() return j.phase=="ride" end,"bounded delayed creation",70)
    check(j.record.row.boardIssue=="Rider 2 spawn timeout" and #requested==2,"no duplicate request on timeout")
    check(lines["Waiting for rider 2, 5s left"] and lines["Waiting for rider 2, 1s left"],"visible countdown")
    loaded["rydeme/passengers/peds"].of_model=ofModel
    singleReceipt(j)
    -- The synthetic world has just one donor model. A late creation must
    -- remain quarantined until the next independent world starts.
    local pilot=require("rydeme/passengers/pilot")
    check(pilot.blocked("human"),"M6 timeout quarantine")
    pilot.reset(nil)
    check(not pilot.blocked("human"),"world change retires quarantine")
end
-- Run each fallback through the real request, discovery, boarding, trip,
-- settlement, duplicate rejection and release handlers, including a moving
-- first rider. Only scenario/object replies and the actors are simulated.
do
    local previous,valid=vise.native.call,vise.native.handle_valid
    local doors=loaded["rydeme/locations/doors"]
    local objects,dimensions,offset=doors.objects,doors.dimensions,doors.offset
    vise.native.handle_valid=function(h) return h=="stand" end
    doors.objects=function(_,_,limit)
        check(limit==12,"bounded environmental collection")
        return if scenario=="group prop" then {"post"} else {}
    end
    doors.dimensions=function() return {-.2,-.2,0,.2,.2,3} end
    doors.offset=function() return {x=100,y=5,z=0} end
    vise.native.call=function(n,s,a,b,c,d,...)
        if n=="TASK::FIND_SCENARIO_OF_TYPE_HASH" then
            return if scenario=="group point" then "stand" else "invalid"
        elseif n=="TASK::DOES_SCENARIO_POINT_EXIST" then return true
        elseif n=="TASK::_IS_SCENARIO_OCCUPIED" then return false
        elseif n=="TASK::_SCENARIO_POINT_GET_COORDS" then return 100,3,0
        elseif n=="ENTITY::IS_ENTITY_AN_OBJECT" then return a=="post"
        elseif n=="ENTITY::IS_ENTITY_ATTACHED" or n=="OBJECT::_IS_PROP_A_DOOR" then return false
        elseif n=="ENTITY::GET_ENTITY_SPEED" and a=="post" then return 0
        elseif n=="PATH::IS_POINT_ON_ROAD" then return math.abs(a-100)>1 end
        return previous(n,s,a,b,c,d,...)
    end
    for _,mode in {"group point","group prop","group original"} do
        local j=begin(mode,22)
        local selected=if mode=="group point" then "activity point" elseif mode=="group prop" then "environmental object" else "original waiting point"
        if mode=="group original" then
            runUntil(function() return j.party.stage==6 end,"await early approach",30)
            check(#requested==1 and not j.reduced,"do not stack riders")
            x=84
            runUntil(function() return j.walking end,"first rider starts approaching",10)
            leadX=98
        end
        runUntil(function() return j.party.fare=="B" end,"second rider via "..mode,40)
        check(#requested==2 and #entered==0 and not j.reduced,"two on approach / "..mode)
        local q=requested[2]
        check(q.x==100 and math.abs(q.z-.1)<.001,"validated ground / "..mode)
        if mode=="group point" then check(q.y==3,"standing point")
        elseif mode=="group prop" then check(q.y>3 and q.y<4,"next to post")
        else check(q.y==0 and leadX==98,"original point vacated") end
        check(string.find(table.concat(logs," | "),selected..": spawn confirmed",1,true),"correct diagnostic / "..mode)
        x=100 speed=0
        runUntil(function() return j.phase=="ride" end,"two boarding / "..mode,30)
        check(j.both and #entered==2 and entered[1].seat~=entered[2].seat and entered[1].seat>=0 and entered[2].seat>=0,"distinct passenger seats")
        check(not j.record.row.boardIssue and j.record.row.riders==2,"paired ride history")
        deliver(j)
    end
    doors.objects,doors.dimensions,doors.offset=objects,dimensions,offset
    vise.native.call,vise.native.handle_valid=previous,valid
end
-- At the old failure point the lead was still putting a phone away.
-- Hold their exit for 1.2 or 2.5 seconds, then board while rider 2 is
-- unresolved. Keep the booked ticket and check ownership of both seats.
do
    local raw,originalUnwait,scan=vise.native.call,loaded["rydeme/passengers/fare"].unwait,loaded["rydeme/passengers/peds"].scan
    local survey=loaded["rydeme/passengers/clear"].stands_on
    for _,mode in {"slow phone","occupied seat","vehicle in way","brief crowd","lead not moving","cancel waiting","late handle"} do
        local j=begin("late original",22)
        local before=credits
        local visits,surveys=0,0
        loaded["rydeme/passengers/clear"].stands_on=function(q) surveys+=1 return survey(q) end
        local since=nil
        local function elapsed() return if since then U.clock-since else 0 end
        vise.native.call=function(n,s,a,b,c,d,...)
            if n=="PATH::IS_POINT_ON_ROAD" then return math.abs(a-100)>1 end
            return raw(n,s,a,b,c,d,...)
        end
        loaded["rydeme/passengers/fare"].unwait=function(ped)
            if ped~="A" then return true end
            since=since or U.clock
            return elapsed()>=(if mode=="slow phone" then 2.5 else 1.2)
        end
        loaded["rydeme/passengers/peds"].scan=function(_,_,_,_,kind)
            visits+=1
            local blocked=(mode=="vehicle in way" and kind==2) or
                (mode=="brief crowd" and kind==1 and elapsed()<3)
            return {size=if blocked then 1 else 0}
        end
        runUntil(function() return j.party.awaitingLead end,"waiting for first position",35)
        check(not j.reduced and #entered==0 and j.party.waited==0 and #requested==1,"still moving on approach")
        if mode=="lead not moving" then block="A" end
        x=94 speed=0
        runUntil(function() return #entered==1 end,"lead starts independently "..mode,36)
        check(not j.reduced and #requested==1 and j.party.lateSeat~=nil and j.seat~=j.party.lateSeat,"hold second seat "..mode)
        check(credits==before and entered[1].name=="A" and entered[1].seat>=0,"no premature settlement or driver seat")
        if mode=="occupied seat" then occupants[j.party.lateSeat]="visitor" end
        if mode=="cancel waiting" then
            check(Ride.driverCancel(j) and releases.A==1 and not releases.B and credits==before,"cancel sequential pickup")
        elseif mode=="lead not moving" or mode=="vehicle in way" then
            runUntil(function() return j.reduced end,"hold for full five seconds "..mode,45)
            check(#requested==1 and elapsed()>=4.8 and elapsed()<=5.2,"no stack or early downgrade "..mode)
            if mode=="lead not moving" then
                check(j.phase=="wait" and not j.boarded,"still need one real rider")
                occupants[j.seat]="A" seatOf.A=j.seat
            end
            runUntil(function() return j.phase=="ride" end,"finish after timeout "..mode,9)
            singleReceipt(j)
        else
            local ofModel=loaded["rydeme/passengers/peds"].of_model
            if mode=="late handle" then
                loaded["rydeme/passengers/peds"].of_model=function() return {"A"} end
                runUntil(function() return j.party.waited>=4.6 end,"entered within lookup window",40)
                check(j.boarded and not j.reduced and #requested==2 and #entered==1,"lead held during queued request")
                loaded["rydeme/passengers/peds"].of_model=ofModel
                block="B"
            end
            runUntil(function() return #entered==2 end,"late rider enters "..mode,38)
            check(#requested==2 and requested[2].x==100 and requested[2].y==0,"exact vacated point")
            check(entered[2].name=="B" and entered[2].seat~=j.seat and entered[2].seat>=0,"late reserved passenger seat")
            if mode=="occupied seat" then
                check(occupants[1]=="visitor" and entered[2].seat==0,"lost reservation preserves bystander")
            elseif mode=="brief crowd" then
                check(elapsed()>=3 and visits<30,"bounded clearance rechecks")
            elseif mode=="late handle" then
                for _=1,220 do frame() end
                check(not j.reduced and j.phase=="wait","retain 25 seconds for a real late arrival")
                occupants[entered[2].seat]="B" seatOf.B=entered[2].seat
            end
            runUntil(function() return j.phase=="ride" end,"complete pair "..mode,10)
            check(not j.reduced and j.both and j.record.row.riders==2 and credits==before,"unmodified party and payment")
            deliver(j)
        end
        if mode=="vehicle in way" then check(surveys==1,"no repeated survey of blocked spot") end
        loaded["rydeme/passengers/clear"].stands_on=survey
        vise.native.call=raw
        loaded["rydeme/passengers/fare"].unwait,loaded["rydeme/passengers/peds"].scan=originalUnwait,scan
    end
end
for _,mode in {"cancel","unload"} do
    local j=begin(mode)
    runUntil(function() return queries==1 end,"pending request",55)
    local before=credits
    if mode=="cancel" then check(Ride.driverCancel(j),"cancel during query") else unload("test") end
    check(drops==1 and releases.A==1 and #requested==1 and credits==before,"cleanup "..mode)
end
print("Second rider placement checks",checks)
