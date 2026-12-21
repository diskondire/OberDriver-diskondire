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
local Nav=require("rdyeme_nav")
local Clear=require("rdyeme_clear")
local Peds=require("rdyeme_peds")
local Party={}

-- Request a distinct point on the pavement. Never use an unchecked offset.
local offsets={{2,0},{-2,0},{0,2},{0,-2},{4,0},{0,4},{-4,0},{0,-4},
    {4,4},{4,-4},{-4,4},{-4,-4},{8,0},{-8,0},{0,8},{0,-8}}
-- Follow small movements at the waiting spot, never chase a rider into traffic.
local function anchor(j)
    local a=U.position(j.fare)
    if a and U.distance(a,j.spot)<=4 and math.abs(a.z-j.spot.z)<=2 then return a end
    return j.spot
end

local function nearby(j,attempt)
    local s=j.spot
    local offset=offsets[attempt]
    if not offset then return nil end
    local origin=if attempt<=4 then anchor(j) else s
    local q=Pick.pavement({x=origin.x+offset[1],y=origin.y+offset[2],z=s.z})
    if not q then return nil,"no pavement" end
    if not (math.abs(q.z-s.z)<=2) then return nil,"height",q.z-s.z end
    if U.distance(q,s)>10 then return nil,"too far" end
    if U.distance(q,s)<1.25 then return nil,"same spot" end
    local a=U.position(j.fare)
    if not a or U.distance(q,a)<1.25 then return nil,"near rider 1" end
    return q
end

local function rejected(p,reason,dz)
    p.rejects[reason]=(p.rejects[reason] or 0)+1
    if dz then
        p.low=math.min(p.low or dz,dz)
        p.high=math.max(p.high or dz,dz)
    end
end

local function summary(p)
    local reasons={}
    for why,n in p.rejects do table.insert(reasons,why.."="..n) end
    table.sort(reasons)
    if p.low then table.insert(reasons,string.format("dz=%.1f..%.1fm",p.low,p.high)) end
    return table.concat(reasons,", ")
end

-- For a mesh waypoint, use the exact hit from VISE 0.9.1 world_nav's ground probe.
-- A height estimate or an unchecked offset could land on a different storey.
local function ground(j,q)
    local z=buffer.create(4)
    local ok,hit=U.call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",
        q.x,q.y,j.spot.z+2.5,z,buffer.create(16))
    if not ok or hit~=true then return nil,"no ground" end
    local h=buffer.readf32(z,0)
    if not (math.abs(h-j.spot.z)<=2 and math.abs(h-q.z)<=0.8) then return nil,"ground mismatch" end
    local spot={x=q.x,y=q.y,z=h}
    local okr,road=U.call("PATH::IS_POINT_ON_ROAD","v3->b",spot.x,spot.y,h)
    if not okr or road~=false then return nil,"road or unknown" end
    local oki,id=U.call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",spot.x,spot.y,h)
    if not oki or id~=0 then return nil,"interior or unknown" end
    if Clear.stands_on(spot) then return nil,"prop" end
    return spot
end

local function occupied(j,q)
    local a=U.position(j.fare)
    if not a or U.distance(q,a)<1.25 then return "near rider 1" end
    local people=Peds.scan(q.x,q.y,q.z,1.25,1)
    if not people or people.err or people.size~=0 then return "ped or unknown" end
    local cars=Peds.scan(q.x,q.y,q.z,2.8,2,"MISC::_GET_VEHICLE_FROM_INDEXED_ITEM")
    if not cars or cars.err or cars.size~=0 then return "car or unknown" end
    return nil
end

