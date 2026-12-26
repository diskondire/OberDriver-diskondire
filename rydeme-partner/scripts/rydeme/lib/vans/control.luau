local P=require("rydeme/vans/plan")
local N=require("rydeme/vans/vehicle")
local T
local fmt=string.format
local Line=require("rydeme/ui/line")
local Profiles=require("rydeme/career/profiles")
local Stats=require("rydeme/storage/stats")
local V={}
local epoch,generation
local o=P.defaults()
o.mode=2
o.load,o.order=4,{3,2,1,0}
local previous=""
local trial,base,pending
local serial,nextTick=0,0
local blocked=false
local status="Park an empty Vapid Shuttle."

local function safe(v)
    return tostring(v):gsub("%s+","_"):sub(-150)
end
local function log(c,t,event,fields)
    vise.log(fmt("[RydeVans] run=%d s=%.3f event=%s %s",c.id,t-c.started,event,fields or ""))
end
local function start(t,kind)
    serial+=1
    local c={id=serial,started=t,clock=t,riders={},phase="Survey",kind=kind,calls=0,ticks=0,peakCalls=0}
    trial=c
    c.log=function(event,fields) log(c,c.clock,event,fields) end
    c.log("begin","kind="..kind.." version=061 placement=shuttle_xy")
    local pin=base
    base=nil
    assert(vise.native.available(),"native_bridge_unavailable")
    if kind=="Run" then
        assert(pin,"take_census_first")
        T=require("rydeme/vans/trial")
        for _,key in {"VISE::_CREATE_PED","VISE::_REQUEST_MODEL_OUTFIT","VISE::_LOAD_OUTFIT_COLLECTION",
            "VISE::_GET_OUTFIT_COLLECTION_ITEM","ENTITY::DELETE_ENTITY","TASK::TASK_ENTER_VEHICLE",
            "TASK::TASK_LEAVE_VEHICLE","MISC::_RELEASE_OUTFIT_REQUEST"} do
            assert(vise.native.resolve(key),"missing_"..key)
        end
    end
    c.base=N.census(pin,c.log)
    c.park=N.pos(c.base.v)
    c.log("park","at="..N.xyz(c.park))
end
local function finish(c,result,reason,unresolved)
    if c.ended then return end
    c.ended=true
    pending=nil
    blocked=unresolved>0
    c.log("end",fmt("result=%s reason=%s peak=%d walked=%d metres=%.1f receipts=%d pending=%d calls=%d ticks=%d peakCalls=%d maxGap=%.3f",
        result,safe(reason),c.peak or 0,c.walked or 0,c.metres or 0,c.receipts or 0,unresolved,c.calls,c.ticks,
        c.peakCalls,c.maxGap or 0))
    local why=tostring(reason):match("([^:]+)$") or tostring(reason)
    status=result.." / "..why:gsub("_"," "):sub(1,38)
    if blocked then status="UNRESOLVED  |  stop tests and inspect log" end
    if result=="CENSUS" then status="Check 3 m clear on spawn side." end
    Line.note("RydeVans / "..status)
    trial=nil
end
local function fail(c,t,reason)
    if c.phase=="Abort" then return end
    c.log("stop","reason="..safe(reason).." phase="..c.phase)
    c.reason=reason
    c.phase="Abort"
    c.untilAt=t+18
end
local function step(c,t,cmd)
    if cmd=="Cancel" then fail(c,t,"operator_cancel") end
    if c.phase=="Abort" then
        local final=t>=c.untilAt
        local count=if #c.riders==0 then 0 else T.clean(c,t,final)
        if count==0 or final then return "FAIL",c.reason,count end
    elseif c.phase=="Survey" then
        local v=N.vehicle(c.base)
        assert(N.parked(v) and P.distance(c.park,N.pos(v))<=0.6,"hold_vehicle_still")
        if t-c.started>=1.5 then
            N.census(c.base,c.log)
            if c.kind=="Survey" then
                base=c.base
                return "CENSUS",P.vehicles[base.model].."_"..base.code,0
            end
            local options=table.clone(o)
            options.order=table.clone(o.order)
            options.bayClear=true
            T.begin(c,options,t)
        end
    else
        local result,reason=T.step(c,t,cmd=="Unload")
        if result then return result,reason,0 end
    end
end

