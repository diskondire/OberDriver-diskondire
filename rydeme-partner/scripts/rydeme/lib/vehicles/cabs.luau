--!strict
-- The car the player drives as a cab: which ones RydeME Partner refuses, which seats fares can reach.

local M = {}

local function native(name: string, sig: string, ...: any): (boolean, any)
    return pcall(vise.native.call, name, sig, ...)
end

-- A van's cargo bench: no way in on foot, the enter task puts the ped there with the door left open.
-- The engine marks the pillion as warp-only even on a two-person motorcycle.
-- Require an explicit native result. Missing data never enables an extra seat.
local function access(veh: string, index: number, class: number?, seats: number?): (boolean, boolean, any)
    local ok, warp = native("VEHICLE::IS_SEAT_WARP_ONLY", "h,i32->b", veh, index)
    if not ok or type(warp)~="boolean" then return false,false,"error" end
    if not warp then return true,false,false end
    if index==0 and seats==1 and class==8 then
        local got,model=native("ENTITY::GET_ENTITY_MODEL","h->u64",veh)
        if got then
            local valid,bike=native("VEHICLE::IS_THIS_MODEL_A_BIKE","u64->b",model)
            if valid and bike==true then return true,true,true end
        end
    end
    return false,false,true
end

local function vacant(veh: string, index: number, pillion: boolean): (boolean, string)
    local ok,free=native("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",veh,index)
    if not ok or free~=true then return false,if ok and free==false then "occupied" else "free-check-error" end
    if pillion then
        local read,who=native("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",veh,0)
        if not read or type(who)~="string" then return false,"occupant-error" end
        local valid,present=pcall(vise.native.handle_valid,who)
        if not valid or present~=false then return false,"occupied-or-unknown" end
    end
    return true,"empty"
end

-- Passenger seats (seats 0..n-1), nil when the game does not say. A seat a vehicle lacks reads as free.
function M.seats(veh: string): number?
    local ok, n = native("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS", "h->i32", veh)
    return if ok and type(n) == "number" and n >= 0 and n <= 16 then n else nil
end

function M.is_bike(veh: string): boolean
    local okm, model = native("ENTITY::GET_ENTITY_MODEL", "h->u64", veh)
    if not okm then
        return false
    end
    local okb, bike = native("VEHICLE::IS_THIS_MODEL_A_BIKE", "u64->b", model)
    local okq, quad = native("VEHICLE::IS_THIS_MODEL_A_QUADBIKE", "u64->b", model)
    return (okb and bike == true) or (okq and quad == true)
end

-- Classes RydeME Partner refuses, as GET_VEHICLE_CLASS gives them: 18 emergency (police, FBI, ambulance, fire), 19 military.
M.BLOCKED_CLASSES = { [18] = "emergency", [19] = "military" } :: { [number]: string }
local NOT_ROAD = { "VEHICLE::IS_THIS_MODEL_A_BOAT", "VEHICLE::_IS_THIS_MODEL_A_JETSKI", "VEHICLE::IS_THIS_MODEL_A_HELI",
    "VEHICLE::IS_THIS_MODEL_A_PLANE", "VEHICLE::IS_THIS_MODEL_A_TRAIN" }

-- Based on Ober Driver 0.6.0 seat/door probes (c) 2026 armaku, MIT.
-- Cache structural reads for one vehicle only. Occupancy is always live.
local U=require("rydeme/core/util")
local H=require("vise_helpers")
local Doors=require("rydeme/locations/doors")
local cache:any=nil
local normal={0,1,2}
local alternate={0,6,5}
local seatBones={0xA5E7C55C,0x0DB45630,0x8C981385}
local function bone(veh:string, hash:number):boolean
    local ok,id=native("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME","h,u32->i32",veh,hash)
    return ok and type(id)=="number" and id>=0 and id<65536
end

