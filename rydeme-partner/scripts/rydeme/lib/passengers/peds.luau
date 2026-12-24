--!strict
-- People near a point, by an item set of _GET_ENTITIES_NEAR_POINT: GET_CLOSEST_PED finds nobody.

local H = require("vise_helpers")
local Passers = require("rydeme/passengers/passers")

local M = {}

M.PED_TYPE = 1

-- The protagonists' kits.
M.PLAYER_MODELS = {
    ["0x6B13B6B43F959856"] = true, -- vise-validate: model-hash (player_story000_00)
    ["0xFBF1DAE41545B75D"] = true, -- vise-validate: model-hash (player_story000_01)
} :: { [string]: boolean }

export type Scan = { handles: { string }, count: number, size: number, err: string? }

function M.scan(x: number, y: number, z: number, radius: number, kind: number, convert: string?): Scan
    local scan: Scan = { handles = {}, count = -1, size = -1, err = nil }
    local okc, set = pcall(vise.native.call, "ITEMSETS::CREATE_ITEMSET", "b->i32", true)
    if not okc then
        scan.err = "create: " .. tostring(set)
        return scan
    end
    local okn, n = pcall(vise.native.call, "ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, radius,
        set, kind)
    if okn then
        scan.count = n
        local oks, size = pcall(vise.native.call, "ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set)
        if oks then
            scan.size = size
            for i = 0, math.min(size, 64) - 1 do
                local oki, item = pcall(vise.native.call, "ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i,
                    set)
                if oki then
                    local okp, ped = pcall(vise.native.call, convert or "MISC::_GET_PED_FROM_INDEXED_ITEM", "i32->h", item)
                    if okp and vise.native.handle_valid(ped) then
                        table.insert(scan.handles, ped)
                    end
                end
            end
        else
            scan.err = "size: " .. tostring(size)
        end
    else
        scan.err = "near: " .. tostring(n)
    end
    pcall(vise.native.call, "ITEMSETS::DESTROY_ITEMSET", "i32->", set)
    return scan
end

local function flag(name: string, sig: string, ...: any): boolean
    local ok, yes = pcall(vise.native.call, name, sig, ...)
    return ok and yes == true
end

-- Up to nine calls: asked of as few as can be.
function M.ordinary(ped: string, cars: boolean?): boolean
    local okm, model = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
    return ped ~= H.player_ped() and okm and not M.PLAYER_MODELS[model :: string]
        and flag("ENTITY::IS_ENTITY_A_PED", "h->b", ped)
        and flag("PED::IS_PED_HUMAN", "h->b", ped)
        and flag("ENTITY::IS_ENTITY_VISIBLE", "h->b", ped)
        and not flag("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped)
        and not flag("PED::IS_PED_A_PLAYER", "h->b", ped)
        and (cars == true or not flag("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false))
        and not flag("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true)
end

local function nearest(x: number, y: number, z: number, radius: number): { string }
    local list: { { ped: string, d: number } } = {}
    for _, ped in M.scan(x, y, z, radius, M.PED_TYPE).handles do
        local ok, px, py = H.entity_coords(ped)
        if ok then
            local dx, dy = px - x, py - y
            table.insert(list, { ped = ped, d = dx * dx + dy * dy })
        end
    end
    table.sort(list, function(a, b)
        return a.d < b.d
    end)
    local out = {}
    for _, e in list do
        table.insert(out, e.ped)
    end
    return out
end

function M.walkers(x: number, y: number, z: number, radius: number, cars: boolean?): { string }
    local out = {}
    for _, ped in nearest(x, y, z, radius) do
        if M.ordinary(ped, cars) then
            table.insert(out, ped)
        end
    end
    return out
end

-- Unfiltered: a fresh spawn has no clothes yet and may fail the walker tests.
function M.of_model(x: number, y: number, z: number, radius: number, model: string): { string }
    local out = {}
    for _, ped in M.scan(x, y, z, radius, M.PED_TYPE).handles do
        local okm, m = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
        if okm and m == model then
            table.insert(out, ped)
        end
    end
    return out
end

-- Our spawn: a mission entity on foot. A passer-by of the same model is neither.
function M.ours(ped: string): boolean
    return flag("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped) == true
        and not flag("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false)
end

function M.describe(ped: string): string
    return string.format("human=%s visible=%s mission=%s", tostring(flag("PED::IS_PED_HUMAN", "h->b", ped)),
        tostring(flag("ENTITY::IS_ENTITY_VISIBLE", "h->b", ped)),
        tostring(flag("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped)))
end

-- Optional VISE example models. Never request or whitelist an asset.
local beach, business = {}, {}
if vise.mm3_64 then
    for name, pool in {a_m_y_beach_01=beach, a_f_y_beach_01=beach, a_m_m_business_01=business} do
        local ok, hash=pcall(vise.mm3_64,name)
        if ok and hash and Passers[hash] then pool[hash]=true end
    end
end
-- Recent handles are hints only. No entity is retained by this history.
local recent: {string} = {}
local lastModel: string? = nil
function M.served(ped: string, model: string?)
    if #recent >= 6 then table.remove(recent,1) end
    table.insert(recent,ped)
    lastModel=model
end

local NEAR = 40
-- Nobody at work, no police, no gang: a fare gets the passer-by's model and clothes.
function M.passer_by(x: number, y: number, z: number, radius: number, cars: boolean?, exclude: string?, context: any?, other: string?): string?
    local preferred=nil
    if context then
        if context.pickup==4 or context.dropoff==4 or context.via==4 or context.via3==4 then
            preferred=business
        elseif context.accommodation=="Resort" or context.pickup==8 or context.dropoff==8 or context.via==8 or context.via3==8 then
            preferred=beach
        end
    end
    local repeatModel: string? = nil
    local seen: {[string]:boolean} = {}
    local alternative: string? = nil
    local first: string? = nil
    local remaining=4
    -- close by first: in town that is a handful of people, and the first who fits ends the search
    for _, r in { math.min(radius, NEAR), radius } do
        for _, ped in nearest(x, y, z, r) do
            if seen[ped] or table.find(recent,ped) then continue end
            seen[ped]=true
            local ok, model = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
            if first then remaining-=1 end
            if ok and Passers[model :: string] and (not first or (preferred and preferred[model :: string]))
                and M.ordinary(ped, cars) then
                if model==exclude or model==other then
                    alternative=alternative or ped
                elseif model==lastModel then
                    repeatModel=repeatModel or ped
                elseif not preferred or not next(preferred) or preferred[model :: string] then
                    return ped
                else
                    first=ped
                end
            end
            if remaining==0 then return first end
        end
        if first then return first end
        if r == radius then
            break
        end
    end
    return repeatModel or alternative
end

function M.vehicles(x: number, y: number, z: number, radius: number): { string }
    return M.scan(x, y, z, radius, 2, "MISC::_GET_VEHICLE_FROM_INDEXED_ITEM").handles
end

return M
