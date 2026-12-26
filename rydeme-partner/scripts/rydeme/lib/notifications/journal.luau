--!nonstrict
-- Activity archive. Each row is a separate flat storage value, independent of
-- the limited story blob. Receipt IDs are never payable trip tickets.
local U = require("rydeme/core/util")
local C = require("rydeme/core/config").pickup
local rideName = require("rydeme/core/config").rideName
local Pref=require("rydeme/storage/preferences")
local P=require("rydeme/career/profiles")
local J = { queue = {}, count = 0, messages = {} }

-- VISE 0.9.7 notification bridge. Keep the phone feed independent of native
-- availability and the transient HUD queue. No address-book or save writes.
local nativeName="VISE::_PHONE_NOTIFY"
local supported=nil
-- Reuse the launcher's picture registration. Keep 64-bit keys as hex strings.
local icon=0
function J.setIcon(key)
    if (type(key)=="string" and key:match("^0[xX]%x+$"))
        or (type(key)=="number" and key>0 and key==math.floor(key)) then
        icon=key
    end
end
local function cstr(text)
    local b=buffer.create(#text+1)
    buffer.writestring(b,0,text)
    return b
end
local function banner(title,body)
    if supported==nil then
        local ok,hash=pcall(vise.native.resolve,nativeName)
        supported=ok and type(hash)=="string" and hash~=""
        if not supported then U.log("Native messages unavailable, using Driver updates") end
    end
    if not supported then return false end
    local result=vise.native.call(nativeName,"u32,buf,buf,buf,u32,u64,u32->u32",
        vise.joaat("rydeme_partner"),cstr("RydeME Partner"),cstr(title),cstr(body),0,icon,4000)
    return if type(result)=="number" and result>0 then result else nil
end

-- The native queue retires banners while the phone is open. Keep only
-- the newest alert here. Driver updates always gets its copy immediately.
local pending=nil
function J.clearMessages()
    pending=nil
    table.clear(J.messages)
end
local render
local function record(title,body,uiOnly,rider)
    if type(body)~="string" or body=="" then return end
    local q=J.messages
    if #q==3 then table.remove(q) end
    table.insert(q,1,{title=title,body=body})
    if not uiOnly then pending={title=title,body=body,rider=rider,at=U.clock} end
    U.log("Driver updates / "..(if P.dev() then "Test / " else "")..title.." / "..body)
end
function J.booking(body)
    record(render("booking_title","New booking"),render("booking",body,body),true,nil)
end
function J.message(title,body,rider)
    record(title,body,false,rider)
end
function J.tickBanner(appOpen,job)
    local b=pending
    if not b then return end
    if (b.rider and (job~=b.rider or job.phase~="wait"))
        or U.clock-b.at>15 then
        pending=nil
        U.log("Banner stale / "..b.title)
        return
    end
    local phone=vise.gameui and vise.gameui.phone
    local open=appOpen
    if not open and phone and phone.is_open then
        local ok,value=pcall(phone.is_open)
        open=not ok or value==true
    end
    if open then
        if not b.deferred then U.log("Banner deferred / "..b.title) end
        b.deferred=true
        b.closed=nil
        return
    end
    if b.deferred then
        b.closed=b.closed or U.clock
        if U.clock-b.closed<0.5 then return end
    end
    pending=nil
    local ok,id=pcall(banner,b.title,b.body)
    if not ok then supported=false end
    U.log(string.format("Banner %s / %s / delay=%.1fs",if ok and id then "queued id="..tostring(id)
        else "unavailable",b.title,U.clock-b.at))
end
-- Rotate each situation separately without consuming gameplay randomness.
local pickupLines={
    waiting={"Hey, I'm here! I'll keep an eye out for you.", "Hi! I'm ready when you are.", "I'm here. Give me a wave when you pull up!"},
    door={"Hey, I'm by the entrance.", "I'm just outside the door. See you in a sec!", "I'll wait by the door for you."},
    walking={"Hey, I'm walking over now.", "On my way over. See you in a sec!", "Just heading over to meet you!"},
    group={"Hey, we're here!", "We're ready. We'll keep an eye out for you.", "Hi! We're together at pickup. See you soon!"}
}
-- Shuffle each category without touching the dispatch RNG. Remember text across edits.
local seed=1
if vise.time and vise.time.clock then seed=1+math.floor(vise.time.clock()*1000000)%2147483646 end
local bags,last={},{}
local function choose(key)
    local lines=Pref.messages[key] or pickupLines[key]
    local bag=bags[key]
    if not bag or bag.source~=lines or #bag==0 then
        bag=table.clone(lines)
        bag.source=lines
        bags[key]=bag
        for i=#bag,2,-1 do
            seed=seed*48271%2147483647
            local j=1+seed%i
            bag[i],bag[j]=bag[j],bag[i]
        end
        if #bag>1 and bag[#bag]==last[key] then bag[1],bag[#bag]=bag[#bag],bag[1] end
    end
    last[key]=table.remove(bag)
    return last[key]
end
-- Format once before the feed/banner split. Never re-parse inserted user or game text.
render=function(key,fallback,field)
    if not Pref.messages[key] then return fallback end
    local text=choose(key):gsub("{(%w+)}",function(name)
        return if name=="driver" then P.name() else field
    end)
    if #text>96 or text:find("[{}]") then return fallback end
    return text
end
function J.passenger(j)
    local key=if j.info.kind=="Group" and not j.reduced then "group" elseif j.porch then "door"
        elseif j.walking then "walking" else "waiting"
    local body=choose(key):gsub("{driver}",P.name())
    -- Preserve custom files, including the two old shipped examples on disk.
    if key=="group" and j.info.pax==3 then
        if body=="Hey, we're both here!" then body="Hey, we're all here!" end
        if body=="Hi! There are two of us. See you soon!" then body="Hi! There are three of us. See you soon!" end
    end
    J.message(if j.third and j.info.kind=="Shared" then "Third passenger" elseif j.first then render("second_passenger_title","Second passenger") else render("passenger_title","Passenger"),body,j)
end
local memory = {}
local head = "pro_history_count"
local writable = true
local function get(k)
    local ok,v = pcall(function() return vise.storage.get(k) end)
    if not ok then writable = false end
    return ok and v or nil
end
local sessions={}
local prefix=""
local function restore()
    prefix=if P.id==1 and P.revision(1)==0 then "" else "p"..P.id.."_"..P.revision(P.id).."_"
    head=prefix.."pro_history_count"
    J.count=0
    memory={}
    writable=true
    if P.dev() then return end
    local meta = get(head)
    if type(meta) == "table" and type(meta.n) == "number" and meta.n >= 0 and meta.n % 1 == 0 then
        J.count = meta.n
    elseif meta ~= nil then
        writable = false
    end
end
restore()
function J.switch(old,reset)
    table.clear(bags)
    if reset then sessions[old]=nil
    else sessions[old]={count=J.count,memory=memory,writable=writable,head=head,prefix=prefix} end
    table.clear(J.queue)
    J.clearMessages()
    local state=sessions[P.id]
    if state then
        J.count,memory,writable,head,prefix=state.count,state.memory,state.writable,state.head,state.prefix
    else restore() end
end
-- Only these notices also reach the phone. Keep queue and receipt identities stable.
local phoneTitles={
    ["Ride complete"]="ride_complete_title", ["Dispatch suspended"]="dispatch_suspended_title",
    ["Suspension ended"]="suspension_ended_title", ["Second pickup"]="second_pickup_title",
    ["Rider waiting"]="rider_waiting_title",
}
function J.notify(title, detail, warning, value, template, field)
    -- Never rewrite financial amounts, warnings or directions.
    if Pref.values.humour and not warning then
        if title=="Booking missed" and detail=="No rating penalty" then
            detail="They walked. No rating penalty"
        elseif title=="At pickup" and detail=="Wait for the passenger" then
            detail="Give your rider a moment"
        end
    end
    local q = J.queue
    -- Discard obsolete notices if a trip ends or a new urgent event supersedes them.
    if title=="At pickup" or title=="Passenger onboard" or title=="Ride complete" or title=="Both riders aboard" or title=="3 riders aboard" or title=="2 riders aboard" or title=="Driver cancelled"
        or title=="Damage cancellation" or title=="Passenger cancelled" or title=="Interrupted"
        or title=="Grace period" or title=="Late pickup" or title=="Booking accepted" or title=="Unconfirmed" then
        for i=#q,1,-1 do
            local name=q[i].title
            local riderNotice=name=="Rider 2 unavailable" and (title=="At pickup" or title=="Passenger onboard")
            if not riderNotice and name~="History storage unavailable" and name~="Driver rating" then table.remove(q,i) end
        end
    end
    -- Keep the impact and fare cap readable if cornering triggers on the next sample.
    if title=="Passenger concerned" then
        for _,pending in q do
            if pending.title=="Vehicle damaged" or pending.title=="One major hit left" then return end
        end
    end
    local last = q[#q]
    if last and last.title == title and last.detail == detail and last.value == value then return end
    if warning and title~="History storage unavailable" then
        for i=#q,1,-1 do
            local t=q[i].title
            if t~="History storage unavailable" and t~="Driver rating" and t~="Ride complete" then table.remove(q,i) end
        end
    end
    local phoneTitle=phoneTitles[title]
    if phoneTitle then
        local body=if template then render(template,detail,field) else detail
        if template=="test_fare" and not string.find(body,"No payout",1,true) then body=detail end
        J.message(render(phoneTitle,title),(if value then value.." / " else "")..(body or ""))
    end
    if #q >= 4 then table.remove(q,1) end
    q[#q+1] = {title=title,detail=detail or "",warning=warning,value=value,untilAt=0}
    U.log("notice " .. title .. " / " .. (detail or "") .. (if value then " / "..value else ""))
end
function J.current()
    local q = J.queue
    if q[1] and q[1].untilAt > 0 and U.clock >= q[1].untilAt then table.remove(q,1) end
    if q[1] and q[1].untilAt == 0 then q[1].untilAt = U.clock + 2.7 end
    return q[1]
end
local function key(n) return prefix.."pro_trip_" .. tostring(n) end
local function store(k, v)
    if not writable then return false end
    local ok, done = pcall(function() return vise.storage.set(k, v) end)
    return ok and done == true
end
local function persist(row, first)
    local n = row.id
    if P.dev() then memory[n]=row return true end
    local k = key(n)
    if first and writable and get(k) ~= nil then writable = false end
    if not store(k,table.clone(row)) or (first and not store(head,{n=n})) then
        writable = false
        memory[n] = row
        J.notify("History storage unavailable","New receipts are session only",true)
        return false
    end
    return true
end

-- A missing index after the first row write must not reopen paid intake
-- on restart. Never infer a successful deposit from the receipt itself.
function J.indexed(state,ticket)
    if P.dev() then return true end
    if not writable then return false end
    local meta=get(head)
    if not writable or not (meta==nil and J.count==0 or type(meta)=="table" and meta.n==J.count)
        or get(key(J.count+1))~=nil or not writable then return false end
    if J.count==0 then return state==nil end
    local row=get(key(J.count))
    if not writable or type(row)~="table" or row.id~=J.count or type(row.status)~="string" then return false end
    if not state then return true end
    return state.row.id==J.count and state.ticket==ticket and row.status=="Interrupted"
        and row.gross==ticket.gross and row.date==state.row.date
end
function J.read(n)
    local row = memory[n] or (not P.dev() and get(key(n)))
    if type(row) ~= "table" or row.id ~= n or type(row.status) ~= "string" then return nil end
    if n==J.count and row.status=="Completed" and require("rydeme/storage/stats").unresolved(n) then
        row=table.clone(row)
        row.status="Unconfirmed"
        row.reason="Check payment and history"
    end
    return row
end
local function clock(field)
    local ok,v=U.call(field,"->i32")
    if ok and type(v)=="number" then return v end
    return 0
end
function J.grace(stars,reviews)
    if reviews>0 and (tonumber(string.format("%.2f",stars/reviews)) or 0)>=C.minimumRating then return C.grace end
    return 0
end
function J.begin(ticket, info, meters,stars,reviews)
    J.count = J.count + 1
    local limit = math.ceil(C.base + math.max(0,meters)*C.perKm/1000) + (info.extra or 0)
    local date = string.format("%04d-%02d-%02d   %02d:%02d",clock("CLOCK::GET_CLOCK_YEAR"),
        clock("CLOCK::GET_CLOCK_MONTH")+1,clock("CLOCK::GET_CLOCK_DAY_OF_MONTH"),
        clock("CLOCK::GET_CLOCK_HOURS"),clock("CLOCK::GET_CLOCK_MINUTES"))
    local row = {id=J.count, service=ticket.name, rate=ticket.rate, km=ticket.meters/1000,
        car=info.car or "Vehicle", pickup=info.pickup, via=info.via, via3=info.via3, drop=if info.drops then info.drops[#info.drops].name else info.destination,
        stop1=if info.drops then info.drops[1].name else nil,
        stop2=if info.drops and #info.drops==3 then info.drops[2].name else nil,
        kind=info.kind or (if info.via then "Shared" else "Solo"), riders=info.pax or (if ticket.pair then 2 else 1),
        date=date, status="Interrupted", reason="No final receipt", total=0,
        gross=ticket.gross or require("rydeme/economy/pay").estimate(ticket.meters,ticket.rate*(ticket.surge or 1)),
        surge=ticket.surge or 1, bonus=info.bonus or 0, demand=info.demand or "", extra=info.extra or 0,
        tip=0, late=0, damage=0, stars=0, duration=0, wait=0, limit=limit}
    local state={policy=Pref.policy(ticket.name),graceTime=J.grace(stars or 0,reviews or 0),cancelTime=C.cancelAfter,row=row, start=U.clock, left=limit, late=0, damage=0}
    state.ticket=ticket
    row.grace=state.graceTime
    persist(row,true)
    J.notify("Booking accepted","Head to "..info.pickup)
    return state
end
function J.nextPickup(s,meters,third)
    s.thirdPickup=third
    s.usedGrace=s.usedGrace or s.row.wait>s.row.limit or (s.left or 0)<0
    s.firstWait,s.firstLimit,s.firstLate=(s.firstWait or 0)+s.row.wait,(s.firstLimit or 0)+s.row.limit,s.late
    s.row.firstWait,s.row.firstLimit=s.firstWait,s.firstLimit
    s.pickupStart=U.clock
    s.pickupPrompt,s.pickupPromptShown=nil,nil
    s.row.limit=math.ceil(C.base+math.max(0,meters)*C.perKm/1000)
    s.left,s.arrived,s.grace,s.warned,s.legLate=s.row.limit,false,false,false,0
    s.arrivedAt=nil
    if third then
        local detail="2 riders aboard, head to "..s.row.via3
        J.message("Third pickup",detail)
        J.notify("Third pickup",detail)
    else J.notify("Second pickup","1 rider aboard, head to "..s.row.via,false,nil,"second_pickup",s.row.via) end
end
function J.time(t)
    local n=math.ceil(math.abs(t))
    return string.format("%02d:%02d",math.floor(n/60),n%60)
end
function J.timer(s)
    local left=s.left
    local mode=if left>=0 then "pickup" elseif -left<=s.graceTime then "grace" else "late"
    local seconds=math.ceil(if mode=="pickup" then left elseif mode=="grace" then s.graceTime+left
        else math.max(0,s.graceTime+s.cancelTime+left))
    if s.timerSecond~=seconds or s.timerMode~=mode or s.timerFee~=s.late then
        s.timerSecond,s.timerMode,s.timerFee=seconds,mode,s.late
        local time=J.time(seconds)
        s.timerValue=if seconds<600 then string.sub(time,2) else time
        s.timerText=if mode=="pickup" then "Pickup in "..time elseif mode=="grace" then "Grace "..time
            else string.format("Late -%d%%  /  Cancel in %s",s.late,time)
    end
    return s.timerText
end
-- The live clock owns timing and fees. Give the passenger the spare HUD
-- notice slot only for this leg, without queuing a phone or history entry.
local function pickupPrompt(s,late)
    if s.pickupPromptShown then return end
    local title="Passenger"
    if s.row.kind=="Group" then title="Group"
    elseif s.row.kind=="Shared" then
        title=if s.thirdPickup then "Third passenger" elseif s.pickupStart then "Second passenger" else "First passenger"
    end
    s.pickupPrompt={title=title,detail=if late then "I’m still waiting" else "Are you nearby?",
        late=late,untilAt=U.clock+2.7}
end
function J.approach(s, arrived)
    if s.arrived then return false end
    local elapsed=U.clock-(s.pickupStart or s.start)
    local late=elapsed-s.row.limit
    s.left=-late
    if late>=s.graceTime+s.cancelTime then return true end
    local fee=0
    if late>s.graceTime then fee=C.latePercent end
    if fee~=(s.legLate or 0) then
        s.legLate=fee
        s.late=math.max(s.firstLate or 0,fee)
        if not arrived then pickupPrompt(s,true) end
    elseif not arrived and late>0 and late<=s.graceTime and not s.grace then
        s.grace=true
        J.notify("Grace period","Reach pickup to avoid a deduction",true)
    elseif not arrived and late>=-30 and late<=0 and not s.warned then
        s.warned=true
        pickupPrompt(s,false)
    end
    if arrived then
        s.arrived=true
        s.arrivedAt=U.clock
        s.row.wait=math.floor(elapsed)
        -- Shared has a separate clock and one boarding tracker per stop.
        -- A late charge is a financial warning, not a routine arrival.
        if fee>0 then
            J.notify("At pickup","Late pickup, -"..fee.."% fare",true)
        elseif s.row.kind~="Shared" then
            J.notify("At pickup",if s.row.kind=="Group" then "Wait for boarding" else "Wait for the passenger")
        end
    end
    return false
end
function J.net(s,gross,tip,stars)
    if not s then return gross,tip,stars,0,0 end
    -- Round against the quote, then apply in receipt order up to the remaining fare.
    local late=math.min(gross,math.floor(gross*s.late/100+0.5))
    local damage=math.min(gross-late,math.floor(gross*s.damage/100+0.5))
    if s.damage>=25 then tip=0 end
    stars=math.min(stars,s.starCap or 5)
    if s.comfort and (not s.row or s.row.service~="Saver") then
        if s.comfort<50 then stars=math.min(stars,3) end
        if s.comfort<25 then stars=math.min(stars,2) end
    end
    local fuel=math.min(gross-late-damage,math.floor(gross*(s.fuelFee or 0)/100+0.5))
    return math.max(0,gross-late-damage-fuel),tip,stars,late,damage,fuel
end
function J.finish(s,status,reason,result,review,rating)
    if not s or s.closed then return end
    if s.claim and (P.id~=s.claim.owner or P.epoch~=s.claim.epoch or P.revision(P.id)~=s.claim.revision
        or s.row.id~=s.claim.receipt or s.row.id~=J.count) then return false end
    s.closed=true
    local row=s.row
    if s.comfort then row.comfort=math.floor(s.comfort) end
    if s.minComfort then
        row.minimum=math.floor(s.minComfort)
        row.incidents=s.incidents or 0
    end
    row.arrival=if s.arrived then (if s.late>0 then "Late" elseif row.wait>row.limit or (s.left or 0)<0 then "Grace" else "On time") else "Not reached"
    if s.baseline then
        row.loss=if s.worstLoss then math.floor(s.worstLoss*10)/10 else nil
        row.impacts=if s.worstLoss then s.impacts or 0 else nil
        row.corners=if s.policy.turns then s.corners or 0 else nil
        row.fast=if s.policy.speed then s.speedSeconds or 0 else nil
        row.cap=s.ceiling
    end
    if s.journey then
        row.journey=s.journey.status
        row.traffic=math.floor(s.journey.traffic)
        row.target=s.journey.base
        row.reward=0
    end
    row.status=status
    row.reason=reason
    row.duration=math.floor(U.clock-s.start)
    if not s.arrived then row.wait=math.floor(U.clock-(s.pickupStart or s.start)) end
    if s.firstWait then
        row.wait+=s.firstWait
        row.limit+=s.firstLimit
        if row.arrival=="On time" and (s.usedGrace or s.firstWait>s.firstLimit) then row.arrival="Grace" end
    end
    row.stars=review or 0
    if result then
        row.reward=result.reward or 0
        row.incentive=result.incentive or 0
        if row.stop1 then row.completedStops=if row.stop2 then 3 else 2 end
        if (result.distanceBonus or 0)>0 then row.distanceBonus=result.distanceBonus end
        row.total=result.fare+result.tip+row.reward+row.incentive+(row.distanceBonus or 0)
        row.tip=result.tip
        row.late=result.late
        row.fuel=result.fuel or 0
        row.damage=result.damage
        row.stars=result.stars
        -- J.begin locked the quote. Retain assessed rates separately from applied dollars.
        row.latePercent,row.damagePercent,row.fuelPercent=s.late,s.damage,s.fuelFee or 0
    end
    local stored=persist(row,false)
    if result and s.claim then
        local receipt=if stored then get(key(row.id)) else nil
        if not (type(receipt)=="table" and receipt.id==s.claim.receipt and receipt.status=="Completed"
            and receipt.total==s.claim.due and J.indexed() and require("rydeme/storage/stats").complete(s.claim)) then
            -- A confirmed money movement is not permission to reconstruct
            -- an incomplete archive. Keep the claim and surface the error.
            row.status="Unconfirmed"
            row.reason="Check payment and history"
            memory[row.id]=row
            J.notify(row.status,row.reason,true)
            return false
        end
    end
    local detail=reason
    if result then
        local fees=row.late+row.damage+row.fuel
        detail=if row.incentive>0 then "Includes $"..row.incentive.." incentive"
            elseif row.reward>0 then "Includes $"..row.reward.." bonus"
            elseif fees>0 then "After $"..fees.." in deductions" else "Payment confirmed"
    end
    if result and result.simulated then detail="Test fare $"..row.total.." / No payout" end
    if result then
        local key,amount="payment",nil
        local fees=row.late+row.damage+row.fuel
        if result.simulated then key,amount="test_fare",row.total
        elseif row.incentive>0 then key,amount="payment_incentive",row.incentive
        elseif row.reward>0 then key,amount="payment_bonus",row.reward
        elseif fees>0 then key,amount="payment_deductions",fees end
        J.notify("Ride complete",detail,false,if result.simulated then nil else "+$"..row.total,
            key,if amount then "$"..amount else nil)
    else
        J.notify(status,detail,true)
    end
    if row.stars>0 then
        J.notify("Driver rating",if result then "Passenger review" else "Cancellation rating",false,row.stars.." / 5")
    end
    return true
end
function J.advice(r)
    if r.status=="Damage cancellation" or (r.loss or 0)>=1 then return "Leave more space to avoid collisions" end
    if r.reason=="Pickup deadline exceeded" or (r.late or 0)>0 then return "Head directly to pickup to avoid late fees" end
    if (r.fast or 0)>0 then return "Ease off earlier on long straights" end
    if r.journey and r.reward==0 and r.status=="Completed" and r.journey~="On time" then return "Stay on route and keep a steady pace" end
    if (r.corners or 0)>0 then return "Slow down before turning" end
    if (r.impacts or 0)>0 then return "Give traffic a wider gap" end
    if r.status=="Driver cancelled" then return "Decline before accepting to protect rating" end
    if r.status~="Completed" or not r.arrival then return r.reason or r.status end
    return "Keep a steady pace and protect your tip"
end

-- Fetch at most ten flat receipts once when the driver opens Insights.
function J.insights()
    local v={n=0,done=0,stars=0,reviews=0,paid=0,fees=0,bonus=0,onTime=0,pickups=0,clean=0,samples=0}
    local issues,earnings={},{}
    local worst,best=0,-1
    for i=J.count,math.max(1,J.count-9),-1 do
        local r=J.read(i)
        if not r then continue end
        v.n+=1
        if (r.stars or 0)>0 then v.stars+=r.stars v.reviews+=1 end
        if r.arrival and r.arrival~="Not reached" or r.reason=="Pickup deadline exceeded" then
            v.pickups+=1
            if r.arrival=="On time" then v.onTime+=1 end
        end
        if r.loss and r.impacts then
            v.samples+=1
            if r.loss<0.25 and r.impacts==0 then v.clean+=1 end
        end
        if r.status=="Completed" and r.total then
            v.done+=1
            v.fees+=(r.damage or 0)+(r.late or 0)+(r.fuel or 0)
            v.bonus+=r.bonus or 0
            v.paid+=r.total
            local name=rideName(r.service)
            earnings[name]=(earnings[name] or 0)+r.total
            if earnings[name]>best then best=earnings[name] v.top=name end
        end
        if (r.impacts or 0)+(r.fast or 0)+(r.corners or 0)+(r.late or 0)>0 or r.reason=="Pickup deadline exceeded" or r.status=="Damage cancellation" then
            local hint=J.advice(r)
            issues[hint]=(issues[hint] or 0)+1
            if issues[hint]>worst then worst=issues[hint] v.tip=hint end
        end
    end
    return v
end
return J
