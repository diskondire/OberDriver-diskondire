-- Same road proxy for both arms. No claim about actual GTA pathing.
local Pick=require("rydeme/locations/pick")
local C=if experiment then require("rydeme/dispatch/context") else nil
local roads,issued,peakLive={},0,0
local fault=nil
local function road(name,sig,a,b,c,d,e,f,...)
    if name=="PATH::_SIMULATED_ROUTE_CREATE" then
        issued+=1
        if fault=="missing" then return -1 end
        roads[issued]={x=a,y=b,z=c,u=d,v=e,w=f}
        local n=0
        for _ in roads do n+=1 end
        peakLive=math.max(n,peakLive)
        return issued
    elseif name=="PATH::_SIMULATED_ROUTE_DELETE" then
        assert(roads[a],"duplicate delete")
        roads[a]=nil
    elseif name=="PATH::SIMULATED_ROUTE_IS_LOADED" then return fault~="timeout"
    elseif name=="PATH::SIMULATED_ROUTE_GET_ETA" then
        local r=roads[a]
        return if fault=="long" then 9500 elseif fault=="empty" then 0
            else math.sqrt((r.x-r.u)^2+(r.y-r.v)^2)*1.2
    elseif name=="PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION" then
        if fault=="empty" then return end
        local r=roads[a]
        buffer.writef32(c,0,r.x+(r.u-r.x)*b+(if fault=="gap" then 170 else 0))
        buffer.writef32(c,4,r.y+(r.v-r.y)*b)
        buffer.writef32(c,8,r.z+(r.w-r.z)*b)
    else return native(name,sig,a,b,c,d,e,f,...) end
end
vise.native.call=road
Pick.init(U.call,noop)
local dense={x=-886,y=356.5,z=2.1}
local sparse={x=-5966.8,y=-2450.3,z=1.7}
local function run(p)
    for i=1,1250 do
        if p.done then break end
        C.tick(p,1/60)
    end
    check(p.done and not next(roads) and p.probes<=36 and p.tried<=1920,"bounded search")
    return p
end
