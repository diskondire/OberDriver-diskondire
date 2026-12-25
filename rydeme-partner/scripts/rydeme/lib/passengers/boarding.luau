--!strict
-- Getting in. Sent to a seat across the cab the game walks through the driver's door and pulls the player out:
-- the fare walks round first.

local Cabs = require("rydeme/vehicles/cabs")
local U = require("rydeme/core/util")
local Text = require("rydeme/ui/text")
local Line = require("rydeme/ui/line")
local Walk = require("rydeme/passengers/walk")
local Doors = require("rydeme/locations/doors")
local call, log, distance, position = U.call, U.log, U.distance, U.position

local M = {}

type Point = { x: number, y: number, z: number }
type Leg = { f: number, r: number }
type Way = { name: string, legs: { Leg }, length: number, shut: boolean }
type Around = { cab: string, to: number, door: number, legs: { Leg }, at: number, t: number, limit: number, goal: Point, name: string,
    tried: { [string]: boolean } }

local walks: { [string]: Around } = {}
local LEG_DONE, LEG_SECONDS = 1.2, 4
local GAP, OUT = 0.8, 0.95
-- Without the model's box: a saloon.
local LENGTH, WIDTH = 2.4, 0.95
local SHIFTED = 0.7

local ROLLS, STANDS = 1.0, 0.3
local rolls = false
function M.stop_line(wanted: boolean, v: number)
    rolls = if rolls then v > STANDS else v >= ROLLS
    if wanted and rolls then
        Line.set("stop", Text.get(Text.STOP_VEHICLE))
    else
        Line.off("stop")
    end
end

-- Held by the cab from the animation onto the seat on, door still open (asked with 1, 0, 1 as the game's scripts
-- do), well before IS_PED_SITTING_IN_VEHICLE.
function M.on_seat(ped: string, cab: string): boolean
    local ok, yes = call("PED::IS_PED_IN_VEHICLE", "h,h,b,b,b->b", ped, cab, true, false, true)
    return ok and yes == true
end

local function size(cab: string): (number, number, number, number)
    local model = U.model_of(cab)
    local box = if model ~= nil then Doors.dimensions(model) else nil
    if type(box) ~= "table" or #box < 6 or box[5] - box[2] < 1 then
        return LENGTH, LENGTH, WIDTH, -0.5
    end
    return box[5], -box[2], (box[4] - box[1]) / 2, box[3]
end

local function seen_from(cab: string, p: Point): Leg?
    local c = position(cab)
    local ok, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", cab)
    if c == nil or not ok or type(fx) ~= "number" or type(fy) ~= "number" then
        return nil
    end
    local dx, dy = p.x - c.x, p.y - c.y
    return { f = dx * fx + dy * fy, r = dx * fy - dy * fx }
end

local function in_world(cab: string, leg: Leg, up: number?): Point?
    return Doors.offset(cab, leg.r, leg.f, up or 0)
end

function M.side_of(cab: string, fare: string): (string?, boolean)
    local p = position(fare)
    local at = if p ~= nil then seen_from(cab, p :: Point) else nil
    if at == nil then
        return nil, false
    end
    local _, _, half = size(cab)
    return if at.r < 0 then "left" else "right", math.abs(at.r) > half * 0.6
end

M.seen_from = seen_from

-- Score and walk the same vehicle-relative legs. Opposite-side passengers
-- go around the rear, keeping the driver's door out of the entry path.
type DoorPlan = {goal: Leg, near: Leg, far: Leg, half: number, front: boolean, precise: boolean}
function M.groupDoor(cab: string, seat: number): DoorPlan
    local _,back,half = size(cab)
    local sign = if Cabs.side_of_seat(cab,seat)=="left" then -1 else 1
    local side,rear = sign*(half+OUT),-back-1.35
    local reach = if seat==0 then Cabs.frontReach(cab) else nil
    local forward = Cabs.doorOffset(cab,seat)
    -- A rear entry close to the centre pillar still needs a goal inside
    -- the rear zone even if the walk finishes half a metre short.
    if seat~=0 then forward=math.min(forward,-0.60) end
    -- Keep the crossing leg clear of the body. Line up with the real
    -- front entry on the last leg, bounded outside the vehicle footprint.
    local goal = if reach then {r=math.clamp(reach,half+0.45,half+1.1), f=math.max(0.6,forward)}
        else {r=side,f=forward}
    return {goal=goal,near={r=-side,f=rear},far={r=side,f=rear},
        half=half,front=seat==0,precise=reach~=nil}
