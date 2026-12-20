--!strict
-- Ober's totals (rides, distance, money, the best run of rides in a row, the game day's rides and money, rides per
-- area), kept in the story save: VISE writes them as a blob of the save, so they belong to a save like the money,
-- and a save without them starts at 0.

local U = require("pro_ober_util")

local Rating = require("pro_ober_rating")
local Config = require("pro_ober_config")
local M = {}
M.last = "" -- session-only receipt, no save format change

-- `day`: the game date of `day_rides`/`day_money` (year * 10000 + month * 100 + day); `areas`: rides per area
-- label of the drop-off.
export type Stats = { stars: number, reviews: number, rides: number, meters: number, money: number, best: number, day: number, day_rides: number,
    day_money: number, areas: { [number]: number } }

local function empty(): Stats
    return { stars = 0, reviews = 0, rides = 0, meters = 0, money = 0, best = 0, day = 0, day_rides = 0, day_money = 0, areas = {} }
end

M.now = empty()
local BLOB, LEGACY = "Ober Pro Stats", "Ober Stats"
-- the save generation the totals belong to; nil until first read
local save_gen: number? = nil
-- VISE did not read our blob at this load (first asked for after the load began): the save keeps its old totals and
-- this session's rides are only counted here.
local not_read = false

-- A save keeps at most 4096 bytes of ours: the areas with the fewest rides are left out past AREAS_BYTES.
local AREAS_BYTES = 3500

local function text_of(s: Stats): string
    type Entry = { label: number, n: number }
    local ranked: { Entry } = {}
    for label, n in s.areas do
        table.insert(ranked, { label = label, n = n })
    end
    table.sort(ranked, function(a: Entry, b: Entry): boolean
        return a.n > b.n or (a.n == b.n and a.label < b.label)
    end)
    local areas, size = {}, 0
    for _, e in ranked do
        local item = string.format("%08X:%d", e.label, e.n)
        size += #item + 1
        if size > AREAS_BYTES then
            break
        end
        table.insert(areas, item)
    end
    return string.format('{"v":3,"stars":%d,"reviews":%d,"rides":%d,"meters":%d,"money":%d,"best":%d,"day":%d,"day_rides":%d,"day_money":%d,'
        .. '"areas":"%s"}', s.stars, s.reviews, s.rides, math.floor(s.meters + 0.5), s.money, s.best, s.day, s.day_rides, s.day_money,
        table.concat(areas, ","))
end

local function from_text(text: string?): Stats
    local s = empty()
    if text == nil then
        return s
    end
    local function num(key: string): number
        return tonumber(string.match(text, '"' .. key .. '":(%-?[%d%.]+)')) or 0
    end
    s.stars, s.reviews = num("stars"), num("reviews")
    if s.reviews < 0 or s.stars < s.reviews or s.stars > s.reviews * 5 then
        s.stars, s.reviews = 0, 0
    end
    s.rides, s.meters, s.money = num("rides"), num("meters"), num("money")
    s.best, s.day, s.day_rides, s.day_money = num("best"), num("day"), num("day_rides"), num("day_money")
    for item in string.gmatch(string.match(text, '"areas":"([^"]*)"') or "", "[^,]+") do
        local label, n = string.match(item, "^(%x+):(%d+)$")
        local key, count = tonumber(label or "", 16), tonumber(n or "")
        if key ~= nil and count ~= nil then
            s.areas[key] = count
        end
    end
    return s
end

