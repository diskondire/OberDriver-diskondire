require("rdyeme_config").groups.enabled=false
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
local function tabs(downs,delta,last)
    for i=1,downs do move(40) end
    for i=1,math.abs(delta) do move(if delta<0 then 37 else 39) end
    table.clear(lines)
    move(if last then 38 else 40)
end
open() frame(2) selectRow() selectRow() frame(.3)
check(lines["Go online"] and lines["New driver"],"Home")
tabs(3,1) check(lines["RydeGo"] and lines["RydeLite"],"services")
move(40) move(40) selectRow()
check(#Tiers.check(cab).enabled==0,"disable")
selectRow() check(#Tiers.check(cab).enabled==1,"enable")
tabs(5,1) check(lines["Rides"] and lines["Earnings"] and lines["Insights"],"activity")
move(39) selectRow() check(lines["No trips yet"],"empty")
selectRow() tabs(1,-2)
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
check(lines["RydeGo / 1 PAX"] and lines["Est. $21"] and lines["30s"] and rings>0,"HUD quote")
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

for i=1,410 do frame() end
check(Ride.trip().stand_warned,"patience warning")
for i=1,210 do frame() end
check(not Ride.on_ride() and credits==0,"patience cancel")
print("Patience passed")
