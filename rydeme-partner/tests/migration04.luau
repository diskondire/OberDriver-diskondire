local Config=require("rydeme/core/config")
local Profiles=require("rydeme/career/profiles")
local Pref=require("rydeme/storage/preferences")
local names={"RydeBike","RydeLite","RydeGo","RydeXL","RydePlus","RydePlus XL","RydeBlack"}
local function car(t)
    return t.classify({model="0xBF0A70C52349C98F",class=1,bike=false,doors=6,usable=3,free=2,condition=100})
end
local fresh=car(Tiers)
check(#fresh.rows==7 and #fresh.enabled==2 and fresh.usable==3,"all eligible types on")
for i,row in fresh.rows do
    check(Config.rideName(row.name)==names[i],"catalogue "..i)
    check(row.name~="Comfort" and row.name~="Shared","only active vehicle tiers")
    check(row.on or row.why,"unavailable rows have a reason")
end
check(not table.find(Profiles.tools[4][2],"Comfort") and #Profiles.tools[4][2]==8,"one Developer option per type plus Any")
check(Config.rideName("Shared")=="RydePool" and Config.rideName("Comfort")=="RydeGo","legacy names")
check(not kv.pro_disabled and not kv.rdyeme_second_services,"no implicit writes")
for _,e in {false,true} do
    for _,c in {false,true} do
        local raw={Saver=true,Economy=e,Comfort=c}
        kv.pro_disabled=raw
        local t=loaders["rydeme/dispatch/tiers"]()
        local result=car(t)
        check(result.rows[3].on==not (e and c),"merge either preference")
        check(kv.pro_disabled==raw and raw.Comfort==c and raw.Economy==e,"read only")
        check(t.toggle(result.rows[3]),"save merged toggle")
        local restored=car(loaders["rydeme/dispatch/tiers"]())
        check(restored.rows[3].on~=result.rows[3].on and kv.pro_disabled.Comfort==kv.pro_disabled.Economy,"reload")
    end
end
kv.pro_disabled={Saver=true,Economy=true} -- missing Comfort flag means enabled
kv.rdyeme_second_services={Saver=false,Economy=true,Comfort=true}
local t=loaders["rydeme/dispatch/tiers"]()
local offer=t.choose(car(t))
check(offer.name=="Economy" and offer.rate==1 and Pay.estimate(3000,offer.rate)==29,"Comfort vehicle, Economy price")
check(Pref.policy(offer.name).floor==10 and Config.groups.weights[offer.name][3]==25,"Economy rules")
local old=kv.pro_disabled
local save=vise.storage.set
vise.storage.set=function() return false end
check(not t.toggle(car(t).rows[3]) and car(t).rows[3].on and kv.pro_disabled==old,"failed write does not change choices")
vise.storage.set=save
Profiles.select(2)
check(#car(t).enabled==1 and car(t).enabled[1].name=="Saver","second profile retains preferences")
t.toggle(car(t).rows[3])
check(kv.pro_disabled==old and not kv.rdyeme_second_services.Economy,"isolated edit")
Profiles.select(3)
t.toggle(car(t).rows[2])
check(kv.pro_disabled==old and not kv.rdyeme_second_services.Saver,"simulation stays private")
Profiles.select(1)
local ticket=Pay.accept(cab,offer,3000)
t.toggle(car(t).rows[3])
check(ticket.gross==29 and ticket.name=="Economy" and ticket.rate==1,"accepted ticket remains unchanged")
Pay.cancel(ticket,false)
kv.pro_history_count={n=3}
kv.pro_trip_1={id=1,status="Completed",service="Comfort",total=34,rate=1.6,stars=5}
kv.pro_trip_2={id=2,status="Completed",service="Premium",total=42,rate=2,stars=4}
kv.pro_trip_3={id=3,status="Completed",service="Economy",kind="Shared",total=21,rate=1,stars=4}
local J=loaders["rydeme/notifications/journal"]()
local summary=J.insights()
check(summary.paid==97 and summary.top=="RydeGo" and summary.stars==13,"Insights groups both old IDs by recorded earnings")
local receipt=J.read(1)
check(receipt.service=="Comfort" and receipt.total==34 and receipt.rate==1.6 and receipt.stars==5,"historical amount unchanged")
check(J.read(3).kind=="Shared" and credits==0 and writes==0,"no journal mutation or payment")
Stats.tick()
Stats.add(1000,20,0,5,10101,95.75)
Stats.add(500,10,0,4,10101,45.9)
gen+=1
Stats.tick()
local count,earnings,duration=Stats.today()
check(count==2 and earnings==30 and duration==140,"trip time survives a save reload")
Stats.add(500,10,0,4,10102,60)
check(Stats.now.day_seconds==60 and select(3,Stats.today())==0,"time uses the settlement day")
print("0.4 migration checks",checks)
