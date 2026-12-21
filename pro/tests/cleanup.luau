local C=require("rdyeme_cleanup")
local P=require("rdyeme_condition")
local far={x=310,y=0,z=0}
local guard=nil
local exists=true
loaded.vise_helpers.entity_exists=function() return exists end
vise.native.call=function(name)
    if name==guard then return true end
    if name=="ENTITY::GET_ENTITY_MODEL" then return "human" end
    return name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY"
end
local function step(t)
    U.clock=t C.tick()
    return C.distant("A",far)
end
U.clock=0
check(not C.distant("A",far),"untracked")
C.paid("A",34,1)
check(not C.distant("A",{x=0,y=0,z=0}),"near")
for i,n in {"PED::IS_PED_A_PLAYER","PED::IS_PED_IN_ANY_VEHICLE","PED::IS_PED_IN_COMBAT","PED::IS_PED_DEAD_OR_DYING","ENTITY::IS_ENTITY_ON_SCREEN","CAMERA::IS_SPHERE_VISIBLE"} do
    guard=n
    check(not step(i),n)
end
guard=nil
check(not step(7) and not step(8) and not step(9) and step(10),"far grace")
C.handoff("A",true)
check(not step(11),"no repeat")
exists=false
step(12)
check(not C.tracked("A"),"confirmed")
exists=true
C.paid("A",35,1)
C.handoff("A",false)
for i=13,131 do check(not step(i),"game owned") end
check(C.tracked("A") and not step(132) and not C.tracked("A"),"watch limit")
C.paid("A",36,1)
guard="ENTITY::GET_ENTITY_MODEL"
step(133)
check(not C.tracked("A"),"model changed")
guard=nil
C.paid("A",37,2)
C.reset()
check(not C.tracked("A"),"reset")
local s={}
table.clear(logs)
for i=1,1000 do
    U.clock=200+i/50
    s.healthSamples=math.floor(i/10)
    s.conditionMs=0.1
    if i==500 then s.impacts=1 end
    P.profile(s,0.4)
    check(#s.perf.bins<=6,"bounded samples")
end
check(#logs==2 and string.find(logs[1],"impact perf before") and string.find(logs[2],"health samples 25"),"paired timings")
