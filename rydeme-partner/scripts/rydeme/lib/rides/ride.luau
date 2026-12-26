--!strict
local Profiles=require("rydeme/career/profiles")
local Career=require("rydeme/career/career")
-- A shift and its rides: one fare after another, from the pickup to the stop.

local Party = require("rydeme/rides/party")
local Group = require("rydeme/dispatch/group")
local Groups = require("rydeme/core/config").groups
local rideName = require("rydeme/core/config").rideName
local Services = require("rydeme/economy/services")
local Journey = require("rydeme/driving/journey")
local Demand = require("rydeme/dispatch/demand")
local H = require("vise_helpers")
local Pick = require("rydeme/locations/pick")
local Peds = require("rydeme/passengers/peds")
local Cabs = require("rydeme/vehicles/cabs")
local Board = require("rydeme/passengers/boarding")
local Fare = require("rydeme/passengers/fare")
local Cleanup = require("rydeme/passengers/cleanup")
local Walk = require("rydeme/passengers/walk")
local Nav = require("rydeme/locations/nav")
local Donor = require("rydeme/passengers/donor")
local Tiers = require("rydeme/dispatch/tiers")
local Condition = require("rydeme/driving/condition")
local Journal = require("rydeme/notifications/journal")
local Pickup = require("rydeme/core/config").pickup
local Pay = require("rydeme/economy/pay")
local Text = require("rydeme/ui/text")
local Marks = require("rydeme/locations/marks")
local Voice = require("rydeme/passengers/voice")
local Conversation = require("rydeme/passengers/speech")
local Mind = require("rydeme/passengers/mind")
local Stats = require("rydeme/storage/stats")
local Doors = require("rydeme/locations/doors")
local Spot = require("rydeme/locations/spot")
local Line = require("rydeme/ui/line")
local Seat = require("rydeme/vehicles/seat")
local Vans=require("rydeme/vans/control")
local Offer = require("rydeme/dispatch/offer")
local Exit = require("rydeme/passengers/exit")
local U = require("rydeme/core/util")
local Behaviour = require("rydeme/passengers/behaviour")
local Passenger = require("rydeme/passengers/manager")
local Pilot = require("rydeme/passengers/pilot")

local call, log, hud = U.call, U.log, U.hud
local distance, position, speed, exists = U.distance, U.position, U.speed, U.exists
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
local SHOW_FARE = 40
local BOARD_RANGE = 40
-- Stops keep 25 m from a crossing's centre: within this range the cab stands clear of it.
local ARRIVE_RANGE = 9
local STOPPED = Behaviour.STOPPED
-- A lower speed gate comes too late: braking hard, the cab stands before the fare sets off.
local MEET_RANGE, MEET_SPEED, MEET_GIVE_UP = Behaviour.MEET_RANGE, 10.0, 14.0
-- A fare on the phone needs some seconds to put it away.
local PHONE_AWAY = 45
local HAIL_FAR = 40
-- A cab that stands this long with the fare aboard loses the ride; at STAND_WARN the line says where to again.
local STAND_LIMIT, STAND_WARN = 60, 40
-- With the driver out the fare's events are free. A fare who leaves the cab then, this soon after, or fleeing
-- or fighting, is the game's: the ride is over.
local LOOSE_MEMORY = 5
local WAITS_SECONDS, WAITS_METRES = 120, 50
local FIRST_FARE_DELAY = 3
local SEARCH_SAID = 4
local RETRY_EVERY = Passenger.RETRY_EVERY
local BOARD_LIMIT = 30
-- Planned only near the stop: from farther off the cab's halt and the walk's start are not known yet.
local PLAN_AHEAD = 20
local PORCH_START = 80
local LEAVE_LIMIT = 10
-- The enter task alone over a long walk runs out of time or into obstacles.
local DOOR_ENTER = 12
-- A moment of slow rolling is no stop: the fare would step onto the road.
local STANDS_SECONDS, STANDS_NEAR = 1, 12
local MOVED_ON = 3
local UPPER_FLOOR = Spot.UPPER_FLOOR
local PASSENGER_DOORS = Fare.PASSENGER_DOORS

type Point = { x: number, y: number, z: number }
type Place = Pick.Place

type Job = Behaviour.Job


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
type Plan = { bookingRevision:number?, bookingTier:number?, airport:string?, ratingRange:number?, maxRide:number?, kind: string?, via: Pick.Choice?, via3: Pick.Choice?, checked: boolean?, info: any?, quote: any?, pick: Pick.Choice, dest: Pick.Choice?, wide: boolean, wish: number, lo: number, hi: number,
    floor: number?, done: boolean }
-- After a decline the next offer waits (offer_at): hammering Decline must not spin through the town.
-- `parting`: when the last ride ended at its stop, until the goodbye there is over.
type Shift = { vans:boolean?, offerEpoch:number?, offerGeneration:number?, premiumOnly:boolean?, eligibilityAt:number?, cab: string, streak: number, next_at: number?, choosing: Plan?, offered: Plan?, alt: Plan?, ready: Plan?,
    offer_at: number?, searching: number?, stop: Place?, away: boolean?, parting: number? }
local DECLINE_PAUSE = 3 -- minimum
local shift: Shift? = nil
local dismissed: string? = nil

local function plan_cancel(p: Plan?)
    if p ~= nil then
        Pick.cancel(p.pick)
        Pick.cancel(p.via)
        Pick.cancel(p.via3)
        Pick.cancel(p.dest)
        if p.extension then Pick.cancel(p.extension) end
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
    local total=(d.length :: number)+(if via then via.length or 0 else 0)
    if p.via3 then
        if not via or not p.via3.result or not p.via3.length or distance(p.via3.result,d.result)<Groups.minGap then return nil,nil,nil end
        total+=p.via3.length
    end
    if p.chain then
        for i=2,#p.chain do total+=p.chain[i].length end
    end
    return p.pick.result, d.result, total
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

-- Stats.tick is the generation boundary. Ordinary cancellation still owns a live cab.
function M.forget_world()
    Board.forget_world()
    Exit.forget_world()
    Cabs.forget_world()
    Donor.forget_world()
    Doors.forget_world()
    Fare.forget_world()
    Pilot.reset(job)
    Cleanup.reset()
    dismissed = nil
end

