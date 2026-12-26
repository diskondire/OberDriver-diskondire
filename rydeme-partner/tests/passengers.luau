-- Two distinct simulated riders. The live request, planner orchestration, GFX, pickup, boarding,
-- condition, abandonment and payment code run unchanged against this world.

local second=place(600,"Library")
local Group=require("rydeme/dispatch/group")
local Journal=require("rydeme/notifications/journal")
local roster,seatOf,occupants,releases,exits={},{},{},{},{}
local target,denySpawn,waitAtExit=nil,false,false
local function vacate(p)
    if seatOf[p] then occupants[seatOf[p]]=nil end
    seatOf[p]=nil
end
loaded["rydeme/locations/marks"].target=function(_,where) target=where end
-- Keep the lead at the synthetic pickup by default. Run the original
-- settling code for the companion against deterministic pedestrian paths.
local settling=loaders["rydeme/locations/spot"]()
loaded["rydeme/locations/spot"].settle=function(j,d,companion)
    if companion then return settling.settle(j,d,true) end
    j.spot=j.pickup j.door_done=true return "done"
end
loaded["rydeme/passengers/clear"].look=function() return false end
loaded["rydeme/passengers/clear"].release=noop
Pick.fare_spot=function(q) return Pick.pavement(q) end
local routeFrom,routeTo
loaded["rydeme/locations/nav"].ask=function(a,b)
    routeFrom,routeTo=a,b
    return 0
end
loaded["rydeme/locations/nav"].read=function()
    return "found",{points={routeFrom,routeTo},length=U.distance(routeFrom,routeTo)}
end
loaded["rydeme/passengers/fare"].release=function(p) require("rydeme/passengers/cleanup").handoff(p,false) releases[p]=(releases[p] or 0)+1 vacate(p) end
loaded["rydeme/passengers/exit"].start=function(p)
    exits[p]=(exits[p] or 0)+1
    if not (p=="A" and waitAtExit) then vacate(p) end
end
loaded["rydeme/passengers/peds"].of_model=function() return roster end
loaded["rydeme/passengers/peds"].scan=function() return {size=0} end
loaded["rydeme/passengers/clear"].stands_on=function() return nil end
loaded["rydeme/passengers/boarding"].side_of=function(_,p) return if p=="A" then "right" else "left",true end
loaded.vise_helpers.entity_coords=function(p)
    return true,if seatOf[p] then x elseif p=="A" then 100 elseif p=="B" then 600 else x,0,0
end
local direct=false
Pick.pickup_choice=function(from)
    if from.x==100 then return {done=false,result=if direct then nil else second,length=500,delay=3} end
    return {done=true,result=pickup,length=100}
end
Pick.choose_tick=function(c)
    if c.done then return end
    c.delay-=1
    if c.delay<=0 then c.done=true end
end
Pick.destination_choice=function(from)
    return {done=true,result=dest,length=2100-from.x,starts={from}}
end
vise.native.call=function(name,sig,a,b,c,d,...)
    if name=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then buffer.writef32(d,0,0) return true end
    if name=="VEHICLE::IS_VEHICLE_SEAT_FREE" then return not occupants[b] end
    if name=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" then return if b==-1 then "player" else occupants[b] or string.rep("\0",16) end
    if name=="PED::IS_PED_IN_ANY_VEHICLE" then return seatOf[a]~=nil end
    if name=="PED::GET_VEHICLE_PED_IS_USING" then return if seatOf[a] then "cab" else string.rep("\0",16) end
    if name=="VISE::_CREATE_PED" then
        if denySpawn then return 0 end
        table.insert(roster,if #roster==0 then "A" elseif #roster==1 then "B" else "C")
        return 1
    end
    if name=="PED::IS_PED_SITTING_IN_VEHICLE" or name=="PED::IS_PED_IN_VEHICLE" then
        return a=="player" or seatOf[a]~=nil
    end
    if name=="TASK::TASK_ENTER_VEHICLE" then
        check(not occupants[d] and not seatOf[a],"seat collision")
        occupants[d],seatOf[a]=a,d
    end
    return native(name,sig,a,b,c,d,...)
end
local function runUntil(f,why,n)
    for i=1,n or 500 do frame() if f() then return end end
    print(table.concat(logs," | ",math.max(1,#logs-6)))
    error(why.." / "..Ride.doing())
end
local function ready()
    x=0 denySpawn=false
    table.clear(roster) table.clear(occupants) table.clear(seatOf) table.clear(releases) table.clear(exits)
    if not Ride.on_shift() then open() selectRow() close() end
    runUntil(function() return Offer.peek() and Offer.peek().started end,"group request")
end
local function take()
    frame() buttons[1]=true frame() buttons[1]=false
end
