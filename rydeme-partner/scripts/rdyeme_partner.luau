--!strict
-- Phone input hotfix: handle current offers and trip controls on a freshly submitted phone display.
-- RydeME Partner: drive fares in any road vehicle; the phone app signs the driver in and out.

local Services = require("rydeme/economy/services")
local Demand = require("rydeme/dispatch/demand")
local H = require("vise_helpers")
local GameUI = require("game_ui")
local U = require("rydeme/core/util")
local Text = require("rydeme/ui/text")
local Tiers = require("rydeme/dispatch/tiers")
local Pick = require("rydeme/locations/pick")
local Ride = require("rydeme/rides/ride")
local App = require("rydeme/ui/app")
local Offer = require("rydeme/dispatch/offer")
local Journal = require("rydeme/notifications/journal")
local Notice = require("rydeme/notifications/card")
local Stats = require("rydeme/storage/stats")
local Marks = require("rydeme/locations/marks")
local Fare = require("rydeme/passengers/fare")
local Voice = require("rydeme/passengers/voice")
local Donor = require("rydeme/passengers/donor")
local Pilot = require("rydeme/passengers/pilot")
local Doors = require("rydeme/locations/doors")
local Prompt = require("rydeme/ui/prompt")
local Line = require("rydeme/ui/line")
local Seat = require("rydeme/vehicles/seat")

local call, log = U.call, U.log

local BACK_SECONDS, BACK_SHARE = 20, 0.7

local noticeFault = false
local Career=require("rydeme/career/career")
local Profiles=require("rydeme/career/profiles")
local survey = require("rydeme/locations/survey")
survey.finished=true -- automatic live profiling was limited to dev.1
local Pref=require("rydeme/storage/preferences")
Pref.listen()
local ready = false
local start_at: number? = nil
local had_shift = false
local was_out = false
local marks_ready = false

local function on_mission(): boolean
    local gameui = (vise :: any).gameui
    if gameui == nil or gameui.mission_flag == nil then
        return false
    end
    local ok, on = pcall(gameui.mission_flag)
    return ok and on == true
end

local Vans=require("rydeme/vans/control")
local function refusal(preview:boolean?): string?
    if Stats.blocked() then return "Payment records unavailable" end
    local hold=Career.status()
    if hold then return hold end
    if on_mission() then return if preview then "Mission in progress" else Text.get(Text.UNAVAILABLE_NOW) end
    local ped = H.player_ped()
    local clear=Career.canSignIn(ped)
    if clear==nil then return if preview then "Wanted status unavailable" else Text.get(Text.UNAVAILABLE_NOW) end
    if not clear then return "Lose your wanted level" end
    -- Developer presets need an eligible cab at sign-in.
    if not Profiles.dev() then return nil end
    local veh = if ped ~= nil then H.current_vehicle(ped) else nil
    if veh == nil or not Ride.at_wheel() then
        return Text.get(Text.DRIVER_SEAT)
    end
    if Vans.enabled() then return Vans.restriction(veh) end
    return Tiers.check(veh,preview).reason
end

-- Always allow inspection. Only the shift button starts work.
local function app_locked(): boolean
    return false
end

-- The app's screen shows the new status; only a start that cannot be gets its reason.
local function toggle_ready()
    if Vans.active() then return end
    if ready and Ride.on_ride() then return end
    if not ready then
        local why = refusal()
        if why ~= nil then
            Journal.notify("Unable to start",why,true)
            Line.note(why)
            return
        end
    end
    ready = not ready
    start_at = nil
    log(if ready then "ready" else "signed out")
    if not ready and Ride.busy() then
        Ride.stop_shift(nil, true)
    end
end

local function phone_closed()
    if ready and not Ride.on_shift() and start_at == nil then
        start_at = U.clock
        log("phone closed, shift starts")
    end
end

local function go_offline(why: string, text: string?, failed: boolean?)
    if not (ready or Ride.busy()) then
        return
    end
    ready = false
    start_at = nil
    Journal.notify("Offline",why,true)
    log("signed out: " .. why)
    if Ride.busy() then
        Ride.stop_shift(text, failed)
    elseif text ~= nil then
        Line.note(text)
    end