end

local function atDoor(at: Leg, door: DoorPlan): boolean
    local lateral = if door.goal.r<0 then -at.r else at.r
    if lateral<=door.half*0.6 or lateral>=door.half+2.2 then return false end
    if door.precise then
        return at.f>0 and math.abs(at.f-door.goal.f)<0.60 and math.abs(at.r-door.goal.r)<0.75
    end
    return (if door.front then at.f>0 else at.f < -0.05) and math.abs(at.f-door.goal.f)<1.05
end

local function corners(from: Leg, door: DoorPlan): (Leg?,Leg?)
    if from.r*door.far.r>=0 then return nil,nil end
    return if from.f>door.far.f then door.near else nil,door.far
end

local function metres(a: Leg, b: Leg): number
    return math.sqrt((a.r-b.r)^2+(a.f-b.f)^2)
end

function M.groupDistance(from: Leg, door: DoorPlan): number
    if atDoor(from,door) then return 0 end
    local near,far=corners(from,door)
    if not far then return metres(from,door.goal) end
    local around=if near then metres(from,near)+metres(near,far) else metres(from,far)
    return around+metres(far,door.goal)
end

function M.groupRoute(cab: string, fare: string, seat: number): {Point}?
    local p = position(fare)
    local from = if p then seen_from(cab,p) else nil
    if not from or not table.find(Cabs.indices(cab),seat) then return nil end
    local plan=M.groupDoor(cab,seat)
    local near,far=corners(from,plan)
    local path: {Point} = {}
    if near then
        local q=in_world(cab,near)
        if not q then return nil end
        table.insert(path,q)
    end
    if far then
        local q=in_world(cab,far)
        if not q then return nil end
        table.insert(path,q)
    end
    local goal=in_world(cab,plan.goal)
    if not goal then return nil end
    table.insert(path,goal)
    return path
end

function M.atDoor(cab: string, fare: string, seat: number): boolean
    local p = position(fare)
    local at = if p then seen_from(cab,p) else nil
    return at~=nil and atDoor(at,M.groupDoor(cab,seat))
end

function M.beside(cab: string, side: string, seat: number?): Point?
    local _, _, half = size(cab)
    return in_world(cab, { f = if seat then Cabs.doorOffset(cab,seat) else 0, r = (if side == "right" then 1 else -1) * (half + 0.85) })
end

function M.near(cab: string, fare: string): Point?
    local p = position(fare)
    local at = if p ~= nil then seen_from(cab, p :: Point) else nil
    if at == nil then
        return nil
    end
    local front, back, half = size(cab)
    return in_world(cab, { f = math.clamp(at.f, -back - GAP, front + GAP), r = (if at.r < 0 then -1 else 1) * (half + OUT) })
end

-- The game's line test at knee and chest height; unknown counts as free.
local WHAT = 1 + 2 + 16 -- map, vehicles, objects; no people
local KNEE, CHEST = 0.45, 1.1
local function shut(cab: string, a: Leg, b: Leg, floor: number): boolean
    for _, up in { floor + KNEE, floor + CHEST } do
        local p, q = in_world(cab, a, up), in_world(cab, b, up)
        if p ~= nil and q ~= nil then
            local ok, id = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", p.x, p.y, p.z,
                q.x, q.y, q.z, WHAT, cab, 4)
            if ok and type(id) == "number" and id ~= 0 then
                local hit = buffer.create(16)
                local okr, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->i32", id, hit, buffer.create(16),
                    buffer.create(16), buffer.create(16), false)
                if okr and state == 2 and buffer.readi32(hit, 0) ~= 0 then
                    return true
                end
            end
        end
    end
    return false
end

