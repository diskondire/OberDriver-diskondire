--!nonstrict
-- Unsupported readings cannot create penalties. Never infer
-- cosmetic damage. Compare the same sensor at boarding and during travel.
local U=require("rdyeme_util")
local J=require("rdyeme_journal")
local C=require("rdyeme_config").condition
local M={}
local Pump=require("rdyeme_pump")
local function sample(native,cab)
    local ok,n=U.call(native,"h->f32",cab)
    if ok and type(n)=="number" and n>=0 and n<=1 then return n end
    return nil
end
local function health(cab)
    return sample("VEHICLE::GET_VEHICLE_BODY_HEALTH",cab),sample("VEHICLE::GET_VEHICLE_ENGINE_HEALTH",cab)
end
function M.percent(cab)
    local a,b=health(cab)
    if a or b then return math.floor(100*math.min(a or 1,b or 1)+0.0001) end
    return nil
end
-- All rates are per active second. Sample motion at 4 Hz. A single hard
-- stop does not establish a pattern. Impacts already scored by condition
-- do not generate a second deceleration penalty.
local Config=require("rdyeme_config")
local Pref=require("rdyeme_preferences")
local S=Config.safety
local function policy(s)
    if not s.policy then s.policy=Pref.policy(s.row and s.row.service) end
    return s.policy
end
local function changed(s,before,reason)
    s.minComfort=math.min(s.minComfort or 100,s.comfort)
    local delta=math.floor(before-s.comfort+0.5)
    if reason=="Impact" or reason=="Damage" then
        s.hitUntil=U.clock+3
    elseif U.clock<(s.hitUntil or 0) then return end
    s.feedback=string.format("-%d%%  %s",delta,reason)
    s.feedbackUntil=U.clock+3
    s.meterUntil=U.clock+7
end
local function lose(s,points,reason)
    s.incidents=(s.incidents or 0)+1
    if reason=="Cornering" then s.corners=(s.corners or 0)+1 end
    local before=s.comfort
    local p=policy(s)
    s.comfort=math.max(0,before-math.max(1,math.floor(points*p.factor+0.5)))
    changed(s,before,reason)
    s.calmAt=U.clock+5
    if s.comfort<p.floor then
        s.pull=true
        s.comfortExit=true
    elseif p.floor>0 and before>=p.floor+15 and s.comfort<p.floor+15 then
        J.notify("Final warning","Slow down or the rider will cancel",true)
    elseif before>=60 and s.comfort<60 then
        J.notify("Passenger upset","Please drive smoothly",true)
    elseif (s.warnAt or 0)<=U.clock then
        J.notify("Passenger concerned",reason,true)
    end
    s.warnAt=U.clock+6
    U.log(string.format("comfort %.1f -> %.1f (%s)",before,s.comfort,reason))
end

