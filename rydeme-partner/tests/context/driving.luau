local Cabs=require("rydeme/vehicles/cabs")
local Group=require("rydeme/dispatch/group")
loaded.game_ui=stub()
local Marks=loaders["rydeme/locations/marks"]()
local slots={[0]=true}
local starts,stops,probes=0,0,0
local old=vise.native.call
local layout,total,missing,side,visitor=0,4,nil,1,nil
local unsafe=false
vise.native.resolve=yes
local follow,attempts=false,0
vise.native.call=function(n,s,a,b,c,...)
    if n=="PATH::_HAS_ROUTE_IN_GPS_SLOT" then return slots[a]==true end
    if n=="PATH::_STOP_ROUTE_IN_GPS_SLOT" then
        if a==0 then unsafe=true end
        slots[a]=false stops+=1 return
    end
    if n=="MAP::SET_BLIP_COORDS" then return true end
    if n=="VISE::_START_GPS_ROUTE_TO_BLIP" then
        attempts+=1
        check(a==1 and not slots[a] and select(1,...)==11,"free slot, valid blip")
        if not follow then return 0 end
        slots[a]=true return 1
    end
    if n=="VISE::_START_GPS_ROUTE" then
        if a==0 or slots[a] then unsafe=true end
        slots[a]=true starts+=1 return 1
    end
    if n=="MAP::BLIP_ADD_FOR_COORDS" then return 11 end
    if n=="VEHICLE::_GET_NUM_AVAILABLE_VEHICLE_SEATS" then probes+=1 return total end
    if n=="VEHICLE::GET_VEHICLE_LAYOUT_HASH" then return layout end
    if n=="ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,1,0 end
    if n=="ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME" then return if b==missing then -1 else 7 end
    if n=="VEHICLE::_GET_ENTRY_POINT_POSITION" then
        return x+(if c==1 or c==6 then -side else side),if c==0 then 1 else -1,0
    end
    if n=="VEHICLE::IS_VEHICLE_SEAT_FREE" then return b~=visitor end
    if n=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" then return if b==visitor then "other" else nil end
    return old(n,s,a,b,c,...)
end
local function target(x)
    Marks.target(Marks.STYLE_PLACE,{x=x,y=0,z=0},nil,Marks.NAME_DEST)
end
Marks.reset(false) target(100)
check(slots[0] and slots[1] and starts==1,"personal waypoint plus job")
slots[0]=false Marks.tick(1) slots[0]=true Marks.tick(1)
check(starts==1 and stops==0,"editing player waypoint preserves ride")
slots[1]=false Marks.tick(1)
check(starts==2 and slots[1],"restore lost job route")
target(200) check(stops==1 and starts==3,"new leg")
Marks.clear_all() check(slots[0] and not slots[1],"personal retained")
slots[1]=true target(300)
check(slots[2],"avoid foreign slot")
Marks.mission_started() target(400)
check(slots[1] and not slots[2],"mission handoff")
Marks.mission_over() slots[2]=true target(500)
check(starts==4 and not unsafe,"neither slot free")
slots[2]=false Marks.tick(1) check(slots[2] and starts==5,"deferred route")
Marks.forget() Marks.clear_all()
check(slots[0] and slots[1] and slots[2] and not unsafe,"no cleanup in loaded world")
check(attempts==3,"fallback for rejected blip requests")
slots[1]=false follow=true
target(100) target(200)
check(attempts==4 and slots[1] and starts==5,"reuse moving blip route")
Marks.clear_all()
check(not slots[1] and slots[0] and slots[2],"clear only owned blip route")
warp=true
local function inspect()
    U.clock+=2
    return Cabs.inspect(cab)
end
check(inspect().free==3,"open car with verified doors")
check(Cabs.frontReach(cab)==1 and Cabs.frontReach("other")==nil,"lateral measurement belongs to this cab")
visitor=1
check(Cabs.inspect(cab).free==2 and probes==1,"only geometry cached")
visitor=nil missing=0xE179BCEE
check(inspect().free==2,"missing left door")
missing=0xA5E7C55C
check(inspect().free==2,"missing front seat")
missing=nil side=0
check(inspect().free==0,"entry on centreline")
side=1 total=1 check(inspect().free==0,"driver only")
total=4 layout=0xA3F915B9
check(inspect().free==3 and Group.eligible(cab),"alternate rear layout")
check(table.concat(Cabs.free_seats(cab,{1,2,0}),",")=="6,5,0","physical IDs")
visitor=6
check(Group.seat(cab,"other")==6 and not Group.available(cab,6,nil) and Group.available(cab,5,6),"reserved rider")
check(Cabs.side_of_seat(cab,6)=="left" and Cabs.side_of_seat(cab,5)=="right","entry sides")
visitor=nil layout=0 class=12
check(inspect().free==0,"no warp override for van")
class=1 doors=4
check(inspect().free==1,"coupe front only")
print("GPS and vehicle checks",checks)
