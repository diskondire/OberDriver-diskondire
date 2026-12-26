--!nonstrict
-- Phase 1, GTA VI 1.0.2.1 / VISE 0.9.10. Owned request protocol from NPC-Wardrobe F21.
-- One request per acquisition. The appearance belongs to the collection, not a second request.
local H = require("vise_helpers")
local U = require("rydeme/core/util")
local Cleanup = require("rydeme/passengers/cleanup")
local W = {}
local Config=require("rydeme/core/config")
local NONE, ZERO = string.rep("\0",16), "0x0000000000000000"
local function now() return vise.time.clock() end
local function call(...) return vise.native.call(...) end

-- Use the booking serial shared by settlement and cleanup. A queue result isn't a spawn.
function W.event(r,message)
    U.log(string.format("%s #%d rider=%d model=%s outfit=0x%08X %s",
        if Config.wardrobeTest34 then "Phase "..r.look.phase elseif Config.wardrobePhaseOne then "Phase 1" else "City Six",r.ticket.id,r.ordinal,r.look.model,r.look.outfit,message))
end

-- Heap use alone does not tell us the host's VM limit.
function W.heap()
    if type(gcinfo)=="function" then
        local ok,kib=pcall(gcinfo)
        if ok and type(kib)=="number" then return string.format("%.0f",kib) end
    end
    return "unknown"
end

local function valid(h)
    return type(h)=="string" and #h==16 and h~=NONE
end

function W.supported()
    for _,name in {"VISE::_REQUEST_MODEL_OUTFIT","MISC::_RELEASE_OUTFIT_REQUEST",
        "MISC::_REQUEST_OUTFIT_COLLECTION","MISC::_RELEASE_OUTFIT_COLLECTION",
        "MISC::_HAS_OUTFIT_REQUEST_LOADED","MISC::_INSERT_OUTFIT_COLLECTION_ITEM",
        "MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION","VISE::_GET_OUTFIT_COLLECTION_ITEM",
        "VISE::_LOAD_OUTFIT_COLLECTION","INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED",
        "MISC::_COPY_PED_OUTFIT_TO_COLLECTION","STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED",
        "VISE::_CREATE_PED","ENTITY::DELETE_ENTITY"} do
        assert(vise.native.resolve(name),"missing "..name)
    end
end

-- M1: only the resource and its field survive detachment, never the ped or job.
local pending,unresolved={},{}
local releaseCalls={
    set={"ITEMSETS::DESTROY_ITEMSET","i32->"},
    sample={"MISC::_RELEASE_OUTFIT_COLLECTION","i32->"},
    collection={"MISC::_RELEASE_OUTFIT_COLLECTION","i32->"},
    request={"MISC::_RELEASE_OUTFIT_REQUEST","h->"},
    streaming={"STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->"},
}
local function releaseField(field,value)
    local spec=releaseCalls[field]
    return pcall(call,spec[1],spec[2],value)
end

local function stopRetry(entry,reason)
    pending[entry]=nil
    unresolved[entry]=true
    U.log("Wardrobe release unresolved: "..entry.field.." / "..reason.." / pilot suspended")
end

local function failed(entry,err)
    -- These natives return void. Only failed name resolution proves that the
    -- host did not dispatch the call. Never replay an ambiguous failure.
    local beforeDispatch="vise.native.call resolve failed for '"..releaseCalls[entry.field][1].."': "
    if type(err)~="string" or not string.find(err,beforeDispatch,1,true) then
        stopRetry(entry,"unknown outcome")
    elseif entry.attempts>=3 then
        stopRetry(entry,"retry limit")
    else
        entry.retry=U.clock+0.25*entry.attempts
        pending[entry]=true
        U.log("Wardrobe release pending: "..entry.field)
    end
end

local function tryDrop(r,field)
    local value=r[field]
    if not value then return true end
    local ok,err=releaseField(field,value)
    r[field]=nil
    if not ok then
        local fields=r.pendingDrops or {}
        r.pendingDrops=fields
        fields[field]=true
        failed({field=field,value=value,fields=fields,attempts=1},err)
    end
    return ok,err
end

-- Acquisition must stop on failure. Final cleanup still tries all other fields.
local function drop(r,field)
    assert(tryDrop(r,field))
