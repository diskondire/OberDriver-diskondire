--!nonstrict
-- Temporary road audit, separate from the app. No bookings, driver control, spawn,
-- save or GPS changes. This is a graph probe, not a passenger eligibility check.
-- Slot references into the verified RydeME R1 index only. Ober Driver by armaku
-- (c) 2026 https://github.com/armaku-mods/OberDriver and positions by gtadb.org
-- contributors. CC BY 4.0 https://creativecommons.org/licenses/by/4.0/
local C=require("rydeme/dispatch/context")
local Pick=require("rydeme/locations/pick")
local U=require("rydeme/core/util")
local terminals=require("rydeme/locations/index").airport_transfer
local queue={}
local function test(name,a,b)
    table.insert(queue,{name,a,b})
    table.insert(queue,{name,b,a})
end
for _,i in terminals do test("VCIA",8841,i) end
test("hotel",9473,10177)
test("bar",377,601)
test("business",7217,6217)
test("shopping",8841,6801)
test("commute",8065,7121)
test("connection",8065,9473)
test("leisure",8841,6945)
test("long_gate",2249,9)

local n,elapsed,choice,finished=1,0,nil,false
local function log(s) U.log("road matrix "..s) end
Pick.init(U.call,log)
local function stop()
    Pick.cancel(choice)
    choice=nil
    finished=true
    log("complete "..(n-1))
end
local delay=34
local function tick(dt)
    if finished or not vise.native.available() or dt<=0 or U.paused() then return end
    if delay>0 then
        if require("vise_helpers").player_ped() then delay-=dt end
        return
    end
    local pair=queue[n]
    if not pair then stop() return end
    if not choice then
        local a=Pick.contextPlace(C.resolve(pair[2]),false)
        local b=Pick.contextPlace(C.resolve(pair[3]),true)
        if a and b then
            choice=Pick.contextChoice(a,{{b}},"dest",2500,500,7000)
            elapsed=0
            return
        end
        log(string.format("%s %d>%d excluded",pair[1],pair[2],pair[3]))
    else
        elapsed+=dt
        Pick.choose_tick(choice,dt)
        if not choice.done and elapsed<6 then return end
        Pick.cancel(choice)
        log(string.format("%s %d>%d m=%s s=%.2f",pair[1],pair[2],pair[3],tostring(choice.length),elapsed))
        choice=nil
    end
    n+=1
end
vise.on_tick(tick)
vise.on_unload(function() if not finished then stop() end end)
