-- One outstanding create request at most. No mutation until a unique arrival is identified.
local N=require("rydeme/vans/vehicle")
local P=require("rydeme/vans/plan")
local looks=require("rydeme/vans/fixtures")
local call=N.call
local A={}
local release={
    set={"ITEMSETS::DESTROY_ITEMSET","i32->"},
    sample={"MISC::_RELEASE_OUTFIT_COLLECTION","i32->"},
    collection={"MISC::_RELEASE_OUTFIT_COLLECTION","i32->"},
    request={"MISC::_RELEASE_OUTFIT_REQUEST","h->"},
    streaming={"STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->"},
}
local function drop(r,key)
    if r[key]==nil then return end
    local spec=release[key]
    call(spec[1],spec[2],r[key])
    r[key]=nil
end
local function drain(r)
    local ok=true
    for _,key in {"set","sample","collection","request","streaming"} do
        if not pcall(drop,r,key) then ok=false end
    end
    return ok
end
function A.outside(p)
    return call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p,false,false,false)==false
end
function A.inside(p,v)
    return call("PED::IS_PED_IN_VEHICLE","h,h,b,b,b->b",p,v,false,false,false)==true
end
local function match(p,model)
    return N.exists(p) and N.model(p)==model and call("PED::IS_PED_A_PLAYER","h->b",p)==false
        and p~=call("PLAYER::PLAYER_PED_ID","->h")
        and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",p)==true
end
function A.owned(r)
    if r.lost or not r.p or r.deleted then return false end
    if not match(r.p,r.look.model) then r.lost=true return false end
    return true
end
function A.alive(r)
    assert(A.owned(r),"rider_identity_"..r.id)
    assert(call("PED::IS_PED_DEAD_OR_DYING","h,b->b",r.p,true)==false,"rider_injured_"..r.id)
    assert(call("ENTITY::IS_ENTITY_VISIBLE","h->b",r.p)==true,"invisible_"..r.id)
end
local function scan(r,radius,kind)
    assert(not r.set,"scan_pending")
    local q=r.point
    local set=call("ITEMSETS::CREATE_ITEMSET","b->i32",true)
    assert(set>=0,"itemset_refused")
    r.set=set
    assert(call("ITEMSETS::IS_ITEMSET_VALID","i32->b",set)==true,"invalid_set")
    local count=call("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",q.x,q.y,q.z,radius,set,kind)
    local size=call("ITEMSETS::GET_ITEMSET_SIZE","i32->i32",set)
    assert(count>=0 and size>=0 and size<=48 and (count==0)==(size==0),"scan_incomplete")
    local snapshot={}
    if kind==1 then
        for i=0,size-1 do
            local item=call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",i,set)
            local h=call("MISC::_GET_PED_FROM_INDEXED_ITEM","i32->h",item)
            if not N.exists(h) then
                drop(r,"set")
                return nil
            end
            snapshot[h]=true
        end
    end
    drop(r,"set")
    return snapshot,size
end
local function discover(r)
    local seen=scan(r,1.1,1)
    if not seen then return end
    local found
    for p in seen do
        if not r.before[p] and match(p,r.look.model) and A.outside(p)
            and call("ENTITY::IS_ENTITY_VISIBLE","h->b",p)==false then
            local q=N.pos(p)
            if P.distance(q,r.point)^2+(q.z-r.point.z)^2<1.21 then
                if found then r.ambiguous=true error("ambiguous_spawn") end
                found=p
            end
        end
    end
    if found then
        r.p=found
        r.before=nil
        r.queued=false
    end
end
local function collection(r,key)
    assert(not r[key],"collection_pending")
    local c=call("MISC::_REQUEST_OUTFIT_COLLECTION","->i32")
    assert(c>=0 and bit32.band(c,65535)~=65535,"collection_refused")
    r[key]=c
    return c
end
local function valid(h)
    return type(h)=="string" and #h==16 and h~=string.rep("\0",16)
end
local function loaded(h)
    return valid(h) and call("MISC::_HAS_OUTFIT_REQUEST_LOADED","h->b",h)==true
