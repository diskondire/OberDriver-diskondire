--!strict
-- Standard context prompts require a fresh press after a confirmed release.
local U = require("rydeme/core/util")

local call, log = U.call, U.log

local M = {}

-- The game's "Accept" and "Decline" (global text block, in the player's language).
local ACCEPT_LABEL, DECLINE_LABEL = 0x44C423F6, 0x1DC4BA7F
local ACCEPT_ACTION, DECLINE_ACTION = vise.joaat("INPUT_CONTEXT_A"), vise.joaat("INPUT_CONTEXT_B")


local accept_id: number? = nil
local decline_id: number? = nil
local was_down: { [string]: boolean } = {}
-- A button held through a map close must be released first.
local armed: { [string]: boolean } = {}

local function make(action: number, label: number): number?
    local ok, id = call("HUD::_UI_PROMPT_REGISTER_BEGIN", "->i32")
    if not ok or type(id) ~= "number" or id <= 0 then
        return nil
    end
    call("HUD::_UI_PROMPT_SET_CONTROL_ACTION", "i32,u32->i32", id, action)
    call("HUD::UI_PROMPT_SET_TEXT", "i32,i32->", id, if label >= 0x80000000 then label - 0x100000000 else label)
    call("HUD::_UI_PROMPT_SET_STANDARD_MODE", "i32,i32->", id, 0)
    call("HUD::_UI_PROMPT_END_REGISTRATION", "i32->", id)
    call("HUD::_UI_PROMPT_SET_ENABLED", "i32,b->", id, true)
    call("HUD::_UI_PROMPT_SET_VISIBLE", "i32,b->", id, true)
    return id
end

local function remove(first: number?, second: number?)
    for _, id in { first, second } do
        if id ~= nil then
            local ok, valid = call("HUD::_UI_PROMPT_IS_VALID", "i32->b", id)
            if ok and valid then
                call("HUD::_UI_PROMPT_DELETE", "i32->", id)
            end
        end
    end
end

-- The phone owns navigation. These handles only advertise the game's
-- bindings and live independently of the Accept and Decline prompts.
local PREV, NEXT = vise.joaat("INPUT_GAME_MENU_TAB_LEFT"), vise.joaat("INPUT_GAME_MENU_TAB_RIGHT")
local previous: number? = nil
local following: number? = nil
local retryAt = 0
function M.pages(active: boolean, left: number, right: number)
    if not active then
        if previous or following then remove(previous, following) end
        previous, following, retryAt = nil, nil, 0
    elseif not previous and U.clock >= retryAt then
        previous, following = make(PREV, left), make(NEXT, right)
        if not previous or not following then
            remove(previous, following)
            previous, following, retryAt = nil, nil, U.clock + 2
            log("phone page prompts unavailable")
        end
    end
end

function M.clear()
    remove(accept_id, decline_id)
    accept_id, decline_id = nil, nil
    was_down = {}
    armed = {}
end

function M.forget()
    previous, following, retryAt = nil, nil, 0
    accept_id, decline_id = nil, nil
    was_down, armed = {}, {}
end

function M.offer(): boolean
    M.clear()
    accept_id = make(ACCEPT_ACTION, ACCEPT_LABEL)
    decline_id = make(DECLINE_ACTION, DECLINE_LABEL)
    if accept_id == nil or decline_id == nil then
        log("offer prompts not made")
        M.clear()
        return false
    end
    return true
end

local function pressed(id: number?, key: string): boolean
    if id == nil then
        return false
    end
    local ok, down = call("HUD::_UI_PROMPT_IS_PRESSED", "i32->b", id)
    if not ok or type(down) ~= "boolean" then return false end
    local now = down
    if not armed[key] then
        armed[key] = not now
        was_down[key] = now
        return false
    end
    local new = now and not was_down[key]
    was_down[key] = now
    return new
end

function M.valid(): boolean
    for _, id in { accept_id, decline_id } do
        local ok, valid = call("HUD::_UI_PROMPT_IS_VALID", "i32->b", id)
        if ok and valid == false then return false end
    end
    return true
end

function M.answer(): string?
    local yes = pressed(accept_id, "accept")
    if pressed(decline_id, "decline") then return "decline" end
    return if yes then "accept" else nil
end

return M
