--!nonstrict
-- Contextual bookings. Standard uses the same checked planner as every other purpose.
local Pick = require("rydeme/locations/pick")
local G = require("rydeme/core/config").groups
local pools = require("rydeme/locations/index")
local cells = require("rydeme/locations/drops_all").cells
local M = {}
local Stops=require("rydeme/core/config").dropoffs
local cap, chunk = 160, 16
-- One primary purpose, two category pools, relative weight by time,
-- probability of travelling towards the anchor by time. The second pool is the anchor.
local rules = {
    {"Airport transfer", "airport_links", "airport_transfer", {14,9,10,7}, {70,50,45,30}},
    {"Hospitality", "hotel_links", "hospitality", {12,14,15,7}, {18,58,80,65}},
    {"Nightlife", "night_links", "nightlife", {2,4,22,36}, {20,50,85,20}},
    {"Business", "office_links", "business", {24,20,8,4}, {85,55,20,35}},
    {"Shopping", "shop_links", "shopping", {8,24,14,5}, {65,55,35,25}},
    {"Residential commute", "residential", "business", {28,8,22,7}, {90,50,10,30}},
    {"Transport connection", "transport_links", "transport_connection", {14,12,10,8}, {75,50,30,35}},
    {"Leisure", "leisure_links", "leisure", {8,18,15,7}, {65,70,55,30}},
    {"Standard", "standard", "standard"},
}
-- Look up a tile once. Exact distance, recency and road access are checked later.
local function availability(p,category)
    if not p.tile then return 0 end
    local offset=if p.donor then 1 else 9
    local near,total=0,0
    for _,tag in pools.members[category] do
        total+=p.tile[tag+offset]
        near+=p.tile[tag+offset+16]
    end
    if total < (if p.kind=="Shared" then 2 else 1) then return 0 end
    return if near>0 then 1+math.min(near,8)/8 else 0.4
end

-- Calibrate against completed offers, retaining the period and tile effects.
local balance={1.75,1.05,0.75,1,0.94,1.1,0.8,1.05}
function M.purposeWeight(p,id)
    if not p.priority or id<1 or id>8 then return 1 end
    if p.preferred==rules[id][1] then return 2 end
    return if id==1 or id==2 or id==4 then 1.4 else 1
end
local function draw(p)
    if p.forced then return p.forced,p.direction=="Return" end
    if not p.used[9] and (p.specials>=3 or (p.attempt==0 and math.random(100)<=p.standardRate)) then
        return 9,false
    end
    local total,choices=0,{}
    if p.specials<3 then
        for id=1,8 do
            if p.used[id] then continue end
            local rule=rules[id]
            local base=rule[4][p.period]*balance[id]
            base*=M.purposeWeight(p,id)
            if id==p.last then base*=0.45 end
            local forward=rule[5][p.period]/100
            if p.reverse then forward=1-forward end
            for side=2,3 do
                local back=side==3
                if p.direction=="Outbound" and back or p.direction=="Return" and not back then continue end
                local w=base*availability(p,rule[side])*(if back then 1-forward else forward)
                if w>0 then
                    total+=w
                    table.insert(choices,{total,id,back})
                end
            end
        end
    end
    if total==0 then return (if p.used[9] then nil else 9),false end
    local v=math.random()*total
    for _,item in choices do
        if v<=item[1] then return item[2],item[3] end
    end
end

function M.resolve(i)
    local a = pools.data
    local shard, cell, row = a[i],a[i+1],a[i+2]
    local block = cells[shard] and cells[shard][cell]
    local r = block and block[row]
    if not r or r[1]~=a[i+3] or r[2]~=a[i+4] or r[3]~=a[i+5] or r[4]~=a[i+6] then return nil end
    return r, a[i+7]
end

local function same(a,b,gap)
    if not b then return false end
    if a.slot==b.slot or Pick.distance(a,b)<=gap or (a.tag==1 and b.tag==1) then return true end
    for _,v in {a.label,a.long} do
        if v and v~=0 and (v==b.label or v==b.long) then return true end
    end
    return false