local function end_job(text: string?, failed: boolean?, fled: boolean?, dragged: boolean?, angry: boolean?, own: boolean?, technical:boolean?)
    local j = job
    if j == nil then
        return
    end
    Voice.stopAmbient()
    local currentWorld = j.ticket.generation == Stats.generation()
    if currentWorld then
        if j.phone_out and Pilot.safe(j.fare) and Cleanup.matches(j.fare,j.cab,j.ticket) then Behaviour.phone_off(j) end
        Party.close(j)
    end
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
    if currentWorld then
        Nav.drop(j.spot_ask)
        Nav.drop(j.door_ask)
        Spot.release()
        Passenger.release(j, failed, fled, dragged, angry, own)
        if exists(j.cab) then
            cab_light(j.cab, true)
        end
    end
    job = nil
    if text ~= nil then
        Line.note(text, failed)
    end
    local sh = shift
    if sh ~= nil then
        if failed then
            if not technical and sh.streak > 0 then
                log(string.format("the run of %d rides in a row ends", sh.streak))
            end
            if not technical then sh.streak = 0 end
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
    end_job(why,true,nil,nil,nil,nil,true)
end

local function stop_shift(text: string?, failed: boolean?)
    if shift == nil and job == nil then
        return
    end
    if shift ~= nil then
        local sh = shift :: Shift
        if sh.vans then Vans.stop() end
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

-- Open grounds are houses in the data but have a name: not a home.
local function own_house(p: Place): boolean
    return p.home == true and (p.label or 0) == 0
end

local BookingPref=require("rydeme/storage/preferences")
local BookingCareer=require("rydeme/career/career")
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

local Context = require("rydeme/dispatch/context")
local seeded=false
local function plan_ride(from: Point)
    if not seeded then
        math.randomseed(math.floor(U.clock*1000 + from.x*7 + from.y*13) + Pick.session*7919)
        seeded=true
    end
    local sh = shift
    local quote = if sh then Tiers.choose(Tiers.check(sh.cab)) else nil
    local seats=if quote then Group.capacity(sh.cab) else 0
    local multi=seats>=2
    local roll=math.random()
    local kind = if multi then Group.draw(quote.name,Stats.now,roll) else "Solo"
    local airport=Profiles.value(7)
    if airport and airport~="Off" and Profiles.booking()=="Random" then kind="Solo" end
    local ok,hour = call("CLOCK::GET_CLOCK_HOURS","->i32")
    local ratingRange=Group.range(Stats.now)
    local limit,approach=Context.limits(from,ratingRange)
    -- Explicit Developer distance filter. Keep fixed airport and multi-drop fixtures intact.
    local shortTest=Profiles.value(5)=="Short" and not Profiles.dropRange() and airport=="Off"
    local band,wish = draw_wish(limit)
    if shortTest then
        band=RIDE_BANDS[1]
        limit=math.min(limit,band.hi)
        wish=band.lo+math.random()*(limit-band.lo)
    end
    local p = Context.new(from,if ok and type(hour)=="number" then hour else 12,
        Donor.get()~=nil,kind,band.lo,band.hi,wish,airport,sh and sh.lastPurpose,sh and sh.lastPickup,sh and sh.lastDrop)
    p.quote=quote
    p.bookingRevision,p.bookingTier=BookingPref.bookingRevision,BookingCareer.benefits(Stats.now).index
    if not p.airport then
        p.stopSeats=seats
        p.dropRange=Profiles.dropRange()
        p.ratingRange,p.maxRide,p.maxPickup=ratingRange,limit,approach
        p.priority,p.preferred=BookingPref.purposeWeights(Stats.now,limit)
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
        ticket = ticket, info = p.info, via3 = if p.via3 then p.via3.result else nil, via = if p.via then p.via.result else nil,
        record = Journal.begin(ticket,p.info,math.max(p.pick.length or 0,distance(here,pickup)),Stats.now.stars,Stats.now.reviews),
        phase = "pickup",
        cab = cab,
        pickup = pickup,
        choice = p.dest, chain=p.chain,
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
    Line.leg(if Services.active then "Service stop / "..Services.active.point.name elseif p.info.via then Text.pickupLine(pickup,p.info.pickup,"first") else Text.go_to(pickup, here))
end

local function begin_pickup(sh: Shift, from: Point)
    sh.choosing = plan_ride(from)
end

-- At a stop the cab plans from that stop's gate: from the end of a track every route comes back empty.
local function from_cab(sh: Shift, here: Point): Point
    return if sh.stop ~= nil then start_from(here, sh.stop :: Place) else here
end

