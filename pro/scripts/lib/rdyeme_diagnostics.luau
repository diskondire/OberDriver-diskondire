--!strict
local Profiles=require("rdyeme_profiles")
local Config = require("rdyeme_config")
local M = {}
function M.write(text: string, important: boolean?)
    if not important and Profiles.value(7)=="Off" and
        (text:find(" ms",1,true) or text:find("ticks:",1,true)) then return end
    if Config.diagnostics or important then
        vise.log("[RdyeMe] " .. text)
    end
end

-- Exclusive wall time. Switching to spawn while boarding suspends the boarding clock.
-- Keep one set of counters, including zero-cost ticks in each phase average.
type Section = "hud" | "nav" | "spawn" | "boarding" | "condition"
type Counter = { frame: number, sum: number, max: number }
local names: {Section} = {"hud","nav","spawn","boarding","condition"}
local counters: {[string]: Counter} = {}
for _,name in names do counters[name]={frame=0,sum=0,max=0} end
local active, started = false, 0
local current: Section? = nil
local phase, tickPhase = "", ""
local count, sum, peak, first, last = 0, 0, 0, 0, 0

local function enabled(): boolean
    return Config.diagnostics and Config.profileTicks and Profiles.value(7)~="Off"
end

function M.beginTick(label: string)
    if active then
        -- The previous callback ended before endTick (for example a script error).
        for _,c in counters do c.frame=0 end
    end
    active = enabled()
    tickPhase = label
    current = nil
    if not active and count>0 then M.flush() end
end

function M.section(name: Section?): Section?
    if not active or name==current then return current end
    local now = vise.time.clock()
    local previous = current
    if previous then
        counters[previous].frame += (now-started)*1000
    end
    current,started = name,now
    return previous
end

function M.flush()
    if count>0 and enabled() then
        local fields = {string.format("[%.1f] perf %s %.1f-%.1f n=%d ms avg/max tick=%.3f/%.3f",
            last,phase,first,last,count,sum/count,peak)}
        for _,name in names do
            local c=counters[name]
            table.insert(fields,string.format("%s=%.3f/%.3f",name,c.sum/count,c.max))
        end
        M.write(table.concat(fields," "))
    end
    count,sum,peak = 0,0,0
    for _,c in counters do c.sum,c.max = 0,0 end
end

function M.endTick(ms: number, now: number)
    if not active then return end
    M.section(nil)
    active = false
    if count>0 and phase~=tickPhase then M.flush() end
    if count==0 then first,phase = now,tickPhase end
    count += 1
    sum += ms
    peak,last = math.max(ms,peak),now
    for _,c in counters do
        c.sum += c.frame
        c.max = math.max(c.max,c.frame)
        c.frame = 0
    end
    if now-first>=15 then M.flush() end
end
return M
