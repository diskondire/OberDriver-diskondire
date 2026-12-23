--!nonstrict
-- Two riders at one stop. Only the parent job owns a ticket, quote and receipt.
local U=require("rydeme/core/util")
local C=require("rydeme/core/config").groups
local Group=require("rydeme/dispatch/group")
local Cabs=require("rydeme/vehicles/cabs")
local Board=require("rydeme/passengers/boarding")
local Fare=require("rydeme/passengers/fare")
local Walk=require("rydeme/passengers/walk")
local Journal=require("rydeme/notifications/journal")
local Spawn=require("rydeme/passengers/spawn")
local SPAWN_WAIT=Spawn.wait
local Party={}

function Party.release(ped,cab)
    if not ped then return end
    Board.forget(ped)
    Walk.forget(ped)
    if U.exists(ped) then
        U.call("TASK::CLEAR_PED_TASKS","h,b->",ped,false)
        Fare.release(ped,if U.exists(cab) then cab else nil,nil,nil,nil,nil,true)
    else Fare.lost(ped) end
end

function Party.close(j)
    if j.party then
        Spawn.close(j.party)
        local b=j.party.fare
        if b and b~=j.fare and b~=j.first then Party.release(b,j.cab) end
        j.party=nil
    end
end

local function stopWalk(r)
    if r.walking then
        Walk.forget(r.fare)
        U.call("TASK::CLEAR_PED_TASKS","h,b->",r.fare,false)
        r.walking=false
    end
    return Fare.unwait(r.fare)
end

local function walking(r,dt)
    if r.walking and Walk.tick(r.fare,dt)~="walking" then
        r.walking=false
        Walk.forget(r.fare)
        if r.meetGoal then
            -- Do not restart a phone scenario just as the driver parks.
            U.call("TASK::CLEAR_PED_TASKS","h,b->",r.fare,false)
        else Fare.wait(r.fare,true) end
    end
end

local function delayed(r,reason)
    r.path=nil
    r.delayed=true
    Walk.forget(r.fare)
    U.log(string.format("group #%d rider %d delayed: %s",r.ticket.id,r.ordinal or 1,reason))
end

local function leg(r)
    if not Walk.start(r.fare,r.path[r.legIndex],0.15,false,nil,1.75) then
        delayed(r,"walk unavailable")
    end
end

-- armaku-mods/OberDriver scripts/lib/ober_ride.luau (0.5.0):
-- meet the slowing cab, but never send enter while it is moving.
local function meet(r,at,speed)
    if r.meetGoal then
        if not r.meetEnded and (speed>=10 or U.distance(at,r.meetGoal)>5 or U.clock-r.meetAt>14) then
            r.meetEnded=true
            if r.walking then stopWalk(r) end
            Fare.wait(r.fare,true)
        end
        return
    end
    if r.walking or speed<1 or speed>=10 then return end
    local pos=U.position(r.fare)
    if not pos or math.abs(pos.z-at.z)>3 then return end
    local d=U.distance(pos,at)
    if d>=25 or d<=4 or not Fare.unwait(r.fare) then return end
    r.meetGoal,r.meetAt=at,U.clock
    if Walk.start(r.fare,at,3,false,nil,1.5) then
        r.walking=true
        U.log(string.format("group #%d rider %d early approach %.1fm",r.ticket.id,r.ordinal or 1,d))
    else r.meetEnded=true Fare.wait(r.fare,true) end
end

local function enter(r,walkingNow)
    if not Group.available(r.cab,r.seat,nil) then delayed(r,"reserved seat unavailable") return end
    r.path=nil
    Walk.forget(r.fare)
    if walkingNow then U.call("TASK::CLEAR_PED_TASKS","h,b->",r.fare,false) end
    local ok=U.call("TASK::TASK_ENTER_VEHICLE","h,h,i32,i32,f32,i32->",r.fare,r.cab,30000,r.seat,C.enterSpeed,0)
    if not ok then delayed(r,"entry failed") return end
    U.log(string.format("group #%d rider %d at door, entering seat %d",r.ticket.id,r.ordinal or 1,r.seat))
end

