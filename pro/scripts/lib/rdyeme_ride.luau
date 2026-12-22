--!strict
local Profiles=require("rdyeme_profiles")
-- A shift and its rides: one fare after another, from the pickup to the stop.

local Party = require("rdyeme_party")
local Group = require("rdyeme_group")
local Groups = require("rdyeme_config").groups
local rideName = require("rdyeme_config").rideName
local Services = require("rdyeme_services")
local Journey = require("rdyeme_journey")
local Demand = require("rdyeme_demand")
local H = require("vise_helpers")
local Pick = require("rdyeme_pick")
local Peds = require("rdyeme_peds")
local Cabs = require("rdyeme_cabs")
local Board = require("rdyeme_board")
local Fare = require("rdyeme_fare")
local Cleanup = require("rdyeme_cleanup")
local Walk = require("rdyeme_walk")
local Nav = require("rdyeme_nav")
local Donor = require("rdyeme_donor")
local Tiers = require("rdyeme_tiers")
local Condition = require("rdyeme_condition")
local Journal = require("rdyeme_journal")
local Pickup = require("rdyeme_config").pickup
local Pay = require("rdyeme_pay")
local Text = require("rdyeme_text")
local Marks = require("rdyeme_marks")
local Voice = require("rdyeme_voice")
local Mind = require("rdyeme_mind")
local Stats = require("rdyeme_stats")
local Doors = require("rdyeme_doors")
local Spot = require("rdyeme_spot")
local Line = require("rdyeme_line")
local Seat = require("rdyeme_seat")
local Offer = require("rdyeme_offer")
local Exit = require("rdyeme_exit")
local U = require("rdyeme_util")

local call, log, hud, handle_buffer = U.call, U.log, U.hud, U.handle_buffer
local distance, position, speed, exists, model_of = U.distance, U.position, U.speed, U.exists, U.model_of
Pick.init(call, log)

local M = {}

-- A shuffled deck of bands: declines run through every length, and no length comes many times in a row.
type Band = { cards: number, lo: number, hi: number }
local RIDE_BANDS: { Band } = {
    { cards = 7, lo = Pick.RIDE_MIN, hi = 2000 },
    { cards = 8, lo = 2000, hi = 4000 },
    { cards = 5, lo = 4000, hi = Pick.RIDE_MAX },
}
local deck: { Band } = {}
local SPAWN_RANGE = 150
local SHOW_FARE = 40
local BOARD_RANGE = 40
-- Stops keep 25 m from a crossing's centre: within this range the cab stands clear of it.
local ARRIVE_RANGE = 9
local STOPPED = 1.0 -- m/s
-- A lower speed gate comes too late: braking hard, the cab stands before the fare sets off.
local MEET_RANGE, MEET_SPEED, MEET_GIVE_UP = 25, 10.0, 14.0
-- A fare on the phone needs some seconds to put it away.
local PHONE_AWAY = 45
local HAIL_SHARE, HAIL_FAR = 0.5, 40
-- A tip of this share of the fare or more is thanked warmly.
local BIG_TIP = 0.3
-- Without a tip the driver says the grudging thanks this often, else a goodbye where they have one for this fare.
local MEH_SHARE = 0.5
local BYE_GAP = 0.3
local BACK_SHARE = 0.5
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
-- A cab that stands this long with the fare aboard loses the ride; at STAND_WARN the line says where to again.
local STAND_LIMIT, STAND_WARN = 60, 40
-- With the driver out the fare's events are free. A fare who leaves the cab then, this soon after, or fleeing
-- or fighting, is the game's: the ride is over.
local LOOSE_MEMORY = 5
local BYE_SHARE = 0.3
local last_answer: number? = nil
-- Two lines that answer each other start this far apart: close together, never a pause between them.
local TALK_GAP_MIN, TALK_GAP_MAX = 0.4, 1.0
local HELLO_TALK = 0.5
-- Within 10 s of the fare's greeting the game's rules give the driver a remark on them instead of the answer.
local HAIL_MEMORY = 10.5
local WAITS_SECONDS, WAITS_METRES = 120, 50
local FIRST_FARE_DELAY = 3
local FIND_LIMIT = 5
local SEARCH_SAID = 4
local SPAWN_TRIES = 3
local RETRY_EVERY = 2
local BOARD_LIMIT = 30
-- Planned only near the stop: from farther off the cab's halt and the walk's start are not known yet.
local PLAN_AHEAD = 20
local PORCH_START = 80
local LEAVE_LIMIT = 10
-- The enter task alone over a long walk runs out of time or into obstacles.
local DOOR_ENTER = 12
-- A moment of slow rolling is no stop: the fare would step onto the road.
local STANDS_SECONDS, STANDS_NEAR = 1, 12
local MOVED_ON, SPOT_LEFT = 3, 4
local UPPER_FLOOR = Spot.UPPER_FLOOR
local SOURCE_RANGE = 120
-- The rear seat on the fare's own side: sent across, they climb over and leave the door open.
local SEAT_LEFT, SEAT_RIGHT = { 1, 2, 0 }, { 2, 1, 0 }
-- SET_PED_CONFIG_FLAG ids: ePedScriptConfigFlags indices of 1.0.2.1.
local PCF_DISABLE_PANIC_IN_VEHICLE = 69
local PCF_DONT_CLOSE_VEHICLE_DOOR = 546
local PASSENGER_DOORS = Fare.PASSENGER_DOORS

type Point = { x: number, y: number, z: number }
type Place = Pick.Place
type Turn = Voice.Turn