end

local function wanted_offline()
    local trip=Ride.trip()
    if trip and trip.record and not trip.record.closed then trip.record.reason="Wanted level" end
    go_offline("Wanted level",if trip then Ride.offline_text() else nil)
    Journal.notify("Dispatch suspended","Lose your wanted level",true,nil,"wanted")
end

local function seat_tick(dt: number)
    local cab = Ride.cab()
    local before = Seat.out
    Seat.tick(cab, dt)
    if not ready or not cab or (not Ride.on_ride() and not Offer.pending() and not Profiles.dev()) then
        was_out = false
        Line.off("seat")
        return
    end
    if Seat.inside then
        if was_out then
            was_out = false
            log(string.format("back in the car after %.1f s", before))
            Line.off("seat")
            Ride.back()
        end
        return
    end
    if not was_out then
        was_out = true
        Line.off("leg")
        log("out of the car")
    end
    local seconds, metres = Ride.patience()
    local ped = H.player_ped()
    local at, car = if ped ~= nil then U.position(ped) else nil, if cab ~= nil then U.position(cab) else nil
    local far = if at ~= nil and car ~= nil then U.distance(at, car) else 0
    if Seat.out > seconds or far > metres then
        local why = string.format("%.0f s out of the car, %.0f m from it", Seat.out, far)
        if Ride.on_ride() and far <= Ride.WAITS_METRES then
            log("ride lost: " .. why)
            Seat.out = 0
            Ride.lose_ride()
        else
            go_offline(why, Text.get(Text.SIGNED_OUT), true)
        end
        return
    end
    if Seat.out < BACK_SECONDS or Seat.out > seconds - BACK_SECONDS or far > metres * BACK_SHARE then
        Line.set("seat", Text.get(if cab ~= nil then Text.GET_BACK_IN else Text.DRIVER_SEAT))
    else
        Line.off("seat")
    end
end

-- A save load moves the player a tick before the game ends its scripts and is reported only after:
-- a player suddenly elsewhere is waited on.
local JUMP_ANY, JUMP_CAB, JUMP_WAIT = 200, 20, 5
local last_at: { x: number, y: number, z: number }? = nil
local sat = false
local jump_until: number? = nil

local function jumped(): number?
    local ped = H.player_ped()
    local at = if ped ~= nil then U.position(ped) else nil
    local before = last_at
    last_at = at
    if at == nil or before == nil then
        return nil
    end
    local moved = U.distance(at, before)
    if moved > JUMP_ANY then
        return moved
    end
    local cab = if sat then Ride.cab() else nil
    local car = if cab ~= nil then U.position(cab) else nil
    local far = if car ~= nil then U.distance(at, car) else 0
    return if far > JUMP_CAB then far else nil
end

local function ready_tick()
    local on_shift = Ride.on_shift()
    if had_shift and not on_shift and ready then
        start_at = U.clock
    end
    had_shift = on_shift
    if not ready or on_shift or start_at == nil or U.clock < (start_at :: number) then
        return
    end
    -- Retry at most once per second while waiting for eligibility.
    start_at = U.clock + 1
    if not Seat.inside or not Ride.can_start() or Career.status() then return end
    Ride.start_shift()
    if Ride.on_shift() then start_at=nil end
end

local player_model: string? = nil
local mission_was = false
local function guard_tick()
    local mission = on_mission()
    Services.mission=mission
    if mission ~= mission_was then
        mission_was = mission
        log("mission flag " .. (if mission then "on" else "off"))
        if mission then
            Marks.mission_started()
            Services.stop()
        else
            Marks.mission_over()
        end
    end
    if mission then
        go_offline("a mission started", Ride.offline_text())
    end
    local ped = H.player_ped()
    local model = if ped ~= nil then U.model_of(ped) else nil
    if model ~= nil then
        if player_model ~= nil and model ~= player_model then
            log(string.format("player model %s -> %s", tostring(player_model), tostring(model)))
            go_offline("the protagonist changed", Ride.offline_text())
        end
        player_model = model
    end
    return ped
