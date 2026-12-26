-- Real candidate selection against a bounded synthetic crowd.
-- S4: an unranked fallback expands from 40 to 250 m. Match by handle,
-- not enumeration order. All decisions still go through the real filters.
do
    local H=loaded.vise_helpers
    local coords,host,valid=H.entity_coords,vise.native.call,vise.native.handle_valid
    local styles={}
    for id,style in require("rydeme/passengers/passers") do styles[style]=id end
    local function search(case)
        local P=loaders["rydeme/passengers/peds"]()
        local calls,reads,sets,scans,size,radius=0,0,0,0,0,0
        local function handle(i) return string.format("%016d",i) end
        H.entity_coords=function(p)
            reads+=1
            if case=="retry" and p==handle(1) and scans==1 then return false end
            return true,tonumber(p),0,0
        end
        vise.native.handle_valid=yes
        vise.native.call=function(name,sig,a,b,c,d,...)
            calls+=1
            if name=="ITEMSETS::CREATE_ITEMSET" then sets+=1 return 1 end
            if name=="ENTITY::_GET_ENTITIES_NEAR_POINT" then
                scans+=1
                radius=d
                size=if radius==40 then 32 else 64
                return size
            end
            if name=="ITEMSETS::GET_ITEMSET_SIZE" then return size end
            if name=="ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET" then return a+1 end
            if name=="MISC::_GET_PED_FROM_INDEXED_ITEM" then return handle(if size==64 then 65-a else a) end
            if name=="ITEMSETS::DESTROY_ITEMSET" then sets-=1 return end
            if name=="ENTITY::GET_ENTITY_MODEL" then
                if case=="ranked" then return if tonumber(a)==64 then styles.formal else styles.unknown end
                if case=="retry" and a==handle(1) then return styles.formal end
                if case=="empty" or tonumber(a)<=32 then return styles.excluded end
                return styles.casual
            end
            if name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" and a==handle(33) then return true end
            return name=="ENTITY::IS_ENTITY_A_PED" or name=="PED::IS_PED_HUMAN" or name=="ENTITY::IS_ENTITY_VISIBLE"
        end
        local info=if case=="ranked" then {purpose="Business",rideId="Economy"} else nil
        local ped,rank=P.passer_by(0,0,0,250,true,nil,info)
        check(sets==0 and radius==250 and scans==(if info then 1 else 2),"search bounds "..case)
        if case=="empty" then check(not ped,"no eligible donor")
        elseif info then check(ped==handle(64) and rank==1,"last direct match")
        elseif case=="retry" then check(ped==handle(1),"failed coordinate retried in outer scan")
        else check(ped==handle(34) and rank==3,"nearest safe fallback after mission ped") end
        check(reads==(if case=="retry" then 65 else 64),"only successful positions reused")
        check(calls==({expand=246,empty=264,retry=239,ranked=252})[case],"unchanged native filters")
        print("3F control donor native/coords",case,calls,reads)
    end
    for _,case in {"expand","empty","retry","ranked"} do search(case) end
    H.entity_coords,vise.native.call,vise.native.handle_valid=coords,host,valid
end
local ids={}
for id,style in require("rydeme/passengers/passers") do if style~="excluded" then table.insert(ids,id) end end
local peds=loaders["rydeme/passengers/peds"]()
local crowd={"1","2","3"}
local scans,held,released=0,0,0
peds.scan=function() scans+=1 return {handles=crowd} end
loaded.vise_helpers.entity_coords=function(id) return true,tonumber(id) or 0,0,0 end
vise.native.call=function(name,sig,id,...)
    if name=="ENTITY::GET_ENTITY_MODEL" then return ids[tonumber(id) or 1] end
    if name=="ENTITY::SET_ENTITY_AS_MISSION_ENTITY" then held+=1 return end
    if name=="ENTITY::SET_PED_AS_NO_LONGER_NEEDED" then released+=1 return end
    return name=="ENTITY::IS_ENTITY_A_PED" or name=="PED::IS_PED_HUMAN" or name=="ENTITY::IS_ENTITY_VISIBLE"