function M.motion(s,t,v,h)
    local dt=t-s.sampleAt
    if dt<0.25 then return end
    local prev=s.velocity
    local oldH=s.heading
    s.sampleAt=t
    s.velocity=v
    s.heading=h
    if dt>0.65 or not v or not prev then
        s.fast=0
        s.turn,s.straight=0,0
        return
    end
    local p=policy(s)
    local limit=p.strict and 45 or Config.maxSafeSpeed
    local seconds=p.strict and 4 or S.speedSeconds
    local lateral=p.strict and S.strictLateral or S.lateral
    local fast=p.speed and Config.maxSafeSpeed>0 and v>limit
    if fast and prev>limit then
        s.fast=s.fast+dt
        if s.fast>=seconds then
            s.fast=0
            s.speedSeconds=(s.speedSeconds or 0)+seconds
            lose(s,p.strict and 13 or 4,"Speeding")
            if s.pull then return end
        end
    else
        s.fast=0
    end
    -- Keep the sign until a turn qualifies. Alternating keyboard taps
    -- should never add up to one sustained turn. Heading wraps at 2*pi.
    local yaw=if p.turns and h and oldH then (h-oldH+math.pi)%(2*math.pi)-math.pi else nil
    local valid=yaw~=nil and math.abs(yaw)<1.25
    local speed=math.min(v,prev)
    local turn=if valid and speed>9 then math.abs(yaw)*speed/dt else 0
    if s.turnLocked then
        -- The cooldown alone cannot make one long bend count twice.
        s.straight=if valid and turn<lateral*S.turnResetRatio then (s.straight or 0)+dt else 0
        if s.straight>=S.turnResetSeconds then s.turnLocked=false end
    end
    if not s.turnLocked and turn>=lateral and t>=s.turnAt then
        local direction=if yaw>0 then 1 else -1
        if s.turn==0 or direction~=s.turnDir then
            s.turn,s.turnPeak,s.turnDir=0,0,direction
        end
        s.turn+=dt
        s.turnPeak=math.max(s.turnPeak,turn)
        if s.turn>=(p.strict and S.strictTurnSeconds or S.turnSeconds) then
            U.log(string.format("turn %s %s / %.0f km/h / peak %.1f m/s^2 / %.2fs / cooldown %.0fs",
                s.row and s.row.service or "unknown",if p.strict then "Strict" else "Relaxed",
                speed*3.6,s.turnPeak,s.turn,S.turnCooldown))
            s.turnAt=t+S.turnCooldown
            s.turnLocked,s.straight,s.turn=true,0,0
            lose(s,p.strict and S.strictTurnPenalty or S.turnPenalty,"Cornering")
        end
    else
        s.turn=0
    end
    if p.recover and not fast and turn<lateral and v>=3 and t>=s.calmAt then
        s.comfort=math.min(s.ceiling,s.comfort+(p.strict and 0.65 or S.recovery)*dt)
    end
end

local function sampleMotion(s,cab)
    if U.clock-s.sampleAt<0.25 then return end
    local a,v=U.call("ENTITY::GET_ENTITY_SPEED","h->f32",cab)
    local b,h=false,nil
    if policy(s).turns then b,h=U.call("ENTITY::GET_ENTITY_HEADING","h->f32",cab) end
    if not (a and type(v)=="number" and v>=0 and v<150) then v=nil end
    if not (b and type(h)=="number" and math.abs(h)<=6.284) then h=nil end
    M.motion(s,U.clock,v,h)
end

local function points(n)
    if n then return math.floor(n*100+0.0001) end
    return nil
end
function M.inspect(cab)
    local body,engine=health(cab)
    if not body and not engine then return nil,nil,nil end
    return points(math.min(body or 1,engine or 1)),points(body),points(engine)
end

local nextWatch=0
local lastCab=nil
local prior=nil
function M.watch(cab,band)
    if not cab then lastCab=nil prior=nil return end
    if lastCab~=cab then lastCab=cab prior=nil nextWatch=0 end
    if U.clock<nextWatch then return end
    nextWatch=U.clock+1
    local n=M.percent(cab)
    if not n then return end
    local services=band(n)
    if prior and services~=prior then
        J.notify("Vehicle eligibility",services,true)
    end
    prior=services
end

function M.restrict(percent,service)
    if not percent then return nil end
    if percent<(service=="Moto" and S.bikeMinimum or C.minimum) then return "Repair required" end
    if service=="Executive" and percent<C.executive then return "Repair for Executive" end
    if (service=="Premium" or service=="Premium XL") and percent<C.premium then return "Repair for Premium" end
    if service=="Comfort" and percent<C.comfort then return "Repair for Comfort" end
    return nil
end
function M.start(s,cab)
    if s.baseline then return end
    s.baseline=true
    s.comfort=100
    s.ceiling=100
    s.fast=0
    s.turn=0
    s.sampleAt=U.clock
    s.turnAt=0
    s.turnLocked,s.straight=false,0
    s.calmAt=0
    s.body,s.engine=health(cab)
    s.prevBody,s.prevEngine=s.body,s.engine
    s.meterUntil=U.clock+4
    s.minComfort=100
    s.stage=0
    s.cancelLoss=C.limits[s.row and s.row.service or ""] or C.cancel
    U.log(string.format("tolerance %s %d points / major %d",s.row and s.row.service or "unknown",s.cancelLoss,C.major))
    U.log("damage baseline body="..tostring(s.body).." engine="..tostring(s.engine))
    if not s.body and not s.engine then J.notify("Condition unavailable","Damage cancellation disabled",true) end