end

function W.release(r,keepRequest)
    for _,field in {"set","sample","collection","request","streaming"} do
        if keepRequest and field=="request" then continue end
        if r[field] then tryDrop(r,field) end
    end
    return not r.pendingDrops or next(r.pendingDrops)==nil
end

function W.hasReleases()
    return next(pending)~=nil or next(unresolved)~=nil
end

function W.retryReleases()
    for entry in pending do
        if U.clock<entry.retry then continue end
        entry.attempts+=1
        local ok,err=releaseField(entry.field,entry.value)
        if ok then
            pending[entry]=nil
            entry.fields[entry.field]=nil
            U.log("Wardrobe release recovered: "..entry.field)
        else
            failed(entry,err)
        end
    end
end

function W.stopRetries()
    -- A retry must never cross a save load or unload.
    for entry in pending do stopRetry(entry,"reset before retry") end
end

local function collection(r,field)
    assert(not r[field],"collection still owned")
    local c=call("MISC::_REQUEST_OUTFIT_COLLECTION","->i32")
    assert(type(c)=="number" and bit32.band(c,65535)~=65535,"collection refused")
    r[field]=c
    return c
end

-- Reuse storage, never a match result. Start each comparison from an empty
-- rider-local scratch table, including after a short or failed host read.
local function same(r,c)
    local expected,seen=r.expectedItems,r.seenItems
    table.clear(seen)
    local size=r.insert-1
    if size~=#r.look.pairs then return false end
    for i=0,size do
        local pair=call("VISE::_GET_OUTFIT_COLLECTION_ITEM","i32,i32->u64",c,i)
        if pair==ZERO then return i==size end
        local limit=expected[pair]
        if not limit then return false end
        local count=(seen[pair] or 0)+1
        if count>limit then return false end
        seen[pair]=count
    end
    return false
end

-- M2: a failed read is not evidence that a handle has been replaced.
local function identity(p,model,driver)
    if not valid(p) then return "lost" end
    if vise.native.handle_valid(p)~=true then return "unknown" end
    local exists=call("ENTITY::DOES_ENTITY_EXIST","h->b",p)
    if exists==false then return "lost" end
    if exists~=true then return "unknown" end
    local player=H.player_ped()
    if p==player then return "lost" end
    if not player or (driver and player~=driver) then return "unknown" end
    local actual=call("ENTITY::GET_ENTITY_MODEL","h->u64",p)
    if actual~=model then
        if type(actual)~="string" or #actual~=18 or actual==ZERO or not actual:match("^0x%x+$") then return "unknown" end
        return "lost"
    end
    local isPlayer=call("PED::IS_PED_A_PLAYER","h->b",p)
    if isPlayer==true then return "lost" end
    if isPlayer~=false then return "unknown" end
    local mission=call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",p)
    if mission==false then return "lost" end
    return if mission==true then "confirmed" else "unknown"
end

local function owned(p,model)
    return identity(p,model)=="confirmed"
end

function W.identity(r,driver)
    -- Once lost, later reads of the same handle cannot re-establish ownership.
    if r.identityLost then return "lost" end
    local ok,state=pcall(identity,r.ped,r.look.model,driver)
    if not ok then return "unknown" end
    if state=="lost" then r.identityLost=true end
    return state
end

function W.owned(r,driver)
    return W.identity(r,driver)=="confirmed"
end

local function onFoot(p)
    return call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p,false,false,false)==false
end

