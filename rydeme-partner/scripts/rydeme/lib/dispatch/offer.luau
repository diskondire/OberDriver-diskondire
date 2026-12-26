--!strict
-- Explicit offers retain the original deadline across phone and pump interruptions.
local Services = require("rydeme/economy/services")
local U = require("rydeme/core/util")
local Line = require("rydeme/ui/line")
local Marks = require("rydeme/locations/marks")

local Journal = require("rydeme/notifications/journal")
local Notice = require("rydeme/notifications/card")
local Prompt = require("rydeme/ui/prompt")
local Pump = require("rydeme/economy/pump")
local log = U.log

local M = {}

local Config = require("rydeme/core/config")
local SECONDS = Config.window

type Point = { x: number, y: number, z: number }
type Choice = { promptCheck: number?, shortcuts: boolean?, ready: boolean?, info: any?, phoneAnswer: string?, balance: any?, card: any, last: number?, started: boolean, words: string, pickup: Point, dest: Point, up: boolean, t: number, waits: string? }
local now: Choice? = nil

function M.start(words: string, pickup: Point, dest: Point, details: any?)
    SECONDS = math.clamp(math.floor(Config.window), 1, 120)
    local ok, card = pcall(Notice.prepare, details)
    if not ok then log("booking card unavailable: " .. tostring(card)) end
    now = { info = details, started = false, words = words, card = if ok then card else nil,
        pickup = pickup, dest = dest, up = false, t = 0 }
    log(string.format("booking %s: %s (%ds)", if ok and card then "HUD" else "text", words, SECONDS))
end

local function take_down(c: Choice)
    Prompt.clear()
    c.shortcuts = nil
    if not Services.active then Marks.clear() end
    Marks.second(nil)
    c.up = false
    c.last = nil
end

-- Without an answer.
function M.stop()
    if now ~= nil then
        take_down(now :: Choice)
        Line.off("offer")
        now = nil
    end
end

local function phone_out(): boolean
    local gameui = (vise :: any).gameui
    if gameui == nil or gameui.phone == nil or gameui.phone.is_open == nil then
        return false
    end
    local ok, open = pcall(gameui.phone.is_open)
    return ok and open == true
end

local function firstDisplay(c: Choice)
    if c.started then return end
    c.started=true
    if c.info and c.info.title then
        Journal.booking(c.info.title)
    end
end

local function put_up(c: Choice)
    firstDisplay(c)
    c.up = true
    if not Services.active then Marks.spot(Marks.STYLE_PLACE, c.pickup, Marks.NAME_PICKUP) end
    Marks.second(c.dest, Marks.NAME_DEST)
end

-- The phone and HUD reference the same offer object and the same deadline.
function M.pending(): boolean return now~=nil end
function M.peek(): any
    local c = now
    if not c or not c.info or not c.ready then return nil end
    return c
end

function M.visible(c: any): number
    if c == now and not c.started then firstDisplay(c) end
    return math.max(0, math.ceil(SECONDS - c.t))
end

function M.respond(c: any, answer: string, balance: any?)
    if c ~= now or not c or not c.started or c.phoneAnswer or c.t >= SECONDS then return end
    if answer == "accept" or answer == "decline" then c.phoneAnswer = answer
    elseif answer == "keep" and balance then c.phoneAnswer,c.balance = answer,balance end
end

function M.tick(dt: number, sits: boolean, cab: string, validate: ((string, any) -> string?)?): string?
    local c = now
    if c == nil then return nil end
    if U.paused() or U.stood > 0 then
        Line.off("offer")
        c.last, c.phoneAnswer, c.balance = nil, nil, nil
        if c.up or c.shortcuts~=nil then take_down(c) end
        return nil
    end
    if c.started then
        c.t += dt
        if c.t >= SECONDS then
            local expired = if validate then validate("expired",nil) else "expired"
            M.stop()
            log(string.format("offer expired after %.1fs", c.t))
            return expired
        end
    end
    c.ready = sits and Line.offer_ready()
    local phone = phone_out()
    local reply,balance = c.phoneAnswer,c.balance
    c.phoneAnswer,c.balance = nil,nil
    -- Keep refuelling independent of visibility and the shared deadline.
    local canPrompt = c.ready and not phone and not Pump.at(cab)
    if not canPrompt and c.shortcuts ~= nil then
        Prompt.clear()
        c.shortcuts = nil
    end
    -- A native prompt conflict can reject registration or invalidate a pair.
    -- Retry only our handles, never the offer or its timer.
    if canPrompt and c.shortcuts ~= nil and U.clock >= (c.promptCheck or 0) then
        c.promptCheck = U.clock + 1
        if not c.shortcuts or not Prompt.valid() then
            c.shortcuts = nil
        end
    end
    if not reply and canPrompt and c.shortcuts and c.up then
        reply = Prompt.answer()
    end
    if reply and c.ready then
        -- A rejected protection request leaves the original timer and card intact.
        if validate then reply=validate(reply,balance) elseif reply=="keep" then reply=nil end
        if not reply then return nil end
        log(string.format("booking %s after %.1fs",reply,c.t))
        M.stop()
        if reply == "accept" then Marks.second(c.dest, Marks.NAME_DEST) end
        return reply
    end
    if not c.ready or (phone and c.started) then
        Line.off("offer")
        c.last = nil
        if c.up then take_down(c) end
        return nil
    end
    if canPrompt and c.shortcuts == nil then
        c.shortcuts = Prompt.offer()
        c.promptCheck = U.clock + 1
        log("booking shortcuts=" .. tostring(c.shortcuts))
    end
    local left = SECONDS - c.t
    if c.card then
        if Notice.draw(c.card, left, SECONDS) then
            if not c.up then
                Line.off("note")
                put_up(c)
            end
            return nil
        end
        c.card = nil
        if c.up then take_down(c) end
    end
    local n = math.ceil(left)
    if n ~= c.last then
        Line.set("offer", string.format("%s  (%ds)", c.words, n))
        c.last = n
    end
    if not c.up and Line.shows("offer") then put_up(c) end
    return nil
end

return M
