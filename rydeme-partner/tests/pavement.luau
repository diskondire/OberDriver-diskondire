-- Session 30, Ambrosia. Use the original pavement candidate selection,
-- route requests, cooldown and settling for both passengers. Ground,
-- roadside geometry and NPCs are synthetic, including all new Y points.
local Pick=require("rydeme/locations/pick")
local Spot=require("rydeme/locations/spot")
local Spawn=require("rydeme/passengers/spawn")
local Peds=require("rydeme/passengers/peds")
local Clear=require("rydeme/passengers/clear")
local Doors=require("rydeme/locations/doors")
Pick.init(U.call,U.log)
local lead={x=-3141.1,y=4030,z=24.7}
local function run(mode,hz)
    local stop={name="Ambrosia",x=-3138.6,y=4030,z=24.7}
    if mode=="stored wait" then stop.wait=lead end
    local j={pickup=stop,ticket={id=3},timer=0,fare="A"}
    local p={stage=1,phase="pickup",timer=0,requests=0,waited=0}
    local chosen,queued,query,points,err,previous,held
    local asked,freed,checked,searches,sideQueries=0,0,0,0,0
    local function demand(ok,label) if not ok and not err then err=label end end
    local function close(x,y) return math.abs(x-y)<.01 end
    loaded.vise_helpers.entity_coords=function() return true,lead.x,lead.y,lead.z end
    Peds.scan=function() return {size=0} end
    Doors.objects=function() return {} end
    Clear.look=function(owner,_,path)
        if owner=="pickup companion" then
            checked+=1
            demand(path[#path].x<stop.x,"endpoint near waiting area")
            if mode=="prop retry" and checked==1 then held=true return true end
        end
        return false
    end
    Clear.release=function(owner)
        if owner=="pickup companion" then held=false end
    end
    local bothBad=mode=="path" or mode=="bend" or mode=="unusable path"
    vise.native.call=function(n,s,a,b,c,d,e,f,g,k)
        if n=="PATH::GET_SAFE_COORD_FOR_PED" then
            searches+=1
            demand(s=="v3,b,buf,i32->b" and d and f==13,"pavement flags")
            local y=lead.y
            if not close(a,stop.x) then
                sideQueries+=1
                demand(close(a,lead.x) and close(math.abs(b-lead.y),1.5),"target follows Y axis")
                if mode=="no safe coord" then return false end
                if mode~="snap to lead" then y=b end
                if mode=="snapped route" then y+=.3 end
            end
            buffer.writef32(e,0,lead.x)
            buffer.writef32(e,4,y)
            buffer.writef32(e,8,lead.z)
            return true
        elseif n=="PATH::IS_POINT_ON_ROAD" then
            if mode=="unusable path" and a>lead.x+.6 then return true end
            return (bothBad or mode=="reverse") and close(a,lead.x) and b>lead.y+.3
        elseif n=="INTERIOR::GET_INTERIOR_AT_COORDS" then
            return if bothBad and b<lead.y-.3 then 145153 else 0
        elseif n=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
            buffer.writef32(d,0,lead.z)
            return true
        elseif n=="PATH::NAVMESH_REQUEST_PATH" then
            demand(not previous or U.clock-previous>=1.1,"cooldown in effect")
            demand(query==nil and close(b,stop.x) and close(c,stop.y) and k==1,"one query from actual kerb")
            previous=U.clock
            query=asked
            asked+=1
            points={stop}
            if query==0 and mode=="bend" then
                table.insert(points,{x=lead.x+1.8,y=lead.y+.8,z=lead.z})
            end
            local y=if query>0 and mode=="snapped route" then f+.2 else f
            table.insert(points,{x=e,y=y,z=g})
            return query
        elseif n=="PATH::_NAVMESH_REQUESTED_PATH_QUERY_STATUS" then
            demand(query==a,"request identity")
            return 1
        elseif n=="PATH::_NAVMESH_REQUESTED_PATH_WAYPOINTS_FOUND" then return true
        elseif n=="PATH::_NAVMESH_REQUESTED_PATH_NUM_WAYPOINTS" then return #points
        elseif n=="PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX" then
            local pt=points[b+1]
            return pt.x,pt.y,pt.z
        elseif n=="PATH::_NAVMESH_CLEAR_REQUESTED_PATH" then
            demand(query==a,"single clear")
            query=nil
            freed+=1
            return
        end
        return native(n,s,a,b,c,d)
    end
    U.clock+=15
    for _=1,hz do
        U.clock+=1/hz
        if Spot.settle(j,50)=="done" then break end
    end
    check(j.spotReached and U.distance(j.spot,lead)<.01 and j.spotWalk,"real lead path")
    local t=U.clock
    p.createAt=t+1.5
    p.nextAt=t+.05
    local function make(job)
        chosen=job.spot
        queued=U.clock-t
        job.phase="find"
        return true
    end
    for frame=1,5*hz do
        U.clock=t+frame/hz
        p.waited=frame/hz
        Spawn.tick(j,p,1/hz,make,function(job) job.fare="B" end,stop,true)
        if p.fare or p.failed then break end
    end
    local tag=mode.." / "..hz
    check(not err,tag.." "..tostring(err))
    check(query==nil and asked==freed and not held and not p.plan,"all paths released "..tag)
    check(searches==(if mode=="stored wait" then 0 else 1)+sideQueries and sideQueries<=2,"bounded " .. tag)
    if mode=="unusable path" then
        check(p.failed and p.waited==5 and not chosen and p.requests==0,"blocked all the way to timeout")
        return
    end
    check(chosen and p.fare=="B" and p.requests==1 and queued>=1.5 and queued<=4.75,"creation timing "..tag)
    check(U.distance(chosen,j.spot)>=1.25 and U.distance(chosen,j.spot)<=3,"separation "..tag)
    if mode=="path" then
        check(p.stage==3 and close(chosen.x,lead.x+1.5) and close(chosen.y,lead.y),"lead walk reuse")
    elseif mode=="bend" then
        check(p.stage==3 and chosen.y>lead.y+.5 and chosen.x>lead.x+1,"follows the bend")
    else
        local delta=if mode=="reverse" then -1.5 elseif mode=="snapped route" then 2 else 1.5
        check(close(chosen.x,lead.x) and close(chosen.y,lead.y+delta),"walk endpoint, never fixed X "..tag)
    end
    local two=bothBad or mode=="reverse" or mode=="prop retry"
    check(asked==(if two then 3 else 2) and checked==(if two and mode~="prop retry" then 2 else 1),"walk counts "..tag)
end
for _,hz in {10,20,30,60,120,144} do
    for _,mode in {"positive","reverse","snap to lead","no safe coord","snapped route","stored wait","prop retry","path","bend","unusable path"} do
        run(mode,hz)
    end
end
print("Ambrosia placement",60,"cases",checks,"checks")
