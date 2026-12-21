-- Repeatable workloads. Counts are deterministic, elapsed host time is informational.
local sprites=0
vise.gameui.picture_load=function(_,name) return name end
vise.native.call=function(name,sig,...)
    if name=="GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV" then sprites+=1 return end
    return native(name,sig,...)
end
local Draw=loaders.rdyeme_phone()
loaded.rdyeme_phone=Draw
Draw.load()
local Notice=loaders.rdyeme_notification()
local J=require("rdyeme_journal")
local s={row={pickup="Port Gellhorn",limit=107},left=96,graceTime=30,cancelTime=30,late=0}
local trip={record=s,phase="pickup"}
local formatCount=0
local formatTime=J.time
J.time=function(t) formatCount+=1 return formatTime(t) end
local start=os.clock()
for i=0,3599 do
    U.clock=i/60
    s.left=96-U.clock
    Notice.events(trip)
end
print(string.format("Pickup HUD 3600 frames: %d sprites, %d timer formats, %.2f ms",sprites,formatCount,(os.clock()-start)*1000))
check(sprites==129600 and formatCount==60,"same sprite count, timer formatted once per second")
J.time=formatTime
s.left=0
check(J.timer(s)=="Pickup in 00:00","deadline boundary")
s.left=-0.01
check(J.timer(s)=="Grace 00:30","grace rounds up")
s.left=-30.01 s.late=10
check(J.timer(s)=="Late -10%  /  Cancel in 00:30","same second, different stage")
s.late=15
check(J.timer(s)=="Late -15%  /  Cancel in 00:30","fee changes invalidate text")
s.left=30
check(J.timer(s)=="Pickup in 00:30","new pickup resets displayed mode")
local width=Draw.width("Port Gellhorn","medium",17)
check(width*2==Draw.width("Port Gellhorn","medium",34),"reuse at a different scale")
check(not Draw.supports("中","medium"),"unsupported before language load")
Draw.language("sc")
check(Draw.supports("中","medium") and Draw.width("中","medium",17)>0,"CJK metrics after switch")
Draw.language(nil)
check(Draw.width("中","medium",17)==0,"clear stale CJK metrics")
for n=1,300 do Draw.width("Trip "..n,"medium",17) end
check(Draw.width("Port Gellhorn","medium",17)==width,"cache turnover")

-- Four routes report loaded but supply no points for one second.
local Pick=loaders.rdyeme_pick()
local filled=false
local samples,ids,deleted=0,0,0
Pick.init(function(name,sig,id,t,at)
    if name=="PATH::_SIMULATED_ROUTE_CREATE" then ids+=1 return true,ids-1 end
    if name=="PATH::SIMULATED_ROUTE_IS_LOADED" then return true,true end
    if name=="PATH::SIMULATED_ROUTE_GET_ETA" then return true,if filled then 500 else 0 end
    if name=="PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION" then
        samples+=1
        if filled then buffer.writef32(at,0,10+t*500) end
        return true
    end
    if name=="PATH::_SIMULATED_ROUTE_DELETE" then deleted+=1 return true end
    return false
end,noop)
local function choice()
    local c=Pick.pickup_choice({x=10,y=0,z=0},true)
    for i=1,4 do c.list[i]={name="Test",x=509+i,y=0,z=0} end
    return c
end
local c=choice()
for i=1,60 do Pick.choose_tick(c,1/60) end
print("Empty route coordinate samples in 60 ticks",samples)
check(samples>0 and samples<=1000,"bound repeated empty path probes")
check(not c.done and ids==4 and deleted==0,"wait for routes without recreating them")
filled=true
for i=1,8 do Pick.choose_tick(c,1/60) end
check(c.done and c.length==500 and c.result==c.list[1] and deleted==4,"late route fills and all slots released")
filled=false
c=choice()
Pick.choose_tick(c,0)
Pick.choose_tick(c,1.49)
filled=true
Pick.choose_tick(c,0.02)
check(c.done and c.length==500 and deleted==8,"deadline forces a final measurement during backoff")
filled=false
c=choice()
Pick.choose_tick(c,0)
Pick.cancel(c)
Pick.release_routes()
check(deleted==12,"release all pending probes once on cancellation")

