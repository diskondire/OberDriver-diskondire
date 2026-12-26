-- Passenger catalogue and offline tests. No entity, dispatch RNG or game state dependencies.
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
    if purpose == "Nightlife" then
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

local everyday = {Standard=true, Shopping=true, ["Residential commute"]=true, ["Transport connection"]=true}
local function priority(style, info, strictCue)
    local purpose = info.purpose
    local stay = info.context and info.context.accommodation
    if stay and purpose ~= "Airport transfer" and (not strictCue or purpose ~= "Business") then
        purpose = if stay == "Resort" then "Resort" else "Hospitality"
    end
    if strictCue and everyday[purpose] then return 1, 1, true end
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
function Selector.new(models, enabled, allow, seed, requireContextMatch, coverage, acrossJobs, pending, history, purpose)
    seed = seed or 521
    assert(seed % 1 == 0 and seed > 0 and seed < 2147483647, "invalid selector seed")
    local pool, seen, frequency = {}, {}, {}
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
            local primary = looks[1].family
            if primary then frequency[primary] = (frequency[primary] or 0) + 1 end
        end
    end

    local last, lastPhase = nil, nil
    local families = if history then history.families else {}
    local ages = if history then history.ages else {}
    return function(info, exclude, other)
        info = info or {}
        local best, index, rank, score, newest = nil, nil, math.huge, math.huge, math.huge
        local firstFamily, secondFamily = families[exclude], families[other]
        for _, entry in ipairs(pool) do
            local model = entry.model
            if model.model == exclude or model.model == other then continue end
            -- Rotate enabled cohorts equally. Context constraints
            -- remain independent of the coverage penalty.
            local trial = acrossJobs
            if trial then
                local screen=entry.looks[1].screen
                if screen~="everyday" and not ((model.phase==3 or model.phase==5) and screen=="sport") then continue end
                if model.phase==5 and (not pending or not pending(model,info)) then continue end
            end
            if not trial and entry.cursor == 0 and not fits(model, entry.looks[1], info) then continue end
            local nextIndex, age, used = nil, math.huge, math.huge
            local cursor = if trial and coverage then coverage[model.model] or 0 else entry.cursor
            for offset = 1, #entry.looks do
                local i = (cursor + offset - 1) % #entry.looks + 1
                local look = entry.looks[i]
                if not trial then
                    if fits(model, look, info) then nextIndex, age = i, 0 break end
                    continue
                end
                if i == 1 then
                    if purpose and not model.jobs[purpose] then continue end
                elseif not look.verified or model.phase==5
                    or (look.screen~="everyday" and not (model.phase==3 and look.screen=="sport" and info.purpose=="Leisure"))
                    or (purpose and not look.jobs[purpose]) then continue end
                local family = look.family
                if family and (family == firstFamily or family == secondFamily) then continue end
                local recent = math.max(ages[model.model] or 0, ages[family] or 0)
                -- Prefer a new head when the same model has multiple approved looks.
                local visits = if family and history then (history.heads[family] or 0) else 0
                local repeats = visits * 2 + (if frequency[family] then 1 else 0)
                if recent < age or (recent == age and repeats < used) then
                    nextIndex, age, used = i, recent, repeats
                end
                if age == 0 and used == 0 then break end
            end
            if not nextIndex then continue end
            -- Use each available model once before repeating it just to avoid a
            -- similar head. A recently boarded model stays behind fresh models.
            if trial and coverage then
                age += 13 * cursor
                if ages[model.model] then age += 1000000 end
            end
            local chosen = entry.looks[nextIndex]
            local tier, weight, fitsContext = priority(if purpose then chosen.tag or model.style else model.style,
                info, if purpose then chosen.cue or model.strictCue else model.strictCue)
            -- A named profile accepts direct and related styles. A service
            -- bonus cannot make an unrelated style eligible for that profile.
            -- General Phase 1 civilians without a style are neutral alternatives.
            -- Keep the best context tier first on a fresh pool, then rotate eligible riders.
            if coverage and model.style=="unknown" and not fitsContext then
                tier,weight,fitsContext=2,1,true
            end
            if requireContextMatch and not fitsContext then continue end
            if history and chosen.family then
                weight /= (frequency[chosen.family] or 1) * (1 + (history.heads[chosen.family] or 0))
            end
            if trial then
                if info.context and info.context.passengerRole==model.role then tier=1 end
                if lastPhase==model.phase then tier+=3 end
            end
            if coverage then tier += (if trial then 8 else 4)*(coverage[model.model] or 0) end
            if model.model == last then tier += 0.5 end
            seed = (seed * 48271) % 2147483647
            local draw = -math.log(seed / 2147483647) / weight
            -- A small eligible pool may run out of fresh faces. Reuse the oldest first.
            if age < newest or (age == newest and (tier < rank or (tier == rank and draw < score))) then
                best, index, rank, score, newest = entry, nextIndex, tier, draw, age
            end
        end
        if not best then return nil end
        best.cursor = index
        last = best.model.model
        lastPhase = best.model.phase
        if coverage then coverage[last]=(coverage[last] or 0)+1 end
        local look = best.looks[index]
        if history then
            families[last] = look.family
            if look.family then history.heads[look.family] = (history.heads[look.family] or 0) + 1 end
        end
        return {model=last, phase=lastPhase, outfit=look.outfit, family=look.family, tag=look.tag,
            pairs=table.clone(look.pairs)}
    end
end

return Selector
