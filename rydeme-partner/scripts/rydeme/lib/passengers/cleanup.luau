--!nonstrict
-- Only a successfully paid rider still in our exit queue is eligible for
-- distance cleanup. A released handle is observation-only forever.
local U=require("rydeme/core/util")
local H=require("vise_helpers")
local Cabs=require("rydeme/vehicles/cabs")
local C={}
local entries={}
local active=0
local nextScan=0
local FAR, GRACE, LIMIT=180,3,120
local function report(e,msg)
    U.log(string.format("cleanup #%d rider %d / %s / %.1fs since payment",e.id,e.n,msg,U.clock-e.start))
end
local function model(ped)
    local ok,m=U.call("ENTITY::GET_ENTITY_MODEL","h->u64",ped)
    if ok and type(m)=="string" and m~="" and m~="0x0000000000000000" then return m end
    return nil
end
-- Ordinary acquisition lives longer than the paid observation window.
-- Never infer authority from the model of a handle first seen at release.
local ordinary={}
local nobody=string.rep("\0",16)
function C.claim(ped,cab,m,ticket)
    if C.owner(ped) or ordinary[ped] then return end
    entries[ped]=nil
    ordinary[ped]={ped=ped,cab=cab,model=m,ticket=ticket,commands=0,nextCommand=0}
end
function C.guard(ped)
    return ordinary[ped]
end
function C.full()
    local n=0
    for _ in ordinary do n+=1 end
    return n>=12
end
function C.reserve(ped,cab,index)
    for other,r in ordinary do
        if other~=ped and r.cab==cab and (r.seat==index or r.slide==index) then return false end
    end
    local r=ordinary[ped]
    if r then
        if r.closing or r.cab~=cab then return false end
        r.seat=index
    end
    return true
end
local function identity(r)
    if r.lost or ordinary[r.ped]~=r then return "lost" end
    local ped=r.ped
    local ok,exists=U.call("ENTITY::DOES_ENTITY_EXIST","h->b",ped)
    if not ok or type(exists)~="boolean" then return "unknown" end
    if not exists then r.lost=true return "lost" end
    local m=model(ped)
    local owned,mission=U.call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",ped)
    local read,player=U.call("PED::IS_PED_A_PLAYER","h->b",ped)
    if (m and r.model and m~=r.model) or (owned and mission==false) or (read and player==true) then
        r.lost=true
        return "lost"
    end
    if not m or not r.model or not owned or mission~=true or not read or player~=false then return "unknown" end
    return "owned"
end
function C.matches(ped,cab,ticket)
    local r=ordinary[ped] or C.owner(ped)
    return r and r.cab==cab and r.ticket==ticket and not r.closing
        and (not ordinary[ped] or identity(r)=="owned")
end

-- A thrown read or disagreement between vehicle and seat is never an exit.
function C.location(ped,cab,required)
    local r=ordinary[ped]
    if r then
        local state=identity(r)
        if state~="owned" then return state end
        if r.cab~=cab then return "unknown" end
    elseif not C.owner(ped) then return "lost" end
    local ok,any=U.call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)
    local read,car=U.call("PED::GET_VEHICLE_PED_IS_USING","h,b->h",ped,false)
    local known,exists=U.call("ENTITY::DOES_ENTITY_EXIST","h->b",cab)
    if not ok or not read or not known or type(exists)~="boolean" then return "unknown" end
    if not exists then
        if not required and any==false and car==nobody then return "outside" end
        return "unknown"
    end
    local inside,aboard=U.call("PED::IS_PED_IN_VEHICLE","h,h,b,b,b->b",ped,cab,false,false,false)
    if not inside then return "unknown" end
    local seat,vacant
    for _,index in Cabs.indices(cab) do
        local valid,who=U.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",cab,index)
        if not valid or type(who)~="string" or who=="" then return "unknown" end
        if index==required then vacant=who==nobody end
        if who==ped then
            if seat then return "unknown" end
            seat=index
        end
    end
    if any==false and car==nobody and aboard==false and not seat and (not required or vacant) then return "outside" end
    if any==true and car==cab and aboard==true and seat and r and (not r.seat or seat==r.seat or seat==r.slide) then
        r.seat=seat
        return "occupied"
    end
    return "unknown"
end
function C.stopped(r)
    local ok,speed=U.call("ENTITY::GET_ENTITY_SPEED","h->f32",r.cab)
    return ok and type(speed)=="number" and speed>=0 and speed<1
end
function C.request(r)
    if ordinary[r.ped]~=r or r.exited or r.commands>=3 or U.clock<r.nextCommand or not C.stopped(r)
        or C.location(r.ped,r.cab)~="occupied" then return end
    r.commands+=1
    r.nextCommand=U.clock+3
    U.call("TASK::TASK_LEAVE_VEHICLE","h,h,i32,u64,u64,u64,i32->",r.ped,r.cab,0,0,0,0,0)