end

local function begin(p,leg,from,pool)
    p.leg, p.from, p.pool = leg,from,pool
    p.offset, p.n, p.cursor = math.random(#pool)-1,math.min(cap,#pool),0
    p.lists = {{},{},{},{},{}}
    p.count, p.blocked = 0,0
end

local function attempt(p)
    local id,back=draw(p)
    if not id then return false end
    local rule=rules[id]
    if p.forced and id~=9 and p.direction=="Auto" then
        back=(math.random(100)>rule[5][p.period])~=p.reverse
    end
    if p.party then p.kind=p.party(id) end
    p.used[id]=true
    p.attempt+=1
    if id~=9 then p.specials+=1 end
    p.first=p.first or id
    p.id,p.purpose=id,rule[1]
    p.returning=p.reverse and id~=9 and p.direction=="Auto"
    p.origin,p.target=rule[2],rule[3]
    if back then p.origin,p.target=p.target,p.origin end
    p.pick,p.via,p.via3,p.dest=nil,nil,nil,nil
    p.limit,p.floor,p.wish=nil,nil,p.initialWish
    begin(p,"pick",p.cab,pools[p.origin])
    return true
end

-- Fixed road-survey fixtures, only exposed by the Developer profile.
-- R1 slot 8841 is Nauticus Condos, each terminal slot is a lower approach.
local lower = {Central=5585,North=5609,South=5617}
local function area(from)
    local x,y=math.floor(from.x/1000),math.floor(from.y/1000)
    local tile=if math.abs(y)<15 then pools.tiles[x*100+y] else nil
    return tile,not tile or tile[1]<80
end

-- Use the same origin density as Standard dispatch. Freeze both limits per search.
function M.limits(from,ratingRange)
    if ratingRange~=3000 then return ratingRange,nil end
    local _,sparse=area(from)
    if sparse then return 5000,3000 end
    return 3000,1500
end

function M.new(from,hour,donor,kind,lo,hi,wish,airport,last,previousPickup,previousDrop)
    if airport and airport~="Off" then
        local terminal=lower[string.match(airport,"%S+$")]
        local inbound=string.sub(airport,1,2)=="To"
        local source=if inbound then 8841 else terminal
        local target=if inbound then terminal else 8841
        local p={id=1,purpose=rules[1][1],origin=if inbound then "residential" else "airport_transfer",
            target=if inbound then "airport_transfer" else "residential",airport=airport,
            returning=false,donor=donor,kind=kind,lo=lo,hi=hi,wish=wish,
            seconds=0,ticks=0,tried=0,probes=0,routes=0,done=false,testTarget=target}
        if not terminal or not require("rydeme/career/profiles").dev() or kind=="Shared" then
            M.cancel(p,"invalid airport fixture")
            p.help="Airport test / Choose Solo or Group"
        else
            begin(p,"pick",from,{source})
        end
        return p
    end
    local t = if hour>=6 and hour<11 then 1 elseif hour>=11 and hour<17 then 2
        elseif hour>=17 and hour<22 then 3 else 4
    local profiles=require("rydeme/career/profiles")
    local purpose=profiles.value(8)
    local forced=nil
    if purpose and purpose~="Auto" then
        for i,r in rules do if r[1]==purpose then forced=i break end end
    end
    local tile,sparse=area(from)
    return {period=t, donor=donor, kind=kind, lo=lo, hi=hi, wish=wish, initialWish=wish, cab=from,
        seconds=0,ticks=0,tried=0,probes=0,done=false,routes=0,leg="select",
        previousPickup=previousPickup,previousDrop=previousDrop,
        tile=tile,standardRate=if sparse then 14 else 6,forced=forced,last=last,
        reverse=math.random(12)==1,direction=profiles.value(9) or "Auto",
        attempt=0,specials=0,used={},failed={},misses={}}
end

function M.cancel(p,why)
    Pick.cancel(p.pick)
    Pick.cancel(p.via)
    Pick.cancel(p.via3)
    Pick.cancel(p.dest)
    Pick.cancel(p.extension)
    p.done,p.reason,p.lists,p.pool = true,why,nil,nil
    if p.airport then
        p.help=if p.blocked and p.blocked>0 then "Drive near pedestrians and retry"
            elseif p.leg=="pick" and p.gap then
                string.format("%dm / %s",math.floor(p.gap),if p.gap>5000 then "Too far from pickup" else "No pickup route")
            else "Airport route unavailable"
    end
end

local function miss(p,why)
    if not p.airport and not p.forced then
        table.insert(p.misses,p.purpose.." "..why)
        -- Do not probe the same rejected pickup/destination combination twice.
        if p.pick and p.pick.result and p.leg=="dest" then
            local key=p.pick.result.slot
            p.failed[key]=p.failed[key] or {}
            if p.dest then
                for slot in p.dest.probed do p.failed[key][slot]=true end
            end
        end
        if p.probes<36 and attempt(p) then return end
    end
    M.cancel(p,why)
end

function M.donorOK(p,donor)
    return donor or not (p.pick.result.home or (p.via and p.via.result.home) or (p.via3 and p.via3.result.home))
end

local function pickupMeters(p)
    return (if p.via then p.via.length else 0)+(if p.via3 then p.via3.length else 0)
end

local function viaLimit(p)
    return (p.maxRide or Pick.RIDE_MAX)-Pick.RIDE_MIN-pickupMeters(p)
end

local function add(p,slot)
    local row,tag = M.resolve(slot)
    if not row then M.cancel(p,"index mismatch") return end
    if p.airport and (if slot==8841 then tag~=6 else tag~=1) then
        M.cancel(p,"airport index mismatch")
        return
    end
    local drop = p.leg=="dest" or p.leg=="extension"
    -- Cull distant stops before allocating yards or checking recent visits.
    local dx,dy = row[2]/10-p.from.x,row[3]/10-p.from.y
    if p.airport and not drop then p.gap=math.sqrt(dx*dx+dy*dy) end
    local r = if drop then p.limit elseif p.leg~="pick" then math.min(G.maxRoute,viaLimit(p)) else (p.maxPickup or 5000)
    if dx*dx+dy*dy>r*r then return end
    if not p.airport then
        if p.leg=="pick" and slot==p.previousPickup then return end
        if drop and slot==p.previousDrop then return end
    end
    local d,heat = Pick.contextPlace(row,drop,p.airport~=nil)
    -- In sparse tiles allow old stops at low priority on the Standard pass.
    -- The decoder still rejects inaccessible, dead and pickup-only destinations.
    if not d and p.id==9 and p.standardRate==14 then
        d=Pick.contextPlace(row,drop,true)
        heat=0.05
    end
    if not d then return end
    if not drop and d.home and not p.donor then p.blocked+=1 return end
    d.slot,d.tag = slot,tag
    local dist = Pick.distance(p.from,d)
    local round = 1
    if drop then
        if p.leg=="extension" then
            for _,leg in p.chain do
                if same(d,leg.result,150) then return end
            end
            -- OberDriver 0.7.0 ober_stops: keep moving away from the pickup.
            local origin=p.pick.result
            if Pick.distance(origin,d)<Pick.distance(origin,p.from)+dist/3 then return end
        end
        local failed=p.failed and p.failed[p.pick.result.slot]
        if failed and failed[slot] then return end
        if dist>p.limit or same(d,p.pick.result,400) or same(d,p.via and p.via.result,400)
            or same(d,p.via3 and p.via3.result,400) then return end
    else
        -- Only the fixed simulation may request a nearby approach.
        round = if p.airport and dist<200 then 1 else Pick.contextRound(dist)
        if not round or (p.leg~="pick" and (dist>G.maxRoute or same(d,p.pick.result,G.minGap)
            or same(d,p.via and p.via.result,G.minGap))) then return end
    end
    local list = p.lists[round]
    -- Prefer the requested ride length. A little jitter avoids always selecting the same stop.
    local delta = if drop then math.abs(1.25*dist-p.wish) else 0
    d.rank = (delta + 50 + math.random()*350)/heat
    local i = #list+1
    while i>1 and list[i-1].rank>d.rank do i-=1 end
    local max = if drop then 12 else 4
    if i<=max then
        table.insert(list,i,d)
        if #list>max then table.remove(list) end
    end
    p.count+=1
end

-- Keep the sampled rule ID for repeat suppression and party selection.
-- Resolve the customer-facing purpose once, after every leg passes.
local function classify(p)
    local a,b=p.pick.result,p.dest.result
    local via=p.via and p.via.result
    local third=p.via3 and p.via3.result
    local stay=(third and pools.stays[third.slot]) or pools.stays[a.slot] or (via and pools.stays[via.slot]) or pools.stays[b.slot]
    if not stay then return end
    local airport=a.tag==1 or b.tag==1 or (via and via.tag==1) or (third and third.tag==1)
    p.purpose=if airport then rules[1][1] else stay.." Transfer"
    p.context={accommodation=stay, pickup=a.tag, via=via and via.tag, via3=third and third.tag, dropoff=b.tag,
        arriving=b.tag==2, period=p.period, rule=p.id}
end

-- Display only. Keep the original purpose for dispatch and saved records.
function M.displayPurpose(p)
    local stay=p.context and p.context.accommodation
    if stay and p.purpose==stay.." Transfer" then return stay.." transfer" end
    if p.purpose=="Hospitality" then return "Hotels and lodging" end
    return p.purpose
end

-- Each extension is optional. Keep the longest checked prefix on a miss.
-- One live batch at most, inside the original 36 probe / 18 second budget.
local function complete(p)
    if p.extension then Pick.cancel(p.extension) end
    p.extension=nil
    if p.chain and #p.chain<2 then p.chain=nil end
    p.done,p.lists,p.pool=true,nil,nil
end

local function extend(p,c)
    if not p.chain then
        if not p.stopSeats or p.kind=="Solo" or p.airport or p.stopSeats<2
            or (not p.dropRange and math.random()>=Stops.chance) then complete(p) return end
        p.chain={}
        p.service=pickupMeters(p)
        local riders=if p.kind=="Shared" and not p.via3 then 2 else p.stopSeats
        -- A natural three-rider split can share the final stop even when
        -- there is room for a longer route. Exact Developer filters win.
        local target=if p.dropRange then p.dropRange[2] elseif p.via3 then math.random(2,3) else 3
        p.stopLimit=math.min(target,riders)
    end
    table.insert(p.chain,c)
    p.service+=c.length
    p.extension=nil
    local ceiling=p.maxRide or Pick.RIDE_MAX
    local left=(if p.dropRange then ceiling else math.min(p.hi or Pick.RIDE_MAX,ceiling))-p.service
    if #p.chain>=p.stopLimit or left<Stops.minLeg or p.probes>=36 or p.seconds>=16 then
        complete(p) return
    end
    p.floor,p.limit=Stops.minLeg,math.min(left,Stops.maxLeg)
    if p.dropRange and #p.chain+1<p.dropRange[1] then
        p.limit=math.min(p.limit,left-Stops.minLeg)
        if p.limit<p.floor then complete(p) return end
    end
    p.wish=math.clamp(p.initialWish-p.service,p.floor,p.limit)
    begin(p,"extension",c.result,pools.residential)
end

function M.tick(p,dt)
    if p.done then return end
    p.ticks+=1
    p.seconds+=dt
    if p.leg=="extension" and (p.seconds>18 or p.ticks>1200) then complete(p) return end
    if p.seconds>18 or p.ticks>1200 then M.cancel(p,"deadline "..p.leg) return end
    if p.leg=="select" then attempt(p) end
    local leg = p.leg
    local c = p[leg]
    if not c then
        -- Systematic sample without replacement, with a uniformly random circular offset.
        for _=1,math.min(chunk,p.n-p.cursor) do
            local index = (p.offset + math.floor(p.cursor*#p.pool/p.n))%#p.pool+1
            p.cursor+=1
            p.tried+=1
            add(p,p.pool[index])
            if p.done then return end
        end
        if p.cursor<p.n then return end
        if leg=="extension" then
            if p.count==0 or p.probes>=36 then complete(p) return end
            local nextLeg=Pick.contextChoice(p.from,p.lists,"dest",p.wish,p.floor,p.limit)
            nextLeg.budget=math.min(Stops.probes,36-p.probes)
            nextLeg.probed={}
            p.extension=nextLeg
            return
        end
        if p.count==0 then
            miss(p,leg..(if p.blocked>0 then ": empty, donor exclusions" else ": no candidate"))
            return
        end
        if p.probes>=36 then M.cancel(p,"route budget") return end
        local mode=if leg=="via3" then "via" else leg
        local approach=if mode=="via" then viaLimit(p) else p.maxPickup
        p[leg] = Pick.contextChoice(p.from,p.lists,mode,p.wish,p.floor,p.limit,approach)
        p[leg].probed={}
        p[leg].budget=math.min(36-p.probes,if p.airport or p.forced or p.id==9 then 12 elseif p.kind=="Shared" then 3 else 4)
        p[leg].singleTest=p.airport~=nil
        return
    end
    local before=c.attempts
    Pick.choose_tick(c,dt)
    p.probes+=c.attempts-before
    if not c.done then return end
    if leg=="extension" and (not c.result or not c.length) then complete(p) return end
    if not c.result or not c.length then miss(p,leg..": no checked route") return end
    p.routes+=1
    if leg=="extension" then extend(p,c)
    elseif leg=="dest" then
        classify(p)
        p.displayPurpose=M.displayPurpose(p)
        extend(p,c)
    elseif leg=="pick" and p.kind=="Shared" then
        begin(p,"via",c.result,pools[p.origin])
    elseif leg=="via" and (p.stopSeats or 0)>=3 and viaLimit(p)>=G.minGap
        and (if p.dropRange then p.dropRange.pickups==3 else math.random(3)==1) then
        begin(p,"via3",c.result,pools[p.origin])
    else
        local via = pickupMeters(p)
        p.limit = (p.maxRide or Pick.RIDE_MAX)-via
        if p.limit<Pick.RIDE_MIN then miss(p,"via: too long") return end
        p.floor = math.max(Pick.RIDE_MIN,math.min(p.pick.length,(p.maxRide or Pick.RIDE_MAX)*0.8)-via)
        if p.dropRange and p.kind~="Solo" then
            -- Leave space for the requested onward legs within the rating cap.
            p.limit-=(p.dropRange[1]-1)*Stops.minLeg
            if p.limit<p.floor then miss(p,"no room for drops") return end
        end
        p.wish = math.clamp(p.wish-via,p.floor,p.limit)
        begin(p,"dest",c.result,if p.testTarget then {p.testTarget} else pools[p.target])
    end
end

function M.describe(p)
    local function slot(c) return if c and c.result then c.result.slot else 0 end
    return string.format("C %s %s>%s reverse=%s %s slots=%d/%d/%d/%d sampled=%d probes=%d legs=%d ticks=%d elapsed=%.3f status=%s",
        p.purpose or "Unselected",p.origin or "-",p.target or "-",tostring(p.returning),p.kind,slot(p.pick),slot(p.via),slot(p.via3),slot(p.dest),
        p.tried,p.probes,p.routes,p.ticks,p.seconds,(p.reason or "paired")..(if p.airport then " test="..p.airport else " attempts="..p.attempt.." standard_weight="..p.standardRate))
end

return M
