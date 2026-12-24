--!strict
-- Per-job passenger choices, waiting transitions and seated phone scenario.
-- Fare and Walk remain the owners of the underlying animation and movement tasks.
local Pick = require("rydeme/locations/pick")
local Cabs = require("rydeme/vehicles/cabs")
local Board = require("rydeme/passengers/boarding")
local Fare = require("rydeme/passengers/fare")
local Walk = require("rydeme/passengers/walk")
local Marks = require("rydeme/locations/marks")
local Voice = require("rydeme/passengers/voice")
local Spot = require("rydeme/locations/spot")
local Seat = require("rydeme/vehicles/seat")
local U = require("rydeme/core/util")
local call, log, exists = U.call, U.log, U.exists
local position, distance, speed = U.position, U.distance, U.speed
local M = {}
type Point = { x: number, y: number, z: number }
type Place = Pick.Place
export type Job = {
    party: any?, reduced: boolean?, tracker: string?, ordinal: number?, excludeModel: string?, otherModel: string?, sibling: string?,
    boardingAt: number?, nextLookup: number?, spawnQueuedAt: number?, spawnChecks: number?, firstCheckMs: number?,
    via: Place?, via3: Place?, first: string?, firstSeat: number?, third: string?, confirmed: number?, current: number?, both: boolean?,
    probe: number?, missing: number?, verifyAt: number?,
    record: any,
    info: any?,
    boarded: boolean?,
    route_m: number?,
    ticket: any,
    phase: string,
    cab: string,
    pickup: Place,
    spot: Point?,
    spawn_at: Point?,
    spotReached: boolean?,
    spotWalk: { Point }?,
    spot_cand: Point?,
    spot_ask: number?,
    door_cand: Point?,
    door_ask: number?,
    door_done: boolean?,
    spot_cleared: string?,
    door_cleared: string?,
    door_at: Point?,
    variant: string?,
    spawn_decided: boolean?,
    spawnPrepared: boolean?,
    porch: boolean?,
    on_phone: boolean?,
    phone_away: boolean?,
    phone_ride: boolean?,
    phone_out: boolean?,
    phone_over: boolean?,
    phone_at: number?,
    phone_look: number?,
    keeps_phone: boolean?,
    phone_kept: boolean?,
    kept_gone: number?,
    rolled: number?,
    stood: number?,
    stand_warned: boolean?,
    loose: boolean?,
    loose_at: number?,
    from_door: boolean?,
    walking: boolean,
    meeting: Point?,
    meet_aim: number?,
    unwaiting: boolean?,
    unwait_at: number?,
    hails: boolean?,
    hailed: boolean?,
    hailed_at: number?,
    noticed: boolean?,
    door_after: Point?,
    yard_after: Pick.Yard?,
    home_after: boolean?,
    no_way_after: boolean?,
    shown: boolean?,
    walk_planned: boolean?,
    spot_said: boolean?,
    dest: Place?,
    fare: string?,
    model: string?,
    source: string?,
    before: { [string]: boolean }?,
    choice: Pick.Choice?,
    wish: number?,
    band_lo: number?,
    band_hi: number?,
    dest_tries: number?,
    dest_marked: boolean?,
    dest_retry_at: number?,
    doors_at: number?,
    seated_at: number?,
    danger_t: number?,
    nobody_said: boolean,
    timer: number,
    tries: number,
    held_at: number?,
    waiting_said: boolean,
    unseated: number,
    seats: { number }?,
    closest: number,
    stuck: number,
    beside: number?,
    pillion: string?, placed: boolean?,
    on_seat: number?,
    side: string?,
    around: number?,
    round: number?,
    no_way: boolean?,
    stood_at: Point?,
    still: number?,
    seat: number?,
    approach: boolean?,
    approached: boolean?,
}
-- Phone states that play well on a seated fare; cars only (on a motorbike the game takes none). A fare with
-- a phone in hand does not move to the radio, so the phone gets its part of the ride and no more.
local PHONE_SHARE, PHONE_LOOKS, PHONE_STOP = 0.5, { 0, 15, 6, 1, 17 }, 80
-- No phone on a ride expected shorter than this; else out at this share of its expected seconds of driving,
-- unless the stop is within PHONE_ROOM by then.
local PHONE_MIN_RIDE, PHONE_FROM, PHONE_TO, PHONE_ROOM = 60, 0.5, 0.7, 300
-- Share of phone fares who keep it and get in with it: such a phone is theirs, nothing is asked of it. Once the
-- game reports none for PHONE_GONE s the ride's plan holds again, PHONE_PAUSE s of driving later at the earliest.
local PHONE_KEEP, PHONE_GONE, PHONE_PAUSE = 0.5, 2, 20
-- The session's pace (route metres over seconds of driving) estimates a ride's time, weighed against PACE_START
-- as if PACE_PRIOR seconds had been driven at it.
local PACE_START, PACE_PRIOR, PACE_MIN, PACE_MAX = 20, 120, 10, 30
local pace_m, pace_s = 0, 0
local UPPER_FLOOR = Spot.UPPER_FLOOR
local HAIL_SHARE = 0.5
local SPOT_LEFT = 4
M.STOPPED = 1.0 -- m/s
M.MEET_RANGE = 25

