local P=require("rydeme/vans/plan")
local N=require("rydeme/vans/vehicle")
local T
local Group=require("rydeme/dispatch/group")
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
    c.log("begin","kind="..kind.." version=061 placement=pavement_first")
    local pin=base
    base=nil
    assert(vise.native.available(),"native_bridge_unavailable")
    if kind=="Run" then
        c.phase="Approach"
        T=require("rydeme/vans/trial")
        for _,key in {"VISE::_CREATE_PED","VISE::_REQUEST_MODEL_OUTFIT","VISE::_LOAD_OUTFIT_COLLECTION",
            "VISE::_GET_OUTFIT_COLLECTION_ITEM","ENTITY::DELETE_ENTITY","TASK::TASK_ENTER_VEHICLE",
            "TASK::TASK_LEAVE_VEHICLE","MISC::_RELEASE_OUTFIT_REQUEST"} do
            assert(vise.native.resolve(key),"missing_"..key)
        end
    end
    c.base=N.census(pin,c.log,kind=="Run")
    if kind=="Run" then return end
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
    elseif c.phase=="Approach" then
        local v=N.vehicle(c.base)
        local pos=N.pos(v)
        local near=P.near(pos,P.routes[o.route][1])
        if near and N.parked(v) then
            c.stopped=c.stopped or t
        else c.stopped=nil end
        if c.stopped and t-c.stopped>=3 then
            local options=table.clone(o)
            options.order=table.clone(o.order)
            options.bayClear=true
            c.log("pickup","waiting="..(c.waiting or 0))
            T.begin(c,options,t)
        else
            T.approach(c,o,t,pos)
        end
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
    V.stop()
    base=nil
    nextTick=0
    if trial then
        -- The old world no longer owns these handles. Never delete into a new world.
        finish(trial,"INTERRUPTED","world_changed",0)
    end
    pending=nil
end
function V.info()
    if not trial then
        if pending then return "Checking vehicle","Stay parked" end
        return status,if base then "Seats: "..base.code.."  /  F = free" else "Vapid Shuttle only"
    end
    local c=trial
    if c.phase=="Approach" then return "RydeVans pickup",fmt("%d / %d waiting",c.waiting or 0,o.load) end
    local state=fmt("%s  /  %d of %d seated",c.phase,c.boarded or 0,o.load)
    if c.phase=="Drive" then
        if c.canUnload then return "Ready to unload","Stay stopped for exit." end
        return state,fmt("%s  /  %.0f m",c.goal.name,c.remaining or P.distance(c.prev,c.goal))
    end
    if c.phase=="Abort" then return "Cleaning up","Stop safely and wait." end
    return state,fmt("Stay parked  /  %d clear",c.walked or 0)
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
    nextTick=t+(if c.phase=="Stage" or c.phase=="Approach" then 0.10 else 0.20)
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
-- A session-only filter for the normal Developer shift. No second offer timer or input loop.
local U=require("rydeme/core/util")
local Offer=require("rydeme/dispatch/offer")
local Marks=require("rydeme/locations/marks")
local Journal=require("rydeme/notifications/journal")
local filter=false
local filterEpoch
local booking,request
local nextLoad=4
function V.enabled()
    return Profiles.dev() and filter and filterEpoch==Profiles.epoch
end
function V.toggle()
    if not Profiles.dev() or V.active() or booking or request or Offer.pending() then return end
    filter=not V.enabled()
    filterEpoch=Profiles.epoch
end
function V.restriction(cab)
    if blocked then return "Check rider cleanup" end
    if V.active() then return "Wait for rider cleanup" end
    local ok,v=pcall(N.vehicle,nil)
    if not ok or v~=cab then return "Drive a Vapid Shuttle" end
    return nil
end
function V.trip() return booking end
function V.cancelReason()
    if not booking or booking.phase=="leave" then return "Trip already ending" end
    if not N.parked(booking.cab) then return "Stop safely to cancel" end
    return nil
end
local function finishBooking(message)
    booking=nil
    Marks.clear_all()
    Line.off("leg")
    if message:sub(1,4)=="PASS" then Journal.notify("Ride complete","RydeVans / No payout")
    else Journal.notify("RydeVans",message) end
