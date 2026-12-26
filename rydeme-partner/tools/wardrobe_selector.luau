-- Private Developer pilot and offline tests. No entity, dispatch RNG or game state dependencies.
local Selector = {}

-- Match passengers/peds.luau job tiers and service tie-breaks.
local weights = {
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

-- Only the Strict purpose index carries these cues. Read the current trip on
-- every draw, since consecutive jobs can reuse the same purpose selector.
local staffSite = {
    ["flight uniform"]=1, ["service uniform"]=2, ["bar uniform"]=3,
    ["retail uniform"]=5, ["transport uniform"]=7, ["venue uniform"]=8,
}

local function strictWeight(style, cue, purpose, context, weight)
    local origin, dest, period = context.pickup, context.dropoff, context.period
    if not origin or not dest or not period then return weight, 1 end
    local evening = period == 3 or period == 4
    local site = staffSite[style]
    if site then
        -- A nearby venue can support an employee trip. Keep the guest tier ahead.
        local shift = (dest == site and period == 1) or (origin == site and evening)
        return weight, if shift then 1.5 elseif origin == site or dest == site then 1 else 0.5
    end
    if style == "work uniform" then return weight, 0.5 end
    if purpose == "Residential commute" and (style == "business" or style == "smart") then
        local rush = (dest == 4 and period == 1) or (origin == 4 and period == 3)
        return weight, if rush then 1.5 else 1
    elseif purpose == "Nightlife" then
        local nightOut = (dest == 3 and period == 3) or (origin == 3 and period == 4)
        if cue == "evening" then return 10, if nightOut then 2 else 1.5 end
        if style == "evening" then return weight, 0.75 end
    elseif purpose == "Resort" then
        if style == "relaxed" then return 6, 1 end
        if evening and (style == "evening" or style == "dressy") then return 6, 1 end
    elseif purpose == "Leisure" then
        if style == "casual" then return 6, 1 end
        if style == "sport" then
            local active = cue == "athletic" and (origin == 8 or dest == 8)
            return weight, if not active then 0.25 elseif period == 4 then 0.5 else 1
        end
    elseif purpose == "Shopping" and style == "relaxed" and cue == "ordinary" then
        return 2, 1
    elseif purpose == "Hospitality" then
        -- Keep staff and guests in rotation without promoting every casual look.
        if style == "casual" then return weight, 1.5 end
        if evening and cue == "evening" then return weight, 2 end
    end
    if style == "beach" then
        return weight, if cue == "summer" and period ~= 4 then 1 else 0.5
    end
    return weight, 1
end

local function priority(style, info, strictCue)
    local purpose = info.purpose
    local stay = info.context and info.context.accommodation
    if stay and purpose ~= "Airport transfer" then
        purpose = if stay == "Resort" then "Resort" else "Hospitality"
    end
    local profile = weights[purpose]
    local weight = profile and profile[style] or 0
    local factor = 1
    if strictCue and info.context then
        weight, factor = strictWeight(style, strictCue, purpose, info.context, weight)
    end
    local service = info.rideId
    local boost = 1
    if service == "Executive" or service == "Premium" or service == "Premium XL" then
        if style == "formal" or style == "smart" or style == "business" then
            boost = if service == "Executive" then 4 else 2
        end
    elseif (service == "Saver" or service == "Moto") and style == "casual" then
        boost = 2
    end
    local rank = if weight >= 6 or (not profile and boost > 1) then 1 elseif weight > 0 then 2 else 3
    return rank, math.max(1, weight) * boost * factor, profile == nil or weight > 0
end

local function fits(model, look, info)
    if look.screen == "sport" then return info.purpose == "Leisure" end
    if look.screen ~= "everyday" then return false end
    if model.phase ~= 3 and model.phase ~= 5 then return true end
    local context = info.context or {}
    return (model.role ~= nil and context.passengerRole == model.role)
        or (info.purpose == "Residential commute" and context.offDuty == true)
end

local function validKey(value)
    return type(value) == "string" and #value == 18 and string.match(value, "^0x[0-9A-F]+$") ~= nil
end

-- One entry per model, regardless of the number of approved alternatives.
function Selector.new(models, enabled, allow, seed, requireContextMatch, coverage, acrossJobs, pending)
    seed = seed or 521
    assert(seed % 1 == 0 and seed > 0 and seed < 2147483647, "invalid selector seed")
    local pool, seen = {}, {}
    for _, model in ipairs(models) do
        local key, phase = model.model, model.phase
        local permissions = allow and allow[key]
        if type(permissions) ~= "table" or not enabled or enabled[phase] ~= true then continue end
        assert(validKey(key) and not seen[key] and phase % 1 == 0 and phase >= 1 and phase <= 5)
        seen[key] = true
        local looks, ids = {}, {}
        for _, look in ipairs(model.looks) do
            local id = look.outfit
            if permissions[id] ~= true then continue end
            assert(type(id) == "number" and id % 1 == 0 and id >= 0 and id <= 0xFFFFFFFF and not ids[id])
            assert(#look.pairs > 0)
            for _, pair in ipairs(look.pairs) do assert(validKey(pair), "invalid pair") end
            ids[id] = true
            table.insert(looks, look)
        end
        if looks[1] and looks[1].outfit == model.preferred then
            table.insert(pool, {model=model, looks=looks, cursor=0})
        end
    end

    local last, lastPhase = nil, nil
    return function(info, exclude, other)
        info = info or {}
        local best, index, rank, score = nil, nil, math.huge, math.huge
        for _, entry in ipairs(pool) do
            local model = entry.model
            if model.model == exclude or model.model == other then continue end
            -- Rotate all enabled Developer cohorts equally. Context constraints
            -- remain independent of the coverage penalty.
            local trial = acrossJobs
            if trial then
                local screen=entry.looks[1].screen
                if screen~="everyday" and not ((model.phase==3 or model.phase==5) and screen=="sport") then continue end
                if model.phase==5 and (not pending or not pending(model,info)) then continue end
            end
            if not trial and entry.cursor == 0 and not fits(model, entry.looks[1], info) then continue end
            local nextIndex = nil
            for offset = 1, #entry.looks do
                local i = (entry.cursor + offset - 1) % #entry.looks + 1
                if (trial and entry.looks[i].outfit==model.preferred) or
                    (not trial and fits(model, entry.looks[i], info)) then nextIndex = i break end
            end
            if not nextIndex then continue end
            local tier, weight, fitsContext = priority(model.style, info, model.strictCue)
            -- A named profile accepts direct and related styles. A service
            -- bonus cannot make an unrelated style eligible for that profile.
            -- General Phase 1 civilians without a style are neutral alternatives.
            -- Keep the best context tier first on a fresh pool, then rotate eligible riders.
            if coverage and model.style=="unknown" and not fitsContext then
                tier,weight,fitsContext=2,1,true
            end
            if requireContextMatch and not fitsContext then continue end
            if trial then
                if info.context and info.context.passengerRole==model.role then tier=1 end
                if lastPhase==model.phase then tier+=3 end
            end
            if coverage then tier += (if trial then 8 else 4)*(coverage[model.model] or 0) end
            if model.model == last then tier += 0.5 end
            seed = (seed * 48271) % 2147483647
            local draw = -math.log(seed / 2147483647) / weight
            if tier < rank or (tier == rank and draw < score) then
                best, index, rank, score = entry, nextIndex, tier, draw
            end
        end
        if not best then return nil end
        best.cursor = index
        last = best.model.model
        lastPhase = best.model.phase
        if coverage then coverage[last]=(coverage[last] or 0)+1 end
        local look = best.looks[index]
        return {model=last, phase=lastPhase, outfit=look.outfit, pairs=table.clone(look.pairs)}
    end
end

return Selector
