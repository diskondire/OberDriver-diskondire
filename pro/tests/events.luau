local C=require("rdyeme_condition")
local J=require("rdyeme_journal")
local N=require("rdyeme_notification")
local D=require("rdyeme_phone")
local P=require("rdyeme_preferences")
local draws=0
D.on_screen=function() draws+=1 return true end
local s={row={service="Comfort"},arrived=true,movingPhase=true}
C.start(s,cab)
local j={record=s}
for i=0,3599 do U.clock=i/60 N.events(j) end
print("60 seconds calm, HUD draws",draws)
check(draws==240,"hide after boarding")
health=0.9845
C.tick(s,cab)
check(s.comfort==90 and s.incidents==1 and s.stage==1,"small impact")
N.events(j)
check(draws==241,"impact draws")
U.clock+=0.3 C.tick(s,cab)
check(s.comfort==90,"same sample")
U.clock+=8 N.events(j)
check(draws==241,"hide after event")
health=0.89 C.tick(s,cab)
check(s.stage==3 and s.damage==15 and s.comfort==60 and s.incidents==2,"stage only")
health=0.69
check(C.tick(s,cab,true) and s.pull,"severe at settlement")
P.values.braking=true
health=1
local b={row={service="Economy"}}
C.start(b,cab)
local function step(v) U.clock+=0.25 C.motion(b,U.clock,v,0) end
step(30) step(27) step(25) step(24)
check(b.feedback==nil,"isolated slowdown")
step(21) step(18)
check(b.feedback and b.comfort==100 and b.meterUntil>U.clock,"advisory")
local a={row={service="Comfort"}}
C.start(a,cab)
health=0.999 C.tick(a,cab)
check(a.comfort==100,"minor wear")
health=0.996 U.clock+=0.3 C.tick(a,cab)
check(a.comfort==98,"impact threshold")
local z={row={service="Premium"}}
health=1 C.start(z,cab)
P.values.damage=false
health=0.9 C.tick(z,cab)
check(z.comfort==100 and z.stage==0,"disabled penalties")
health=0.65 check(C.tick(z,cab,true),"severe still cancels")
print("Event checks",checks)
