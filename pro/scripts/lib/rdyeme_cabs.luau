--!strict
-- The car the player drives as a cab: which ones RydeME Partner refuses, which seats fares can reach.

local M = {}

local function native(name: string, sig: string, ...: any): (boolean, any)
    return pcall(vise.native.call, name, sig, ...)
end

-- A van's cargo bench: no way in on foot, the enter task puts the ped there with the door left open.
local function warp_only(veh: string, seat: number): boolean
    local ok, yes = native("VEHICLE::IS_SEAT_WARP_ONLY", "h,i32->b", veh, seat)
    return not ok or yes ~= false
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

-- One snapshot for the dashboard, offer and acceptance. The upstream boarder
-- only tries seats 0, 1, 2. A free seat farther back cannot justify a booking.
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
    for index = 0, (seats :: number) - 1 do
        if not warp_only(veh, index) then
            v.usable += 1
            if index == 0 or (index <= 2 and doors > 4 and not bike) then
                local ok, free = native("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", veh, index)
                if ok and free == true then v.free += 1 end
            end
        end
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
-- front right door for them.
function M.side_of_seat(veh: string, seat: number): string?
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
    if two_door(veh) then
        order = { 0 }
    elseif cargo and order[#order] == 0 then
        order = { 0, order[1], order[2] }
    end
    local out, skipped = {}, {}
    for _, s in order do
        if seats and s < seats and not warp_only(veh, s) then
            local ok, free = native("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", veh, s)
            if ok and free then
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

return M
