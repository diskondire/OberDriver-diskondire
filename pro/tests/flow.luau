-- Exercise the real entry point, phone event reader, navigation, offer, seat,
-- ride phases, settlement and save-generation handling with a fake world.
local phoneDraw=require("ober_phone")
local lines={}
vise.gameui.picture_load=function(_,name) return name end
phoneDraw.load()
local ringDraw=phoneDraw.ring
local rings=0
phoneDraw.ring=function(...)
    rings+=1
    ringDraw(...)
end
phoneDraw.ready=yes
phoneDraw.frame=function(_,paint) paint() return true end
phoneDraw.load=noop
phoneDraw.line=function(_,_,s) lines[s]=true return #s*17 end
for _,name in {"circle","drawing","round_rect","game_image","game_ready","rect","game_release","detach"} do
    phoneDraw[name]=noop
end
local function place(px,name)
    return {x=px,y=0,z=0,name=name,area=0,traffic=0}
end
local pickup=place(100,"Cafe")
local dest=place(2100,"Hotel")
local Pick=stub({session=1,RIDE_MIN=500,RIDE_MAX=7000,
    pickup_choice=function() return {done=true,result=pickup,length=100} end,
    destination_choice=function() return {done=true,result=dest,length=2000,starts={pickup}} end})
loaded.ober_pick=Pick
loaded.game_ui=stub()
loaded.ober_fare=stub({DANGER_EVERY=0.2,on_foot=function() return 0 end,wait=function() return "waiting" end,unwait=yes})
loaded.ober_board=stub({side_of=function() return "right",true end})
loaded.ober_spot=stub({UPPER_FLOOR=4,SPAWN_GAP=0,settle=function(j) j.spot=pickup j.door_done=true return "done" end})
loaded.ober_peds=stub({passer_by=function() return "donor" end, of_model=function() return if spawned then {"rider"} else {} end,
    ours=yes,describe=function() return "rider" end})
loaded.ober_exit=stub({start=function() seated=false end})
for _,k in {"doors","voice","mind","donor","nav","walk"} do loaded["ober_"..k]=stub() end
loaded.ober_voice.DRIVER_GREETS={1,2}
loaded.ober_mind.who=function() return "mock" end
local Ride=require("ober_ride")
loaders.ober_driver_pro()
local function frame(dt)
    tick(dt or 0.1)
    table.clear(keys)
end
local function event(e)
    action=e pending=true frame(0.25)
end
local function selectRow() event(0xE4985CC2) end
local function open()
    phone=true event(0xE15DE0A1) frame(0.6)
end
local function close()
    phone=false event(0xDE4D21CB)
end
local function move(key)
    keys[key]=true frame(0.25)
end
open()
check(lines["Go online"] and lines["New driver"],"Home")
move(39) check(lines["Economy"] and lines["Saver"],"services")
move(40) move(40) selectRow()
check(#Tiers.check(cab).enabled==0,"disable")
selectRow() check(#Tiers.check(cab).enabled==1,"enable")
move(39) check(lines["Ride summary"] and lines["Ride performance"] and lines["Ride history"],"activity")
move(40) selectRow() check(lines["No trips yet"],"empty")
selectRow() move(37) move(37)
selectRow() close()
check(Ride.on_shift(),"online")
local function waitPrompt()
    for i=1,260 do
        frame()
        if Offer.peek() and Offer.peek().started then
            check(natives["HUD::_UI_PROMPT_REGISTER_BEGIN"],"HUD prompts registered")
            return
        end
    end
    print(table.concat(logs," | ",#logs-10)) error("No request "..Ride.doing())
end
waitPrompt()
check(lines["Economy  Est. $42"] and lines["30s"] and rings>0,"HUD quote")
check(lines["Pick-Up (100, 0)"] and lines["Destination (2100, 0)"]
    and lines["0.1 mi"] and lines["1.2 mi"],"locations and distances")
for i=1,301 do frame() end
check(not Ride.on_ride() and credits==0,"timeout skipped")
waitPrompt()
open() move(40) selectRow() close()
check(not Ride.on_ride(),"declined")
waitPrompt()
open() full=true selectRow() full=false close()
check(not Ride.on_ride(),"seat lost")
local function accept()
    x=-90
    waitPrompt()
    frame() buttons[1]=true frame() buttons[1]=false
    check(Ride.doing()=="ride: pickup","accepted "..Ride.doing())
end
local function board()
    x=100
    for _,phase in {"find","wait","board","choose_dest","ride"} do
        frame()
        if Ride.doing()~="ride: "..phase then print(table.concat(logs," | ",#logs-7)) end check(Ride.doing()=="ride: "..phase,"wanted "..phase.." got "..Ride.doing())
    end
end
accept() board()
check(spawned and seated and credits==0,"spawn and board")
for i=200,2100,100 do x=i frame() end
check(Ride.doing()=="ride: leave" and credits==1 and money==63 and not seated,"paid and exit")
frame()
check(not Ride.on_ride() and Stats.now.best==1 and Stats.now.rides==1,"complete")
open() move(39) move(39) move(40) selectRow()
check(lines["RIDE SUMMARY   /   ALL SAVES"],"table")
selectRow() check(lines["Paid per planned km"],"detail")
selectRow() move(37) move(37) move(37) move(37)
selectRow()
check(not logs[#logs]:find("notice Rapid"),"quiet settings")
close()
for i=2000,0,-100 do x=i frame() end spawned=false x=0
accept() board()
dead=true frame()
check(not Ride.busy() and credits==1 and Stats.now.reviews==2,"wreck after boarding")
dead=false x=0 spawned=false
open() selectRow() close() accept()
cab="other" frame()
check(not Ride.busy() and credits==1,"vehicle change")
cab="cab" open() selectRow() close() accept()
gen+=1 frame()
check(not Ride.busy() and credits==1,"load abort")
open() selectRow() close() accept()
unload("reload")
check(not Ride.busy() and credits==1,"unload cancelled")
loaders.ober_driver_pro() frame()
check(not Ride.busy() and credits==1,"restarted offline")
local probes=natives["VEHICLE::GET_VEHICLE_CLASS"]
local began=os.clock()
for i=1,10000 do frame(1/60) end
check(probes==natives["VEHICLE::GET_VEHICLE_CLASS"],"offline native regression")
print(string.format("Lifecycle checks %d passed | 10000 idle ticks %.2f ms",checks,(os.clock()-began)*1000))





