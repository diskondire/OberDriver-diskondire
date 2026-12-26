--!strict
-- People near a point, by an item set of _GET_ENTITIES_NEAR_POINT: GET_CLOSEST_PED finds nobody.

local H = require("vise_helpers")
local Passers = require("rydeme/passengers/passers")
local Cleanup = require("rydeme/passengers/cleanup")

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
    if not okc or type(set)~="number" or set<0 then
        scan.err = "create: " .. tostring(set)
        return scan
    end
    local okn, n = pcall(vise.native.call, "ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, radius,
        set, kind)
    if okn and type(n)=="number" and n>=0 then
        scan.count = n
        local oks, size = pcall(vise.native.call, "ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set)
        if oks and type(size)=="number" and size>=0 then
            scan.size = size
            for i = 0, math.min(size, 64) - 1 do
                local oki, item = pcall(vise.native.call, "ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i,
                    set)
                if oki then
                    local okp, ped = pcall(vise.native.call, convert or "MISC::_GET_PED_FROM_INDEXED_ITEM", "i32->h", item)
                    local checked,valid=pcall(vise.native.handle_valid,ped)
                    if okp and checked and valid==true then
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
    if not pcall(vise.native.call, "ITEMSETS::DESTROY_ITEMSET", "i32->", set) then scan.err="destroy" end
    return scan
end

local function flag(name: string, sig: string, ...: any): boolean
    local ok, yes = pcall(vise.native.call, name, sig, ...)
    return ok and yes == true
end

local function negative(name: string, sig: string, ...: any): boolean
    local ok, value = pcall(vise.native.call, name, sig, ...)
    return ok and value == false
end

-- Up to nine calls: asked of as few as can be.
function M.ordinary(ped: string, cars: boolean?): boolean
    local okm, model = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
    return ped ~= H.player_ped() and okm and not M.PLAYER_MODELS[model :: string]
        and flag("ENTITY::IS_ENTITY_A_PED", "h->b", ped)
        and flag("PED::IS_PED_HUMAN", "h->b", ped)
        and flag("ENTITY::IS_ENTITY_VISIBLE", "h->b", ped)
        and negative("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped)
        and negative("PED::IS_PED_A_PLAYER", "h->b", ped)
        and (cars == true or negative("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false))
        and negative("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true)
end

type Nearby = { ped: string, d: number }
local function nearest(x: number, y: number, z: number, radius: number, seen: {[string]: number}?): { Nearby }
    local list: { Nearby } = {}
    for _, ped in M.scan(x, y, z, radius, M.PED_TYPE).handles do
        -- The wider pass has the same origin and already skips these
        -- handles. Preserve sort inputs (including ties), retry failed reads.
        local d=if seen then seen[ped] else nil
        if d==nil then
            local ok, px, py = H.entity_coords(ped)
            if not ok then continue end
            local dx, dy = px - x, py - y
            d=dx * dx + dy * dy
        end
        table.insert(list, { ped = ped, d = d })
    end
    table.sort(list, function(a, b)
        return a.d < b.d
    end)
    return list
end

function M.walkers(x: number, y: number, z: number, radius: number, cars: boolean?): { string }
    local out = {}
    for _, entry in nearest(x, y, z, radius,nil) do
        local ped=entry.ped
        if M.ordinary(ped, cars) then
            table.insert(out, ped)
        end
    end
    return out
end

-- Unfiltered: a fresh spawn has no clothes yet and may fail the walker tests.
function M.of_model(x: number, y: number, z: number, radius: number, model: string): { string }?
    local scan = M.scan(x, y, z, radius, M.PED_TYPE)
    if scan.err or scan.count~=scan.size or scan.size~=#scan.handles then return nil end
    local out = {}
    local seen: {[string]: boolean} = {}
    for _, ped in scan.handles do
        if seen[ped] then return nil end
        seen[ped]=true
        local okm, m = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
        if not okm or type(m)~="string" or #m~=18 or m=="0x0000000000000000" or not m:match("^0x%x+$") then return nil end
        if m == model then
            table.insert(out, ped)
        end
    end
    return out
end

-- M6: require the same hidden, on-foot arrival evidence as the wardrobe pilot.
function M.ours(ped: string, model: string, born: {x:number,y:number,z:number}): boolean
    local player=H.player_ped()
    if not player or ped==player or Cleanup.records()[ped] or M.PLAYER_MODELS[model] then return false end
    local ok,actual=pcall(vise.native.call,"ENTITY::GET_ENTITY_MODEL","h->u64",ped)
    if not ok or actual~=model or not flag("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",ped)
        or not negative("PED::IS_PED_A_PLAYER","h->b",ped)
        or not negative("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)
        or not negative("ENTITY::IS_ENTITY_VISIBLE","h->b",ped) then return false end
    local located,x,y,z=H.entity_coords(ped)
    return located and type(x)=="number" and type(y)=="number" and type(z)=="number"
        and (x-born.x)^2+(y-born.y)^2+(z-born.z)^2<1.1^2
end

function M.describe(ped: string): string
    return string.format("human=%s visible=%s mission=%s", tostring(flag("PED::IS_PED_HUMAN", "h->b", ped)),
        tostring(flag("ENTITY::IS_ENTITY_VISIBLE", "h->b", ped)),
        tostring(flag("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped)))
end

-- 6+ is a direct match, 2-5 a related style. Service only breaks ties within a tier.
local weights: {[string]:{[string]:number}} = {
    Business={formal=18,business=14,smart=7,club=3},
    ["Airport transfer"]={visitor=8,formal=4,business=4,smart=3,casual=2},
    Hospitality={visitor=8,smart=4,formal=3,business=3,club=3},
    Resort={visitor=6,beach=8,marine=7,club=4,sport=2},
    Nightlife={evening=10,smart=4},
    Shopping={shopping=10,arts=6,casual=4,visitor=3},
    ["Residential commute"]={casual=6,formal=6,business=6,smart=3},
    ["Transport connection"]={casual=6,visitor=6,formal=3,business=3},
    Leisure={sport=6,beach=6,outdoor=7,marine=7,arts=6,club=6,visitor=4,casual=3},
}
local function preference(info:any): {[string]:number}?
    if not info then return nil end
    local context=info.context
    if info.purpose=="Airport transfer" then return weights[info.purpose] end
    if context and context.accommodation then
        if context.accommodation=="Resort" then return weights.Resort end
        return weights.Hospitality
    end
    return weights[info.purpose]
end

-- Local stream so appearance decisions cannot move the next dispatch draw.
local seed=521
local function priority(style:string, profile:{[string]:number}?, service:string?):number
    local weight=if profile then profile[style] or 1 else 1
    if service=="Executive" or service=="Premium" or service=="Premium XL" then
        if style=="formal" or style=="smart" or style=="business" then weight*=if service=="Executive" then 4 else 2 end
    elseif (service=="Saver" or service=="Moto") and style=="casual" then
        weight*=2
    end
    seed=(seed*48271)%2147483647
    return -math.log(seed/2147483647)/weight
end

-- Recent handles are hints only. No entity is retained by this history.
local recent: {string} = {}
local lastModel: string? = nil
function M.served(ped: string, model: string?)
    if #recent >= 6 then table.remove(recent,1) end
    table.insert(recent,ped)
    lastModel=model
end

local function tier(style:string, profile:{[string]:number}?, service:string?):number
    if profile then
        local weight=profile[style] or 0
        return if weight>=6 then 1 elseif weight>0 then 2 else 3
    end
    if service=="Executive" or service=="Premium" or service=="Premium XL" then
        if style=="formal" or style=="smart" or style=="business" then return 1 end
    elseif (service=="Saver" or service=="Moto") and style=="casual" then return 1 end
    return 3
end

function M.matchRank(model:string, info:any, exclude:string?, other:string?):number
    local style=Passers[model]
    if not style or style=="excluded" then return 99 end
    local rank=tier(style,preference(info),info and info.rideId)
    if model==exclude or model==other then return rank+6 end
    -- Prefer a different model within the same tier, but keep a job match
    -- ahead of unrelated models from a different ride.
    if model==lastModel then return rank+0.5 end
    return rank
end

-- One bounded scan per location for classified jobs. Stop early only after
-- finding a safe direct match. Never put a duplicate ahead of a fresh model.
function M.passer_by(x: number, y: number, z: number, radius: number, cars: boolean?, exclude: string?, info: any?, other: string?): (string?,number)
    local profile=preference(info)
    local service=info and info.rideId
    local ranked=profile~=nil or service=="Executive" or service=="Premium" or service=="Premium XL"
        or service=="Saver" or service=="Moto"
    local best:string?=nil
    local rank,score=99,math.huge
    local remaining=4
    local seen:{[string]:number}={}
    local first=if ranked then radius else math.min(radius,40)
    for _,r in {first,radius} do
        for _,entry in nearest(x,y,z,r,seen) do
            local ped=entry.ped
            if seen[ped]~=nil or table.find(recent,ped) then continue end
            seen[ped]=entry.d
            if rank==1 then remaining-=1 end
            local ok,model=pcall(vise.native.call,"ENTITY::GET_ENTITY_MODEL","h->u64",ped)
            if ok and type(model)=="string" then
                local candidate=M.matchRank(model,info,exclude,other)
                if candidate<99 and candidate<=rank then
                    local key=if ranked then priority(Passers[model],profile,service) else 0
                    if (candidate<rank or key<score) and M.ordinary(ped,cars) then
                        best,rank,score=ped,candidate,key
                        if not ranked and rank==3 then return best,rank end
                    end
                end
            end
            if remaining==0 then break end
        end
        if r==radius then break end
    end
    return best,rank
end

function M.vehicles(x: number, y: number, z: number, radius: number): { string }
    return M.scan(x, y, z, radius, 2, "MISC::_GET_VEHICLE_FROM_INDEXED_ITEM").handles
end

return M