end
-- One handle record from the pilot's accepted arrival through paid exit.
-- Ordinary fares still join only at payment. An owner pins its record until
-- dismissal, so the exit queue can never act on an active rider.
function C.owner(ped)
    local e=entries[ped]
    return e and e.owner
end
function C.attach(r)
    if not r.ped or ordinary[r.ped] or entries[r.ped] then return false end
    entries[r.ped]={owner=r}
    active+=1
    return true
end
function C.detach(r)
    local e=entries[r.ped]
    if not e or e.owner~=r then return false end
    active-=1
    e.owner=nil
    if not e.id then entries[r.ped]=nil end
    return true
end
function C.hasOwners()
    return active>0
end
-- Iterate directly without a per-frame iterator or a second passenger index.
-- Callers may update the owner, but only this module adds or removes entries.
function C.records()
    return entries
end
function C.tracked(ped)
    local e=entries[ped]
    return e~=nil and e.id~=nil
end
function C.forget(ped)
    ordinary[ped]=nil
    if not C.owner(ped) then entries[ped]=nil end
end
function C.paid(ped,id,n)
    if not ped or not U.exists(ped) then return end
    local m=model(ped)
    if not m then return end
    local r=ordinary[ped]
    if r and (r.ticket.id~=id or r.model~=m or r.lost or r.closing) then return end
    local e=entries[ped]
    if e and e.owner then
        if e.owner.ticket.id~=id or e.owner.look.model~=m or e.id then return end
    else
        e={}
    end
    e.id,e.n,e.model,e.start,e.nextCheck=id,n,m,U.clock,0
    entries[ped]=e
    report(e,"tracking exit")
end
function C.handoff(ped,deleted)
    ordinary[ped]=nil
    local e=entries[ped]
    if not e or e.owner then return false end
    if e.released then return true end
    e.released=U.clock
    e.deleted=deleted
    report(e,if deleted then "delete requested" else "released to game")
    return true
end
function C.tick()
    if U.clock<nextScan or not next(entries) then return end
    nextScan=U.clock+1
    for ped,e in entries do
        if e.owner then continue end
        if ordinary[ped] then continue end
        if not U.exists(ped) then
            report(e,if e.deleted then "deletion confirmed" else "gone")
            entries[ped]=nil
        elseif model(ped)~=e.model then
            report(e,"identity lost, stop tracking")
            entries[ped]=nil
        elseif not e.released and U.clock-e.start>=600 then
            report(e,"exit watch expired")
            entries[ped]=nil
        elseif e.released then
            local age=U.clock-e.released
            if age>=LIMIT then
                report(e,"still present at observation limit, game owns cleanup")
                entries[ped]=nil
            elseif age>=15 and not e.linger then
                e.linger=true
                local player=H.player_ped()
                local a=if player then U.position(player) else nil
                local b=U.position(ped)
                report(e,if a and b then string.format("still present %.0fm away",U.distance(a,b)) else "still present")
            end
        end
    end
end
local function no(name,sig,...)
    local ok,v=U.call(name,sig,...)
    return ok and v==false
end
function C.distant(ped,here)
    local e=entries[ped]
    if not e or e.owner or e.released or U.clock<e.nextCheck then return false end
    if U.clock-e.nextCheck>0.5 then e.since=nil end
    e.nextCheck=U.clock+1
    local fp=here and U.position(ped)
    local d=if fp then U.distance(here,fp) else 0
    local player=H.player_ped()
    if not (d>=FAR) or not fp or not player or player==ped or not U.exists(ped)
        or model(ped)~=e.model then e.since=nil return false end
    local ok,mission=U.call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",ped)
    if not ok or type(mission)~="boolean" then e.since=nil return false end
    if not mission then
        if ordinary[ped] then ordinary[ped].lost=true end
        report(e,"ownership lost, stop tracking")
        entries[ped]=nil
        return false
    end
    if not no("PED::IS_PED_A_PLAYER","h->b",ped)
        or not no("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)
        or not no("PED::IS_PED_IN_COMBAT","h,h->b",ped,nobody)
        or not no("PED::IS_PED_DEAD_OR_DYING","h,b->b",ped,true)
        or not no("ENTITY::IS_ENTITY_ON_SCREEN","h->b",ped)
        or not no("CAMERA::IS_SPHERE_VISIBLE","v3,f32->b",fp.x,fp.y,fp.z,2) then
        e.since=nil
        return false
    end
    e.since=e.since or U.clock
    if U.clock-e.since<GRACE then return false end
    report(e,string.format("off-screen exit %.0fm away",d))
    return true
end
function C.reset()
    table.clear(ordinary)
    -- Pilot.reset disposes requests. Do not orphan one if cleanup resets first.
    for ped,e in entries do
        if e.owner then entries[ped]={owner=e.owner} else entries[ped]=nil end
    end
    nextScan=0
end
return C
