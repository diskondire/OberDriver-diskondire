-- Real path query cooldown, itemset reader and prop geometry. Only the
-- world/VISE replies and spawn callbacks are simulated in this suite.
loaded["rydeme/locations/pick"]={fare_spot=noop}
loaded["rydeme/passengers/peds"]={scan=function() return {size=0} end}
local Spawn=require("rydeme/passengers/spawn")
local Doors=require("rydeme/locations/doors")
local Nav=require("rydeme/locations/nav")
local functions={
    ["TASK::FIND_SCENARIO_OF_TYPE_HASH"]="v3,u32,f32,b,b->h",
    ["TASK::DOES_SCENARIO_POINT_EXIST"]="h->b",
    ["TASK::_IS_SCENARIO_OCCUPIED"]="h,b->b",
    ["TASK::_SCENARIO_POINT_GET_COORDS"]="h,b->v3",
    ["ENTITY::IS_ENTITY_AN_OBJECT"]="h->b",
    ["ENTITY::IS_ENTITY_ATTACHED"]="h->b",
    ["ENTITY::GET_ENTITY_SPEED"]="h->f32",
    ["ENTITY::GET_ENTITY_MODEL"]="h->u64",
    ["OBJECT::_IS_PROP_A_DOOR"]="h->b",
    ["ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS"]="h,v3->v3",
    ["PATH::NAVMESH_REQUEST_PATH"]="h,v3,v3,i32->i32",
    ["PATH::_NAVMESH_CLEAR_REQUESTED_PATH"]="i32->",
    ["PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX"]="i32,i32->v3",
}
local rounds=0
local function exercise(name,hz,expected)
    U.clock+=10
    table.clear(logs)
    local j={ticket={id=12},fare="lead",pickup={x=0,y=-3,z=0},spot={x=0,y=0,z=0},spotReached=true}
    local p={stage=1,phase="pickup",nextAt=U.clock+0.05,createAt=U.clock+1.5,requests=0,waited=0}
    local goal,active,queryTime,err,chosen,chosenAt
    local clears,asks,activity,objects,indices,inspected,pointReads,makes,propReads=0,0,0,0,0,0,0,0,0
    local activityThisTick,objectsThisTick,peak=0,0,0
    local since=U.clock
    local lead=0
    local function demand(ok,what)
        if not ok and not err then err=what end
    end
    local function position(ent,a,b,c)
        if ent=="lead" then return true,lead,0,0 end
        return true,0,5,0
    end
    loaded.vise_helpers.entity_coords=position
    local anchorMode=string.sub(name,1,6)=="object" or name=="after occupied" or name=="four queries"
    vise.native.handle_valid=function(h) return h=="standing" end
    vise.native.call=function(n,s,a,b,c,d,e,f,g,k)
        if functions[n] then demand(s==functions[n],n.." signature") end
        if n=="PATH::NAVMESH_REQUEST_PATH" then
            demand(active==nil and a=="player" and k==1 and b==0 and c==-3,"invalid query or two held")
            demand(not queryTime or U.clock-queryTime>=1.1,"path request cooldown")
            queryTime=U.clock
            goal={x=e,y=f,z=g}
            active=asks
            asks+=1
            return active
        elseif n=="PATH::_NAVMESH_REQUESTED_PATH_QUERY_STATUS" then
            demand(a==active,"wrong query")
            return if name=="cancel" and p.stage==4 then 2 else 1
        elseif n=="PATH::_NAVMESH_REQUESTED_PATH_WAYPOINTS_FOUND" then
            return p.stage>2 and not (p.stage==4 and name=="four queries")
        elseif n=="PATH::_NAVMESH_REQUESTED_PATH_NUM_WAYPOINTS" then return 2
        elseif n=="PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX" then
            local point=if b==0 then j.pickup else goal
            return point.x,point.y,point.z
        elseif n=="PATH::_NAVMESH_CLEAR_REQUESTED_PATH" then
            demand(a==active,"wrong release or double free")
            clears+=1
            active=nil
            return
        elseif n=="TASK::FIND_SCENARIO_OF_TYPE_HASH" then
            activity+=1
            activityThisTick+=1
            demand(e==7 and f==false and g==false,"activity signature arguments")
            if name=="unsupported" then error("activity unavailable") end
            if name=="activity" or name=="four queries" or name=="cancel" or name=="after occupied"
                or string.sub(name,1,5)=="point" or name=="queued" then return "standing" end
            return "invalid"
        elseif n=="TASK::DOES_SCENARIO_POINT_EXIST" then return name~="point gone"
        elseif n=="TASK::_IS_SCENARIO_OCCUPIED" then
            demand(b==false,"bad occupancy call")
            if name=="point unknown" then return nil end
            return name=="point occupied" or (name=="after occupied" and pointReads>=1)
        elseif n=="TASK::_SCENARIO_POINT_GET_COORDS" then
            demand(b==true,"bad position call")
            pointReads+=1
            if name=="point moved" and pointReads>1 then return 0,5,0 end
            if name=="point high" then return 0,3,5 end
            if name=="point far" then return 0,15,0 end
            if name=="point close" then return 0,1,0 end
            return 0,3,0
        elseif n=="ITEMSETS::CREATE_ITEMSET" then return "set"
        elseif n=="ITEMSETS::IS_ITEMSET_VALID" then return true
        elseif n=="ITEMSETS::_CLEAR_ITEMSET" then return
        elseif n=="ENTITY::_GET_ENTITIES_NEAR_POINT" then
            demand(e=="set" and f==3,"wrong itemset")
            if d==7 then objects+=1 end
            propReads=if d==7 and anchorMode then 250 else 0
            return propReads
        elseif n=="ITEMSETS::GET_ITEMSET_SIZE" then return propReads
        elseif n=="ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET" then
            indices+=1
            return tostring(a)
        elseif n=="MISC::_GET_ENTITY_FROM_ITEM" then return "prop"..a
        elseif n=="ENTITY::IS_ENTITY_AN_OBJECT" then
            inspected+=1
            objectsThisTick+=1
            local wanted=if name=="object last" then "prop11" else "prop0"
            return name~="object nonprop" and a==wanted
        elseif n=="ENTITY::IS_ENTITY_ATTACHED" then return name=="object attached"
        elseif n=="ENTITY::GET_ENTITY_SPEED" then return if name=="object moving" then 3 else 0
        elseif n=="ENTITY::GET_ENTITY_MODEL" then return "model-"..name
        elseif n=="OBJECT::_IS_PROP_A_DOOR" then return name=="object door"
        elseif n=="MISC::GET_MODEL_DIMENSIONS" then
            local width=if name=="object large" then 10 elseif name=="object bench" then 2 else .4
            buffer.writef32(b,0,-width/2) buffer.writef32(b,4,-.2) buffer.writef32(b,8,0)
            buffer.writef32(c,0,width/2) buffer.writef32(c,4,.2)
            buffer.writef32(c,8,if name=="object bench" then .9 else 2)
            return
        elseif n=="ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS" then
            return b,(if inspected>1 and name=="object moved" then 9 else 5)+c,d
        elseif n=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
            buffer.writef32(d,0,0)
            return true
        elseif n=="PATH::IS_POINT_ON_ROAD" then return name=="object road" or name=="point road"
        elseif n=="INTERIOR::GET_INTERIOR_AT_COORDS" then return 0
        end
        return native(n,s,a,b,c,d)
    end
    local function make(job)
        makes+=1
        chosen=job.spot
        chosenAt=U.clock-since
        job.phase="find" job.timer=0
        return true
    end
    local function find(job)
        if name~="queued" then job.fare="rider2" end
    end
    local dt=1/hz
    local interrupted=false
    for i=1,6*hz do
        U.clock=since+i*dt
        p.waited=math.min(Spawn.wait,i*dt)
        if name=="vacated" and p.stage==6 then lead=2 end
        if name=="original unverified" then j.spotReached=false lead=2 end
        if name=="original shifted" then j.spawn_at={x=3,y=0,z=0} lead=2 end
        activityThisTick,objectsThisTick=0,0
        Spawn.tick(j,p,dt,make,find,j.spot,true)
        peak=math.max(peak,activityThisTick+objectsThisTick)
        if name=="cancel" and p.stage==4 and active~=nil then
            Spawn.close(p) Spawn.close(p) interrupted=true break
        end
        if p.failed or p.fare then
            Spawn.tick(j,p,dt,make,find,j.spot,true)
            break
        end
    end
    local tag=name.." at "..hz.." Hz"
    local trace=table.concat(logs," | ")
    check(not err,tag.." "..tostring(err))
    check(asks==clears and active==nil and asks<=4 and p.query==nil,"path leak "..tag)
    check(p.objects==nil and not p.scenario and not p.anchor,"stale reference "..tag)
    check(activity>=1 and activity<=7 and objects<=1 and indices<=12 and peak<=1,"scan budget "..tag)
    check(p.waited<=5 and U.clock-since<=5.001,"deadline "..tag)
    if expected then
        check(p.fare=="rider2" and p.stage==expected and not p.failed and makes==1,tag.." / "..trace)
        check(chosenAt>=1.5 and chosenAt<=4.75 and string.find(trace,"spawn confirmed"),"confirmation "..tag)
        if expected==4 then
            check(chosen.x==0 and chosen.y==3 and pointReads==2 and objects==0,"activity point "..tag)
        elseif expected==5 then
            check(chosen.y>1.25 and chosen.y<3.75 and chosen.x==0 and indices==12,"outside prop "..tag)
            if name=="four queries" then check(asks==4,"all four attempts") end
        else
            check(chosen.x==0 and chosen.y==0 and asks==2 and lead==2,"vacated spot "..tag)
        end
    elseif interrupted then
        check(makes==0 and not p.fare and clears==3,"cancel cleanup "..tag)
    elseif name=="queued" then
        check(makes==1 and p.failed=="Rider 2 spawn timeout" and p.waited==5,"queued only once "..tag)
        check(not string.find(trace,"spawn confirmed"),"no false confirmation "..tag)
    else
        check(p.failed=="No safe second spot" and not p.fare and makes==0,tag.." / "..trace)
        if name=="object nonprop" then check(inspected==12,"inspect cap") end
    end
    rounds+=1
end

for _,hz in {10,20,30,60,120,144} do
    for _,name in {"object lamp","object bench","object door","object last","after occupied","four queries"} do
        exercise(name,hz,5)
    end
    exercise("activity",hz,4)
    exercise("vacated",hz,6)
    for _,name in {"point gone","point far","point close","point high","point moved","point unknown",
        "point occupied","object attached","object nonprop","object moving","object moved","object large",
        "object road","point road","original unverified","original shifted","queued","cancel","unsupported"} do
        exercise(name,hz,nil)
    end
end
Doors.release()
print("Fallback simulations",rounds,"checks",checks)