local function ways(cab: string, from: Leg, to: number, door: number, tried: { [string]: boolean }): { Way }
    local front, back, half, floor = size(cab)
    local out = half + OUT
    local list: { Way } = {}
    for _, sign in { 1, -1 } do
        local name = if sign > 0 then "front" else "back"
        if tried[name] then
            continue
        end
        local long = if sign > 0 then front else back
        local f = sign * (long + GAP)
        local legs: { Leg } = {}
        if from.f * sign < long then
            table.insert(legs, { f = f, r = -to * out })
        end
        table.insert(legs, { f = f, r = to * out })
        table.insert(legs, { f = door, r = to * out })
        local w: Way = { name = name, legs = legs, length = 0, shut = false }
        local a = from
        for _, b in legs do
            w.length += math.sqrt((b.f - a.f) ^ 2 + (b.r - a.r) ^ 2)
            w.shut = w.shut or shut(cab, a, b, floor)
            a = b
        end
        local wide = sign * 0.35
        w.shut = w.shut or shut(cab, { f = f + wide, r = -out }, { f = f + wide, r = out }, floor)
        table.insert(list, w)
    end
    table.sort(list, function(a: Way, b: Way): boolean
        if a.shut ~= b.shut then
            return b.shut
        end
        return a.length < b.length
    end)
    return list
end

local function give_leg(fare: string, w: Around): boolean
    local goal = in_world(w.cab, w.legs[w.at])
    local p = position(fare)
    if goal == nil or p == nil then
        return false
    end
    w.goal, w.t, w.limit = goal :: Point, 0, LEG_SECONDS + distance(p :: Point, goal :: Point)
    return Walk.straight(fare, goal :: Point, math.floor((w.limit + 2) * 1000))
end

local function set_out(fare: string, cab: string, to: number, door: number, tried: { [string]: boolean }): boolean
    local p = position(fare)
    local from = if p ~= nil then seen_from(cab, p :: Point) else nil
    if from == nil then
        return false
    end
    local list = ways(cab, from :: Leg, to, door, tried)
    local w = list[1]
    local said = {}
    for _, o in list do
        table.insert(said, string.format("%s %.0f m%s", o.name, o.length, if o.shut then " shut" else ""))
    end
    log("round the cab: " .. (if #said > 0 then table.concat(said, ", ") else "no way left"))
    if w == nil or w.shut then
        return false
    end
    tried[w.name] = true
    local a: Around = { cab = cab, to = to, door = door, legs = w.legs, at = 1, t = 0, limit = 0, goal = p :: Point, name = w.name, tried = tried }
    walks[fare] = a
    return give_leg(fare, a)
end

function M.around(fare: string, cab: string, side: string, seat: number): boolean
    walks[fare] = nil
    return set_out(fare, cab, if side == "right" then 1 else -1, Cabs.doorOffset(cab,seat), {})
end

-- The go-straight task outlives a later enter task: cleared before they get in.
local function clear(fare: string)
    call("TASK::CLEAR_PED_TASKS", "h,b->", fare, false)
end

function M.tick(fare: string, dt: number): string
    local w = walks[fare]
    if w == nil then
        return "there"
    end
    w.t += dt
    local p = position(fare)
    local goal = in_world(w.cab, w.legs[w.at])
    if p == nil or goal == nil then
        return "walking"
    end
    if distance(p :: Point, goal :: Point) < LEG_DONE then
        w.at += 1
        if w.at > #w.legs then
            walks[fare] = nil
            clear(fare)
            return "there"
        end
        give_leg(fare, w)
    elseif w.t > w.limit then
        log(string.format("caught at the cab's %s, %.1f m short", w.name, distance(p :: Point, goal :: Point)))
        walks[fare] = nil
        if not set_out(fare, w.cab, w.to, w.door, w.tried) then
            clear(fare)
            return "stuck"
        end
    elseif distance(w.goal, goal :: Point) > SHIFTED then
        give_leg(fare, w)
    end
    return "walking"
end

function M.forget(fare: string, silent: boolean?)
    if walks[fare] ~= nil then
        walks[fare] = nil
        if not silent then clear(fare) end
    end
end

function M.forget_world()
    table.clear(walks)
end

return M
