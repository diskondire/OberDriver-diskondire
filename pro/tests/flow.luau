-- Exercise the real entry point, phone event reader, navigation, offer, seat,
-- ride phases, settlement and save-generation handling with a fake world.
local phoneDraw=require("rdyeme_phone")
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
loaded.rdyeme_pick=Pick
loaded.game_ui=stub()
loaded.rdyeme_fare=stub({DANGER_EVERY=0.2,on_foot=function() return 0 end,wait=function() return "waiting" end,unwait=yes})
loaded.rdyeme_board=stub({side_of=function() return "right",true end})
loaded.rdyeme_spot=stub({UPPER_FLOOR=4,SPAWN_GAP=0,settle=function(j) j.spot=pickup j.door_done=true return "done" end})
loaded.rdyeme_peds=stub({passer_by=function() return "donor" end, of_model=function() return if spawned then {"rider"} else {} end,
    ours=yes,describe=function() return "rider" end})
loaded.rdyeme_exit=stub({start=function() seated=false end})
for _,k in {"doors","voice","mind","donor","nav","walk"} do loaded["rdyeme_"..k]=stub() end
loaded.rdyeme_voice.DRIVER_GREETS={1,2}
loaded.rdyeme_mind.who=function() return "mock" end
local Ride=require("rdyeme_ride")
loaders.rdyeme_partner()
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
local services=require("rdyeme_services")
local demand=require("rdyeme_demand")
local function back()
    table.clear(lines)
    event(0x728E4B44)
