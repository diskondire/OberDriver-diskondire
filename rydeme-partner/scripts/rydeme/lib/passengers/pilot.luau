--!nonstrict
-- Optional local catalogue. Paid drivers use contextual selection with donor fallback.
local Config = require("rydeme/core/config")
local Profiles = require("rydeme/career/profiles")
local H = require("vise_helpers")
local U = require("rydeme/core/util")
local W = require("rydeme/passengers/wardrobe")
local Fare = require("rydeme/passengers/fare")
local Group = require("rydeme/dispatch/group")
local Cabs = require("rydeme/vehicles/cabs")
local Exit = require("rydeme/passengers/exit")
local Board = require("rydeme/passengers/boarding")
local Walk = require("rydeme/passengers/walk")
local Cleanup = require("rydeme/passengers/cleanup")
local Pilot = {}
local stages={[""]=0,A=1,B=2,C=3}
local totals={270,339,467,521}
local stage=stages[Config.wardrobeExpansion or ""]
local unavailable=Config.wardrobeTest34 and stage==nil
if unavailable then
    U.log("Wardrobe unavailable: unknown expansion stage")
elseif Config.wardrobePilot and Config.wardrobeTest34 then
    U.log("Wardrobe all profiles / contextual selection / "..totals[stage+1].." models")
elseif Config.wardrobePilot and Config.wardrobePhaseOne then
    U.log("Phase 1 enabled for Developer rides only / 69 preferred looks")
end

-- Jobs change between Pool stops. The ticket and each individual rider survive the change.
local requests, draining, blocked = {}, {}, {}
local attempted = setmetatable({}, {__mode="k"})
local pickPurpose,classification,pickProfile
local pick, recover
local pendingExit,nextExit=0,math.huge
local EXIT_LIMIT=3 -- one full Group awaiting handoff
-- Keep a failed model out of subsequent draws
-- for this script session, including across save loads. Never change the donor pool.
local histories,legacyCoverage={},{}
local function profile()
    return if Profiles.dev() then 3 else Profiles.id
end
-- Cosmetic history never shares a record with career progress or receipts.
local function historyFor(id,index)
    if histories[id] then return histories[id] end
    local h={key="rydeme_riders_v1_"..id,coverage={},heads={},recent={},families=table.clone(index.families),ages={}}
    histories[id]=h
    if not vise.storage then return h end
    local ok,saved=pcall(vise.storage.get,h.key)
    if ok and type(saved)=="table" then
        for i=1,12 do
            local key=saved[tostring(i)]
            if type(key)=="string" and index.permissions[key] then
                local family=saved["f"..i]
                if type(family)~="string" or #family~=18 then family=index.families[key] end
                table.insert(h.recent,{model=key,family=family})
                h.ages[key]=#h.recent
                if family then h.ages[family]=#h.recent end
            end
        end
    end
    return h
end

local function remember(r)
    local h=r.history
    if not h then return end
    if #h.recent==12 then table.remove(h.recent,1) end
    table.insert(h.recent,{model=r.look.model,family=r.look.family})
    table.clear(h.ages)
    local saved={}
    for i,row in ipairs(h.recent) do
        saved[tostring(i)],saved["f"..i]=row.model,row.family
        h.ages[row.model]=i
        if row.family then h.ages[row.family]=i end
    end
    if vise.storage and not h.sessionOnly then
        local ok,written=pcall(vise.storage.set,h.key,saved)
        if not ok or written~=true then
            h.sessionOnly=true
            U.log("Passenger history unavailable / session only")
        end
    end
end
local rejected={}
local function reject(r,reason)
    rejected[r.look.model]=true
    pick=nil
    W.event(r,"disabled for session / "..reason)
end
local function enabled()
    if Config.wardrobePilot~=true or not (Profiles.dev() or Config.wardrobeTest34==true) or not vise.gameui then return false end
    local ok,mission=pcall(vise.gameui.mission_flag)
    return ok and mission==false
end

function Pilot.strict()
    return Config.wardrobePilot==true and Config.wardrobeTest34==true and Profiles.dev()
        and Profiles.value(12)~="Unrestricted"
end

-- Strict also forbids street fallback. Only the Developer diagnostic has that veto.
local function contextual()
    return Config.wardrobePilot==true and Config.wardrobeTest34==true
        and (not Profiles.dev() or Pilot.strict())
end