local function assign(r,index)
    r.seat=index
    if Board.atDoor(r.cab,r.fare,index) then
        enter(r,false)
        return
    end
    r.path=Board.groupRoute(r.cab,r.fare,index)
    if not r.path then delayed(r,"no door route") return end
    r.legIndex=1
    U.log(string.format("group #%d rider %d reserved seat %d via %s",r.ticket.id,r.ordinal or 1,index,
        if #r.path>1 then "rear corners" else "same side"))
    leg(r)
end

local function approach(r,dt)
    if not r.path then return end
    -- Hand over as soon as the rider reaches the correct door zone;
    -- do not wait for the nav task to stop at its exact waypoint.
    if r.legIndex==#r.path and Board.atDoor(r.cab,r.fare,r.seat) then
        enter(r,true)
        return
    end
    local state=Walk.tick(r.fare,dt)
    if state=="walking" then return end
    if state~="there" then delayed(r,"walk "..tostring(state)) return end
    if r.legIndex<#r.path then
        r.legIndex+=1
        leg(r)
        return
    end
    if not Board.atDoor(r.cab,r.fare,r.seat) then delayed(r,"wrong door") return end
    enter(r,true)
end

local function order(j)
    local side=Board.side_of(j.cab,j.fare)
    return Cabs.free_seats(j.cab,if side=="left" then {1,2,0} else {2,1,0},true)
end

-- Rank pairs by side of approach and fore/aft position in vehicle coordinates.
-- Keep the existing door planner's hard exclusions and rear-seat fallback.
local function seatsFor(j,p)
    local seats=order(j)
    if #seats==3 then table.remove(seats,table.find(seats,0)) end
    if not p.fare or not seats[2] then return seats end
    local a,b=U.position(j.fare),U.position(p.fare)
    local x=a and Board.seen_from(j.cab,a)
    local y=b and Board.seen_from(j.cab,b)
    if not x or not y then return seats end
    local function cost(pos,index)
        local side=if Cabs.side_of_seat(j.cab,index)=="left" then -1 else 1
        local front=if index==0 then 0.6 else -0.6
        return math.sqrt((pos.r-side)^2+(pos.f-front)^2)
    end
    local best,result=math.huge,seats
    for _,left in seats do
        for _,right in seats do
            if left~=right then
                local d=cost(x,left)+cost(y,right)
                if d<best then best,result=d,{left,right} end
            end
        end
    end
    return result
end

-- Usually both walks start together. If the only remaining spot belongs
-- to the first rider, let them board while the second seat stays reserved.
local function waiting(p)
    return string.format("Waiting for rider 2, %ds left",math.ceil(SPAWN_WAIT-p.waited))
end

local function lateBoard(j,p,a)
    if not stopWalk(p) then return end
    local index=p.lateSeat
    p.lateSeat=nil
    if index==j.seat or not Group.available(j.cab,index,a) then
        index=nil
        for _,n in order(j) do
            if n~=j.seat and n~=a then index=n break end
        end
    end
    if not index then delayed(p,"reserved seat unavailable") return end
    U.log(string.format("group #%d recovered rider 2, boarding seat %d",j.ticket.id,index))
    assign(p,index)
end
function Party.tick(j,at,inCab,dt,make,find,keep)
    local p=j.party
    if not p then
        p={pickup=j.pickup,cab=j.cab,ticket=j.ticket,info=j.info,ordinal=2,
            phase="pickup",timer=0,tries=0,waited=0,requests=0,first=j.fare,
            excludeModel=j.model,spawn_decided=true,nextAt=U.clock+0.05,createAt=U.clock+C.spawnGap,stage=1}
        j.party=p
    end
    walking(j,dt)
    -- Sample vehicle speed at the normal 5 Hz cadence. Only time spent
    -- stopped at the pickup counts towards the missing rider deadline.
    local poll=U.clock>=(p.nextPoll or 0)
    if poll then
        p.speed=if inCab then U.speed(j.cab) else 99
        p.near=U.distance(at,j.spot)<=30
    end
    local speed,near=p.speed,p.near
    local parked=inCab and speed<1 and near
    if not p.fare and not p.failed then
        if parked and j.record and j.record.arrived then
            p.waited+=dt
            if p.waited>=SPAWN_WAIT-1e-6 then p.waited=SPAWN_WAIT end
        end
        Spawn.tick(j,p,dt,make,find,at,parked)
    end
    if p.fare then
        if p.fare==j.fare or not U.exists(p.fare) then return "lost" end
        walking(p,dt)
    end
    if not poll then return nil end
    p.nextPoll=U.clock+0.2
    if p.fare then
        local ok,dead=U.call("PED::IS_PED_DEAD_OR_DYING","h,b->b",p.fare,true)
        if ok and dead then return "lost" end
    end
    if not p.started and not parked then
        local v=if near then speed else 99
        meet(j,at,v)
        if p.fare then meet(p,at,v) end
    end
    if not p.started then
        j.tracker=if not p.fare then "Waiting for the second rider"
            elseif j.walking and p.walking then "Both riders approaching"
            elseif j.walking or p.walking then "One rider approaching" else "Both riders waiting"
        if not p.fare and not p.failed and not Spawn.canStartLead(p) then
            if parked and p.waited>0 then j.tracker=waiting(p) end
            return nil
        end
        if p.failed then j.tracker="One rider, original fare kept" end
        if not parked then return nil end
        local a=U.position(j.fare)
        if not a or U.distance(a,at)>40 then return nil end
        local ready=stopWalk(j)
        if p.fare and not stopWalk(p) then ready=false end
        if not ready then return nil end
        local seats=seatsFor(j,p)
        if not seats[1] then return "blocked" end
        p.routeOrigin=at
        p.started=U.clock
        p.last=U.clock
        U.log(string.format('group #%d boarding starts, seats %s and %s',j.ticket.id,tostring(seats[1]),tostring(seats[2])))
        assign(j,seats[1])
        if p.fare and seats[2] then
            assign(p,seats[2])
        elseif not p.fare and not p.failed then
            if seats[2] then
                p.lateSeat=seats[2]
                U.log(string.format("group #%d lead boarding first, rider 2 seat %d held",j.ticket.id,p.lateSeat))
            else
                Spawn.noSeat(j,p)
            end
        end
        j.tracker=if j.path or p.path then "Riders approaching" elseif p.seat then nil else "Second rider delayed"
        if p.failed then j.tracker="One rider boarding"
        elseif not p.fare then j.tracker=waiting(p) end
        return "start"
    end
    local a=Group.confirmed(j.cab,j.fare)
    local b=Group.confirmed(j.cab,p.fare)
    if a then keep(j.fare) end
    if b then keep(p.fare) end
    if a or b then j.boarded=true end
    if (p.a and not a) or (p.b and not b) then
        p.missing=p.missing or U.clock
        if U.clock-p.missing>2 then return "lost" end
        return nil
    end
    p.missing=nil
    if a and not p.a then U.log(string.format("group #%d rider 1 seated %.1fs",j.ticket.id,U.clock-p.started)) end
    if b and not p.b then U.log(string.format("group #%d rider 2 seated %.1fs",j.ticket.id,U.clock-p.started)) end
    p.a,p.b=a,b
    if a and b and a~=b then return "both" end
    -- Never wait out a boarding timer for an NPC that does not exist.
    if a and p.failed then return "lead" end
    local delta=math.min(U.clock-p.last,0.5)
    -- The missing-rider clock and the real boarding window do not overlap.
    if parked and (p.fare or p.failed) then p.elapsed=(p.elapsed or 0)+delta end
    p.last=U.clock
    local elapsed=p.elapsed or 0
    if parked and elapsed<C.recover then
        -- Rebuild stale walking goals after a short roll, preserving both
        -- reservations. Never interrupt a live entry animation or seated rider.
        if p.routeOrigin and U.distance(p.routeOrigin,at)>1.5 then
            p.routeOrigin=at
            local function redirect(r,confirmed)
                if confirmed or not r.path or not r.fare or not r.seat or Board.on_seat(r.fare,j.cab) then return end
                Walk.forget(r.fare)
                r.path=nil
                assign(r,r.seat)
            end
            redirect(j,a)
            redirect(p,b)
        end
        if not a then approach(j,delta) end
        if not b and p.fare then
            if p.lateSeat then lateBoard(j,p,a) else approach(p,delta) end
        end
        if (j.delayed or p.delayed) and not p.notified then
            p.notified=true
            Journal.notify("Boarding delayed","Stay stopped")
        end
    end
    local function label(r,seated)
        return if seated then "Seated" elseif r.delayed or not r.seat then "Delayed" elseif r.path then "Approaching" else "Boarding"
    end
    local first,second=label(j,a),label(p,b)
    j.tracker=if first=="Boarding" and second=="Boarding" then nil elseif first==second then "Both riders "..string.lower(first)
        elseif a or b then "One seated, one "..string.lower(if a then second else first)
        else "One "..string.lower(first)..", one "..string.lower(second)
    if p.failed then j.tracker="One rider "..string.lower(first)
    elseif not p.fare then j.tracker=waiting(p) end
    if parked and elapsed>=C.recover then
        if a then return "lead" end
        if b then return "other" end
        return "blocked"
    end
    return nil
end
return Party
