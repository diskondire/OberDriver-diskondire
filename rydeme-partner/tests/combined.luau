local D=require("rydeme/dispatch/demand")
local S=require("rydeme/economy/services")
local J=require("rydeme/notifications/journal")
local C=require("rydeme/driving/condition")
Stats.tick()
check(D.quote(nil,nil,nil).rate==1,"no data")
check(D.quote(11,30,2).rate==1,"invalid rain")
check(D.quote(18,0,0).rate==1.5,"evening")
check(D.quote(18,0,1).rate==2,"peak and intense rain")
check(D.quote(8,0,0.55).rate==1.75,"morning heavy rain")
check(D.quote(17,5,0).rate==1.25,"transition")
check(D.quote(4,15,0).low>D.quote(11,30,0).low,"quiet wait")
check(D.quote(17,40,0).high<D.quote(11,30,0).low,"peak wait")
for i=1,3600 do U.clock=i/60 D.current() end
check(natives["MISC::GET_RAIN_LEVEL"]==4,"rain polling budget")
local here={x=0,y=0,z=0}
local stops=S.nearest(here)
check(stops.Fuel and stops.Repair,"map categories")
for _,point in ipairs(require("rydeme/locations/facilities")) do
    check(stops[point.kind].meters<=U.distance(here,point),"nearest")
end
local fuel={x=-500,y=0,z=0,name="Test",kind="Fuel"}
local pickup={x=1000,y=0,z=0}
S.start(cab,fuel)
check(S.allowance(here,pickup)==150,"1km detour plus fuel")
S.mode=2
check(S.paused() and not S.allowance(here,pickup),"pause bookings")
S.mode=1
fuel.x=-3000
check(not S.allowance(here,pickup),"filter excessive detour")
S.mode=3
check(S.allowance(here,pickup)==240,"cap extra time")
S.stop()
check(S.allowance(here,pickup)==0,"ordinary route")
local quote={rate=2.5,name="Premium XL"}
local ticket=Pay.accept(cab,quote,2000,1.5)
local record=J.begin(ticket,{pickup="A",destination="B",bonus=65,extra=150},1000,5,1)
check(record.row.limit==300 and record.row.gross==195,"quote and deadline")
hour=4 D.reset()
check(D.current().rate==1 and ticket.surge==1.5,"surge locked")
Pay.start(ticket)
Pay.tick(120,20)
local result=Pay.finish(ticket,cab,0,record)
check(result.fare==195 and credits==1,"settlement")
check(Pay.finish(ticket,cab,0,record)==nil and credits==1,"one credit")
J.finish(record,"Completed","OK",result,nil,"5")
check(J.read(1).bonus==65 and J.insights().paid==195+result.tip,"receipt")
for _,b in ipairs({{1,90,0,5},{5,75,10,4},{10,60,15,3},{15,40,30,2},{20,20,50,1}}) do
    local s={row={service="Economy"},late=0,damage=0}
    health=1 C.start(s,cab)
    health=1-b[1]/100
    check(not C.tick(s,cab,true) and s.comfort==b[2],"band "..b[1])
    health=1
    for i=1,60 do U.clock+=0.25 C.motion(s,U.clock,10,0) end
    check(s.comfort==b[2],"permanent cap")
    local fare,tip,stars=J.net(s,100,10,5)
    check(fare==100-b[3] and stars==b[4] and tip==(if b[1]>=15 then 0 else 10),"net")
end
local s={row={service="Economy"}}
health=1 C.start(s,cab)
health=.90 C.tick(s,cab,true)
health=.80 check(not C.tick(s,cab,true) and s.majors==1,"same crash")
health=.75 check(C.tick(s,cab,true),"25 point damage")
s={row={service="Economy"}}
health=1 C.start(s,cab)
health=.90 C.tick(s,cab,true)
U.clock+=2
health=.80 check(C.tick(s,cab,true) and s.majors==2,"separate crashes")
print("Combined checks",checks)
