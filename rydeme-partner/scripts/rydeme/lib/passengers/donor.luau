--!strict
-- An outfit donor held during a shift: a spawned fare stays invisible until it copies the outfit of a ped of its
-- model, and at a lonely pickup nobody may be near.

local U = require("rydeme/core/util")
local Peds = require("rydeme/passengers/peds")
local call, log, exists, model_of, handle_buffer = U.call, U.log, U.exists, U.model_of, U.handle_buffer

local M = {}

local held: string? = nil
local wait = 0
local SCAN_EVERY, RANGE = 3, 250

function M.tick(cab: string, dt: number)
    wait -= dt
    if wait > 0 then return end
    -- M.get still validates immediately before use.
    if held ~= nil then
        if exists(held) then
            wait = 0.5
            return
        end
        log("outfit donor gone")
        held = nil
    end
    local here = U.position(cab)
    if not here then return end
    wait = SCAN_EVERY
    local ped = Peds.passer_by(here.x, here.y, here.z, RANGE, true)
    if ped == nil then
        return
    end
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
    held = ped
    wait = 0.5
    log("outfit donor held, model " .. tostring(model_of(ped)))
end

function M.get(): string?
    if held ~= nil and exists(held) then
        return held
    end
    return nil
end

function M.release(ped: string?)
    local h = held
    if h == nil or (ped ~= nil and ped ~= h) then
        return
    end
    held = nil
    wait = 0
    if exists(h) then
        call("ENTITY::SET_PED_AS_NO_LONGER_NEEDED", "buf->", handle_buffer(h))
    end
end

return M
