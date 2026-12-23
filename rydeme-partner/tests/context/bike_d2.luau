local Cabs=require("rydeme/vehicles/cabs")
local old=vise.native.call
local occupied,fail,quad=false,nil,false
vise.native.handle_valid=function(h) return h=="other" end
vise.native.call=function(n,s,a,b,...)
    if n==fail then error("unavailable") end
    if n=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" and b==0 then return if occupied then "other" else string.rep("\0",16) end
    if n=="VEHICLE::IS_THIS_MODEL_A_QUADBIKE" then return quad end
    return old(n,s,a,b,...)
end
model,class,doors,bike,seats,warp="0x5CC62112F58B4E42",8,0,true,1,true
local function expect(ok,why)
    local p=Tiers.check(cab)
    local order=Cabs.free_seats(cab,{2,1,0})
    check((p.rank=="Moto")==ok,why.." dispatch")
    check(#order==(if ok then 1 else 0) and (not ok or order[1]==0),why.." board")
end
expect(true,"warp pillion")
model="0xA4E829B7E368EF47" expect(true,"second simulated model")
full=true expect(false,"full") full=false
occupied=true expect(false,"occupant wins over free flag") occupied=false
for _,n in {"VEHICLE::IS_SEAT_WARP_ONLY","VEHICLE::IS_VEHICLE_SEAT_FREE","VEHICLE::GET_PED_IN_VEHICLE_SEAT","VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS"} do
    fail=n expect(false,n)
end
fail=nil seats=0 expect(false,"single") seats=2 expect(false,"unexpected capacity")
seats=1 bike=false quad=true expect(false,"quad") quad=false
for _,v in {1,12} do class=v doors=6 expect(false,"car or cargo") end
bike=true class=8 doors=0 warp=false expect(true,"ordinary bike")
print("RydeBike checks",checks)
