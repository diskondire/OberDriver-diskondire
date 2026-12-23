-- Keep the real planning, quote, entry point, boarding and settlement path.
-- Move the fake driver along the accepted pair rather than the fixed legacy route.
local point=dense
loaded.vise_helpers.entity_coords=function(ped)
    local d=if ped=="cab" or ped=="player" then point else pickup
    return true,d.x,d.y,d.z
end
loaded["rydeme/passengers/donor"].get=function() return "donor" end
require("rydeme/core/config").groups.enabled=false
require("rydeme/locations/survey").finished=true
math.randomseed(953)
