local version="v"..require("rydeme/core/config").version
phone=true event(0xE15DE0A1)
check(lines[version],"version splash")
table.clear(lines)
frame(2.6)
check(lines["Select Driver"] and lines[version],"version menu")
move(38) selectRow()
check(lines["General"],"settings")
move(38)
table.clear(lines)
selectRow()
check(lines["System Information"] and lines["RydeME Partner "..version] and lines["Reload configuration"],"diagnostics")
selectRow() frame()
check(lines["Config: No companion"] and lines["Updates: Offline / latest unknown"],"offline status")
back()
check(lines["System Information"] and not lines["Reload configuration"],"back to settings")
for _=1,4 do move(40) end
selectRow()
check(lines["Configuration"],"open configuration")
move(38) move(38)
local settings=require("rydeme/storage/preferences")
check(lines["Passenger conversation"] and not settings.values.smallTalk,"conversation setting available")
selectRow()
check(settings.values.smallTalk and loaders["rydeme/storage/preferences"]().values.smallTalk,"conversation preference persisted")
selectRow()
check(not settings.values.smallTalk,"disable conversation")

-- Separate callback work from wall gaps. A sample window must not span pauses.
do
    local profiles=require("rydeme/career/profiles")
    local original=vise.time.clock
    local wall,reads=1,0
    vise.time.clock=function() reads+=1 return wall end
    local function summaries()
        local result={}
        for _,line in logs do
            local stage=line:match(" stage (%w+_?%w*) n=")
            if stage then result[stage]=line end
        end
        return result
    end
    profiles.select(3)
    frame()
    local basic=reads
    profiles.cycle(11)
    reads=0
    for i=1,599 do
        wall+=if i==5 then 1 else 0.01
        if i==20 then paused=true frame() paused=false end
        frame()
    end
    check(not next(summaries()),"no per-tick stage reports")
    reads=0
    frame()
    local detailed=reads
    local window=summaries()
    check(window.idle:find("n=600",1,true) and window.idle:find("max=0.0000",1,true)
        and window.between_ticks:find("n=598",1,true) and window.between_ticks:find("max=1000.0000",1,true)
        and window.between_ticks:find("p99<=10.",1,true),"bounded callback and interval distributions")
    check(window.app and window.fare and window.cleanup and not U.perf,"tick-scoped instrumentation")
    frame()
    profiles.cycle(11)
    frame()
    check(summaries().idle:find("n=1 ",1,true),"partial window flushed on switch")
    table.clear(logs)
    frame()
    profiles.cycle(11) profiles.cycle(11)
    profiles.select(1)
    frame()
    check(not next(summaries()) and not U.perf,"Off and story profiles excluded")
    vise.time.clock=original
    print("3A probe idle clock reads Basic / Detailed",basic,detailed)
end
