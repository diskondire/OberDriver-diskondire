-- Session 49, ticket 9. Logged pickup, wait point, volumes and rejection
-- sequence. The geometry away from recorded points is deliberately synthetic.
local party=require("rydeme/rides/party")
local nav=loaded["rydeme/locations/nav"]
local clear=loaded["rydeme/passengers/clear"]
local peds=loaded["rydeme/passengers/peds"]
-- Exercise actual query throttling, waypoint reads and itemset scans.
-- Mock only the game responses, approach movement and acquisition timing.
local doorsModule=loaders["rydeme/locations/doors"]()
loaded["rydeme/locations/doors"].objects=doorsModule.objects
local clearModule=loaders["rydeme/passengers/clear"]()
local scan=loaders["rydeme/passengers/peds"]().scan
local host=vise.native.call
local kerb={x=-1127.5,y=228.1,z=1.9}
local lead={x=-1130.5,y=231.3,z=1.9}
local function offset(q)
    local dx,dy=q.x-lead.x,q.y-lead.y
    return (3.2*dx+3*dy)/U.distance(lead,kerb),(-3*dx+3.2*dy)/U.distance(lead,kerb)
end
local function replay(mode,hz)
    local j={pickup=kerb,spot=lead,spotWalk={kerb,lead},spotReached=true,door_done=true,
        cab=cab,ticket={id=9},info={kind="Group",pax=3,purpose="Residential commute"},record={}}
    local at={x=kerb.x+80,y=kerb.y,z=kerb.z}
    local second,third,probe,active,last={},nil,0,{},-100
    local clock=U.clock
    local calls,peak,step,ops,maxOps,asks=0,0,0,0,0,0
    local pos,creates,preview={A=lead},{},false
    local stopped,size,violation=false,0,nil
    local routes=loaders["rydeme/locations/nav"]()
    nav.ask,nav.read,nav.drop=routes.ask,routes.read,routes.drop
    clear.look,clear.release=clearModule.look,clearModule.release
    clear.stands_on=clearModule.stands_on
    peds.scan=scan
    local function work() ops+=1 end
    vise.native.call=function(name,s,a,b,c,d,...)
        step+=1
        if name=="PATH::NAVMESH_REQUEST_PATH" then
            local px,py,pz=...
            if U.clock-last<1.1 then violation="navigation cooldown" end
            work()
            asks+=1
            if asks>1 then violation="multiple queries per tick" end
            last=U.clock
            active[probe]={x=px,y=py,z=pz}
            probe+=1
            return probe-1
        elseif name=="PATH::_NAVMESH_REQUESTED_PATH_QUERY_STATUS" then return 1
        elseif name=="PATH::_NAVMESH_REQUESTED_PATH_WAYPOINTS_FOUND" then return true
        elseif name=="PATH::_NAVMESH_REQUESTED_PATH_NUM_WAYPOINTS" then return 2
        elseif name=="PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX" then
            local q=if b==0 then kerb else active[a]
            local side,inland=offset(q)
            if side< -3 and math.abs(inland)<.3 and mode~="normal" and mode~="outer" then
                return q.x+1.2,q.y,q.z
            end
            return q.x,q.y,q.z
        elseif name=="PATH::_NAVMESH_CLEAR_REQUESTED_PATH" then
            if not active[a] then violation="double release" end
            active[a]=nil
            return
        elseif name=="ITEMSETS::CREATE_ITEMSET" then return if s=="b->u64" then "props" else 1
        elseif name=="ITEMSETS::IS_ITEMSET_VALID" then return true
        elseif name=="ENTITY::_GET_ENTITIES_NEAR_POINT" then
            local _,kind=...
            work()
            size=0
            local side,inland=offset({x=a,y=b})
            if kind==2 and mode~="normal" and side< -1 and math.abs(inland)<.3 then
                local cleared=mode=="cleared" and U.clock-clock>10
                if not cleared and not (mode=="outer" and side< -4) then size=1 end
            end
            return size
        elseif name=="ITEMSETS::GET_ITEMSET_SIZE" then return size
        elseif name=="MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD" then
            buffer.writef32(d,0,2.0)
            return true
        elseif name=="INTERIOR::GET_INTERIOR_AT_COORDS" then
            local side,inland=offset({x=a,y=b})
            if math.abs(side)<0.1 and math.abs(inland)<0.1 then return 624129 end
            if mode=="normal" then return 624129 end
            if mode=="late" then
                return if (side>1 and side<2 and math.abs(inland)<.3) or inland< -1 then 624129 else 182273
            end
            if inland>0.8 and mode=="diagonal" then return 624129 end
            if inland< -2.5 and mode=="path" then return 624129 end
            if side< -1 and math.abs(inland)<.3 then return 624129 end
            return 182273
        elseif name=="ENTITY::GET_ENTITY_SPEED" and a==cab then return if stopped then 0 else 12 end
        return host(name,s,a,b,c,d,...)
    end
    loaded.vise_helpers.entity_coords=function(p)
        local q=pos[p] or at
        return true,q.x,q.y,q.z
    end
    Pick.pavement=function(q) work() return q end
    local function make(r)
        check(r.ordinal==#creates+2 and r.waited<5,"one live request within deadline")
        check(U.clock-(creates[#creates] or j.groupQueuedAt)>=1.5,"creation gap")
        for _,q in pos do check(U.distance(q,r.spot)>=1.25,"no overlap") end
        table.insert(creates,U.clock)
        r.phase,r.groupQueuedAt="find",U.clock
        if r.ordinal==2 then second=r else third=r end
        return true
    end
    local function find(r)
        if r.checkPlacement and not r.finalCheck then
            r.finalCheck=true
            check(not r.checkPlacement(r.spot),"pre-create validation")
        end
        if U.clock-r.groupQueuedAt<.9 then return end
        r.fare=if r.ordinal==2 then "B" else "C"
        pos[r.fare]=r.spot
        r.phase="wait"
    end
    local outcome
    for frameIndex=1,hz*27 do
        local t=frameIndex/hz
        U.clock=clock+t
        step,ops,asks=0,0,0
        if mode=="late" and frameIndex==math.floor(1.6*hz) then
            nav.drop(assert(nav.ask(kerb,lead)))
        elseif t<2.6 then
            if mode~="late" or t>=1.7 then party.prepare(j,at) end
        else
            j.fare,j.groupQueuedAt="A",clock+1.7
            if t>=10 or mode=="late" then
                j.record.arrived,stopped=true,true
                at={x=lead.x+6.8,y=lead.y,z=lead.z}
            end
            if t>=13.6 then pos.A={x=lead.x+5,y=lead.y,z=lead.z} end
            party.tick(j,at,true,1/hz,make,find,noop)
            local p=j.party
            if p.awaitingLead and not p.fare and p.previewThird and p.previewThird.spot then
                preview=true
                check(p.previewThird.waited==0 and not third,"preview cannot create a rider or run its timer")
            end
            if p.issue or p.failed or (third and third.fare) then
                outcome=p.issue or p.failed or "all three"
            end
        end
        calls+=step
        peak=math.max(peak,step)
        maxOps=math.max(maxOps,ops)
        if outcome then break end
    end
    if hz==30 then print(string.format("S49 #9 %s result=%s requests=%d calls=%d peak=%d walk_queries=%d peak_probes=%d preview=%s",
        mode,tostring(outcome),#creates,calls,peak,probe,maxOps,tostring(preview))) end
    check(peak<=22 and maxOps<=4 and probe<=11,"bounded per-tick work and walk requests")
    check(second.fare and (mode=="normal" or mode=="late" or U.distance(second.spot,lead)<.1),"second reuses vacated lead point")
    table.clear(logs)
    party.close(j)
    check(not violation and not next(active),"cooldown, no abandoned walks")
    check(outcome==(if mode=="blocked" then "No safe third spot" else "all three"),"placement "..mode)
    if mode=="blocked" then check(not third,"unsafe creation") return end
    local side,inland=offset(third.spot)
    check(third.waited<5 and #creates==2,"within stopped limit")
    if mode=="late" then check(inland< -1 and probe==5,"one lead query and four companion walks before parked fallback")
    elseif mode=="diagonal" then check(preview and inland>0.8 and math.abs(side)>1,"independent diagonal preview")
    elseif mode=="path" then check(inland< -2.5,"verified walk candidate")
    elseif mode=="outer" then check(side< -4,"outer candidate")
    elseif mode=="cleared" then check(side< -1 and side> -2,"reconsider cleared pavement") end
end
for _,hz in {20,24,25,30,60,120} do
    for _,mode in {"normal","blocked","diagonal","path","outer","cleared","late"} do replay(mode,hz) end
end
print("Placement checks",checks)
