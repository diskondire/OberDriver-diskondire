-- Use fresh stores per outcome. Measure writes independently of requests and receipt totals.
local nativeCall=vise.native.call
local q={name="Economy",rate=1}
local H=loaded.vise_helpers
local function attempt(kind,room)
    table.clear(kv) table.clear(blobs)
    for _,id in {"storage/stats","notifications/journal","economy/pay","career/career"} do
        loaded["rydeme/"..id]=nil
    end
    local stats=require("rydeme/storage/stats")
    local pay=require("rydeme/economy/pay")
    pay.tip=function() return 0 end
    stats.tick()
    local calls,balance,requested=0,100,0
    local t=pay.accept(cab,q,2000)
    pay.start(t)
    pay.tick(100,15)
    H.get_wanted_level=function() return true,0 end
    vise.native.call=function(name,sig,a,b,...)
        if name=="VISE::_BANK_ROOM" then return room end
        if name~="VISE::_ADD_CASH" then return nativeCall(name,sig,a,b,...) end
        if b==0 then return balance end
        calls+=1
        if a~=0x545AA73A then calls+=100 return -1 end
        requested=b
        if pay.finish(t,cab,1) or pay.accept(cab,q,2000) then calls+=100 end
        if kind=="refused" then return -1 end
        if kind=="nil" then return nil end
        if kind=="throws" then error("pre-write failure") end
        if kind=="full" then return balance end
        balance+=if kind=="partial" then 1 else b
        if kind=="applied-fault" then return -1 end
        if kind=="applied-throws" then error("lost response") end
        if kind=="unrelated" then balance+=7 return balance-7 end
        return balance
    end
    -- The callback runs after reservation. Transitions here must veto payment.
    local interrupted=kind=="unknown" or kind=="heat" or kind=="vehicle"
    local r,why=pay.finish(t,cab,1,nil,nil,nil,function()
        if kind=="unknown" then H.get_wanted_level=function() error("unavailable") end end
        if kind=="heat" then H.get_wanted_level=function() return true,1 end end
        return kind~="vehicle"
    end)
    if interrupted then
        check(not r and calls==0 and stats.now.rides==0 and not stats.blocked(),kind.." safe abort")
        check(why==(if kind=="unknown" then "Wanted status unavailable" elseif kind=="heat" then "Wanted level" else "Trip verification failed"),kind.." reason")
        return
    end
    check(not pay.finish(t,cab,1),"already consumed")
    local ok=kind=="success"
    check(calls==(if room<52 then 0 else 1),kind.." submission count "..calls)
    check((r~=nil)==ok and stats.now.rides==(if ok then 1 else 0),kind.." completion")
    check(stats.now.money==(if ok then requested else 0),kind.." earnings")
    if not ok and calls>0 then
        local restarted=loaders["rydeme/storage/stats"]()
        restarted.tick()
        check(restarted.blocked() and not pay.accept(cab,q,2000),kind.." unresolved claim survives restart")
    end
end
-- No tip and a fixed $52 quote under the release fixture.
for _,room in {0,1,51,52,53} do attempt(if room<52 then "capacity" else "success",room) end
for _,kind in {"unknown","heat","vehicle","applied-fault","applied-throws","partial","full","nil","throws","refused","unrelated"} do
    attempt(kind,500)
end
print("Single-submission checks",checks)