end

App.init({
    ready = function(): boolean
        return ready
    end,
    restriction = function() return refusal(true) end,
    pending = function() return ready and start_at==nil and not Ride.on_shift() end,
    toggle = toggle_ready,
    closed = phone_closed,
})

-- Detailed Developer diagnostics. Fixed stage names, eight bins per doubling
-- from 1 us to ~65 s. Quantiles are bin ceilings, maximum is measured.
local histograms: {[string]: {bins: {number}, n: number, peak: number}} = {}
local frames = 0
local lastFinish: number? = nil
local function sample(name: string, start: number, finish: number)
    local ms = math.max(0, (finish-start)*1000)
    local h = histograms[name]
    if not h then
        h = {bins=table.create(209,0), n=0, peak=0}
        histograms[name] = h
    end
    local i = math.clamp(1+math.ceil(8*math.log(math.max(1,ms*1000),2)),1,209)
    h.bins[i] += 1
    h.peak = math.max(h.peak,ms)
    h.n += 1
end

local function percentile(bins: {number}, rank: number, peak: number): number
    for i,n in ipairs(bins) do
        rank -= n
        if rank <= 0 then return math.min(peak,if i==209 then peak else 2^((i-1)/8)/1000) end
    end
    return peak
end

local function flushStages()
    if frames==0 then return end
    for name,h in histograms do
        if h.n==0 then continue end
        log(string.format("stage %s n=%d ms p50<=%.4f p95<=%.4f p99<=%.4f max=%.4f",
            name,h.n,percentile(h.bins,h.n*.5,h.peak),percentile(h.bins,h.n*.95,h.peak),
            percentile(h.bins,h.n*.99,h.peak),h.peak))
        for i=1,#h.bins do h.bins[i]=0 end
        h.n,h.peak = 0,0
    end
    frames = 0
end

-- Developer driving only. Aggregate elapsed callback time, without logging every frame.
local samples,elapsed,peak,slow,gap=0,0,0,0,0
local peakSetup,peakPassengers,peakVoice,peakRide,peakTail=0,0,0,0,0
-- A long interval can precede a short callback. Keep those timings separate.
local previousStart,previousEnd,previousTicket,lastSpike=0,0,-1,-10
local previousPhase="none"
local function flushDrive()
    if samples==0 then return end
    log(string.format("drive perf ticks=%d avg_ms=%.3f peak_ms=%.3f over_2ms=%d max_dt_ms=%.1f peaks_ms setup=%.3f pilot_fare=%.3f voice=%.3f ride=%.3f tail=%.3f",
        samples,elapsed/samples,peak,slow,gap,peakSetup,peakPassengers,peakVoice,peakRide,peakTail))
    samples,elapsed,peak,slow,gap=0,0,0,0,0
    peakSetup,peakPassengers,peakVoice,peakRide,peakTail=0,0,0,0,0
end

