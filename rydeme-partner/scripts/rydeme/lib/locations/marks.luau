--!strict
-- What the map shows of the ride, as a mission does. The fare's blip is a coordinate blip moved along:
-- a blip on the ped outlives a fare that vanishes.

local U = require("rydeme/core/util")
local GameUI = require("game_ui")
local call, log, distance, position = U.call, U.log, U.distance, U.position

local M = {}

type Point = { x: number, y: number, z: number }

M.STYLE_FARE = 0x1857A152 -- BLIP_STYLE_OBJECTIVE
M.STYLE_PLACE = 0x1857A152
M.STYLE_CAB = 0x1857A152
M.NAME_PICKUP = 0x681A418A
M.NAME_FARE = 0x5BBBAF27
M.NAME_DEST = 0xDCA49336
M.NAME_CAB = 0x013C62B2

-- Slot zero belongs to the player. Never start or clear a job there.
local JOB_SLOTS = {1,2}
local slot: number? = nil
local COLOR_OBJECTIVE = 0x0490DEB3
local ROUTE_FLAGS = 0
local NO_ENTITY = string.rep("\0", 16)
local REROUTE_M = 15
local REROUTE_EVERY = 3

local SECOND_STYLE_NAME = "rdyeme_next"
local SECOND_COLOR = 0x8E5CF7

type Target = { style: number, p: Point, entity: string?, no_route: boolean?, label: number? }

local ride: Target? = nil
local cab: string? = nil
local blip: number? = nil
local blipAt: Point? = nil
local blip_style = 0
local blip_label: number? = nil
local follows = false
local routed: Point? = nil
local since_route = 0
local since_check = 0
local missionActive = false

local second: number? = nil
local second_style: number? = nil
local second_style_tried = false

local function remove_second()
    if second == nil then
        return
    end
    local b = buffer.create(4)
    buffer.writei32(b, 0, second :: number)
    call("MAP::REMOVE_BLIP", "buf->", b)
    second = nil
end

local function style_of_second(): number
    if not second_style_tried then
        second_style_tried = true
        local style, err = GameUI.map.style(SECOND_STYLE_NAME, { parent = M.STYLE_PLACE,
            sprite_color = SECOND_COLOR, frame_color = SECOND_COLOR })
        second_style = style
        log(if style ~= nil then string.format("second mark style %08X (colour %06X)", style :: number, SECOND_COLOR)
            else "second mark style not made: " .. tostring(err))
    end
    return second_style or M.STYLE_PLACE
end

local function name(id: number, label: number?)
    if label ~= nil then
        call("MAP::_BLIP_SET_TEXT_BY_HASH", "i32,u32->", id, label)
    end
end

function M.second(p: Point?, label: number?)
    if p == nil then
        remove_second()
        return
    end
    local q = p :: Point
    if second ~= nil then
        call("MAP::SET_BLIP_COORDS", "i32,v3->b", second, q.x, q.y, q.z)
        name(second :: number, label)
        return
    end
    local ok, id = call("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", style_of_second(), q.x, q.y, q.z)
    if ok and type(id) == "number" and id ~= 0 then
        second = id
        name(id, label)
    end
end

local function remove_blip()
    if blip == nil then
        return
    end
    local b = buffer.create(4)
    buffer.writei32(b, 0, blip :: number)
    call("MAP::REMOVE_BLIP", "buf->", b)
    blip = nil
    blipAt = nil
    blip_label = nil
end

local function stop_route()
    if slot and not missionActive then
        call("PATH::_STOP_ROUTE_IN_GPS_SLOT", "i32->", slot)
    end
    follows = false
    slot,routed = nil,nil
end

local function route(p: Point)
    if missionActive then return end
    if slot and follows and blipAt then
        routed = p
        return
    end
    if slot and not follows and routed and distance(routed :: Point,p)<=1 then return end
    stop_route()
    routed,since_route,since_check = p,0,0
    for _,candidate in JOB_SLOTS do
        local ok,busy=call("PATH::_HAS_ROUTE_IN_GPS_SLOT","i32->b",candidate)
        if ok and busy==false then
            -- Distance is drawn only for slot 1. Never replace the player's slot 0.
            if candidate==1 and blip and blipAt and vise.native.resolve and vise.native.resolve("VISE::_START_GPS_ROUTE_TO_BLIP") then
                local sent,started=call("VISE::_START_GPS_ROUTE_TO_BLIP","i32,u32,u32,i32->i32",
                    candidate,COLOR_OBJECTIVE,ROUTE_FLAGS,blip)
                if sent and started==1 then
                    slot,follows=candidate,true
                    return
                end
            end
            local sent,started=call("VISE::_START_GPS_ROUTE","i32,u32,u32,v3,h->i32",
                candidate,COLOR_OBJECTIVE,ROUTE_FLAGS,p.x,p.y,p.z,NO_ENTITY)
            if sent and started==1 then
                slot=candidate
                log("job GPS slot "..candidate)
                return
            end
        end
    end
    -- Keep the marker and retry later if another script owns both slots.
