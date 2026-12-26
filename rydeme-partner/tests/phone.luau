-- Use the real layout and glyph renderer on all tabs, with a simulated screen.
local original=vise.native.call
local sprites, count, page={},0,0
local paths={}
local tinted={}
vise.gameui.picture_load=function(path,name)
    local icons={rdyeme_icon=true,rdyeme_menu=true,rdyeme_ui=true,rdyeme_timer=true}
    local sub=if icons[name] then "icons/" elseif name=="rdyeme_mark" then "branding/" else ""
    check(path=="rydeme/media/"..sub..name..".png","unexpected picture path for "..name)
    paths[name]=path
    if name=="rdyeme_labels" and noLabels then return nil end
    sprites[name]=true
    return name
end
vise.native.call=function(n,sig,...)
    if n=="GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV" then
        local key,hash,x,y,w,h,rot,r,g,b,a,u,v,uu,vv=...
        assert(sprites[key] and w>0 and h>0 and u>=0 and v>=0 and uu<=1 and vv<=1,table.concat({key,w,h,u,v,uu,vv}," "))
        if key~="rdyeme_ui" then
            assert(x-w/2>=-0.001 and x+w/2<=1.001 and y-h/2>=-0.001 and y+h/2<=1.001,"content exceeds screen")
        end
        count+=1
        if key=="rdyeme_menu" then
            if v==1220/1632 or v==1480/1632 then sprites.brand=true end
            if v==196/1632 then sprites.portrait=true end
            if u==1328/1536 then
                sprites.vehicles=(sprites.vehicles or 0)+1
                if w>0.25 then
                    assert(r==158 and g==r and b==r and a==255,"opaque neutral Ride Types tint")
                    tinted[v]=true
                end
            end
            if v==1257/1632 then sprites.lettering=true end
        end
        if key=="rdyeme_mark" then
            assert(u==0 and v==0 and uu==1 and vv==1 and r==255 and g==255 and b==255)
            sprites.brand=true
        end
        if recordScreens then
            print("SPRITE "..page.." "..table.concat({key,x,y,w,h,r,g,b,a,u,v,uu,vv}," "))
        end
        return
    end
    return original(n,sig,...)
end
loaded["rydeme/ui/phone"]=nil
loaded["rydeme/notifications/card"]=nil
local phoneDraw=require("rydeme/ui/phone")
phoneDraw.frame=function(_,paint) paint() return true end
-- Replay the four old quadrants only for the two audited request captures.
if referenceGeometry then
    local circle=phoneDraw.circle
    phoneDraw.circle=function(x,y,r,c,a)
        if (page==48 or page==49) and x==85 and r==18 then
            phoneDraw.round_rect(x-r,y-r,r*2,r*2,r,c,a)
        else circle(x,y,r,c,a) end
    end
end
phoneDraw.game_image=noop
phoneDraw.game_ready=noop
-- Use the reference vehicle and a saved opt-out only in the visual fixture.
if recordScreens then
    model="0x334A71C4C0F2E29E"
    -- Keep text runs for SVG export. PNG replay uses the actual textures.
    local draw=phoneDraw.line
    phoneDraw.line=function(x,y,words,face,size,c,a,align,group)
        local width=draw(x,y,words,face,size,c,a,align,group)
        if recordScreens and width>0 then
            print("TEXT "..page.." "..table.concat({x,y,width,size,c[1],c[2],c[3],a or 1,face,align or "left",words}," "))
        end
        return width
    end
    hour=18
    assert(Tiers.toggle(Tiers.check(cab).rows[2]))
end
local Screen=require("rydeme/ui/screen")
Screen.show(true,false)

local capture=recordScreens
recordScreens=false
local function key(k)
    U.clock+=.5
    keys[k]=true Screen.tick() table.clear(keys)
end
local function select()
    U.clock+=.5
    Screen.select(noop)
    Screen.tick()
