--!strict
-- RydeME Partner's totals (rides, distance, money, the best run of rides in a row, the game day's rides and money, rides per
-- area), kept in the story save: VISE writes them as a blob of the save, so they belong to a save like the money,
-- and a save without them starts at 0.

local U = require("rydeme/core/util")

local Rating = require("rydeme/career/rating")
local Config = require("rydeme/core/config")
local Career=require("rydeme/career/career")
local P=require("rydeme/career/profiles")
local Allowance=require("rydeme/career/allowance")
local M = {}
M.last = "" -- session-only receipt, no save format change

-- `day`: the game date of `day_rides`/`day_money` (year * 10000 + month * 100 + day); `areas`: rides per area
-- label of the drop-off.
export type Stats = { stars: number, reviews: number, rides: number, meters: number, money: number, best: number, day: number, day_rides: number,
    day_money: number, day_seconds:number, accepted: number, declined: number, expired: number, cancelled: number, goalDay: number, daily: number, week: number, weekly: number, areas: { [number]: number } }

local function empty(): Stats
    return { stars = 0, reviews = 0, rides = 0, meters = 0, money = 0, best = 0, day = 0, day_rides = 0, day_money = 0, day_seconds=0, accepted=0, declined=0, expired=0, cancelled=0, goalDay=0, daily=0, week=0, weekly=0, areas = {} }
end

M.now = empty()
local BLOB, LEGACY = "Ober Pro Stats", "Ober Stats"
-- the save generation the totals belong to; nil until first read
local save_gen: number? = nil
-- VISE did not read our blob at this load (first asked for after the load began): the save keeps its old totals and
-- this session's rides are only counted here.
local not_read = false
-- Exact primary bytes last observed in this generation. The generation alone
-- cannot detect a cleared story blob or identify a particular save slot.
local observed: string? = nil

-- A save keeps at most 4096 bytes of ours: the areas with the fewest rides are left out past AREAS_BYTES.
local AREAS_BYTES = 3330

local function text_of(s: Stats): string
    type Entry = { label: number, n: number }
    local ranked: { Entry } = {}
    for label, n in s.areas do
        table.insert(ranked, { label = label, n = n })
    end
    table.sort(ranked, function(a: Entry, b: Entry): boolean
        return a.n > b.n or (a.n == b.n and a.label < b.label)
    end)
    local areas, size = {}, 0
    for _, e in ranked do
        local item = string.format("%08X:%d", e.label, e.n)
        size += #item + 1
        if size > AREAS_BYTES then
            break
        end
        table.insert(areas, item)
    end
    return string.format('{"v":3,"stars":%d,"reviews":%d,"rides":%d,"meters":%d,"money":%d,"best":%d,"day":%d,"day_rides":%d,"day_money":%d,"day_seconds":%d,'
        .. '"accepted":%d,"declined":%d,"expired":%d,"cancelled":%d,"goalDay":%d,"daily":%d,"week":%d,"weekly":%d,"areas":"%s"}', s.stars, s.reviews, s.rides, math.floor(s.meters + 0.5), s.money, s.best, s.day, s.day_rides, s.day_money, s.day_seconds,
        s.accepted, s.declined, s.expired, s.cancelled, s.goalDay, s.daily, s.week, s.weekly,
        table.concat(areas, ","))
end