end
function A.verify(r)
    assert(A.owned(r) and loaded(r.request),"appearance_lost_"..r.id)
    local sample=collection(r,"sample")
    assert(call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION","h,i32->b",r.p,sample)==true,"copy_outfit")
    local left={}
    for _,pair in r.look.pairs do left[pair]=(left[pair] or 0)+1 end
    for i=0,#r.look.pairs do
        local key=call("VISE::_GET_OUTFIT_COLLECTION_ITEM","i32,i32->u64",sample,i)
        if i==#r.look.pairs then
            assert(key=="0x0000000000000000","extra_components")
        else
            assert(left[key] and left[key]>0,"outfit_changed_"..r.id)
            left[key]-=1
        end
    end
    drop(r,"sample")
end
function A.new(i,seat,fixture,point,t)
    return {id=i,seat=seat,original=seat,look=looks[(fixture+i-2)%#looks+1],
        point=point,started=t,stage="model"}
end
function A.prepare(r,v,t,log)
    local look=r.look
    assert(t-r.started<=25,"spawn_timeout_"..r.stage)
    if r.stage=="model" then
        assert(call("STREAMING::IS_MODEL_A_PED","u64->b",look.model)==true,"ped_model")
        call("STREAMING::REQUEST_MODEL","u64->",look.model)
        r.streaming=look.model
        r.stage="request"
    elseif r.stage=="request" then
        if not call("STREAMING::HAS_MODEL_LOADED","u64->b",look.model) then return end
        local h=call("VISE::_REQUEST_MODEL_OUTFIT","u64,u32->h",look.model,look.outfit)
        assert(valid(h),"outfit_refused")
        r.request=h
        r.stage="build"
    elseif r.stage=="build" then
        if not loaded(r.request) then return end
        if not r.collection then collection(r,"collection") r.nextPair=1 end
        for i=r.nextPair,math.min(r.nextPair+11,#look.pairs) do
            assert(call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM","i32,u64->b",r.collection,look.pairs[i]),"item_refused")
            r.nextPair+=1
        end
        if r.nextPair>#look.pairs then
            assert(call("VISE::_LOAD_OUTFIT_COLLECTION","i32->b",r.collection),"load_refused")
            r.stage="create"
        end
    elseif r.stage=="create" then
        local a=call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION","i32->h",r.collection)
        if not loaded(a) then return end
        r.appearance=a -- borrowed from collection
        local q=r.point
        -- The operator confirmed this strip. A road flag can cover a clear
        -- parking bay, so check live pedestrians and vehicles at creation.
        r.before=assert(scan(r,8,1),"pre_scan")
        for p in r.before do assert(P.distance(N.pos(p),q)>1.15,"ped_at_spawn") end
        local _,vehicles=scan(r,1.25,2)
        assert(vehicles==0,"vehicle_at_spawn")
        local pos=N.pos(v)
        local heading=math.atan2(q.x-pos.x,pos.y-q.y)
        r.queued=true
        r.sent=t
        local accepted=call("VISE::_CREATE_PED","u64,v3,f32->i32",look.model,q.x,q.y,q.z,heading)
        if accepted~=1 then
            if accepted==0 then r.queued=false end
            error("create_refused")
        end
        log("queued","r="..r.id.." seat="..r.seat.." model="..look.model.." at="..N.xyz(q))
        r.stage="find"
    elseif r.stage=="find" then
        assert(t-r.sent<6,"arrival_timeout")
        discover(r)
        if not r.p then return end
        assert(A.owned(r) and loaded(r.request) and loaded(r.appearance),"arrival_changed")
        call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",r.p,true)
        assert(call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED","h,h,b->b",r.p,r.appearance,false),"apply_refused")
        assert(call("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY","h,b->b",r.p,false),"ground_refused")
        call("TASK::TASK_STAND_STILL","h,i32->",r.p,600000)
        r.stage="check"
        r.next=t+0.35
    elseif t>=r.next then
        assert(A.outside(r.p),"not_on_foot")
        A.verify(r)
        if r.stage=="check" then
            drop(r,"collection")
            r.appearance=nil
            drop(r,"streaming")
            r.stage="retained"
            r.next=t+0.35
        else
            call("ENTITY::RESET_ENTITY_ALPHA","h->",r.p)
            call("ENTITY::SET_ENTITY_VISIBLE","h,b->",r.p,true)
            r.ready=true
            log("ready",string.format("r=%d seat=%d build_s=%.2f outfit=%08X",r.id,r.seat,t-r.started,look.outfit))
        end
    end
end

function A.leave(r,v)
    assert(A.owned(r) and N.parked(v) and A.inside(r.p,v),"unsafe_leave")
    call("TASK::TASK_LEAVE_VEHICLE","h,h,i32,u64,u64,u64,i32->",r.p,v,0,0,0,0,0)
end
-- Only a positively identified, on-foot lab actor can be deleted. Verify disappearance later.
function A.remove(r)
    if r.done then return true end
    if r.deleted then
        if call("ENTITY::DOES_ENTITY_EXIST","h->b",r.p)~=false then return false end
    elseif r.p then
        assert(A.owned(r) and A.outside(r.p),"unsafe_remove")
        call("ENTITY::DELETE_ENTITY","buf->",buffer.fromstring(r.p))
        r.deleted=true
        return false
    end
    if not drain(r) then return false end
    r.done=true
    return true
end
-- Abort cleanup also polls a single delayed creation. At expiry, unblock and relinquish
-- a still-seated actor without forcing an exit. Any unresolved state interlocks new tests.
function A.abort(r,base,t,final)
    if r.done then return true end
    -- A character switch can invalidate the previous world's identity assumptions.
    local read,driver=pcall(call,"PLAYER::PLAYER_PED_ID","->h")
    if not read or driver~=base.d or r.interrupted then
        r.interrupted=true
        if final then drain(r) end
        return false
    end
    if r.queued then
        if not r.ambiguous and not r.set then pcall(discover,r) end
        if r.queued then
            if final then drain(r) end
            return false
        end
    end
    local ok,done=pcall(function()
        if not r.p or r.deleted then return A.remove(r) end
        if not A.owned(r) then return false end
        if A.outside(r.p) then
            if N.exists(base.v) and N.model(base.v)==base.model then
                for s=0,base.limit-1 do
                    if N.occupant(base.v,s)==r.p then return false end
                end
            end
            return A.remove(r)
        end
        if not final and not r.abortLeave and N.exists(base.v) and N.model(base.v)==base.model
            and N.parked(base.v) and A.inside(r.p,base.v) then
            A.leave(r,base.v)
            r.abortLeave=t
        end
        return false
    end)
    if ok and done then return true end
    if final then
        pcall(function()
            if A.owned(r) then
                call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",r.p,false)
                call("ENTITY::SET_PED_AS_NO_LONGER_NEEDED","buf->",buffer.fromstring(r.p))
            end
        end)
        drain(r)
    end
    return false
end
return A
