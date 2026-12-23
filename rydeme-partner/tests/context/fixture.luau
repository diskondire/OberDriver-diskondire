-- The old boarding suites supply their own synthetic stops, routes and delays.
-- Exercise the staged ride lifecycle around that same boundary.
loaded.rdyeme_survey={finished=true,stop=noop}
loaded.rdyeme_context={
    limits=function(_,limit) return limit,nil end,
    new=function(from,_,_,kind)
        return {pick=loaded.rdyeme_pick.pickup_choice(from),kind=kind,purpose="Business"}
    end,
    tick=function(p)
        if p.kind=="Shared" then
            if not p.via then p.via=loaded.rdyeme_pick.pickup_choice(p.pick.result) end
            loaded.rdyeme_pick.choose_tick(p.via)
            if not p.via.done then return end
            if not p.via.result then p.done=true return end
        end
        p.dest=loaded.rdyeme_pick.destination_choice(if p.via then p.via.result else p.pick.result)
        p.done=true
    end,
    donorOK=yes, describe=function() return "fixture" end,
}