local function from_text(text: string?): Stats
    local s = empty()
    if text == nil then
        return s
    end
    local function num(key: string): number
        return tonumber(string.match(text, '"' .. key .. '":(%-?[%d%.]+)')) or 0
    end
    s.accepted = math.max(0,math.floor(num("accepted")))
    s.declined = math.max(0,math.floor(num("declined")))
    s.expired = math.max(0,math.floor(num("expired")))
    s.cancelled = math.max(0,math.floor(num("cancelled")))
    s.goalDay = math.max(0,math.floor(num("goalDay")))
    s.daily = math.max(0,math.floor(num("daily")))
    s.week = math.max(0,math.floor(num("week")))
    s.weekly = math.max(0,math.floor(num("weekly")))
    if not string.find(text,'"goalDay":',1,true) then
        s.goalDay,s.daily=num("day"),num("day_rides")
        s.week,s.weekly=Career.week(s.goalDay),s.daily
    end
    s.stars, s.reviews = num("stars"), num("reviews")
    if s.reviews < 0 or s.stars < s.reviews or s.stars > s.reviews * 5 then
        s.stars, s.reviews = 0, 0
    end
    s.rides, s.meters, s.money = num("rides"), num("meters"), num("money")
    s.best, s.day, s.day_rides, s.day_money = num("best"), num("day"), num("day_rides"), num("day_money")
    -- A pre-0.4 save may already have trips today with no duration total.
    s.day_seconds=if string.find(text,'"day_seconds":',1,true) then math.max(-1,math.floor(num("day_seconds")))
        elseif s.day_rides>0 then -1 else 0
    for item in string.gmatch(string.match(text, '"areas":"([^"]*)"') or "", "[^,]+") do
        local label, n = string.match(item, "^(%x+):(%d+)$")
        local key, count = tonumber(label or "", 16), tonumber(n or "")
        if key ~= nil and count ~= nil then
            s.areas[key] = count
        end
    end
    return s
end

