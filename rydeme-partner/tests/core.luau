local legacy='{"v":2,"rides":12,"meters":12345,"money":222,"best":7,"day":10101,"day_rides":1,"day_money":24,"areas":"00000ABC:9"}'
blobs["Ober Stats"]=legacy
Stats.tick()
check(Stats.now.rides==12 and Stats.now.meters==12345 and Stats.now.money==222 and Stats.now.best==7,"legacy totals")
check(Stats.top_area()==0xABC and Stats.today()==1 and writes==0 and Stats.rating()=="New driver","read-only import")
check(select(3,Stats.today())==nil,"legacy daily time is unknown")
local function inspect() return Tiers.check(cab) end
check(inspect().rank=="Economy" and #inspect().enabled==1,"Lowline")
model=high
check(inspect().rank=="Premium" and #inspect().enabled==2,"Schafter")
model=xl seats=6
check(inspect().rank=="Premium XL" and #inspect().enabled==4,"Aleutian")
model="0xDFEDAFE6AF0544CA"
check(inspect().rank=="Executive" and #inspect().enabled==3,"Jubilee")
doors=4
check(inspect().rank=="Economy","two door cap")
model="unknown" class=8 doors=0 seats=1 bike=true
check(inspect().rank=="Moto" and #inspect().enabled==1,"bike")
seats=0 check(inspect().reason~=nil,"solo bike")
class=1 model=low doors=6 seats=3 bike=false
blocked=true check(inspect().reason~=nil,"police variant")
blocked=false class=19 check(inspect().reason~=nil,"military")
class=1 full=true check(inspect().reason~=nil,"occupied")
full=false warp=true check(inspect().reason~=nil,"warp seats")
warp=false dead=true check(inspect().reason~=nil,"wreck")
dead=false
local quote=Tiers.choose(inspect())
Tiers.toggle(inspect().rows[3])
check(Tiers.choose(inspect())==nil and not Tiers.valid(cab,quote),"disabled")
check(loaders["rydeme/dispatch/tiers"]().check(cab).reason=="Check Ride Types","stored filter")
Tiers.toggle(inspect().rows[3])
check(Tiers.valid(cab,quote),"re-enable")
buttons[1]=true
draw()
check(Offer.tick(.1,true,cab)==nil,"held key ignored")
buttons[1]=false Offer.tick(.1,true,cab)
buttons[1]=true check(Offer.tick(.1,true,cab)=="accept","HUD accept")
buttons[1]=false
check(Offer.tick(1,true,cab)==nil,"single result")
draw() Offer.tick(.1,true,cab)
buttons[2]=true check(Offer.tick(.1,true,cab)=="decline","HUD decline")
buttons[2]=false
draw()
Offer.tick(5.3,true,cab)
loaded["rydeme/economy/pump"].at=yes
buttons[1]=true
check(Offer.tick(.1,true,cab)==nil and Offer.peek(),"fuel control does not accept or hide")
phone=true Offer.tick(4,true,cab)
local same=Offer.peek()
check(same and Offer.visible(same)==21,"shared clock")
Offer.respond(same,"accept")
check(Offer.tick(.2,true,cab)=="accept","phone at pump")
phone=false
draw()
Offer.respond(same,"accept")
check(Offer.tick(1,true,cab)==nil,"stale response")
loaded["rydeme/economy/pump"].at=function() return false end
Offer.tick(.1,true,cab)
check(Offer.tick(.1,true,cab)==nil,"held after leaving pump")
buttons[1]=false
Offer.stop()
draw()
check(Offer.tick(4,true,cab)==nil,"no auto")
paused=true check(Offer.tick(90,true,cab)==nil,"pause")
paused=false phone=true check(Offer.tick(25,true,cab)==nil,"phone")
Offer.respond(Offer.peek(),"accept")
phone=false buttons[1]=true check(Offer.tick(1,true,cab)=="expired","deadline before input")
buttons[1]=false
local rates={13,16,21,29,34,42,53,63}
local quotes=table.clone(require("rydeme/core/config").services)
-- A previously accepted R3 ticket must still settle at its original rate.
table.insert(quotes,5,{name="Comfort",rate=1.6})
for i,row in quotes do
    local ticket=Pay.accept(cab,row,2000)
    check(not pcall(function() ticket.rate=888 end),"frozen")
    check(not Pay.finish(ticket,cab,1),"no boarding")
    Pay.start(ticket) Pay.tick(115,15)
    reenter=function() check(not Pay.finish(ticket,cab,1),"re-entrant") end
    local before=credits
    local result=Pay.finish(ticket,cab,1)
    reenter=nil
    check(result.fare==rates[i] and result.tip==0 and credits==before+1,"rate "..row.name)
    check(not Pay.finish(ticket,cab,1) and credits==before+1,"duplicate")
    check(not loaders["rydeme/economy/pay"]().finish(ticket,cab,1),"reload")
end
check(Stats.now.rides==20 and Stats.now.reviews==8 and blobs["Ober Stats"]==legacy,"migration and review count")
local restart=loaders["rydeme/storage/stats"]() restart.tick()
check(restart.now.rides==20 and restart.rating()=="5.00 / 5" and restart.top_area()==0xABC,"roundtrip")
local function trip()
    health=1
    local t=Pay.accept(cab,quote,2000)
    Pay.start(t) Pay.tick(50,20)
    return t
end
local t=trip()
mode="wallet" local r=Pay.finish(t,cab,1)
check(not r and credits==8,"unverified bank cannot authorize a wallet fallback")
mode="bank" t=trip() health=0.6
r=Pay.finish(t,cab,1)
check(r.tip==0 and r.stars==3,"damage")
t=trip() Pay.reboard() Pay.tick(160,55)
check(Pay.finish(t,cab,1).stars==3,"unhappy, late without speed event")
local before=credits
local rides=Stats.now.rides
for _,failure in {"error","ambiguous","none"} do
    mode=failure t=trip()
    check(not Pay.finish(t,cab,1) and not Pay.finish(t,cab,1) and Stats.now.rides==rides,"no phantom earnings")
end
mode="bank"
t=trip() Pay.cancel(t,true) Pay.cancel(t,true)
check(not Pay.finish(t,cab,1) and credits==before and Stats.now.reviews==11,"cancel once")
local fresh=trip()
check(not Pay.finish(t,cab,1) and not Pay.finish(fresh,"different",1),"wrong cab or stale")
gen+=1 check(not Pay.finish(fresh,cab,1) and credits==before,"generation changed")
status="not_read" Stats.tick() local w=writes Stats.streak(300)
check(writes==w,"protected unread save")
status=nil gen+=1 Stats.tick()
failedWrites=true t=trip()
check(not Pay.finish(t,cab,1) and not Pay.finish(t,cab,1) and credits==before,"failed preflight prevents submission")
local v={model=xl,class=2,doors=6,usable=6,free=3,bike=false}
local mark=os.clock()
for i=1,10000 do Tiers.classify(v) end
print(string.format("Offline checks %d passed | 10000 classifications %.2f ms", checks,1000*(os.clock()-mark)))