end
open()
move(40) selectRow()
check(lines["NEARBY SERVICES"] and lines["Requests   /   Smart"],"service menu")
move(40) move(40) selectRow()
check(services.mode==2,"pause mode")
selectRow() selectRow()
check(services.mode==1,"cycle all modes")
move(38) selectRow()
check(services.active and services.active.point.kind=="Repair","repair gps")
move(40) selectRow() move(38) selectRow()
check(not services.active,"cancel gps")
move(39) move(38) selectRow()
check(lines["NEARBY SERVICES"],"Drive links to fuel and repair")
back() back()
check(lines["Nearby Services"],"vehicle back home")
move(37) move(37) selectRow()
check(lines["PARTNER PROGRAMME"],"career preview")
back() check(lines["DRIVER RATING"] and lines["NEXT MILESTONE"] and lines["Late Pickup Protection"] and not lines["Nearby Services"],"back from career preview")
back() check(lines["Go online"],"back home")
back() check(not lines["Go online"],"back exits at home")
close() open()
check(lines["Go online"] and lines["New driver"],"Home")
move(39) check(lines["Economy"] and lines["Saver"],"services")
move(40) move(40) selectRow()
check(#Tiers.check(cab).enabled==0,"disable")
selectRow() check(#Tiers.check(cab).enabled==1,"enable")
check(#require("rdyeme_journal").queue==0,"quiet service changes")
move(39) check(lines["Ride summary"] and lines["Ride performance"] and lines["Ride history"],"activity")
move(40) selectRow() check(lines["No trips yet"],"empty")
selectRow() move(37) move(37)
selectRow() close()
check(Ride.on_shift(),"online")
local function waitPrompt()
    for i=1,400 do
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
selectRow() check(lines["Impacts / damage"],"detail")
back() check(lines["RIDE SUMMARY   /   ALL SAVES"],"return to list")
back() check(lines["Driving insights"],"return to activity")
move(40) move(40) selectRow()
check(lines["DRIVING INSIGHTS   /   ALL SAVES"] and lines["Last 1 job   /   1 completed"],"insights")
back() back()
move(37)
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
loaders.rdyeme_partner() frame()
check(not Ride.busy() and credits==1,"restarted offline")
spawned=false hour=18 rain=0.3 demand.reset()
local stop={x=-180,y=0,z=0,kind="Fuel",name="Mock fuel"}
local routed=nil
loaded.rdyeme_marks.target=function(_,p) routed=p end
loaded.rdyeme_marks.clear=function() routed=nil end
services.start(cab,stop)
services.mode=2
open() selectRow() close()
for i=1,300 do frame() end
check(not Offer.pending() and routed==stop,"pause keeps GPS")
services.mode=1
x=-90
waitPrompt()
local info=Offer.peek().info
check(info.surge==1.75 and info.bonus==32 and info.extra==77,"peak detour quote")
check(lines["Surge 1.75x +$32 / Stop +77s"],"quoted on HUD")
hour=11 rain=0 demand.reset()
frame() buttons[1]=true frame() buttons[1]=false
check(Ride.trip().ticket.surge==1.75 and Ride.trip().record.row.extra==77 and routed==stop,"keep detour")
open() move(40) selectRow() back()
check(lines["Skip stop and go to pickup"] and Ride.on_ride(),"back aborts cancellation")
close()
x=-180
for i=1,8 do frame() end
check(not services.active and routed==pickup,"GPS resumes")
x=-90 frame()
board()
health=.88
for i=200,2100,100 do x=i frame() end
local gain=Ride.trip().record.row
check(gain.gross==74 and gain.bonus==32 and gain.damage==11 and gain.stars<=3 and credits==2,"discount locked surged fare")
frame()
health=1
open() selectRow() close()
check(not Ride.busy(),"offline after surge")
-- Exercise the full opt-in path. Repair must hold the route until health improves.
local pref=require("rdyeme_preferences")
open() move(37) move(38)
check(lines["Corporate humour"] and pref.values.humour,"tone setting defaults on")
local pendingBefore=#require("rdyeme_journal").queue
selectRow()
check(not pref.values.humour and #require("rdyeme_journal").queue<=pendingBefore,"quiet tone preference")
move(38) selectRow()
check(lines["Journey performance"] and pref.values.journey,"enable challenge")
back() close()
x=0 spawned=false health=.90
local shop={x=-180,y=0,z=0,kind="Repair",name="Mock shop"}
services.mode=1
services.start(cab,shop)
open() selectRow() close()
accept()
x=-180
for i=1,13 do frame() end
check(services.active and services.active.waiting and routed==shop and not spawned,"repair still required")
health=1
for i=1,6 do frame() end
check(not services.active and routed==pickup,"repair switches to pickup")
x=-90 frame()
board()
check(Ride.trip().record.journey and Ride.trip().record.journey.base==160,"journey starts at drop route")
pref.toggle(9)
local before=money
for i=200,2100,100 do x=i frame() end
local receipt=Ride.trip().record.row
check(receipt.reward==6 and receipt.total==69 and money==before+69 and credits==3,"challenge paid once after changing setting")
frame()
open() move(39) move(39) selectRow()
check(lines["Journey bonus"] and lines["+$6"],"receipt reflects bonus")
back() back() selectRow() close()
check(not Ride.busy(),"offline after challenge")
-- Run the skip action through the phone and check that two real impacts
-- consume the payment token before the drop-off callback.
x=0 spawned=false health=.92
services.start(cab,shop)
open() selectRow() close()
accept()
open() selectRow() close()
check(not services.active and routed==pickup,"manual skip")
health=1
if Ride.trip().phase=="pickup" then board()
else
    x=100
    for i=1,8 do if Ride.trip().phase=="ride" then break end frame() end
end
check(Ride.trip().phase=="ride","board after skip")
local interrupted=Ride.trip()
health=.92
for i=1,16 do frame() end
health=.84
for i=1,4 do frame() end
check(interrupted.record.row.status=="Damage cancellation" and interrupted.record.row.stars==1,"two hits recorded")
check(not Ride.on_ride() and credits==3 and not Pay.finish(interrupted.ticket,cab,0,interrupted.record),"exit with no credit")
open() selectRow() close()
local probes=natives["VEHICLE::GET_VEHICLE_CLASS"]
local began=os.clock()
for i=1,10000 do frame(1/60) end
check(probes==natives["VEHICLE::GET_VEHICLE_CLASS"],"offline native regression")
print(string.format("Lifecycle checks %d passed | 10000 idle ticks %.2f ms",checks,(os.clock()-began)*1000))

health=1 x=0 spawned=false seated=false
local heat=0
loaded.vise_helpers.get_wanted_level=function() return true,heat end
open() selectRow() close()
accept() board()
local during=Ride.trip()
heat=1 frame(.6)
check(not Ride.busy() and not Offer.pending() and credits==3,"wanted stops shift")
check(during.record.row.status=="Interrupted" and not Pay.finish(during.ticket,cab,0,during.record),"interrupted ticket invalidated")
open() selectRow() close()
check(not Ride.on_shift(),"no wanted dispatch")
heat=0 frame(.6)
paused=true frame(30) paused=false
check(require("rdyeme_career").status():find("01:00")~=nil,"paused cooldown")
for i=1,61 do frame(1) end
check(not Ride.busy() and not require("rdyeme_career").status(),"cooldown does not auto start")
