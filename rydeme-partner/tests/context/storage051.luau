local receive
local saved,written,fail=nil,0,false
local partner=vise.storage
local driver={get=function() return saved end,set=function(key,value)
    assert(key=="drivers")
    if fail then return false end
    saved=value written+=1 return true
end}
vise.events={on=function(name,f) assert(name=="rdyeme.drivers.v2") receive=f end,
    emit=function(name,value)
        assert(name=="rdyeme.drivers.v2")
        vise.storage=driver
        receive(value)
        vise.storage=partner
        return 1
    end}
local function start()
    vise.storage=driver
    receive=nil
    loaders.rdyeme_drivers()
    vise.storage=partner
end
saved={version=9}
start()
check(receive==nil and saved.version==9,"incompatible mirror preserved")
saved="broken"
start()
check(receive==nil,"malformed mirror preserved")
saved={version=1,Lucia="edited"}
start()
local S=require("rdyeme_stats")
S.tick()
check(written==1 and saved.Jason==nil and not kv.drivers,"separate clean store")
S.add(1200,50,123,5,1,90)
local original=saved.Lucia
check(saved.version==2 and original.id==1 and original.name=="Lucia" and original.completedRides==1
    and original.earningsDollars==50 and original.distanceMeters==1200 and original.lastDay.drivingSeconds==90
    and original.dropOffsByAreaHash["0000007B"]==1 and original.career.membership=="Bronze"
    and original.rating.display=="5.00 / 5","structured story mirror")
check(S.activate(2),"Jason create")
S.add(300,23,0,4,1)
check(saved.Jason.id==2 and saved.Jason.name=="Jason" and saved.Jason.earningsDollars==23
    and saved.Lucia.earningsDollars==50,"Jason isolated")
local count=written
start()
S.activate(1) S.activate(2)
check(count==written,"disk dedup across listener restart")
S.activate(3) S.add(100,800,0,5,1)
check(written==count,"Developer excluded")
S.activate(2) S.activate(1,"delete")
check(saved.Jason==nil and saved.Lucia.completedRides==1,"remove deleted record")
fail=true
S.add(400,34,0,5,1)
check(saved.Lucia.completedRides==1 and string.find(blobs["Ober Pro Stats"],'"rides":2'),"failure isolated")
fail=false
status="not_read" gen+=1 S.tick()
check(saved.Lucia.completedRides==1,"unreadable save preserved")
saved.Lucia.earningsDollars=99999
start()
status=nil gen+=1 S.tick()
check(saved.Lucia.earningsDollars==84 and S.now.money==84 and credits==0,"edits never imported or paid")
blobs["Ober Pro Stats"]=nil gen+=1 S.tick()
check(saved.Lucia.completedRides==0 and credits==0,"empty story is authoritative")