-- The game's date as one number (a game day lasts about 2 h of real time).
local function game_day(): number
    local oky, y = U.call("CLOCK::GET_CLOCK_YEAR", "->i32")
    local okm, m = U.call("CLOCK::GET_CLOCK_MONTH", "->i32")
    local okd, d = U.call("CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
    if not (oky and okm and okd and type(y) == "number" and type(m) == "number" and type(d) == "number") then
        return 0
    end
    if y%1~=0 or m%1~=0 or d%1~=0 or y<1 or y>9999 or m<0 or m>11 or d<1 or d>31 then return 0 end
    local day=y * 10000 + m * 100 + d
    return if Allowance.week(day)>0 then day else 0
end

local function gameui(): any
    return (vise :: any).gameui
end

local failure_logged: string? = nil

local function log_failure(why: any)
    local text = tostring(why)
    if text ~= failure_logged then
        failure_logged = text
        U.log("save stats not read: " .. text)
    end
end

local unified=Config.unifiedFixture
local storageFailed=false
local function checked(text:any):Stats
    assert(type(text)=="string" and #text<=4096,"Missing migrated counters")
    local s=from_text(text)
    assert(text_of(s)==text and s.rides>=0 and s.money>=0 and s.meters>=0 and s.best>=0
        and s.day_rides>=0 and s.day_rides<=s.rides and s.day_money>=0 and s.day_money<=s.money,
        "Invalid migrated counters")
    return s
end
local slots:any={}
if unified then
    slots[1]=checked(P.primary())
    if P.exists() then slots[2]=checked(P.secondary()) end
    M.now=slots[1]
end
-- Preview the other slot without switching profiles, loading a new save or
-- writing defaults. Reuse its decoded copy until the next profile switch.
local secondaryPreview: Stats? = nil
function M.preview(id:number): Stats?
    if id == P.id then return M.now end
    if id == 2 and not P.exists() then return nil end
    if slots[id] then return slots[id] end
    if id ~= 2 then return nil end
    if not secondaryPreview then secondaryPreview=from_text(P.secondary()) end
    return secondaryPreview
end

-- Mirror the last confirmed career records only. Story saves and the
-- existing profile store remain authoritative across upgrades and rollback.
local lucia: string? = nil
-- Build only from the last confirmed payload, never from a mutable session or the mirror.
local function summary(payload: string, id: number)
    -- Earlier v3 Jason records predate daily duration. Normalize just that missing
    -- field in memory and still require an exact canonical match for every counter.
    if id==2 and not payload:find('"day_seconds":',1,true) then
        local duration=from_text(payload).day_seconds
        payload=payload:gsub(',"accepted":',',"day_seconds":'..duration..',"accepted":',1)
    end
    local s=checked(payload)
    local membership,nextGoal=Career.membership(s)
    return {
        id=id, name=P.names[id], revision=P.revision(id),
        source=if id==1 then "story" else "partner",
        completedRides=s.rides, distanceMeters=s.meters, earningsDollars=s.money,
        bestStreakRides=s.best, acceptedOffers=s.accepted, declinedOffers=s.declined,
        expiredOffers=s.expired, driverCancellations=s.cancelled,
        rating={display=Rating.display(s.stars,s.reviews), stars=s.stars, reviews=s.reviews},
        career={membership=membership, nextGoal=nextGoal, goalDayCode=s.goalDay,
            dailyRides=s.daily, weekIndex=s.week, weeklyRides=s.weekly},
        lastDay={gameDateCode=s.day, rides=s.day_rides, earningsDollars=s.day_money,
            drivingSeconds=if s.day_seconds>=0 then s.day_seconds else nil},
        -- Expand after crossing the event boundary to stay below its 512-node limit.
        areas=string.match(payload,'"areas":"([^"]*)"') or "",
    }
end
local function sendSnapshot(primary: string, secondary: string)
    local data:any={Lucia=summary(primary,1)}
    if secondary~="" then data.Jason=summary(secondary,2) end
    (vise :: any).events.emit("rdyeme.drivers.v2",data)
end
local function snapshot()
    local events=(vise :: any).events
    if unified or not lucia or not events or not events.emit or not P.readable() then return end
    local jason=if P.exists() then P.secondary() else ""
    if type(jason)~="string" then return end
    local ok=pcall(sendSnapshot,lucia,jason)
    if not ok then U.log("Driver snapshot skipped: invalid or unavailable source") end
end

local function sameStory():boolean
    if save_gen==nil or not_read then return false end
    local g=gameui()
    if not g or not g.save_get then return false end
    local ok,gen,data,why=pcall(g.save_get,BLOB)
    return ok and gen==save_gen and why~="not_read" and (unified or data==observed)
end

local function profileMatches(payload:string?):boolean
    local ok,raw=pcall(vise.storage.get,"rdyeme_profiles_v1")
    if not ok or (raw~=nil and type(raw)~="table") then return false end
    if not raw then return not unified and P.id==1 and P.revision(1)==0 end
    if (raw["rev"..P.id] or 0)~=P.revision(P.id) then return false end
    if P.id==2 then return raw.created==true and raw.stats==payload end
    return not unified or raw.lucia==payload
end

local function save()
    local s = M.now
    if P.dev() then return true end
    if unified then
        local key=if P.id==1 then "lucia" else "stats"
        local done=P.update({[key]=text_of(s)})
        if not done then
            storageFailed=true
            U.log("Career write failed. Stop and recover before further payments.")
        end
        return done
    end
    if P.id==2 then
        -- Reject unknown nested schemas before an offer or review can replace them.
        if not pcall(summary,P.secondary(),2) or not profileMatches(P.secondary()) then return false end
        local payload=text_of(s)
        local done=P.update({stats=payload}) and profileMatches(payload)
        if done then snapshot() else U.log("Jason storage unavailable") end
        return done
    end
    local g = gameui()
    if not sameStory() or g == nil or g.save_set == nil then
        return false
    end
    local payload=text_of(s)
    local ok, done, err = pcall(g.save_set, BLOB, save_gen, payload)
    if ok and done==true then
        observed=payload
        if not sameStory() then return false end
        lucia=payload
        snapshot()
    end
    if not (ok and done) then
        U.log("stats not handed to the save: " .. tostring(if ok then err else done))
    end
    return ok and done==true
end

-- Separate versioned records keep pre-0.5.6 writers away from usage and
-- leave every career byte, settlement receipt and payment claim intact.
local USE="RydeME Benefits 1"
local function jasonKey():string
    return "rdyeme_benefits_v1_jason_"..P.revision(2)
end
local simulated:any=nil
local simulationRecord:any=nil
local highWater:{[number]:number}={}
local verified:{[number]:string}={}
local busy=false
local uncertain:{[number]:boolean}={}

local function encodeUsage(u:any):string
    return string.format("1:%d:%d:%d:%d:%d",u.day,u.week,u.daily,u.weekly,u.declines)
end

local function readUsage(expected:string?):any
    if P.dev() then
        return if simulationRecord==M.now then simulated else Allowance.empty()
    end
    if unified or uncertain[P.id] or not sameStory() or not profileMatches(P.secondary()) or M.blocked() then return nil end
    local raw:any
    if P.id==1 then
        local ok,gen,payload,status=pcall(gameui().save_get,USE)
        if not ok or gen~=save_gen or status~=nil then return nil end
        raw=payload
    else
        local ok,value=pcall(vise.storage.get,jasonKey())
        if not ok then return nil end
        raw=value
    end
    local previous=expected or verified[P.id]
    if previous and raw~=previous then return nil end
    if raw==nil then return Allowance.empty() end
    if raw=="1:empty" then
        verified[P.id]=raw
        return Allowance.empty()
    end
    if type(raw)~="string" or #raw>64 then return nil end
    local day,week,daily,weekly,declines=string.match(raw,"^1:(%d+):(%d+):(%d+):(%d+):(%d+)$")
    if not day or tonumber(day)==0 then return nil end
    verified[P.id]=raw
    return {day=tonumber(day),week=tonumber(week),daily=tonumber(daily),weekly=tonumber(weekly),declines=tonumber(declines)}
end

local function resetUsage(id:number)
    highWater[id],uncertain[id],verified[id]=nil,nil,nil
end

local function replaceStoryUsage(value:string):boolean
    if not sameStory() then return false end
    local g=gameui()
    local ok,done=pcall(g.save_set,USE,save_gen,value)
    if not ok or done~=true then return false end
    local read,gen,payload,status=pcall(g.save_get,USE)
    return read and gen==save_gen and status==nil and payload==value
end

function M.activate(id:number,action:string?):boolean
    if storageFailed or id<1 or id>3 then return false end
    local old=P.id
    local reset=action=="reset" or action=="delete"
    if action=="delete" and old~=2 then return false end
    if reset and old~=3 then
        if M.blocked() or not sameStory() then return false end
        if old==1 and not unified and not readUsage(nil) then return false end
        local priorUsage=verified[old]
        local blank=empty()
        local revision=P.revision(old)
        local changes:any={["rev"..old]=revision+1}
        if old==2 then
            changes.stats=text_of(blank)
            changes.created=action~="delete"
        end
        if old==1 and unified then changes.lucia=text_of(blank) end
        if not P.update(changes) then return false end
        local ok,raw=pcall(vise.storage.get,"rdyeme_profiles_v1")
        if not ok or type(raw)~="table" or raw["rev"..old]~=revision+1 or
            (old==2 and (raw.stats~=changes.stats or raw.created~=changes.created)) then
            storageFailed=true
            return false
        end
        if old==1 and not unified then
            local previous=M.now
            M.now=blank
            local saved=save()
            if not saved or (priorUsage and priorUsage~="1:empty" and not replaceStoryUsage("1:empty")) then
                M.now=previous
                if saved then
                    if not save() or not replaceStoryUsage(priorUsage) then storageFailed=true end
                end
                P.update({rev1=revision})
                return false
            end
        end
        resetUsage(old)
        M.now=blank
    elseif reset then
        resetUsage(old)
        P.defaults()
        M.now=empty()
        P.seed(M.now)
    end
    if id==2 and not P.exists() then
        if not P.update({created=true,stats=text_of(empty())}) then return false end
    end
    if old==2 or id==2 then snapshot() end
    secondaryPreview=nil
    slots[old]=M.now
    if not slots[id] then
        slots[id]=if id==2 then from_text(P.secondary()) else empty()
        if id==3 then P.seed(slots[id]) end
    end
    P.select(id)
    M.now=slots[id]
    M.last=""
    U.log("active profile "..P.name())
    return true
end

-- No fabricated reviews for trips from the original career.
function M.rating(): string
    return Rating.display(M.now.stars, M.now.reviews)
end

function M.storageStatus():string
    if storageFailed then return "Write failed" end
    if unified then return "Unified fixture" end
    if not P.readable() or not_read then return "Read error" end
    if M.blocked() then return "Payment unresolved" end
    return if save_gen then "Story + VISE" else "Waiting for save"
end

function M.generation(): number?
    return save_gen
end

function M.current(expected: number?): boolean
    if storageFailed or (unified and not save_gen) or expected ~= save_gen then return false end
    local g = gameui()
    if not g or not g.save_get then return expected == nil end
    local ok, gen = pcall(g.save_get, BLOB)
    return ok and type(gen) == "number" and gen == expected
end

function M.offer(answer: string)
    local s=M.now
    if answer=="accept" then s.accepted+=1
    elseif answer=="decline" then s.declined+=1
    elseif answer=="expired" then s.expired+=1
    else return end
    save()
end

function M.progress(): (number,number)
    local d,w=Career.progress(M.now,game_day())
    return d,w
end

function M.incentive(): (number,number)
    local day=game_day()
    local _,_,reward=Career.progress(M.now,day)
    return if save_gen and not not_read then reward else 0,day
end

-- One durable intent per normal driver, outside the story blob. Never infer
-- non-payment from a missing receipt. Only a verified terminal marker permits
-- another settlement. An interrupted operation is evidence, not a retry queue.
local pending:{[number]:any}={}
local function claimKey(id:number):string
    return "rdyeme_settlement_v1_"..id
end

local function previous():number?
    local ok,c=pcall(vise.storage.get,claimKey(P.id))
    if not ok then return nil end
    if c==nil then return 0 end
    if type(c)~="table" or c.version~=1 or c.owner~=P.id or type(c.serial)~="number"
        or c.serial%1~=0 or c.serial<1 or c.serial>=2147483647
        or type(c.revision)~="number" or type(c.receipt)~="number" or type(c.due)~="number"
        or (c.phase~="done" and c.phase~="aborted")
        or c.phase=="done" and (c.accepted~=c.due or c.posted~=true or c.stats~=true) then return nil end
    return c.serial
end

function M.blocked():boolean
    if P.dev() then return false end
    return pending[P.id]~=nil or previous()==nil or storageFailed or not P.readable()
        or not require("rydeme/notifications/journal").indexed()
end

function M.allowances():(any,string?)
    local day=game_day()
    if day==0 then return nil,"clock" end
    if day<math.max(highWater[P.id] or 0,M.now.goalDay) then return nil,"rollback" end
    local usage=readUsage(nil)
    if not usage then return nil,"storage" end
    local tier=Career.benefits(M.now)
    local b,why=Allowance.balance(tier,usage,day)
    if not b then return nil,why end
    highWater[P.id]=day
    b.owner,b.epoch,b.revision,b.generation,b.tier=P.id,P.epoch,P.revision(P.id),save_gen,tier.index
    b.record=M.now
    return b,nil
end

function M.sameAllowance(a:any,b:any):boolean
    return a~=nil and b~=nil and a.owner==b.owner and a.epoch==b.epoch and a.revision==b.revision
        and a.generation==b.generation and a.tier==b.tier and a.record==b.record
        and a.usage.day==b.usage.day and a.daily==b.daily and a.weekly==b.weekly and a.declines==b.declines
end

local function spend(kind:string,expected:any,validate:any):(boolean,string?)
    local b,reason=M.allowances()
    if not M.sameAllowance(b,expected) then return false,reason or "changed" end
    local nextUse,why=Allowance.spend(Career.benefits(M.now),b.usage,b.usage.day,kind)
    if not nextUse then return false,why end
    if type(validate)~="function" or not M.sameAllowance(b,M.allowances()) or not validate() then
        return false,"changed"
    end
    if P.dev() then
        simulated,simulationRecord=nextUse,M.now
        return true,nil
    end
    local payload=encodeUsage(nextUse)
    local ok,done
    if P.id==1 then ok,done=pcall(gameui().save_set,USE,save_gen,payload)
    else ok,done=pcall(vise.storage.set,jasonKey(),payload) end
    local after=readUsage(payload)
    if not ok or done~=true or not after or encodeUsage(after)~=payload
        or b.owner~=P.id or b.epoch~=P.epoch or b.generation~=save_gen or b.record~=M.now then
        uncertain[b.owner]=true
        return false,"storage"
    end
    return true,nil
end

function M.spendAllowance(kind:string,expected:any,validate:any):(boolean,string?)
    if busy then return false,"busy" end
    busy=true
    local ok,done,reason=pcall(spend,kind,expected,validate)
    busy=false
    if not ok then return false,"storage" end
    return done,reason
end

-- A claim belongs to the driver even if its original receipt is no longer
-- indexed. Keep the due amount distinct from confirmed income.
function M.paymentReview():any
    if P.dev() then return nil end
    local ok,c=pcall(vise.storage.get,claimKey(P.id))
    if not ok then return {} end
    if c==nil then return nil end
    if type(c)~="table" or c.owner~=P.id or c.version~=1 then return {} end
    if c.phase=="done" or c.phase=="aborted" then return nil end
    return {due=if type(c.due)=="number" and c.due>=0 then c.due else nil,
        bonus=if type(c.incentive)=="number" and c.incentive>=0 then c.incentive else nil}
end

-- An interrupted final marker can leave a completed-looking last row.
-- Expose it as unresolved without altering the original evidence.
function M.unresolved(receipt:number):boolean
    if P.dev() then return false end
    local ok,c=pcall(vise.storage.get,claimKey(P.id))
    return not ok or type(c)=="table" and c.owner==P.id and c.receipt==receipt and c.revision==P.revision(P.id)
        and c.phase~="done" and c.phase~="aborted"
end

local function recorded(c:any):boolean
    local ok,read=pcall(vise.storage.get,claimKey(c.owner))
    if not ok or type(read)~="table" then return false end
    for k,v in c do if read[k]~=v then return false end end
    return true
end

local function write(c:any,phase:string):boolean
    c.phase=phase
    local ok,done=pcall(vise.storage.set,claimKey(c.owner),table.clone(c))
    return ok and done==true and recorded(c)
end

local function owner(c:any):boolean
    return c==pending[P.id] and P.id==c.owner and P.epoch==c.epoch and P.revision(c.owner)==c.revision
        and c.generation==save_gen and sameStory()
end

local function checkpoint():boolean
    local expected=text_of(M.now)
    if P.id==1 and not unified then return observed==expected and profileMatches(nil) end
    return profileMatches(expected)
end

function M.ready(c:any):boolean
    return c~=nil and c.phase=="reserved" and require("rydeme/notifications/journal").indexed()
        and owner(c) and recorded(c) and checkpoint()
        and game_day()==c.day and M.now.rides==c.rides and M.now.money==c.money
        and M.now.daily==c.daily and M.now.weekly==c.weekly
end

function M.abort(c:any):boolean
    -- This is only called when no money call was made.
    if not c or c~=pending[c.owner] or c.phase~="reserved" or not recorded(c) then return false end
    if not write(c,"aborted") then return false end
    pending[c.owner]=nil
    return true
end

function M.reserve(ticket:any,record:any,total:number,day:number,incentive:number,route:string?):any
    if P.dev() or ticket.simulated or ticket.epoch~=P.epoch or ticket.generation~=save_gen
        or M.blocked() or not sameStory() or not profileMatches(if P.id==2 then P.secondary() elseif unified then P.primary() else nil)
        or total<0 or total%1~=0 then return nil end
    local serial=previous()
    local s=M.now
    local d,w,bonus,week=Career.progress(s,day)
    if not serial or week==0 or day<s.goalDay or week<s.week or incentive<bonus then return nil end
    local receipt=if record and record.row then record.row.id else nil
    if receipt and not require("rydeme/notifications/journal").indexed(record,ticket) then return nil end
    local c:any={version=1,serial=serial+1,owner=P.id,revision=P.revision(P.id),epoch=P.epoch,
        generation=save_gen,scope=if unified then "fixture" elseif P.id==1 then "story" else "partner",
        ticket=ticket.id,receipt=receipt or 0,route=route or "bank",quote=ticket.gross,due=total,
        rides=s.rides,money=s.money,goalDay=s.goalDay,week=s.week,daily=s.daily,weekly=s.weekly,
        day=day,nextWeek=week,nextDaily=d+1,nextWeekly=w+1,incentive=incentive,
        accepted=-1,posted=false,stats=false}
    pending[c.owner]=c
    -- Test the actual storage paths before crossing the irreversible money boundary.
    if not save() or not owner(c) or not checkpoint() or not write(c,"reserved") then
        pending[c.owner]=nil
        return nil
    end
    if not M.ready(c) then M.abort(c) return nil end
    if receipt then record.claim=c end
    return c
end

function M.confirm(c:any,accepted:number?,posted:boolean):boolean
    if not c or c~=pending[c.owner] or c.phase~="reserved" or not recorded(c) then return false end
    local exact=owner(c) and checkpoint() and accepted==c.due and posted
    c.accepted=if accepted and accepted>=0 and accepted%1==0 then accepted else -1
    c.posted=posted==true
    return write(c,if exact then "posted" else "uncertain") and exact
end

function M.complete(c:any):boolean
    if not c or c.phase~="recorded" or not owner(c) or not recorded(c) or not checkpoint() then return false end
    local s=M.now
    if s.rides~=c.rides+1 or s.money~=c.money+c.due or s.goalDay~=c.day or s.daily~=c.nextDaily
        or s.week~=c.nextWeek or s.weekly~=c.nextWeekly or not write(c,"done") then return false end
    pending[c.owner]=nil
    return true
end

function M.dispatch(): (string, number)
    local s = M.now
    local d = Config.dispatch
    if s.reviews == 0 or s.reviews < d.minimumReviews then return "New driver", 0 end
    -- Compare the same two-decimal score shown on the phone.
    local avg = tonumber(string.format("%.2f", s.stars / s.reviews)) or 0
    if avg >= d.priority then return "High Priority", 0 end
    if avg >= d.standard then
        local _,_,discount=Career.membership(s)
        return "Standard Priority", math.max(0,d.standardDelay-discount)
    end
    return "Low Priority", d.lowDelay
end

function M.delay(): number
    local _, seconds = M.dispatch()
    return seconds
end

function M.cancelStars(aboard: boolean): number
    return math.clamp(math.floor(if aboard then Config.cancelAboard else Config.cancelBefore), 1, 5)
end

function M.cancelled(aboard: boolean)
    local s = M.now
    s.cancelled+=1
    local stars = M.cancelStars(aboard)
    s.stars += stars
    s.reviews += 1
    M.last = string.format("Cancelled   /   $0   /   %d of 5 stars", stars)
    U.log(string.format("driver cancelled aboard=%s review=%d average=%s", tostring(aboard), stars, M.rating()))
    save()
end

function M.failed()
    local s = M.now
    s.stars += Rating.score(false, 0, 0, 0, 0, false, 0)
    s.reviews += 1
    M.last = "Interrupted   /   $0   /   1 of 5 stars"
    U.log("ride failed after boarding, 1 star")
    save()
end

function M.add(meters: number, money: number, area_label: number, stars: number, settledDay: number?, seconds: number?, claim:any?):boolean
    if claim then
        if claim.phase~="posted" or money~=claim.due or settledDay~=claim.day or not owner(claim)
            or not recorded(claim) or not checkpoint() then return false end
    elseif not P.dev() and (pending[P.id]~=nil or previous()==nil) then return false end
    local s = M.now
    local before=if claim then table.clone(s) else nil
    if before then before.areas=table.clone(s.areas) end
    s.stars += stars
    s.reviews += 1
    U.log(string.format("review %d stars, average %s", stars, M.rating()))
    M.last = string.format("Completed   /   $%d   /   %d of 5 stars", money, stars)
    s.rides += 1
    s.meters += meters
    s.money += money
    local day = settledDay or game_day()
    Career.advance(s,day)
    if day ~= s.day then
        s.day, s.day_rides, s.day_money, s.day_seconds = day, 0, 0, 0
    end
    s.day_seconds=if seconds and s.day_seconds>=0 then s.day_seconds+math.max(0,math.floor(seconds)) else -1
    s.day_rides += 1
    s.day_money += money
    if area_label ~= 0 then
        s.areas[area_label] = (s.areas[area_label] or 0) + 1
    end
    local saved=save()
    if not claim then return saved==true end
    if not saved or not owner(claim) or not checkpoint() then
        if before then for k,v in before do (s::any)[k]=v end end
        M.last="Unconfirmed / Check payment records"
        return false
    end
    claim.stats=true
    if not write(claim,"recorded") then return false end
    return claim.receipt~=0 or M.complete(claim)
end

-- The shift's run of rides in a row now: a new best is kept.
function M.streak(n: number)
    if n > M.now.best then
        M.now.best = n
        save()
    end
end

-- The game day's rides and money (none when the last ride was on another day).
function M.today(): (number, number, number?)
    local s = M.now
    if s.day == 0 or s.day ~= game_day() then
        return 0, 0, 0
    end
    return s.day_rides, s.day_money, if s.day_seconds>=0 then s.day_seconds else nil
end

-- The area label with the most rides, 0 for none.
function M.top_area(): number
    local best, most = 0, 0
    for label, n in M.now.areas do
        if n > most or (n == most and label < best) then
            best, most = label, n
        end
    end
    return best
end

-- Reads the totals of a story save the game loaded. True when another save was loaded after the first read.
function M.tick(): boolean
    local g = gameui()
    if g == nil or g.save_get == nil then
        return false
    end
    local ok, gen, data, why = pcall(g.save_get, BLOB)
    if not ok or type(gen) ~= "number" or gen == save_gen then
        if not ok or gen == false then
            log_failure(if ok then data else gen)
        end
        return false
    end
    local first = save_gen == nil
    resetUsage(1)
    observed=if type(data)=="string" then data else nil
    if unified then
        -- Keep the generation guard for real cash, never import another save's career.
        save_gen=gen
        M.last=""
        return not first
    end
    -- Never write the original name. Import only when the existing slot really is absent.
    if data == nil and why ~= "not_read" then
        local read, oldGen, legacy, status = pcall(g.save_get, LEGACY)
        if not read or oldGen ~= gen or status == "not_read" then
            why = "not_read"
        elseif type(legacy) == "string" then
            data = legacy
            U.log("loaded legacy RydeME Partner Stats into memory")
        end
    end
    M.last = ""
    save_gen = gen
    not_read = why == "not_read"
    if type(data) == "string" then
        local version = tonumber(string.match(data, '"v":(%d+)'))
        if not version or version > 3 or not string.find(data, '"rides":%d+') or not string.match(data, "}%s*$") then
            not_read = true
            U.log("unknown or damaged stats, writes disabled for this load")
        end
    end
    slots[1] = from_text(if type(data) == "string" then data else nil)
    if P.id==1 then M.now=slots[1] end
    lucia=if not_read then nil else text_of(slots[1])
    snapshot()
    U.log(string.format("save generation %d%s: %d rides, %.1f km, %d $, best run %d", gen,
        if not_read then " (not read at this load: counted, not saved)" elseif data == nil then " (none)" else "",
        M.now.rides, M.now.meters / 1000, M.now.money, M.now.best))
    return not first
end

-- Asked for at load, so VISE reads the blob at the first story save the game loads.
pcall(function()
    local g = gameui()
    if g ~= nil and g.save_get ~= nil then
        g.save_get(BLOB)
        g.save_get(LEGACY)
        g.save_get(USE)
    end
end)

return M