end
peds.served("former",ids[1])
check(peds.passer_by(0,0,0,120)=="2","avoid consecutive model")
check(peds.passer_by(0,0,0,120,nil,ids[1],nil,ids[2])=="3","avoid both party models")
crowd={"1"}
check(peds.passer_by(0,0,0,120)=="1","sparse crowd fallback")
peds.served("1",ids[1])
check(not peds.passer_by(0,0,0,120),"former fare excluded")
loaded["rydeme/passengers/peds"]=peds
local donor=loaders["rydeme/passengers/donor"]()
crowd={}
donor.tick(cab,.1,true)
check(not donor.get() and held==0,"no donors")
crowd={"2","3"}
donor.tick(cab,3,true)
donor.tick(cab,3,true)
local before=scans
for _=1,600 do donor.tick(cab,1/60,true) end
check(scans==before and held==2 and donor.get(ids[2])=="3","two models, no more scans")
donor.tick(cab,.1,false)
check(released==1 and donor.get()=="2","trim outside pickup")
donor.release()
donor.release()
check(released==2 and not donor.get(),"release exactly once")

local used,asks,drops,searches=0,0,0,0
local occupied=false
vise.native.handle_valid=yes
vise.native.call=function(name)
    if name=="TASK::FIND_SCENARIO_OF_TYPE_HASH" then searches+=1 return "seat" end
    if name=="TASK::DOES_SCENARIO_POINT_EXIST" then return true end
    if name=="TASK::_IS_SCENARIO_OCCUPIED" then return occupied end
    if name=="TASK::_SCENARIO_POINT_GET_COORDS" then return 5,0,0 end
    if name=="INTERIOR::GET_INTERIOR_AT_COORDS" then return 7 end
    if name=="TASK::TASK_USE_SCENARIO_POINT" then used+=1 end
end
loaded["rydeme/locations/nav"]={
    ask=function() asks+=1 return 0 end,
    read=function() return "nopath" end,
    drop=function(id) if id~=nil then drops+=1 end end,
}
loaded["rydeme/passengers/walk"]=stub({tick=function() return "stuck" end})
local Inside=loaders["rydeme/passengers/inside"]()
local function new() return Inside.begin({x=0,y=0,z=0},1,0,7,{}) end
local function step(p,n)
    local count=searches
    Inside.tick(p,n,{x=2,y=0,z=0},.1,false,0)
    check(searches-count<=4,"scenario search budget")
