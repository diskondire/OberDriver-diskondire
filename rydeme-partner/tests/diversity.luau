-- Real candidate selection against a bounded synthetic crowd.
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
print("Appearance and interior checks",checks)
