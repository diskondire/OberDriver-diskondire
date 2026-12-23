--!nonstrict
-- Controlled test build only. Offline in free roam, no mission entity, GPS,
-- passengers, offers, cash or save writes. Signing in preempts the survey.
local U = require("rydeme/core/util")
local H = require("vise_helpers")
local C = require("rydeme/dispatch/context")
local Pick = require("rydeme/locations/pick")
local terminals = require("rydeme/locations/index").airport_transfer
local M = {}
local elapsed,round,step,peak,cost,frames = 0,0,0,0,0,0
local plan,choice,restore,anchor,origin
local function clear()
    if plan then C.cancel(plan,"survey stop") end
    Pick.cancel(choice)
    if restore then restore() end
    plan,choice,restore=nil,nil,nil
end

function M.stop()
    clear()
    M.finished=true
    U.log("C survey stopped after "..round.." checks")
end

local function advance(dt)
    if not restore then
        restore=Pick.isolate()
        step,peak,cost,frames=0,0,0,0
        if round<16 then
            if round%2==0 then
                choice=Pick.pickup_choice(anchor,false)
            else
                plan=C.new(anchor,({8,13,19,23})[math.floor(round/2)%4+1],false,"Solo",2000,3500,2750)
            end
        elseif origin and round<16+#terminals then
            local slot=terminals[round-15]
            local row=C.resolve(slot)
            local d=Pick.contextPlace(row,true)
            choice=Pick.contextChoice(origin,{{d}},"dest",2750,500,7000)
        else
            M.stop()
        end
        return
    end
    step+=dt
    if plan then
        C.tick(plan,dt)
        if not plan.done then return end
        if plan.pick and plan.pick.result then origin=origin or plan.pick.result end
        return C.describe(plan)
    end
    Pick.choose_tick(choice,dt)
    if not choice.done and step<18 then return end
    if round>=16 then
        return "terminal road slot="..terminals[round-15].." length="..tostring(choice.length)
    elseif choice.what=="pickup" and choice.result and choice.length then
        origin=origin or choice.result
        choice=Pick.destination_choice(choice.result,2750,choice.result,2000,3500)
        return
    end
    return "control "..choice.what.." length="..tostring(choice.length)
end

function M.tick(dt,held,busy)
    if busy then
        if M.started then M.stop() end
        return
    end
    if held or dt<=0 then return end
    if not M.started then
        local ped=H.player_ped()
        local pos=ped and U.position(ped)
        if not pos or (pos.x==0 and pos.y==0) then return end
        elapsed+=dt
        if elapsed<8 then return end
        M.started,anchor=true,pos
        U.log("C survey start, route only, no donor")
    end
    local start=vise.time.clock()
    local ok,result=pcall(advance,dt)
    local ms=1000*(vise.time.clock()-start)
    peak,cost,frames=math.max(peak,ms),cost+ms,frames+1
    if not ok then U.log("C survey error "..tostring(result)) M.stop() return end
    if result then
        round+=1
        U.log(string.format("C survey %d %s frames=%d total_ms=%.3f max_ms=%.3f",round,result,frames,cost,peak))
        clear()
    end
end
return M
