--!nonstrict
-- Group pickups only. Search on approach, keep the original creation gap
-- and ask VISE for one rider only after placement has been validated.
local U=require("rydeme/core/util")
local Pick=require("rydeme/locations/pick")
local Spot=require("rydeme/locations/spot")
local Nav=require("rydeme/locations/nav")
local Clear=require("rydeme/passengers/clear")
local Peds=require("rydeme/passengers/peds")
local Pilot=require("rydeme/passengers/pilot")
local Doors=require("rydeme/locations/doors")
local approach=require("rydeme/core/config").groups.approach
local Spawn={wait=5}
local SIDE_GAP, SNAP, CLEARANCE = 1.5, 0.35, 1.25
local RANGE, MAX_OBJECTS = 7, 12
local LABEL={"pavement A","pavement B","lead path","activity point","environmental object","original waiting point"}
local ORIGINAL=#LABEL
-- Alternate positions cost a walk each. Try new ground first if rider 2
-- has already exhausted both sides. No extra work on two-rider pickups.
local standard={"side","wide","diagonal","outer"}
local recovery={"diagonal","wide","outer","side"}
local function pattern(p)
    return (if p.recovery then recovery else standard)[p.band or 1]
end
-- Standing actions only, from rydeme/passengers/scenarios POSTURES[1]. We read the point,
-- never start the scenario or recruit a pedestrian who might be using it.
local STAND={0xA98783F1,0xC6315488,0x219B88D6,0x53C5566F,0x68AA60CB,0xF65E45FB,0xA399EA23}

local function log(j,p,msg)
    local name=LABEL[p.stage]
    if p.stage<=2 and pattern(p)~="side" then name..=" "..pattern(p) end
    U.log(string.format("group #%d rider %d %s: %s",j.ticket.id,p.ordinal or 2,name,msg))
end

function Spawn.close(p)
    p.checkPlacement=nil
    Pilot.cancel(p)
    if p.plan then
        if p.plan.spot_ask~=nil then Nav.drop(p.plan.spot_ask) end
        Clear.release(p.plan.spotOwner or "pickup companion")
        p.plan=nil
    end
    if p.query~=nil then Nav.drop(p.query) p.query=nil end
    p.objects,p.anchor,p.scenario=nil,nil,nil
end

local function single(j,p,reason)
    local stage=Pilot.failureStage(p) or p.acquisitionFailure or (if p.before or p.spawnQueuedAt then "arrival unconfirmed"
        elseif p.requests==0 then "no safe position" else "creation unavailable")
    Spawn.close(p)
    if p.ordinal==3 then reason=reason:gsub("Rider 2","Rider 3"):gsub("second","third") end
    p.failed=reason
    U.log(string.format("group #%d rider %d acquisition stopped / %s, attempts=%d",
        j.ticket.id,p.ordinal or 2,stage,p.requests))
    U.log(string.format("group #%d rider %d unavailable after %.1fs stopped: %s",j.ticket.id,p.ordinal or 2,p.waited,reason))
end

-- A short, ticket-local history covers both companions. A fresh position
-- or a later visit after a car moves can still qualify. Never cache success.
local function recent(j,q)
    if not j.party or not j.party.refused then return false end
    for _,item in j.party.refused do
        if U.clock<item.untilAt and U.distance(q,item.q)<SNAP
            and math.abs(q.z-item.q.z)<0.5 then return true end
    end
    return false
end

-- Extra walks use the approach or one short walk budget in recovery. Leave
-- the rest of a parked search to the original path and point fallbacks.
local function canExtend(j,p)
    return p.waited<1.25 and U.distance(j.spot,j.pickup)>=0.5
end

