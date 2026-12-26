-- Session 49, Shopping Group #7. Synthetic geometry and events at 10 Hz.
-- Keep the real party, walk, door, seat availability and confirmation logic.
local Walk=loaders["rydeme/passengers/walk"]()
loaded["rydeme/passengers/walk"]=Walk
local Board=loaders["rydeme/passengers/boarding"]()
loaded["rydeme/passengers/boarding"]=Board
local Party=loaders["rydeme/rides/party"]()
local original=vise.native.call
local assigned={A=2,B=0,C=1}

loaded["rydeme/locations/doors"].offset=function(_,r,f,z) return {x=x+r,y=f,z=z} end

local function replay(name)
    table.clear(seatOf)
    table.clear(occupants)
    table.clear(releases)
    Walk.forget_world()
    x=100
    local pos,entered,goals={},{},{}
    local t,moving,calls,total,peak=0,false,0,0,0
    local missed,first,secondFailure=0,nil,nil
    local explicit,stalls=0,0
    local tickWalk=Walk.tick
    Walk.tick=function(ped,...)
        local state,nav,noRoute=tickWalk(ped,...)
        if ped=="A" and state=="stuck" then
            if noRoute==true then explicit+=1 end
            if name=="stall" then stalls+=1 else
                missed+=1
                if missed==1 then first=t elseif missed==2 then secondFailure=t end
            end
        end
        return state,nav,noRoute
    end
    loaded.vise_helpers.entity_coords=function(ped)
        local q=pos[ped]
        if q and not seatOf[ped] then return true,q.x,q.y,0 end
        return true,x,0,0
    end
    vise.native.call=function(n,s,a,b,c,d,...)
        calls+=1
        if n=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,1,0 end
        if n=="ENTITY::GET_ENTITY_SPEED" and a==cab then return if moving then 2 else 0 end
        if name=="animating" and n=="PED::IS_PED_IN_VEHICLE" and a=="A" and t>=110 then return true end
        if n=="TASK::TASK_FOLLOW_NAV_MESH_TO_COORD" and a=="A" and t>=0 then
            table.insert(goals,{x=buffer.readf32(b,8),y=buffer.readf32(b,12),at=t})
        elseif n=="TASK::GET_NAVMESH_ROUTE_RESULT" then
            if a~="A" and name~="empty" then return 1 end
            if name=="stall" then return 1 end
            if name=="transient" then return if t>=36 and t<=40 then 2 else 1 end
            if name=="redirect" and t>=80 then return 1 end
            -- Require one uninterrupted second of native result 2.
            if name=="rolling" then
                return if (t>=36 and t<=44) or (t>=170 and t<=178) or (t>=272 and t<=280) then 2 else 1
            end
            return if t>=36 and (name~="retry" or t<=44) then 2 else 1
        elseif n=="TASK::TASK_ENTER_VEHICLE" then
            -- Schedule occupancy independently of the entry command.
            table.insert(entered,{ped=a,seat=d,at=t,moving=moving})
            return
        end
        return original(n,s,a,b,c,d,...)
    end
    local doors={}
    for ped,index in assigned do doors[ped]=Board.groupDoor(cab,index).goal end
    local function placeRider(ped,short)
        local q=doors[ped]
        pos[ped]={x=x+q.r+(if q.r<0 then -short else short),y=q.f}
    end
    placeRider("A",5.6)
    placeRider("B",if name=="empty" then 5 else 0)
    placeRider("C",if name=="empty" or name=="walking" then 5 else 0)
    local ticket={id=7}
    local function rider(ped,i)
        return {ticket=ticket,cab=cab,fare=ped,ordinal=i}
    end
    local j,p,third=rider("A",1),rider("B",2),rider("C",3)
    j.info={kind="Group",purpose="Shopping",pax=3}
    j.pickup,j.spot,j.party=pickup,pickup,p
    p.members={j,p,third}
    local result
    for step=-2,310 do
        t=step
        -- Keep the 5 Hz polling boundary deterministic despite floating point rounding.
        U.clock=1+step*0.10000001
        moving=t<0 or name=="rolling" and ((t>=102 and t<122) or (t>=182 and t<208))
        x=if t<0 then 92 elseif name~="rolling" or t<122 then 100 elseif t<208 then 102 else 104
        if name=="rolling" then
            placeRider("A",if t<122 then 5.6 elseif t<208 then 5.5 else 6.6)
        elseif name=="retry" and t>=36 then
            -- Shift below the ordinary 1.5 m redirect threshold. A retry must
            -- use current geometry even when the reservation has not changed.
            x=100.75
            if t==60 then placeRider("A",0) end
        elseif name=="occupied" and t==44 then occupants[2]="visitor"
        elseif name=="later occupant" and t==90 then occupants[2]="visitor"
        elseif name=="transient" and t==46 then placeRider("A",0)
        elseif name=="redirect" and t>=80 then
            x=102
            placeRider("A",math.max(0,4-(t-80)/20))
        elseif name=="walking" then placeRider("C",math.max(0,5-t/32)) end
        for _,e in entered do
            local at=if e.ped=="B" then 38 elseif e.ped=="A" then 70
                elseif name=="entering" or name=="walking" then 180 else 99
            if t>=at then occupants[e.seat],seatOf[e.ped]=e.ped,e.seat end
        end
        if name=="animating" and t>=150 then seatOf.A,occupants[2]=2,"A" end
        calls=0
        result=Party.tick(j,{x=x,y=0,z=0},true,0.1,noop,noop,noop)
        peak=math.max(peak,calls)
        total+=calls
        if t==-2 then check(j.walking and j.meetGoal,"early approach") end
        if t==0 then
            check(result=="start" and j.seat==2 and p.seat==0 and third.seat==1,"reserved 2,0,1")
        elseif result then break end
    end
    Walk.tick=tickWalk
    vise.native.call=original
    local parked=math.floor((p.elapsed or 0)*10+0.5)
    print(string.format("Group #7 %s %s wall=%.1f stopped=%.1f calls=%d peak=%d noRoute=%d",
        name,tostring(result),t/10,parked/10,total,peak,missed))
    local seen={}
    for _,e in entered do
        check(not e.moving and e.seat==assigned[e.ped] and not seen[e.ped],"one parked entry per reserved seat")
        seen[e.ped]=true
    end
    local n=if result=="ready" then Party.finish(j) else 0
    if n==2 then
        check(j.fare=="B" and j.first=="C" and releases.A==1 and not releases.B and not releases.C,
            "retain only both confirmed riders and release failed lead once")
    end
    if name=="occupied" or name=="later occupant" then check(occupants[2]=="visitor","bystander kept seat") end
    return {status=result,n=n,t=t,parked=parked,missed=missed,first=first,second=secondFailure,
        explicit=explicit,stalls=stalls,goals=goals,entered=seen}