end
-- VISE exposes proximity to the pump through our existing object probe.
-- Count only sustained stationary stops and aggregate time over the ride.
function M.fuel(s,cab,eligible)
    if s.closed or s.pull or not s.baseline then return end
    local now=U.clock
    if now<(s.fuelProbe or 0) then return end
    s.fuelProbe=now+0.5
    if not eligible or U.speed(cab)>0.5 or not Pump.at(cab) then
        s.stoppedSince,s.fuelLast,s.fuelLeft=nil,nil,nil
        return
    end
    s.stoppedSince=s.stoppedSince or now
    local cfg=Config.fuel
    if now-s.stoppedSince<cfg.confirm then return end
    local rule=cfg.rules[s.row.service] or cfg.rules.Economy
    s.fuelSeconds=(s.fuelSeconds or 0)+now-(s.fuelLast or s.stoppedSince)
    s.fuelLast=now
    if not s.fuelStarted then
        s.fuelStarted=true
        local before=s.comfort
        s.comfort=math.max(0,before-rule[2])
        changed(s,before,"Fuel stop")
        J.notify("Fuel stop","Comfort  -"..rule[2].." points",true)
        U.log("pump stop confirmed / allowance "..rule[1].."s")
    end
    local left=rule[1]-s.fuelSeconds
    if left<=0 and not s.fuelFee then
        s.fuelFee=cfg.fee
        J.notify("Fuel stop overdue","-"..cfg.fee.."% fare / Leave now",true)
    end
    s.fuelLeft=math.max(0,math.ceil(left+(if s.fuelFee then cfg.overtime else 0)))
    if left<=-cfg.overtime then
        s.fuelExpired=true
        s.pull=true
        s.damageReason="Fuel stop timed out"
    end
