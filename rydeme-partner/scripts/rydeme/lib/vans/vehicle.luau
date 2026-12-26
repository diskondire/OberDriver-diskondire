local P=require("rydeme/vans/plan")
local N={calls=0}
function N.call(name,sig,...)
    N.calls+=1
    return vise.native.call(name,sig,...)
end
local call=N.call
function N.exists(h)
    return vise.native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST","h->b",h)==true
end
function N.model(h)
    return call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
end
local function point(x,y,z)
    assert(math.abs(x)<30000 and math.abs(y)<30000 and math.abs(z)<3000,"bad_coordinates")
    return {x=x,y=y,z=z}
end
function N.pos(h)
    return point(call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true))
end
function N.offset(h,x,y,z)
    return point(call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",h,x,y,z))
end
function N.xyz(a)
    return string.format("%.2f,%.2f,%.2f",a.x,a.y,a.z)
end
function N.occupant(v,s)
    local h=call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",v,s)
    assert(type(h)=="string" and #h==16,"seat_read_failed")
    return if vise.native.handle_valid(h) then h else nil
end
function N.free(v,s)
    return call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",v,s)==true
end
function N.speed(v)
    local speed=call("ENTITY::GET_ENTITY_SPEED","h->f32",v)
    assert(speed>=0 and speed<150,"speed_read_failed")
    return speed
end
function N.parked(v)
    return N.speed(v)<=0.25 and call("VEHICLE::IS_VEHICLE_ON_ALL_WHEELS","h->b",v)==true
end
function N.vehicle(previous)
    local d=call("PLAYER::PLAYER_PED_ID","->h")
    assert(N.exists(d) and call("PED::IS_PED_DEAD_OR_DYING","h,b->b",d,true)==false,"driver_lost")
    local v=call("PED::GET_VEHICLE_PED_IS_USING","h,b->h",d,false)
    assert(N.exists(v) and N.occupant(v,-1)==d,"driver_required")
    local model=N.model(v)
    assert(P.vehicles[model],"unsupported_vehicle")
    if previous then
        assert(v==previous.v and model==previous.model and d==previous.d,"vehicle_or_driver_changed")
    end
    assert(call("ENTITY::IS_ENTITY_DEAD","h->b",v)==false,"vehicle_destroyed")
    return v,d,model
end
function N.counts(v,model)
    local max=call("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS","h->i32",v)
    local seats=call("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS","u64->i32",model)
    local available=call("VEHICLE::_GET_NUM_AVAILABLE_VEHICLE_SEATS","h,b->i32",v,true)
    local doors=call("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS","h->i32",v)
    local layout=call("VEHICLE::GET_VEHICLE_LAYOUT_HASH","h->u32",v)
    return string.format("max=%d modelSeats=%d available=%d doors=%d layout=%08X",max,seats,available,doors,layout),
        max,seats,doors
end
function N.census(previous,log)
    local v,d,model=N.vehicle(previous)
    assert(N.parked(v),"park_level_and_stop")
    local counts,max,seats,doors=N.counts(v,model)
    log("counts","vehicle="..P.vehicles[model].." model="..model.." "..counts)
    assert(max>0 and max<=16 and seats>=2 and seats<=17 and doors>=1 and doors<=16,"counts_out_of_bounds")
    local map,empty={},true
    local limit=math.min(max,seats-1)
    for s=0,limit-1 do
        local warp=call("VEHICLE::IS_SEAT_WARP_ONLY","h,i32->b",v,s)
        local free=N.free(v,s) and not N.occupant(v,s)
        assert(type(warp)=="boolean","missing_warp_flag")
        map[s]=if not free then "O" elseif warp then "W" else "F"
        if not free then empty=false end
    end
    local code=table.concat(map,"",0,limit-1)
    log("census","map="..code.." limit="..limit)
    if previous then
        assert(previous.counts==counts and previous.code==code,"census_changed")
    end
    assert(empty,"empty_vehicle_required")
    assert(max==seats-1,"count_disagreement_hold")
    return {v=v,d=d,model=model,counts=counts,code=code,map=map,limit=limit,doors=doors}
end

-- Both counts may include positions unrelated to actual entrances. Observe motion only.
function N.doors(c,t,log)
    for index=0,c.base.doors-1 do
        local angle=call("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO","h,i32->f32",c.base.v,index)
        local open=angle>0.05
        if c.doorState[index]~=open then
            log("panel",string.format("index=%d ratio=%.3f open=%s initial=%s",index,angle,tostring(open),
                tostring(c.doorState[index]==nil)))
            c.doorState[index]=open
        end
    end
end
function N.portal(p,v,s)
    local ok,q=pcall(function()
        return point(call("VEHICLE::_GET_ENTRY_POINT_POSITION","h,h,i32->v3",p,v,s))
    end)
    if not ok then return "unknown" end
    local a=N.pos(v)
    local dist=P.distance(q,a)
    return if dist<0.5 or dist>12 or math.abs(q.z-a.z)>3 then "implausible" else N.xyz(q)
end

-- Pre-plan distinct on-pavement points, alongside the parked vehicle.
function N.staging(base,o,n)
    local lo,hi=buffer.create(16),buffer.create(16)
    call("MISC::GET_MODEL_DIMENSIONS","u64,buf,buf->",base.model,lo,hi)
    local width=math.max(math.abs(buffer.readf32(lo,0)),math.abs(buffer.readf32(hi,0)))
    assert(width>=0.65 and width<=3,"vehicle_width")
    local planned={}
    local function separated(q)
        for _,other in planned do if P.distance(q,other)<1.45 then return false end end
        return true
    end
    local function attempt(side,y,extra)
        local aim=N.offset(base.v,side*(width+extra),y,0)
        local out=buffer.create(16)
        if call("PATH::GET_SAFE_COORD_FOR_PED","v3,b,buf,i32->b",aim.x,aim.y,aim.z,true,out,13)~=true then return end
        local q=point(buffer.readf32(out,0),buffer.readf32(out,4),buffer.readf32(out,8))
        if math.abs(q.z-aim.z)>1.6 or P.distance(q,aim)>1.25 or not separated(q) then return end
        if call("PATH::IS_POINT_ON_ROAD","v3->b",q.x,q.y,q.z)==false then return q end
    end
    for i=1,n do
        local side=P.side(o,i)
        local index=if o.side==3 then math.ceil(i/2) else i
        local y=(if index%2==0 then 1 else -1)*math.floor(index/2)*1.95
        local q=attempt(side,y,2.75) or attempt(side,y,3.9) or attempt(side,y+0.65,2.4)
        assert(q,"no_safe_pavement_"..i)
        planned[i]=q
    end
    return planned
end
return N
