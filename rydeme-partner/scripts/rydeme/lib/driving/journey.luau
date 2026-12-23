--!nonstrict
-- Opt-in. Use the existing ride samples. No extra vehicle scans or traffic natives.
local U=require("rydeme/core/util")
local C=require("rydeme/core/config").journey
local D=require("rydeme/dispatch/demand")
local M={}

function M.estimate(meters,d)
    local margin=(d.peak and C.peak or 0)+(d.wet>=0.40 and C.heavy or d.wet>0 and C.rain or 0)
    return math.ceil((C.base+C.perKm*meters/1000)*(1+margin)),margin
end

function M.start(s,meters,direct)
    if not s.policy.journey or s.journey then return end
    local base,margin=M.estimate(meters,D.current())
    s.journey={base=base,elapsed=0,traffic=0,wait=0,fast=0,unsafe=false,
        initial=math.max(1,direct),last=direct,best=direct,anchor=direct,pending=0,
        checkAt=1,status="On time",showUntil=U.clock+5}
    U.log(string.format("journey start %.0fm target=%ds margin=%.0f%%",meters,base,margin*100))
end

local function grade(ratio)
    if ratio<=1 then return "On time" end
    if ratio<=1.15 then return "Slight delay" end
    if ratio<=1.35 then return "Delayed" end
    return "Excessive delay"
end

function M.tick(s,dt,speed,left,driving)
    local j=s.journey
    if not j or s.closed or dt<=0 then return end
    j.elapsed+=dt
    local valid=driving and speed>=0 and speed<150
    j.fast=if valid and speed>C.speed then j.fast+dt else 0
    if j.fast>=C.speedSeconds then j.unsafe=true end
    if not valid or dt>2 then j.wait=0 j.armed=false j.pending=0 end
    if j.elapsed<j.checkAt then return end
    j.checkAt=j.elapsed+1
    local change=j.last-left
    j.last=left
    j.best=math.min(j.best,left)
    -- Earn a short allowance only after new progress. Reversing or circling
    -- cannot repeatedly earn the same stretch. Long sampling gaps earn none.
    if left>j.best+8 then j.armed=false j.pending=0 end
    if valid and dt<=1 and left<=j.best+8 then
        if j.pending>0 and left<=j.stopAt-8 then
            j.traffic=math.min(j.base*C.maxTraffic,j.traffic+j.pending)
            j.pending=0
        end
        if j.anchor-j.best>=C.progress and speed>=4 then
            j.anchor,j.armed,j.wait=j.best,true,0
        end
        if j.armed and left>20 and speed<4 and change>=-1 then
            j.wait+=1
            if j.wait<=C.stopLimit then
                if j.pending==0 then j.stopAt=left end
                j.pending+=0.75
            else j.armed=false end
        end
    end
    -- Interpolate progress for the display only. Payout uses elapsed time.
    local progress=math.clamp(1-left/j.initial,0,1)
    local expected=C.base+(j.base-C.base)*progress+j.traffic
    local state=grade(j.elapsed/expected)
    if progress>0.25 and j.elapsed<expected*0.75 then state="Ahead of schedule" end
    if state~=j.status then
        if state~=j.candidate then j.candidate,j.since=state,j.elapsed
        elseif j.elapsed-j.since>=3 then
            j.status,j.showUntil,j.candidate=state,U.clock+4,nil
        end
    else j.candidate=nil end
end

function M.reward(s,fare)
    local j=s and s.journey
    if not j then return 0 end
    local ratio=j.elapsed/(j.base+j.traffic)
    j.status=grade(ratio)
    local rate=0
    if not j.unsafe and not s.pull and not s.closed and (s.worstLoss or 0)<1
        and (s.speedSeconds or 0)==0 and (s.comfort or 0)>=80 and (s.late or 0)==0 then
        if ratio<=1 then
            rate=if (s.incidents or 0)==0 and (s.impacts or 0)==0 and (s.minComfort or 0)>=95 then C.excellent else C.onTime
        elseif ratio<=1.15 then rate=C.slight end
    end
    local award=math.floor(fare*rate+0.5)
    U.log(string.format("journey %s %.1fs target=%ds traffic=%.1fs bonus=$%d",j.status,j.elapsed,j.base,j.traffic,award))
    return award
end
return M
