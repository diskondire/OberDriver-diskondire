-- R19: verify the complete receipt and the independent bank call count.
local stats=require("rydeme/storage/stats")
local pay=require("rydeme/economy/pay")
local journal=require("rydeme/notifications/journal")
stats.tick()
pay.tip=function() return 0 end
loaded.vise_helpers.get_wanted_level=function() return true,0 end
local nativeCall=vise.native.call
local calls,balance=0,100
vise.native.call=function(name,sig,a,b,...)
    if name=="VISE::_BANK_ROOM" then return 10000 end
    if name~="VISE::_ADD_CASH" then return nativeCall(name,sig,a,b,...) end
    if b~=0 then
        check(a==0x545AA73A and b>0,"only credit the bank")
        calls+=1
        balance+=b
    end
    return balance
end
local fees=0
local function ride(gross,late,damage,fuel,due,appliedLate,appliedDamage,appliedFuel)
    local before,prior=balance,calls
    local t=pay.accept(cab,{name="Economy",rate=1},2000,1,false,gross-52)
    check(t and t.gross==gross,"fixture quote")
    local s=journal.begin(t,{pickup="A",destination="B"},1000,5,1)
    s.late,s.damage,s.fuelFee=late,damage,fuel
    pay.start(t)
    pay.tick(100,15)
    local result=pay.finish(t,cab,1,s)
    check(result and result.fare==due,"net fare")
    check(not pay.finish(t,cab,1,s),"no second settlement")
    check(balance-before==due and calls-prior==(if due>0 then 1 else 0),"bank delta and call count")
    check(journal.finish(s,"Completed","OK",result)~=false,"archive")
    local reopened=loaders["rydeme/notifications/journal"]()
    local row=reopened.read(s.row.id)
    check(row.latePercent==late and row.damagePercent==damage and row.fuelPercent==fuel,"assessed rates survive reload")
    check(row.gross==gross,"original quote $"..gross.." displayed as $"..row.gross)
    check(row.late==appliedLate and row.damage==appliedDamage and row.fuel==appliedFuel,"applied breakdown")
    check(row.total==due and row.gross-row.late-row.damage-row.fuel==due,"receipt reconciles")
    fees+=gross-due
    check(reopened.insights().fees==fees and not stats.blocked(),"insights and terminal claim")
end
ride(52,100,0,10,0,52,0,0)
ride(66,100,10,0,0,66,0,0)
ride(55,75,20,10,0,41,11,3)
ride(55,10,10,10,37,6,6,6)
print("Receipt checks",checks)
