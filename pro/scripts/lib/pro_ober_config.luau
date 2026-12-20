--!strict
-- Edit with the game closed. Names are stable preference keys.
return {
    window = 30, -- seconds of active game time after the offer is first shown
    -- Health in percent. Safety thresholds in m/s^2 and seconds.
    condition = {minimum=60,comfort=75,premium=85,executive=95,
        warn=5,minor=10,major=20,cancel=30},
    pickup = {base=60, perKm=90, radius=25, grace=30, minimumRating=4.50, cancelAfter=30, latePercent=10},
    safety = {brake=8.5, lateral=11.0, recovery=1.5, speedSeconds=8, turnSeconds=1.5, bikeMinimum=60},
    bookingCard = true,
    -- Left inset relative to viewport HEIGHT and bottom edge as fraction of height.
    cardX = 0.030, cardY = 0.742, cardScale = 1.0,
    -- Dispatch delays are additional seconds, never fare deductions.
    dispatch = { minimumReviews = 3, priority = 4.80, standard = 4.20,
        standardDelay = 3, lowDelay = 7 },
    cancelBefore = 2, cancelAboard = 1, -- one review, integer stars 1..5
    services = {
        { name = "Moto",       rate = 0.6 },
        { name = "Saver",      rate = 0.75 },
        { name = "Economy",    rate = 1.0 },
        { name = "Economy XL", rate = 1.4 },
        { name = "Comfort",    rate = 1.6 },
        { name = "Premium",    rate = 2.0 },
        { name = "Premium XL", rate = 2.5 },
        { name = "Executive",  rate = 3.0 },
    },
    xlSeats = 5, -- passenger positions, excluding driver. One rider per job.
    maxSafeSpeed = 190 / 3.6, -- m/s. Set to 0 to disable the sustained speed penalty.
    diagnostics = true,
}