end

local scenarios={"rolling","stationary","retry","stall","empty","walking","entering","transient","occupied","later occupant","redirect","animating"}
-- Expectations
for _,name in scenarios do
    local r=replay(name)
    check(r.explicit==r.missed,"only no route is signalled explicitly: "..name)
    if name=="retry" then
        check(r.n==3 and r.t==100 and r.entered.A and r.missed==1,"failed walk recovers at same door")
        check(#r.goals==2 and math.abs(r.goals[2].x-r.goals[1].x-0.75)<0.001,"fresh same-seat door goal")
    elseif name=="transient" then
        check(r.n==3 and r.missed==0 and #r.goals==1,"short interruption is not a failed route")
    elseif name=="occupied" or name=="later occupant" then
        check(r.n==2 and r.parked==250 and not r.entered.A,"seat loss protects full allowance")
    elseif name=="animating" then
        check(r.n==3 and r.t==150 and not r.entered.A,"retain native entry after the second failed route")
    elseif name=="redirect" then
        check(r.n==3 and r.parked>120 and r.entered.A and r.missed==2,"live redirect cancels early departure")
    elseif name=="empty" then
        check(r.status=="blocked" and r.parked==250 and not next(r.entered),"no partial deadline without a seated rider")
    elseif name=="stall" then
        check(r.n==2 and r.parked==250 and r.stalls==1,"ordinary nav stall retains full recovery time")
    elseif name=="walking" or name=="entering" then
        check(r.n==2 and r.t==180 and r.entered.C,"protect active "..name.." rider")
    elseif name=="stationary" then
        check(r.n==2 and r.parked==120 and r.missed==2 and r.first==44 and r.second==54,
            "second no route permits partial pickup after twelve seconds stopped")
        check(#r.goals==2 and r.goals[2].at==44 and not r.entered.A,"one immediate retry, no forced entry")
    else
        check(r.n==2 and r.first==44 and r.second==178 and r.t==178 and r.parked==158,
            "rolling pickup waits for second explicit failure and excludes motion")
    end
end
