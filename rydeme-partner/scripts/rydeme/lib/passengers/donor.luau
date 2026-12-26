--!strict
-- An outfit donor held during a shift: a spawned fare stays invisible until it copies the outfit of a ped of its
-- model, and at a lonely pickup nobody may be near.

local U = require("rydeme/core/util")
local Peds = require("rydeme/passengers/peds")
local call, log, exists, model_of, handle_buffer = U.call, U.log, U.exists, U.model_of, U.handle_buffer

local M = {}

-- A second, different model is useful only during an accepted Group pickup.
type Source = {ped:string, model:string}
local held: {Source} = {}
local wait = 0
local SCAN_EVERY, RANGE = 3, 250

local function valid(h: Source): boolean
    return exists(h.ped) and model_of(h.ped)==h.model
end

local function release(i: number)
    local h=table.remove(held,i) :: Source
    if valid(h) then
        call("ENTITY::SET_PED_AS_NO_LONGER_NEEDED", "buf->", handle_buffer(h.ped))
    end
end

function M.tick(cab: string, dt: number, group: boolean?)
    local limit=if group then 2 else 1
    if #held>limit then release(#held) end
    wait-=dt
    if wait>0 then return end
    for i=#held,1,-1 do
        if not valid(held[i]) then table.remove(held,i) end
    end
    if #held>=limit then wait=0.5 return end
    wait=SCAN_EVERY
    local here=U.position(cab)
    if not here then return end
    local skip=held[1] and held[1].model
    local ped=Peds.passer_by(here.x,here.y,here.z,RANGE,true,skip)
    if not ped then return end
    local model=model_of(ped)
    if model and model~=skip and call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",ped,true,true) then
        table.insert(held,{ped=ped,model=model})
        if #held>=limit then wait=0.5 end
    end
end

function M.get(exclude: string?, other: string?, info:any?): (string?,number)
    local best:string?=nil
    local rank=99
    for _,h in held do
        if valid(h) then
            -- Dispatch only asks whether any donor is available.
            if not info and not exclude and not other then return h.ped,3 end
            local candidate=Peds.matchRank(h.model,info,exclude,other)
            if candidate<rank then best,rank=h.ped,candidate end
        end
    end
    return best,rank
end

function M.holds(ped: string): boolean
    for _, h in held do
        if h.ped==ped then return true end
    end
    return false
end

function M.release(ped: string?)
    for i=#held,1,-1 do
        if not ped or held[i].ped==ped then
            release(i)
            wait=0
        end
    end
end

function M.forget_world()
    table.clear(held)
    wait = 0
end

return M
