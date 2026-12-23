-- The old boarding suites supply their own synthetic stops, routes and delays.
-- Exercise the staged ride lifecycle around that same boundary.
loaded["rydeme/locations/survey"]={finished=true,stop=noop}
loaded["rydeme/dispatch/context"]={
    limits=function(_,limit) return limit,nil end,
    new=function(from,_,_,kind)
        return {pick=loaded["rydeme/locations/pick"].pickup_choice(from),kind=kind,purpose="Business"}
    end,
    tick=function(p)
        if p.kind=="Shared" then
            if not p.via then p.via=loaded["rydeme/locations/pick"].pickup_choice(p.pick.result) end
            loaded["rydeme/locations/pick"].choose_tick(p.via)
            if not p.via.done then return end
            if not p.via.result then p.done=true return end
        end
        p.dest=loaded["rydeme/locations/pick"].destination_choice(if p.via then p.via.result else p.pick.result)
        p.done=true
    end,
    donorOK=yes, describe=function() return "fixture" end,
}
