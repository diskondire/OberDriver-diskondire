-- Exercise the real entry point, phone event reader, navigation, offer, seat,
-- ride phases, settlement and save-generation handling with a fake world.
local phoneDraw=require("rydeme/ui/phone")
local lines={}
vise.gameui.picture_load=function(_,name) return name end
phoneDraw.load()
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
loaded["rydeme/locations/pick"]=Pick
loaded.game_ui=stub()
loaded["rydeme/passengers/fare"]=stub({release=function(ped) require("rydeme/passengers/cleanup").handoff(ped,false) end,DANGER_EVERY=0.2,on_foot=function() return 0 end,wait=function() return "waiting" end,unwait=yes})
loaded["rydeme/passengers/boarding"]=stub({side_of=function() return "right",true end})
loaded["rydeme/locations/spot"]=stub({UPPER_FLOOR=4,SPAWN_GAP=0,settle=function(j) j.spot=pickup j.door_done=true return "done" end})
loaded["rydeme/passengers/peds"]=stub({passer_by=function() return "donor" end, of_model=function() return if spawned then {"rider"} else {} end,
    ours=yes,describe=function() return "rider" end})
loaded["rydeme/passengers/exit"]=stub({start=function() seated=false end})
for _,k in {"rydeme/locations/doors","rydeme/passengers/voice","rydeme/passengers/mind","rydeme/passengers/donor","rydeme/locations/nav","rydeme/passengers/walk"} do loaded[k]=stub() end
loaded["rydeme/passengers/voice"].DRIVER_GREETS={1,2}
loaded["rydeme/passengers/mind"].who=function() return "mock" end
local Ride=require("rydeme/rides/ride")
loaders.rdyeme_partner()
local function frame(dt)
    tick(dt or 0.1)
    table.clear(keys)
end
local function event(e)
    action=e pending=true frame(0.25)
end
local function selectRow() event(0xE4985CC2) end
local initial=true
local function open()
    phone=true event(0xE15DE0A1) frame(if initial then 2.6 else 0.6)
    if initial then
        check(lines["Select Driver"],"profile selection precedes home")
        selectRow() selectRow() frame(.3)
        initial=false
    end
end
local function close()
    phone=false event(0xDE4D21CB)
end
local function move(key)
    keys[key]=true frame(0.25)
end
local function tabs(delta)
    for i=1,math.abs(delta) do
        table.clear(lines)
        move(if delta<0 then "LB" else "RB")
    end
end
local services=require("rydeme/economy/services")
local demand=require("rydeme/dispatch/demand")
local function back()
    table.clear(lines)
    event(0x728E4B44)
end