function W.snapshot(r)
    local started=if U.perf then now() else nil
    if not W.owned(r) then return false end
    assert(valid(r.request) and call("MISC::_HAS_OUTFIT_REQUEST_LOADED","h->b",r.request)==true,
        "outfit request lost")
    local c=collection(r,"sample")
    assert(call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION","h,i32->b",r.ped,c)==true,"copy refused")
    local matched=same(r,c)
    drop(r,"sample")
    if started then U.perf("readback",started,now()) end
    assert(matched,"item/variant mismatch")
    return true
end

-- Do not use a partial proximity scan to infer ownership of a queued creation.
local function scan(r,radius,limit)
    local q=r.point
    local set=call("ITEMSETS::CREATE_ITEMSET","b->i32",true)
    assert(type(set)=="number" and set~=-1,"item set refused")
    r.set=set
    assert(call("ITEMSETS::IS_ITEMSET_VALID","i32->b",set)==true,"invalid set")
    local hits=call("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",q.x,q.y,q.z,radius,set,1)
    local n=call("ITEMSETS::GET_ITEMSET_SIZE","i32->i32",set)
    assert(n>=0 and n<=limit and hits>=0 and (n==0)==(hits==0),"incomplete scan")
    local result={}
    for i=0,n-1 do
        local item=call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",i,set)
        local p=call("MISC::_GET_PED_FROM_INDEXED_ITEM","i32->h",item)
        if not valid(p) or not vise.native.handle_valid(p) then
            -- A queued ped may be indexed before its handle resolves. Reject the
            -- entire sample, including valid candidates, and retry within find's deadline.
            drop(r,"set")
            assert(r.queued,"incomplete pre-creation scan")
            r.incomplete=(r.incomplete or 0)+1
            if r.incomplete==1 then
                W.event(r,string.format("arrival scan deferred index=%d count=%d type=%s bytes=%d",i,n,type(p),
                    if type(p)=="string" then #p else 0))
            end
            return nil
        end
        result[p]=true
    end
    drop(r,"set")
    return result
end

local function discover(r)
    local found
    local candidates=scan(r,1.1,8)
    if not candidates then r.emptyScans=0 return nil end
    r.emptyScans=if not next(candidates) then (r.emptyScans or 0)+1 else 0
    for p in candidates do
        if not r.before[p] and not Cleanup.records()[p] and owned(p,r.look.model) and onFoot(p)
            and call("ENTITY::IS_ENTITY_VISIBLE","h->b",p)==false then
            local at=assert(U.position(p),"missing arrival position")
            if U.distance(at,r.point)^2+(at.z-r.point.z)^2<1.1^2 then
                if found then r.ambiguous=true error("ambiguous arrival") end
                found=p
            end
        end
    end
    if found then r.ped=found r.queued=false end
    return found
end

-- Called only before handoff. Never substitute a nearby ped for an already identified handle.
function W.discard(r)
    if r.queued and not r.ambiguous and now()<r.deadline then
        if r.pendingDrops and r.pendingDrops.set then return false end
        if not discover(r) then return false end
    end
    if not r.ped then return true end
    if call("ENTITY::DOES_ENTITY_EXIST","h->b",r.ped)==false then return true end
    if r.deleting then return false end
    if Cleanup.records()[r.ped] or r.identityLost or not owned(r.ped,r.look.model) or not onFoot(r.ped) then
        r.ambiguous=true
        return false
    end
    r.deleting=true
    call("ENTITY::DELETE_ENTITY","buf->",U.handle_buffer(r.ped))
    return call("ENTITY::DOES_ENTITY_EXIST","h->b",r.ped)==false
end

local function stage(r,name,seconds)
    r.stage,r.deadline=name,now()+seconds
end

local function loaded(handle)
    return call("MISC::_HAS_OUTFIT_REQUEST_LOADED","h->b",handle)==true
end

-- Keep raw wall timestamps for diagnostics. Only the live acquisition
-- deadlines and polling intervals receive suspension credit.
function W.expired(r,t)
    return t>=r.deadline or t-r.started-(r.suspended or 0)>=24
end

local function advance(r)
    local t=now()
    r.maxGap=math.max(r.maxGap or 0,t-(r.lastPoll or r.started))
    r.lastPoll=t
    local look,p=r.look,r.ped
    assert(not W.expired(r,t),"timeout "..r.stage)
    if r.nextAt and t<r.nextAt then return end
    if r.stage=="model" then
        assert(call("STREAMING::IS_MODEL_A_PED","u64->b",look.model)==true,"invalid model")
        call("STREAMING::REQUEST_MODEL","u64->",look.model)
        r.streaming=look.model
        stage(r,"request",4)
    elseif r.stage=="request" then
        if call("STREAMING::HAS_MODEL_LOADED","u64->b",look.model)~=true then return end
        local h=call("VISE::_REQUEST_MODEL_OUTFIT","u64,u32->h",look.model,look.outfit)
        assert(valid(h),"outfit request refused")
        r.request=h
        stage(r,"stream",8)
    elseif r.stage=="stream" then
        if not loaded(r.request) then return end
        collection(r,"collection")
        r.expectedItems={}
        r.insert=1
        stage(r,"build",5)
    elseif r.stage=="build" then
        for i=r.insert,math.min(r.insert+11,#look.pairs) do
            local pair=look.pairs[i]
            assert(call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM","i32,u64->b",r.collection,pair)==true,"insert refused")
            r.expectedItems[pair]=(r.expectedItems[pair] or 0)+1
            r.insert+=1
        end
        if r.insert<=#look.pairs then return end
        table.freeze(r.expectedItems)
        r.seenItems={}
        assert(same(r,r.collection),"collection mismatch")
        assert(call("VISE::_LOAD_OUTFIT_COLLECTION","i32->b",r.collection)==true,"load refused")
        stage(r,"load",5)
    elseif r.stage=="load" then
        local a=call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION","i32->h",r.collection)
        if not valid(a) or not loaded(a) then return end
        r.appearance=a
        stage(r,"create",4)
    elseif r.stage=="create" then
        local q=r.point
        r.before=scan(r,8,32)
        assert(loaded(r.request) and loaded(r.appearance),"lost request")
        local start=now()
        local result=call("VISE::_CREATE_PED","u64,v3,f32->i32",look.model,q.x,q.y,q.z,r.heading)
        if U.perf then U.perf("pilot_create",start,now()) end
        assert(result==1,"creation refused")
        r.queued=true
        stage(r,"find",6)
        r.nextAt=now()+0.025
        r.submitted=now()
        r.lateAt=r.submitted+4
        W.event(r,string.format("queued create_ms=%.2f",(r.submitted-start)*1000))
    elseif r.stage=="find" then
        local late=t>=r.lateAt
        if late and not r.late then
            r.late=true
            W.event(r,"arrival delayed / extended search")
        end
        r.nextAt=t+(if late then 0.1 else 0.05)
        local lookup=if U.perf then now() else nil
        p=discover(r)
        if lookup then U.perf("discovery",lookup,now()) end
        if not p then return end
        assert(owned(p,look.model) and onFoot(p),"lost arrival")
        W.event(r,string.format("created arrival_ms=%.2f",(now()-r.submitted)*1000))
        assert(loaded(r.request) and loaded(r.appearance),"lost request")
        call("ENTITY::SET_ENTITY_VISIBLE","h,b->",p,false)
        local start=now()
        assert(call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED","h,h,b->b",p,r.appearance,false)==true,"apply refused")
        r.applied=now()
        if U.perf then U.perf("application",start,r.applied) end
        W.event(r,string.format("applied apply_ms=%.2f",(r.applied-start)*1000))
        local grounding=if U.perf then now() else nil
        assert(call("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY","h,b->b",p,false)==true,"ground refused")
        if grounding then U.perf("grounding",grounding,now()) end
        call("TASK::TASK_STAND_STILL","h,i32->",p,4000)
        r.nextAt=r.applied+0.25
        stage(r,"first",3)
    else
        assert(onFoot(p),"arrival entered vehicle")
        assert(W.snapshot(r),"ownership changed")
        W.event(r,string.format("%s matched after_ms=%.1f",r.stage,(t-r.applied)*1000))
        if r.stage=="first" then
            r.nextAt=math.max(r.applied+0.5,t+0.25)
            stage(r,"second",3)
        elseif r.stage=="second" then
            -- F21 control: dropping the outfit request can remove components
            -- even with the collection loaded. Keep that request per rider.
            drop(r,"collection")
            r.appearance=nil
            drop(r,"streaming")
            r.nextAt=now()+0.25
            stage(r,"retained",3)
        else
            assert(r.stage=="retained","invalid stage")
            call("ENTITY::RESET_ENTITY_ALPHA","h->",p)
            call("ENTITY::SET_ENTITY_VISIBLE","h,b->",p,true)
            return p
        end
    end
end

-- Per-poll work only. The existing arrival and ready logs include waits.
local stages={model="model",request="request",stream="stream",build="collection_build",load="collection_load"}
function W.advance(r)
    local name=U.perf and stages[r.stage]
    if not name then return advance(r) end
    local start=now()
    local result=advance(r)
    U.perf(name,start,now())
    return result
end

return W