function M.choose(j: Job)
    j.hails = math.random() < HAIL_SHARE
    j.phone_ride = math.random() < PHONE_SHARE
    j.keeps_phone = math.random() < PHONE_KEEP
end

function M.phone_off(j: Job)
    if j.phone_out and j.fare ~= nil and exists(j.fare) then
        call("MOBILE::_DESTROY_MOBILE_PHONE_FOR_PED", "h,b,b->", j.fare, false, false)
        log("the fare puts the phone away")
    end
    j.phone_out, j.phone_over = false, true
end

local function pace(): number
    return math.clamp((PACE_START * PACE_PRIOR + pace_m) / (PACE_PRIOR + pace_s), PACE_MIN, PACE_MAX)
end

local function has_phone(ped: string): (boolean, number)
    local ok, state = call("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", ped)
    local n = if ok and type(state) == "number" then state else -1
    return n >= 0 and n < 0x80000000, n
end

function M.ride_begins(j: Job)
    j.rolled, j.stood, j.stand_warned = 0, 0, nil
    if j.phone_kept and j.fare ~= nil then
        local _, state = has_phone(j.fare)
        log(string.format("the fare brought the phone from the kerb: the game reports phone state %d on the seat", state))
    end
    if not j.phone_ride or j.phone_over then
        return
    end
    local seconds = (j.route_m or 0) / pace()
    if Cabs.is_bike(j.cab) or seconds < PHONE_MIN_RIDE then
        j.phone_over = true
        log(string.format("no phone on this ride: about %.0f s at %.1f m/s%s", seconds, pace(), if seconds < PHONE_MIN_RIDE then "" else ", a motorbike"))
        return
    end
    j.phone_at = seconds * (PHONE_FROM + math.random() * (PHONE_TO - PHONE_FROM))
    j.phone_look = PHONE_LOOKS[math.random(#PHONE_LOOKS)]
    log(string.format("the phone's plan: a ride of about %.0f s at %.1f m/s, phone state %d after %.0f s of driving", seconds, pace(),
        j.phone_look :: number, j.phone_at :: number))
end

function M.phone_tick(j: Job, fare: string, dt: number, to_stop: number)
    if j.phone_kept then
        if has_phone(fare) then
            j.kept_gone = nil
            return
        end
        j.kept_gone = (j.kept_gone or 0) + dt
        if (j.kept_gone :: number) < PHONE_GONE then
            return
        end
        j.phone_kept = nil
        log(string.format("the phone the fare brought is away after %.0f s of driving", j.rolled or 0))
        if j.phone_at ~= nil then
            j.phone_at = math.max(j.phone_at :: number, (j.rolled or 0) + PHONE_PAUSE)
        end
    end
    if not j.phone_ride or j.phone_over then
        return
    end
    if to_stop < PHONE_STOP then
        M.phone_off(j)
        return
    end
    if j.phone_out or j.phone_at == nil or (j.rolled or 0) < (j.phone_at :: number) or Voice.busy() then
        return
    end
    if to_stop < PHONE_ROOM then
        j.phone_over = true
        log(string.format("no phone any more: %.0f m to the stop when its time came", to_stop))
        return
    end
    -- ped, unused, phone state, time (none), flag, phone model (default), flag
    call("MOBILE::_CREATE_MOBILE_PHONE_FOR_PED", "h,i32,i32,f32,b,u64,b->", fare, 0, j.phone_look :: number, -1.0, false, 0, false)
    j.phone_out = true
    log(string.format("the fare takes the phone out (state %d) after %.0f s of driving", j.phone_look :: number, j.rolled or 0))
end

function M.recordPace(j: Job)
    local route_m = j.route_m or j.ticket.meters
    local rolled = j.rolled or 0
    if rolled >= 10 then
        pace_m += route_m
        pace_s += rolled
        log(string.format("pace: %.1f km in %.0f s of driving, %.1f m/s; the session's %.1f m/s", route_m / 1000, rolled,
            route_m / rolled, pace()))
    end
end

-- Seen to its end once begun: dropped half-way, the fare would stand without a task.
function M.keeps(j: Job): boolean
    return j.on_phone == true and j.keeps_phone == true and not Cabs.is_bike(j.cab)
end

function M.unwait(j: Job, fare: string): boolean
    if M.keeps(j) then
        if not j.phone_kept then
            j.phone_kept = true
            log("the fare keeps the phone in the hand")
        end
        return true
    end
    j.unwait_at = U.clock
    j.unwaiting = not Fare.unwait(fare)
    return not j.unwaiting
end

function M.wait_on(j: Job, fare: string): string
    local how = Fare.wait(fare, j.phone_away or j.noticed)
    j.on_phone = how == Fare.ON_PHONE
    return how
end

function M.start(j: Job, ped: string, how: string): string
    local how_wait: string
    local spot = j.spot
    local born = position(ped)
    local up = if born ~= nil and spot ~= nil then born.z - (spot :: Point).z else 0
    if how == "spawned" and j.porch then
        how_wait = "at the door until the cab stops, " .. M.wait_on(j, ped)
    elseif how == "spawned" and (j.spawn_at ~= nil or up > UPPER_FLOOR) and spot ~= nil
        and Walk.start(ped, spot :: Point, 0.5, false, if up > UPPER_FLOOR then 1.0 else nil) then
        j.walking = true
        j.from_door = j.variant == "door"
        how_wait = if j.from_door then "comes out of the door"
            elseif j.spawn_at ~= nil then "walks to the spot"
            else string.format("walks down from %.1f m above the spot", up)
    else
        j.porch = false
        how_wait = M.wait_on(j, ped)
    end
    return how_wait
end

function M.waits_again(j: Job, fare: string, fp: Point, why: string)
    j.phase = "wait"
    j.around, j.approach, j.approached, j.round, j.no_way, j.still = nil, false, nil, nil, nil, 0
    Board.forget(fare)
    Walk.forget(fare)
    call("TASK::CLEAR_PED_TASKS", "h,b->", fare, false)
    Marks.target(Marks.STYLE_FARE, fp, fare, Marks.NAME_FARE)
    -- A slow roll should not send a rider back to the original pickup.
    local at,v=position(j.cab),speed(j.cab)
    if Seat.sits and at and v<3 and distance(at,fp)<M.MEET_RANGE
        and math.abs(at.z-fp.z)<UPPER_FLOOR then
        if v>=M.STOPPED and Walk.start(fare,at,3) then
            j.meeting,j.meet_aim=at,0
        end
        log("rolling pickup: stay by the cab and recheck seats")
        return
    end
    local back = distance(fp, j.spot :: Point)
    if back > SPOT_LEFT and Walk.start(fare, j.spot :: Point, 0.5) then
        j.walking = true
        j.from_door = false
        log(string.format("%s: the fare goes back to the spot, %.0f m", why, back))
    else
        log(string.format("%s: the fare waits again: %s", why, M.wait_on(j, fare)))
    end
end

return M
