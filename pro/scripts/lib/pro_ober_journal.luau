--!nonstrict
-- Activity archive. Each row is a separate flat storage value, independent of
-- the limited story blob. Receipt IDs are never payable trip tickets.
local U = require("pro_ober_util")
local C = require("pro_ober_config").pickup
local Pref=require("pro_ober_preferences")
local J = { queue = {}, count = 0 }
local memory = {}
local head = "pro_history_count"
local writable = true
local function get(k)
    local ok,v = pcall(function() return vise.storage.get(k) end)
    if not ok then writable = false end
    return ok and v or nil
end
local meta = get(head)
if type(meta) == "table" and type(meta.n) == "number" and meta.n >= 0 and meta.n % 1 == 0 then
    J.count = meta.n
elseif meta ~= nil then
    writable = false
end
function J.notify(title, detail, warning)
    local q = J.queue
    -- Discard obsolete notices if a trip ends or a new urgent event supersedes them.
    if title=="At pickup" or title=="Passenger onboard" or title=="Completed" or title=="Driver cancelled"
        or title=="Damage cancellation" or title=="Passenger cancelled" or title=="Interrupted"
        or title=="Grace period" or title=="Late pickup" or title=="Job accepted" or title=="Unconfirmed" then
        for i=#q,1,-1 do
            local name=q[i].title
            if name~="History storage unavailable" and name~="Driver rating" then table.remove(q,i) end
        end
    end
    local last = q[#q]
    if last and last.title == title and last.detail == detail then return end
    if #q >= 6 then table.remove(q,1) end
    q[#q+1] = {title=title,detail=detail or "",warning=warning,untilAt=0}
    U.log("notice " .. title .. " / " .. (detail or ""))
end
function J.current()
    local q = J.queue
    if q[1] and q[1].untilAt > 0 and U.clock >= q[1].untilAt then table.remove(q,1) end
    if q[1] and q[1].untilAt == 0 then q[1].untilAt = U.clock + 3.5 end
    return q[1]
end
local function key(n) return "pro_trip_" .. tostring(n) end
local function store(k, v)
    if not writable then return false end
    local ok, done = pcall(function() return vise.storage.set(k, v) end)
    return ok and done == true
end
local function persist(row, first)
    local n = row.id
    local k = key(n)
    if first and writable and get(k) ~= nil then writable = false end
    if not store(k,row) or (first and not store(head,{n=n})) then
        writable = false
        memory[n] = row
        J.notify("History storage unavailable","New receipts are session only",true)
    end
end
function J.read(n)
    local row = memory[n] or get(key(n))
    if type(row) ~= "table" or row.id ~= n or type(row.status) ~= "string" then return nil end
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
    local limit = math.ceil(C.base + math.max(0,meters)*C.perKm/1000)
    local date = string.format("%04d-%02d-%02d   %02d:%02d",clock("CLOCK::GET_CLOCK_YEAR"),
        clock("CLOCK::GET_CLOCK_MONTH")+1,clock("CLOCK::GET_CLOCK_DAY_OF_MONTH"),
        clock("CLOCK::GET_CLOCK_HOURS"),clock("CLOCK::GET_CLOCK_MINUTES"))
    local row = {id=J.count, service=ticket.name, rate=ticket.rate, km=ticket.meters/1000,
        car=info.car or "Vehicle", pickup=info.pickup, drop=info.destination,
        date=date, status="Interrupted", reason="No final receipt", total=0,
        gross=math.floor((12+15*ticket.meters/1000)*ticket.rate+0.5),
        tip=0, late=0, damage=0, stars=0, duration=0, wait=0, limit=limit}
    local state={policy=Pref.policy(ticket.name),graceTime=J.grace(stars or 0,reviews or 0),cancelTime=C.cancelAfter,row=row, start=U.clock, left=limit, late=0, damage=0}
    row.grace=state.graceTime
    persist(row,true)
    J.notify("Job accepted",info.pickup)
    return state
end
function J.time(t)
    local n=math.ceil(math.abs(t))
    return string.format("%02d:%02d",math.floor(n/60),n%60)
end
function J.timer(s)
    local left=s.left
    if left >= 0 then return "Pickup in "..J.time(left) end
    if -left<=s.graceTime then return "Grace "..J.time(s.graceTime+left) end
    return string.format("Late -%d%%  /  Cancel in %s",s.late,J.time(math.max(0,s.graceTime+s.cancelTime+left)))
end
function J.approach(s, arrived)
    if s.arrived then return false end
    local elapsed=U.clock-s.start
    local late=elapsed-s.row.limit
    s.left=-late
    if late>=s.graceTime+s.cancelTime then return true end
    local fee=0
    if late>s.graceTime then fee=C.latePercent end
    if fee~=s.late then
        s.late=fee
        J.notify("Late pickup",string.format("-%d%% fare / %ds to cancel",fee,math.ceil(s.graceTime+s.cancelTime-late)),true)
    elseif not arrived and late>0 and late<=s.graceTime and not s.grace then
        s.grace=true
        J.notify("Grace period","Reach pickup to avoid a deduction",true)
    elseif not arrived and late>=-30 and late<=0 and not s.warned then
        s.warned=true
        J.notify("Pickup due soon",J.time(-late).." left",true)
    end
    if arrived then
        s.arrived=true
        s.row.wait=math.floor(elapsed)
        J.notify("At pickup",s.late>0 and ("Late / -"..s.late.."% fare") or "Wait for the passenger",s.late>0)
    end
    return false
end
function J.net(s,gross,tip,stars)
    if not s then return gross,tip,stars,0,0 end
    local late=math.floor(gross*s.late/100+0.5)
    local damage=math.floor(gross*s.damage/100+0.5)
    if s.damage>=25 then tip=0 end
    if s.comfort and (not s.row or s.row.service~="Saver") then
        if s.comfort<50 then stars=math.min(stars,3) end
        if s.comfort<25 then stars=math.min(stars,2) end
    end
    return math.max(0,gross-late-damage),tip,stars,late,damage
end
function J.finish(s,status,reason,result,review,rating)
    if not s or s.closed then return end
    s.closed=true
    local row=s.row
    if s.comfort then row.comfort=math.floor(s.comfort) end
    if s.minComfort then
        row.minimum=math.floor(s.minComfort)
        row.incidents=s.incidents or 0
    end
    row.status=status
    row.reason=reason
    row.duration=math.floor(U.clock-s.start)
    if not s.arrived then row.wait=row.duration end
    row.stars=review or 0
    if result then
        row.total=result.fare+result.tip
        row.tip=result.tip
        row.late=result.late
        row.damage=result.damage
        row.stars=result.stars
        row.gross=result.fare+row.late+row.damage
    end
    persist(row,false)
    J.notify(status,result and string.format("$%d paid  /  $%d deductions",row.total,row.late+row.damage) or reason,not result)
    if row.stars>0 then J.notify("Driver rating",string.format("%d stars  /  %s",row.stars,rating)) end
end
return J
