-- The normal phone + dispatch lifecycle with independent, synthetic profiles.
local Pref=require("rydeme/storage/preferences")
local Profiles=require("rydeme/career/profiles")
local Context=loaders["rydeme/dispatch/context"]()
local bronze,silver,gold,platinum,diamond={rides=9},{rides=10},{rides=30},{rides=75},{rides=150}
local function weight(s,limit,id)
    local priority,preferred=Pref.purposeWeights(s,limit)
    return Context.purposeWeight({priority=priority,preferred=preferred},id)
end
local function switch(id,reset)
    local old=Profiles.id
    Profiles.select(id)
    Pref.switch(old,reset)
end
local function reloaded()
    return loaders["rydeme/storage/preferences"]()
end

-- Old settings have only the shared boolean. Disabled stays disabled where
-- eligible. No upgrade writes or accidental opt-in to the new purpose.
local previous=kv.pro_settings_v1
kv.pro_settings_v1={group=false,shared=false,length="Long",preferred="Standard",preset1={group=true}}
local old=reloaded()
check(not old.values.group and old.values.length=="Long" and old.poolMode(gold)=="Off","legacy opt out")
check(old.preferredPurpose(diamond)=="None" and not old.preset(1,diamond),"invalid purpose and incomplete preset")
check(old.poolMode(silver)=="Reduced" and old.poolMode(bronze)=="Normal","recheck old opt out")
check(kv.pro_settings_v1.reduced==nil,"loading does not write settings")
kv.pro_settings_v1={group=true,shared=true,length="Short"}
check(reloaded().poolMode(silver)=="Reduced" and reloaded().values.length=="Short","legacy opt in")
kv.pro_settings_v1=previous

open()
Stats.now.rides=10
tabs(-1) move(40) move(40) move(40) selectRow() move(40)
check(lines["Silver Partner"] and lines["Reduced"],"Silver starts reduced")
check(Group.draw("Economy",silver,.92)=="Group","Reduced halves Pool")
selectRow()
check(lines["Normal"] and reloaded().poolMode(silver)=="Normal" and Group.draw("Economy",silver,.92)=="Shared","Normal restores Pool")
move(37)
check(Pref.poolMode(silver)=="Reduced","no Silver Off")
check(not Pref.changeBooking(2,1,bronze) and not Pref.changeBooking(3,1,silver),"gates rechecked")
Stats.now.rides=150
selectRow() move(40) selectRow() move(40) move(40) selectRow()
check(Pref.poolMode(diamond)=="Off" and Group.length(diamond)=="Short","Gold controls inherited")
check(lines["Preferred purpose"] and Pref.preferredPurpose(diamond)=="Airport transfer","phone purpose")
check(weight(diamond,6999,1)==1 and weight(diamond,7000,1)==2 and weight(platinum,7000,1)==1.4,"cap and non-stacking")
check(weight(gold,10000,1)==1 and weight(diamond,7000,2)==1.4 and weight(diamond,7000,4)==1.4,"retain other boosts")
check(weight(diamond,7000,9)==1 and weight(diamond,7000,8)==1,"ordinary purposes")
move(40) selectRow()
check(lines["Save preset"] and not Pref.preset(1,diamond),"empty slot requires confirmation")
selectRow()
check(reloaded().preset(1,diamond).preferred=="Airport transfer","first preset persisted")
move(38) move(39) move(39)
check(Pref.preferredPurpose(diamond)=="Nightlife" and weight(diamond,7000,3)==2 and weight(diamond,7000,1)==1.4,"other purpose replaces prior choice")
move(40) move(40) selectRow() selectRow()
check(reloaded().preset(2,diamond).preferred=="Nightlife","second slot independent")
move(38) selectRow()
check(lines["Recall preset"],"occupied slot recalls by default")
move(39) check(lines["Replace preset"],"explicit overwrite option")
back()
check(Pref.preset(1,diamond).preferred=="Airport transfer","back leaves saved copy intact")
selectRow() selectRow()
check(Pref.preferredPurpose(diamond)=="Airport transfer","phone recall")
back() back() close()

local copy=Pref.preset(1,diamond)
copy.group=false
check(Pref.preset(1,diamond).group,"read returns independent copy")
check(not Pref.recallPreset(1,platinum) and not Pref.savePreset(2,platinum) and not Pref.savePreset(3,diamond),"recheck membership and slot")
for _,name in {"Hospitality","Nightlife","Business","Shopping","Residential commute","Transport connection","Leisure","None"} do
    check(Pref.changeBooking(7,1,diamond) and Pref.preferredPurpose(diamond)==name,"purpose cycle "..name)
end
local write=vise.storage.set
vise.storage.set=function() return false end
check(not Pref.savePreset(1,diamond) and Pref.preset(1,diamond).preferred=="Airport transfer","failed overwrite preserves slot")
check(not Pref.recallPreset(2,diamond) and Pref.preferredPurpose(diamond)=="None","failed recall preserves active values")
vise.storage.set=write
check(Pref.recallPreset(2,diamond) and Pref.preferredPurpose(diamond)=="Nightlife","second recall")
switch(2)
check(not Pref.preset(1,diamond) and Pref.poolMode(diamond)=="Reduced","Jason isolated")
check(Pref.changeBooking(7,-1,diamond) and Pref.savePreset(1,diamond),"Jason saved")
switch(3)
check(not Pref.preset(1,diamond) and not Pref.savePreset(1,diamond) and not Pref.recallPreset(1,diamond),"Developer cannot edit normal presets")
check(not Pref.changeBooking(7,1,diamond) and Pref.preferredPurpose(diamond)=="None","Developer uses independent route controls")
check(Pref.changeBooking(1,1,diamond) and not Pref.values.group,"Developer session toggle")
switch(1)
check(Pref.values.group and Pref.preferredPurpose(diamond)=="Nightlife","Lucia preserved")
switch(2)
check(Pref.preset(1,diamond).preferred=="Leisure","Jason preserved")
switch(2,true)
check(not Pref.preset(1,diamond) and Pref.preferredPurpose(diamond)=="None","reset clears one driver")
switch(1)
check(Pref.preset(2,diamond).preferred=="Nightlife","reset leaves other driver alone")
-- A plan prepared at 149 bookings must be replaced before publication.
-- The callback also simulates an edit during planning on the next attempt.
local fixture=loaded["rydeme/dispatch/context"]
local original=fixture.new
local attempts=0
Stats.now.rides=149
fixture.new=function(...)
    local p=original(...)
    attempts+=1
    return p
end
local advance=fixture.tick
fixture.tick=function(p)
    advance(p)
    if not p.done then return end
    if attempts==1 then
        check(not p.preferred or p.preferred=="None","pre-promotion plan has no preferred purpose")
        Stats.now.rides=150
    elseif attempts==2 then
        check(p.preferred=="Nightlife" and Pref.recallPreset(1,Stats.now),"new tier, unpublished preferences changed")
    end
end
ready()
check(attempts>=3,"replan stale promotion and preference snapshots")
local quoted=Offer.peek()
local rev=Pref.bookingRevision
check(not Pref.changeBooking(1,1,diamond) and not Pref.savePreset(1,diamond) and not Pref.recallPreset(1,diamond),"live offer blocks changes")
check(Offer.peek()==quoted and Pref.bookingRevision==rev,"same displayed request")
take()
check(Ride.trip() and not Pref.recallPreset(2,diamond),"active job unchanged")
print("Dispatch preference checks",checks)
