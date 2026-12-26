-- Run real group offers through the dispatcher with asynchronous seat changes.
-- The simulated game does not grant seats automatically when a task is issued.
local cfg=require("rydeme/core/config")
cfg.groups.weights.Economy={0,100,0}
Pick.pavement=function(q) return q end
model,class=xl,2
local profiles=require("rydeme/career/profiles")
local value=profiles.value
profiles.value=function(k) return if k==4 then "Economy" else value(k) end
local original=vise.native.call
local board=loaders["rydeme/passengers/boarding"]()
loaded["rydeme/passengers/boarding"].groupRoute=board.groupRoute
loaded["rydeme/passengers/boarding"].atDoor=board.atDoor
loaded["rydeme/passengers/boarding"].seen_from=board.seen_from
loaded["rydeme/passengers/boarding"].groupDoor=board.groupDoor
loaded["rydeme/passengers/boarding"].groupDistance=board.groupDistance
local positions,paths,goals,orders={},{},{},{}
local heading=1
local stuck=nil
local speed=0
local hold=false
loaded["rydeme/locations/doors"].offset=function(_,r,f,z) return {x=x+r*heading,y=f*heading,z=z} end
loaded.vise_helpers.entity_coords=function(p)
    local q=positions[p]
    if q and not seatOf[p] then return true,q.x,q.y,0 end
    return true,x,0,0
end
loaded["rydeme/passengers/walk"].start=function(p,q)
    table.insert(paths[p],q)
    goals[p]=q
    return true
end
loaded["rydeme/passengers/walk"].tick=function(p)
    if hold then return "walking" end
    if p==stuck then return "stuck" end
    positions[p]=goals[p]
    if heading<0 and math.abs(positions[p].y)<2 then positions[p].y+=0.9 end
    return "there"
end
vise.native.call=function(n,s,a,b,c,d,...)
    if n=="ENTITY::GET_ENTITY_SPEED" and a==cab then return speed end
    if n=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,heading,0 end
    if n=="TASK::TASK_ENTER_VEHICLE" then
        table.insert(orders,{ped=a,seat=d,correct=board.atDoor(cab,a,d)})
    end
    return original(n,s,a,b,c,d,...)
end
local count=0
for _,h in {1,-1} do
    heading=h
    for _,side in {-1,1} do
        for _,case in {"rear","front","blocked","moved","late occupant"} do
            ready()
            take()
            x=100
            local j=Ride.trip()
            positions={A={x=x+side*h*4,y=h*2},B={x=x+side*h*5,y=-h*2}}
            paths,orders,goals={A={},B={}},{},{}
            stuck=if case=="blocked" then "A" else nil
            if case=="front" then occupants[2]="visitor" end
            runUntil(function() return j.party and j.party.started end,"walks",60)
            check(#orders==0 and goals.A and goals.B,"reserve before entering")
            local reserved={A=j.seat,B=j.party.seat}
            if case=="late occupant" then occupants[j.seat]="visitor" end
            if case=="moved" then
                local rider=if #j.path==1 then "A" else "B"
                goals[rider]={x=x-side*h*2,y=0,z=0}
            end
            runUntil(function() return j.phase=="ride" end,"route",330)
            local pair=case=="rear" or case=="front" or case=="moved"
            if case=="moved" then
                local rerouted=if j.doorRetry then paths.A else paths.B
                check(#rerouted==4 and rerouted[2].y*h < -3 and rerouted[3].y*h < -3,"retry crosses behind cab")
            end
            check(#orders==(if pair then 2 else 1),"entry count "..case)
            for _,o in orders do
                check(o.correct and o.seat==reserved[o.ped] and o.seat>=0,"door and reservation")
                if (o.seat==1 and side==1) or (o.seat~=1 and side==-1) then
                    local path=paths[o.ped]
                    check(#path==3 and path[1].y*h < -3 and path[2].y*h < -3,"cross behind")
                end
            end
            if case=="front" then check(seatOf.A==0 or seatOf.B==0,"front right used") end
            if case=="rear" then check(occupants[0]==nil,"both rear seats preferred") end
            if not pair then check(j.reduced and j.record.row.boardSeconds>=25,"fallback") end
            for pos=200,2100,100 do x=pos frame() end
            frame()
            count+=1
            check(credits==count and releases.A==1 and releases.B==1,"one payment and cleanup")
        end
    end
end
print("Door routing pickups",count,checks)

for _,mode in {"direct","rolling","early handoff","too fast","too far"} do
    ready()
    take()
    x=100
    local j=Ride.trip()
    paths,orders,goals={A={},B={}},{},{}
    stuck=nil
    heading=1
    hold=true
    local function nearDoors()
        positions={A={x=98.2,y=-1},B={x=101.8,y=-1}}
    end
    local dist=if mode=="too far" then 27 else 12
    positions={A={x=100-dist,y=-1},B={x=100+dist,y=-1}}
    if mode=="direct" then nearDoors() end
    speed=if mode=="too fast" then 11 elseif mode=="direct" or mode=="early handoff" then 0 else 4
    runUntil(function() return j.party and j.party.fare end,"second ready",60)
    if speed>0 then
        for _=1,8 do frame() end
        check(#orders==0 and not j.party.started,"never enter while rolling")
        local walks=if mode=="rolling" then 1 else 0
        check(#paths.A==walks and #paths.B==walks,"approach gate "..mode)
        speed=0
        nearDoors()
    end
    runUntil(function() return j.party and j.party.started end,"start pickup",20)
    if mode=="early handoff" then
        check(#orders==0,"cannot skip a distant walk")
        nearDoors()
    else check(#orders==2,"direct on arrival "..mode) end
    runUntil(function() return j.phase=="ride" end,"enter without finishing walk",30)
    check(#orders==2 and orders[1].correct and orders[2].correct,"correct doors "..mode)
    for pos=200,2100,100 do x=pos frame() end
    frame()
    count+=1
    check(credits==count,"one payout")
end
print("Total door pickups with approach checks",count,checks)

do
    local cars=require("rydeme/vehicles/cabs")
    local reach=cars.frontReach
    cars.frontReach=function() return 1.6 end
    heading=1
    local door=board.groupDoor(cab,0)
    check(door.precise and door.goal.r==1.6,"target cached front entry")
    positions.probe={x=x+1.6,y=door.goal.f-0.85}
    check(not board.atDoor(cab,"probe",0),"keep walking past the pillar")
    positions.probe.y=door.goal.f-0.3
    check(board.atDoor(cab,"probe",0),"hand off near front entry")
    check(board.groupDistance({r=1.6,f=door.goal.f},door)==0,"already at door")
    positions.probe={x=x-3,y=0}
    local start=board.seen_from(cab,positions.probe)
    local path=board.groupRoute(cab,"probe",0)
    local actual=0
    local prev=positions.probe
    for _,pt in path do actual+=U.distance(prev,pt) prev=pt end
    check(#path==3 and math.abs(board.groupDistance(start,door)-actual)<0.001,"cost follows actual walk")
    cars.frontReach=reach
    local offset=cars.doorOffset
    cars.doorOffset=function() return -0.10 end
    local rear=board.groupDoor(cab,2)
    positions.probe={x=x+rear.goal.r,y=rear.goal.f+0.5}
    check(board.atDoor(cab,"probe",2),"short rear offset stays behind pillar over full completion radius")
    cars.doorOffset=offset
    print("Door geometry and routing checks",checks)
end
