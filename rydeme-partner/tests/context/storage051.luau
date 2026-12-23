local receive
local saved,written,fail=nil,0,false
local partner=vise.storage
local driver={set=function(key,value)
    assert(key=="drivers")
    if fail then return false end
    saved=value written+=1 return true
end}
vise.events={on=function(name,f) assert(name=="rdyeme.drivers.v1") receive=f end,
    emit=function(name,value)
        assert(name=="rdyeme.drivers.v1")
        vise.storage=driver
        receive(value)
        vise.storage=partner
        return 1
    end}
loaders.rdyeme_drivers()
local S=require("rdyeme_stats")
S.tick()
check(written==1 and saved.Jason==nil and not kv.drivers,"separate clean store")
S.add(1200,50,0,5,1)
check(saved.Lucia==blobs["Ober Pro Stats"] and string.find(saved.Lucia,'"rides":1'),"story mirrored")
local original=saved.Lucia
check(S.activate(2),"Jason create")
S.add(300,23,0,4,1)
check(saved.Jason==kv.rdyeme_profiles_v1.stats and saved.Lucia==original,"Jason mirrored")
local count=written
S.activate(3) S.add(100,800,0,5,1)
check(written==count,"Developer excluded")
S.activate(2) S.activate(1,"delete")
check(saved.Jason==nil and saved.Lucia==original,"remove deleted record")
fail=true
S.add(400,34,0,5,1)
check(saved.Lucia==original and string.find(blobs["Ober Pro Stats"],'"rides":2'),"failure isolated")
fail=false
status="not_read" gen+=1 S.tick()
check(saved.Lucia==original,"unreadable save preserved")