local function reject(j,p,why)
    log(j,p,"rejected / "..why)
    if j.party and j.info and j.info.pax==3 and p.aim and not recent(j,p.aim)
        and p.requests==0 and p.stage<ORIGINAL then
        local list=j.party.refused or {}
        if #list==8 then table.remove(list,1) end
        table.insert(list,{q=p.aim,untilAt=U.clock+1.1})
        j.party.refused=list
    end
    Spawn.close(p)
    p.aim,p.spot,p.index,p.method=nil,nil,nil,nil
    if p.requests>=2 or p.stage==ORIGINAL then
        single(j,p,if p.requests>0 then "Rider 2 unavailable" else "No safe second spot")
    elseif p.ordinal==3 and p.stage==2 and p.requests==0
        and (p.band or 1)<#standard and ((p.band or 1)==1 or canExtend(j,p)) then
        p.band=(p.band or 1)+1
        p.stage,p.wide=1,pattern(p)=="wide"
    elseif p.ordinal==3 and p.stage==3 and p.requests==0 and (p.pathStep or 1)<3
        and j.spotReached and j.spotWalk and why~="lead path too short or near kerb" then
        p.pathStep=(p.pathStep or 1)+1
    else
        p.stage+=1
    end
end

local function room(q)
    local ok,id=U.call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",q.x,q.y,q.z+1)
    return if ok and type(id)=="number" and id>=0 then id else nil
end

local function ground(j,p,ref)
    local q=p.aim
    local z=buffer.create(4)
    local ok,hit=U.call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",
        q.x,q.y,j.spot.z+2.5,z,buffer.create(16))
    if not ok or hit~=true then return nil,"no ground" end
    local h=buffer.readf32(z,0)
    if not (math.abs(h-j.spot.z)<=2 and math.abs(h-ref.z)<=0.8 and math.abs(h-q.z)<=0.8) then
        return nil,"ground mismatch"
    end
    local spot={x=q.x,y=q.y,z=h}
    local okr,road=U.call("PATH::IS_POINT_ON_ROAD","v3->b",spot.x,spot.y,h)
    if not okr or road~=false then return nil,"road or unknown" end
    local id=room(spot)
    if id==nil then return nil,"interior lookup failed" end
    if id~=0 then
        -- A kerb can be in a different volume from the pavement. Compare
        -- against the verified destination of rider 1's walk, not the road.
        local lead=room(j.spot)
        if not j.spotReached or id~=lead or U.distance(j.spot,j.pickup)<0.5 then
            return nil,string.format("interior mismatch candidate=%s lead=%s verified=%s",
                tostring(id),tostring(lead),tostring(j.spotReached))
        end
        log(j,p,"verified walk in rider 1 volume "..tostring(id))
    end
    return spot
end

local function occupied(j,p,q)
    local a=U.position(j.fare)
    if not a or U.distance(q,a)<CLEARANCE then return "near rider 1" end
    if p.sibling then
        local b=U.position(p.sibling)
        if not b or U.distance(q,b)<CLEARANCE or U.distance(q,p.siblingSpot)<CLEARANCE then return "near rider 2" end
    end
    local people=Peds.scan(q.x,q.y,q.z,CLEARANCE,1)
    if not people or people.err or people.size~=0 then return "ped or unknown" end
    local cars=Peds.scan(q.x,q.y,q.z,2.8,2,"MISC::_GET_VEHICLE_FROM_INDEXED_ITEM")
    if not cars or cars.err or cars.size~=0 then return "car or unknown" end
    return nil
end

local function freePoint(h)
    local ok,there=U.call("TASK::DOES_SCENARIO_POINT_EXIST","h->b",h)
    if not ok or there~=true then return nil end
    local checked,taken=U.call("TASK::_IS_SCENARIO_OCCUPIED","h,b->b",h,false)
    if not checked or taken~=false then return nil end
    local got,x,y,z=U.call("TASK::_SCENARIO_POINT_GET_COORDS","h,b->v3",h,true)
    if got and type(x)=="number" and type(y)=="number" and type(z)=="number" then
        return {x=x,y=y,z=z}
    end
    return nil
end

local function nearby(a,b)
    local d=U.distance(a,b)
    return d>=CLEARANCE and d<=RANGE and math.abs(a.z-b.z)<=1.5
end

