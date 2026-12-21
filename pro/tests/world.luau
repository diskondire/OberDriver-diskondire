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
local function tabs(downs,delta,last)
    for i=1,downs do move(40) end
    for i=1,math.abs(delta) do move(if delta<0 then 37 else 39) end
    table.clear(lines)
    move(if last then 38 else 40)
end
local services=require("rdyeme_services")
local demand=require("rdyeme_demand")
local function back()
    table.clear(lines)
    event(0x728E4B44)
end