end
local peak=0
local function snapshot(n)
    page=n
    count=0
    sprites.brand,sprites.vehicles,sprites.lettering=false,0,false
    recordScreens=capture and (if landingCapture then n>=77 elseif toolsCapture then n>=52 and n<77 else n<52)
    Screen.tick()
    recordScreens=false
    check(count>10 and (if n==1 or n==14 or n==15 or n==33 then sprites.portrait else sprites.brand),"approved art on page "..n)
    if n==3 or n==12 or n==13 then
        check(sprites.vehicles==(if n==13 then 1 else 3) and sprites.lettering,"paged vehicle cards and wordmark")
    end
    check(count<480,"sprite budget exceeded for page "..n..": "..count)
    peak=math.max(count,peak)
end
local function down(n)
    for i=1,n do key(40) end
end
snapshot(0)
U.clock+=2.7
snapshot(1)
down(2) snapshot(14)
select() snapshot(15)
Screen.back() key(38) key(38)
select() select() snapshot(2)
key(38) snapshot(16)
select() snapshot(17)
Screen.back()
down(1) snapshot(21)
key(39) snapshot(22)
down(1) snapshot(18)
key("RB") snapshot(3)
down(7) key("RB") snapshot(4)
key(39) snapshot(19)
key(39) snapshot(20)
down(2) key("RB") snapshot(5)
select() snapshot(6)
do
    local driver=require("rydeme/storage/stats").now
    local prefs=require("rydeme/storage/preferences").values
    local rides,length=driver.rides,prefs.length
    driver.rides=0
    Screen.back() down(3) select() snapshot(38)
    driver.rides,prefs.length=30,"Short"
    down(2) snapshot(39)
    -- Capture a known unavailable balance independently of the host clock.
    local stats=require("rydeme/storage/stats")
    local allowances=stats.allowances
    stats.allowances=function() return nil,"Unavailable" end
    down(1) select() snapshot(40)
    stats.allowances=allowances
    Screen.back() down(2) select() snapshot(41)
    Screen.back() Screen.back()
    driver.rides,prefs.length=rides,length
end
key(38) key(38) snapshot(7)
select() snapshot(8)
Screen.back() key(40) select() snapshot(9)
Screen.back() down(5) select() snapshot(10)
Screen.back() Screen.back()
key(38) key(38) select() snapshot(11)
key(40) key(40) select() snapshot(35)
select() select() snapshot(36)
Screen.back() Screen.back() key(40) select() snapshot(37)
Screen.back()
Screen.back() key("RB")
for i=1,3 do key(40) end
snapshot(12)
for i=1,3 do key(40) end
snapshot(13)
local number=0
for _ in tinted do number+=1 end
check(number==7,"seven Ride Types images checked")
local journal=require("rydeme/notifications/journal")
local savedCount,savedRead=journal.count,journal.read
journal.count=3
journal.read=function(n)
    return {id=n,drop=({"Leonida Fruit Market","Capri","Gellhorn"})[n],service="Economy XL",
        date="2019-07-31  20:04",km=2.5,stars=5,status="Completed",total=32}
end
key("RB") snapshot(31)
key(39) select() snapshot(32)
key(39) snapshot(42) key(37)
journal.read=function(n)
    return {id=n,service="Saver",kind="Shared",riders=3,total=135,rate=0.85,km=9.75,
        pickup="Fircroft Capital",via="Lombank",via3="Bayfront Station",stop1="Hotel",
        stop2="Gellhorn",drop="ShoreFront HQ",wait=98,boardSeconds=22,duration=643,
        date="2019-08-05  08:40",car="Vapid Aleutian",stars=5,comfort=100,minimum=93,arrival="On time",impacts=0,loss=0,corners=0,fast=0,status="Completed",
        surge=1.35,bonus=16,tip=17,gross=88,reward=10,incentive=10,distanceBonus=10,late=0,damage=0}