-- One standing type per tick and at most one walking query for this stage.
local function activity(j,p)
    local a=j.spot
    p.index=(p.index or 0)+1
    local ok,h=U.call("TASK::FIND_SCENARIO_OF_TYPE_HASH","v3,u32,f32,b,b->h",
        a.x,a.y,a.z,STAND[p.index],RANGE,false,false)
    if ok and type(h)=="string" and vise.native.handle_valid(h) then
        local q=freePoint(h)
        if q and nearby(a,q) then
            p.scenario=h
            return q
        end
    end
    if p.index>=#STAND then return nil,"no free nearby standing point" end
    return nil,"pending"
end

-- Use object geometry rather than assuming that arbitrary model hashes
-- identify lamps or benches. Measure from the footprint, never its origin.
local function fixedObject(ent)
    if not U.exists(ent) then return false end
    local ok,obj=U.call("ENTITY::IS_ENTITY_AN_OBJECT","h->b",ent)
    if not ok or obj~=true then return false end
    local oka,attached=U.call("ENTITY::IS_ENTITY_ATTACHED","h->b",ent)
    if not oka or attached~=false then return false end
    local oks,speed=U.call("ENTITY::GET_ENTITY_SPEED","h->f32",ent)
    return oks and type(speed)=="number" and speed>=0 and speed<0.05
end

local function propPoint(a,ent)
    if not fixedObject(ent) then return nil end
    local ok,model=U.call("ENTITY::GET_ENTITY_MODEL","h->u64",ent)
    if not ok or not model then return nil end
    local s=Doors.dimensions(tostring(model))
    if not s then return nil end
    local w,l,h=s[4]-s[1],s[5]-s[2],s[6]-s[3]
    local wide,thin=math.max(w,l),math.min(w,l)
    if not (thin>0 and h>=0.5 and h<=12 and wide<=3 and thin<=1.2) then return nil end
    local okd,door=U.call("OBJECT::_IS_PROP_A_DOOR","h->b",ent)
    if not okd or type(door)~="boolean" then return nil end
    if not door and wide>1.2 and h>1.65 then return nil end
    local cx,cy=(s[1]+s[4])/2,(s[2]+s[5])/2
    local center=Doors.offset(ent,cx,cy,s[3])
    if not center or math.abs(a.z-center.z)>1.5 then return nil end
    local dist=U.distance(a,center)
    if not (dist>=0.1 and dist<=RANGE) then return nil end
    local dx,dy=(a.x-center.x)/dist,(a.y-center.y)/dist
    local radius=math.sqrt(w*w+l*l)/2+CLEARANCE
    -- Prefer the side towards the waiting rider. When too close, try
    -- alongside a prop instead. Never go around the back of a doorway.
    if dist<radius+CLEARANCE then
        if door then return nil end
        dx,dy=-dy,dx
    end
    local q={x=center.x+dx*radius,y=center.y+dy*radius,z=a.z}
    if not nearby(a,q) then return nil end
    return q,{ent=ent,center=center,cx=cx,cy=cy,z=s[3],model=model}
end

-- Do not overlap object enumeration and a speculative path survey.
function Spawn.surveying(p)
    return p.stage==5 and not p.objects and not p.spot and U.clock>=p.nextAt
end