local function geometry(veh:string,model:string,class:number,seats:number,doors:number):any
    if class==8 or class==13 then cache=nil return nil end
    local last=cache
    if last and last.veh==veh and last.model==model and last.class==class and last.count==seats
        and last.doors==doors and U.clock>=last.at and U.clock-last.at<1 then return last.result end
    cache={veh=veh,model=model,class=class,count=seats,doors=doors,at=U.clock}
    local ok,total=native("VEHICLE::_GET_NUM_AVAILABLE_VEHICLE_SEATS","h,b->i32",veh,true)
    if not ok or type(total)~="number" or total<0 or total>16 then return nil end
    local got,layout=native("VEHICLE::GET_VEHICLE_LAYOUT_HASH","h->u32",veh)
    local ids=if got and type(layout)=="number" and bit32.band(layout,0xFFFFFFFF)==0xA3F915B9 then alternate else normal
    local result:any={ids=ids,side={},ahead={},capacity=math.min(seats,math.max(0,total-1))}
    cache.result=result
    if total<2 or seats==0 then return result end
    local ped,at=H.player_ped(),U.position(veh)
    local read,fx,fy=pcall(vise.native.call,"ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",veh)
    if not ped or not at or not read or type(fx)~="number" or type(fy)~="number" then
        cache.result=nil
        return nil
    end
    local box=Doors.dimensions(model)
    for i,index in ids do
        if i>1 and (total<4 or seats<3 or doors<=4 or (class==12 and seats<=3)) then continue end
        if not bone(veh,seatBones[i]) then continue end
        local found,x,y,z=pcall(vise.native.call,"VEHICLE::_GET_ENTRY_POINT_POSITION","h,h,i32->v3",ped,veh,index)
        if not found or type(x)~="number" or type(y)~="number" or type(z)~="number"
            or (x==0 and y==0 and z==0) or math.abs(z-at.z)>3 then continue end
        local dx,dy=x-at.x,y-at.y
        local ahead,right=dx*fx+dy*fy,dx*fy-dy*fx
        if math.abs(right)<0.5 or math.abs(right)>4 or math.abs(ahead)>8 then continue end
        if box and box[5]>box[2] and (ahead<box[2]-0.2 or ahead>box[5]+0.2) then continue end
        local door=if index==0 then 0x98303B0F elseif right<0 then 0xE179BCEE else 0x41628D75
        if bone(veh,door) and (index~=0 or right>0) then
            result.side[index]=if right<0 then "left" else "right"
            result.ahead[index]=ahead
            if index==0 and ahead>0 then result.frontReach=right end
        end
    end
    return result
end

local function seatAccess(veh:string,index:number,class:number?,seats:number?,geo:any):(boolean,boolean,any)
    local valid,pillion,warp=access(veh,index,class,seats)
    if not geo then return valid,pillion,warp end
    -- Never expand warp-only access for cargo vans. Open cars need a verified door and seat.
    return geo.side[index]~=nil and (valid or (warp==true and class~=12)),false,warp
end

-- Reuse the verified entry position in vehicle space, even if the cab moves.
function M.doorOffset(veh:string,seat:number):number
    local c=cache
    local f=c and c.veh==veh and c.result and c.result.ahead[seat]
    if f and (if seat==0 then f>0 else f<0) then return f end
    return if seat==0 then 1.05 else -1.1
end

-- Lateral distance from the vehicle centre to the verified passenger entry.
function M.frontReach(veh:string):number?
    local c=cache
    if c and c.veh==veh and c.result then return c.result.frontReach end
    return nil
end

function M.indices(veh:string):{number}
    local c=cache
    if c and c.veh==veh and c.result then return c.result.ids end
    return normal
end

local lastBike, lastSample = "", -100
vise.log("[RydeBike D2] motorcycle seat fix loaded")
function M.inspect(veh: string): any
    local okm, model = native("ENTITY::GET_ENTITY_MODEL", "h->u64", veh)
    local okc, class = native("VEHICLE::GET_VEHICLE_CLASS", "h->i32", veh)
    local okd, doors = native("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS", "h->i32", veh)
    local okl, law = native("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", "h->b", veh)
    local okx, dead = native("ENTITY::IS_ENTITY_DEAD", "h->b", veh)
    local seats = M.seats(veh)
    if not (okm and type(model) == "string" and okc and type(class) == "number"
        and okd and type(doors) == "number" and okl and type(law) == "boolean"
        and okx and type(dead) == "boolean" and seats ~= nil) then
        return { reason = "Vehicle data unavailable" }
    end
    local bike = M.is_bike(veh)
    local v: any = { model = model, class = class, doors = doors, seats = seats, bike = bike, free = 0, usable = 0 }
    if dead then v.reason = "Vehicle destroyed"
    elseif law or M.BLOCKED_CLASSES[class] then v.reason = "Restricted vehicle"
    else
        for _, name in NOT_ROAD do
            local ok, yes = native(name, "u64->b", model)
            if ok and yes then v.reason = "Road vehicles only" break end
        end
    end
    if v.reason then return v end
    local sample=false
    local warpResult, freeResult="skipped","skipped"
    if bike or class==8 then
        local now=vise.time.clock()
        if lastBike~=veh or now-lastSample>=5 then
            lastBike,lastSample,sample=veh,now,true
        end
    end
    if bike then cache=nil end
    local geo=if bike then nil else geometry(veh,model,class,seats,doors)
    local ids=if geo then geo.ids else normal
    for i=1,seats do
        local index=ids[i] or i-1
        if i>3 then
            -- Extra capacity counts toward XL only, never toward a booking seat.
            if not bike and not table.find(ids,i-1) and access(veh,i-1,class,seats) then v.usable+=1 end
            continue
        end
        local allowed,pillion,warp=seatAccess(veh,index,class,seats,geo)
        if sample and index==0 then warpResult=tostring(warp) end
        if allowed then
            v.usable += 1
            if index == 0 or (doors > 4 and not bike and (class~=12 or seats>3)) then
                local free,state=vacant(veh,index,pillion)
                if sample and index==0 then freeResult=state end
                if free then v.free += 1 end
                if pillion then v.pillion=true end
            end
        end
    end
    if geo then v.usable=math.min(v.usable,geo.capacity) end
    if sample then
        vise.log(string.format("[RydeBike D2] model=%s class=%s bike=%s passengers=%s seat=0 warpOnly=%s state=%s usable=%s available=%s",
            tostring(model),tostring(class),tostring(bike),tostring(seats),warpResult,freeResult,tostring(v.usable),tostring(v.free)))
    end
    return v
