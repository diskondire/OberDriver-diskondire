local cfg=require("rdyeme_config")
cfg.groups.weights.Economy={0,100,0}
loaded.rdyeme_board.groupRoute=function() return {{x=100,y=0,z=0}} end
loaded.rdyeme_board.atDoor=yes
loaded.rdyeme_walk.start=yes
loaded.rdyeme_walk.tick=function() return "there" end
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
    check(lines["Economy / 2 PAX"] and lines["Group booking / 1 pickup"],"booking HUD")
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
end

-- Control only environmental answers. The real group spawn/lookup and ride run.
local nav=loaded.rdyeme_nav
local scenario,probes,queries,drops,goal,base,groundCalls
local call=vise.native.call
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
        check(s=="v3,buf,buf->b" and buffer.len(d)==4 and buffer.len((...))==16,"VISE ground signature")
        groundCalls+=1
        if scenario=="unknown" then return false end
        buffer.writef32(d,0,if scenario=="roof" then 6 elseif scenario=="pawn" then 4.8 else 0.1)
        return true
    elseif n=="PATH::IS_POINT_ON_ROAD" then return scenario=="road"
    elseif n=="INTERIOR::GET_INTERIOR_AT_COORDS" then return if scenario=="indoors" then 15 else 0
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
    if scenario=="vacated" or scenario=="disconnected" then return "nopath" end
    if scenario=="off target" then goal.x+=3 end
    return "found",{points={base,goal},length=if scenario=="detour" then 50 else 3}
end
nav.drop=function(id)
    if id~=nil then
        check(id==queries-1,"released correct request")
        drops+=1
    end
end
loaded.rdyeme_clear.stands_on=function() return if scenario=="prop" then "crate" else nil end
loaded.rdyeme_peds.scan=function(_,_,_,_,kind)
    if scenario=="scan error" then return {size=0,err="unknown"} end
    local taken=(scenario=="traffic" and kind==2) or (scenario=="other side" and queries==1 and kind==1)
    return {size=if taken then 1 else 0}
end
local function begin(mode)
    scenario,probes,queries,drops,leadX,groundCalls=mode,0,0,0,100,0
    local j=startGroup(nil)
    runUntil(function() return #roster==1 end,"lead created",15)
    j.spotReached=true
    Pick.pavement=function(q)
        probes+=1
        q.z=if mode=="slope" then 1.8 else 8
        return q
    end
    return j
end

-- Recorded pickup / waiting point, synthetic pavement failures and walk answers.
-- This checks the tangent on a diagonal kerb, not the game's actual collision map.
do
    local before,coords=U.clock,loaded.vise_helpers.entity_coords
    local party=require("rdyeme_party")
    local j={pickup={x=-6327.2,y=3368.2,z=4.8},spot={x=-6329.6,y=3367.1,z=4.8},
        fare="A",cab=cab,ticket={id=1},info={kind="Group"},spotReached=true}
    local at={x=-6327.2,y=3300,z=4.8}
    loaded.vise_helpers.entity_coords=function() return true,j.spot.x,j.spot.y,j.spot.z end
    scenario,queries,groundCalls="pawn",0,0
    Pick.pavement=function(q) q.z=0 return q end
    local chosen
    for _=1,40 do
        U.clock+=.1
        party.tick(j,at,true,.1,function(p) chosen=p.spot return true end,noop,noop)
        if chosen then break end
    end
    check(chosen and queries==1 and j.party.rejects.height==4,"Pawn & Gun synthetic recovery")
    check(math.abs(U.distance(chosen,j.spot)-2)<.001,"two metres from rider")
    check(math.abs((chosen.x-j.spot.x)*2.4+(chosen.y-j.spot.y)*1.1)<.001,"beside, not towards road")
    party.close(j)
    U.clock,loaded.vise_helpers.entity_coords=before,coords
end
for _,mode in {"slope","beside","other side","vacated","approach"} do
    local j=begin(mode)
    if mode=="approach" then
        x=-50
        runUntil(function() return probes==16 end,"distant pavement",65)
        for _=1,5 do frame() end
        check(queries==0 and probes==16,"no distant mesh requests")
        x=20
        runUntil(function() return #requested==2 end,"before parking",25)
        check(queries==1 and #entered==0,"nearby recovery while approaching")
        x=100
    elseif mode=="vacated" then
        runUntil(function() return j.party and j.party.awaitStop end,"waiting for stop",100)
        leadX=104
    elseif mode=="beside" then leadX=100.7 end
    runUntil(function() return j.phase=="ride" end,"recovered "..mode,120)
    check(j.both and #requested==2 and #entered==2 and entered[1].seat~=entered[2].seat,"pair "..mode)
    local q=requested[2]
    if mode=="slope" then
        check(queries==0 and probes==1 and groundCalls==0,"fast path")
    elseif mode=="approach" then
        check(queries==1 and probes==16 and groundCalls==1,"pre-arrival recovery")
    elseif mode=="vacated" then
        check(probes==32 and q.x==100 and queries==2 and groundCalls==1,"safe reuse")
    else
        check(queries==(if mode=="beside" then 1 else 2) and probes==4,"local path before wide search")
        check(math.abs(q.x-leadX-(if mode=="beside" then 2 else -2))<0.01 and math.abs(q.z-.1)<.001,"side and ground")
    end
    deliver(j)
end
for _,mode in {"unknown","roof","road","indoors","traffic","prop","scan error","disconnected","detour","off target","pending"} do
    local j=begin(mode)
    runUntil(function() return j.phase=="ride" end,"unsafe "..mode,420)
    check(probes==32 and queries==2 and #requested==1 and j.reduced and #entered==1,"no unsafe creation "..mode)
    check(drops==(if mode=="pending" then 2 else 0),"no leaked request "..mode)
    for pos=200,2100,100 do x=pos frame() end
    frame()
end
do
    local j=begin("refused")
    denySpawn=true
    runUntil(function() return j.phase=="ride" end,"creation refusal",420)
    check(#requested==3 and queries==2 and j.reduced and #entered==1,"only two requests for second ped")
    for pos=200,2100,100 do x=pos frame() end
    frame()
end
for _,mode in {"cancel","unload"} do
    local j=begin(mode)
    runUntil(function() return queries==1 end,"pending request",55)
    local before=credits
    if mode=="cancel" then check(Ride.driverCancel(j),"cancel during query") else unload("test") end
    check(drops==1 and releases.A==1 and #requested==1 and credits==before,"cleanup "..mode)
end
print("Second rider placement checks",checks)