local function environment(j,p)
    if not p.objects then
        p.objects=Doors.objects(j.spot,RANGE,MAX_OBJECTS) or {}
        p.index=0
        if #p.objects==0 then return nil,"no nearby objects" end
        return nil,"pending"
    end
    p.index+=1
    local q,anchor=propPoint(j.spot,p.objects[p.index])
    if q then p.anchor=anchor return q end
    if p.index>=math.min(#p.objects,MAX_OBJECTS) then return nil,"no suitable stationary prop" end
    return nil,"pending"
end

local function stillValid(p)
    if p.scenario then
        local q=freePoint(p.scenario)
        if not q or U.distance(q,p.aim)>0.15 or math.abs(q.z-p.aim.z)>0.2 then
            return "activity point changed or occupied"
        end
    end
    local a=p.anchor
    if a then
        if not fixedObject(a.ent) then return "object gone or moving" end
        local ok,model=U.call("ENTITY::GET_ENTITY_MODEL","h->u64",a.ent)
        local q=Doors.offset(a.ent,a.cx,a.cy,a.z)
        if not ok or model~=a.model or not q or U.distance(q,a.center)>0.15 or math.abs(q.z-a.center.z)>0.2 then
            return "object moved or replaced"
        end
    end
    return nil
end

-- The kerb-to-waiting-point vector is the local pavement normal. Use
-- its perpendicular so a street running north/south gets Y offsets too.
-- A zero-length approach has no known orientation. Keep the old X pair.
local function pavementAim(j,p)
    local a,b=j.spot or j.spot_cand,j.pickup
    local d=U.distance(a,b)
    local tx,ty=1,0
    if d>=0.5 then
        tx,ty=(a.y-b.y)/d,(b.x-a.x)/d
        if tx<0 or (tx==0 and ty<0) then tx,ty=-tx,-ty end
    end
    local side=if p.stage==1 then SIDE_GAP else -SIDE_GAP
    if p.ordinal==3 then
        -- Prefer the side opposite the actual sibling, even if rider 2 used B.
        local b=p.siblingSpot
        if not b or (b.x-a.x)*tx+(b.y-a.y)*ty>=0 then side=-side end
        if pattern(p)=="wide" then side*=2.2
        elseif pattern(p)=="outer" then side*=3.2 end
    end
    local aim={x=a.x+tx*side,y=a.y+ty*side,z=a.z,name=b.name,front=b.front}
    if pattern(p)=="diagonal" and d>=0.5 then
        aim.x+=(a.x-b.x)/d*SIDE_GAP
        aim.y+=(a.y-b.y)/d*SIDE_GAP
    end
    -- The pickup's precomputed wait point belongs to rider 1. Give
    -- the pavement / entrance search a new origin and no fixed wait.
    -- Do not spend a walk query on a point already reserved by rider 2.
    if p.siblingSpot and U.distance(aim,p.siblingSpot)<CLEARANCE then return nil end
    local q=Pick.fare_spot(aim,false)
    if not q or not nearby(a,q) or U.distance(q,aim)>(if pattern(p)~="side" then SNAP else 2) or
        ((q.x-a.x)*tx+(q.y-a.y)*ty)*side<=0 then
        -- A snap back to the lead is common. Request a walk to the aim
        -- itself. Only the verified walk endpoint can become a spawn.
        q=aim
    end
    log(j,p,string.format("search %.1f %.1f, target %.1f %.1f",aim.x,aim.y,q.x,q.y))
    return q
end

-- Reuse a short section of the actual walk, including its bends and Z.
-- Never extrapolate past its endpoints or reuse an unverified wait.
local function alongWalk(j,p)
    local points=j.spotWalk
    if not j.spotReached or not points or #points<2 or U.distance(points[#points],j.spot)>0.1 then
        return nil,"no verified lead path"
    end
    local left=SIDE_GAP*(p.pathStep or 1)
    local first=if p.pathStep then math.max(2,#points-31) else 2
    for i=#points,first,-1 do
        local a,b=points[i],points[i-1]
        local d=U.distance(a,b)
        if d>=left then
            local t=left/d
            local q={x=a.x+(b.x-a.x)*t,y=a.y+(b.y-a.y)*t,z=a.z+(b.z-a.z)*t}
            if nearby(j.spot,q) and U.distance(q,j.pickup)>=0.9 then return q end
            break
        end
        left-=d
    end
    return nil,"lead path too short or near kerb"
end

function Spawn.canStartLead(p)
    return p.stage==ORIGINAL and not p.failed and not p.fare and p.phase~="find"
end

function Spawn.noSeat(j,p)
    single(j,p,"Second seat unavailable")
end

local function candidate(j,p)
    if p.stage==3 then return alongWalk(j,p) end
    if p.stage==4 then return activity(j,p) end
    if p.stage==5 then return environment(j,p) end
    if not j.spotReached or j.spawn_at then return nil,"no verified original spawn" end
    local a=U.position(j.fare)
    if not a or U.distance(j.spot,a)<CLEARANCE then
        if not p.awaitingLead then
            p.awaitingLead=true
            log(j,p,"waiting for rider 1 to move clear")
        end
        p.nextAt=U.clock+0.2
        return nil,"pending"
    end
    return j.spot
end

local function separateWalk(j,p,at)
    if not p.plan then
        p.aim=p.seed or pavementAim(j,p)
        p.seed=nil
        if not p.aim then return nil,"reserved by rider 2" end
        if recent(j,p.aim) then return nil,"recently rejected" end
        p.plan={pickup=j.pickup,spot_cand=p.aim,timer=0,deferSurvey=j.info and j.info.pax==3,
            spotOwner=if p.ordinal==3 then "pickup companion 3" else "pickup companion"}
        p.untilAt=U.clock+1.35
        p.method="pavement walk"
        return nil,"pending"
    end
    if U.clock>=p.untilAt then return nil,"path timeout" end
    local before=p.plan.spot_ask
    local state=Spot.settle(p.plan,U.distance(j.pickup,at),true)
    if state=="busy" then
        if p.plan.spot_ask~=before then
            -- The original may retry once after clearing a loose object.
            p.untilAt=U.clock+1.35
        end
        return nil,"pending"
    end
    if state~="done" then return nil,state end
    local q=p.plan.spot
    if not q or not nearby(j.spot,q) then return nil,"walk ends outside separation limits" end
    if p.siblingSpot and U.distance(q,p.siblingSpot)<CLEARANCE then return nil,"reserved by rider 2" end
    p.aim=q
    if recent(j,q) then return nil,"recently rejected" end
    return ground(j,p,q)
end

local function search(j,p,at)
    if p.stage<=2 then return separateWalk(j,p,at) end
    if not p.aim then
        local aim,why=candidate(j,p)
        if not aim then return nil,why end
        p.aim=aim
        if p.stage~=ORIGINAL and recent(j,aim) then return nil,"recently rejected" end
        if p.siblingSpot and U.distance(aim,p.siblingSpot)<CLEARANCE then
            return nil,"reserved by rider 2"
        end
        if p.stage==3 or p.stage==ORIGINAL then
            p.method="previous walk"
            return ground(j,p,aim)
        end
        p.method="walk"
        p.untilAt=U.clock+1.35
    end
    if U.clock>=p.untilAt then return nil,"path timeout" end
    if p.query==nil then
        p.query=Nav.ask(j.pickup,p.aim)
        if p.query~=nil then p.untilAt=U.clock+1.25 end
        return nil,"pending"
    end
    local state,w=Nav.read(p.query)
    if state=="pending" then return nil,"pending" end
    p.query=nil -- Nav.read released the slot, including request zero.
    if state~="found" or not w or #w.points==0 then return nil,"no walk" end
    local q=w.points[#w.points]
    if U.distance(w.points[1],j.pickup)>3 or U.distance(q,p.aim)>SNAP
        or w.length>U.distance(j.pickup,q)+8 then return nil,"walk off target" end
    return ground(j,p,q)
end

local function planStep(j,p,at,preview)
    local spot,why=search(j,p,at)
    if spot then
        p.spot=spot
        p.checkedAt,p.cleared=U.clock,false
        if preview then log(j,p,"pavement reserved") end
    elseif why~="pending" then
        reject(j,p,why)
    end
end

-- Only preview the walk and ground. Final prop, traffic and pedestrian
-- checks stay with the active rider, as do creation and the stopped timer.
function Spawn.preview(j,p,at,allowPath)
    local lastStage=if p.ordinal==3 then 3 else 2
    if p.spot or p.failed or p.stage>lastStage or U.clock<p.nextAt or U.distance(at,j.pickup)>approach then return end
    p.nextAt=U.clock+0.05
    if not allowPath then
        if p.stage<=2 and not p.seed and not p.plan then p.seed=pavementAim(j,p) end
        return
    end
    planStep(j,p,at,true)
end

-- The Developer provider can spend several ticks preparing the outfit
-- after make(). Recheck the exact point before it submits the native call.
local function verifyPoint(j,p,q)
    if p.waited>=Spawn.wait then return "placement deadline" end
    if q~=p.spot or not p.aim then return "reservation changed" end
    local live,why=ground(j,p,q)
    if not live then return why end
    if math.abs(live.z-q.z)>0.1 then return "ground changed" end
    if not U.exists(j.fare) or (p.sibling and not U.exists(p.sibling)) then return "rider lost" end
    if Clear.stands_on(q) then return "prop" end
    return stillValid(p) or occupied(j,p,q)
end

function Spawn.tick(j,p,dt,make,find,at,parked)
    if p.fare or p.failed then return end
    local expired=p.waited>=Spawn.wait
    if p.phase=="find" then
        p.timer+=dt
        -- A queued request must resolve before any other creation. On a
        -- missing handle we cannot prove the game did not create that NPC.
        if expired then p.nextLookup=nil end
        local fallback=find(p)
        if p.fare then
            log(j,p,"spawn confirmed")
            Spawn.close(p)
        elseif p.placementFailure then
            local why=p.placementFailure
            p.placementFailure=nil
            if expired then single(j,p,"Rider 2 spawn timeout") else reject(j,p,why) end
        elseif fallback and not expired and p.requests<2 then
            -- Revalidate this spot before a donor retry, within the same deadline.
            p.cleared=false
            p.nextAt=U.clock+0.05
        elseif expired or p.phase=="pickup" then
            single(j,p,"Rider 2 spawn timeout")
        end
        return
    end
    if expired then
        single(j,p,if p.requests==0 then "No safe second spot" else "Rider 2 spawn timeout")
        return
    end
    if U.clock<p.nextAt or (p.started and not parked) then return end
    if not p.aim and U.distance(at,j.pickup)>approach then p.nextAt=U.clock+0.2 return end
    p.nextAt=U.clock+0.05
    if not p.spot then
        if p.stage<=2 and (p.band or 1)>2 and not p.plan and not canExtend(j,p) then
            p.stage,p.seed=3,nil
        end
        planStep(j,p,at)
        return
    end
    if Spawn.wait-p.waited<0.25 then return end
    if U.distance(at,j.pickup)>approach then
        p.cleared=false
        p.nextAt=U.clock+0.2
        return
    end
    -- A parked vehicle or crowd can block the original point for several
    -- seconds. Do not repeat the prop survey until they have moved clear.
    if p.lastBlock then
        if occupied(j,p,p.spot) then
            p.nextAt=U.clock+(if parked then 0.25 else 1)
        else
            p.lastBlock=nil
        end
        return
    end
    -- A trio may be using an early reservation. Check the full point at
    -- handoff, separate from walk planning. Keep the original pair cadence.
    local trio=j.info and j.info.pax==3
    if not trio and not p.cleared then
        if U.clock+0.1<p.createAt then return end
        if U.clock-p.checkedAt>0.3 then
            local spot,reason=ground(j,p,p.spot)
            if not spot then reject(j,p,reason) return end
            p.spot=spot
        end
        local prop=Clear.stands_on(p.spot)
        if prop then reject(j,p,"prop") return end
        p.cleared=true
        return
    end
    if U.clock<p.createAt then return end
    local why=if trio then verifyPoint(j,p,p.spot) else stillValid(p) or occupied(j,p,p.spot)
    if why then
        if p.stage==ORIGINAL then
            log(j,p,"blocked / "..why)
            p.lastBlock=why
            p.nextAt=U.clock+(if parked then 0.25 else 1)
            p.cleared=false
        else
            reject(j,p,why)
        end
        return
    end
    log(j,p,string.format("accepted (%s) at %.1f %.1f %.1f",p.method,p.spot.x,p.spot.y,p.spot.z))
    p.acquisitionFailure=nil
    p.requests+=1
    p.createAt=U.clock+2
    if not make(p) then
        reject(j,p,"creation refused")
    elseif p.phase=="find" then
        p.checkPlacement=function(q) return verifyPoint(j,p,q) end
    end
end

return Spawn
