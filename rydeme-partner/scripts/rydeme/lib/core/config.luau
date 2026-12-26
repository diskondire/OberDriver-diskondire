--!strict
-- Storage, dispatch and settlement use the original IDs. Only UI uses these labels.
local labels: {[string]: string} = {
    Moto="RydeBike", Saver="RydeLite", Economy="RydeGo", Comfort="RydeGo",
    ["Economy XL"]="RydeXL", Premium="RydePlus", ["Premium XL"]="RydePlus XL",
    Executive="RydeBlack", Shared="RydePool",
}
return {
    -- Only the offline migration harness enables this before loading modules.
    unifiedFixture = false,
    -- Optional private catalogue for all profiles. Empty keeps the original 270 with Test34.
    wardrobeExpansion = "",
    wardrobeTest34 = false,
    wardrobePhaseOne = false,
    wardrobePilot = false,
    version = "0.5.5-dev.14",
    title = "RydeME Partner",
    rideName = function(id: string?): string
        if not id then return "--" end
        return labels[id] or id
    end,
    -- Trips for each membership level and seconds off Standard Priority wait.
    career = {
        levels={{"Bronze",0,0},{"Silver",10,1},{"Gold",30,2},{"Platinum",75,3},{"Diamond",150,3}},
        daily={5,100}, weekly={20,500}, cooldown=60,
        rollover=120, destroyed=180, maxHold=600, repeatWindow=1800, invertedTime=0.7,
    },
    -- Route metres between successive pickup locations and seconds for boarding at each stop.
    groups = {enabled=true, minGap=150, maxRoute=3000, boardLimit=90,
        approach=175, spawnGap=1.5, retry=12, stalled=4, recover=25, enterSpeed=1.5,
        -- Relative weights: solo, group (one pickup), shared (two or three pickups).
        weights={Moto={100,0,0}, Saver={60,15,25}, Economy={65,25,10},
            ["Economy XL"]={30,60,10}, Comfort={65,35,0}, Premium={80,20,0},
            ["Premium XL"]={35,65,0}, Executive={90,10,0}}},
    dropoffs={chance=1/3, maxLeg=2000, minLeg=400, probes=3},
    -- Proposal only. Metres, percent of net service fare. No bonus until enabled.
    longDistance={enabled=false, tiers={{5000,5},{8000,8}}, cap=15},
    fares={base=24, perKm=14, minimum=40, multiplier=1, tipMax=0.25},
    window = 30, -- seconds of active game time after the offer is first shown
    -- Health in percent. Safety thresholds in m/s^2 and seconds.
    condition = {minimum=60,comfort=75,premium=85,executive=95,
        major=3, quiet=1.2, cancel=22,
        strikeFee={Saver=5,Moto=10,Economy=10,["Economy XL"]=10,Comfort=15,
            Premium=20,["Premium XL"]=20,Executive=25},
        limits={Saver=30,Moto=15,Economy=25,["Economy XL"]=25,Comfort=22,
            Premium=18,["Premium XL"]=18,Executive=15},
        -- Loss in percentage points, comfort ceiling, fare deduction %, star cap
        bands={{1,90,0,5},{5,75,5,4},{10,60,15,3},{15,40,30,2},{20,20,50,1}}},
    -- Allowance in active seconds and one-time comfort cost for a stopped cab.
    fuel={confirm=5, fee=10, overtime=30, rules={
        Saver={120,5}, Moto={90,10}, Economy={90,10}, ["Economy XL"]={90,10},
        Comfort={60,15}, Premium={45,20}, ["Premium XL"]={45,20}, Executive={30,25}}},
    journey = {base=30,perKm=65,peak=0.15,rain=0.10,heavy=0.20,
        progress=50,stopLimit=16,maxTraffic=0.25,speed=190/3.6,speedSeconds=8,
        excellent=0.10,onTime=0.05,slight=0},
    stops = {Fuel=60,Repair=90,perKm=90,maximum=240,radius=40},
    demand = {
        refresh=15, waitScale=1, cap=2, rampMinutes=10,
        -- Start hour, additive premium, name, ordered from midnight
        periods={{0,0.30,"Nightlife"},{3,0,"Quiet hours"},{6,0.35,"Morning peak"},
            {10,0,"Daytime"},{12,0.15,"Lunch"},{14,0,"Afternoon"},
            {17,0.50,"Evening peak"},{21,0.20,"Night"}},
        rain={{0.05,0.15,"Light rain"},{0.25,0.25,"Rain"},{0.55,0.40,"Heavy rain"},
            {0.80,0.60,"Downpour"},{0.95,0.70,"Intense rain"}},
        -- Minimum multiplier, min/max seconds until dispatch, demand level
        waits={{1,12,25,"Normal"},{1.10,8,15,"Increased"},{1.25,4,10,"High"},{1.5,2,6,"Very high"}},
        quiet={1,25,45,"Low"},
    },
    pickup = {base=60, perKm=90, radius=25, grace=30, minimumRating=4.50, cancelAfter=30, latePercent=10},
    -- Sustained lateral acceleration, seconds in a turn, base comfort points.
    -- A charged turn needs calm steering AND the cooldown before another hit.
    safety = {lateral=11.0, turnSeconds=1.5, turnPenalty=3,
        strictLateral=11.0, strictTurnSeconds=1.2, strictTurnPenalty=5,
        turnCooldown=10, turnResetSeconds=1, turnResetRatio=0.6,
        recovery=1.5, speedSeconds=8, bikeMinimum=60},
    bookingCard = true,
    -- Left inset relative to viewport HEIGHT and bottom edge as fraction of height.
    cardX = 0.030, cardY = 0.742, cardScale = 1.0,
    -- Dispatch delays are additional seconds, never fare deductions.
    dispatch = { minimumReviews = 3, priority = 4.80, standard = 4.20,
        standardDelay = 3, lowDelay = 7 },
    cancelBefore = 2, cancelAboard = 1, -- one review, integer stars 1..5
    services = {
        { name = "Moto",       rate = 0.75 },
        { name = "Saver",      rate = 0.85 },
        { name = "Economy",    rate = 1.0 },
        { name = "Economy XL", rate = 1.3 },
        { name = "Premium",    rate = 1.65 },
        { name = "Premium XL", rate = 2.0 },
        { name = "Executive",  rate = 2.4 },
    },
    xlSeats = 5, -- passenger positions, excluding driver.
    maxSafeSpeed = 190 / 3.6, -- m/s. Set to 0 to disable the sustained speed penalty.
}
