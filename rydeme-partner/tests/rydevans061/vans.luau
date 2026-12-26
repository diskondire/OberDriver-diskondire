-- In-memory Developer simulation. No host bindings.
local roles=M.catalog(index)
local function session()
    local state,step,snapshot,destination="Developer",nil,nil,nil
    local function change(nextState)
        state=nextState
        return state
    end
    return function(action,arg)
        if action=="status" then return state end
        if state=="Developer" then
            if action=="open" and arg=="RydeVans" then return change("Vehicle") end
        elseif state=="Cleanup" then
            if action=="released" and arg==true then
                if step then
                    snapshot.empty=true
                    snapshot.occupants=0
                    snapshot.seats={}
                    snapshot.released=true
                    local result=step("clear",snapshot)
                    step,snapshot,destination=nil,nil,nil
                    change("Developer")
                    return state,result
                end
            end
        elseif action=="back" or action=="cancel" then
            if step then step("cancel") return change("Cleanup") end
            return change("Developer")
        elseif state=="Vehicle" then
            if action=="select" and arg=="mock:Vapid Shuttle" then return change("Route") end
        elseif state=="Route" and action=="book" and type(arg)=="table" then
            local a,b,n=arg.from,arg.to,arg.count
            if (n~=4 and n~=5) or not M.candidate(roles,a,b) then return state,"blocked" end
            local ids,order={},{}
            for i=1,n do ids[i]="mock"..i order[i]=n-i end
            local req={from=a,to=b,count=n,service="RydeVan",metres=arg.metres,pickup=300,
                demand=1,variant="mock Shuttle",cab="van",driver="tester",riders=ids}
            local fake={from=a,to=b,service="RydeVan",variant=req.variant,order=order,
                surveyed=true,complete=true}
            local ticket=M.offer(roles,req,fake)
            if not ticket then return state,"blocked" end
            destination=b
            step=M.trip(ticket)
            snapshot={cab=req.cab,driver=req.driver,variant=req.variant,eligible=true,
                empty=true,seats={},occupants=0,stationary=true,stop=a}
            assert(step("accept",snapshot)=="pickup")
            return change("Board")
        elseif state=="Board" and action=="depart" or state=="Travel" and action=="sample" then
            snapshot.empty=false
            snapshot.seats=arg
            snapshot.occupants=0
            for _ in arg do snapshot.occupants+=1 end
            if step(action,snapshot)=="travel" then return change("Travel") end
            return change("Cleanup")
        elseif state=="Travel" and action=="arrive" then
            snapshot.stop=arg
            snapshot.travelVerified=arg==destination
            step("arrive",snapshot) -- discard the synthetic quote, never expose a payout
            return change("Cleanup")
        end
        return state,"blocked"
    end
end
return session