end
function M.tick(s,cab,force)
    if s.pull then return true end
    if not s.baseline or s.closed then return false end
    local p=policy(s)
    if not force and s.healthAt and U.clock<s.healthAt then
        if s.movingPhase then sampleMotion(s,cab)
        else s.sampleAt=U.clock s.velocity=nil s.heading=nil end
        return s.pull==true
    end
    s.healthAt=U.clock+0.2
    s.healthSamples=(s.healthSamples or 0)+1
    local a,b=health(cab)
    local loss=math.max(0,(a and s.body and s.body-a) or 0,(b and s.engine and s.engine-b) or 0)*100+0.0001
    local step=100*math.max(0,(a and s.prevBody and s.prevBody-a) or 0,(b and s.prevEngine and s.prevEngine-b) or 0)
    local oldBody,oldEngine=s.prevBody,s.prevEngine
    s.prevBody,s.prevEngine=a or oldBody,b or oldEngine
    if a and s.body or b and s.engine then s.worstLoss=math.max(loss,s.worstLoss or 0) end
    local stage=0
    for i,band in ipairs(C.bands) do if loss>=band[1] then stage=i end end
    -- A burst of nearby samples counts as a single impact, even if both sensors move.
    local strike=false
    local service=s.row and s.row.service or ""
    local limit=if service=="Saver" then 3 else 2
    local impact=step>=0.25
    local fresh=impact and U.clock>=(s.impactAt or 0)
    if impact then
        if fresh then
            s.impacts=(s.impacts or 0)+1
            s.majorCounted=false
            s.burstBody,s.burstEngine=oldBody,oldEngine
        end
        local burst=math.max(step,100*math.max((a and s.burstBody and s.burstBody-a) or 0,
            (b and s.burstEngine and s.burstEngine-b) or 0))
        if burst+0.0001>=C.major and not s.majorCounted then
            s.majors=(s.majors or 0)+1
            s.majorCounted=true
            strike=true
            U.log(string.format("collision %d/%d %s %.2f points",s.majors,limit,service,burst))
        end
        if Pref.values.hitDetails and p.damage then
            s.hitDetail=string.format("Impact  /  %.1f pts total damage",loss)
            s.hitUntil=U.clock+3
            s.meterUntil=U.clock+7
        end
        s.impactAt=U.clock+C.quiet
        s.sampleAt,s.velocity,s.heading=U.clock,nil,nil
        U.log(string.format("impact %.2f total %.2f major %d burst %.2f fresh=%s",step,loss,s.majors or 0,burst,tostring(fresh)))
    end
    if loss>=s.cancelLoss or (s.majors or 0)>=limit then
        s.ceiling,s.comfort,s.minComfort,s.pull=0,0,0,true
        s.damageReason=if loss>=s.cancelLoss then "Severe vehicle damage" elseif limit==3 then "Three major impacts" else "Two major impacts"
        U.log("safety cancellation / "..s.damageReason)
        return true
    end
    if strike and p.damage then
        s.damage=math.max(s.damage or 0,C.strikeFee[service] or 0)
    end
    if p.damage and stage>s.stage then
        local band=C.bands[stage]
        local before=s.comfort
        s.stage,s.ceiling,s.damage,s.starCap=stage,band[2],math.max(s.damage or 0,band[3]),band[4]
        s.comfort=math.min(before,s.ceiling)
        s.incidents=(s.incidents or 0)+1
        changed(s,before,"Damage")
        s.calmAt=U.clock+5
        U.log(string.format("condition loss %.1f%% cap %d fee %d%%",loss,s.ceiling,s.damage))
        if s.comfort<p.floor then
            s.pull,s.comfortExit=true,true
            return true
        end
        local fee=if s.damage>0 then " / -"..s.damage.."% fare" else ""
        if not strike then J.notify("Vehicle damaged","Comfort cap "..s.ceiling.."%"..fee,true) end
    elseif p.damage and fresh then
        lose(s,math.clamp(math.ceil(step*3),2,9),"Impact")
    elseif s.movingPhase then sampleMotion(s,cab)
    else s.sampleAt=U.clock s.velocity=nil s.heading=nil end
    if strike then
        local detail=if p.damage then "-"..s.damage.."% fare" else "Safety limit applies"
        J.notify("Collision "..s.majors.." of "..limit,detail.." / "..(limit-s.majors).." left",true)
    end
    return s.pull==true
end
-- One bucket per second, no per-frame allocations or extra native reads.
local function summarize(label,buckets)
    local n,t,w,c,h,m=0,0,0,0,0,0
    for _,b in buckets do
        n+=b.n t+=b.t w=math.max(w,b.w) c+=b.c h+=b.h m=math.max(m,b.m)
    end
    if n>0 then
        U.log(string.format("impact perf %s / %d ticks / script avg %.3f max %.3f ms / condition avg %.3f max %.3f ms / health samples %d",label,n,t/n,w,c/n,m,h))
    end
end
function M.profile(s,ms)
    local p=s.perf
    if not p then p={bins={},hits=0,health=0} s.perf=p end
    local now=U.clock
    if p.untilAt and now>=p.untilAt then
        summarize("after 5s",p.bins)
        p.untilAt=nil
    end
    if not p.untilAt then
        while p.bins[1] and now-p.bins[1].at>=6 do table.remove(p.bins,1) end
    end
    if (s.impacts or 0)>p.hits then
        p.hits=s.impacts
        if not p.untilAt then
            summarize("before",p.bins)
            table.clear(p.bins)
            p.untilAt=now+5
        end
    end
    local b=p.bins[#p.bins]
    if not b or now-b.at>=1 then
        b={at=now,n=0,t=0,w=0,c=0,m=0,h=0}
        table.insert(p.bins,b)
    end
    local cost=s.conditionMs or 0
    b.n+=1 b.t+=ms b.w=math.max(b.w,ms)
    b.c+=cost b.m=math.max(b.m,cost)
    b.h+=(s.healthSamples or 0)-p.health
    p.health=s.healthSamples or 0
    s.conditionMs=nil
end
return M
