--!nonstrict
local Profiles=require("rydeme/career/profiles")
-- Sampling is shared by the phone and dispatch. An offer holds its own price.
local U=require("rydeme/core/util")
local C=require("rydeme/core/config").demand
local M={}
local cached,expires=nil,0

function M.quote(h,m,rain)
    local valid=type(h)=="number" and h>=0 and h<24 and h%1==0
        and type(m)=="number" and m>=0 and m<60 and m%1==0
    local phase,bonus,weather="Clock unavailable",0,"Dry"
    if valid then
        local i=1
        for k,v in ipairs(C.periods) do if h>=v[1] then i=k end end
        local period=C.periods[i]
        local previous=C.periods[i==1 and #C.periods or i-1]
        local elapsed=(h-period[1])*60+m
        local t=C.rampMinutes>0 and math.min(1,elapsed/C.rampMinutes) or 1
        phase=period[3]
        bonus=previous[2]+(period[2]-previous[2])*t
    end
    local wet=0
    if type(rain)=="number" and rain>=0 and rain<=1 then
        for _,v in ipairs(C.rain) do
            if rain>=v[1] then wet,weather=v[2],v[3] end
        end
    else
        weather="Rain unknown"
    end
    local rate=math.clamp(math.floor((1+bonus+wet)*100+0.5)/100,1,C.cap)
    local band=C.waits[1]
    for _,b in ipairs(C.waits) do if rate>=b[1] then band=b end end
    if valid and h>=3 and h<6 and rate==1 then band=C.quiet end
    return table.freeze({hour=if valid then h else nil,rate=rate,wet=wet,peak=valid and ((h>=6 and h<10) or (h>=17 and h<21)),reason=phase.." / "..weather,level=band[4],low=band[2],high=band[3]})
end

function M.reset() cached=nil end
local function read(name,sig)
    local ok,v=U.call(name,sig)
    return ok and v or nil
end
function M.current()
    if cached and U.clock<expires then return cached end
    local q=M.quote(read("CLOCK::GET_CLOCK_HOURS","->i32"),read("CLOCK::GET_CLOCK_MINUTES","->i32"),
        read("MISC::GET_RAIN_LEVEL","->f32"))
    local mode=Profiles.value(6)
    if mode=="Normal" then q=M.quote(11,30,0)
    elseif mode=="Peak" then q=M.quote(18,30,0)
    elseif mode=="Surge" then q=M.quote(18,30,0.99) end
    if not cached or cached.rate~=q.rate or cached.reason~=q.reason then
        U.log(string.format("demand %s %.2fx %s / %d-%ds",q.level,q.rate,q.reason,q.low,q.high))
    end
    cached,expires=q,U.clock+C.refresh
    return q
end
function M.delay()
    local q=M.current()
    return math.max(1,math.floor(math.random(q.low,q.high)*C.waitScale+0.5))
end
return M
