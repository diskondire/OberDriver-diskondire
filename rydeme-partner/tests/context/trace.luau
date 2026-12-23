-- Opt-in only. Trace the final fixture's native boundary and each simulated frame.
local traceRows={}
local originalNative,originalFrame=vise.native.call,frame
vise.native.call=function(name,sig,...)
    if string.match(name,"^PED::") or string.match(name,"^TASK::") or string.match(name,"^ENTITY::")
        or string.match(name,"^VEHICLE::") or string.match(name,"^MOBILE::") or string.find(name,"OUTFIT")
        or name=="VISE::_CREATE_PED" or name=="VISE::_ADD_CASH" then
        local row={name,sig}
        for i=1,select("#",...) do
            local arg=select(i,...)
            table.insert(row,if typeof(arg)=="buffer" then "buffer" else tostring(arg))
        end
        table.insert(traceRows,table.concat(row,"|"))
    end
    return originalNative(name,sig,...)
end
frame=function(dt)
    originalFrame(dt)
    local j=Ride.trip()
    table.insert(traceRows,table.concat({dt or 0.1,j and j.phase or "-",j and j.fare or "-",
        j and j.first or "-",j and j.seat or "-",j and j.reduced and 1 or 0,credits,money},"|"))
end
