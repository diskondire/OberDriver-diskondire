--!nonstrict
-- Only a successfully paid rider still in our exit queue is eligible for
-- distance cleanup. A released handle is observation-only forever.
local U=require("rydeme/core/util")
local H=require("vise_helpers")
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
-- One handle record from the pilot's accepted arrival through paid exit.
-- Ordinary fares still join only at payment. An owner pins its record until
-- dismissal, so the exit queue can never act on an active rider.
function C.owner(ped)
    local e=entries[ped]
    return e and e.owner
end
function C.attach(r)
    if not r.ped or entries[r.ped] then return false end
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
    if not C.owner(ped) then entries[ped]=nil end
end
function C.paid(ped,id,n)
    if not ped or not U.exists(ped) then return end
    local m=model(ped)
    if not m then return end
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
local nobody=string.rep("\0",16)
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
    if not ok or mission~=true then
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
    -- Pilot.reset disposes requests. Do not orphan one if cleanup resets first.
    for ped,e in entries do
        if e.owner then entries[ped]={owner=e.owner} else entries[ped]=nil end
    end
    nextScan=0
end
return C