end
Screen.back() select() snapshot(43) select() snapshot(44) select() snapshot(47) Screen.back() Screen.back() Screen.back()
journal.count,journal.read=savedCount,savedRead
key("RB") key(40)
select() snapshot(45) down(1) snapshot(46) key(38) Screen.back()
local C=require("rydeme/career/career")
local stats=require("rydeme/storage/stats")
local originalProgress=stats.progress
local savedStats=stats.now
stats.now=table.clone(savedStats)
local driver=stats.now
driver.rides,driver.accepted,driver.declined,driver.expired,driver.cancelled=29,40,17,0,9
driver.best,driver.meters=3,63000
stats.progress=function() return 0,25 end
down(3) select() snapshot(23)
down(1) snapshot(24)
driver.rides,driver.best,driver.meters=150,12,340000
key(38) snapshot(25)
stats.now,stats.progress=savedStats,originalProgress
Screen.back() down(1) select()
local previousHistory=C.history
C.history=function() return {"Wanted level / 60s","Wanted level / 60s"} end
snapshot(26)
C.history=previousHistory
local helpers=require("vise_helpers")
local oldWanted=helpers.get_wanted_level
helpers.get_wanted_level=function() return true,2 end
assert(C.poll(true,true)=="wanted")
snapshot(27)
helpers.get_wanted_level=function() return true,0 end
assert(C.poll(true,true)=="cooldown")
snapshot(28)
C.suspend("Vehicle destroyed")
snapshot(29)
down(1) snapshot(30)
helpers.get_wanted_level=oldWanted
Screen.back() down(1) select()
snapshot(33)
key(40) key(40) select() select()
check(require("rydeme/career/profiles").dev(),"developer screen rendered")
local menu=phoneDraw.menu
if toolsCapture or landingCapture or not capture then
    local P=require("rydeme/career/profiles")
    if missingMenu then
        -- Reject both optional atlases, retaining the base glyphs and brand.
        local load=vise.gameui.picture_load
        vise.gameui.picture_load=function(path,name)
            if name=="rdyeme_menu" then error("menu unavailable") end
            return load(path,name)
        end
        local missing=loaders["rydeme/ui/phone"]()
        missing.load()
        assert(missing.ready())
        phoneDraw.menu=missing.menu
        vise.gameui.picture_load=load
    end
    if landingCapture or not capture then
        local pending,reason=false,nil
        Screen.bindDispatch(function() return reason end,function() return pending end)
        snapshot(77)
        down(1) snapshot(78)
        key("DPAD_DOWN") snapshot(79)
        down(1) snapshot(80)
        select() snapshot(81)
        Screen.back() key(38) key(38) key(38)
        pending=true
        Screen.show(true,true) snapshot(82)
        pending=false
        snapshot(83)
        select() snapshot(84)
        key(38) snapshot(85)
        Screen.back()
        down(3) snapshot(86)
        select() snapshot(87)
        Screen.back() key(38) key(38) key(38)
        Screen.show(true,false)
        local text=require("rydeme/ui/text")
        local cjk=text.cjk
        local get=text.get
        text.get=function(label) return if label==text.DRIVER_SEAT then "请坐到驾驶座上" else get(label) end
        for i,why in {"Lose your wanted level","Wanted status unavailable","Mission in progress",
            "Get in the driver seat","No accessible free seat","Véhicule non éligible","请坐到驾驶座上"} do
            reason=why
            if i==7 then text.cjk=function() return "sc" end end
            U.clock+=1
            snapshot(87+i)
        end
        text.cjk=cjk
        text.get=get
        reason="This vehicle has no accessible seats for the selected group size"
        U.clock+=1 snapshot(109)
        local services=require("rydeme/economy/services")
        services.active={point={name="Fuel"}}
        snapshot(95)
        services.active=nil
        reason=nil
        local old=stats.now
        stats.now=table.clone(old)
        stats.now.reviews=0
        U.clock+=1 snapshot(96)
        for i,value in {"Silver","4.49","Pool 3P / 3D","Premium XL","Short","Normal","Off","Transport connection","Outbound","Instant","Detailed","Unrestricted"} do
            P.choose(i,assert(table.find(P.tools[i][2],value)))
        end
        P.choose(3,11)
        P.seed(stats.now)
        stats.now.money,stats.now.rides=123456789,999999
        reason="Enable RydeLite in Ride Types"
        U.clock+=1 snapshot(97)
        down(3) snapshot(98)
        key(38) key(38) key(38)
        local ride=require("rydeme/rides/ride")
        local offers=require("rydeme/dispatch/offer")
        local peek,visible,trip=offers.peek,offers.visible,ride.trip
        local info={rideId="Saver",amount="$135",pax=1,title="Test request",pickup="Avery Pawn",near="0.7 km",destination="Ambrosia",far="4.3 km"}
        local offer={info=info}
        local active={phase="ride",ticket={name="Economy"},info=info,record={row={riders=1},arrived=true,comfort=100,damage=0,late=0}}
        Screen.show(true,true)
        offers.peek=function() return offer end
        offers.visible=function() return 23 end
        Screen.tick() Screen.back() snapshot(99)
        offers.peek,offers.visible=peek,visible
        ride.trip=function() return active end
        Screen.tick() Screen.back() snapshot(100)
        text.cjk=function() return "sc" end
        info.destination="市中心"
        snapshot(103)
        text.cjk=cjk
        info.destination="Very long city boulevard"
        snapshot(110)
        active.record.pull=true
        snapshot(101)
        ride.trip=trip
        Screen.tick()
        local paused=services.paused
        services.paused=yes snapshot(102)
        services.paused=paused
        Screen.show(true,false)
        stats.now.money,stats.now.rides=999999,99999
        P.choose(3,8)
        U.clock+=1 snapshot(104)
        down(2) snapshot(105)
        key(38) key(38)
        reason=nil
        P.defaults()
        -- Reproduce the owner's two native views and the same setup with Start focused.
        P.choose(1,5) P.choose(3,2) P.choose(8,7) P.choose(11,2)
        P.seed(stats.now)
        stats.now.money=0
        U.clock+=1
        snapshot(106)
        key(38) key(38) key(38) key(38) snapshot(107)
        key(40) key(40) key(40) key(40) down(2) snapshot(108)
        key(38) key(38)
        P.defaults()
        Screen.bindDispatch(nil,nil)
        stats.now=old
        phoneDraw.menu=menu
    end