local function retry_search(sh,reason)
    local wait=if Profiles.dropRange() and Profiles.value(10)=="Instant" then 1 else math.random(10,20)
    sh.next_at=U.clock+wait
    log("Context waiting "..wait.."s / "..reason)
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
    if p.bookingRevision~=BookingPref.bookingRevision or p.bookingTier~=BookingCareer.benefits(Stats.now).index
        or (p.ratingRange and p.ratingRange~=Group.range(Stats.now)) then
        -- Only unpublished plans can be replaced after a preference change or promotion.
        plan_cancel(p)
        sh.next_at=U.clock
        return
    end
    local profile = Tiers.check(sh.cab)
    sh.premiumOnly=Tiers.premiumOnly(profile)
    local forced=Profiles.booking()
    if forced and forced~="Random" and p.kind~=forced then
        plan_cancel(p)
        retry_search(sh,"No "..rideName(forced).." route")
        return
    end
    local capacity=if p.kind=="Solo" then 1 else Group.capacity(sh.cab)
    local range=Profiles.dropRange()
    local pickups=if p.via3 then 3 elseif p.via then 2 else 1
    local drops=if p.chain then #p.chain else 1
    if range and (math.min(capacity,drops)<range[1] or drops>range[2]
        or pickups~=(range.pickups or 1) or (range.pickups and p.kind~="Shared")) then
        plan_cancel(p)
        retry_search(sh,"Looking for "..Profiles.value(3))
        return
    end
    if (p.kind~="Solo" and capacity<math.max(2,pickups))
        or not Group.allowed(p.kind,Stats.now)
        or (p.quote and not Tiers.valid(sh.cab,p.quote,profile)) then
        plan_cancel(p)
        retry_search(sh,"Service or seats unavailable")
        return
    end
    local quote = p.quote or Tiers.choose(profile)
    if not quote then
        plan_cancel(p)
        sh.searching=nil
        Line.off("search")
        sh.next_at=U.clock+5
        return
    end
    if p.chain and #p.chain>capacity then
        while #p.chain>capacity do table.remove(p.chain) end
        local _,_,updated=planned(p)
        length=updated
    end
    p.quote = quote
    if not p.airport and not range and Profiles.value(5)=="Short" and (length :: number)>RIDE_BANDS[1].hi then
        plan_cancel(p)
        retry_search(sh,"Looking for a short ride")
        return
    end
    sh.offerEpoch,sh.offerGeneration=Profiles.epoch,Stats.generation()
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
    if p.via3 then
        local third=p.via3.result :: Place
        Pick.mark(third)
        local _,stop=Text.offer(third,p.via3.length,d,length :: number)
        card.via3,card.leg3,card.leg3Meters=stop.pickup,stop.near,p.via3.length
        route="1. "..card.pickup.."~n~2. "..card.via.."~n~3. "..card.via3.."~n~"..card.destination.." "..card.far
    end
    if p.chain then
        card.drops={}
        route="Pickup "..card.pickup.." "..card.near
        if card.via then route..="~n~Pickup 2 "..card.via.." "..card.leg end
        if card.via3 then route..="~n~Pickup 3 "..card.via3.." "..card.leg3 end
        for i,leg in p.chain do
            if i>1 then Pick.mark(leg.result) end
            local _,detail=Text.offer(q,nil,leg.result,leg.length)
            table.insert(card.drops,{name=detail.destination,km=detail.far})
            route..="~n~Drop "..i.." "..detail.destination.." "..detail.far
        end
        d=p.chain[#p.chain].result
    end
    card.kind=p.kind or "Solo"
    card.pax=if card.kind=="Shared" then pickups else capacity
    card.car = profile.name
    card.rideId = quote.name
    card.surge,card.bonus,card.demand,card.extra=demand.rate,price-base,demand.reason,extra
    card.distanceBonus=Pay.distanceBonus(length,quote.rate,1)
    local note=if demand.rate>1 then string.format("Surge %.2fx +$%d",demand.rate,price-base) else ""
    if card.distanceBonus>0 then note..=(if note=="" then "" else " / ").."Distance up to +$"..card.distanceBonus end
    if extra>0 then note=note..(if note=="" then "" else " / ").."Stop +"..extra.."s" end
    if Profiles.dev() then note="TEST / No payout"..(if note~="" then " / "..note else "") end
    if note~="" then
        card.note=note
        route=route.."~n~"..note
    end
    log(string.format("quote %s $%d + $%d surge %.2fx stop +%ds",quote.name,base,price-base,demand.rate,extra))
    card.purpose,card.context=p.purpose,Pilot.tripContext(p)
    card.displayPurpose=p.displayPurpose or p.purpose
    card.heading=rideName(quote.name).." / "..card.displayPurpose
    card.title=card.heading.."  $"..price
    card.test=Profiles.dev()
    card.minutes=math.max(1,math.ceil(Journey.estimate(length,demand)/60))
    card.amount="$"..price
    card.footer=rideName(card.kind).."  /  "..(if card.via then pickups.." pickups" else "1 pickup")
    if card.drops then card.footer=rideName(card.kind).."  /  "..#card.drops.." drops" end
    route=(if card.pax==1 then "1 rider" else card.pax.." riders").." / "..rideName(card.kind).."~n~"..route
    sh.lastPurpose,sh.lastPickup,sh.lastDrop=p.id,q.slot,d.slot
    p.info = card
    Offer.start(card.title .. "~n~" .. route, q, d, card)
end

-- Fresh samples for driver-initiated actions, independent of the background
-- safety poll. A missing wanted-level read cannot authorize a benefit.
local function driverClear():boolean
    return not Career.status() and Career.canSignIn(H.player_ped())==true
end

-- A different ride may have filled even one seat since the offer was issued.
-- A spare seat elsewhere is not proof the vehicle is empty.
local function readyForPickup(cab:string,count:number):boolean
    if not Seat.inside or not Seat.sits or current_cab()~=cab or not exists(cab) then return false end
    local v=Cabs.inspect(cab)
    if v.reason or v.free<count or (count>1 and Group.capacity(cab)<count) then return false end
    local indices=Cabs.indices(cab)
    for i=1,v.seats do
        local index=indices[i] or i-1
        local ok,free=call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",cab,index)
        if not ok or free~=true then return false end
    end
    return true
end

function M.declineBalance(c:any):any?
    local sh=shift
    if not sh or not sh.offered or sh.streak<=0 or not c or c~=Offer.peek() or not c.started
        or Career.benefits(Stats.now).declines==0 then return nil end
    if not driverClear() or not readyForPickup(sh.cab,c.info.pax or 1) then return nil end
    return Stats.allowances()
end

-- Preferences apply to future plans. Recheck only the displayed booking's
-- identity, safety, vehicle, service eligibility and actual seat capacity.
local function validOffer(sh:Shift,p:Plan):boolean
    return shift==sh and sh.offered==p and not dismissed and Seat.sits and current_cab()==sh.cab
        and Context.donorOK(p,Donor.get()~=nil) and Tiers.valid(sh.cab,p.quote,nil,true)
        and (p.kind=="Solo" or Group.capacity(sh.cab)>=p.info.pax)
end

local function validateOffer(answer:string,balance:any):string?
    local sh=shift
    local p=sh and sh.offered
    if not sh or not p or dismissed or Profiles.epoch~=sh.offerEpoch or not Stats.current(sh.offerGeneration) then
        return "withdraw"
    end
    -- shift_tick already monitors the vehicle. Force a fresh physical inspection
    -- before accepting, spending a benefit, or breaking an existing streak.
    if (answer=="accept" or answer=="keep" or sh.streak>0) and not validOffer(sh,p) then return "withdraw" end
    if answer=="keep" then
        local c=Offer.peek()
        if not driverClear() or not readyForPickup(sh.cab,p.info.pax or 1) then return "withdraw" end
        if not c or sh.streak<=0 or not balance or not Stats.spendAllowance("decline",balance,function()
            return Offer.peek()==c and c.info==p.info and sh.streak>0 and Profiles.epoch==sh.offerEpoch
                and Stats.current(sh.offerGeneration) and validOffer(sh,p)
                and readyForPickup(sh.cab,p.info.pax or 1) and driverClear()
        end) then
            if c and c.keep then c.protectionFailed=true end
            Journal.notify("Protection unavailable","Review the current offer")
            return nil
        end
    end
    return answer
end

local function offer_tick(sh: Shift, dt: number)
    local answer = Offer.tick(dt, Seat.sits, sh.cab,validateOffer)
    if answer == nil then
        return
    end
    local p = sh.offered :: Plan
    sh.offered = nil
    if answer == "accept" then
        log("C accepted "..p.purpose)
        start_ride(sh.cab, p)
        return
    end
    if answer == "withdraw" then
        if not Services.active then Marks.clear_all() end
        log("stale offer skipped: vehicle, seat or service changed")
    end
    local ordinary=answer=="expired" or answer=="decline"
    if ordinary then Stats.offer(answer) elseif answer=="keep" then Stats.offer("decline") end
    Journal.notify(if answer=="expired" then "Booking missed" elseif answer=="withdraw" then "Booking unavailable" else "Booking declined",
        if answer=="keep" then "Streak preserved" elseif answer=="decline" then "" else "No rating penalty")
    plan_cancel(p)
    if ordinary and sh.streak > 0 then
        log(string.format("the run of %d rides in a row ends", sh.streak))
        sh.streak = 0
    end
    -- Keep Home's Go offline action reachable even with Instant test timing.
    local delay = dispatchWait(math.max(DECLINE_PAUSE,Demand.delay()) + Stats.delay(),sh.premiumOnly)
    sh.offer_at = U.clock + math.max(DECLINE_PAUSE,delay)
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
    if cab and Vans.enabled() then
        local reason=Vans.restriction(cab)
        if reason then dismissed=reason return end
        Vans.beginShift()
        shift={cab=cab,vans=true,streak=0,next_at=U.clock+1}
        log("shift started: RydeVans only")
        return
    end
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
        local kind=Profiles.booking()
        if kind=="Group" or kind=="Shared" then
            if not Group.allowed(kind,Stats.now) then
                dismissed=rideName(kind).." off / Check preferences"
                return
            end
            local range=Profiles.dropRange()
            if range and (range.pickups==3 or range[1]==3) and Group.capacity(cab)<3 then dismissed="Three free seats required" return end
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
    shift = { premiumOnly=Tiers.premiumOnly(check), cab = cab, streak = 0, next_at = U.clock + dispatchWait(math.max(FIRST_FARE_DELAY,Demand.delay()) + Stats.delay(),Tiers.premiumOnly(check)) }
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
    if sh.vans then
        updateMarks(sh.cab,dt)
        local reason=Vans.dispatch(sh,dt,Seat.inside and Seat.sits and at_wheel())
        if reason then dismissed=reason end
        return
    end
    -- Pause idle dispatch only. Accepted trips use the separate ride state machine.
    local unavailable=not Seat.inside or not Seat.sits or not at_wheel()
    if not unavailable and sh.offered and U.clock>=(sh.eligibilityAt or 0) then
        sh.eligibilityAt=U.clock+0.75
        unavailable=not Tiers.valid(sh.cab,sh.offered.quote,nil,true)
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

local REBOARD_RANGE = 60

-- A fare who stops short cannot reach that seat (the car may lack it).
local STUCK_SECONDS, STUCK_RANGE = 4, 2.5
-- At the car and not sitting: no way in from there (a van's rear bench).
local BESIDE_SECONDS = 5
-- On some bikes the game never reports sitting.
local ON_SEAT_SECONDS = 2
local function leg_line(j: Job)
    if not Seat.inside then
        return
    end
    local here = position(j.cab)
    if Services.active then Line.leg("Service stop / "..Services.active.point.name)
    elseif j.phase == "ride" then
        if j.stopIndex or j.info.via then
            local i=j.stopIndex or 1
            local last=not j.chain or i==#j.chain
            local count=j.record.row.riders or 1
            local who=if not last or i==count then "passenger "..i
                elseif i==1 then "all "..count.." passengers" else "passengers "..i.." and "..count
            Line.leg("Drop off ~o~"..who.."~s~ at ~o~"..j.info.destination.."~s~.")
        else Line.leg(Text.ride_to(j.dest :: Place,here)) end
    elseif j.phase == "pickup" or j.phase == "find" or j.phase == "wait" then
        if j.info.via then
            local name=if j.third then j.info.via3 elseif j.first then j.info.via else j.info.pickup
            Line.leg(Text.pickupLine(j.pickup,name,if j.third then "third" elseif j.first then "second" else "first"))
        else Line.leg(Text.go_to(j.pickup,here)) end
    end
end

-- Reuse the complete spawn, spot search, walk and board path with clean per-stop state.
-- Only trip-level state and ownership of the seated passenger cross this boundary.
local function next_pickup(j: Job, fare: string, seat: number)
    local via=j.via :: Place
    Behaviour.phone_off(j)
    Board.forget(fare)
    Walk.forget(fare)
    Nav.drop(j.spot_ask)
    Nav.drop(j.door_ask)
    Condition.start(j.record,j.cab)
    Pay.start(j.ticket)
    Journal.nextPickup(j.record,if j.first then j.info.leg3Meters else j.info.legMeters,j.first~=nil)
    job={
        ticket=j.ticket,record=j.record,info=j.info,cab=j.cab,boarded=true,
        -- Keep prior pickups in exit order. The latest passenger owns the final fare.
        first=j.first or fare,firstSeat=j.firstSeat or seat,third=if j.first then fare else nil,
        sibling=if j.first then fare else nil,via=j.via3,pickup=via,phase="pickup",choice=j.choice,chain=j.chain,
        wish=j.wish,band_lo=j.band_lo,band_hi=j.band_hi,dest_marked=true,
        timer=0,tries=0,waiting_said=false,unseated=0,closest=math.huge,
        stuck=0,nobody_said=false,walking=false,
    }
    if shift then (shift :: Shift).stop=via end
    cab_light(j.cab,false)
    Marks.target(Marks.STYLE_PLACE,via,nil,Marks.NAME_PICKUP)
    leg_line(job :: Job)
    log(string.format("pair #%d: seated in %d, heading to pickup %d",j.ticket.id,seat,if j.first then 3 else 2))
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

-- Only recover a failed final pickup at the stop, never a rider lost on the road.
local function shared_failure(j: Job,why: string)
    local cab=j.cab
    local at=position(cab)
    if not j.first or j.via or j.both or not j.record.arrived or j.record.closed or j.record.pull
        or not Seat.sits or not at or speed(cab)>=STOPPED or not Group.confirmed(cab,j.first)
        or math.min(distance(at,j.pickup),distance(at,j.spot or j.pickup))>BOARD_RANGE then
        group_abort(j,why)
        return
    end
    if j.fare and Group.confirmed(cab,j.fare) then group_abort(j,"Seats unclear") return end
    if j.third then
        local seat=Group.confirmed(cab,j.third)
        if seat==nil or seat==Group.confirmed(cab,j.first) then group_abort(j,"Seats unclear") return end
    end
    Pilot.cancel(j)
    Party.release(j.fare,cab)
    if j.third then
        j.fare,j.third,j.sibling=j.third,nil,nil
        j.both,j.reduced,j.tracker=true,true,nil
        j.record.row.riders,j.record.row.boardIssue=2,why
        Journal.notify("2 riders aboard","Original fare kept")
    else
        j.fare,j.first,j.firstSeat=j.first,nil,nil
        reduced(j,why)
    end
    j.walking,j.approach,j.around=false,nil,nil
    j.phone_ride,j.phone_kept=false,false
    if j.boardingAt then
        j.record.row.boardSeconds=(j.record.row.boardSeconds or 0)+math.floor(U.clock-j.boardingAt+0.5)
    end
    j.unseated,j.timer=0,0
    j.phase="choose_dest"
    Spot.release()
    Marks.clear()
end

-- Re-read every seat at the boundary. A prior poll cannot authorize a
-- different booking, a recycled passenger or two riders in the same seat.
local function finalRoster(j)
    if j~=job or j.record.closed or j.ticket.generation~=Stats.generation() or not j.fare then return false end
    local seats={}
    for _,ped in {j.fare,j.first,j.third} do
        if not Pilot.safe(ped) or not Cleanup.matches(ped,j.cab,j.ticket) then return false end
        local seat=Group.confirmed(j.cab,ped)
        if seat==nil or seats[seat] then return false end
        seats[seat]=true
        seats[ped]=seat
    end
    return true,seats
end

-- Keep the exiting handle in j.first until its exit is confirmed so every
-- cancellation path still owns and releases all passengers exactly once.
local function advanceStop(j,at,velocity,inCab)
    if U.clock-j.exitAt>LEAVE_LIMIT or distance(at,j.dest)>ARRIVE_RANGE then
        group_abort(j,"Drop-off interrupted") return
    end
    if U.clock<(j.nextExitProbe or 0) then return end
    j.nextExitProbe=U.clock+0.15
    local ped=j.exiting
    if j~=job or j.record.closed or j.ticket.generation~=Stats.generation() or j.first~=ped then return end
    if velocity>=STOPPED or not inCab or current_cab()~=j.cab then return end
    local state=Cleanup.location(ped,j.cab,j.exitSeat)
    if state=="lost" then group_abort(j,"Rider lost at stop") return end
    if state~="outside" or not Pilot.outside(ped) then return end
    local ok,dead=call("PED::IS_PED_DEAD_OR_DYING","h,b->b",ped,true)
    if not ok or type(dead)~="boolean" then return end
    if dead then group_abort(j,"Rider unavailable at stop") return end
    local remaining=Group.confirmed(j.cab,j.fare)
    local other=if j.third then Group.confirmed(j.cab,j.third) else nil
    if remaining~=j.remainingSeat or other~=j.otherSeat or (other and other==remaining)
        or not Cleanup.matches(j.fare,j.cab,j.ticket)
        or (j.third and not Cleanup.matches(j.third,j.cab,j.ticket)) then
        group_abort(j,"Remaining rider missing") return
    end
    local dest=j.dest
    local yard=if dest.home and not dest.door then dest.yard else nil
    Board.forget(ped)
    Walk.forget(ped)
    Exit.forget(ped)
    if not Pilot.dismiss(ped,{phase="leave",door_after=if yard then nil else dest.front,
        yard_after=yard,home_after=own_house(dest),no_way_after=dest.no_way_in}) then
        Fare.release(ped,j.cab,if yard then nil else dest.front,yard,own_house(dest),dest.no_way_in,false)
    end
    j.first,j.firstSeat,j.third=j.third,other,nil
    j.exiting,j.tracker,j.verifyAt,j.missing=nil,nil,nil,nil
    j.record.row.completedStops=j.stopIndex
    j.record.pendingDrops-=1
    j.stopIndex+=1
    local leg=j.chain[j.stopIndex]
    j.straightTail=math.max(0,j.straightTail-distance(dest,leg.result))
    j.dest,j.route_m,j.info.destination=leg.result,leg.length,j.info.drops[j.stopIndex].name
    j.stood,j.stand_warned,j.unseated=0,nil,0
    if shift then shift.stop=j.dest end
    Marks.target(Marks.STYLE_PLACE,j.dest,nil,Marks.NAME_DEST)
    leg_line(j)
    Journal.notify("Drop "..j.stopIndex.."/"..#j.chain,"Drive to "..j.info.destination)
    log(string.format("booking #%d exit confirmed, heading to stop %d/%d",j.ticket.id,j.stopIndex,#j.chain))
end

local function step(j: Job, dt: number)
    j.timer += dt
    local cab = j.cab
    if cab_lost(cab) then
        return
    end
    if not Pilot.watch(j) then
        if j.phase=="leave" then end_job(nil) else group_abort(j,"Passenger verification failed") end
        return
    end
    if j.ticket.pair and not j.both and not j.reduced and j.record.arrivedAt and not j.record.closed
        and U.clock-j.record.arrivedAt>Groups.boardLimit then
        shared_failure(j,if j.third then "Third pickup timed out" elseif j.first then "Second pickup timed out" else "First pickup timed out")
        return
    end
    if j.first and not j.exiting and j.phase~="leave" and not j.record.closed then
        local lost=Group.watch(j,Passenger.keep_seated)
        if lost then group_abort(j,lost) return end
        if not j.both then Pay.tick(dt,0) end
    end
    local in_cab = Seat.sits
    updateMarks(cab, dt)
    if j.fare ~= nil then
        local fare = j.fare :: string
        local okf, gone = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", fare, true)
        if not exists(fare) or (okf and gone) then
            log(if exists(fare) then "fare dead (" .. death_of(fare) .. ")" else "fare gone from the world")
            Board.forget(fare)
            Exit.forget(fare)
            if not Pilot.dismiss(fare) then Fare.lost(fare) end
            j.fare = nil
            end_job(Text.get(Text.TRIP_CANCELED), true)
            return
        end
        -- The bit holds while they are pulled; a dragged-out fare never gets in again.
        local okj, pulled = call("PED::IS_PED_BEING_JACKED", "h->b", fare)
        if okj and pulled == true then
            local okw, who = call("PED::GET_PEDS_JACKER", "h->h", fare)
            local ped = H.player_ped()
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
                local why = if fp ~= nil and not (okv and riding) then Fare.danger(fp :: Point, H.player_ped()) else nil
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
        if not record.closed and require("rydeme/career/career").pendingImpact(cab) then return end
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
            Passenger.keep_seated(j.fare :: string)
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
        local range=Group.pickupRange(j.info.kind)
        if distance(at, j.pickup) > range or j.timer < 0 then
            return
        end
        if j.spot == nil or not j.door_done then
            local state = Spot.settle(j, distance(at, j.pickup))
            if j.info.kind=="Group" and state~="failed" then Party.prepare(j,at) end
            if state == "failed" then
                if j.ticket.pair then shared_failure(j,"Pickup spot unavailable") return end
                group_abort(j,"Pickup spot unavailable")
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
        if not Passenger.make_fare(j) then
            if Pilot.strict() then
                if j.ticket.pair then shared_failure(j,"No matching passenger")
                else group_abort(j,"No matching passenger") end
                return
            end
            j.timer = -RETRY_EVERY
            if not j.waiting_said then
                j.waiting_said = true
                leg_line(j)
            end
        end
        return
    end

    if j.phase=="find" then
        if j.info.kind=="Group" then Party.prepare(j,at) end
        Passenger.find_spawn(j)
        return
    end

    if j.phase=="wait" and j.info.kind=="Group" and not j.dest then
        local state=Party.tick(j,at,in_cab,dt,Passenger.make_fare,Passenger.find_spawn,Passenger.keep_seated)
        local p=j.party
        if p.failed and not j.reduced then reduced(j,p.failed,true)
        elseif p.issue then record.row.riders=2 record.row.boardIssue=p.issue end
        if j.boarded then Condition.start(record,cab) end
        if not state then return end
        if state=="start" then
            j.boardingAt=U.clock
            Marks.end_route()
            if not record.arrived then Journal.approach(record,true) end
            return
        end
        if state=="lost" or state=="blocked" then group_abort(j,"Group boarding failed") return end
        local count=Party.finish(j)
        if count==1 and not j.reduced then
            reduced(j,"Boarding timeout")
        elseif count==2 and j.info.pax==3 then
            j.reduced=true
            record.row.riders=2
            record.row.boardIssue=p.issue or "One rider unavailable"
            Journal.notify("2 riders aboard","Original fare kept")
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
                    distance(fp, j.spot :: Point), fp.z - (j.spot :: Point).z, Behaviour.wait_on(j, fare)))
            end
        end
        local d = distance(at, fp)
        local v = speed(cab)
        -- The stop stays the target until the fare is in sight: the route does not jump at the last corner.
        if not j.shown and d < SHOW_FARE then
            j.shown = true
            Marks.target(Marks.STYLE_FARE, fp, fare, Marks.NAME_FARE)
        end
        if j.on_phone and not Behaviour.keeps(j) and in_cab and d < PHONE_AWAY and not j.porch and Behaviour.unwait(j, fare) then
            j.phone_away = true
            j.noticed = true
            log(string.format("the cab is near (%.0f m): the phone is away, %s", d, Behaviour.wait_on(j, fare)))
        end
        if not j.noticed and in_cab and not j.porch and not j.on_phone and not j.unwaiting and d < HAIL_FAR and j.meeting == nil
            and not j.walking then
            j.noticed = true
            log(string.format("the cab is near (%.0f m): the fare turns to it, %s", d, Behaviour.wait_on(j, fare)))
        end
        if j.porch and not j.walking and in_cab and distance(at, j.spot :: Point) < PORCH_START
            and Behaviour.unwait(j, fare) then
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
                    if in_cab then "cab went on" else "driver off the cab", v, d, Behaviour.wait_on(j, fare)))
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
            and Behaviour.unwait(j, fare) then
            if Walk.start(fare, at, 3) then
                j.porch = false
                j.meeting = at
                j.meet_aim = 0
                log(string.format("fare walks toward the rolling cab (%.1f m/s, %.0f m)", v, d))
                Conversation.hail(j, fare, cab, d)
            end
        end
        Board.stop_line(in_cab and (j.meeting ~= nil or j.walking) and d < MEET_RANGE, v)
        local far_out = j.walking and (math.abs(fp.z - at.z) > UPPER_FLOOR or (j.from_door and d > DOOR_ENTER))
        j.still = if v < STOPPED then (j.still or 0) + dt else 0
        if in_cab and d < BOARD_RANGE and v < STOPPED and (d < STANDS_NEAR or (j.still :: number) >= STANDS_SECONDS)
            and not j.porch and not far_out and Behaviour.unwait(j, fare) then
            local seats, side = Passenger.rear_seats(cab, fare, j.ticket.pair)
            if j.ticket.pair then
                local usable={}
                for _,index in seats do
                    if Group.available(cab,index,j.firstSeat) then table.insert(usable,index) end
                end
                seats=usable
                if #seats<(if j.via3 then 3 elseif j.via then 2 else 1) then
                    if j.first and record.arrivedAt and U.clock-record.arrivedAt<Groups.retry then
                        j.tracker=if j.third then "Two seated, one delayed" else "One seated, one delayed"
                        return
                    end
                    shared_failure(j,"Seat no longer available")
                    return
                end
                j.tracker=nil
            end
            if #seats == 0 then
                log("pickup aborted: no reachable seats remain")
                group_abort(j,"No free passenger seat")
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
            Passenger.enter(j, fare, cab)
            Conversation.hail(j, fare, cab, d)
            Marks.end_route()
            j.phase = "board"
        elseif j.unwaiting and j.unwait_at ~= U.clock and Fare.unwait(fare) then
            j.unwaiting = false
            log("nothing came of it: the fare waits again: " .. Behaviour.wait_on(j, fare))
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
            if not Pilot.confirm(j) then group_abort(j,"Cannot confirm passenger seat") return end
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
                Conversation.greet(j, fare)
                log(string.format("the fare is %s, model %s", Mind.who(fare), tostring(j.model)))
            else
                Conversation.back_line(fare)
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
                next_pickup(j,fare,seat)
                return
            end
            if j.first then
                j.both=true
                log(string.format("booking #%d: passengers seated, routing to destination",j.ticket.id))
            end
            local c = j.choice
            if not c or not c.done or not c.length or not c.result then
                end_job("Route unavailable",false)
                return
            end
            j.choice = c
            Condition.start(j.record,cab)
            Journal.notify(if j.third then "3 riders aboard" elseif j.both then "Both riders aboard" else "Passenger onboard","Drive to "..j.info.destination)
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
                Behaviour.waits_again(j, fare, fp, "the cab moved on")
                return
            end
        end
        if j.no_way then
            if j.timer > BOARD_LIMIT then
                log("no way to a seat: " .. Passenger.fare_state(fare, cab))
                if j.ticket.pair then shared_failure(j,"Seat unavailable") return end
                group_abort(j,"Seat unavailable")
            end
            return
        end
        if j.around ~= nil then
            local state = Board.tick(fare, dt)
            if state == "there" then
                Passenger.enter(j, fare, cab, j.around)
            elseif state == "stuck" and not Passenger.walk_round(j, fare, cab, j.around :: number, Cabs.side_of_seat(cab, j.around :: number) :: string) then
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
            Passenger.enter(j, fare, cab, j.seat)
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
            log(Passenger.fare_state(fare, cab))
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
                local isBike = Cabs.is_bike(cab)
                local at_side = if isBike then j.side else Cabs.side_of_seat(cab, j.seat :: number) or j.side
                local side = if at_side ~= nil then Board.beside(cab, at_side :: string, if isBike then nil else j.seat) else nil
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
                Passenger.enter(j, fare, cab)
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
            if j.pillion and not Pilot.tracked(fare) and not j.placed and j.seat==0 and not j.ticket.pair and not held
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
                Passenger.enter(j, fare, cab)
                return
            end
        end
        if j.timer > BOARD_LIMIT then
            log("fare did not get in: " .. Passenger.fare_state(fare, cab))
            if j.ticket.pair then shared_failure(j,"Boarding timed out") return end
            group_abort(j,"Boarding timed out")
        end
        return
    end

    if j.phase == "choose_dest" then
        if not Pilot.confirm(j) then group_abort(j,"Passenger seat lost") return end
        if j.fare ~= nil then
            Passenger.keep_seated(j.fare :: string)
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
        if j.chain then
            -- Assign stops only to confirmed occupants. A shorter party keeps
            -- the accepted quote and the longest checked prefix it can serve.
            local count=if j.third then 3 elseif j.first then 2 else 1
            while #j.chain>count do
                table.remove(j.chain)
                table.remove(j.info.drops)
            end
            j.stopIndex=1
            j.record.pendingDrops=#j.chain-1
            j.tail=0
            local straight=0
            for i=2,#j.chain do
                j.tail+=j.chain[i].length
                straight+=distance(j.chain[i-1].result,j.chain[i].result)
            end
            j.straightTail=straight
            local row=j.record.row
            row.drop=j.info.drops[#j.chain].name
            row.stop1=if #j.chain>=2 then j.info.destination else nil
            row.stop2=if #j.chain==3 then j.info.drops[2].name else nil
            j.record.serviceMeters=(j.info.legMeters or 0)+(j.info.leg3Meters or 0)+c.length+j.tail
            row.km=j.record.serviceMeters/1000
        end
        Condition.start(j.record,cab)
        Pay.start(j.ticket)
        j.route_m = c.length or distance(at, dest)
        local direct=distance(at,dest)+(j.straightTail or 0)
        Journey.start(j.record,(j.route_m or j.ticket.meters)+(j.tail or 0),direct)
        Conversation.plan(j,direct)
        Behaviour.ride_begins(j)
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
        Passenger.keep_seated(fare)
        local okSpeed, measured = call("ENTITY::GET_ENTITY_SPEED", "h->f32", cab)
        local velocity = if okSpeed and type(measured) == "number" and measured >= 0 then measured else math.huge
        Pay.tick(dt, velocity)
        if record.journey then Journey.tick(record,dt,velocity,distance(at,dest)+(j.straightTail or 0),in_cab) end
        if j.exiting then
            advanceStop(j,at,velocity,in_cab)
            return
        end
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
        local toStop=distance(at,dest)
        Behaviour.phone_tick(j, fare, dt, toStop)
        Conversation.travel(j,toStop,velocity,in_cab)
        local stood = j.stood or 0
        if stood >= STAND_LIMIT and distance(at, dest) >= ARRIVE_RANGE then
            log(string.format("the cab stood %.0f s with the fare aboard: the fare leaves", stood))
            j.record.reason="Passenger waited too long"
            end_job(Text.get(Text.TRIP_CANCELED), true, nil, nil, true)
            return
        elseif stood >= STAND_WARN and not j.stand_warned then
            j.stand_warned = true
            log(string.format("the cab stands %.0f s with the fare aboard: the line says where to again", stood))
            Journal.notify("Rider waiting","Move within 20 seconds",true,nil,"rider_waiting","20")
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
                log("fare not seated (watching): " .. Passenger.fare_state(fare, cab))
            end
            j.unseated += dt
            if j.unseated > UNSEATED_LIMIT then
                log("fare out on the way: " .. Passenger.fare_state(fare, cab))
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
        local intermediate=j.chain and j.stopIndex<#j.chain
        if not intermediate and not j.walk_planned and distance(at, dest) < PLAN_AHEAD then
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
            if not Pilot.confirm(j,true) then group_abort(j,"Passenger verification failed") return end
            local pull = Condition.tick(j.record,cab,true)
            if pull then return end
            local ready=if (j.reduced or j.stopIndex) and not j.first then Group.confirmed(cab,fare)~=nil else j.both and Group.together(j)
            if j.ticket.pair and not ready then
                j.verifyAt=j.verifyAt or U.clock
                if U.clock-(j.verifyAt :: number)>2 then group_abort(j,"Group incomplete") end
                return
            end
            if intermediate then
                if not j.first then group_abort(j,"Missing stop assignment") return end
                -- Group companion 2 or Pool pickup 1 leaves first. The primary
                -- fare remains owned through settlement. No mid-trip payment.
                local confirmed,seats=finalRoster(j)
                if not confirmed then group_abort(j,"Unconfirmed stop roster") return end
                j.exitSeat,j.remainingSeat,j.otherSeat=seats[j.first],seats[fare],seats[j.third]
                j.exiting=j.first
                j.exitAt=U.clock
                j.tracker="Drop "..j.stopIndex.."/"..#j.chain.." / Rider exiting"
                Exit.start(j.exiting,cab,nil,dest.traffic)
                return
            end
            local result,interruption = Pay.finish(j.ticket,cab,Text.area_label(dest),j.record,ready==true,
                if shift then shift.streak+1 else 0,function()
                    return job==j and shift~=nil and not dismissed and current_cab()==cab
                        and not j.exiting and (not j.chain or j.stopIndex==#j.chain) and finalRoster(j)
                end)
            if interruption then
                j.record.reason=interruption
                dismissed=interruption
                return
            end
            if not result then
                Journal.finish(j.record,"Unconfirmed","Check payment records",nil,nil,Stats.rating())
                end_job("Payment unconfirmed. Check log.", true)
                if Stats.blocked() then dismissed="Payment unconfirmed" end
                return
            end
            if Journal.finish(j.record,"Completed",j.record.late>0 and "Late pickup" or "Trip complete",result,nil,Stats.rating())==false then
                dismissed="Payment records unavailable"
                return
            end
            local group = j.info and j.info.kind == "Group"
            Cleanup.paid(fare, j.ticket.id, if group then 1 else j.record.row.riders or 1)
            if j.first then Cleanup.paid(j.first, j.ticket.id, if not group then j.stopIndex or 1 elseif j.stopIndex==2 then 3 else 2) end
            if j.third then Cleanup.paid(j.third,j.ticket.id,if group then 3 else 2) end
            Behaviour.recordPace(j)
            Conversation.goodbye(fare, result.fare, result.tip)
            local yard = dest.yard
            if j.first then
                -- Do not shuffle across another rider's seat.
                Exit.start(j.first,cab,nil,dest.traffic)
                if j.third then Exit.start(j.third,cab,nil,dest.traffic) end
                Exit.start(fare,cab,nil,dest.traffic)
            elseif Pilot.tracked(fare) then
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
        local remaining=if oks and not seated then 0 else 1
        if j.first then
            for _,ped in {j.first,j.third} do
                if exists(ped) then
                    local valid,inside=call("PED::IS_PED_SITTING_IN_VEHICLE","h,h->b",ped,cab)
                    if not valid or inside~=false then remaining+=1 end
                end
            end
        end
        j.tracker=if remaining>1 then remaining.." riders exiting" else "Passenger exiting"
        if remaining==0 then
            for _,ped in {fare,j.first,j.third} do
                if not Pilot.outside(ped) then remaining+=1 end
            end
        end
        if remaining==0 or j.timer > LEAVE_LIMIT then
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
    if j and j==Vans.trip() then return Vans.cancelReason() end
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

local function beforePickup(j:any):boolean
    local r=j.record
    -- A later Pool leg resets the arrival marker and its timer.
    return not j.boarded and not j.first and not j.boardingAt and not r.firstWait and not r.arrived
        and U.clock-r.start<r.row.limit and Pay.beforeMeter(j.ticket)
end

function M.cancelPreview(j:any):any?
    if j and j==Vans.trip() then return {van=true} end
    if U.paused() or M.cancelReason(j) or j.record.closed or dismissed then return nil end
    local early=beforePickup(j)
    -- Only the first approach expects an empty cab. A Pool leg with our own
    -- party aboard remains an ordinary cancellation, never a protected one.
    local balance,blocked=nil,not driverClear()
    if not blocked and early and Career.benefits(Stats.now).daily>0 then
        if readyForPickup(j.cab,j.info.pax or 1) then balance=Stats.allowances() end
        blocked=balance==nil
    end
    local covered=balance~=nil and balance.remaining>0
    return {ticket=j.ticket,phase=j.phase,early=early,balance=balance,blocked=blocked,covered=covered,
        stars=if covered or blocked then nil else Stats.cancelStars(j.boarded==true or not Pay.beforeMeter(j.ticket))}
end

function M.driverCancel(j:any,expected:any?):boolean
    if j and j==Vans.trip() then return Vans.cancel() end
    local c=M.cancelPreview(j)
    if not c or c.blocked then return false end
    if expected and (expected.ticket~=c.ticket or expected.phase~=c.phase or expected.early~=c.early
        or expected.blocked or expected.stars~=c.stars or expected.covered~=c.covered
        or ((expected.balance or c.balance) and not Stats.sameAllowance(c.balance,expected.balance))) then return false end
    -- Even with no benefit to spend (including Bronze), do not apply an
    -- ordinary review to a pickup the current vehicle cannot serve.
    if not c.covered and not j.boarded and not j.first and not j.boardingAt and not j.record.arrived
        and not readyForPickup(j.cab,j.info.pax or 1) then return false end
    if not Pay.driverCancel(j.ticket,j.boarded==true,if c.covered then c.balance else nil,function()
        return not U.paused() and not dismissed and not M.cancelReason(j) and not j.record.closed
            and j.ticket==c.ticket and beforePickup(j) and readyForPickup(j.cab,j.info.pax or 1) and driverClear()
    end) then return false end
    Journal.finish(j.record,if c.covered then "Protected cancellation" else "Driver cancelled",
        if c.covered then "No review" elseif j.boarded then "After boarding" else "Before boarding",nil,c.stars,Stats.rating())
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
    return job ~= nil or Vans.trip()~=nil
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
        Conversation.back_line(j.first or j.fare)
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
    if sh ~= nil and not sh.vans then
        local j=job
        local groupPickup=j and j.info.kind=="Group" and not j.dest and j.phase~="board"
        Donor.tick(sh.cab, dt,groupPickup==true)
    end
end

function M.ride_tick(dt: number)
    if dismissed then return end
    local j = job
    if j ~= nil then
        step(j, dt)
        if job==j and j.phase=="ride" and not j.exiting and not dismissed and not j.record.closed and not j.record.pull then
            Voice.ambientTick()
        else
            Voice.stopAmbient()
        end
    end
end

return M