local function owned()
    return Profiles.dev() and Profiles.epoch==epoch and Stats.generation()==generation
end
function V.active() return trial~=nil or pending~=nil end
function V.reset()
    base=nil
    nextTick=0
    if trial then
        -- The old world no longer owns these handles. Never delete into a new world.
        finish(trial,"INTERRUPTED","world_changed",0)
    end
    pending=nil
end
function V.close()
    base=nil
    if not V.active() and not blocked then status="Park an empty Vapid Shuttle." end
end
function V.options()
    return o.mode,o.route,o.load,o.side
end
function V.info()
    if not trial then
        if pending then return "Checking vehicle","Stay parked" end
        return status,if base then "Seats: "..base.code.."  /  F = free" else "Vapid Shuttle only"
    end
    local c=trial
    local state=fmt("%s  /  %d of %d seated",c.phase,c.boarded or 0,o.load)
    if c.phase=="Drive" then
        if c.canUnload then return "Ready to unload","Check exit space before unloading." end
        return state,fmt("%s  /  %.0f m",c.goal.name,c.remaining or P.distance(c.prev,c.goal))
    end
    if c.phase=="Abort" then return "Cleaning up","Stop safely and wait." end
    return state,fmt("Stay parked  /  %d clear",c.walked or 0)
end
function V.canUnload() return trial and trial.phase=="Drive" and trial.canUnload end
function V.ready() return base~=nil and owned() and not blocked end
function V.choose(row)
    if not Profiles.dev() or blocked then return end
    if V.active() then
        if row==6 then pending="Cancel"
        elseif row==5 and V.canUnload() and pending~="Cancel" then pending="Unload" end
        return
    end
    if row==1 then o.mode=3-o.mode
    elseif row==2 then o.route=3-o.route
    elseif row==3 then
        o.load=9-o.load
        o.order=if o.load==4 then {3,2,1,0} else {4,3,2,1,0}
    elseif row==4 then o.side=if o.side==1 then 2 else 1
    elseif row==5 then
        epoch,generation=Profiles.epoch,Stats.generation()
        base=nil
        pending="Survey"
        return
    elseif row==6 and V.ready() then
        pending="Run"
        return
    else return end
    V.close()
end
function V.tick(t,allowed)
    if not V.active() then return end
    if t<nextTick and pending~="Cancel" and allowed and owned() then return end
    if not allowed or not owned() or Stats.blocked() or (not trial or trial.phase=="Survey") and not Stats.current(generation) then
        base=nil
        if not trial then pending=nil status="Test unavailable. Check driver." return end
        fail(trial,t,"driver_or_session_changed")
    end
    local cmd=pending
    pending=nil
    if not trial and (blocked or (cmd~="Run" and cmd~="Survey")) then return end
    local before=N.calls
    local ok,res,reason,count=pcall(function()
        if not trial then start(t,cmd) return end
        trial.clock=t
        return step(trial,t,if cmd=="Unload" and not trial.canUnload then nil else cmd)
    end)
    local c=trial
    if not c then return end
    c.ticks+=1
    c.calls+=N.calls-before
    c.peakCalls=math.max(c.peakCalls,N.calls-before)
    if not ok then
        if c.phase=="Abort" then
            nextTick=t+0.2
            if t>=c.untilAt then finish(c,"FAIL","cleanup_error",1) end
            return
        end
        fail(c,t,res)
    elseif res then
        finish(c,res,reason,count)
        return
    end
    local state,detail=V.info()
    local text=state.." / "..detail
    if c.phase=="Drive" and not c.canUnload then
        text=fmt("RydeVans / Drive to %s / %.0f m",c.goal.name,math.ceil((c.remaining or P.distance(c.prev,c.goal))/50)*50)
    end
    if text~=previous or t>=(c.reminder or 0) then
        Line.note(text)
        previous=text
        c.reminder=t+5
    end
    nextTick=t+(if c.phase=="Stage" then 0.10 else 0.20)
end
function V.unload(why)
    local c=trial
    if not c then return end
    local count=0
    if why=="shutdown" then
        for _,r in c.riders do if not r.done then count+=1 end end
    else
        count=if #c.riders==0 then 0 else T.clean(c,c.clock,true)
    end
    finish(c,"INTERRUPTED",why,count)
end
return V
