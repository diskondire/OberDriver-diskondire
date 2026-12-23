-- Fix only the selection roll. Keep the normal account and settlement code.
local new=C.new
C.new=function(...)
    local p=new(...)
    check(not require("rydeme/career/profiles").dev() and not p.forced,"normal account")
    p.forced,p.direction=2,"Outbound"
    return p
end
point=dense
