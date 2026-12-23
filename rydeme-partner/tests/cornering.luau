-- Deterministic speed and heading traces, including the -pi / pi seam.
local C=require("rydeme/driving/condition")
local P=require("rydeme/storage/preferences")
local state,h
local function reset(service,strict,enabled)
    U.clock=0
    table.clear(logs)
    P.values.strict=strict
    P.values.turns=enabled~=false
    P.values.recover=false
    state={row={service=service},policy=P.policy(service),movingPhase=true}
    C.start(state,cab)
    h=3.12
    U.clock=.25
    C.motion(state,U.clock,20,h)
end
local function sample(accel,dt,v)
    v=v or 20
    h=(h+accel*dt/v+math.pi)%(2*math.pi)-math.pi
    U.clock+=dt
    C.motion(state,U.clock,v,h)
end
local function trace(accel,seconds,hz)
    hz=hz or 4
    for _=1,math.floor(hz*seconds+.5) do sample(accel,1/hz) end
end
for _,hz in {10,20,30,60,120,144} do
    for _,strict in {true,false} do
        reset("Economy",strict)
        trace(10,6,hz)
        check(state.comfort==100,"under threshold at "..hz)
        trace(0,1,hz)
        trace(13,.75,hz)
        trace(0,2,hz)
        check(state.comfort==100,"brief steering correction at "..hz)
        trace(13,25,hz)
        check(state.corners==1 and state.comfort==(if strict then 96 else 98),"one per long turn "..hz)
        trace(0,.5,hz)
        trace(13,3,hz)
        check(state.corners==1,"short dip cannot rearm")
        trace(0,2,hz)
        trace(-13,3,hz)
        check(state.corners==2,"separate corner after calm "..hz)
    end
end
for _,service in {"Saver","Moto","Economy","Economy XL","Comfort","Premium","Premium XL","Executive"} do
    reset(service,true)
    trace(-13,1)
    check(state.comfort==100,"under 1.2 seconds "..service)
    sample(-13,.25)
    local expected=math.floor(5*state.policy.factor+.5)
    check(state.corners==1 and state.comfort==100-expected,"strict scaled cost "..service)
    check(string.find(table.concat(logs," | "),"turn "..service.." Strict / 72 km/h / peak 13.0",1,true),"turn telemetry "..service)
    check(state.feedback=="-"..expected.."%  Cornering","HUD cost "..service)
end
reset("Comfort",false)
trace(13,1.25)
check(state.comfort==100,"relaxed under 1.5")
sample(13,.25)
check(state.comfort==97,"relaxed penalty preserved")
reset("Comfort",true)
for i=1,100 do sample(if i%2==0 then 15 else -15,.25) end
check(state.comfort==100,"keyboard taps cancel")
for _=1,20 do sample(14,.25,8) end
check(state.comfort==100,"slow parking manoeuvre")
reset("Comfort",true,false)
trace(15,10)
check(state.comfort==100,"disabled")
reset("Economy",true)
P.values.strict=false
P.values.turns=false
trace(12,1.25)
check(state.comfort==96,"settings frozen at acceptance")
trace(0,1.25)
trace(-14,1.5)
check(state.corners==1,"no stacking inside cooldown")
trace(0,10)
trace(-14,1.5)
check(state.corners==2,"new qualified turn after cooldown")
reset("Comfort",true)
trace(13,.75)
U.clock+=1 C.motion(state,U.clock,20,0)
h=0
trace(13,.75)
U.clock+=.25 C.motion(state,U.clock,20,nil)
trace(13,.75)
check(state.comfort==100,"gaps and missing headings break a sequence")
reset("Economy",true)
-- Four separate harsh turns beginning at the logged intervals on trip 2.
-- Their real headings are unknown. This tests timing, not raw game movement.
for _,t in {0,3.7,7.1,11.2} do
    while U.clock<.25+t do sample(0,.25) end
    trace(14,1.5)
end
check(state.corners==2 and state.comfort==92,"four bursts cannot charge four times")
reset("Comfort",true)
trace(13,3)
trace(0,13)
P.values.recover=true
state.policy=P.policy("Comfort")
trace(0,2)
check(state.comfort>95 and state.comfort<100,"recovery still works")
print("Cornering checks",checks)
