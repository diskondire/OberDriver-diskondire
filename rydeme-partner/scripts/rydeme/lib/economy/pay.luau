--!strict
-- Pay the planned route once. Final passenger reviews determine tip odds.
local U = require("rydeme/core/util")
local call, log = U.call, U.log

local Journey = require("rydeme/driving/journey")
local Journal = require("rydeme/notifications/journal")
local Stats = require("rydeme/storage/stats")
local Rating = require("rydeme/career/rating")
local P=require("rydeme/career/profiles")
local M = {}

local fares=require("rydeme/core/config").fares
-- The ride's target time: the route at this speed plus some seconds to pull away (rides of 1.8-3.6 km took
-- 93-127 s, 19-28 m/s).
local REF_SPEED, PULL_AWAY = 20, 15
-- Body + engine health lost that takes the whole tip. Both read 0..1 (1 whole).
local DAMAGE_ALL = 0.3

-- The token is never serialized. A hot reload starts offline with no payable trip.
local active: any = nil
local serial = 0
local settling=false
local Career=require("rydeme/career/career")

function M.estimate(meters: number, rate: number): number
    return math.max(fares.minimum,math.floor((fares.base + meters / 1000 * fares.perKm) * rate * fares.multiplier + 0.5))
end

-- Highest eligible tier only. The base excludes surge, approach, party,
-- tips and every reward. Scale down with the actual fare after deductions.
local distancePolicy=require("rydeme/core/config").longDistance
function M.distanceBonus(meters:number,rate:number,retained:number):number
    if not distancePolicy.enabled or meters<=0 or retained<=0 then return 0 end
    local percent=0
    for _,tier in distancePolicy.tiers do
        if meters>=tier[1] then percent=math.max(percent,tier[2]) end
    end
    local base=M.estimate(meters,rate)*math.clamp(retained,0,1)
    return math.floor(math.clamp(base*percent/100+0.5,0,distancePolicy.cap))
end

function M.extra(pickup:number,kind:string?):number
    local approach=math.floor(math.clamp((pickup-500)*0.006,0,18)+0.5)
    return approach+(if kind=="Shared" then 16 elseif kind=="Group" then 6 else 0)
end

function M.accept(cab: string, quote: any, meters: number, premium: number?, pair: boolean?, extra:number?, offered:number?): any
    local surge=premium or 1
    if not (surge>=1 and surge<=require("rydeme/core/config").demand.cap) then return nil end
    if settling or active or Stats.blocked() or meters <= 0 or not (quote.rate > 0 and quote.rate <= 100) then return nil end
    local supplement=extra or 0
    if supplement%1~=0 or supplement<0 or supplement>34 then return nil end
    local gross=M.estimate(meters,quote.rate*surge)+supplement
    if offered and offered~=gross then return nil end
    serial += 1
    local ticket = table.freeze({ id = serial, epoch=P.epoch, simulated=P.dev(), cab = cab, name = quote.name, rate = quote.rate, surge = surge,
        gross=gross, meters = meters, pair = pair==true, generation = Stats.generation() })
    active = { ticket = ticket, accepted = U.clock, t = 0, risky = 0, reboarded = false }
    log(string.format("accepted #%d %s x%.2f, estimate $%d", serial, ticket.name, ticket.rate*ticket.surge, ticket.gross))
    return ticket
end

local function health(cab: string): (number, number)
    local okb, body = call("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", cab)
    local oke, engine = call("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", cab)
    return if okb and type(body) == "number" then body else -1, if oke and type(engine) == "number" then engine else -1
end

-- The fare named the destination: the clock runs from here.
function M.start(ticket: any)
    local r = active
    if not r or ticket ~= r.ticket or r.started then return end
    r.body, r.engine = health(ticket.cab)
    r.waitTime = U.clock - r.accepted
    r.started = true
    log(string.format("meter #%d pickup %.1fs", ticket.id, r.waitTime))
end

function M.tick(dt: number, _velocity: number)
    local r = active
    if r and r.started then
        r.t += dt
        -- Condition.motion owns continuous speeding, including the setting.
    end
end

function M.reboard()
    if active then active.reboarded = true end
end

function M.beforeMeter(ticket:any):boolean
    local r=active
    return r~=nil and r.ticket==ticket and not r.started
end

-- Claim exactly once, before logging, persistence or passenger cleanup.
function M.driverCancel(ticket: any, aboard: boolean, balance:any?, validate:(() -> boolean)?): boolean
    local r = active
    if not r or r.cancelling or r.ticket ~= ticket or not (ticket.epoch==P.epoch and Stats.current(ticket.generation)) or active ~= r then return false end
    if balance then
        if aboard or r.started or not validate then return false end
        r.cancelling=true
        local spent=Stats.spendAllowance("cancel",balance,function()
            return active==r and not r.started and validate()
        end)
        r.cancelling=nil
        if not spent then return false end
    end
    active = nil
    if not balance then Stats.cancelled(aboard or r.started == true) end
    log("driver cancelled #" .. ticket.id)
    return true
end

function M.cancel(ticket: any, failed: boolean?)
    local r = active
    if not r or ticket ~= r.ticket then return end
    active = nil
    log("cancel #" .. ticket.id)
    if failed and r.started and (ticket.epoch==P.epoch and Stats.current(ticket.generation)) then Stats.failed() end
end

