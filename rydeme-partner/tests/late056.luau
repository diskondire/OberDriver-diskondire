-- Item 09. Exercise the real pickup clock and notification pass, including failed draws.
local J=require("rydeme/notifications/journal")
local Card=require("rydeme/notifications/card")
local Draw=require("rydeme/ui/phone")
local Profiles=require("rydeme/career/profiles")
local nearby,waiting="Are you nearby?","I’m still waiting"
local seen,peak={},0
local sprite="GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV"
vise.gameui.picture_load=function(_,id) return id end
Draw.load()
local line=Draw.line
Draw.line=function(x,y,text,...)
    seen[text]=(seen[text] or 0)+1
    return line(x,y,text,...)
end
local function paint(job,offer)
    table.clear(seen)
    local before=natives[sprite] or 0
    Card.events(job,offer)
    local calls=(natives[sprite] or 0)-before
    if seen[nearby] or seen[waiting] then check(calls>0,"prompt rendered") end
    peak=math.max(peak,calls)
    check(calls<154,"reminder HUD budget")
end
local function silent(why)
    check(not seen[nearby] and not seen[waiting],why)
end
Stats.tick()
local function start(kind,grace)
    U.clock+=120
    local ticket={name="Economy",rate=1,gross=52,meters=2000,epoch=Profiles.epoch,generation=Stats.generation()}
    local info={kind=kind,pickup="Cafe",destination="Gate",pax=if kind=="Solo" then 1 else 3}
    if kind=="Shared" then info.via="Pier" info.via3="Park" end
    local s=J.begin(ticket,info,0,if grace then 5 else 2,1)
    table.clear(J.queue)
    return {ticket=ticket,phase="pickup",info=info,record=s}
end
local function approach(j,left,arrived)
    local s=j.record
    U.clock=(s.pickupStart or s.start)+s.row.limit-left
    local expired=J.approach(s,arrived==true)
    paint(j)
    return expired
end

local j=start("Solo",true)
approach(j,30.01)
silent("early")
approach(j,30)
check(seen[nearby]==1 and seen.Passenger and seen["Pickup due soon"] and seen["0:30"],"due beside clock")
check(#J.messages==0 and not kv.pro_trip_1.pickupPrompt,"HUD only")
approach(j,29)
check(seen[nearby]==1,"one continuous notice")
approach(j,27)
silent("notice expired")
approach(j,-1)
silent("grace")
check(seen["Pickup grace period"] and seen["0:29"],"grace clock")
approach(j,-31)
silent("no second prompt for the same rider")
check(seen["Late pickup"] and seen["-10% fare, cancellation in"] and seen["0:29"],"late clock and fee")
check(approach(j,-60),"original cancellation boundary")
silent("deadline")

j=start("Group",true)
approach(j,-30)
silent("grace boundary is not late")
approach(j,-30.1)
check(seen.Group and seen[waiting]==1 and seen["0:30"] and seen["-10% fare, cancellation in"],"one party reminder")
approach(j,-33)
silent("no repeat for other group members")
check(j.record.late==10 and j.record.row.limit==60,"unchanged penalty and limit")

j=start("Shared")
for leg,title in {"First passenger","Second passenger","Third passenger"} do
    if leg>1 then
        J.nextPickup(j.record,0,leg==3)
        j.boarded=true -- riders from preceding pickups stay seated
        paint(j)
        silent("leg change")
        table.clear(J.queue)
    end
    approach(j,if leg==2 then -1 else 30)
    check(seen[title] and seen[if leg==2 then waiting else nearby]==1,"current Pool rider "..leg)
    approach(j,if leg==2 then -2 else 29,true)
    silent("arrival clears prompt")
end
check(j.record.late==10,"prior leg deduction survives")
J.clearMessages()

for _,phase in {"board","ride","leave"} do
    j=start("Solo")
    approach(j,30)
    j.phase=phase
    paint(j)
    silent("inactive phase "..phase)
end
j=start("Solo")
approach(j,-1,true)
silent("late arrival same tick")
check(seen["At pickup"],"arrival takes precedence")
j=start("Solo")
approach(j,30)
J.finish(j.record,"Driver cancelled","Test",nil)
paint(j)
silent("closed trip")
paint(nil)
silent("no active job")

j=start("Solo")
U.clock=j.record.start+30
J.approach(j.record,false)
paint(j,{up=true})
silent("incoming offer takes priority")
paint(j)
silent("no deferred reminder after offer")
approach(j,-1)
check(seen[waiting]==1,"late fallback after busy HUD")
j=start("Solo")
approach(j,0)
check(seen[nearby] and seen["0:00"],"existing warning includes the exact deadline")
approach(j,-0.1)
silent("due notice retires at late transition")
j=start("Solo")
J.notify("Vehicle damaged","Brake",true)
approach(j,30)
silent("urgent message wins")
check(seen["Vehicle damaged"] and seen["0:30"],"urgent event and clock remain visible")
approach(j,-1)
check(seen[waiting]==1,"missed due reminder falls back after deadline")
j=start("Solo")
local screen=Draw.on_screen
local fallback
vise.gameui.hud=function(_,_,body) fallback=body return 1 end
Draw.on_screen=function() return false end
approach(j,30)
check(fallback=="Pickup in 00:30","missing art preserves clock only")
Draw.on_screen=screen
approach(j,-1)
check(seen[waiting]==1,"failed draw did not consume prompt")
check(approach(j,-30),"no grace deadline")
silent("no message on expiry")

j=start("Group")
approach(j,30)
gen+=1
Stats.tick()
paint(j)
silent("save changed")
j=start("Solo")
approach(j,30)
Profiles.select(2)
paint(j)
silent("profile changed")
check(#J.messages==0 and not natives["VISE::_PHONE_NOTIFY"] and credits==0,"no phone or money activity")
print("Late pickup prompts passed, peak sprites",peak)
