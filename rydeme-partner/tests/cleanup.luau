local C=require("rydeme/passengers/cleanup")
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

local owner={ped="A",ticket={id=42},look={model="human"}}
local stale=table.clone(owner)
check(C.attach(owner) and C.hasOwners() and C.owner("A")==owner,"acquisition registered")
check(not C.attach(stale) and not C.detach(stale),"duplicate owner and stale release refused")
C.forget("A")
C.paid("A",41,1)
check(not C.tracked("A") and C.owner("A")==owner,"unrelated payment cannot advance ownership")
check(not C.distant("A",far) and not C.handoff("A",true),"unpaid rider protected")
C.paid("A",42,1)
check(C.tracked("A") and C.owner("A")==owner,"payment preserves owner")
check(not step(750) and not C.handoff("A",false) and C.owner("A")==owner,"exit still pending")
check(C.detach(owner) and not C.hasOwners() and C.tracked("A"),"handoff keeps paid record")
check(C.handoff("A",true) and not C.distant("A",far),"released rider observation only")
check(not C.attach(stale),"no reuse during paid cleanup observation")
exists=false
step(751)
check(not C.tracked("A"),"confirmed cleanup retires record")
exists=true
check(C.attach(owner),"new generation")
C.reset()
check(C.detach(owner) and not C.detach(owner) and not C.hasOwners(),"reset preserves outstanding release")