-- The target stays still, moves a short distance, then walks out of range.
loaded.game_ui=stub()
local Marks=loaders.rdyeme_marks()
local px=100
loaded.vise_helpers.entity_coords=function() return true,px,0,0 end
local mapSet="MAP::SET_BLIP_COORDS"
local gps="VISE::_START_GPS_ROUTE"
local moved=true
vise.native.call=function(name,sig,...)
    if name=="MAP::BLIP_ADD_FOR_COORDS" then return 7 end
    local answer=native(name,sig,...)
    if name==gps then return 1 end
    if name==mapSet then return moved end
    return answer
end
Marks.target(Marks.STYLE_FARE,{x=100,y=0,z=0},"ped",Marks.NAME_FARE)
for i=1,600 do Marks.tick(1/60) end
print("Stationary blip writes in 600 ticks",natives[mapSet] or 0)
check(not natives[mapSet],"no unchanged marker updates")
check(natives[gps]==1,"stationary target keeps its route")
px+=1
Marks.tick(1/60)
check(natives[mapSet] and natives[gps]==1,"moving target updates marker")
px+=20
Marks.tick(1/60)
check(natives[gps]==2,"movement past threshold reroutes")
U.stood=2
Marks.tick(0)
check(natives[gps]==3,"map resume restores route")
U.stood=0
local previousWrites=natives[mapSet]
px+=1 moved=false Marks.tick(1/60)
moved=true Marks.tick(1/60) Marks.tick(1/60)
check(natives[mapSet]==previousWrites+2,"retry failed writes until confirmed")

-- Holding an outfit donor should not require a cab location on every frame.
local reads,probes,valid=0,0,true
loaded.vise_helpers.entity_coords=function() reads+=1 return true,0,0,0 end
loaded.vise_helpers.entity_exists=function() probes+=1 return valid end
loaded.rdyeme_peds={passer_by=function() return "donor" end}
local Donor=loaders.rdyeme_donor()
for i=1,600 do Donor.tick("cab",1/60) end
check(reads==1 and probes>0 and probes<=20,"defer donor checks and sample cab only when scanning")
valid=false
check(Donor.get()==nil,"reject lost donor immediately before use")
valid=true
Donor.release()
Donor.tick("cab",0.01)
check(reads==2 and Donor.get()=="donor","replacement scan after release")

-- Preserve the complete native result tuple and once-only error diagnostics.
vise.native.call=function() return 1,nil,false,nil end
local values=table.pack(U.call("test",""))
check(values.n==5 and values[1] and values[2]==1 and values[3]==nil and values[4]==false,"native nils and arity")
vise.native.call=function() error("test failure",0) end
local before=#logs
local ok,err=U.call("test","")
U.call("test","")
check(not ok and err=="test failure" and #logs==before+1,"native error reported once")

-- Controlled clock checks exclusive time, zero samples, phase boundaries and opt-out.
local perf=require("rdyeme_diagnostics")
local profile=require("rdyeme_profiles")
local now=0
vise.time.clock=function() return now end
table.clear(logs)
perf.beginTick("pickup")
perf.section("boarding")
now=.001
local parent=perf.section("spawn")
now=.026 perf.section(parent)
now=.029 perf.section("hud")
now=.031 perf.section(nil)
perf.endTick(32,1)
perf.beginTick("pickup") perf.endTick(2,2)
check(#logs==0,"no output per tick")
perf.beginTick("ride") perf.section("condition")
now=.034 perf.section(nil) perf.endTick(4,3)
check(#logs==1 and logs[1]:find("perf pickup",1,true) and logs[1]:find("tick=17.000/32.000",1,true)
    and logs[1]:find("boarding=2.000/4.000",1,true) and logs[1]:find("spawn=12.500/25.000",1,true)
    and logs[1]:find("hud=1.000/2.000",1,true),"independent section averages and peaks")
perf.beginTick("ride") perf.endTick(1,18)
check(#logs==2 and logs[2]:find("condition=1.500/3.000",1,true)
    and logs[2]:find("spawn=0.000/0.000",1,true),"15s report contains only current phase")
perf.beginTick("offline") perf.section("nav") now+=.005 perf.endTick(6,19)
profile.select(3) profile.cycle(7)
vise.time.clock=function() error("timing disabled") end
perf.beginTick("offline") perf.section("nav") perf.endTick(1,20) perf.flush()
check(#logs==2,"disabled timing takes no section timestamps and drops old samples")
profile.cycle(7)
perf.beginTick("offline") perf.endTick(1,21) perf.flush()
check(#logs==3 and logs[3]:find("n=1 ",1,true) and logs[3]:find("nav=0.000/0.000",1,true),"fresh window after re-enabling")
print("Performance checks",checks)
