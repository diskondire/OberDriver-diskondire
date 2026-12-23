loaded["rydeme/storage/preferences"]=nil loaded["rydeme/notifications/journal"]=nil
kv.pro_settings_v1={speed=false,journey=true}
kv.pro_history_count={n=1}
kv.pro_trip_1={id=1,status="Completed",total=92}
local P=require("rydeme/storage/preferences")
local J=require("rydeme/notifications/journal")
check(P.values.humour and not P.values.speed and P.values.journey,"upgrade settings")
check(J.count==1 and J.read(1).total==92,"prior history")
check(require("rydeme/ui/text").TITLE=="RydeME Partner","phone title")
J.notify("Booking missed","No rating penalty")
check(J.queue[1].title=="Booking missed" and J.queue[1].detail=="They walked. No rating penalty","routine tone")
J.notify("Late pickup","-10% fare / 30s to cancel",true)
check(J.queue[1].detail=="-10% fare / 30s to cancel","unmodified warning")
check(P.toggle(10) and not loaders["rydeme/storage/preferences"]().values.humour,"tone after reload")
J.notify("Booking declined","No rating penalty")
check(J.queue[#J.queue].detail=="No rating penalty","plain tone")
check(credits==0 and writes==0,"no game payout or save writes")