end

local function watch_route(dt: number)
    if not routed or missionActive then return end
    since_check+=dt
    if since_check<1 and U.stood==0 then return end
    since_check=0
    if slot then
        local ok,has=call("PATH::_HAS_ROUTE_IN_GPS_SLOT","i32->b",slot)
        if not ok or has~=false then return end
        slot=nil
    end
    route(routed :: Point)
end

local function moveBlip(p: Point)
    local last = blipAt
    if last and last.x == p.x and last.y == p.y and last.z == p.z and U.stood == 0 then return end
    local ok, moved = call("MAP::SET_BLIP_COORDS", "i32,v3->b", blip, p.x, p.y, p.z)
    blipAt = if ok and moved then p else nil
end

local function show(t: Target)
    local p = t.p
    if t.entity ~= nil then
        p = position(t.entity :: string) or p
    end
    if blip ~= nil and blip_style == t.style then
        moveBlip(p)
    else
        if follows then stop_route() end
        remove_blip()
        local ok, id = call("MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", t.style, p.x, p.y, p.z)
        if ok and type(id)=="number" and id~=0 then
            blip = id
            blipAt = p
            blip_style = t.style
        end
    end
    if blip ~= nil and t.label ~= blip_label then
        name(blip :: number, t.label)
        blip_label = t.label
    end
    if t.no_route then
        stop_route()
    else
        route(p)
    end
end

local function current(): Target?
    if cab ~= nil then
        local p = position(cab :: string)
        if p ~= nil then
            return { style = M.STYLE_CAB, p = p, entity = cab, label = M.NAME_CAB }
        end
    end
    return ride
end

function M.target(style: number, p: Point, entity: string?, label: number?)
    ride = { style = style, p = p, entity = entity, label = label }
    if cab == nil then
        show(ride :: Target)
    end
end

function M.spot(style: number, p: Point, label: number?)
    ride = { style = style, p = p, no_route = true, label = label }
    if cab == nil then
        show(ride :: Target)
    end
end

function M.away(the_cab: string?)
    if the_cab == cab then
        return
    end
    cab = the_cab
    local t = current()
    if t ~= nil then
        show(t)
    else
        stop_route()
        remove_blip()
    end
end

function M.end_route()
    if ride ~= nil then
        (ride :: Target).no_route = true
        if cab == nil then
            stop_route()
        end
    end
end

function M.clear()
    ride = nil
    if cab == nil then
        stop_route()
        remove_blip()
    end
end

function M.clear_all()
    remove_second()
    ride = nil
    cab = nil
    stop_route()
    remove_blip()
end

-- A save was loaded: the old world's blips and route went with it, and their numbers may be the new world's.
function M.forget()
    follows=false
    second, blip, blip_label, routed, blipAt, slot = nil, nil, nil, nil, nil, nil
    ride, cab = nil, nil
end

function M.tick(dt: number)
    watch_route(dt)
    local t = current()
    if t == nil or t.entity == nil or blip == nil then
        return
    end
    -- current() has already sampled the cab when it is the active target.
    local p = if cab and t.entity == cab then t.p else position(t.entity :: string)
    if p == nil then
        return
    end
    moveBlip(p)
    if follows then
        if blipAt then routed=p else route(p) end
        return
    end
    since_route += dt
    if not t.no_route and since_route > REROUTE_EVERY and (routed == nil or distance(routed :: Point, p) > REROUTE_M) then
        route(p)
    end
end

-- Never clear an unowned route at startup, world changes or mission handoff.
function M.reset(mission: boolean)
    follows=false
    missionActive=mission
    slot,routed=nil,nil
end

function M.mission_started()
    stop_route()
    missionActive=true
    M.clear_all()
end

function M.mission_over()
    missionActive=false
end

return M