end
function V.cancel()
    if V.cancelReason() then return false end
    if V.active() then pending="Cancel" booking.phase="leave"
    else finishBooking("Cancelled / No payout") end
    return true
end
function V.stop()
    request,booking=nil,nil
    base=nil
    if V.active() then pending="Cancel" end
end
local function send(sh,pos)
    local route=if P.distance(pos,P.routes[1][1])<=P.distance(pos,P.routes[2][1]) then 1 else 2
    local a,b=table.unpack(P.routes[route])
    local info={title="RydeVans",heading="RydeVans",kind="Group",pax=nextLoad,amount="$0",
        test=true,note="TEST / No payout",purpose="Shuttle",pickup=a.name,destination=b.name,
        near=fmt("%.2f km",P.distance(pos,a)/1000),far=fmt("%.2f km",P.distance(a,b)/1000)}
    request={route=route,info=info}
    Offer.start(fmt("RydeVans / %d riders~n~%s to %s~n~TEST / No payout",nextLoad,a.name,b.name),a,b,info)
end
local function target(p,label)
    Marks.clear_all()
    Marks.target(Marks.STYLE_PLACE,p,nil,label)
    Line.note("RydeVans / Drive to "..p.name)
end
function V.dispatch(sh,dt,sits)
    if dt<=0 then return end
    if not V.enabled() or not owned() or blocked then return "RydeVans session ended" end
    local ok,v=pcall(N.vehicle,nil)
    if not ok or v~=sh.cab then return "Return to the Vapid Shuttle" end
    if request then
        local answer=Offer.tick(dt,sits,v)
        if not answer then return end
        local picked=request
        request=nil
        sh.next_at=U.clock+6
        if answer~="accept" then
            Journal.notify(if answer=="expired" then "Booking missed" else "Booking declined","RydeVans / No payout")
            return
        end
        if not Stats.current(generation) or Stats.blocked() then return "Driver unavailable" end
        o.mode,o.route,o.load,o.side=1,picked.route,picked.info.pax,1
        o.order=if o.load==4 then {3,2,1,0} else {4,3,2,1,0}
        nextLoad=9-o.load
        local a,b=table.unpack(P.routes[o.route])
        booking={van=true,info=picked.info,cab=v,phase="pickup",pickup=a,destPoint=b}
        target(a,Marks.NAME_PICKUP)
        Journal.notify("Booking accepted",a.name)
        return
    end
    local b=booking
    if not b then
        if not V.active() and sits and U.clock>=sh.next_at and not Offer.pending() then send(sh,N.pos(v)) end
        return
    end
    if b.started and not V.active() then
        finishBooking(status)
        sh.next_at=U.clock+6
    elseif b.phase=="pickup" and (not trial or trial.phase=="Approach") then
        local pos=N.pos(v)
        local distance=P.distance(pos,b.pickup)
        if not b.started and sits and distance<=Group.pickupRange("Group") then
            b.started=true
            pending="Run"
        end
        local waiting=if trial then trial.waiting or 0 else 0
        b.tracker=if P.near(pos,b.pickup) then "Stop / Right side clear"
            else fmt("%.0f m / %d of %d waiting",distance,waiting,o.load)
    elseif trial and trial.phase=="Drive" then
        if b.phase~="ride" then
            b.phase="ride"
            b.dest=b.destPoint
            target(b.dest,Marks.NAME_DEST)
            Journal.notify("Passengers onboard","Drive to "..b.dest.name)
        end
        b.tracker=fmt("%.0f m to drop-off",trial.remaining or P.distance(N.pos(v),b.dest))
        if trial.canUnload and pending==nil then pending="Unload" end
    elseif trial and (trial.phase=="Arrival" or trial.phase=="Exit" or trial.phase=="Empty" or trial.phase=="Abort") then
        b.phase="leave"
        b.tracker=if trial.phase=="Abort" then "Cleaning up" else "Passengers exiting"
    else
        if b.phase=="pickup" then
            b.phase="board"
            Marks.clear_all()
            Journal.notify("At pickup","Stay parked")
        end
        b.tracker=fmt("%d / %d seated",if trial then trial.boarded or 0 else 0,o.load)
    end
end
function V.beginShift()
    epoch,generation=Profiles.epoch,Stats.generation()
end
return V
