--!nonstrict
-- Two riders at one stop. Only the parent job owns a ticket, quote and receipt.
local U=require("rdyeme_util")
local C=require("rdyeme_config").groups
local Group=require("rdyeme_group")
local Cabs=require("rdyeme_cabs")
local Board=require("rdyeme_board")
local Fare=require("rdyeme_fare")
local Walk=require("rdyeme_walk")
local Pick=require("rdyeme_pick")
local Journal=require("rdyeme_journal")
local Party={}

-- Request a distinct point on the pavement. Never use an unchecked offset.
local function nearby(j,attempt)
    local s=j.spot
    local offset=({{2,0},{-2,0},{0,2},{0,-2},{4,0},{0,4}})[attempt]
    if not offset then return nil end
    local q=Pick.pavement({x=s.x+offset[1],y=s.y+offset[2],z=s.z})
    if not q or math.abs(q.z-s.z)>1.5 or U.distance(q,s)>8 or U.distance(q,s)<1.25 then return nil end
    local a=U.position(j.fare)
    if a and U.distance(q,a)<1.25 then return nil end
    return q
end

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
        local b=j.party.fare
        if b and b~=j.fare and b~=j.first then Party.release(b,j.cab) end
        j.party=nil
    end
end

local function spawn(j,p,dt,make,find)
    if p.phase=="find" then
        p.timer+=dt
        find(p)
        if p.phase=="pickup" then p.nextAt=U.clock+2 end
        return
    end
    if p.fare or p.failed or U.clock<p.nextAt then return end
    if not p.spot then
        p.attempt+=1
        p.spot=nearby(j,p.attempt)
        if not p.spot then
            if p.attempt>=6 then p.failed=true end
            return
        end
        -- Keep the location probe and creation call on different frames.
        return
    end
    if p.requests>=2 then p.failed=true return end
    p.requests+=1
    p.nextAt=U.clock+2
    make(p)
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
        Fare.wait(r.fare,true)
    end
end

local function assign(r,index)
    r.seat=index
    U.call("TASK::TASK_ENTER_VEHICLE","h,h,i32,i32,f32,i32->",r.fare,r.cab,30000,index,C.enterSpeed,0)
    U.log(string.format("group #%d rider %d assigned seat %d",r.ticket.id,r.ordinal or 1,index))
end

local function order(j)
    local side=Board.side_of(j.cab,j.fare)
    return Cabs.free_seats(j.cab,if side=="left" then {1,2,0} else {2,1,0},true)
end

-- Rank pairs by side of approach and fore/aft position in vehicle coordinates.
-- Keep the existing door planner's hard exclusions and rear-seat fallback.
local function seatsFor(j,p)
    local seats=order(j)
    if not p.fare or not seats[2] then return seats end
    local a,b=U.position(j.fare),U.position(p.fare)
    local x=a and Board.seen_from(j.cab,a)
    local y=b and Board.seen_from(j.cab,b)
    if not x or not y then return seats end
    local function cost(pos,index)
        local side=if index==1 then -1 else 1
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

local function retry(r,other)
    local seats=order(r)
    local nextSeat=nil
    for _,index in seats do
        if index~=other.seat then
            nextSeat=index
            if index~=r.seat then break end
        end
    end
    if nextSeat then
        U.call("TASK::CLEAR_PED_TASKS","h,b->",r.fare,false)
        assign(r,nextSeat)
        return true
    end
end

-- Use stopped seconds only. Ignore small animation jitter and retain moving tasks.
local function stalled(r,elapsed)
    if not r.fare or r.retryDone then return false end
    local here=U.position(r.fare)
    if not here then return false end
    if not r.anchor or U.distance(here,r.anchor)>0.7 then
        r.anchor,r.progress=here,elapsed
    end
    if elapsed>=C.retry and elapsed-r.progress>=C.stalled then
        r.retryDone=true
        U.log(string.format("group #%d rider %d stalled %.1fs after %.1fs",r.ticket.id,r.ordinal or 1,elapsed-r.progress,elapsed))
        return true
    end
    return false
end

-- Return a transition for the parent to perform. Both enter tasks start on
-- the same tick. Poll at 5 Hz while boarding, independently of frame rate.
function Party.tick(j,at,inCab,dt,make,find,keep)
    local p=j.party
    if not p then
        p={pickup=j.pickup,cab=j.cab,ticket=j.ticket,info=j.info,ordinal=2,
            phase="pickup",timer=0,tries=0,attempt=0,requests=0,first=j.fare,
            excludeModel=j.model,spawn_decided=true,nextAt=U.clock+C.spawnGap}
        j.party=p
    end
    walking(j,dt)
    if not p.started then spawn(j,p,dt,make,find) end
    if p.fare then
        if p.fare==j.fare or not U.exists(p.fare) then return "lost" end
        walking(p,dt)
    end
    if U.clock<(p.nextPoll or 0) then return nil end
    p.nextPoll=U.clock+0.2
    if p.fare then
        local ok,dead=U.call("PED::IS_PED_DEAD_OR_DYING","h,b->b",p.fare,true)
        if ok and dead then return "lost" end
    end
    local parked=inCab and U.speed(j.cab)<1 and U.distance(at,j.spot)<=30
    if not p.started then
        j.tracker="1 "..(if j.walking then "Approaching" else "Waiting").." / 2 "..(if p.failed then "Delayed" elseif p.walking then "Approaching" else "Waiting")
        if not p.fare and not p.failed then return nil end
        if not parked then return nil end
        local a=U.position(j.fare)
        if not a or U.distance(a,at)>40 then return nil end
        local ready=stopWalk(j)
        if p.fare and not stopWalk(p) then ready=false end
        if not ready then return nil end
        local seats=seatsFor(j,p)
        if not seats[1] then return "blocked" end
        p.started=U.clock
        U.log(string.format('group #%d boarding starts, seats %s and %s',j.ticket.id,tostring(seats[1]),tostring(seats[2])))
        assign(j,seats[1])
        if p.fare and seats[2] then assign(p,seats[2]) end
        j.tracker="1 Boarding  /  2 "..(if p.seat then "Boarding" else "Delayed")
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
    if parked then p.elapsed=(p.elapsed or 0)+math.min(U.clock-(p.last or U.clock),0.5) end
    p.last=U.clock
    local elapsed=p.elapsed or 0
    if parked and elapsed<C.recover then
        local first=not a and stalled(j,elapsed) and retry(j,p)
        local second=not b and stalled(p,elapsed) and retry(p,j)
        if (first or second) and not p.notified then
            p.notified=true
            Journal.notify("Boarding delayed","Retrying  /  Stay stopped")
        end
    end
    j.tracker="1 "..(if a then "Seated" elseif j.retryDone then "Delayed" else "Boarding").."  /  2 "..(if b then "Seated" elseif p.seat and not p.retryDone then "Boarding" else "Delayed")
    if parked and elapsed>=C.recover then
        if a then return "lead" end
        if b then return "other" end
        return "blocked"
    end
    return nil
end
return Party