end
if toolsCapture or not capture then
    local P=require("rydeme/career/profiles")
    down(1) select()
    snapshot(52)
    key("DPAD_RIGHT") snapshot(53)
    key(39) snapshot(54)
    key(38) select() snapshot(55)
    Screen.back() down(4) select() down(1) snapshot(56)
    Screen.back() key(39) key(39) down(1) select() snapshot(57)
    down(2) select() snapshot(58)
    down(1) select() snapshot(59)
    Screen.back() down(1) select() snapshot(60)
    Screen.back() down(1) select() snapshot(61)
    Screen.back() down(1) select() snapshot(62)
    Screen.back() down(1) select() snapshot(63)
    Screen.back() down(1) select() snapshot(64)
    Screen.back() down(1) select() snapshot(65)
    Screen.back() key(39) down(1) select() snapshot(66)
    Screen.back() down(1) select() snapshot(67)
    Screen.back() key(39) down(1) select() snapshot(68)
    Screen.back() down(1) select() snapshot(69)
    Screen.back() down(1) select() snapshot(70)
    Screen.back() down(1) select() snapshot(71)
    Screen.back() key(39) key(39)
    Screen.show(true,true) snapshot(72)
    Screen.show(true,false)
    for i,value in {"Platinum","4.49","Pool 3P / 3D","Premium XL","Short","Normal","Off","Transport connection","Outbound","Instant","Detailed","Unrestricted"} do
        P.choose(i,assert(table.find(P.tools[i][2],value)))
    end
    P.choose(3,11) -- Set the range after the mutually exclusive airport filter.
    P.seed(stats.now)
    down(1) snapshot(73)
    key(38) key(38) select() snapshot(74)
    Screen.show(true,true) snapshot(75)
    Screen.show(true,false)
    Screen.back()
    key(39) down(1) select()
    check(P.value(1)=="Platinum","no immediate membership mutation")
    Screen.show(true,true) snapshot(76)
    select()
    check(P.value(1)=="Platinum","lock cancels open sheet")
    Screen.show(true,false)
    phoneDraw.menu=menu
    P.defaults()
    P.seed(stats.now)
end
local ride=require("rydeme/rides/ride")
local originalTrip=ride.trip
local trip={phase="ride",ticket={name="Economy XL"},info={kind="Group",pax=2,rideId="Economy XL",title="RydeXL  Est. $83",
    pickup="Avery Pawn",destination="Ambrosia",near="0.7 km",far="4.3 km"},
    record={row={riders=2},arrived=true,late=0,damage=0,comfort=100,journey={status="On time",traffic=0}}}