end
local a,b,c=new(),new(),new()
step("A",a) step("B",b)
check(used==1 and a.reserved and not b.reserved,"exclusive in transit")
Inside.drop(a)
step("B",b)
check(used==2 and b.reserved,"released for next rider")
Inside.drop(b)
occupied=true
for i=1,30 do step("C",c) end
check(c.step=="stays" and used==2 and asks==4,"occupied and all interior paths failed")
local d=new()
for i=1,12 do step("D",d) if d.ask then break end end
Inside.drop(d) Inside.drop(d)
check(drops==1,"pending path 0 released once")
-- M6: ordinary arrival scans, host errors and late creations.
do
    local P=loaders["rydeme/passengers/peds"]()
    loaded["rydeme/passengers/peds"]=P
    local D=loaders["rydeme/passengers/donor"]()
    loaded["rydeme/passengers/donor"]=D
    local Pilot=require("rydeme/passengers/pilot")
    local Cleanup=require("rydeme/passengers/cleanup")
    loaded["rydeme/passengers/behaviour"]=stub({start=function() return "waiting" end})
    local Manager=loaders["rydeme/passengers/manager"]()
    local hash="0x1000000000000010"
    local first,other,source=string.rep("a",16),string.rep("b",16),string.rep("s",16)
    local spot={x=20,y=0,z=0}
    local people,mode,created,applied,deleted,touched,sets,selected
    local function request()
        return {ticket={id=17},info={kind="Group"},ordinal=2,spot=spot,pickup=spot,
            phase="pickup",cab="cab",tries=0,timer=0}
    end
    P.passer_by=function() return selected,1 end
    loaded.vise_helpers.entity_coords=function() return true,if mode=="far" then 25 else 20,0,0 end
    vise.native.handle_valid=function(h) return type(h)=="string" and #h==16 end
    vise.native.call=function(name,sig,a)
        if name=="ITEMSETS::CREATE_ITEMSET" then sets+=1 return 0 end
        if name=="ITEMSETS::DESTROY_ITEMSET" then sets-=1 return end
        if name=="ENTITY::_GET_ENTITIES_NEAR_POINT" then return #people end
        if name=="ITEMSETS::GET_ITEMSET_SIZE" then return if mode=="partial" then #people+1 else #people end
        if name=="ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET" then return a+1 end
        if name=="MISC::_GET_PED_FROM_INDEXED_ITEM" then return people[a] end
        if name=="ENTITY::GET_ENTITY_MODEL" then
            if mode=="model" and a==other then error("unreadable") end
            return hash
        end
        if name=="VISE::_CREATE_PED" then created+=1 return 1 end
        if name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" then return true end
        if name=="ENTITY::IS_ENTITY_VISIBLE" then return mode=="visible" end
        if name=="PED::IS_PED_A_PLAYER" then return mode=="player" end
        if name=="PED::IS_PED_IN_ANY_VEHICLE" then
            if mode=="unreadable" then error("vehicle unknown") end
            return mode=="aboard" or (mode=="moved" and applied>0)
        end
        if name=="MISC::_REQUEST_OUTFIT_COLLECTION" then return 1 end
        if name=="MISC::_COPY_APPEARANCE_OF_PED_TO_OUTFIT_COLLECTION" then return true end
        if name:find("_FORCE_APPLY",1,true) then applied+=1 return mode=="success" end
        if name=="ENTITY::DELETE_ENTITY" then deleted+=1 end
        if name=="ENTITY::SET_ENTITY_VISIBLE" or name=="ENTITY::SET_ENTITY_AS_MISSION_ENTITY" then touched+=1 end
        if name=="PED::GET_PED_RELATIONSHIP_GROUP_HASH" then return 1 end
        return false
    end
    for _,case in {"before","partial","crowd","duplicate","model","invalid","visible","player","unreadable",
            "aboard","far","owned","held","source","sibling","cancel","late","moved","failed dress","success"} do
        Pilot.reset(nil)
        local j=request()
        people,mode,created,applied,deleted,touched,sets,selected={},nil,0,0,0,0,0,source
        if case=="before" then
            mode="partial"
            check(not Manager.make_fare(j) and created==0 and sets==0,"incomplete baseline prevents creation")
            continue
        end
        if case=="held" then selected=first D.tick(cab,4) selected=source touched=0 end
        if case=="success" then people={other} end
        check(Manager.make_fare(j) and created==1,"queued "..case)
        people,mode={first},case
        if case=="crowd" or case=="model" or case=="success" then people={other,first} end
        if case=="duplicate" then people={first,first} end
        if case=="invalid" then people={first,"?"} end
        if case=="source" then people={source} end
        if case=="sibling" then j.sibling=first end
        if case=="owned" then check(Cleanup.attach({ped=first}),"existing owner") end
        if case=="cancel" then Pilot.cancel(j) end
        if case=="late" then j.timer=5.1 end
        Manager.find_spawn(j)
        check(sets==0,"item sets released "..case)
        if case=="success" then
            check(j.fare==first and applied==1 and deleted==0,"unique arrival with existing bystander")
        elseif case=="failed dress" then
            check(not j.fare and applied==2 and deleted==1 and touched==0,"only verified arrival can be deleted")
        else
            check(not j.fare and deleted==0 and touched==0 and applied==(if case=="moved" then 1 else 0),
                "protected ambiguous arrival "..case)
            check(Pilot.blocked(hash) and not Manager.make_fare(request()) and created==1,"no late adoption "..case)
        end
        if case=="owned" then Cleanup.detach(Cleanup.owner(first)) end
        D.forget_world()
    end
end
print("Appearance and interior checks",checks)
