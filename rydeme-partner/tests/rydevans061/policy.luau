-- Offline proposal only. No native, persistence, wallet or Taxi dependency.
local M={}
local terminals={5585,5609,5617}
local hotels={2809,6185,8649,10177,10881,10889,10897}
local function contains(list,id)
    return table.find(list,id)~=nil
end
function M.catalog(index)
    local role={}
    for _,s in terminals do
        if index.data[s+7]==1 and contains(index.airport_transfer,s) then role[s]=1 end
    end
    for _,s in hotels do
        if index.data[s+7]==2 and contains(index.hospitality,s) and index.stays[s]=="Hotel" then role[s]=2 end
    end
    for _,s in index.residential do role[s]=nil end
    return table.freeze(role)
end
function M.candidate(roles,a,b)
    return (roles[a]==1 and roles[b]==2) or (roles[a]==2 and roles[b]==1)
end
local function valid(n)
    return type(n)=="number" and n>=0 and n<math.huge and n%1==0
end
local function rounded(x) return math.floor(x+.5) end
function M.quote(service,n,metres,pickup,demand)
    if service~="RydeVan" or not valid(n) or (n~=4 and n~=5) then return nil end
    if not valid(metres) or metres<500 or metres>7000 or not valid(pickup) or pickup>metres
        or type(demand)~="number" or not (demand>=1 and demand<=2) then return nil end
    local rate=1.70
    local extra=math.min(16,6+4*(n-3))
    return math.max(40,rounded((24+14*metres/1000)*(rate*demand)))+
        rounded(math.clamp((pickup-500)*.006,0,18))+extra
end

-- A test must explicitly supply clearance for this precise direction and configuration.
function M.offer(roles,request,clearance)
    local a,b=request.from,request.to
    if not M.candidate(roles,a,b) then return nil,"endpoint" end
    local n=request.count
    local price=M.quote(request.service,n,request.metres,request.pickup,request.demand)
    if not price then return nil,"terms" end
    if not clearance or clearance.from~=a or clearance.to~=b or clearance.service~=request.service
        or not request.variant or clearance.variant~=request.variant or clearance.surveyed~=true
        or clearance.complete~=true or not request.cab or not request.driver then return nil,"unverified" end
    if type(clearance.order)~="table" or type(request.riders)~="table" then return nil,"missing" end
    for _,list in {clearance.order,request.riders} do
        for i in list do if not valid(i) or i<1 or i>n then return nil,"size" end end
    end
    local seats,people={},{}
    for i=1,n do
        local s=clearance.order[i]
        local id=request.riders[i]
        if not valid(s) or s>=16 or seats[s] or not id or id==request.driver or people[id] then return nil,"manifest" end
        people[id]=true
        seats[s]=id
    end
    if #clearance.order~=n or #request.riders~=n then return nil,"size" end
    return table.freeze({from=a,to=b,price=price,cab=request.cab,driver=request.driver,
        variant=request.variant,service=request.service,seats=table.freeze(seats),count=n})
end

-- Each event supplies a fresh snapshot. Invalid transitions fail closed.
function M.trip(ticket)
    local state="offer"
    local receipt=false
    return function(event,snapshot)
        if state=="failed" or state=="complete" then return state,0 end
        local q=snapshot
        local function fail() state="failed" return state,0 end
        if event=="cancel" or not q or q.cab~=ticket.cab or q.driver~=ticket.driver
            or q.variant~=ticket.variant or q.eligible~=true then return fail() end
        local empty=q.empty==true and q.occupants==0 and type(q.seats)=="table" and not next(q.seats)
        if event=="accept" and state=="offer" and empty then
            state="pickup"
        elseif event=="depart" and state=="pickup" and q.stop==ticket.from and q.stationary==true then
            state="travel"
        elseif event=="sample" and state=="travel" then
            -- Validate the entire manifest below.
        elseif event=="arrive" and state=="travel" and q.stop==ticket.to and q.stationary==true
            and q.travelVerified==true then
            state="exit"
        elseif event=="clear" and state=="exit" and empty and q.released==true
            and q.stop==ticket.to and q.stationary==true then
            state="complete"
        else return fail() end
        if state=="travel" or state=="exit" then
            if q.empty~=false or type(q.seats)~="table" or q.occupants~=ticket.count then return fail() end
            for s in q.seats do if not ticket.seats[s] then return fail() end end
            for s,id in ticket.seats do if q.seats[s]~=id then return fail() end end
        end
        if state=="exit" and not receipt then
            receipt=true
            return state,ticket.price
        end
        return state,0
    end
end
return M