-- The game's date as one number (a game day lasts about 2 h of real time).
local function game_day(): number
    local oky, y = U.call("CLOCK::GET_CLOCK_YEAR", "->i32")
    local okm, m = U.call("CLOCK::GET_CLOCK_MONTH", "->i32")
    local okd, d = U.call("CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
    if not (oky and okm and okd and type(y) == "number" and type(m) == "number" and type(d) == "number") then
        return 0
    end
    return y * 10000 + m * 100 + d
end

local function gameui(): any
    return (vise :: any).gameui
end

local failure_logged: string? = nil

local function log_failure(why: any)
    local text = tostring(why)
    if text ~= failure_logged then
        failure_logged = text
        U.log("save stats not read: " .. text)
    end
end

local function save()
    local s = M.now
    local g = gameui()
    if save_gen == nil or not_read or g == nil or g.save_set == nil then
        return
    end
    local ok, done, err = pcall(g.save_set, BLOB, save_gen, text_of(s))
    if not (ok and done) then
        U.log("stats not handed to the save: " .. tostring(if ok then err else done))
    end
end

-- No fabricated reviews for trips from the original career.
function M.rating(): string
    return Rating.display(M.now.stars, M.now.reviews)
end

function M.generation(): number?
    return save_gen
end

function M.current(expected: number?): boolean
    if expected ~= save_gen then return false end
    local g = gameui()
    if not g or not g.save_get then return expected == nil end
    local ok, gen = pcall(g.save_get, BLOB)
    return ok and type(gen) == "number" and gen == expected
end

function M.dispatch(): (string, number)
    local s = M.now
    local d = Config.dispatch
    if s.reviews == 0 or s.reviews < d.minimumReviews then return "New driver", 0 end
    -- Compare the same two-decimal score shown on the phone.
    local avg = tonumber(string.format("%.2f", s.stars / s.reviews)) or 0
    if avg >= d.priority then return "High Priority", 0 end
    if avg >= d.standard then return "Standard Priority", d.standardDelay end
    return "Low Priority", d.lowDelay
end

function M.delay(): number
    local _, seconds = M.dispatch()
    return seconds
end

function M.cancelStars(aboard: boolean): number
    return math.clamp(math.floor(if aboard then Config.cancelAboard else Config.cancelBefore), 1, 5)
end

function M.cancelled(aboard: boolean)
    local s = M.now
    local stars = M.cancelStars(aboard)
    s.stars += stars
    s.reviews += 1
    M.last = string.format("Cancelled   /   $0   /   %d of 5 stars", stars)
    U.log(string.format("driver cancelled aboard=%s review=%d average=%s", tostring(aboard), stars, M.rating()))
    save()
end

function M.failed()
    local s = M.now
    s.stars += Rating.score(false, 0, 0, 0, 0, false, 0)
    s.reviews += 1
    M.last = "Interrupted   /   $0   /   1 of 5 stars"
    U.log("ride failed after boarding, 1 star")
    save()
end

function M.add(meters: number, money: number, area_label: number, stars: number)
    local s = M.now
    s.stars += stars
    s.reviews += 1
    U.log(string.format("review %d stars, average %s", stars, M.rating()))
    M.last = string.format("Completed   /   $%d   /   %d of 5 stars", money, stars)
    s.rides += 1
    s.meters += meters
    s.money += money
    local day = game_day()
    if day ~= s.day then
        s.day, s.day_rides, s.day_money = day, 0, 0
    end
    s.day_rides += 1
    s.day_money += money
    if area_label ~= 0 then
        s.areas[area_label] = (s.areas[area_label] or 0) + 1
    end
    save()
end

-- The shift's run of rides in a row now: a new best is kept.
function M.streak(n: number)
    if n > M.now.best then
        M.now.best = n
        save()
    end
end

-- The game day's rides and money (none when the last ride was on another day).
function M.today(): (number, number)
    local s = M.now
    if s.day == 0 or s.day ~= game_day() then
        return 0, 0
    end
    return s.day_rides, s.day_money
end

-- The area label with the most rides, 0 for none.
function M.top_area(): number
    local best, most = 0, 0
    for label, n in M.now.areas do
        if n > most or (n == most and label < best) then
            best, most = label, n
        end
    end
    return best
end

-- Reads the totals of a story save the game loaded. True when another save was loaded after the first read.
function M.tick(): boolean
    local g = gameui()
    if g == nil or g.save_get == nil then
        return false
    end
    local ok, gen, data, why = pcall(g.save_get, BLOB)
    if not ok or type(gen) ~= "number" or gen == save_gen then
        if not ok or gen == false then
            log_failure(if ok then data else gen)
        end
        return false
    end
    local first = save_gen == nil
    -- Never write the original name. Import only when the Pro slot really is absent.
    if data == nil and why ~= "not_read" then
        local read, oldGen, legacy, status = pcall(g.save_get, LEGACY)
        if not read or oldGen ~= gen or status == "not_read" then
            why = "not_read"
        elseif type(legacy) == "string" then
            data = legacy
            U.log("loaded legacy Ober Stats into Pro memory")
        end
    end
    M.last = ""
    save_gen = gen
    not_read = why == "not_read"
    if type(data) == "string" then
        local version = tonumber(string.match(data, '"v":(%d+)'))
        if not version or version > 3 or not string.find(data, '"rides":%d+') or not string.match(data, "}%s*$") then
            not_read = true
            U.log("unknown or damaged stats, writes disabled for this load")
        end
    end
    M.now = from_text(if type(data) == "string" then data else nil)
    U.log(string.format("save generation %d%s: %d rides, %.1f km, %d $, best run %d", gen,
        if not_read then " (not read at this load: counted, not saved)" elseif data == nil then " (none)" else "",
        M.now.rides, M.now.meters / 1000, M.now.money, M.now.best))
    return not first
end

-- Asked for at load, so VISE reads the blob at the first story save the game loads.
pcall(function()
    local g = gameui()
    if g ~= nil and g.save_get ~= nil then
        g.save_get(BLOB)
        g.save_get(LEGACY)
    end
end)

return M