-- Try both sides along the kerb. Only a returned path endpoint can be used.
-- Nav.ask owns the shared rate limit. Never hold a request past cancellation.
local function beside(j,p)
    if U.clock>=p.untilAt then
        if p.query~=nil then Nav.drop(p.query) end
        p.query=nil
        return nil,"path timeout"
    end
    if p.query==nil then
        local a=anchor(j)
        local dx,dy=j.spot.x-j.pickup.x,j.spot.y-j.pickup.y
        local len=math.sqrt(dx*dx+dy*dy)
        if len<0.5 then dx,dy,len=0,-1,1 end
        local step=if p.side==1 then 2 else -2
        p.aim={x=a.x-dy*step/len,y=a.y+dx*step/len,z=j.spot.z}
        p.query=Nav.ask(j.pickup,p.aim)
        return nil,"pending"
    end
    local state,w=Nav.read(p.query)
    if state=="pending" then return nil,"pending" end
    p.query=nil -- Nav.read returned the slot
    if state~="found" or not w or #w.points==0 then return nil,"no walk" end
    local q=w.points[#w.points]
    if U.distance(w.points[1],j.pickup)>3 or U.distance(q,p.aim)>1
        or w.length>U.distance(j.pickup,q)+8 or U.distance(q,j.spot)>7 then
        return nil,"walk off target"
    end
    return ground(j,q)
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
        if j.party.query~=nil then Nav.drop(j.party.query) end
        local b=j.party.fare
        if b and b~=j.fare and b~=j.first then Party.release(b,j.cab) end
        j.party=nil
    end
end

local function spawn(j,p,dt,make,find,at,inCab)
    if p.phase=="find" then
        p.timer+=dt
        find(p)
        if p.phase=="pickup" then
            p.nextAt=U.clock+2
            p.spot=nil
        end
        return
    end
    if p.fare or p.failed or U.clock<p.nextAt then return end
    if p.requests>=2 then
        p.failed=true
        U.log(string.format("group #%d rider 2 unavailable after two creation requests",j.ticket.id))
        return
    end
    if p.awaitStop then
        p.nextAt=U.clock+0.2
        if not inCab or U.distance(at,j.spot)>30 or U.speed(j.cab)>=1 then return end
        p.awaitStop=false
        p.rechecking=true
        p.attempt=0
        p.rejects,p.low,p.high={},nil,nil
        U.log(string.format("group #%d rider 2 retry at pickup",j.ticket.id))
    end
    if not p.spot then
        if p.untilAt or (p.attempt>=4 and p.side<=2 and U.distance(at,j.spot)<=100) then
            p.untilAt=p.untilAt or U.clock+2.5
            local spot,why=beside(j,p)
            p.nextAt=U.clock+0.05
            if why=="pending" then return end
            p.untilAt=nil
            p.method="beside rider 1, side "..p.side
            p.side+=1
            if spot then p.spot=spot else rejected(p,why) end
            return
        end
        if p.attempt>=#offsets then
            -- Groups load up to 175 m out. Start the walk check as we approach
            -- the loaded pavement, without waiting for the driver to park.
            if p.side<=2 then
                p.nextAt=U.clock+0.2
                return
            end
            if p.rechecking and j.spotReached and not p.reused then
                p.reused=true
                local a=U.position(j.fare)
                if a and U.distance(a,j.spot)>=1.25 then
                    local spot,why=ground(j,j.spot)
                    if spot then
                        p.spot,p.method=spot,"vacated rider 1 spot"
                        return
                    end
                    rejected(p,why)
                end
            end
            p.failed=p.rechecking==true
            p.awaitStop=not p.failed
            U.log(string.format("group #%d rider 2 no safe spot after %d pavement probes (%s); %s",
                j.ticket.id,p.attempt,summary(p),if p.failed then "fallback" else "retry when stopped"))
            return
        end
        p.attempt+=1
        local spot,why,dz=nearby(j,p.attempt)
        p.spot,p.method=spot,nil
        if not p.spot then
            rejected(p,why,dz)
            p.nextAt=U.clock+0.05
            return
        end
        U.log(string.format("group #%d rider 2 safe spot probe %d, %.1fm",j.ticket.id,p.attempt,U.distance(j.spot,p.spot)))
        -- Keep the location probe and creation call on different frames.
        return
    end
    if p.method then
        local why=occupied(j,p.spot)
        if why then
            rejected(p,why)
            p.spot=nil
            return
        end
        U.log(string.format("group #%d rider 2 %s at %.1f %.1f %.1f (prior rejects: %s)",
            j.ticket.id,p.method,p.spot.x,p.spot.y,p.spot.z,summary(p)))
    end
    p.requests+=1
    p.nextAt=U.clock+2
    if not make(p) then
        U.log(string.format("group #%d rider 2 creation request %d failed",j.ticket.id,p.requests))
        p.spot=nil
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

-- Both walks start together. Only the rider at their own door gets an entry task.
function Party.tick(j,at,inCab,dt,make,find,keep)
    local p=j.party
    if not p then
        p={pickup=j.pickup,cab=j.cab,ticket=j.ticket,info=j.info,ordinal=2,
            phase="pickup",timer=0,tries=0,attempt=0,requests=0,first=j.fare,
            excludeModel=j.model,spawn_decided=true,nextAt=U.clock+C.spawnGap,side=1,rejects={}}
        j.party=p
    end
    walking(j,dt)
    if not p.started then spawn(j,p,dt,make,find,at,inCab) end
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
    local speed=if inCab then U.speed(j.cab) else 99
    local near=U.distance(at,j.spot)<=30
    local parked=inCab and speed<1 and near
    if not p.started and not parked then
        local v=if near then speed else 99
        meet(j,at,v)
        if p.fare then meet(p,at,v) end
    end
    if not p.started then
        j.tracker="1 "..(if j.walking then "Approaching" else "Waiting").." / 2 "..(if p.failed then "Delayed" elseif not p.fare then "Locating" elseif p.walking then "Approaching" else "Waiting")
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
        p.last=U.clock
        U.log(string.format('group #%d boarding starts, seats %s and %s',j.ticket.id,tostring(seats[1]),tostring(seats[2])))
        assign(j,seats[1])
        if p.fare and seats[2] then assign(p,seats[2]) end
        j.tracker="1 "..(if j.path then "Approaching" else "Boarding").."  /  2 "..(if p.path then "Approaching" elseif p.seat then "Boarding" else "Delayed")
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
    local delta=math.min(U.clock-p.last,0.5)
    if parked then p.elapsed=(p.elapsed or 0)+delta end
    p.last=U.clock
    local elapsed=p.elapsed or 0
    if parked and elapsed<C.recover then
        if not a then approach(j,delta) end
        if not b then approach(p,delta) end
        if (j.delayed or p.delayed) and not p.notified then
            p.notified=true
            Journal.notify("Boarding delayed","Stay stopped")
        end
    end
    local function label(r,seated)
        return if seated then "Seated" elseif r.delayed or not r.seat then "Delayed" elseif r.path then "Approaching" else "Boarding"
    end
    j.tracker="1 "..label(j,a).."  /  2 "..label(p,b)
    if parked and elapsed>=C.recover then
        if a then return "lead" end
        if b then return "other" end
        return "blocked"
    end
    return nil
end
return Party