local originalCancel=ride.cancelReason
ride.trip=function() return trip end
ride.cancelReason=function() return "Stop safely to cancel" end
snapshot(34)
do
    local offers=require("rydeme/dispatch/offer")
    local peek,visible=offers.peek,offers.visible
    local info={rideId="Saver",amount="$135",pax=3,purpose="Shopping",note="Surge 1.50x +$45",
        pickup="Avery Pawn",near="0.7 km",drops={{name="Ambrosia",km="4.3 km"},{name="Port Gellhorn",km="6.1 km"},{name="Vice Beach",km="2.5 km"}}}
    local offer={info=info}
    ride.trip=function() return nil end
    offers.peek=function() return offer end
    offers.visible=function() return 23 end
    snapshot(48)
    info.via,info.via3,info.leg,info.leg3="Leonida Keys","Ocean Beach","1.2 km","3.4 km"
    snapshot(49)
    if not capture then
        info.test=true
        info.note="TEST / No payout / Surge 1.50x +$45 / Distance up to +$12 / Stop +30s"
        snapshot(50)
        offer.info={rideId="Economy",amount="$43",pax=1,pickup="Vice Beach Hotel",near="1.2 km",
            destination="Little Haiti",far="4.8 km"}
        offers.visible=function() return 2 end
        snapshot(51)
    end
    offers.peek,offers.visible=peek,visible
end
ride.trip,ride.cancelReason=originalTrip,originalCancel
-- Same width for both renderers. Only the original exact run can opt in.
local function verifyLabel(text,face,size,align,group,expected)
    count=0
    local advance=phoneDraw.line(300,300,text,face,size,{100,90,80},0.5,align,group)
    check(count==expected and advance==phoneDraw.width(text,face,size),"label path "..text)
end
verifyLabel("Home","semibold",23,"center","tabs",if noLabels then 4 else 1)
verifyLabel("Home","semibold",23,"center",nil,4)
verifyLabel("Home","bold",23,"center","tabs",4)
verifyLabel("Home","semibold",22,"center","tabs",4)
verifyLabel("Home","semibold",23,"left","tabs",4)
verifyLabel("Café","semibold",23,"center","tabs",4)
phoneDraw.language("sc")
verifyLabel("中Home","semibold",23,"center","tabs",5)
phoneDraw.language(nil)
local brand=require("rydeme/core/config").rideName
for id,words in {Moto="RydeBike",Saver="RydeLite",Economy="RydeGo",Comfort="RydeGo",["Economy XL"]="RydeXL",
    Premium="RydePlus",["Premium XL"]="RydePlus XL",Executive="RydeBlack",Shared="RydePool"} do
    check(brand(id)==words,"service ID and display name")
    local ink=if noLabels then #words:gsub(" ","") else 1
    verifyLabel(words,"semibold",28,"left","rideType",ink)
    verifyLabel(words,"semibold",29,"left","request",ink)
    verifyLabel(words,"semibold",26,"left","history",ink)
    verifyLabel(words,"bold",19,"left","offer",ink)
end
verifyLabel(brand("Custom"),"bold",19,"left","offer",6)
verifyLabel("RydeLite  /  RydePool","semibold",26,"left","history",17)
-- The locale atlas loads only on demand.
local lang=next(require("rydeme/ui/cjk").languages)
phoneDraw.language(lang)
check(paths.rdyeme_cjk=="rydeme/media/rdyeme_cjk.png","localized atlas loaded")
phoneDraw.language(nil)
-- If the host rejects the full-resolution mark, retain the atlas fallback.
local fallback=false
vise.gameui.picture_load=function(_,name) if name~="rdyeme_mark" then return name end end
vise.native.call=function(_,_,key,_,_,_,_,_,_,_,_,_,_,u,v)
    fallback=key=="rdyeme_ui" and u==704/1024 and v==340/1024
end
local oldDraw=loaders["rydeme/ui/phone"]()
oldDraw.load()
oldDraw.drawing("mark",0,0,40,40,{255,255,255})
check(fallback,"old atlas available if new mark fails")
print("Phone sprite checks",checks,"peak",peak)
