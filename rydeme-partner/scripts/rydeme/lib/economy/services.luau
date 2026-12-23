--!nonstrict
-- Shares the ride marker. Only one service stop can precede a pickup.
local U=require("rydeme/core/util")
local Config=require("rydeme/core/config")
local C=Config.stops
local Marks=require("rydeme/locations/marks")
local places=require("rydeme/locations/facilities")
local Condition=require("rydeme/driving/condition")
local J=require("rydeme/notifications/journal")
local M={mode=1,modes={"Smart","Pause bookings","Allow all"}}
local checkAt=0

function M.nearest(here)
    local result={}
    if here then
        for _,p in ipairs(places) do
            local d=U.distance(here,p)
            if not result[p.kind] or result[p.kind].meters>d then
                result[p.kind]={point=p,meters=d}
            end
        end
    end
    return result
end

function M.start(cab,p)
    if not cab or not p then return false end
    M.active={cab=cab,point=p}
    if p.kind=="Repair" then
        M.active.low=Condition.percent(cab)
        U.log("repair route / initial "..tostring(M.active.low))
    end
    checkAt=U.clock+1
    Marks.target(Marks.STYLE_PLACE,p,nil,nil)
    J.notify("Going to "..string.lower(p.kind),p.name)
    U.log(string.format("service %s at %.1f %.1f mode=%s",p.kind,p.x,p.y,M.modes[M.mode]))
    return true
end
function M.stop(forget)
    if M.active and not forget then Marks.clear() end
    M.active=nil
end
function M.paused() return M.active~=nil and M.mode==2 end

function M.allowance(here,pickup)
    local a=M.active
    if not a then return 0 end
    if M.paused() or not here then return nil end
    local p=a.point
    local extra=math.max(0,U.distance(here,p)+U.distance(p,pickup)-U.distance(here,pickup))
    local seconds=C[p.kind]+math.ceil(extra*C.perKm/1000)
    if M.mode==1 and seconds>C.maximum then return nil end
    return math.min(seconds,C.maximum)
end

function M.tick(cab,here)
    local a=M.active
    if not a or U.clock<checkAt then return false end
    checkAt=U.clock+0.5
    if cab and cab~=a.cab then
        M.stop()
        J.notify("Route ended","Vehicle changed",true)
        return true
    end
    if not cab then return false end
    here=here or U.position(cab)
    local near=here and U.distance(here,a.point)<=C.radius
    if a.point.kind=="Repair" then
        local health=Condition.percent(cab)
        if health then a.low=math.min(health,a.low or 100) end
        if not near then a.waiting=false return false end
        -- Check the same vehicle on both sides of service, including a repair
        -- completed during the garage transition before a stopped sample.
        if health and (health==100 or health>=a.low+1) then
            M.stop()
            U.log(string.format("repair verified %d -> %d",a.low,health))
            J.notify(if a.low==100 then "Vehicle healthy" else "Repair detected",a.point.name)
            return true
        end
        if not a.waiting and U.speed(cab)<4 then
            a.waiting=true
            J.notify("Awaiting repair",(if health then "Repair here or skip in " else "No reading / Skip in ")..Config.title)
        end
        return false
    end
    if near and U.speed(cab)<4 then
        M.stop()
        J.notify("Service stop reached",a.point.name)
        return true
    end
    return false
end
return M