local tips={[5]={75,10,25},[4]={45,5,15},[3]={15,3,8}}
function M.tip(gross:number,stars:number,roll:number,percentile:number):number
    local band=tips[stars]
    if not band or roll>=band[1] then return 0 end
    local rate=math.min(fares.tipMax,(band[2]+(band[3]-band[2])*percentile)/100)
    return math.floor(gross*rate+0.5)
end

local function amounts(r: any): (number, number, number)
    local ticket = r.ticket
    local cab = ticket.cab
    local fare = ticket.gross
    local target = ticket.meters / REF_SPEED + PULL_AWAY
    local body, engine = health(cab)
    local damage = 0
    if r.body >= 0 and body >= 0 then
        damage += math.max(0, r.body - body)
    end
    if r.engine >= 0 and engine >= 0 then
        damage += math.max(0, r.engine - engine)
    end
    if r.ignoreDamage then damage=0 end
    return fare, damage, Rating.score(true, damage, r.t, target, r.waitTime, r.reboarded, if ticket.name=="Saver" then 0 else r.risky)
end

-- The pay goes to the bank account (the shared account the pay app's income notice stands for).
local BANK = 0x545AA73A
local LIMIT = 999999999
-- Zero reads the exact stack used by the write. Combined bank balances can
-- include a different stack. A negative return can follow a successful write.
local function balance():number?
    local ok,n=call("VISE::_ADD_CASH","u32,i64->i64",BANK,0)
    if ok and type(n)=="number" and n>=0 and n<=LIMIT and n%1==0 then return n end
    return nil
end

local function finish(ticket:any,cab:string,area:number,record:any?,pairReady:boolean?,run:number?,validate:(()->boolean)?)
    local r = active
    if not r or r.ticket ~= ticket or not r.started or ticket.cab ~= cab or (ticket.pair and not pairReady) then
        log("settlement refused: stale, cancelled or unboarded trip")
        return nil
    end
    if record and (record.pendingDrops or 0)>0 then return nil end
    -- Consume before calling any native or persistence callback, including reentrant ones.
    active = nil
    if record and (record.pull or record.closed) then
        log("settlement refused: cancelled or closed receipt")
        return nil
    end
    if not (ticket.epoch==P.epoch and Stats.current(ticket.generation)) then
        log("settlement refused: save changed or unavailable")
        return nil
    end
    if record then r.waitTime = 0 end -- pickup lateness is scored once against the actual route
    if record and record.policy then
        r.ignoreDamage = not record.policy.damage
        r.risky = record.speedSeconds or 0
    end
    local gross, loss, rawStars = amounts(r)
    local fare, tip, stars, late, damage, fuel = Journal.net(record,gross,0,rawStars)
    if fare>0 and loss<DAMAGE_ALL and (not record or record.damage<25) then
        tip=M.tip(gross,stars,math.random()*100,math.random())
    end
    local reward=Journey.reward(record,fare)
    local incentive,day=Stats.incentive()
    incentive+=if run==5 then 50 elseif run==10 then 150 else 0
    local meters=if record and record.serviceMeters then math.min(ticket.meters,record.serviceMeters) else ticket.meters
    local distanceBonus=M.distanceBonus(meters,ticket.rate,fare/gross)
    local total=fare+tip+reward+incentive+distanceBonus
    if not (total>=0 and total<=LIMIT and total%1==0) then return nil end
    local claim=nil
    if ticket.simulated then
        if not P.dev() or (validate and not validate()) then return nil end
        log("TEST MODE simulated $"..total.." / no credit")
    else
        local before=0
        if total>0 then
            local ok,room=call("VISE::_BANK_ROOM","->i64")
            local n=balance()
            if not (ok and type(room)=="number" and room%1==0 and room>=total and room<=LIMIT
                and n and n+total<=LIMIT) then return nil,"Bank capacity unavailable" end
            before=n
        end
        claim=Stats.reserve(ticket,record,total,day,incentive,"bank")
        if not claim then return nil,"Payment records unavailable" end
        if (validate and not validate()) or (record and (record.pull or record.closed or (record.pendingDrops or 0)>0))
            or not Stats.ready(claim) then
            Stats.abort(claim)
            return nil,"Trip verification failed"
        end
        local reason=Career.paymentGate()
        if reason then
            Stats.abort(claim)
            return nil,reason
        end
        if total>0 then
            local ok,result=call("VISE::_ADD_CASH","u32,i64->i64",BANK,total)
            local after=balance()
            local exact=ok and result==before+total and after==result
            if not Stats.confirm(claim,if exact then total else nil,exact) then return nil end
        elseif not Stats.confirm(claim,0,true) then return nil end
    end
    local saved=Stats.add(meters,total,area,stars,day,if record and record.start then U.clock-record.start else nil,claim)
    if claim and not saved then return nil end
    if incentive>0 then log("partner bonus included $"..incentive) end
    log(string.format("settled #%d %s x%.2f, risky %.1fs", ticket.id, ticket.name, ticket.rate, r.risky))
    return { distanceBonus=distanceBonus, fuel=fuel, simulated=ticket.simulated, fare = fare, tip = tip, reward = reward, incentive = incentive, cash = false, stars = stars, late = late, damage = damage }
end

function M.finish(ticket:any,cab:string,area:number,record:any?,pairReady:boolean?,run:number?,validate:(()->boolean)?):(any,string?)
    if settling then return nil,nil end
    settling=true
    local ok,result,reason=pcall(finish,ticket,cab,area,record,pairReady,run,validate)
    settling=false
    if not ok then
        log("settlement interrupted, no retry: "..tostring(result))
        return nil,nil
    end
    return result,reason
end

return M