type Job = {
    party: any?, reduced: boolean?, tracker: string?, ordinal: number?, excludeModel: string?,
    boardingAt: number?, nextLookup: number?, spawnQueuedAt: number?,
    via: Place?, first: string?, firstSeat: number?, both: boolean?,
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

local job: Job? = nil
local NEXT_DELAY = 6
local NEXT_AFTER_DROP = 0
local NEXT_AFTER_FAIL = 9
-- Short jitter once the driver sits again after a ride that ended with
-- them out: an offer never comes at a fixed moment nor the instant the driver sits down. After a drop-off it
-- counts once more from the end of the stop's goodbye: the ride ends before the fare is out of the cab and speaks.
local NEXT_MORE_MIN, NEXT_MORE_MAX = 1, 2
local function dispatchWait(seconds:number,premiumOnly:boolean?):number
    if Profiles.value(10)=="Instant" then return 0 end
    if premiumOnly and Demand.current().rate==1 then return math.ceil(seconds*1.25) end
    return seconds
end
local function next_more(): number
    if Profiles.dev() then return 0 end
    return NEXT_MORE_MIN + math.random() * (NEXT_MORE_MAX - NEXT_MORE_MIN)
end
local UNSEATED_LIMIT = 2
local DEST_RETRY_WAIT = 3
type Plan = { airport:string?, ratingRange:number?, maxRide:number?, kind: string?, via: Pick.Choice?, checked: boolean?, info: any?, quote: any?, pick: Pick.Choice, dest: Pick.Choice?, wide: boolean, wish: number, lo: number, hi: number,
    floor: number?, done: boolean }
-- After a decline the next offer waits (offer_at): hammering Decline must not spin through the town.
-- `parting`: when the last ride ended at its stop, until the goodbye there is over.
type Shift = { premiumOnly:boolean?, eligibilityAt:number?, singleSent:boolean?, startedAt:number?, cab: string, streak: number, next_at: number?, choosing: Plan?, offered: Plan?, alt: Plan?, ready: Plan?,
    offer_at: number?, searching: number?, stop: Place?, away: boolean?, parting: number? }
local DECLINE_PAUSE = 3 -- minimum
local shift: Shift? = nil
local dismissed: string? = nil

local function plan_cancel(p: Plan?)
    if p ~= nil then
        Pick.cancel(p.pick)
        Pick.cancel(p.via)
        Pick.cancel(p.dest)
    end
end

local function planned(p: Plan?): (Place?, Place?, number?)
    if p == nil or not p.done or p.dest == nil then
        return nil, nil, nil
    end
    local d = p.dest :: Pick.Choice
    if d.result == nil or d.length == nil then
        return nil, nil, nil
    end
    local via=p.via
    if via and (not via.result or not via.length or distance(p.pick.result :: Place,d.result :: Place)<Groups.minGap
        or distance(via.result :: Place,d.result :: Place)<Groups.minGap) then
        return nil,nil,nil
    end
    return p.pick.result, d.result, (d.length :: number)+(if via then via.length or 0 else 0)
end

local function current_cab(): (string?, string?)
    local ped = H.player_ped()
    if ped == nil then
        return nil, "no player"
    end
    local veh = H.current_vehicle(ped)
    if veh == nil then
        return nil, "not in a car"
    end
    local okd, driver = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", veh, -1)
    if not okd or driver ~= ped then
        return nil, "not at the wheel"
    end
    -- A wreck is no cab: a shift begun in one ends with its first ride.
    local okx, dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", veh)
    if okx and dead then
        return nil, "the car is destroyed"
    end
    return veh, nil
end

local function at_wheel(): boolean
    local ped = H.player_ped()
    if ped == nil then
        return false
    end
    local veh = H.current_vehicle(ped)
    if veh == nil then
        return false
    end
    local ok, driver = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", veh, -1)
    return ok and driver == ped
end

local function cab_light(cab: string, free: boolean)
    call("VEHICLE::SET_TAXI_LIGHTS", "h,b->", cab, free)
end

local function survey_doors(what: string, p: Place)
    local kind = if p.door ~= nil then "door" elseif p.home then "mailbox" else "entrance"
    Doors.survey(string.format("%s %s (%s)", what, p.name, kind), p.door or p.front or p)
end

local function offline_text(): string
    return Text.get(Text.TRIP_CANCELED)
end

local function death_of(fare: string): string
    local oks, src = call("PED::GET_PED_SOURCE_OF_DEATH", "h->h", fare)
    local okc, cause = call("PED::GET_PED_CAUSE_OF_DEATH", "h->u32", fare)
    local who = "unknown"
    if oks and type(src) == "string" and exists(src) then
        local okp, isped = call("ENTITY::IS_ENTITY_A_PED", "h->b", src)
        local okv, isveh = call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", src)
        who = if src == H.player_ped() then "the player" elseif okp and isped then "a ped " .. Peds.describe(src)
            elseif okv and isveh then "a vehicle" else "an object"
    end
    return string.format("by %s, cause %08X", who, if okc and type(cause) == "number" then cause else 0)
end

local function phone_off(j: Job)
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

local function ride_begins(j: Job)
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

local function phone_tick(j: Job, fare: string, dt: number, to_stop: number)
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
        phone_off(j)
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

local function end_job(text: string?, failed: boolean?, fled: boolean?, dragged: boolean?, angry: boolean?, own: boolean?)
    local j = job
    if j == nil then
        return
    end
    phone_off(j)
    Party.close(j)
    Services.stop(true)
    Marks.clear_all()
    Line.off("leg")
    Line.off("stop")
    Pick.cancel(j.choice)
    local previousReviews = Stats.now.reviews
    Pay.cancel(j.ticket, failed)
    if not j.record.closed then
        local review = if Stats.now.reviews > previousReviews then 1 else nil
        local reason = if failed then "Ride interrupted" else "Shift interrupted"
        Journal.finish(j.record,"Interrupted",j.record.reason or dismissed or reason,nil,review,Stats.rating())
    end
    Nav.drop(j.spot_ask)
    Nav.drop(j.door_ask)
    Spot.release()
    -- First rider stays owned by this job until the shared exit or any interruption.
    if j.first then
        local first=j.first :: string
        Board.forget(first)
        Walk.forget(first)
        Exit.forget(first)
        if exists(first) then
            Fare.release(first,if exists(j.cab) then j.cab else nil,j.door_after,j.yard_after,j.home_after,j.no_way_after,j.phase~="leave")
        else
            Fare.lost(first)
        end
        j.first=nil
    end
    if failed and not fled and j.fare ~= nil then
        if angry then
            Voice.say(j.fare, if math.random() < 0.5 then Voice.FARE_FURIOUS else Voice.FARE_FURIOUS_TOO, 0, H.player_ped())
        else
            Voice.say(j.fare, Voice.FARE_CANCELLED)
        end
        Voice.say(H.player_ped(), Voice.DRIVER_CANCELLED, 1.5)
    end
    if j.fare ~= nil then
        Board.forget(j.fare :: string)
        Walk.forget(j.fare :: string)
        Exit.forget(j.fare :: string)
        if dragged then
            Fare.dragged(j.fare :: string, j.cab)
        elseif own then
            Fare.own(j.fare :: string)
        elseif fled then
            Fare.flee(j.fare :: string)
        else
            -- The last argument: not at the stop, the ride broke off on the way.
            Fare.release(j.fare :: string, j.cab, j.door_after, j.yard_after, j.home_after, j.no_way_after, j.phase ~= "leave")
        end
    end
    if exists(j.cab) then
        cab_light(j.cab, true)
    end
    job = nil
    if text ~= nil then
        Line.note(text, failed)
    end
    local sh = shift
    if sh ~= nil then
        if failed then
            if sh.streak > 0 then
                log(string.format("the run of %d rides in a row ends", sh.streak))
            end
            sh.streak = 0
            -- Planned from a destination the cab never reached.
            plan_cancel(sh.choosing)
            sh.choosing = nil
        end
        sh.next_at = U.clock + dispatchWait((if failed then NEXT_AFTER_FAIL else NEXT_AFTER_DROP) + Demand.delay() + Stats.delay(),sh.premiumOnly)
        sh.parting = if failed then nil else U.clock
    end
end

local function group_abort(j: Job,why: string)
    -- A seat, spawn or path failure is not a voluntary driver cancellation.
    log("group interrupted: "..why)
    Pay.cancel(j.ticket,false)
    Journal.finish(j.record,"Interrupted",why,nil,nil,Stats.rating())
    if shift then (shift :: Shift).stop=nil end
    end_job(why,true)
end

local function stop_shift(text: string?, failed: boolean?)
    if shift == nil and job == nil then
        return
    end
    if shift ~= nil then
        local sh = shift :: Shift
        plan_cancel(sh.choosing)
        plan_cancel(sh.alt)
        plan_cancel(sh.ready)
        plan_cancel(sh.offered)
        Offer.stop()
        Services.stop(true)
        Marks.clear_all()
    end
    end_job(nil, failed)
    Donor.release()
    shift = nil
    Line.clear()
    if text ~= nil then
        Line.note(text, true)
    end
end

-- A spawned ped is invisible and unclothed until it takes the outfit of a ped of its model.
local function dress(fare: string, model: string?, source: string?, near: Point): boolean
    local src = source
    if src == nil or not exists(src) or model_of(src) ~= model then
        src = nil
        for _, p in Peds.walkers(near.x, near.y, near.z, SPAWN_RANGE) do
            if p ~= fare and model_of(p) == model then
                src = p
                break
            end
        end
    end
    if src == nil then
        log("no ped of model " .. tostring(model) .. " to copy an outfit from")
        return false
    end
    local okr, coll = call("MISC::_REQUEST_OUTFIT_COLLECTION", "->u32")
    if not okr or bit32.band(coll :: number, 0xFFFF) == 0xFFFF then
        log("no outfit collection")
        return false
    end
    local okc, copied = call("MISC::_COPY_APPEARANCE_OF_PED_TO_OUTFIT_COLLECTION", "h,u32->b", src, coll)
    if not okc or not copied then
        okc, copied = call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,u32->b", src, coll)
    end
    local applied = false
    if okc and copied then
        local oka, a = call("MISC::_FORCE_APPLY_OUTFIT_AND_OVERRIDES_FROM_COLLECTION_TO_PED",
            "u32,u64,h,u64,u64,u32->b", coll, 0, fare, 0, 0, 0)
        applied = oka and a == true
        if not applied then
            local okb, b = call("MISC::_FORCE_APPLY_OUTFIT_FROM_COLLECTION_TO_PED", "u32,u64,h,u32->b", coll, 0, fare, 0)
            applied = okb and b == true
        end
    end
    call("MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", coll)
    call("ENTITY::RESET_ENTITY_ALPHA", "h->", fare)
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", fare, true)
    log(string.format("outfit copied=%s applied=%s", tostring(copied), tostring(applied)))
    return applied
end

-- Open grounds are houses in the data but have a name: not a home.
local function own_house(p: Place): boolean
    return p.home == true and (p.label or 0) == 0
end

-- In the player's relationship group: let go otherwise, fares attack.
local function befriend(ped: string)
    local player = H.player_ped()
    if player == nil then
        return
    end
    local okp, group = call("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", player)
    local okf, was = call("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", ped)
    if not okp then
        return
    end
    call("PED::SET_PED_RELATIONSHIP_GROUP_DEFAULT_HASH", "h,u32->", ped, group)
    call("PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", ped, group)
    Mind.remember(ped, if okf then was :: number else nil)
    log(string.format("fare relationship group %08X -> %08X (the player's)", if okf then was :: number else 0,
        group :: number))
end

-- Seen to its end once begun: dropped half-way, the fare would stand without a task.
local function keeps(j: Job): boolean
    return j.on_phone == true and j.keeps_phone == true and not Cabs.is_bike(j.cab)
end

local function unwait(j: Job, fare: string): boolean
    if keeps(j) then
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

local function in_sight(of: string, what: string): boolean
    local ok, clear = call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", of, what, true, true)
    return ok and clear == true
end

local function is_man(ped: string): boolean
    local ok, male = call("PED::IS_PED_MALE", "h->b", ped)
    return ok and male == true
end

local function byes_for(driver: string, fare: string): { number }
    local byes: { number } = {}
    local to_man = is_man(fare)
    if to_man then
        table.insert(byes, Voice.DRIVER_BYE_MAN)
    end
    if not is_man(driver) then
        table.insert(byes, Voice.DRIVER_BYE_ANY)
        if not to_man then
            table.insert(byes, Voice.DRIVER_BYE_WOMAN)
        end
    end
    return byes
end

local function no_tip_answer(driver: string, fare: string): number
    local byes = byes_for(driver, fare)
    if #byes == 0 or math.random() < MEH_SHARE then
        return Voice.DRIVER_THANKS_MEH
    end
    local fresh: { number } = {}
    for _, c in byes do
        if c ~= last_answer then
            table.insert(fresh, c)
        end
    end
    local from = if #fresh > 0 then fresh else byes
    last_answer = from[math.random(1, #from)]
    return last_answer :: number
end

local function tip_answer(driver: string, fare: string, big: boolean): number
    local plain = { Voice.DRIVER_THANKS, Voice.DRIVER_THANKS_TOO }
    local thanks = if big then { Voice.DRIVER_THANKS_BIG } else plain
    local byes = byes_for(driver, fare)
    local bye_first = #byes > 0 and math.random() < BYE_SHARE
    for _, lines in (if bye_first then { byes, thanks, plain } else { thanks, plain, byes }) do
        local fresh: { number } = {}
        for _, c in lines do
            if c ~= last_answer then
                table.insert(fresh, c)
            end
        end
        if #fresh > 0 then
            last_answer = fresh[math.random(1, #fresh)]
            return last_answer :: number
        end
    end
    return thanks[1]
end

local function back_line(fare: string?)
    local driver = H.player_ped()
    if driver ~= nil and fare ~= nil and is_man(driver) and math.random() < BACK_SHARE then
        Voice.say(driver, Voice.DRIVER_BACK, 0.5, fare)
    end
end

local function talk_gap(): number
    return TALK_GAP_MIN + math.random() * (TALK_GAP_MAX - TALK_GAP_MIN)
end

local function hail(j: Job, fare: string, cab: string, d: number)
    if not j.hails or j.hailed or not in_sight(fare, cab) then
        return
    end
    j.hailed, j.hailed_at = true, U.clock
    log(string.format("the fare greets the cab from %.0f m", d))
    Voice.say(fare, Voice.FARE_HAILS, 0, H.player_ped())
end

local function wait_on(j: Job, fare: string): string
    local how = Fare.wait(fare, j.phone_away or j.noticed)
    j.on_phone = how == Fare.ON_PHONE
    return how
end

local function take_fare(j: Job, ped: string, how: string)
    Cleanup.forget(ped)
    j.fare = ped
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
    call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
    -- A panicking passenger leaves a moving car.
    call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, PCF_DISABLE_PANIC_IN_VEHICLE, true)
    call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, PCF_DONT_CLOSE_VEHICLE_DOOR, false)
    -- As the game's scripts turn gestures on for someone who speaks to the player.
    call("PED::SET_PED_CAN_PLAY_GESTURE_ANIMS", "h,b,i32->", ped, true, 2)
    j.hails = math.random() < HAIL_SHARE
    j.phone_ride = math.random() < PHONE_SHARE
    j.keeps_phone = math.random() < PHONE_KEEP
    befriend(ped)
    -- A spawned ped without a task hangs a little above the ground until it gets one.
    call("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", ped, false)
    local how_wait: string
    local spot = j.spot
    local born = position(ped)
    local up = if born ~= nil and spot ~= nil then born.z - (spot :: Point).z else 0
    if how == "spawned" and j.porch then
        how_wait = "at the door until the cab stops, " .. wait_on(j, ped)
    elseif how == "spawned" and (j.spawn_at ~= nil or up > UPPER_FLOOR) and spot ~= nil
        and Walk.start(ped, spot :: Point, 0.5, false, if up > UPPER_FLOOR then 1.0 else nil) then
        j.walking = true
        j.from_door = j.variant == "door"
        how_wait = if j.from_door then "comes out of the door"
            elseif j.spawn_at ~= nil then "walks to the spot"
            else string.format("walks down from %.1f m above the spot", up)
    else
        j.porch = false
        how_wait = wait_on(j, ped)
    end
    j.phase = "wait"
    j.timer = 0
    if not j.dest and j.ordinal~=2 then
        Journal.passenger(j)
    end
    local model = model_of(ped)
    local fp = position(ped)
    log(string.format("fare %s (model %s, %s, %.0f m from the spot), waits: %s", how, tostring(model),
        Peds.describe(ped), if fp ~= nil and spot ~= nil then distance(fp, spot) else -1, how_wait))
end

local lastLength="Any"
local function draw_wish(limit:number): (Band, number)
    local length=Group.length(Stats.now)
    if length~=lastLength then table.clear(deck) lastLength=length end
    if #deck == 0 then
        for _, b in RIDE_BANDS do
            local preferred=(length=="Short" and b==RIDE_BANDS[1]) or (length=="Long" and b==RIDE_BANDS[3])
            for _ = 1, b.cards*(if preferred then 3 else 1) do
                table.insert(deck, b)
            end
        end
        for i = #deck, 2, -1 do
            local k = math.random(i)
            deck[i], deck[k] = deck[k], deck[i]
        end
    end
    local band = table.remove(deck) :: Band
    if limit==3000 then
        band={cards=band.cards,lo=if band.lo==4000 then 2300 elseif band.lo==2000 then 1400 else 500,
            hi=if band.lo==4000 then 3000 elseif band.lo==2000 then 2300 else 1400}
    elseif band.lo==4000 then band={cards=band.cards,lo=4000,hi=limit} end
    return band, band.lo + math.random() * (band.hi - band.lo)
end

local Context = require("rdyeme_context")
local seeded=false
local function plan_ride(from: Point)
    if not seeded then
        math.randomseed(math.floor(U.clock*1000 + from.x*7 + from.y*13) + Pick.session*7919)
        seeded=true
    end
    local sh = shift
    local quote = if sh then Tiers.choose(Tiers.check(sh.cab)) else nil
    local multi=quote and Group.eligible(sh.cab)
    local roll=math.random()
    local kind = if multi then Group.draw(quote.name,Stats.now,roll) else "Solo"
    local airport=Profiles.value(7)
    if airport and airport~="Off" and Profiles.value(3)=="Random" then kind="Solo" end
    local ok,hour = call("CLOCK::GET_CLOCK_HOURS","->i32")
    local ratingRange=Group.range(Stats.now)
    local limit,approach=Context.limits(from,ratingRange)
    local band,wish = draw_wish(limit)
    local p = Context.new(from,if ok and type(hour)=="number" then hour else 12,
        Donor.get()~=nil,kind,band.lo,band.hi,wish,airport,sh and sh.lastPurpose,sh and sh.lastPickup,sh and sh.lastDrop)
    p.quote=quote
    if not p.airport then
        p.ratingRange,p.maxRide,p.maxPickup=ratingRange,limit,approach
        p.priority=require("rdyeme_career").platinum(Stats.now) and limit>=7000
        if multi then
            p.party=function(id) return Group.draw(quote.name,Stats.now,roll,id) end
        end
    end
    if not quote then Context.cancel(p,"service unavailable") end
    return p
end

-- From a lot or a lane no route plans; its gate does.
local function start_from(at: Point, stop: Place): Point
    local there = distance(at, stop) < BOARD_RANGE
    return { x = at.x, y = at.y, z = at.z, gate = if there then stop.gate else nil,
        gate_m = if there then stop.gate_m else nil } :: any
end

local function plan_tick(p,dt)
    local started=vise.time.clock()
    -- Instant Developer shifts construct the plan before the first donor scan.
    -- Refresh at sampling time, also covering loss or reacquisition between legs.
    if p.leg~="dest" then p.donor=Donor.get()~=nil end
    Context.tick(p,dt)
    local ms=(vise.time.clock()-started)*1000
    p.work=(p.work or 0)+ms
    p.peak=math.max(p.peak or 0,ms)
    if p.done and Profiles.value(11)~="Off" then
        log(Context.describe(p)..string.format(" work_ms=%.3f peak_ms=%.3f",p.work,p.peak))
        if Profiles.value(11)=="Detailed" and p.misses then
            for _,why in p.misses do log("Context retry / "..why) end
        end
    end
end

local function start_ride(cab: string, p: Plan)
    local here = position(cab)
    local pickup = p.pick.result :: Place
    if here == nil then
        Marks.clear_all()
        dismissed = "cab position lost"
        return
    end
    local _, _, meters = planned(p)
    local ticket = Pay.accept(cab, p.quote, meters :: number, p.info.surge, p.kind~="Solo",p.info.supplement,p.info.gross)
    if ticket == nil then dismissed = "booking unavailable" return end
    Stats.offer("accept")
    job = {
        ticket = ticket, info = p.info, via = if p.via then p.via.result else nil,
        record = Journal.begin(ticket,p.info,math.max(p.pick.length or 0,distance(here,pickup)),Stats.now.stars,Stats.now.reviews),
        phase = "pickup",
        cab = cab,
        pickup = pickup,
        choice = p.dest,
        wish = p.wish,
        band_lo = p.lo,
        band_hi = p.hi,
        dest_marked = true,
        timer = 0,
        tries = 0,
        waiting_said = false,
        unseated = 0,
        closest = math.huge,
        stuck = 0,
        nobody_said = false,
        walking = false,
    }
    if shift ~= nil then
        (shift :: Shift).stop = pickup
    end
    cab_light(cab, true)
    log(string.format("ride at %.1f %.1f, pickup %s at %.1f %.1f %.1f", here.x, here.y, pickup.name, pickup.x,
        pickup.y, pickup.z))
    if not Services.active then Marks.target(Marks.STYLE_PLACE, pickup, nil, Marks.NAME_PICKUP) end
    Line.leg(if Services.active then "Service stop / "..Services.active.point.name else Text.go_to(pickup, here))
end

local function begin_pickup(sh: Shift, from: Point)
    sh.choosing = plan_ride(from)
end

-- At a stop the cab plans from that stop's gate: from the end of a track every route comes back empty.
local function from_cab(sh: Shift, here: Point): Point
    return if sh.stop ~= nil then start_from(here, sh.stop :: Place) else here
end

local function retry_search(sh,reason)
    if Profiles.dev() then
        dismissed=reason
    else
        local wait=math.random(10,20)
        sh.next_at=U.clock+wait
        log("Context waiting "..wait.."s / "..reason)
    end
end

-- No route on the map: it would run from the cab, not from the pickup.
local function offer(sh: Shift, p: Plan)
    if not Seat.sits or current_cab()~=sh.cab then
        plan_cancel(p)
        sh.next_at=U.clock+2
        return
    end
    local here = position(sh.cab)
    local pickup, dest, length = planned(p)
    local q, d = pickup :: Place, dest :: Place
    if not Context.donorOK(p,Donor.get()~=nil) then
        plan_cancel(p)
        retry_search(sh,"Pickup unavailable")
        log("C donor lost")
        return
    end
    local extra=Services.allowance(here,q)
    if not extra then
        plan_cancel(p)
        retry_search(sh,"Service detour too long")
        log("smart dispatch skipped long detour")
        return
    end
    if p.ratingRange and p.ratingRange~=Group.range(Stats.now) then
        -- A prefetched trip may predate the review just received.
        plan_cancel(p)
        sh.next_at=U.clock
        return
    end
    local profile = Tiers.check(sh.cab)
    sh.premiumOnly=Tiers.premiumOnly(profile)
    local forced=Profiles.value(3)
    if forced and forced~="Random" and p.kind~=forced then
        plan_cancel(p)
        dismissed="No "..rideName(forced).." route / Try again"
        return
    end
    if (p.kind~="Solo" and not Group.eligible(sh.cab))
        or not Group.allowed(p.kind,Stats.now)
        or (p.quote and not Tiers.valid(sh.cab,p.quote,profile)) then
        plan_cancel(p)
        retry_search(sh,"Service or seats unavailable")
        return
    end
    local quote = p.quote or Tiers.choose(profile)
    if not quote then
        plan_cancel(p)
        if Profiles.dev() then dismissed = profile.reason or "No ride types available"
        else
            sh.searching=nil
            Line.off("search")
            sh.next_at=U.clock+5
        end
        return
    end
    p.quote = quote
    sh.offered = p
    sh.searching = nil
    Line.off("search")
    Pick.mark(q)
    Pick.mark(d)
    log(string.format("offer: ride %.1f km to %s at %.1f %.1f, pickup %s at %.1f %.1f (%s from the cab)",
        (length :: number) / 1000, d.name, d.x, d.y, q.name, q.x, q.y,
        if p.pick.length ~= nil then string.format("%.1f km", (p.pick.length :: number) / 1000) else "?"))
    local demand=Demand.current()
    local pickup_m = p.pick.length or (if here then distance(here, q) else nil)
    local route, card = Text.offer(q, pickup_m, d, length :: number)
    card.supplement=Pay.extra(pickup_m or 0,p.kind)
    local base=Pay.estimate(length :: number,quote.rate)+card.supplement
    local price=Pay.estimate(length :: number,quote.rate*demand.rate)+card.supplement
    card.gross=price
    if p.via then
        local via=p.via.result :: Place
        Pick.mark(via)
        local _,stop=Text.offer(via,p.via.length,d,length :: number)
        card.via,card.leg,card.legMeters=stop.pickup,stop.near,p.via.length
        route="1. "..card.pickup.." "..card.near.."~n~2. "..card.via.." "..card.leg.."~n~"..card.destination.." "..card.far
        log(string.format("group pickup 2 at %.1f %.1f / %.0f m to pickup 2 / %.0f m combined",via.x,via.y,card.legMeters,length))
    end
    card.kind=p.kind or "Solo"
    card.pax=if card.kind=="Solo" then 1 else 2
    card.car = profile.name
    card.rideId = quote.name
    card.surge,card.bonus,card.demand,card.extra=demand.rate,price-base,demand.reason,extra
    local note=if demand.rate>1 then string.format("Surge %.2fx +$%d",demand.rate,price-base) else ""
    if extra>0 then note=note..(if note=="" then "" else " / ").."Stop +"..extra.."s" end
    if Profiles.dev() then note="TEST / No payout"..(if note~="" then " / "..note else "") end
    if note~="" then
        card.note=note
        route=route.."~n~"..note
    end
    log(string.format("quote %s $%d + $%d surge %.2fx stop +%ds",quote.name,base,price-base,demand.rate,extra))
    card.purpose,card.context=p.purpose,p.context
    card.heading=rideName(quote.name).." / "..p.purpose
    card.title=card.heading.."  $"..price
    card.test=Profiles.dev()
    card.minutes=math.max(1,math.ceil(Journey.estimate(length,demand)/60))
    card.amount="$"..price
    card.footer=rideName(card.kind).."  /  "..(if card.via then "2 pickups" else "1 pickup")
    route=(if card.pax==1 then "1 rider" else "2 riders").." / "..rideName(card.kind).."~n~"..route
    sh.lastPurpose,sh.lastPickup,sh.lastDrop=p.id,q.slot,d.slot
    p.info = card
    Offer.start(card.title .. "~n~" .. route, q, d, card)
    if Profiles.dev() then
        sh.singleSent=true
        return
    end
end

local function offer_tick(sh: Shift, dt: number)
    local answer = Offer.tick(dt, Seat.sits, sh.cab)
    if answer == nil then
        return
    end
    local p = sh.offered :: Plan
    sh.offered = nil
    if answer == "accept" and Seat.sits and current_cab() == sh.cab
        and Context.donorOK(p,Donor.get()~=nil) and Tiers.valid(sh.cab, p.quote) and (p.kind=="Solo" or Group.eligible(sh.cab)) and Group.allowed(p.kind,Stats.now) then
        log("C accepted "..p.purpose)
        start_ride(sh.cab, p)
        return
    end
    if answer == "accept" then
        if not Services.active then Marks.clear_all() end
        log("stale offer skipped: vehicle, seat or service changed")
    end
    if answer=="expired" or answer=="decline" then Stats.offer(answer) end
    Journal.notify(if answer=="expired" then "Booking missed" elseif answer=="decline" then "Booking declined" else "Booking unavailable","No rating penalty")
    plan_cancel(p)
    -- a run of rides in a row takes every offer (user 12-15)
    if sh.streak > 0 then
        log(string.format("the run of %d rides in a row ends", sh.streak))
        sh.streak = 0
    end
    sh.offer_at = U.clock + dispatchWait(math.max(DECLINE_PAUSE,Demand.delay()) + Stats.delay(),sh.premiumOnly)
    sh.next_at = U.clock
end

local function choose_pickup(sh: Shift, dt: number)
    local p = sh.choosing
    if p == nil then
        local here = position(sh.cab)
        if here ~= nil then
            begin_pickup(sh, from_cab(sh, here))
        end
        return
    end
    plan_tick(p, dt)
    if not p.done then
        return
    end
    sh.choosing = nil
    if planned(p) == nil then
        plan_cancel(p)
        retry_search(sh,p.help or p.reason or "No matching route / Try again")
        return
    end
    if U.clock < (sh.offer_at or 0) then
        sh.ready = p
        return
    end
    offer(sh, p)
end

local function start_shift()
    local cab, why = current_cab()
    if cab == nil then
        log("no shift: " .. tostring(why))
        return
    end
    local check = Tiers.check(cab)
    if check.reason then
        if Profiles.dev() then dismissed = check.reason end
        return
    end
    if Profiles.dev() then
        local requested=Profiles.value(4)
        local kind=Profiles.value(3)
        if kind=="Group" or kind=="Shared" then
            if not Group.allowed(kind,Stats.now) then
                dismissed=rideName(kind).." off / Check preferences"
                return
            end
            if not Group.eligible(cab) then dismissed="Two free seats required" return end
            local eligible=false
            for _,row in check.enabled do
                local w=Groups.weights[row.name]
                if (requested=="Any" or requested==row.name) and w and w[if kind=="Shared" then 3 else 2]>0 then eligible=true break end
            end
            if not eligible then dismissed="No enabled ride type for "..rideName(kind) return end
        end
        if requested~="Any" then
            local found=false
            for _,row in check.enabled do if row.name==requested then found=true break end end
            if not found then dismissed=rideName(requested).." unavailable / Check Ride Types" return end
        end
    end
    shift = { premiumOnly=Tiers.premiumOnly(check), cab = cab, startedAt=U.clock, streak = 0, next_at = U.clock + dispatchWait(math.max(FIRST_FARE_DELAY,Demand.delay()) + Stats.delay(),Tiers.premiumOnly(check)) }
    -- 6 s of title dragged (user 12-18)
    hud(6, Text.TITLE, 4)
    Line.hold(4.5)
    local level, delay = Stats.dispatch()
    log(string.format("shift started: %s, additional wait %ds", level, delay))
end

local function cab_lost(cab: string): boolean
    local why = nil
    if not exists(cab) then
        why = "gone from the world"
    else
        local okd, dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", cab)
        why = if okd and dead then "destroyed" else nil
    end
    if why == nil then
        return false
    end
    -- Not read while paused: said once.
    if dismissed == nil then
        log("cab " .. (why :: string) .. ": shift ends")
        dismissed = "the cab is " .. (why :: string)
    end
    return true
end

local function updateMarks(cab: string, dt: number)
    Marks.away(if Seat.inside then nil else cab)
    Marks.tick(dt)
end

local function shift_tick(dt: number)
    local sh = shift
    if sh == nil or job ~= nil or cab_lost(sh.cab) then
        return
    end
    -- Pause idle dispatch only. Accepted trips use the separate ride state machine.
    local unavailable=not Seat.inside or not Seat.sits or not at_wheel()
    if not unavailable and sh.offered and U.clock>=(sh.eligibilityAt or 0) then
        sh.eligibilityAt=U.clock+0.75
        unavailable=not Tiers.valid(sh.cab,sh.offered.quote)
    end
    if dt>0 and unavailable then
        if sh.choosing or sh.ready then
            plan_cancel(sh.choosing)
            plan_cancel(sh.ready)
            sh.choosing,sh.ready=nil,nil
            dismissed="Driver unavailable"
        end
        if sh.offered then
            Offer.stop()
            plan_cancel(sh.offered)
            plan_cancel(sh.alt)
            sh.offered,sh.alt=nil,nil
            sh.next_at=U.clock+NEXT_DELAY
        end
        sh.away=true
        Line.off("search")
        return
    end
    updateMarks(sh.cab, dt)
    if sh.offered ~= nil then
        offer_tick(sh, dt)
        return
    end
    if Profiles.dev() then
        if sh.singleSent then
            dismissed="Test finished / Generate another on Home"
            return
        end
        if not sh.choosing and U.clock-(sh.next_at or sh.startedAt or U.clock)>30 then
            dismissed="No test route / Try again"
            return
        end
    end
    if Services.paused() then Line.off("search") return end
    if sh.ready ~= nil then
        if Seat.sits and U.clock >= (sh.offer_at or 0) then
            local r = sh.ready :: Plan
            sh.ready = nil
            offer(sh, r)
        end
        return
    end
    if not Seat.inside then
        Line.off("search")
        sh.away = true
        return
    end
    if sh.away then
        if not Seat.sits then
            return
        end
        sh.away = nil
        if sh.next_at ~= nil then
            sh.next_at = math.max(sh.next_at :: number, U.clock + next_more())
        end
    end
    if sh.parting ~= nil then
        if Voice.busy() then
            return
        end
        local more = next_more()
        log(string.format("the stop's goodbye is over %.1f s after the ride: the next ride %.1f s on at the earliest",
            U.clock - (sh.parting :: number), more))
        sh.parting = nil
        if sh.next_at ~= nil then
            sh.next_at = math.max(sh.next_at :: number, U.clock + more)
        end
    end
    if sh.searching ~= nil then
        sh.searching += dt
        if (sh.searching :: number) > SEARCH_SAID then
            Line.set("search", Text.searching())
        end
    end
    if sh.next_at == nil or U.clock < (sh.next_at :: number) then
        return
    end
    sh.searching = sh.searching or 0
    choose_pickup(sh, dt)
    if sh.offered ~= nil then
        sh.next_at = nil
    end
end

-- Turned toward the kerb stop: with heading 0 many face a wall.
local function street_heading(j: Job, at: Point): number
    local p = j.pickup
    local from = at
    if distance(at, p) < 1.5 and p.front ~= nil then
        from = p.front :: Point
    end
    local dx, dy = p.x - from.x, p.y - from.y
    if dx * dx + dy * dy < 0.01 then
        return 0
    end
    return math.deg(math.atan2(-dx, dy)) % 360
end

local function make_fare(j: Job): boolean
    local began=vise.time.clock()
    local spot = j.spot :: Point
    local source = Peds.passer_by(spot.x, spot.y, spot.z, SOURCE_RANGE,nil,j.excludeModel,j.info and j.info.context)
    if source == nil then
        local ped = H.player_ped()
        local here = if ped ~= nil then position(ped) else nil
        if here ~= nil then
            source = Peds.passer_by(here.x, here.y, here.z, SOURCE_RANGE,nil,j.excludeModel,j.info and j.info.context)
        end
    end
    if source == nil then
        source = Donor.get()
        if source ~= nil then
            log("outfit from the donor held on the way")
        end
    end
    if not source and j.ordinal==2 and exists(j.first) then source=j.first end
    local model = if source ~= nil then model_of(source) else nil
    if source ~= nil and model ~= nil and j.tries < SPAWN_TRIES then
        j.source = source
        local cab_at = position(j.cab)
        if not j.spawn_decided then
            j.spawn_decided = true
            if (j.variant == "door" or j.variant == "porch") and j.door_at ~= nil then
                if Nav.visible(j.door_at :: Point, 1.5) then
                    log("the door is in view: the fare waits at the street instead")
                    j.variant = "street"
                else
                    j.spawn_at = j.door_at
                    j.porch = j.variant == "porch"
                end
            end
        end
        if not j.ordinal and j.spawn_at == nil and cab_at ~= nil and distance(cab_at, spot) < Spot.SPAWN_GAP then
            j.spawn_at = Spot.away_spawn(spot, cab_at, j.door_at)
        end
        local before: { [string]: boolean } = {}
        local born = j.spawn_at or spot
        for _, p in Peds.of_model(born.x, born.y, born.z, 8, model) do
            before[p] = true
        end
        j.before = before
        local heading=street_heading(j,born)
        local submitted=vise.time.clock()
        local okc, queued = call("VISE::_CREATE_PED", "u64,v3,f32->i32", model, born.x, born.y, born.z,heading)
        local returned=vise.time.clock()
        log(string.format("spawn #%d %s rider=%d attempt=%d prep=%.2fms create_ped=%.2fms queued=%s",
            j.ticket.id, (j.info and j.info.kind) or "Solo", j.ordinal or (if j.first then 2 else 1), j.tries+1,
            (submitted-began)*1000, (returned-submitted)*1000, tostring(queued)))
        if okc and queued == 1 then
            j.spawnQueuedAt = returned
            j.model = model
            j.phase = "find"
            j.nextLookup=nil
            j.timer = 0
            j.tries += 1
            log(string.format("fare asked for at %.1f %.1f %.1f, model %s (try %d)", born.x, born.y, born.z, model,
                j.tries))
            return true
        end
        log("spawn refused, model " .. model)
    end
    if not j.nobody_said then
        j.nobody_said = true
        log(if source == nil then string.format("no fare yet: nobody within %d m of the spot or the player", SOURCE_RANGE)
            else string.format("no fare yet: %d spawns failed", j.tries))
    end
    j.tries = 0
    return false
end

local REBOARD_RANGE = 60

-- Right of the forward vector: seat 2.
local function rear_seats(cab: string, fare: string, strict: boolean?): ({ number }, string)
    local side = Board.side_of(cab, fare)
    return Cabs.free_seats(cab, if side == "left" then SEAT_LEFT else SEAT_RIGHT,strict), side or "unknown side"
end

-- A fare who stops short cannot reach that seat (the car may lack it).
local STUCK_SECONDS, STUCK_RANGE = 4, 2.5
-- At the car and not sitting: no way in from there (a van's rear bench).
local BESIDE_SECONDS = 5
-- On some bikes the game never reports sitting.
local ON_SEAT_SECONDS = 2
local ROUND_RANGE, ROUND_TRIES = 8, 2

local function walk_round(j: Job, fare: string, cab: string, seat: number, side: string): boolean
    local at, fp = position(cab), position(fare)
    j.seat = seat
    if (j.round or 0) > ROUND_TRIES then
        return false
    end
    if at ~= nil and fp ~= nil and distance(at, fp) > ROUND_RANGE then
        local near = Board.near(cab, fare)
        if near ~= nil and Walk.start(fare, near :: Point, 0.5) then
            j.approach = true
            log(string.format("fare walks up to the cab first, %.0f m, then to seat %d", distance(at, fp), seat))
            return true
        end
    end
    if Board.around(fare, cab, side) then
        j.around = seat
        log(string.format("fare walks around the cab to seat %d", seat))
        return true
    end
    j.round = (j.round or 0) + 1
    local door = Board.beside(cab, side)
    if (j.round :: number) <= ROUND_TRIES and door ~= nil and Walk.start(fare, door :: Point, 0.3) then
        j.approach = true
        log(string.format("no end of the cab is free: the game's own walk to its %s side", side))
        return true
    end
    return false
end

local function enter(j: Job, fare: string, cab: string, seat: number?)
    local seats = j.seats :: { number }
    if seat==nil and #seats==0 then j.no_way=true return end
    seat = seat or table.remove(seats, 1)
    local s = seat :: number
    j.around = nil
    j.closest = math.huge
    j.stuck = 0
    j.beside = 0
    j.on_seat = 0
    j.timer = 0
    -- A bike has no doors: the fare mounts from their own side.
    if not Group.available(cab,s,j.firstSeat) then
        j.no_way=true
        log("reserved seat became unavailable")
        return
    end
    local bike = Cabs.is_bike(cab)
    if bike and s==0 and not j.ticket.pair then
        local v=Cabs.inspect(cab)
        j.pillion=if v.pillion and v.free==1 then v.model else nil
        if v.reason or v.free<1 then
            j.no_way=true
            log("[RydeBike D2] seat lost before mount")
            return
        end
        log("[RydeBike D2] normal mount seat=0 model="..tostring(v.model))
    end
    local wants = if bike then nil else Cabs.side_of_seat(cab, s)
    local side, clear = Board.side_of(cab, fare)
    if wants ~= nil and side ~= nil and (side ~= wants or not clear) then
        if not walk_round(j, fare, cab, s, wants :: string) then
            j.no_way = true
            log(string.format("no way to the cab's %s side for seat %d: waits for it to move", wants :: string, s))
        end
        return
    end
    j.side = side
    j.seat = seat
    if not j.phone_kept then
        Fare.unwait(fare)
    end
    call("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", fare, cab, 30000, seat, 1.0, 0)
    Cabs.entering(cab, s)
    log(string.format("enter task, seat %d (%d more to try)", s, #seats))
end

local function waits_again(j: Job, fare: string, fp: Point, why: string)
    j.phase = "wait"
    j.around, j.approach, j.approached, j.round, j.no_way, j.still = nil, false, nil, nil, nil, 0
    Board.forget(fare)
    Walk.forget(fare)
    call("TASK::CLEAR_PED_TASKS", "h,b->", fare, false)
    Marks.target(Marks.STYLE_FARE, fp, fare, Marks.NAME_FARE)
    -- A slow roll should not send a rider back to the original pickup.
    local at,v=position(j.cab),speed(j.cab)
    if Seat.sits and at and v<3 and distance(at,fp)<MEET_RANGE
        and math.abs(at.z-fp.z)<UPPER_FLOOR then
        if v>=STOPPED and Walk.start(fare,at,3) then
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
        log(string.format("%s: the fare waits again: %s", why, wait_on(j, fare)))
    end
end

local function fare_state(fare: string, cab: string): string
    local function b(name: string, sig: string, ...: any): string
        local ok, v = call(name, sig, ...)
        return if ok then tostring(v) else "?"
    end
    local seats, doors = {}, {}
    for _,s in Cabs.indices(cab) do
        local okp, who = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", cab, s)
        if okp and who == fare then
            table.insert(seats, tostring(s))
        end
    end
    for _, d in PASSENGER_DOORS do
        local okd, r = call("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO", "h,i32->f32", cab, d)
        table.insert(doors, if okd and type(r) == "number" then string.format("%.2f", r) else "?")
    end
    local at, fp = position(cab), position(fare)
    local okh, heading = call("ENTITY::GET_ENTITY_HEADING", "h->f32", cab)
    return string.format("pulled=%s ragdoll=%s jumping_out=%s fleeing=%s in_car=%s in_any=%s seat=%s doors=%s water=%s "
        .. "cab_speed=%.1f cab=%.1f,%.1f,%.1f heading=%.2f fare=%.1f,%.1f,%.1f",
        b("PED::IS_PED_BEING_JACKED", "h->b", fare), b("PED::IS_PED_RAGDOLL", "h->b", fare),
        b("PED::IS_PED_JUMPING_OUT_OF_VEHICLE", "h->b", fare),
        b("PED::IS_PED_FLEEING", "h->b", fare), b("PED::IS_PED_IN_VEHICLE", "h,h,b,b,b->b", fare, cab, false, false, false),
        b("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", fare, false, false, false),
        if #seats > 0 then table.concat(seats, ",") else "none", table.concat(doors, "/"),
        b("ENTITY::IS_ENTITY_IN_WATER", "h->b", cab), speed(cab), if at then at.x else 0, if at then at.y else 0,
        if at then at.z else 0, if okh and type(heading) == "number" then heading else -1, if fp then fp.x else 0,
        if fp then fp.y else 0, if fp then fp.z else 0)
end

-- Garage doors give every passenger of the player's car this task (53): a riding fare cancels it.
local TASK_LEAVE_ANY_VEHICLE = 53
local function keep_seated(fare: string)
    local ok, st = call("TASK::GET_SCRIPT_TASK_STATUS", "h,i32->i32", fare, TASK_LEAVE_ANY_VEHICLE)
    if ok and (st == 0 or st == 1) then
        call("TASK::CLEAR_PED_TASKS", "h,b->", fare, false)
        log(string.format("fare told to leave the cab by the game (task status %d): cancelled", st))
    end
end

local function leg_line(j: Job)
    if not Seat.inside then
        return
    end
    local here = position(j.cab)
    if Services.active then Line.leg("Service stop / "..Services.active.point.name)
    elseif j.phase == "ride" then
        Line.leg(Text.ride_to(j.dest :: Place, here))
    elseif j.phase == "pickup" or j.phase == "find" or j.phase == "wait" then
        Line.leg((if j.first then "Pickup 2/2  /  " else "")..Text.go_to(j.pickup, here))
    end
end

-- Reuse the complete spawn, spot search, walk and board path with clean per-stop state.
-- Only trip-level state and ownership of the seated passenger cross this boundary.
local function second_pickup(j: Job, fare: string, seat: number)
    local via=j.via :: Place
    phone_off(j)
    Board.forget(fare)
    Walk.forget(fare)
    Nav.drop(j.spot_ask)
    Nav.drop(j.door_ask)
    Condition.start(j.record,j.cab)
    Pay.start(j.ticket)
    Journal.second(j.record,j.info.legMeters)
    job={
        ticket=j.ticket,record=j.record,info=j.info,cab=j.cab,boarded=true,
        first=fare,firstSeat=seat,pickup=via,phase="pickup",choice=j.choice,
        wish=j.wish,band_lo=j.band_lo,band_hi=j.band_hi,dest_marked=true,
        timer=0,tries=0,waiting_said=false,unseated=0,closest=math.huge,
        stuck=0,nobody_said=false,walking=false,
    }
    if shift then (shift :: Shift).stop=via end
    cab_light(j.cab,false)
    Marks.target(Marks.STYLE_PLACE,via,nil,Marks.NAME_PICKUP)
    leg_line(job :: Job)
    log(string.format("pair #%d: first seated in %d, heading to pickup 2",j.ticket.id,seat))
end

local function find_spawn(j: Job)
    if j.phase == "find" then
        -- Probe next frame, then at most ten times per second if creation is delayed.
        if U.clock<(j.nextLookup or 0) then return end
        j.nextLookup=U.clock+0.1
        local lookup=vise.time.clock()
        local spot = j.spot :: Point
        local born = j.spawn_at or spot
        local ped_found: string? = nil
        for _, p in Peds.of_model(born.x, born.y, born.z, 8, j.model :: string) do
            if p~=j.first and not (j.before :: { [string]: boolean })[p] and Peds.ours(p) then
                ped_found = p
                break
            end
        end
        if ped_found ~= nil then
            local found=vise.time.clock()
            log("spawn found: " .. Peds.describe(ped_found))
            local beforeDress=vise.time.clock()
            local dressed=dress(ped_found :: string, j.model, j.source, spot)
            local afterDress=vise.time.clock()
            -- The gap includes intervening frames. Only lookup and outfit
            -- are synchronous samples, separate from the submission above.
            log(string.format("spawn ready #%d rider=%d gap=%.2fms lookup=%.2fms outfit=%.2fms dressed=%s",
                j.ticket.id, j.ordinal or (if j.first then 2 else 1), (lookup-(j.spawnQueuedAt or lookup))*1000,
                (found-lookup)*1000, (afterDress-beforeDress)*1000, tostring(dressed)))
            if dressed then
                Donor.release(j.source)
                take_fare(j, ped_found :: string, "spawned")
                return
            end
            call("ENTITY::DELETE_ENTITY", "buf->", handle_buffer(ped_found :: string))
            j.phase = "pickup"
            j.timer = -RETRY_EVERY
            return
        end
        if j.timer > FIND_LIMIT then
            log("spawned fare not found near the spot")
            j.phase = "pickup"
            j.timer = 0
        end
        return
    end
end

local function reduced(j: Job,why: string,beforeBoard: boolean?)
    j.reduced=true
    j.tracker=nil
    j.record.row.riders=1
    j.record.row.boardIssue=why
    log(string.format("booking #%d continues with one rider: %s",j.ticket.id,why))
    if beforeBoard then
        j.tracker="One rider, original fare kept"
        Journal.notify("Rider 2 unavailable","One rider, original fare kept",true)
    else
        Journal.notify("1 rider aboard","Original fare kept")
    end
end

-- Only recover a failed second pickup at the stop, never a rider lost on the road.
local function shared_failure(j: Job,why: string)
    local cab=j.cab
    local at=position(cab)
    if not j.first or j.both or not j.record.arrived or j.record.closed or j.record.pull
        or not Seat.sits or not at or speed(cab)>=STOPPED or not Group.confirmed(cab,j.first)
        or math.min(distance(at,j.pickup),distance(at,j.spot or j.pickup))>BOARD_RANGE then
        group_abort(j,why)
        return
    end
    if j.fare and Group.confirmed(cab,j.fare) then group_abort(j,"Seats unclear") return end
    Party.release(j.fare,cab)
    j.fare,j.first,j.firstSeat=j.first,nil,nil
    j.walking,j.approach,j.around=false,nil,nil
    j.phone_ride,j.phone_kept=false,false
    if j.boardingAt then
        j.record.row.boardSeconds=(j.record.row.boardSeconds or 0)+math.floor(U.clock-j.boardingAt+0.5)
    end
    j.unseated,j.timer=0,0
    j.phase="choose_dest"
    Spot.release()
    Marks.clear()
    reduced(j,why)
end

local function step(j: Job, dt: number)
    j.timer += dt
    local cab = j.cab
    if cab_lost(cab) then
        return
    end
    if j.ticket.pair and not j.both and not j.reduced and j.record.arrivedAt and not j.record.closed
        and U.clock-j.record.arrivedAt>Groups.boardLimit then
        shared_failure(j,if j.first then "Second pickup timed out" else "First pickup timed out")
        return
    end
    if j.first and j.phase~="leave" and not j.record.closed then
        local lost=Group.watch(j,keep_seated)
        if lost then group_abort(j,lost) return end
        if not j.both then Pay.tick(dt,0) end
    end
    local ped = H.player_ped()
    local in_cab = Seat.sits
    updateMarks(cab, dt)
    if j.fare ~= nil then
        local fare = j.fare :: string
        local okf, gone = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", fare, true)
        if not exists(fare) or (okf and gone) then
            log(if exists(fare) then "fare dead (" .. death_of(fare) .. ")" else "fare gone from the world")
            Board.forget(fare)
            Exit.forget(fare)
            Fare.lost(fare)
            j.fare = nil
            end_job(Text.get(Text.TRIP_CANCELED), true)
            return
        end
        -- The bit holds while they are pulled; a dragged-out fare never gets in again.
        local okj, pulled = call("PED::IS_PED_BEING_JACKED", "h->b", fare)
        if okj and pulled == true then
            local okw, who = call("PED::GET_PEDS_JACKER", "h->h", fare)
            local by_driver = okw and ped ~= nil and who == ped
            log(string.format("the fare is dragged out of the cab by %s (%s): the ride is over", if by_driver then "the driver"
                else "someone else", j.phase))
            if by_driver then
                end_job(nil, true, true, true)
                dismissed = "the fare was dragged out of the cab"
            else
                end_job(Text.get(Text.TRIP_CANCELED), true, true)
            end
            return
        end
        if j.phase == "wait" or j.phase == "board" then
            j.danger_t = (j.danger_t or 0) + dt
            if (j.danger_t :: number) >= Fare.DANGER_EVERY then
                j.danger_t = 0
                local okv, riding = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", fare, false, false, false)
                local fp = position(fare)
                local why = if fp ~= nil and not (okv and riding) then Fare.danger(fp :: Point, ped) else nil
                if why ~= nil then
                    log(string.format("danger near the waiting fare (%s, %s): they flee, ride cancelled", why, j.phase))
                    end_job(Text.get(Text.TRIP_CANCELED), true, true)
                    return
                end
            end
        end
    end
    local at = position(cab)
    if at == nil then
        return
    end
    local record = j.record
    if Services.active and (Services.tick(cab,at) or (Services.active and Services.active.point.kind=="Fuel"
        and in_cab and distance(at,j.pickup)<=Pickup.radius)) then
        Services.stop()
        Marks.target(Marks.STYLE_PLACE,j.pickup,nil,Marks.NAME_PICKUP)
        leg_line(j)
    end
    record.movingPhase = (j.phase == "ride" or (j.first~=nil and not j.both)) and in_cab
    local shouldPull=false
    if j.boarded and j.phase~="leave" then
        local enroute=j.phase=="ride" and j.dest~=nil and distance(at,j.dest :: Place)>ARRIVE_RANGE
        Condition.fuel(record,cab,enroute or (j.first~=nil and not j.both and not record.arrived and distance(at,j.pickup)>Pickup.radius))
        shouldPull=Condition.tick(record,cab)
    end
    if shouldPull then
        if not record.closed and require("rdyeme_career").pendingImpact(cab) then return end
        if not record.closed then
            local rated = Pay.driverCancel(j.ticket,true)
            Journal.finish(record,if record.fuelExpired then "Passenger cancelled" elseif record.comfortExit then "Passenger cancelled" else "Damage cancellation",
                if record.comfortExit then "Unsafe driving" else (record.damageReason or "Severe vehicle damage"),nil,
                if rated then Stats.cancelStars(true) else nil,Stats.rating())
            Marks.clear_all()
            Line.off("leg")
            Line.set("stop","Ride cancelled - pull over safely")
        end
        local okSpeed, speedNow = call("ENTITY::GET_ENTITY_SPEED","h->f32",cab)
        if okSpeed and type(speedNow)=="number" and speedNow>=0 and speedNow<STOPPED then
            if shift then (shift :: Shift).stop = nil end
            end_job("Ride cancelled - passenger exiting",true)
        elseif j.fare then
            keep_seated(j.fare :: string)
        end
        return
    end
    if not record.arrived then
        local reached = not Services.active and in_cab and (distance(at,j.pickup)<=Pickup.radius
            or (j.spot ~= nil and distance(at,j.spot :: Point)<=Pickup.radius) or j.phase=="board")
        if Journal.approach(record,reached) then
            local rated = Pay.driverCancel(j.ticket,j.boarded==true)
            Journal.finish(record,"Passenger cancelled","Pickup deadline exceeded",nil,
                if rated then Stats.cancelStars(j.boarded==true) else nil,Stats.rating())
            if shift then (shift :: Shift).stop = nil end
            end_job("Passenger cancelled - late pickup",true)
            return
        end
    end
    if Services.active then return end
    if j.choice ~= nil and not j.choice.done and j.phase ~= "choose_dest" then
        Pick.choose_tick(j.choice :: Pick.Choice, dt)
    end

    if j.phase == "pickup" then
        local range=if j.info.kind=="Group" then Groups.approach else SPAWN_RANGE
        if distance(at, j.pickup) > range or j.timer < 0 then
            return
        end
        if j.spot == nil or not j.door_done then
            local state = Spot.settle(j, distance(at, j.pickup))
            if state == "failed" then
                if j.ticket.pair then shared_failure(j,"Pickup spot unavailable") return end
                end_job(Text.get(Text.TRIP_CANCELED), true)
                return
            end
            if state ~= "done" then
                return
            end
        end
        if j.info.kind=="Group" then j.variant="street" end
        -- Leave a frame between pavement selection and the first group create.
        if j.info.kind=="Group" and not j.spawnPrepared then
            j.spawnPrepared=true
            return
        end
        if not make_fare(j) then
            j.timer = -RETRY_EVERY
            if not j.waiting_said then
                j.waiting_said = true
                leg_line(j)
            end
        end
        return
    end

    if j.phase=="find" then
        find_spawn(j)
        return
    end

    if j.phase=="wait" and j.info.kind=="Group" and not j.dest then
        local state=Party.tick(j,at,in_cab,dt,make_fare,find_spawn,keep_seated)
        local p=j.party
        if p.failed and not j.reduced then reduced(j,p.failed,true) end
        if j.boarded then Condition.start(record,cab) end
        if not state then return end
        if state=="start" then
            j.boardingAt=U.clock
            Marks.end_route()
            if not record.arrived then Journal.approach(record,true) end
            return
        end
        if state=="lost" or state=="blocked" then group_abort(j,"Group boarding failed") return end
        if state=="both" then
            j.first=p.fare
            j.firstSeat=p.b
            call("PED::SET_PED_CAN_RAGDOLL","h,b->",j.first,false)
            p.fare=nil
        else
            if state=="other" then
                Party.release(j.fare,cab)
                j.fare,j.model,j.seat=p.fare,p.model,p.seat
                p.fare=nil
            end
            if not j.reduced then reduced(j,"Boarding timeout") end
        end
        Party.close(j)
        j.tracker=nil
        j.phase="board"
        j.stood_at=at
        j.timer=U.clock-(j.boardingAt or U.clock)
    end

    if j.phase == "wait" then
        local fare = j.fare :: string
        local fp = position(fare)
        if fp == nil then
            return
        end
        if j.walking then
            local state = Walk.tick(fare, dt)
            if state ~= "walking" then
                j.walking = false
                log(string.format("fare walk done: %s, %.0f m from the spot, %.1f m above it, waits: %s", state,
                    distance(fp, j.spot :: Point), fp.z - (j.spot :: Point).z, wait_on(j, fare)))
            end
        end
        local d = distance(at, fp)
        local v = speed(cab)
        -- The stop stays the target until the fare is in sight: the route does not jump at the last corner.
        if not j.shown and d < SHOW_FARE then
            j.shown = true
            Marks.target(Marks.STYLE_FARE, fp, fare, Marks.NAME_FARE)
        end
        if j.on_phone and not keeps(j) and in_cab and d < PHONE_AWAY and not j.porch and unwait(j, fare) then
            j.phone_away = true
            j.noticed = true
            log(string.format("the cab is near (%.0f m): the phone is away, %s", d, wait_on(j, fare)))
        end
        if not j.noticed and in_cab and not j.porch and not j.on_phone and not j.unwaiting and d < HAIL_FAR and j.meeting == nil
            and not j.walking then
            j.noticed = true
            log(string.format("the cab is near (%.0f m): the fare turns to it, %s", d, wait_on(j, fare)))
        end
        if j.porch and not j.walking and in_cab and distance(at, j.spot :: Point) < PORCH_START
            and unwait(j, fare) then
            j.porch = false
            local up = fp.z - (j.spot :: Point).z
            if Walk.start(fare, j.spot :: Point, 0.5, false, if up > UPPER_FLOOR then 1.0 else nil) then
                j.walking = true
                j.from_door = true
                log(string.format("the cab is near: the fare walks out from the door, %.0f m", distance(fp, j.spot :: Point)))
            end
        end
        -- After a crash the cab rolls on without its driver: the fare waits for the player.
        if j.meeting ~= nil then
            if not in_cab or v > MEET_GIVE_UP or d > BOARD_RANGE * 1.5 then
                j.meeting = nil
                Walk.forget(fare)
                call("TASK::CLEAR_PED_TASKS", "h,b->", fare, false)
                log(string.format("%s (%.1f m/s, %.0f m): fare waits again: %s",
                    if in_cab then "cab went on" else "driver off the cab", v, d, wait_on(j, fare)))
            else
                Walk.tick(fare, dt)
                j.meet_aim = (j.meet_aim or 0) + dt
                if (j.meet_aim :: number) > 2 and distance(j.meeting :: Point, at) > 6 then
                    j.meet_aim = 0
                    j.meeting = at
                    Walk.start(fare, at, 3)
                end
            end
        elseif in_cab and not j.walking and d < MEET_RANGE and v >= STOPPED and v < MEET_SPEED
            and unwait(j, fare) then
            if Walk.start(fare, at, 3) then
                j.porch = false
                j.meeting = at
                j.meet_aim = 0
                log(string.format("fare walks toward the rolling cab (%.1f m/s, %.0f m)", v, d))
                hail(j, fare, cab, d)
            end
        end
        Board.stop_line(in_cab and (j.meeting ~= nil or j.walking) and d < MEET_RANGE, v)
        local far_out = j.walking and (math.abs(fp.z - at.z) > UPPER_FLOOR or (j.from_door and d > DOOR_ENTER))
        j.still = if v < STOPPED then (j.still or 0) + dt else 0
        if in_cab and d < BOARD_RANGE and v < STOPPED and (d < STANDS_NEAR or (j.still :: number) >= STANDS_SECONDS)
            and not j.porch and not far_out and unwait(j, fare) then
            local seats, side = rear_seats(cab, fare, j.ticket.pair)
            if j.ticket.pair then
                local usable={}
                for _,index in seats do
                    if Group.available(cab,index,j.firstSeat) then table.insert(usable,index) end
                end
                seats=usable
                if #seats<(if j.via then 2 else 1) then
                    if j.first and record.arrivedAt and U.clock-record.arrivedAt<Groups.retry then
                        j.tracker="One seated, one delayed"
                        return
                    end
                    shared_failure(j,"Seat no longer available")
                    return
                end
                j.tracker=nil
            end
            if #seats == 0 then
                log("pickup aborted: no reachable seats remain")
                j.record.reason = "No free passenger seat"
                end_job("No free passenger seat", true)
                return
            end
            j.seats = seats
            j.side = side
            log(string.format("fare on the %s, %.0f m away, seats %s", side, d, table.concat(seats, ",")))
            if j.walking or j.meeting ~= nil then
                -- The walk outlives the enter task: seated, the fare would get out to finish it.
                j.walking = false
                j.meeting = nil
                Walk.forget(fare)
                call("TASK::CLEAR_PED_TASKS", "h,b->", fare, false)
            end
            j.boardingAt=j.boardingAt or U.clock
            j.stood_at = at
            enter(j, fare, cab)
            hail(j, fare, cab, d)
            Marks.end_route()
            j.phase = "board"
        elseif j.unwaiting and j.unwait_at ~= U.clock and Fare.unwait(fare) then
            j.unwaiting = false
            log("nothing came of it: the fare waits again: " .. wait_on(j, fare))
        end
        return
    end

    if j.phase == "board" then
        local fare = j.fare :: string
        local oks, seated = call("PED::IS_PED_SITTING_IN_VEHICLE", "h,h->b", fare, cab)
        seated = oks and seated == true
        local held = seated or Board.on_seat(fare, cab)
        j.held_at = if held then j.held_at or j.timer else nil
        Board.stop_line(in_cab and not held, speed(cab))
        if not seated then
            local okv, inside = call("PED::IS_PED_IN_VEHICLE", "h,h,b,b,b->b", fare, cab, false, false, false)
            local holds = false
            for _,s in Cabs.indices(cab) do
                local okp, who = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", cab, s)
                holds = holds or (okp and who == fare)
            end
            j.on_seat = if okv and inside and holds then (j.on_seat or 0) + dt else 0
            if (j.on_seat :: number) > ON_SEAT_SECONDS then
                log(string.format("fare in a seat for %.0f s, never reported sitting: seated", j.on_seat :: number))
                seated = true
            end
        end
        if seated and j.ticket.pair then
            if (j.via and Group.seat(cab,fare)==nil) or (j.first and not Group.together(j)) then
                j.verifyAt=j.verifyAt or U.clock
                if U.clock-(j.verifyAt :: number)>3 then group_abort(j,"Cannot confirm seats") end
                return
            end
            j.verifyAt=nil
        end
        if seated then
            local seats = {}
            for s = -1, 6 do
                local okp, who = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", cab, s)
                if okp and who == fare then
                    table.insert(seats, tostring(s))
                end
            end
            if j.pillion then
                log("[RydeBike D2] seated after "..(if j.placed then "placement attempt" else "normal mount"))
            end
            Marks.clear()
            log(string.format("fare seated in seat %s after %.1f s (on it after %.1f s)", table.concat(seats, ","), j.timer,
                j.held_at or j.timer))
            Spot.release()
            if j.dest == nil then
                local driver = H.player_ped()
                local greeting = Voice.DRIVER_GREETS[math.random(1, #Voice.DRIVER_GREETS)]
                local driver_first = math.random() < 0.5
                if driver == nil or math.random() >= HELLO_TALK then
                    local gap = talk_gap()
                    Voice.say(driver, greeting, if driver_first then 0 else gap, fare)
                    Voice.say(fare, Voice.FARE_GREET, if driver_first then gap else 0, driver)
                else
                    local hello: Turn = { who = "driver", ped = driver, context = greeting, to = fare, gap = talk_gap() }
                    local old: Turn = { who = "fare", ped = fare, context = Voice.FARE_GREET, to = driver }
                    local turns: { Turn } = {
                        { who = "fare", ped = fare, context = Voice.FARE_ASKS, to = driver, gap = talk_gap(),
                            or_else = if driver_first then { old } else { old, hello } },
                        { who = "driver", ped = driver, context = Voice.DRIVER_ANSWERS, to = fare,
                            after = if j.hailed_at ~= nil then j.hailed_at + HAIL_MEMORY else nil },
                        { who = "fare", ped = fare, context = Voice.FARE_AGREES, to = driver },
                    }
                    if driver_first then
                        table.insert(turns, 1, hello)
                    end
                    Voice.talk("hello", turns)
                end
                log(string.format("the fare is %s, model %s", Mind.who(fare), tostring(j.model)))
            else
                back_line(fare)
            end
            Cabs.seated(cab)
            -- No ragdoll while riding: a crash would throw the fare out. On a bike a fall belongs to it.
            if not Cabs.is_bike(cab) then
                call("PED::SET_PED_CAN_RAGDOLL", "h,b->", fare, false)
            end
            if not j.dest then
                record.row.boardSeconds=(record.row.boardSeconds or 0)+math.floor(U.clock-(j.boardingAt or U.clock)+0.5)
            end
            j.seated_at = U.clock
            j.doors_at = U.clock + 1.5
            if j.dest ~= nil then
                local back = j.dest :: Place
                j.phase = "ride"
                j.timer = 0
                j.unseated = 0
                cab_light(cab, false)
                Marks.target(Marks.STYLE_PLACE, back, nil, Marks.NAME_DEST)
                log("fare back in, on to " .. back.name)
                leg_line(j)
                return
            end
            if j.via then
                local seat=Group.seat(cab,fare)
                if seat==nil then group_abort(j,"Cannot confirm seat") return end
                second_pickup(j,fare,seat)
                return
            end
            if j.first then
                j.both=true
                log(string.format("pair #%d: both seated, routing to shared destination",j.ticket.id))
            end
            local c = j.choice
            if not c or not c.done or not c.length or not c.result then
                end_job("Route unavailable",false)
                return
            end
            j.choice = c
            Condition.start(j.record,cab)
            Journal.notify(if j.both then "Both riders aboard" else "Passenger onboard","Drive to "..j.info.destination)
            j.boarded = true
            j.phase = "choose_dest"
            j.timer = 0
            return
        end
        local fp = position(fare)
        -- Retain an active entry task through a short forward creep. Bound
        -- the total drift, even if the driver inches forward for many ticks.
        local drift=distance(at,j.stood_at :: Point)
        if fp ~= nil and not held and drift > MOVED_ON then
            local near=in_cab and drift<=6 and distance(at,fp)<=6 and speed(cab)<STOPPED
                and math.abs(at.z-fp.z)<UPPER_FLOOR and not j.around and not j.approach
            if not near then
                waits_again(j, fare, fp, "the cab moved on")
                return
            end
        end
        if j.no_way then
            if j.timer > BOARD_LIMIT then
                log("no way to a seat: " .. fare_state(fare, cab))
                if j.ticket.pair then shared_failure(j,"Seat unavailable") return end
                end_job(Text.get(Text.TRIP_CANCELED), true)
            end
            return
        end
        if j.around ~= nil then
            local state = Board.tick(fare, dt)
            if state == "there" then
                enter(j, fare, cab, j.around)
            elseif state == "stuck" and not walk_round(j, fare, cab, j.around :: number, Cabs.side_of_seat(cab, j.around :: number) :: string) then
                j.no_way = true
            end
            return
        end
        if j.approach then
            local state = Walk.tick(fare, dt)
            if state == "walking" then
                return
            end
            j.approach = false
            Walk.forget(fare)
            call("TASK::CLEAR_PED_TASKS", "h,b->", fare, false)
            log("fare walk to the cab's side: " .. state)
            if state == "stuck" then
                j.round = (j.round or 0) + 1
            end
            enter(j, fare, cab, j.seat)
            return
        end
        local okj, jacking = call("PED::IS_PED_JACKING", "h->b", fare)
        local okc, fighting = call("PED::IS_PED_IN_COMBAT", "h,h->b", fare, H.player_ped() or fare)
        local cp = position(cab)
        local d = if fp ~= nil and cp ~= nil then distance(cp, fp) else 0
        if (okj and jacking) or (okc and fighting) or (j.closest < 10 and d > 20) then
            local held = {}
            for s = -1, 6 do
                local okp, who = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", cab, s)
                if okp and exists(who) then
                    table.insert(held, string.format("%d:%s", s, if who == H.player_ped() then "player"
                        elseif who == fare then "fare" else "other"))
                end
            end
            log(string.format("fare gave up boarding: jacking %s, combat %s, %.0f m away, seat %s, seats held %s",
                tostring(jacking), tostring(fighting), d, tostring(j.seat), table.concat(held, ",")))
            log(fare_state(fare, cab))
            end_job(Text.get(Text.TRIP_CANCELED), true)
            return
        end
        if fp ~= nil and cp ~= nil then
            if d < j.closest - 0.3 then
                j.closest = d
                j.stuck = 0
            elseif d > STUCK_RANGE then
                j.stuck += dt
            end
            if j.stuck > STUCK_SECONDS and d < 15 and not j.approached then
                -- The same seat after the walk: a switched seat sends the fare to the other side and back.
                j.approached = true
                local at_side = if Cabs.is_bike(cab) then j.side else Cabs.side_of_seat(cab, j.seat :: number) or j.side
                local side = if at_side ~= nil then Board.beside(cab, at_side :: string) else nil
                if side ~= nil and Walk.start(fare, side :: Point, 1.0) then
                    j.approach = true
                    j.stuck = 0
                    j.closest = math.huge
                    log(string.format("fare stuck %.1f m from the cab: walks to its side first", d))
                    return
                end
            end
            if j.stuck > STUCK_SECONDS and d < 15 and #(j.seats :: { number }) > 0 then
                log(string.format("fare stuck %.1f m from the cab", d))
                Cabs.stuck(cab)
                enter(j, fare, cab)
                return
            end
            -- Getting in (door open, climbing in) is not standing beside the cab.
            local oke, entering = call("PED::IS_PED_IN_VEHICLE", "h,h,b,b,b->b", fare, cab, true, false, false)
            local door_open = false
            for _, door in PASSENGER_DOORS do
                local okr, r = call("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO", "h,i32->f32", cab, door)
                door_open = door_open or (okr and type(r) == "number" and r > 0.05)
            end
            local idle = d <= STUCK_RANGE and not (oke and entering) and not door_open
            j.beside = if idle then (j.beside or 0) + dt else 0
            if j.pillion and idle and speed(cab)>=0.25 then j.beside=0 end
            -- One placement attempt only after the normal task has stalled beside a stopped bike.
            -- The next tick still has to confirm boarding through the normal seat checks.
            if j.pillion and not j.placed and j.seat==0 and not j.ticket.pair and not held
                and in_cab and oke and entering==false and math.abs(fp.z-cp.z)<1.5
                and d<=2.0 and j.timer<BOARD_LIMIT and (j.beside :: number)>BESIDE_SECONDS
                and speed(cab)<0.25 and current_cab()==cab then
                j.beside=0
                local ok,onVehicle=call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",fare,false,false,false)
                local v=Cabs.inspect(cab)
                if ok and onVehicle==false and v.pillion and v.free==1 and v.model==j.pillion then
                    j.placed=true
                    local sent=call("PED::SET_PED_INTO_VEHICLE","h,h,i32->",fare,cab,0)
                    log(string.format("[RydeBike D2] placement attempt sent=%s distance=%.1fm",tostring(sent),d))
                    return
                end
            end
            if (j.beside :: number) > BESIDE_SECONDS and #(j.seats :: { number }) > 0 then
                log(string.format("fare beside the cab for %.0f s, not seated: next seat", j.beside :: number))
                Cabs.stuck(cab, 2)
                enter(j, fare, cab)
                return
            end
        end
        if j.timer > BOARD_LIMIT then
            log("fare did not get in: " .. fare_state(fare, cab))
            if j.ticket.pair then shared_failure(j,"Boarding timed out") return end
            end_job(Text.get(Text.TRIP_CANCELED), true)
        end
        return
    end

    if j.phase == "choose_dest" then
        if j.fare ~= nil then
            keep_seated(j.fare :: string)
        end
        local c=j.choice
        if not c or not c.done or not c.result or not c.length then
            end_job("Route unavailable",false)
            return
        end
        j.choice=nil
        local dest = c.result :: Place
        j.dest = dest
        if j.info then
            local _, actual = Text.offer(j.pickup, nil, dest, c.length or j.ticket.meters)
            j.info.destination = actual.destination
            if not j.ticket.pair then j.info.far=actual.far end
        end
        j.boarded = true
        j.record.row.drop = j.info.destination
        Condition.start(j.record,cab)
        Pay.start(j.ticket)
        j.route_m = c.length or distance(at, dest)
        Journey.start(j.record,j.route_m or j.ticket.meters,distance(at,dest))
        ride_begins(j)
        if not j.dest_marked then
            Pick.mark(dest)
        end
        j.phase = "ride"
        j.timer = 0
        cab_light(cab, false)
        Marks.second(nil)
        Marks.target(Marks.STYLE_PLACE, dest, nil, Marks.NAME_DEST)
        log(string.format("destination %s at %.1f %.1f, %.1f km straight, route %s", dest.name, dest.x, dest.y,
            distance(at, dest) / 1000, if c.length then string.format("%.1f km", (c.length :: number) / 1000) else "?"))
        leg_line(j)
        local sh = shift
        if sh ~= nil then
            sh.stop = dest
        end
        return
    end

    if j.phase == "ride" then
        local fare = j.fare :: string
        local dest = j.dest :: Place
        keep_seated(fare)
        local okSpeed, measured = call("ENTITY::GET_ENTITY_SPEED", "h->f32", cab)
        local velocity = if okSpeed and type(measured) == "number" and measured >= 0 then measured else math.huge
        Pay.tick(dt, velocity)
        if record.journey then Journey.tick(record,dt,velocity,distance(at,dest),in_cab) end
        if Seat.inside == (j.loose == true) then
            j.loose, j.loose_at = not Seat.inside, U.clock
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", fare, not j.loose)
            log(if j.loose then "the driver is out of the cab: the fare's events are free" else "the driver is back in the cab: the fare's events are blocked again")
        end
        if velocity >= STOPPED then
            j.rolled, j.stood, j.stand_warned = (j.rolled or 0) + dt, 0, nil
        elseif record.fuelLeft then
            -- The fuel deadline replaces the 60-second idle timeout here.
            j.stood,j.stand_warned=0,nil
        else
            j.stood = (j.stood or 0) + dt
        end
        phone_tick(j, fare, dt, distance(at, dest))
        local stood = j.stood or 0
        if stood >= STAND_LIMIT and distance(at, dest) >= ARRIVE_RANGE then
            log(string.format("the cab stood %.0f s with the fare aboard: the fare leaves", stood))
            j.record.reason="Passenger waited too long"
            end_job(Text.get(Text.TRIP_CANCELED), true, nil, nil, true)
            return
        elseif stood >= STAND_WARN and not j.stand_warned then
            j.stand_warned = true
            log(string.format("the cab stands %.0f s with the fare aboard: the line says where to again", stood))
            Journal.notify("Rider waiting","Move within 20 seconds",true)
            leg_line(j)
        end
        local sh = shift
        if sh ~= nil and sh.choosing ~= nil then
            plan_tick(sh.choosing :: Plan, dt)
        end
        if j.doors_at ~= nil and U.clock >= (j.doors_at :: number) then
            j.doors_at = nil
            Fare.shut_doors(cab)
        end
        -- The check reads false for single frames (a bump): only a lasting "not seated" counts.
        local oks, seated = call("PED::IS_PED_SITTING_IN_VEHICLE", "h,h->b", fare, cab)
        if oks and not seated then
            if j.unseated == 0 then
                log("fare not seated (watching): " .. fare_state(fare, cab))
            end
            j.unseated += dt
            if j.unseated > UNSEATED_LIMIT then
                log("fare out on the way: " .. fare_state(fare, cab))
                local _, fleeing = call("PED::IS_PED_FLEEING", "h->b", fare)
                local _, fighting = call("PED::IS_PED_IN_COMBAT", "h,h->b", fare, H.player_ped() or fare)
                local fp = position(fare)
                local freed = j.loose == true or (j.loose_at ~= nil and U.clock - (j.loose_at :: number) < LOOSE_MEMORY)
                if fleeing or fighting or freed then
                    local me = H.player_ped()
                    local mp = if me ~= nil then position(me) else nil
                    log(string.format("the fare left the cab by themselves (fleeing %s, fighting %s, their events free %s, the driver %s m from the cab): the game's from here",
                        tostring(fleeing), tostring(fighting), tostring(freed), if mp ~= nil then string.format("%.0f", distance(at, mp)) else "?"))
                    end_job(Text.get(Text.TRIP_CANCELED), true, true, nil, nil, true)
                    return
                end
                if fp == nil or distance(at, fp) > REBOARD_RANGE then
                    log(string.format("no boarding again: fleeing %s, fighting %s, %s m away", tostring(fleeing),
                        tostring(fighting), if fp ~= nil then string.format("%.0f", distance(at, fp)) else "?"))
                    end_job(Text.get(Text.TRIP_CANCELED), true)
                    return
                end
                -- Calm and near: wait for the cab to stop beside them, then they get in again.
                Pay.reboard()
                j.phase = "wait"
                j.unseated = 0
                j.stood = 0
                Marks.target(Marks.STYLE_FARE, fp :: Point, fare, Marks.NAME_FARE)
                return
            end
        elseif j.unseated > 0 then
            log(string.format("fare seated again after %.2f s", j.unseated))
            j.unseated = 0
        end
        if not j.walk_planned and distance(at, dest) < PLAN_AHEAD then
            j.walk_planned = true
            if dest.home and dest.door == nil then
                Fare.plan_ahead(fare, dest, nil, dest.yard, own_house(dest))
            else
                Fare.plan_ahead(fare, dest, dest.front, nil, own_house(dest))
            end
        end
        if in_cab and distance(at, dest) < ARRIVE_RANGE and velocity < STOPPED and current_cab() == cab
            and ((oks and seated) or Board.on_seat(fare, cab)) then
            -- An interrupted exit sequence must not execute this settlement branch twice.
            -- Bypass the 5 Hz health poll before consuming the payment token.
            -- A pending exit is handled by the existing cancellation branch next tick.
            local pull = Condition.tick(j.record,cab,true)
            if pull then return end
            local ready=if j.reduced then Group.confirmed(cab,fare)~=nil else j.both and Group.together(j)
            if j.ticket.pair and not ready then
                j.verifyAt=j.verifyAt or U.clock
                if U.clock-(j.verifyAt :: number)>2 then group_abort(j,"Group incomplete") end
                return
            end
            local result = Pay.finish(j.ticket, cab, Text.area_label(dest),j.record,ready==true,if shift then shift.streak+1 else 0)
            if not result then
                Journal.finish(j.record,"Unconfirmed","Check the payment log",nil,nil,Stats.rating())
                end_job("Payment unconfirmed. Check log.", true)
                return
            end
            Journal.finish(j.record,"Completed",j.record.late>0 and "Late pickup" or "Trip complete",result,nil,Stats.rating())
            local group = j.info and j.info.kind == "Group"
            Cleanup.paid(fare, j.ticket.id, if j.first and not group then 2 else 1)
            if j.first then Cleanup.paid(j.first, j.ticket.id, if group then 2 else 1) end
            local fare_price, tip = result.fare, result.tip
            local route_m = j.route_m or j.ticket.meters
            local rolled = j.rolled or 0
            if rolled >= 10 then
                pace_m += route_m
                pace_s += rolled
                log(string.format("pace: %.1f km in %.0f s of driving, %.1f m/s; the session's %.1f m/s", route_m / 1000, rolled,
                    route_m / rolled, pace()))
            end
            local driver = H.player_ped()
            local turns: { Turn } = { { who = "fare", ped = fare, context = Voice.FARE_BYE, to = driver, hand = true, out = fare } }
            local thanks = if driver == nil then nil elseif tip <= 0 then no_tip_answer(driver, fare)
                else tip_answer(driver, fare, tip >= fare_price * BIG_TIP)
            if driver ~= nil and thanks ~= nil then
                table.insert(turns, { who = "driver", ped = driver, context = thanks, to = fare, gap = BYE_GAP })
            end
            Voice.talk("goodbye", turns)
            local yard = dest.yard
            if j.first then
                -- Do not shuffle across another rider's seat.
                Exit.start(j.first,cab,nil,dest.traffic)
                Exit.start(fare,cab,nil,dest.traffic)
            else
                Exit.start(fare, cab, if dest.home and dest.door == nil then (if yard ~= nil then yard.back else nil)
                    else dest.front, dest.traffic)
            end
            Line.off("leg")
            survey_doors("drop-off", dest)
            j.home_after = own_house(dest)
            if dest.home and dest.door == nil then
                j.yard_after = dest.yard
                log(if dest.yard ~= nil then string.format("no door at this house: %d spots on the lot, back %.1f %.1f",
                    #(dest.yard :: Pick.Yard).spots, (dest.yard :: Pick.Yard).back.x, (dest.yard :: Pick.Yard).back.y)
                    else "no door at this house")
            else
                j.door_after = dest.front
                j.no_way_after = dest.no_way_in
            end
            Marks.clear()
            j.phase = "leave"
            j.timer = 0
        end
        return
    end

    if j.phase == "leave" then
        local fare = j.fare :: string
        local sliding = Exit.sliding(fare, dt, speed(cab) < STOPPED)
        Board.stop_line(sliding and in_cab, speed(cab))
        if sliding then
            j.timer = 0
            return
        end
        local oks, seated = call("PED::IS_PED_SITTING_IN_VEHICLE", "h,h->b", fare, cab)
        local firstOut=true
        if j.first and exists(j.first) then
            local valid,inside=call("PED::IS_PED_SITTING_IN_VEHICLE","h,h->b",j.first,cab)
            firstOut=valid and inside==false
        end
        j.tracker=if not j.first then "Passenger exiting"
            elseif firstOut or (oks and not seated) then "One rider exiting" else "Both riders exiting"
        if (oks and not seated and firstOut) or j.timer > LEAVE_LIMIT then
            local sh = shift
            if sh ~= nil then
                sh.streak += 1
                log("rides in a row: " .. sh.streak)
                Stats.streak(sh.streak)
            end
            end_job(nil)
        end
    end
end

-- The state the app and the ready logic read.
-- What the ride is at, for the log.
function M.trip(): any
    return job
end

function M.cancelReason(j: any): string?
    if j == nil or j ~= job or j.phase == "leave" then return "Trip already ended" end
    if j.record.pull then return "Stop safely" end
    if j.phase == "board" then return "Wait for boarding" end
    if j.boarded then
        local ok, v = call("ENTITY::GET_ENTITY_SPEED", "h->f32", j.cab)
        if not ok or type(v) ~= "number" or not (v >= 0 and v < STOPPED) then
            return "Stop safely to cancel"
        end
    end
    return nil
end

function M.safety(why: string): boolean
    local j = job
    if not j or not j.boarded or j.phase=="leave" or j.record.closed then return false end
    if not Pay.driverCancel(j.ticket,true) then return false end
    Journal.finish(j.record,"Safety cancellation",why,nil,Stats.cancelStars(true),Stats.rating())
    return true
end

function M.driverCancel(j: any): boolean
    if U.paused() or M.cancelReason(j) then return false end
    if not Pay.driverCancel(j.ticket, j.boarded == true) then return false end
    Journal.finish(j.record,"Driver cancelled",j.boarded and "After boarding" or "Before boarding",nil,Stats.cancelStars(j.boarded==true),Stats.rating())
    -- Pay.cancel in end_job is a no-op for the already consumed ticket.
    if shift then (shift :: Shift).stop = nil end
    end_job("Ride cancelled  /  $0  /  " .. Stats.rating(), true)
    return true
end

function M.doing(): string
    return if job ~= nil then "ride: " .. (job :: Job).phase elseif shift ~= nil then "between rides" else "no shift"
end

function M.on_shift(): boolean
    return shift ~= nil
end

function M.busy(): boolean
    return shift ~= nil or job ~= nil
end

function M.fare_aboard(): boolean
    local j = job
    return j ~= nil and (j.first~=nil or (j.boarded==true and j.phase~="leave"))
end

function M.on_ride(): boolean
    return job ~= nil
end

function M.cab(): string?
    return if shift ~= nil then (shift :: Shift).cab else nil
end

function M.patience(): (number, number)
    local j=job
    if j and j.record.fuelLeft and not j.record.closed then return 160,15 end
    return WAITS_SECONDS * (if M.fare_aboard() then 0.5 else 1), WAITS_METRES
end

M.WAITS_METRES = WAITS_METRES

function M.lose_ride()
    if job then (job :: Job).record.reason = "Driver away too long" end
    end_job(Text.get(Text.TRIP_CANCELED), true)
end

function M.back()
    local j = job
    if j == nil then
        return
    end
    leg_line(j)
    if M.fare_aboard() then
        back_line(j.first or j.fare)
    end
end

function M.serviceCab(): string?
    local cab=current_cab()
    if job or Offer.pending() or (shift and cab~=(shift :: Shift).cab) then return nil end
    return cab
end

function M.skipStop(j: any)
    if j==job and Services.active and j.phase=="pickup" then
        Services.stop()
        Marks.target(Marks.STYLE_PLACE,j.pickup,nil,Marks.NAME_PICKUP)
        leg_line(j)
        Journal.notify("Stop skipped","Drive to pickup")
    end
end

function M.can_start(): boolean
    return current_cab() ~= nil
end

M.at_wheel = at_wheel
M.start_shift = start_shift
M.stop_shift = stop_shift

function M.dismissal(): string?
    local why = dismissed
    dismissed = nil
    return why
end
M.offline_text = offline_text

function M.shift_tick(dt: number)
    U.real_tick()
    Tiers.monitor(M.cab())
    if Services.active and not job and dt>0 then
        if not shift then Marks.tick(dt) end
        if U.clock>=(Services.driverCheck or 0) then
            Services.driverCheck=U.clock+0.5
            local cab=current_cab()
            if not U.exists(Services.active.cab) then Services.stop()
            elseif not shift and not cab then Services.stop()
            else Services.tick(cab) end
        end
    end
    if shift and not Seat.inside then
        local other = current_cab()
        if other and other ~= (shift :: Shift).cab then
            if not job and not Offer.pending() and not Profiles.dev() then
                stop_shift(nil)
            else
                dismissed = "driver changed vehicles"
            end
            return
        end
    end
    shift_tick(dt)
    local sh = shift
    if sh ~= nil then
        Donor.tick(sh.cab, dt)
    end
end

function M.ride_tick(dt: number)
    if dismissed then return end
    local j = job
    if j ~= nil then
        step(j, dt)
    end
end

return M