end

-- Seats fares could not reach, per model, for this session (kept across game starts until 12-18): a coupe's rear
-- seats read as there and free (its passenger count read 5), yet nobody gets to them. A seat counts after two misses
-- and is forgiven when a fare sits in it.
local misses: { [string]: { [string]: number } } = {}
pcall(vise.storage.remove, "ober_seat_misses")
local entering: { [string]: number } = {}

local function model_key(veh: string): string?
    local ok, model = native("ENTITY::GET_ENTITY_MODEL", "h->u64", veh)
    return if ok then tostring(model) else nil
end

local function unreachable(model: string?, seat: number): boolean
    local m = if model ~= nil then misses[model] else nil
    return m ~= nil and (m[tostring(seat)] or 0) >= 2
end

-- The free seats a fare can try, in `order` (their side's rear seat first, the front seat last). Seats past the
-- passenger count and seats fares never reach in this model are left out (all of them if nothing else is left).
-- Doors count bonnet and boot (a coupe reads 4): with 4 or fewer the rear is reached only through the front door,
-- so only the front seat is offered. Vans with CARGO_SEATS or fewer too: their rear seats sit in the load space, often
-- without a door on the fare's side; with more it is a people carrier (a van taxi), whose fares sit in the rear.
local CLASS_VAN, CARGO_SEATS = 12, 3
local function two_door(veh: string): boolean
    local okd, doors = native("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS", "h->i32", veh)
    return okd and type(doors) == "number" and doors <= 4
end

-- The side of the cab a fare gets in on for a seat: 0 front right, 1 rear left, 2 rear right; a two-door has only the
-- front right door for them. Verified entry geometry takes precedence.
function M.side_of_seat(veh: string, seat: number): string?
    local c=cache
    if c and c.veh==veh and c.result then return c.result.side[seat] end
    if seat < 0 or seat > 2 then
        return nil
    end
    return if seat == 1 and not two_door(veh) then "left" else "right"
end

function M.free_seats(veh: string, order: { number }, strict: boolean?): { number }
    local seats = M.seats(veh)
    local model = model_key(veh)
    local okc, class = native("VEHICLE::GET_VEHICLE_CLASS", "h->i32", veh)
    local cargo = okc and class == CLASS_VAN and (seats or 0) <= CARGO_SEATS
    local okd,doors=native("VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS","h->i32",veh)
    if not model or not seats or not okc or not okd or type(doors)~="number" or type(class)~="number" then return {} end
    local geo=geometry(veh,model,class,seats,doors)
    if doors<=4 or cargo then
        order = { 0 }
    end
    local out, skipped = {}, {}
    for _, logical in order do
        local s=if geo then geo.ids[logical+1] else logical
        if s and s>=0 and (geo or s<seats) then
            local allowed,pillion=seatAccess(veh,s,class,seats,geo)
            if allowed and vacant(veh,s,pillion) then
                table.insert(if unreachable(model, s) then skipped else out, s)
            end
        end
    end
    return if strict or #out > 0 then out else skipped
end

-- The seat a fare was sent to; then whether they got stuck or sat down.
function M.entering(veh: string, seat: number)
    entering[veh] = seat
end

-- `count` 2: the fare stood at the car and could not get in, which rules the seat out at once.
function M.stuck(veh: string, count: number?)
    local model, seat = model_key(veh), entering[veh]
    if model == nil or seat == nil then
        return
    end
    local m = misses[model] or {}
    m[tostring(seat)] = (m[tostring(seat)] or 0) + (count or 1)
    misses[model] = m
end

function M.seated(veh: string)
    local model, seat = model_key(veh), entering[veh]
    local m = if model ~= nil then misses[model] else nil
    if m ~= nil and seat ~= nil then
        m[tostring(seat)] = nil
    end
end

function M.forget_world()
    table.clear(entering)
    cache = nil
end

return M