vise.on_tick(function(dt)
    if not vise.native.available() then
        U.perf,lastFinish=nil,nil
        previousTicket=-1
        return
    end
    -- Paused: the world stands, so does our logic (a seat check would read "not sitting"); an offer holds itself.
    local held = U.paused()
    if held then Pilot.pause() end
    local detailed=not held and Profiles.value(11)=="Detailed"
    U.perf=if detailed then sample else nil
    if not detailed then
        lastFinish=nil
        if not held then flushStages() end
    end
    local observed=if not held then Ride.trip() else nil
    if observed and not Profiles.dev() then observed=nil end
    local measure=observed~=nil
    local driving=measure and Ride.fare_aboard()
    local beginTick=if measure or detailed then vise.time.clock() else 0
    local ticket=if observed and observed.ticket then observed.ticket.id else -1
    local phase=if observed then observed.phase or "unknown" else "none"
    local continuous=measure and ticket~=-1 and ticket==previousTicket
    previousTicket=-1 -- early returns, including teleport waits, break the interval
    if not driving and samples>0 then flushDrive() end
    if not held then
        U.clock += dt
    end
    if not marks_ready then
        marks_ready = true
        Marks.reset(on_mission())
    end
    GameUI.update()
    U.game_clock_tick()
    if Pref.status=="Pending safe reload" then Pref.refresh(U.clock,Ride.trip()~=nil or Offer.pending()) end
    if Stats.tick() then
        Vans.reset()
        -- The old world's blips and prompts went with the load; no waiting line is said into the new one. The load
        -- can show in the very tick the player is moved: that move is the load's, nothing waits on it.
        Pick.forget_world()
        if survey.started then survey.stop() end
        jump_until = nil
        last_at = nil
        Services.stop(true)
        Demand.reset()
        Career.reset()
        Marks.forget()
        Journal.clearMessages()
        Prompt.forget()
        Voice.clear()
        Ride.forget_world()
        go_offline("a save was loaded", nil)
        Pick.forget_marks()
    end
    if not survey.finished then survey.tick(dt,held,ready or Ride.busy() or on_mission()) end
    local far = jumped()
    -- signed out, a fare of the last ride may still be on foot and a door of theirs still unlocked
    local ours = ready or Ride.busy() or Fare.on_foot() > 0
    if far ~= nil and jump_until == nil and ours then
        jump_until = U.clock + JUMP_WAIT
        log(string.format("the player is %.0f m away all at once: waiting up to %d s for a save load", far, JUMP_WAIT))
    end
    if jump_until ~= nil then
        if U.clock < jump_until and ours then
            U.perf,lastFinish=nil,nil
            App.tick()
            return
        end
        jump_until = nil
        Pilot.recheck()
        log("no save was loaded: on as usual")
    end
    if not held then
        local cab=Ride.cab()
        local trip=Ride.trip()
        local incident=Career.inspect(cab)
        if cab and trip and trip.boarded and trip.phase~="leave" and not trip.record.closed and U.exists(cab) then
            local ok,dead=call("ENTITY::IS_ENTITY_DEAD","h->b",cab)
            if ok and dead==true then incident="Vehicle destroyed" end
        end
        if incident then
            if Ride.safety(incident) then
                Career.suspend(incident)
                go_offline(incident,Ride.offline_text(),true)
                Journal.notify(incident,if Profiles.dev() then "Test ended / No cooldown" else Career.status() or "Dispatch suspended",true)
            elseif not trip or not trip.boarded then
                Journal.notify("Rollover warning","Drive carefully  /  No penalty",true)
            end
        end
    end
    -- A mission or protagonist transition ends work before sampling the new world.
    local player=guard_tick()
    if not held then
        local change=Career.poll(ready,false,player)
        if change=="wanted" then
            wanted_offline()
        elseif change=="cooldown" then
            local status=Career.status() or "Dispatch suspended"
            Journal.notify("Dispatch suspended",status,true,nil,"cooldown",status:match("(%d+:%d+)$"))
        elseif change=="clear" then
            Journal.notify("Suspension ended","Go online when ready",false,nil,"suspension_ended")
        end
    end
    local appStart=if detailed then vise.time.clock() else 0
    App.tick()
    if detailed then sample("app",appStart,vise.time.clock()) end
    if not held and Vans.active() then
        local allowed=Vans.enabled() and ready and Ride.on_shift() and Vans.trip()~=nil
            and not Services.active and not Offer.pending() and not on_mission()
        Vans.tick(U.clock,allowed and Career.canSignIn(H.player_ped())==true)
    end
    seat_tick(if held then 0 else dt)
    sat = Seat.inside and Ride.cab() ~= nil
    ready_tick()
    Ride.shift_tick(if held then 0 else dt)
    if held then
        return
    end
    local setup=if measure then vise.time.clock() else 0
    if Ride.on_shift() and not Vans.enabled() and not Ride.on_ride() then Pilot.preload(Offer.peek()) end
    Pilot.tick()
    local fareStart=if detailed then vise.time.clock() else 0
    Fare.tick(dt)
    if detailed then sample("fare",fareStart,vise.time.clock()) end
    local passengers=if measure then vise.time.clock() else 0
    Voice.tick()
    local voice=if measure then vise.time.clock() else 0
    Ride.ride_tick(dt)
    local ride=if measure then vise.time.clock() else 0
    local dismissed = Ride.dismissal()
    if dismissed=="Wanted level" then
        wanted_offline()
    elseif dismissed ~= nil then
        go_offline(dismissed, Text.get(Text.SIGNED_OUT), true)
    end
    Doors.tick(dt)
    Line.tick(dt)
    Journal.tickBanner(App.isOpen(),Ride.trip() or Vans.trip())
    local displayed, err = pcall(Notice.events,Ride.trip() or Vans.trip(),Offer.peek())
    if not displayed and not noticeFault then
        noticeFault = true
        log("Notification error: " .. tostring(err))
    end
    local finish=if measure or detailed then vise.time.clock() else 0
    if detailed then
        U.perf=nil
        if lastFinish then sample("between_ticks",lastFinish,beginTick) end
        lastFinish=finish
        sample(if driving then "driving" elseif observed then "trip" else "idle",beginTick,finish)
        frames+=1
        if frames>=600 then flushStages() end
    end
    if measure then
        local ms=(finish-beginTick)*1000
        local wall=if continuous then (beginTick-previousStart)*1000 else 0
        local prior=if continuous then (previousEnd-previousStart)*1000 else 0
        local between=if continuous then (beginTick-previousEnd)*1000 else 0
        -- No new native calls. A normal tick does no string formatting.
        if (ms>=5 or (continuous and (wall>=50 or dt>=0.05)))
            and (beginTick-lastSpike>=1 or ((ms>=16 or wall>=150) and beginTick-lastSpike>=0.25)) then
            lastSpike=beginTick
            log(string.format("tick gap #%d %s>%s aboard=%s dt_ms=%.1f wall_ms=%.1f prior_ms=%.3f between_ms=%.1f current_ms=%.3f setup=%.3f pilot_fare=%.3f voice=%.3f ride=%.3f tail=%.3f",
                ticket,if continuous then previousPhase else "start",phase,tostring(driving),
                dt*1000,wall,prior,between,ms,(setup-beginTick)*1000,(passengers-setup)*1000,
                (voice-passengers)*1000,(ride-voice)*1000,(finish-ride)*1000))
        end
        previousStart,previousEnd,previousTicket,previousPhase=beginTick,finish,ticket,phase
        if not driving then return end
        samples+=1
        elapsed+=ms
        peak=math.max(peak,ms)
        if ms>2 then slow+=1 end
        gap=math.max(gap,dt*1000)
        peakSetup=math.max(peakSetup,(setup-beginTick)*1000)
        peakPassengers=math.max(peakPassengers,(passengers-setup)*1000)
        peakVoice=math.max(peakVoice,(voice-passengers)*1000)
        peakRide=math.max(peakRide,(ride-voice)*1000)
        peakTail=math.max(peakTail,(finish-ride)*1000)
        if samples>=600 then flushDrive() end
    end
end)

vise.on_unload(function(_reason)
    flushStages()
    log("unload: discard any unsettled booking")
    pcall(Vans.unload,_reason)
    pcall(Career.flush)
    pcall(Ride.stop_shift, nil)
    pcall(Pilot.unload)
    pcall(survey.stop)
    pcall(Pick.release_routes)
    Services.stop(true)
    pcall(Marks.clear_all)
    pcall(Voice.clear)
    pcall(Fare.let_all_go)
    pcall(Doors.release)
    pcall(Prompt.clear)
    pcall(Donor.release)
    pcall(Line.unload)
    App.unload()
end)

Pick.load_saved()
vise.log(string.format("[%s] v%s loaded (armaku base 0.5.0), session %d", Text.TITLE, require("rydeme/core/config").version, Pick.session))
vise.log("[RydeME Partner] RydeVans placement=pavement_first dispatch=van_filter prespawn=1")
