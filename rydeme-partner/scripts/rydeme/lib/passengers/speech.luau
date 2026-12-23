--!strict
-- Conversation choices and timing. Voice owns playback and the turn queue.
local U = require("rydeme/core/util")
local H = require("vise_helpers")
local Voice = require("rydeme/passengers/voice")
local call, log = U.call, U.log
local M = {}
type Job = { hails: boolean?, hailed: boolean?, hailed_at: number? }
type Turn = Voice.Turn
-- A tip of this share of the fare or more is thanked warmly.
local BIG_TIP = 0.3
-- Without a tip the driver says the grudging thanks this often, else a goodbye where they have one for this fare.
local MEH_SHARE = 0.5
local BYE_GAP = 0.3
local BACK_SHARE = 0.5
local BYE_SHARE = 0.3
local last_answer: number? = nil
-- Two lines that answer each other start this far apart: close together, never a pause between them.
local TALK_GAP_MIN, TALK_GAP_MAX = 0.4, 1.0
local HELLO_TALK = 0.5
-- Within 10 s of the fare's greeting the game's rules give the driver a remark on them instead of the answer.
local HAIL_MEMORY = 10.5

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

function M.back_line(fare: string?)
    local driver = H.player_ped()
    if driver ~= nil and fare ~= nil and is_man(driver) and math.random() < BACK_SHARE then
        Voice.say(driver, Voice.DRIVER_BACK, 0.5, fare)
    end
end

local function talk_gap(): number
    return TALK_GAP_MIN + math.random() * (TALK_GAP_MAX - TALK_GAP_MIN)
end

function M.hail(j: Job, fare: string, cab: string, d: number)
    if not j.hails or j.hailed or not in_sight(fare, cab) then
        return
    end
    j.hailed, j.hailed_at = true, U.clock
    log(string.format("the fare greets the cab from %.0f m", d))
    Voice.say(fare, Voice.FARE_HAILS, 0, H.player_ped())
end

function M.cancel(fare: string, angry: boolean?)
    if angry then
        Voice.say(fare, if math.random() < 0.5 then Voice.FARE_FURIOUS else Voice.FARE_FURIOUS_TOO, 0, H.player_ped())
    else
        Voice.say(fare, Voice.FARE_CANCELLED)
    end
    Voice.say(H.player_ped(), Voice.DRIVER_CANCELLED, 1.5)
end

function M.greet(j: Job, fare: string)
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
end

function M.goodbye(fare: string, fare_price: number, tip: number)
    local driver = H.player_ped()
    local turns: { Turn } = { { who = "fare", ped = fare, context = Voice.FARE_BYE, to = driver, hand = true, out = fare } }
    local thanks = if driver == nil then nil elseif tip <= 0 then no_tip_answer(driver, fare)
        else tip_answer(driver, fare, tip >= fare_price * BIG_TIP)
    if driver ~= nil and thanks ~= nil then
        table.insert(turns, { who = "driver", ped = driver, context = thanks, to = fare, gap = BYE_GAP })
    end
    Voice.talk("goodbye", turns)
end

return M
