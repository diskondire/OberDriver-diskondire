-- Exercise the entry point, including the window between Go online and closing Home.
local C=require("rydeme/career/career")
local P=require("rydeme/career/profiles")
local H=loaded.vise_helpers
local key="rdyeme_safety_v1"
local heat,reads,valid,mission=3,0,true,false
H.get_wanted_level=function() reads+=1 return valid,heat end
vise.gameui.mission_flag=function() return mission end
local function clean()
    check(not Ride.busy() and not Offer.pending() and not C.status(),"no dispatch or suspension")
    check(#C.history()==0 and not kv[key],"no offline safety write")
end
for _,level in {1,4,0,3} do
    mission=level==4
    heat=level
    for i=1,12 do frame(.25) end
    clean()
end
check(reads==0,"no idle wanted reads")
open() selectRow() close()
clean()
check(reads==1 and table.concat(logs," "):find("Unable to start / Lose your wanted level",1,true),"one sign-in probe")
heat,valid=0,false
open() selectRow() close()
clean()
valid=true
open() selectRow() close()
check(Ride.on_shift(),"clear driver starts")
open() selectRow() close()
heat=2 frame(.6)
clean()
heat=0
open() selectRow() close()
mission,heat=true,3
frame(.6)
clean()
mission,heat=false,0
open() selectRow() close()
local original=vise.native.call
vise.native.call=function(name,sig,...)
    if name=="ENTITY::GET_ENTITY_MODEL" and (...)=="player" then return "other" end
    return original(name,sig,...)
end
heat=2 frame(.6)
clean()
vise.native.call=original
heat=0 frame(.6)
open() selectRow() close()
heat=2 gen+=1 frame(.6)
clean()
heat=0
open() selectRow()
heat=1 frame(.6) close()
check(not Ride.busy() and C.safety()=="wanted" and kv[key].wanted,"ready before phone close is on duty")
local pending=loaders["rydeme/career/career"]()
check(pending.safety()=="wanted","reload retains unresolved incident")
valid=false heat=0 frame(.6)
check(C.safety()=="wanted" and #C.history()==0,"invalid sample cannot clear")
P.select(2) C.switch(1)
check(C.safety()=="wanted","normal drivers share the outstanding incident")
P.select(3) C.switch(2)
check(C.safety()=="clear" and not C.canSignIn(H.player_ped()),"simulation isolated and unknown stars block sign-in")
valid=true heat=2
check(not C.canSignIn(H.player_ped()) and not C.poll(true,true) and kv[key].wanted,"Developer cannot start wanted or erase shared incident")
P.select(1) C.switch(3)
check(C.safety()=="wanted","switch back retains wanted")
heat=0 frame(.6)
check(C.safety()=="cooldown" and #C.history()==1,"one cooldown while signed out")
heat=4
local before=reads
gen+=1 frame(1)
for i=1,9 do frame(1) end
local restored=loaders["rydeme/career/career"]()
local state,left=restored.safety()
check(state=="cooldown" and left>0 and left<60 and #restored.history()==1,"reload keeps elapsed cooldown")
for i=1,55 do frame(1) end
check(not C.status() and #C.history()==1 and reads==before,"unrelated stars cannot renew or extend")
open() selectRow() close()
check(not Ride.busy() and not C.status() and #C.history()==1,"wanted still blocks after expiry")
heat=0
open() selectRow() close()
check(Ride.on_shift(),"explicit clear restart")
heat=2 frame(.6)
check(not Ride.busy() and C.safety()=="wanted","stop empty shift")
heat=0 frame(.6)
check(#C.history()==2 and credits==0,"second on-duty transition charged once")
print("Wanted lifecycle checks",checks)