-- Use the same primary endpoints as dispatch classification. Preserve resolved
-- lodging and airport context, including any intermediate pickups.
function Pilot.tripContext(plan)
    if plan.context or not contextual() then return plan.context end
    return {pickup=plan.pick.result.tag,dropoff=plan.dest.result.tag,period=plan.period}
end

local function bookingPurpose(info)
    local purpose=info.purpose or "Standard"
    if purpose=="Airport transfer" or purpose=="Business" then return purpose end
    local stay=info.context and info.context.accommodation
    if stay then return if stay=="Resort" then "Resort" else "Hospitality" end
    return purpose
end

-- All profiles share immutable catalogue data. Its modules are fixed for
-- the life of the script. Never cache a draw, selector cursor or rejection.
local trialIndex
local function catalogue(trial,full)
    if trial and trialIndex then return trialIndex end
    local models,phases,permissions,families={},{},{},{}
    local function add(data,phase,count)
        assert(#data.models==count,"incorrect pilot size")
        phases[phase]=true
        for _,m in ipairs(data.models) do
            local look=m.looks[1]
            assert(not permissions[m.model] and m.phase==phase and m.preferred==look.outfit
                and (look.screen=="everyday" or ((phase==3 or phase==5) and look.screen=="sport"))
                and data.allow[m.model][m.preferred]==true,"invalid pilot")
            for i=2,#m.looks do
                local alt=m.looks[i]
                assert(trial and phase~=5 and alt.verified==true and type(alt.jobs)=="table"
                    and (alt.screen=="everyday" or (phase==3 and alt.screen=="sport" and alt.jobs.Leisure))
                    and alt.cue~="equipment"
                    and data.allow[m.model][alt.outfit]==true,"invalid alternate")
            end
            families[m.model]=look.family
            permissions[m.model]=data.allow[m.model]
            table.insert(models,m)
        end
    end
    if trial then
        add(require("rydeme/pilot/phase3_01"),3,198)
        add(require("rydeme/pilot/phase4_02"),4,72)
        if stage>=1 then add(require("rydeme/pilot/phase_one_69"),1,69) end
        if stage>=2 then add(require("rydeme/pilot/phase_two"),2,128) end
        if stage>=3 then add(require("rydeme/pilot/phase_five"),5,54) end
    elseif full then
        add(require("rydeme/pilot/phase_one_69"),1,69)
    else
        add(assert(Config.citySixFixture,"City Six is an offline fixture"),1,6)
    end
    local index={models=table.freeze(models),phases=table.freeze(phases),permissions=table.freeze(permissions),
        families=table.freeze(families)}
    if trial then
        index.jobs,index.styled={},{}
        trialIndex=index
    end
    return index
end

local function eligible(index,purpose,rules)
    if not rules then return index.models end
    if index.jobs[purpose] then return index.jobs[purpose] end
    local models={}
    for _,m in ipairs(index.models) do
        local rule=rules[m.model]
        assert(rule and rule.outfit==m.preferred,"missing preferred outfit classification")
        local matches=rule.jobs[purpose]
        if not matches then
            for i=2,#m.looks do
                if m.looks[i].jobs[purpose] then matches=true break end
            end
        end
        if not matches then continue end
        -- No verified worksite or water-access endpoints exist in the current
        -- planner. Keep these outfits out of Strict even after coverage rotates.
        if rule.cue=="equipment" or rule.tag=="marine gear" then continue end
        -- Share one immutable contextual row across purposes. Keep the
        -- original style for Unrestricted and the original catalogue order.
        if not index.styled[m.model] then
            local row=table.clone(m)
            row.style=rule.tag
            row.strictCue=rule.cue
            row.jobs=rule.jobs
            index.styled[m.model]=table.freeze(row)
        end
        table.insert(models,index.styled[m.model])
    end
    if #models>0 then index.jobs[purpose]=table.freeze(models) end
    return models
end

local function prepareSelector(j)
    local purpose=if contextual() then bookingPurpose(j.info) else nil
    local id=profile()
    if not pick or pickPurpose~=purpose or pickProfile~=id then
        local rules=if purpose then require("rydeme/pilot/context") else nil
        W.supported()
        local trial=Config.wardrobeTest34==true
        local full=Config.wardrobePhaseOne==true
        local selector=require("rydeme/pilot/selector")
        local index=catalogue(trial,full)
        local history=if trial then historyFor(id,index) else nil
        local models=eligible(index,purpose,rules)
        local allowed={}
        for _,m in ipairs(models) do
            if not rejected[m.model] then allowed[m.model]=index.permissions[m.model] end
        end
        local session=if full or trial then require("rydeme/locations/pick").session or 0 else 0
        -- Stage C has no native appearance evidence. Apply its context gate
        -- on every draw, even when Unrestricted reuses a selector across jobs.
        local pending
        if trial and stage==3 then
            local contexts=require("rydeme/pilot/context")
            pending=function(model,info)
                local rule=contexts[model.model]
                local purpose=bookingPurpose(info)
                if model.looks[1].screen=="sport" and purpose~="Leisure" then return false end
                return rule and rule.outfit==model.preferred and rule.jobs[purpose]==true
            end
        end
        pick=selector.new(models,index.phases,allowed,521+session%1000000,not trial,
            if trial then history.coverage elseif full then legacyCoverage else nil,trial,pending,history,purpose)
        pickPurpose,classification,pickProfile=purpose,rules,id
    end
end

-- Only compile one catalogue module per tick. Never draw a passenger here.
local warmModules={
    {"selector",function() return require("rydeme/pilot/selector") end},
    {"context",function() return require("rydeme/pilot/context") end},
    {"phase3_01",function() return require("rydeme/pilot/phase3_01") end},
    {"phase4_02",function() return require("rydeme/pilot/phase4_02") end},
    {"phase_one_69",function() return require("rydeme/pilot/phase_one_69") end},
    {"phase_two",function() return require("rydeme/pilot/phase_two") end},
    {"phase_five",function() return require("rydeme/pilot/phase_five") end},
}
local warmIndex=1
function Pilot.preload(offer)
    if unavailable or not Config.wardrobePilot or not Config.wardrobeTest34 then return end
    local entry=if warmIndex<=4+(stage or 0) then warmModules[warmIndex] else nil
    local name=if entry then "rydeme/pilot/"..entry[1] else nil
    if not name and not (offer and offer.info) then return end
    local start=vise.time.clock()
    local ok,err
    if name then
        ok,err=pcall(entry[2])
        warmIndex+=1
    else
        if pick and pickProfile==profile() and pickPurpose==(if contextual() then bookingPurpose(offer.info) else nil) then return end
        ok,err=pcall(prepareSelector,offer)
    end
    if U.perf then U.perf(if name then "preload" else "eligibility",start,vise.time.clock()) end
    if not ok then
        unavailable=true
        U.log("Wardrobe preload failed: "..tostring(err))
    else
        U.log(string.format("Wardrobe preload %s ms=%.3f",name or pickPurpose or "Unrestricted",
            (vise.time.clock()-start)*1000))
    end
end

local function choose(j)
    prepareSelector(j)
    local a,b=j.excludeModel,j.otherModel
    for _,entry in Cleanup.records() do
        local r=entry.owner
        if not r then continue end
        if r.ticket==j.ticket then
            if not a then a=r.look.model elseif a~=r.look.model then b=r.look.model end
        end
    end
    return pick(j.info,a,b)
end

local function drainingUnsafe()
    for r in draining do
        if not r.isolated or r.ambiguous or r.incomplete then return true end
    end
    return false
end

-- One active booking. These slots hold streaming resources only, never peds.
-- Alternate companion work so a tick runs at most one extra wardrobe stage.
local batch
-- A held callback skips Pilot.tick. Menu/map suspension may instead skip all
-- callbacks. Only discount wall time not accounted for by active progress.
local held=false
function Pilot.pause()
    held=batch~=nil or next(requests)~=nil
end

local function resume(r,t)
    local elapsed=t-(r.checkedAt or r.started)
    local progress=math.max(0,U.clock-r.progress)
    r.checkedAt,r.progress=t,U.clock
    local gap=elapsed-progress
    if gap<=0 or (not held and (gap<U.STOOD_MIN or (progress>0 and U.stood==0))) then return end
    r.suspended=(r.suspended or 0)+gap
    r.deadline+=gap
    if r.nextAt then r.nextAt+=gap end
    if r.queued then r.lateAt+=gap end
end

local function dropBatch()
    if not batch then return end
    for _,r in batch.slots do
        W.release(r)
    end
    batch=nil
end

local function warmGroup(j,lead)
    local second=pick(j.info,lead.look.model,nil)
    if not second or blocked[second.model] then return end
    local third=pick(j.info,lead.look.model,second.model)
    if not third or blocked[third.model] then return end
    batch={ticket=j.ticket,cab=j.cab,player=lead.player,profile=lead.profile,purpose=pickPurpose,jobPurpose=bookingPurpose(j.info),slots={},cursor=2}
    for i,look in {second,third} do
        batch.slots[i+1]={look=look,ticket=j.ticket,ordinal=i+1,stage="model",
            started=lead.started,progress=U.clock,deadline=lead.started+4}
    end
end

local function failureStage(r)
    if r.stage=="model" or r.stage=="request" then return "model preparation" end
    if r.stage=="create" then return "creation" end
    if r.stage=="find" then return if r.ped then "arrival or outfit application" else "arrival unconfirmed" end
    if r.ped then return "outfit verification" end
    return "outfit preparation"
end

function Pilot.failureStage(j)
    local r=requests[j]
    return if r then failureStage(r) else nil
end

local function warmTick()
    if not batch then return end
    local t=vise.time.clock()
    if unavailable or batch.profile~=profile() or pendingExit>=EXIT_LIMIT or W.hasReleases() or not enabled() or drainingUnsafe() or H.player_ped()~=batch.player
        or H.current_vehicle(batch.player)~=batch.cab then dropBatch() return end
    -- Both companions age even though only one advances per tick.
    for _,slot in batch.slots do resume(slot,t) end
    for _=1,2 do
        local i=batch.cursor
        batch.cursor=5-i
        local r=batch.slots[i]
        if not r then continue end
        if t>=r.deadline then W.event(r,if r.stage=="create" then "preparation expired / unused prepared look" else "preparation expired / "..failureStage(r)) dropBatch() return end
        if r.stage=="create" then continue end
        local ok,err=pcall(W.advance,r)
        if not ok then
            W.event(r,"preparation stopped: "..failureStage(r).." / "..tostring(err))
            dropBatch()
        elseif r.stage=="create" then
            r.deadline=r.started+(r.suspended or 0)+20
            W.event(r,string.format("prepared_ms=%.1f",(t-r.started)*1000))
        end
        return
    end
end

local function takeWarm(j,ordinal)
    if not batch then return end
    local r=batch.slots[ordinal]
    local purpose=if contextual() then bookingPurpose(j.info) else nil
    local families=histories[batch.profile].families
    local family=r and r.look.family
    if not r or j.ticket~=batch.ticket or j.cab~=batch.cab or purpose~=batch.purpose or batch.profile~=profile()
        or (family and (family==families[j.excludeModel] or family==families[j.otherModel]))
        or (r.look.phase==5 and bookingPurpose(j.info)~=batch.jobPurpose)
        or vise.time.clock()>=r.deadline or rejected[r.look.model] or blocked[r.look.model]
        or r.look.model==j.excludeModel or r.look.model==j.otherModel then
        dropBatch()
        return
    end
    batch.slots[ordinal]=nil
    if not next(batch.slots) then batch=nil end
    return r
end

function Pilot.begin(j,prepare,heading)
    if requests[j] then return true end
    if pendingExit>=EXIT_LIMIT then return false end
    local strict=Pilot.strict()
    local attempts=attempted[j] or 0
    if attempts>=(if strict then 2 else 1) or unavailable or W.hasReleases() or not enabled() or drainingUnsafe() then return false end
    attempted[j]=attempts+1
    if recover then
        recover=false
        if not strict then return false end
    end
    local heap=W.heap()
    local driver=H.player_ped()
    if not driver or H.current_vehicle(driver)~=j.cab then dropBatch() return false end
    local ordinal=j.ordinal or (if j.third then 3 elseif j.first then 2 else 1)
    local warm=takeWarm(j,ordinal)
    if W.hasReleases() then return false end
    local ok,look=true,nil
    if warm then look=warm.look else ok,look=pcall(choose,j) end
    if not ok then
        unavailable=true
        U.log("Wardrobe unavailable: "..tostring(look))
        return false
    end
    if not look or blocked[look.model] then return false end
    local point=prepare(j)
    local t=vise.time.clock()
    local r=warm or {look=look,ticket=j.ticket,ordinal=ordinal,started=t,progress=U.clock,deadline=t+4,stage="model"}
    r.profile=profile()
    if Config.wardrobeTest34 then r.history=histories[r.profile] end
    r.player,r.cab,r.point,r.heading=driver,j.cab,point,heading(j,point)
    requests[j]=r
    if warm then
        W.event(r,"prepared handoff stage="..r.stage)
        if r.stage=="create" then r.deadline=t+4 end
        r.lastPoll=t
    elseif ordinal==1 and j.info.kind=="Group" and j.info.pax==3 and Config.wardrobeTest34 then
        local prepared,err=pcall(warmGroup,j,r)
        if not prepared then dropBatch() W.event(r,"preparation skipped: "..tostring(err)) end
    end
    j.phase,j.timer="find",0
    W.event(requests[j],"request heap_kib="..heap.." components="..#look.pairs.." context="..(pickPurpose or "Unrestricted").." class="..(if classification then look.tag or classification[look.model].tag else "any").." profile="..r.profile)
    return true
end

-- A timed-out VISE creation has no cancellation token. Quarantine its model instead of
-- allowing a later donor scan to claim an unidentified arrival.
function Pilot.blocked(model)
    return next(draining)~=nil or blocked[model]==true
end

-- Ordinary creation also returns no token. Do not let a subsequent provider
-- claim an ambiguous or late arrival of this model in the same world.
function Pilot.quarantine(model)
    if not model or blocked[model] then return end
    blocked[model]=true
    U.log("Ordinary passenger arrival unresolved / model quarantined until load")
end

local function drain(r)
    local clean=W.release(r)
    local ok,done=pcall(W.discard,r)
    -- A failed arrival scan can itself have acquired an item set.
    if not ok and r.set then clean=W.release(r) end
    if clean and ok and done and not r.queued then
        draining[r]=nil
        blocked[r.look.model]=nil
        W.event(r,"acquisition cleanup confirmed")
    elseif clean and ok and r.isolated and r.queued and not r.ambiguous and not r.incomplete
        and (r.emptyScans or 0)>=3 and vise.time.clock()>=r.stop then
        -- The host has no cancellation token. Keep this hash blocked and never
        -- adopt or delete a guessed entity. Unrelated models may continue.
        draining[r]=nil
        W.event(r,"late arrival unresolved / model quarantined")
    elseif r.ambiguous or (r.queued and vise.time.clock()>=r.deadline) or vise.time.clock()>=r.stop then
        W.event(r,"cleanup unconfirmed, pilot suspended")
        unavailable=true
        draining[r]=nil
    else
        r.retry=U.clock+0.1
    end
end

function Pilot.cancel(j)
    local r=requests[j]
    if batch and batch.ticket==j.ticket and (r or not j.ordinal) then dropBatch() end
    if not r then
        if j.phase=="find" and j.before and j.spawnQueuedAt then
            Pilot.quarantine(j.model)
            j.before,j.phase=nil,"pickup"
        end
        return
    end
    if j.ordinal then
        j.acquisitionFailure=if j.placementFailure then "position invalidated" else failureStage(r)
    end
    requests[j]=nil
    if j.ticket==r.ticket then j.phase,j.timer="pickup",0 end
    blocked[r.look.model]=true
    r.stop=vise.time.clock()+4
    if r.isolated then r.deadline=r.stop end
    draining[r]=true
    drain(r)
end

local function distanceInterruption(j,r)
    local at=U.position(r.cab)
    if not at then return nil end
    local distance=U.distance(at,j.pickup)
    local limit=Group.pickupRange(j.info.kind)
    if distance>limit then
        return string.format("distance interrupted distance_m=%.2f limit_m=%d",distance,limit)
    end
    return false
end

function Pilot.poll(j)
    local r=requests[j]
    if not r then return false end
    local advanced,interruption=false,nil
    local ok,ped=pcall(function()
        assert(j.phase=="find" and j.ticket==r.ticket and j.cab==r.cab and r.profile==profile() and enabled(),"interrupted")
        assert(H.player_ped()==r.player and H.current_vehicle(r.player)==r.cab and U.exists(r.cab),"vehicle changed")
        if r.stage=="create" then
            interruption=distanceInterruption(j,r)
            assert(interruption~=nil,"cab position unavailable")
            if interruption then return nil end
            if j.checkPlacement then
                local valid,reason=pcall(j.checkPlacement,r.point)
                if not valid or reason then
                    j.placementFailure=if valid then reason else "placement check unavailable"
                    interruption="placement changed / "..j.placementFailure
                    return nil
                end
            end
        end
        advanced=true
        local result=W.advance(r)
        if r.queued and not r.groupQueuedAt and j.info.kind=="Group" then
            r.groupQueuedAt=U.clock
            -- A slow preparation can outlast the retry delay. Even a rider
            -- rejected after submission must respect the physical queue gap.
            if j.ordinal then j.createAt=math.max(j.createAt or 0,U.clock+Config.groups.spawnGap) end
        end
        return result
    end)
    local fallback=if Pilot.strict() then " context retry" else " donor fallback"
    if interruption then
        W.event(r,interruption..fallback)
        Pilot.cancel(j)
        return true,nil,true
    elseif not ok then
        if advanced then reject(r,r.stage.." / "..tostring(ped)) end
        W.event(r,r.stage.." failed,"..fallback..": "..failureStage(r).." / "..tostring(ped))
        Pilot.cancel(j)
        return true,nil,true
    elseif ped then
        requests[j]=nil
        if not Cleanup.attach(r) then
            -- A duplicate handle is never ours to delete or replace.
            unavailable=true
            W.release(r)
            W.event(r,"arrival already owned, pilot suspended")
            j.phase,j.timer="pickup",0
            return true,nil,true
        end
        r.detailed=Profiles.value(11)=="Detailed"
        j.model,j.source=r.look.model,nil
        j.groupQueuedAt=r.groupQueuedAt
        W.event(r,string.format("ready_ms=%.1f max_poll_gap_ms=%.1f heap_kib=%s",
            (vise.time.clock()-r.started)*1000,r.maxGap*1000,W.heap()))
        return true,ped
    end
    return true
end

function Pilot.reserve(ped,cab,index)
    if not Cleanup.reserve(ped,cab,index) then return false end
    local r=Cleanup.owner(ped)
    if not r then return true end
    -- The reservation lives on the owner, including while an exit is pending.
    for _,entry in Cleanup.records() do
        local other=entry.owner
        if not other then continue end
        if other~=r and other.cab==cab and other.seat==index then return false end
    end
    if r.closing or r.cab~=cab or not W.owned(r)
        or not Group.available(cab,index,nil) then return false end
    local ok,who=U.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",cab,index)
    if not ok or (who and vise.native.handle_valid(who)) then return false end
    r.seat=index
    return true
end

local function seated(r,observed)
    local cab,ped=r.cab,r.ped
    if not r.seat or H.current_vehicle(ped)~=cab then return false end
    local ok,inside=U.call("PED::IS_PED_IN_VEHICLE","h,h,b,b,b->b",ped,cab,false,false,false)
    return ok and inside==true and Group.confirmed(cab,ped,observed,r.seat)==r.seat
end

local function inspect(r)
    local ok,why=pcall(W.snapshot,r)
    if not ok then
        reject(r,"ride check / "..tostring(why))
        -- Never swap an accepted rider mid-journey. The next acquisition uses the donor path.
        recover=true
        W.release(r,true) -- the rider may still be seated
        return false
    end
    return why==true
end

local function belongs(j,ped)
    local r=Cleanup.owner(ped)
    return not r or (r.ticket==j.ticket and not r.closing and r.cab==j.cab)
end

function Pilot.confirm(j,settling)
    if not Cleanup.hasOwners() then return true end
    if not belongs(j,j.fare) or not belongs(j,j.first) or not belongs(j,j.third) then return false end
    for ped,entry in Cleanup.records() do
        local r=entry.owner
        if not r then continue end
        if r.ticket~=j.ticket or r.closing then continue end
        if r.cab~=j.cab or (ped~=j.fare and ped~=j.first and ped~=j.third)
            or not W.owned(r) or not seated(r) then return false end
        if (not r.boarded or settling or r.recheck) and not inspect(r) then return false end
        r.recheck=nil
        local ok,driver=U.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",r.cab,-1)
        if not ok or driver~=r.player or H.player_ped()~=driver or H.current_vehicle(driver)~=r.cab then return false end
        if settling then W.event(r,"settlement match") end
        if not r.boarded then
            W.event(r,"seat verified seat="..r.seat)
            r.boarded=true
            remember(r)
            -- One delayed stability sample per rider. Detailed diagnostics
            -- optionally continue sampling every five seconds.
            r.nextCheck=U.clock+5
        end
    end
    return true
end

-- The game loop calls this only after a large position jump resolves
-- without a save load. A real reload discards the previous generation.
function Pilot.recheck()
    for _,entry in Cleanup.records() do
        local r=entry.owner
        if r and not r.closing then r.recheck=true end
    end
end

function Pilot.watch(j)
    if not Cleanup.hasOwners() then return true end
    -- One read-only observation pass, never shared with actions, settlement
    -- or a second watch (even with the same U.clock). Identity stays per ped.
    local eligible,observed=false,nil
    for ped,entry in Cleanup.records() do
        local r=entry.owner
        if not r then continue end
        if r.ticket~=j.ticket or r.closing then
            if ped==j.fare or ped==j.first or ped==j.third then return false end
            continue
        end
        if r.cab~=j.cab or not W.owned(r,r.player) then return false end
        if j.phase=="leave" or j.exiting==ped then continue end
        if not eligible then
            if not enabled() then return false end
            eligible=true
        end
        if r.boarded then
            if r.recheck or U.clock>=(r.probe or 0) then
                r.probe=U.clock+0.2
                if j.first and not observed then observed={} end
                if not seated(r,observed) then return false end
            end
            if r.recheck or (r.nextCheck and U.clock>=r.nextCheck) then
                -- Snapshot acquires, copies and releases an outfit collection.
                eligible,observed=false,nil
                if not inspect(r) then return false end
                W.event(r,if r.recheck then "post-jump match" else "in-ride match")
                r.recheck=nil
                r.nextCheck=if r.detailed then U.clock+5 else nil
            end
        else
            local vehicle=H.current_vehicle(ped)
            if vehicle and vehicle~=r.cab then return false end
            if r.seat then
                local ok,who=U.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",r.cab,r.seat)
                if not ok or (who and who~=ped and vise.native.handle_valid(who)) then return false end
            end
        end
    end
    return true
end

function Pilot.safe(ped)
    local r=Cleanup.owner(ped)
    return not r or W.owned(r)
end

function Pilot.tracked(ped)
    return Cleanup.owner(ped)~=nil
end

local NO_VEHICLE=string.rep("\0",16)
-- A missing vehicle and a failed query must not authorize the same action.
local function exitState(r)
    local ped=r.ped
    local ok,inside=U.call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)
    if not ok then return "unknown" end
    if inside==true then return "inside" end
    if inside~=false then return "unknown" end
    local read,vehicle=U.call("PED::GET_VEHICLE_PED_IS_USING","h,b->h",ped,false)
    if not read or vehicle~=NO_VEHICLE then return "unknown" end
    local known,exists=U.call("ENTITY::DOES_ENTITY_EXIST","h->b",r.cab)
    if not known or type(exists)~="boolean" then return "unknown" end
    if exists then
        local read,aboard=U.call("PED::IS_PED_IN_VEHICLE","h,h,b,b,b->b",ped,r.cab,false,false,false)
        if not read or aboard~=false then return "unknown" end
        for _,index in Cabs.indices(r.cab) do
            local read,who=U.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",r.cab,index)
            if not read or type(who)~="string" or who==ped then return "unknown" end
        end
    end
    return "outside"
end

function Pilot.outside(ped)
    local r=Cleanup.owner(ped)
    return not r or (W.owned(r) and exitState(r)=="outside")
end

local function forget(r,silent)
    if not Cleanup.detach(r) then return end
    if r.closing then pendingExit-=1 end
    r.seat=nil
    Board.forget(r.ped,silent)
    Walk.forget(r.ped)
    Exit.forget(r.ped)
    local held=r.request~=nil
    if not W.release(r) then
        W.event(r,"release unconfirmed, pilot suspended")
    elseif held then
        W.event(r,"outfit request released")
    end
end

-- After cancellation the booking may no longer exist. Keep the seat until the rider exits.
local function dismiss(r)
    local ped,cab=r.ped,r.cab
    local age=U.clock-r.closingAt
    local interval=if age<20 then 0.25 elseif age<30 then 0.5 elseif age<45 then 1 elseif age<60 then 2 else 4
    r.retry=U.clock+interval
    if age>=r.reportAt then
        W.event(r,string.format("exit pending age=%.1fs attempts=%d pending=%d",age,r.exits,pendingExit))
        r.reportAt=age+60
    end
    local state=W.identity(r)
    if state=="unknown" then
        return
    elseif state=="lost" then
        W.event(r,"identity lost, forgetting")
        forget(r,true)
        Fare.detach(ped)
        return
    end
    local location=exitState(r)
    if location=="outside" then
        forget(r)
        W.event(r,(if r.after then "exit confirmed" else "dismissed on foot").." heap_kib="..W.heap())
        if r.after then
            local j=r.after
            Fare.release(ped,nil,j.door_after,j.yard_after,j.home_after,j.no_way_after,false)
        else
            U.call("TASK::CLEAR_PED_TASKS","h,b->",ped,false)
            Fare.own(ped)
        end
        return
    end
    if location~="inside" then return end
    if r.exits>=3 then
        if not r.warned then reject(r,"exit unconfirmed, observing only") r.warned=true end
        return
    end
    if not U.exists(cab) or H.current_vehicle(ped)~=cab then return end
    local speed=U.speed(cab)
    if type(speed)~="number" or not (speed>=0 and speed<1) then return end
    local ok,inside=U.call("PED::IS_PED_IN_VEHICLE","h,h,b,b,b->b",ped,cab,false,false,false)
    if ok and inside==true then
        Exit.start(ped,cab,nil,nil)
        r.exits+=1
        r.retry=U.clock+math.max(3,interval)
    end
end

function Pilot.dismiss(ped,j)
    local r=Cleanup.owner(ped)
    if not r then return false end
    if not r.closing then
        pendingExit+=1
        r.closingAt,r.reportAt=U.clock,20
        r.closing,r.exits=true,0
        if j and j.phase=="leave" then r.after=j end
        dismiss(r)
        if Cleanup.owner(ped)==r then nextExit=math.min(nextExit,r.retry) end
    end
    return true
end

function Pilot.tick()
    W.retryReleases()
    warmTick()
    -- A service overlay or a suspended placement search may prevent the normal find tick.
    for j,r in requests do
        local t=vise.time.clock()
        resume(r,t)
        if W.expired(r,t) then
            local interruption=not r.queued and U.exists(r.cab) and distanceInterruption(j,r)
            if interruption then W.event(r,interruption)
            else
                r.isolated=r.queued and r.stage=="find" and r.late and not r.ambiguous
                    and not r.incomplete and (r.emptyScans or 0)>=3
                reject(r,"timeout "..r.stage.." / "..failureStage(r))
            end
            Pilot.cancel(j)
        end
    end
    held=false
    local start=if U.perf then vise.time.clock() else nil
    for r in draining do if U.clock>=r.retry then drain(r) end end
    if pendingExit>0 and U.clock>=nextExit then
        nextExit=math.huge
        for _,entry in Cleanup.records() do
            local r=entry.owner
            if r and r.closing then
                if U.clock>=r.retry then dismiss(r) end
                if entry.owner then nextExit=math.min(nextExit,r.retry) end
            end
        end
    end
    if start then U.perf("cleanup",start,vise.time.clock()) end
end

-- A save load invalidates all old world handles. Drop bookkeeping, never touch a recycled ped.
function Pilot.reset(j)
    held=false
    dropBatch()
    for job,r in requests do
        W.release(r)
        if job.ticket==r.ticket then job.phase="pickup" end
        requests[job]=nil
    end
    for r in draining do W.release(r) draining[r]=nil end
    local function clear(job)
        job.fare,job.first,job.third,job.sibling,job.exiting=nil,nil,nil,nil,nil
        job.before,job.source,job.spawnQueuedAt=nil,nil,nil
        if job.phase=="find" then job.phase="pickup" end
    end
    if j then
        clear(j)
        if j.party then for _,member in j.party.members do clear(member) end end
    end
    for ped,entry in Cleanup.records() do
        local r=entry.owner
        if r then forget(r,true) Fare.detach(ped) end
    end
    W.stopRetries()
    pendingExit,nextExit=0,math.huge
    table.clear(blocked)
    recover=false
end

function Pilot.unload()
    dropBatch()
    for j in requests do Pilot.cancel(j) end
    for r in draining do drain(r) end
    for ped,entry in Cleanup.records() do
        local r=entry.owner
        if not r then continue end
        if not r.closing then Pilot.dismiss(ped) end
        if Cleanup.owner(ped) and Pilot.outside(ped) then dismiss(r) end
        if Cleanup.owner(ped) then
            -- No future tick is guaranteed. Keep the seat and request protected until VM teardown.
            Fare.detach(ped)
            W.event(r,"unload before confirmed exit / ownership unresolved at host teardown")
        end
    end
    W.stopRetries()
end

return Pilot
