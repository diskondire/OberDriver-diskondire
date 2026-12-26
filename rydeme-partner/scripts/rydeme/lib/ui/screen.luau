--!strict
-- Native phone surface. The borrowed Settings page supplies navigation events.
local Pump=require("rydeme/economy/pump")
local Profiles=require("rydeme/career/profiles")
local Career=require("rydeme/career/career")
local Services = require("rydeme/economy/services")
local Demand = require("rydeme/dispatch/demand")
local H = require("vise_helpers")
local Text = require("rydeme/ui/text")
local Cabs = require("rydeme/vehicles/cabs")
local Tiers = require("rydeme/dispatch/tiers")
local Stats = require("rydeme/storage/stats")
local Phone = require("rydeme/ui/phone")
local U = require("rydeme/core/util")

local Ride = require("rydeme/rides/ride")
local Offer = require("rydeme/dispatch/offer")
local Config = require("rydeme/core/config")
local M = {}

local SPLASH, FADE = 2.35, 0.15
local firstLaunch=true

-- The phone's display takes these as linear light and shows them far brighter: 1 as about 13, 3 as 28, 100 as 168.
local TYPE_ART={158,158,158}
local TYPE_TEXT,TYPE_MUTED={163,155,177},{82,76,106}
local TYPE_GREEN,TYPE_FOCUS,TYPE_PURPLE={43,135,90},{162,30,93},{86,20,160}
local BG = { 1, 1, 2 }
local CARD = { 2, 2, 4 }
local PILL = { 7, 5, 12 }
local WHITE = { 244, 235, 255 }
local SELECTED = { 65, 13, 132 }
local FOCUS = { 255, 54, 154 }
local GREY = { 125, 115, 154 }
local GREEN = { 66, 208, 138 }
local PINK = { 255, 5, 76 }
local PURPLE = { 137, 32, 255 }
local GOLD = { 255, 151, 30 }
local RED = { 255, 53, 57 }
type View = { open: boolean, opened_at: number, online: boolean }
local view: View = { open = false, opened_at = 0, online = false }

function M.available(): boolean
    return Phone.ready()
end

local cursor = 0
local Journal = require("rydeme/notifications/journal")
local Pref = require("rydeme/storage/preferences")
local pages={"Home","Ride Types","Activity","Career"}
local page=1
local submenu=false
local settingsOpen=false
local systemOpen=false
local pluginVersion="Unknown"
if (vise :: any).version then
    local ok,v=pcall((vise :: any).version)
    if ok and type(v)=="table" and type(v.version)=="string" then pluginVersion=v.version end
end
local Help=require("rydeme/ui/help")
local updatesOpen=false
local BODY,UPDATES,SETTINGS=0,1,2
local navFocus=BODY
local pendingDriver=1
local safetyHome,safetyLog=false,false
local achievementsOpen=false
local settingIndex=1
local configRow=0
local restoring=false
local bookingOpen=false
local bookingRow=0
local bookingDialog=""
local welcome=true
local GUIDE_KEY="rdyeme_guide_v1"
local readGuide,guideValue=pcall(vise.storage.get,GUIDE_KEY)
local guidePending=not readGuide or type(guideValue)~="table" or guideValue.seen~=true
local firstGuide,skipGuide,confirmSkip=false,false,false
local function startDriver()
    welcome=false
    firstGuide=guidePending and not Profiles.dev()
    skipGuide,confirmSkip=false,false
end
local nearby:any={}
local atPump=false
local function checkPump()
    local cab=Ride.serviceCab()
    atPump=cab~=nil and (Pump.at(cab) or (nearby.Fuel~=nil and nearby.Fuel.meters<=Config.stops.radius))
    if atPump and cursor==2 then cursor=1 end
end
local mode,focus,notice="slots",1,""
local function profilePage(name:string,i:number?)
    mode,focus,notice=name,i or 1,""
    if name=="slots" then pendingDriver=Profiles.id end
end
local insights:any=nil
local inline=""
local messageUntil=0
local function feedback(text:string)
    inline,messageUntil=text,U.clock+2.5
end
local history = false
local detailMode=1
local PAGE_SIZE=3
local listRows: any={}
local newest=0
local fromList=false
local index = 0
local function loadList()
    listRows={}
    newest=Journal.count-math.floor((Journal.count-index)/PAGE_SIZE)*PAGE_SIZE
    for n=newest,math.max(1,newest-PAGE_SIZE+1),-1 do
        local row=Journal.read(n)
        if row then listRows[n]=row end
    end
end

local receipt: any = nil
local profile: any = nil
local checkedAt = -1
local lastVehicle: string? = nil
local nextPress = 0
local confirm, second = false, false
local confirmPhase = ""
local cancellation:any=nil
local shown: any = nil
local rendered = false

-- UI events arrive before the next draw. Only the last fully painted choice
-- on this phone, driver and save can authorize a destructive Select.
type Consent = {
    action:string, driver:number, epoch:number, revision:number, generation:number,
    binding:number, first:boolean, painted:boolean, armed:boolean,
}
local Guard={pending=nil :: Consent?,shiftUntil=0,actionFrame=false}

local Benefits:any={active=false}
local Dev={
    vans=require("rydeme/vans/control"),vanOpen=false,vanRow=1,vanArmed=false,
    tab=0,review=false,sheet=-1,choice=1,
    homeReturn=0,stopping=false,stopYes=false,probeAt=0,
    restriction=nil :: string?,probe=nil :: (() -> string?)?,pendingStart=nil :: (() -> boolean)?,
}
function M.bindDispatch(reason:(() -> string?)?,pending:(() -> boolean)?)
    Dev.probe,Dev.pendingStart=reason,pending
end

function Guard.invalidate()
    Guard.pending=nil
    restoring=false
    if mode=="reset" or mode=="delete" then focus=1 end
    if Dev.sheet==13 then Dev.choice=2 end
end

function Guard.phoneOpen():boolean
    local api=(vise :: any).gameui
    local phone=api and api.phone
    if not phone or not phone.is_open then return false end
    local ok,open=pcall(phone.is_open)
    return ok and open==true
end

function Guard.binding(afterPaint:boolean):number?
    if not Guard.phoneOpen() then return nil end
    if afterPaint then return Phone.binding(nil) end
    local me=H.player_ped()
    return if me then Phone.binding(me) else nil
end

function Guard.valid(c:Consent,afterPaint:boolean):boolean
    -- Check the durable claim and journal at both edges, not on every idle
    -- dialog frame. A trip, offer, changed save or lost display disarms it.
    return view.open and rendered and not view.online and not Ride.busy() and not Offer.pending()
        and not Services.active and not U.paused() and c.driver==Profiles.id and c.epoch==Profiles.epoch
        and c.revision==Profiles.revision(c.driver) and c.generation==Stats.generation()
        and Guard.binding(afterPaint)==c.binding and Stats.current(c.generation)
        and ((afterPaint and not c.first) or not Stats.blocked())
end

function Guard.begin(action:string)
    Guard.pending=nil
    local gen=Stats.generation()
    local bound=if rendered then Guard.binding(false) else nil
    if gen==nil or bound==nil then return end
    Guard.pending={action=action,driver=Profiles.id,epoch=Profiles.epoch,revision=Profiles.revision(Profiles.id),
        generation=gen,binding=bound,first=true,painted=false,armed=false}
end

function Guard.markChoice(action:string,a:number)
    local c=Guard.pending
    if c and c.action==action and a>=1 then c.painted=true end
end

function Guard.consume(action:string):boolean
    local c=Guard.pending
    Guard.pending=nil
    if c and c.action==action and c.armed and Guard.valid(c,false) then return true end
    Guard.invalidate()
    return false
end

local function switchPage(n: number)
    Dev.vanOpen,Dev.vanArmed=false,false
    Benefits.active=false
    Guard.pending=nil
    Dev.homeReturn,Dev.stopping,Dev.stopYes=0,false,false
    Dev.restriction,Dev.probeAt=nil,0
    safetyHome,safetyLog,achievementsOpen=false,false,false
    bookingRow,bookingDialog=0,""
    systemOpen=false
    settingsOpen,bookingOpen=false,false
    Help.close()
    configRow,restoring=0,false
    updatesOpen,navFocus=false,BODY
    profilePage("slots")
    Dev.tab,Dev.review,Dev.sheet,Dev.choice=0,false,-1,1
    submenu=false
    messageUntil=0
    page=(n-1)%#pages+1
    if page==1 and Profiles.dev() then focus=2 end
    if page==3 then
        index=Journal.count
        loadList()
    end
    cursor=1
    history,confirm,second=false,false,false
    nextPress=math.max(nextPress,U.clock+0.15)
end

local function refresh(force: boolean)
    if not force and U.clock < checkedAt then return end
    checkedAt = U.clock + 0.75
    local ped = H.player_ped()
    local veh = if ped then H.current_vehicle(ped) else nil
    local v: any = if veh then Cabs.inspect(veh) else { reason = "Get in the driver seat" }
    if veh and ped then
        local ok, driver = U.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", veh, -1)
        if not ok or driver ~= ped then v.reason = "Get in the driver seat" end
    end
    if veh then v.condition,v.body,v.engine = require("rydeme/driving/condition").inspect(veh) end
    profile = Tiers.classify(v)
    profile.condition,profile.body,profile.engine = v.condition,v.body,v.engine
    if veh ~= lastVehicle or force then
        U.log(string.format("dashboard %s %s %s", tostring(v.model), profile.name, profile.reason or profile.rank))
    end
    lastVehicle = veh
end

function M.show(open: boolean, online: boolean)
    if open and not view.open then
        Guard.shiftUntil,Guard.actionFrame=0,false
        history = false
        view.opened_at = if firstLaunch then U.clock else U.clock-SPLASH-FADE
        firstLaunch=false
        switchPage(1)
        if Dev.vans.active() and Profiles.dev() then
            welcome=false
            Dev.vanOpen,Dev.vanRow=true,1
        elseif Pref.values.chooseEveryOpen and not online and not Ride.busy() and not Offer.pending() and not Services.active then
            welcome=true
        end
        if not welcome then firstGuide=guidePending and not Profiles.dev() and not online end
        if welcome and not online then
            switchPage(4)
            cursor,submenu=3,true
            focus,pendingDriver=Profiles.id,Profiles.id
        end
        shown, confirm, second, rendered = nil, false, false, false
        nextPress = math.max(nextPress,view.opened_at + SPLASH)
        refresh(true)
    end
    if not open or online~=view.online then
        if Dev.vanOpen then Dev.vans.close() Dev.vanOpen=false Dev.vanArmed=false end
        Benefits.active=false
        Guard.invalidate()
        Dev.stopping,Dev.stopYes=false,false
        Dev.restriction,Dev.probeAt=nil,0
    end
    view.open, view.online = open, online
end

-- The phone's own line with the clock shows on its home screen only: the surface is ours from edge to edge.
local LEFT, RIGHT = 40, 650

local function label(x: number, y: number, words: string, size: number, width: number, color: Phone.Colour, a: number, group: string?)
    Phone.line(x, y, words, "semibold", Phone.fit(words, "semibold", size, width), color, a, nil, group)
end
local function right(y:number,words:string,size:number,width:number,color:Phone.Colour,a:number)
    Phone.line(RIGHT-22,y,words,"medium",Phone.fit(words,"medium",size,width),color,a,"right")
end
local function glyph(name:string,cx:number,cy:number,size:number,c:Phone.Colour,a:number)
    Phone.menu(name,cx-size/2,cy-size/2,size,size,c,a)
end
local function panel(y:number,h:number,style:string,a:number)
    if not Phone.menu(style,LEFT,y,610,h,nil,a) then
        local active=style=="primary" or style=="selected"
        Phone.round_rect(LEFT,y,610,h,21,if active then SELECTED else CARD,a)
        if active then Phone.rect(LEFT+7,y+h/4,5,h/2,PINK,a) end
    end
end
local function splash(a: number)
    Phone.menu("sunset",0,0,690,1206,nil,a)
    local mid=Phone.W/2
    label(48,72,"YOUR CITY. YOUR SHIFT.",21,570,GREY,a)
    glyph("settings",614,72,37,WHITE,a)
    if not Phone.menu("logo",150,231,390,390,nil,a) then
        Phone.drawing("mark",mid-149,228,298,298,WHITE,a)
        Phone.line(mid,579,Text.TITLE,"bold",50,WHITE,a,"center")
    end
    Phone.line(mid,675,if Pref.values.humour then "Going places. At your expense." else "Ready for the road ahead.","medium",26,WHITE,a,"center")
    glyph("checkCircle",193,954,29,WHITE,a)
    Phone.line(366,954,"Ready for your next shift","medium",24,WHITE,a,"center")
    panel(997,86,"primary",a)
    Phone.line(mid,1040,"Choose driver","semibold",28,WHITE,a,"center")
    Phone.line(mid,1140,"v"..Config.version,"medium",21,GREY,a,"center")
end

local navIcons={"home","car","activity","career"}
local function tabs(a: number)
    local top=1118
    Phone.rect(0,top,690,1206-top,CARD,a)
    Phone.rect(0,top,690,2,PILL,a)
    for i,name in pages do
        local x=math.floor(20+162.5*(i-0.5)+0.5)
        local color=if i==page then PURPLE else GREY
        if i==page then Phone.round_rect(x-51,top,102,5,2,PURPLE,a) end
        glyph(navIcons[i],x,top+30,38,color,a)
        Phone.line(x,1183,name,"semibold",Phone.fit(name,"semibold",23,150),color,a,"center","tabs")
        if i==1 and shown and not bookingOpen then Phone.circle(x+22,top+21,6,PINK,a) end
    end
end

-- first is the top visible item, in display order. Keep long logs easy to see.
local function scrollbar(first:number,visible:number,total:number,a:number,accent:any?)
    if total<=visible then return end
    local track=761
    local thumb=math.max(40,math.floor(track*visible/total))
    local progress=math.clamp((first-1)/(total-visible),0,1)
    local offset=math.floor((track-thumb)*progress+0.5)
    Phone.round_rect(669,289,12,track,6,PILL,a)
    Phone.round_rect(669,289+offset,12,thumb,6,accent or FOCUS,a)
end

-- Keep the storage and policy indices independent of their display order.
local settingsOrder={11,10,-1,0,8,5,1,2,3,4,6,7,9,-3}
local section: {[number]:string}={[1]="General",[5]="Notifications",[8]="Gameplay"}
local function configurationCount()
    return #Pref.items-11+1
end
local function settings(a: number)
    if systemOpen then
        label(LEFT,165,"System Information",38,610,WHITE,a)
        local rows={"RydeME Partner v"..Config.version,"VISE bundle / game: Unknown",
            "Luau plugin: "..pluginVersion,"Profiles: "..Stats.storageStatus(),
            "Config: "..Pref.status,"Last reload: "..Pref.lastReload,
            "Updates: Offline / latest unknown","Check GitHub Releases manually"}
        for i,line in rows do label(LEFT,210+i*80,line,26,610,WHITE,a) end
        panel(930,84,"primary",a)
        Phone.line(345,972,"Reload configuration","semibold",27,WHITE,a,"center")
        label(LEFT,1060,"Requests the latest managed settings.",24,610,GREY,a)
        return
    end
    if Help.active() then Help.draw(a,label,glyph) return end
    local advanced=configRow>0
    local count=if advanced then configurationCount() else #settingsOrder
    local selected=if advanced then configRow else settingIndex
    local first=math.clamp(selected-7,1,count-9)
    label(LEFT,165,if advanced then "Configuration" else "Settings",39,610,WHITE,a)
    right(165,"v"..Config.version,21,215,GREY,a)
    local y=190
    local hint=""
    for i=first,first+9 do
        local id=if advanced then (if i==count then -2 else i+11) else settingsOrder[i]
        local item=Pref.items[id]
        local title=if id==-3 then "System Information" elseif id==-1 then "Help Centre" elseif id==0 then "Configuration" elseif id==-2 then "Restore defaults" else item[2]
        if not advanced and section[i] then
            y+=44
            -- Center the heading between row centers 44 + 66 units apart.
            label(LEFT,y+11,section[i],23,610,PINK,a)
        end
        y+=if advanced then 77 else 66
        local on=i==selected
        Phone.round_rect(LEFT,y-28,610,57,14,if on then SELECTED else CARD,a)
        local x=63
        if id==-1 then glyph("help",82,y,32,WHITE,a) x=115 end
        label(x,y,title,26,340,WHITE,a)
        if item then
            local value=Pref.values[item[1]]
            local state=if item[5] then (if item[8]=="$" then "$"..value else value..item[8]) else Pref.label(item[1])
            if on and item[5] then state="<  "..state.."  >" end
            Phone.line(623,y,state,"semibold",Phone.fit(state,"semibold",25,225),if on then GREEN else WHITE,a,"right")
        elseif restoring and on then
            right(y,"Confirm",24,200,PINK,a)
            Guard.markChoice("defaults",a)
        else glyph("chevron",615,y,28,WHITE,a) end
        if on then
            hint=if id==-3 then "Versions, profiles and configuration" elseif item then item[4] elseif id==-1 then "Answers about driving with RydeME."
                elseif id==0 then "Phone display, dispatch, fares and penalties"
                elseif restoring then "Select again to reset global settings. Back cancels."
                else "Keep driver records and booking preferences"
        end
    end
    scrollbar(first,10,count,a)
    label(LEFT,1050,hint,24,610,GREEN,a)
end

local function changeSetting(direction:number)
    local id=if configRow==0 then settingsOrder[settingIndex]
        elseif configRow==configurationCount() then -2 else configRow+11
    if id==-3 then systemOpen=true return end
    if id==-1 then Help.open(false) return end
    if id==0 then configRow=1 return end
    if id==13 and Profiles.dev() then
        Journal.notify("Switch driver","Choose Lucia or Jason first",true)
        return
    end
    if (id>=14 or id==-2) and (Ride.busy() or view.online or shown) then
        Journal.notify("Go offline","Finish your shift before changing ride rules",true)
        return
    end
    if id==-2 then
        if not restoring then
            restoring=true
            Guard.begin("defaults")
            return
        end
        restoring=false
        if not Guard.consume("defaults") then return end
        id=0
    end
    if not Pref.configure(id,direction) then Journal.notify("Settings unavailable","Session only",true) end
    if not Pref.values.developer and pendingDriver==3 then pendingDriver=Profiles.id end
end

local function button(y: number, words: string, focus: boolean, danger: boolean, a: number)
    panel(y-42,84,if focus then (if danger then "selected" else "primary") else "panel",a)
    label(70,y,words,29,500,if danger then RED else WHITE,a,"preferences")
    glyph("chevron",607,y,30,if focus then WHITE else GREY,a)
end

local function services(a:number)
    label(LEFT,172,"Fuel & repair",30,610,GREEN,a)
    label(LEFT,234,"Nearest by straight-line distance",25,610,GREY,a)
    for i,kind in ipairs({"Fuel","Repair"}) do
        if i==2 and atPump then continue end
        local hit=nearby[kind]
        local y=337+175*(i-1)
        button(y,if hit then string.format("%s   /   %.1f km",kind,hit.meters/1000) else kind.." unavailable",cursor==i,false,a)
        label(LEFT+25,y+82,if hit then hit.point.name else "Get in the driver seat",26,564,GREY,a)
    end
    if atPump then label(LEFT,512,"At fuel station",29,610,GREEN,a) end
    button(684,"Requests   /   "..Services.modes[Services.mode],cursor==3,false,a)
    label(LEFT,766,if Services.mode==1 then "Smart skips long detours" elseif Services.mode==2 then "Requests resume at the stop" else "All offers allowed with limited extra time",24,610,WHITE,a)
    label(LEFT,822,if Services.active and Services.active.waiting then "Awaiting repair" elseif Services.active then "GPS   /   "..Services.active.point.name else "GPS available for each stop",25,610,GREEN,a)
    button(929,if Services.active then "End navigation" else "Return Home",cursor==4,false,a)
    label(LEFT,1027,if U.clock<messageUntil then inline else "A stop can add up to "..Config.stops.maximum.."s to pickup",24,610,GREY,a)
end

local function serviceStatus(): string
    local n = #profile.enabled
    return profile.reason or (Config.rideName(profile.rank).."   /   "..n..(if n==1 then " ride type enabled" else " ride types enabled"))
end

local function metric(i:number,y:number,art:string,words:string,value:string,a:number)
    local mid=LEFT+610*(i-0.5)/3
    if i>1 then Phone.rect(mid-102,y-24,2,82,PILL,a) end
    glyph(art,mid,y-16,32,PURPLE,a)
    Phone.line(mid,y+31,value,"semibold",Phone.fit(value,"semibold",29,184),WHITE,a,"center")
    Phone.line(mid,y+69,words,"medium",Phone.fit(words,"medium",22,189),GREY,a,"center")
end

local function timerText(seconds:number):string
    return string.format("%d:%02d",seconds//60,seconds%60)
end

local function safetySummary():string
    local state,left=Career.safety()
    if state=="wanted" then return "Wanted level active" end
    if state=="clear" then return "View safety history" end
    return Career.reason().."  /  "..timerText(left).." remaining"
end

local function availability(a:number)
    local hold=if shown then nil else Career.status()
    local action=if shown then "Open booking" elseif hold then "View suspension"
        elseif view.online then "Go offline" else "Go online"
    local paused=view.online and not shown and not hold and profile.reason~=nil
    local status=if paused then "Dispatch paused" elseif hold then "Dispatch blocked" else (if shown then (if shown==Offer.peek() then "New ride request" else "Ride in progress")
        elseif view.online then "You're Online" else "You're Offline")
    local detail=if hold then safetySummary() elseif shown then shown.info.title
        elseif paused then profile.reason
        elseif Profiles.dropRange() then Profiles.value(3).." only / No payout"
        elseif Profiles.dev() and Profiles.value(7)~="Off" then "Airport / "..Profiles.value(7).." / No payout"
        elseif Profiles.dev() and Profiles.value(8)~="Auto" then Profiles.value(8).." / No payout"
        elseif Profiles.dev() then "Simulation only. No real payouts."
        elseif not view.online then "Go online to receive rides"
        elseif Services.paused() then "Requests paused" elseif profile.reason then profile.reason
        else "Receiving ride requests"
    if cursor==1 and navFocus==BODY then Phone.round_rect(LEFT-5,248,620,166,31,FOCUS,a) end
    if hold then Phone.round_rect(LEFT,253,610,156,26,{11,4,7},a)
    else panel(253,156,if view.online or shown then "online" else "offline",a) end
    Phone.circle(109,331,39,if view.online then WHITE else {47,34,62},a)
    glyph(if shown then "route" elseif hold then "shield" else "power",109,331,46,if view.online then {4,77,50} else WHITE,a)
    label(175,293,status,31,442,if hold then RED else WHITE,a)
    label(175,336,detail,23,442,WHITE,a,if not shown and not view.online and not hold then "detail" else nil)
    local size=Phone.fit(action,"medium",22,395)
    local w=Phone.line(175,376,action,"medium",size,WHITE,a)
    glyph("chevron",192+w,376,22,WHITE,a)
end

local function badge(member:string,y:number,a:number)
    local light=member=="Gold" or member=="Platinum"
    local color=if member=="Gold" then GOLD elseif member=="Platinum" then GREY elseif member=="Bronze" then {7,4,3} else PILL
    local ink=if light then BG elseif member=="Bronze" then {175,117,82} else WHITE
    local w=Phone.width(member,"semibold",23)+76
    Phone.round_rect(RIGHT-w,y-24,w,48,12,color,a)
    glyph("crown",RIGHT-w+26,y,28,ink,a)
    label(RIGHT-w+51,y,member,23,w-63,ink,a)
end
local function dashboard(a:number)
    local n=profile.condition
    local tint=if not n then GREY elseif n>=85 then GREEN elseif n>=60 then GOLD else RED
    local health=if n then tostring(n).."% health" else "Health unavailable"
    if page==1 then
        local rides,money,seconds=Stats.today()
        local d=Demand.current()
        local h=d.hour
        local greeting=if not h then "Welcome," elseif h<5 or h>=17 then "Good evening,"
            elseif h<12 then "Good morning," else "Good afternoon,"
        label(LEFT,159,greeting,25,340,GREY,a)
        label(LEFT,209,Profiles.name(),45,369,WHITE,a)
        local member=Career.membership(Stats.now)
        badge(member,191,a)
        availability(a)
        label(LEFT,457,"Today's Earnings",26,327,GREY,a)
        local daily,weekly=Stats.progress()
        local c=Config.career
        right(457,rides.." completed",22,240,GREY,a)
        label(LEFT,526,Text.money(money),68,580,WHITE,a)
        metric(1,611,"car","Rides",tostring(rides),a)
        metric(2,611,"star","Rating",if Stats.now.reviews>0 then string.format("%.2f",Stats.now.stars/Stats.now.reviews) else "New driver",a)
        metric(3,611,"clock","Trip time",if seconds then math.floor(seconds/60).."m" else "--",a)
        panel(720,165,"panel",a)
        label(65,758,"Current vehicle",23,300,GREY,a,"detail")
        right(758,health,23,252,tint,a)
        label(65,801,profile.name,31,556,WHITE,a)
        label(65,842,serviceStatus(),23,562,if profile.reason then GREY else GREEN,a)
        if n then
            Phone.rect(65,864,558,5,PILL,a)
            Phone.rect(65,864,558*math.clamp(n/100,0,1),5,tint,a)
        end
        glyph("sun",57,932,37,GOLD,a)
        label(90,932,string.format("%s demand  %.2fx",d.level,d.rate),24,305,WHITE,a)
        right(932,d.reason,22,220,GREY,a)
        for i,title in {"Fuel & repair","Ride activity"} do
            local x=LEFT+(i-1)*313
            local active=cursor==i+1 and navFocus==BODY
            Phone.round_rect(x,979,297,78,20,if active then PURPLE else CARD,a)
            glyph(if i==1 then "fuel" else "receipt",x+41,1018,35,if active then WHITE else PURPLE,a)
            label(x+74,1018,title,24,209,WHITE,a,"action")
        end
        local hint=if U.clock<messageUntil then inline elseif navFocus==SETTINGS then "Settings"
            elseif Services.active and Services.active.waiting then "Awaiting repair"
            elseif Services.active then "GPS   /   "..Services.active.point.name
            elseif Profiles.dev() then "Close phone after generating. No real payouts."
            elseif view.online and profile.reason then profile.reason
            else string.format("Today  %d/%d  +$%d      Week  %d/%d  +$%d",daily,c.daily[1],c.daily[2],weekly,c.weekly[1],c.weekly[2])
        Phone.line(345,1090,hint,"medium",Phone.fit(hint,"medium",22,608),GREY,a,"center")
        return
    end
    -- The menu atlas is already opaque. Limit linear-light peaks only on
    -- this catalogue. Keep opacity, UVs, day/night overlay and other tabs.
    local WHITE,GREY,GREEN,FOCUS,PURPLE=TYPE_TEXT,TYPE_MUTED,TYPE_GREEN,TYPE_FOCUS,TYPE_PURPLE
    -- Match the 410px approved catalogue at the phone's native width.
    -- Retain the summary and tabs while the D-pad moves the three-card window.
    label(LEFT,174,"Ride Types",45,610,WHITE,a)
    Phone.line(LEFT,229,"Choose the types of rides you want to accept.","regular",24,GREY,a,nil,"intro")
    local count=0
    for _,row in profile.rows do if not row.why then count+=1 end end
    glyph("car",58,324,36,GREY,a)
    label(95,304,profile.name,25,385,WHITE,a)
    local available=count..(if count==1 then " ride type available" else " ride types available").." with your vehicle"
    Phone.line(95,341,available,"regular",Phone.fit(available,"regular",21,446),GREY,a)
    right(321,#profile.enabled.." enabled",21,119,GREY,a)
    Phone.rect(LEFT,380,610,2,PILL,a)
    -- Keep the absolute service index for selection. Only the viewport is paged.
    local perPage=3
    local sheet=math.floor((cursor-1)/perPage)+1
    local first=(sheet-1)*perPage+1
    for i=first,math.min(first+perPage-1,#profile.rows) do
        local row=profile.rows[i]
        local y=412+(i-first)*205
        local focused=cursor==i and navFocus==BODY
        if focused then Phone.round_rect(LEFT-6,y-6,619,192,31,FOCUS,a) end
        if not Phone.menu(if row.on then "rowOn" else "rowOff",LEFT,y,607,180,nil,a) then
            Phone.round_rect(LEFT,y,607,180,26,if row.on then SELECTED else CARD,a)
        end
        if not Phone.menu(row.name,54,y+20,190,139,TYPE_ART,a) then
            Phone.drawing("car",105,y+48,84,84,GREY,a)
        end
        label(261,y+47,Config.rideName(row.name),28,285,WHITE,a,"rideType")
        local desc=Help.descriptions[row.name] or ""
        Phone.line(261,y+90,desc,"regular",Phone.fit(desc,"regular",23,294),GREY,a)
        local state=if row.why then (if string.find(row.why,"Rating") then "Rating required" else "Vehicle required")
            elseif row.on then "Enabled" else "Available"
        local w=Phone.line(261,y+133,state,"regular",20,if row.why then GREY else GREEN,a)
        local rate=string.format(if row.name=="Saver" then "%.2f" else "%.1f",row.rate)
        local suffix=if Phone.supports("Ãƒâ€”","regular") then "Ãƒâ€” fare" else "x fare"
        Phone.line(274+w,y+133,rate..suffix,"regular",20,GREY,a)
        if row.why then
            if not Phone.menu("lock",578,y+72,35,35,GREY,a) then label(564,y+90,"Lock",22,65,GREY,a) end
        else
            Phone.round_rect(574,y+68,44,44,11,if row.on then PURPLE else GREY,a)
            if row.on then
                if not Phone.menu("check",577,y+71,38,38,WHITE,a) then Phone.circle(596,y+90,10,WHITE,a) end
            else Phone.round_rect(576,y+70,40,40,9,CARD,a) end
        end
    end
    local total=#profile.rows
    scrollbar(sheet,1,math.ceil(total/perPage),a,FOCUS)
    if navFocus==BODY then
        local edge=if cursor==1 then "Top" elseif cursor==total then "End" else "Ride Types"
        Phone.line(345,1083,edge.."   /   "..cursor.." of "..total,"semibold",22,FOCUS,a,"center")
    end
    local selected=profile.rows[cursor]
    local hint=if U.clock<messageUntil then inline elseif Offer.pending() then "Respond on Home first"
        elseif selected and selected.why then selected.why else "Changes apply to future requests"
    Phone.line(345,1042,hint,"medium",Phone.fit(hint,"medium",22,606),GREY,a,"center")
end

local careerOrder={1,4,5,6,7,2,3,8}
local benefits={
    "Your starting membership","Fewer RydePool bookings","More choice over your bookings",
    "Preference for higher-rate ride types","The highest career milestone",
}
-- Linear-light colours for the native phone surface.
local LILAC,PLUM,INK,MINT={124,73,232},{25,12,46},{5,4,9},{4,19,14}
local function heading(title,section,a,back)
    if back then glyph("back",59,179,34,LILAC,a) end
    label(if back then 94 else LEFT,179,title,39,420,WHITE,a)
    right(179,section,22,132,GREY,a)
end
-- Read-only view stack shared by Career and the simulated Driver tab.
-- row = 1 for comparison, 2..10 for the individual benefits.
function Benefits.open(shortcut:number?)
    if Offer.pending() then
        switchPage(1)
        bookingOpen=true
        return
    end
    Benefits.active=true
    Benefits.epoch, Benefits.generation=Profiles.epoch,Stats.generation()
    Benefits.row, Benefits.detail=1,shortcut
    Benefits.shortcut=shortcut~=nil
    Benefits.compare,Benefits.tier,Benefits.inspect=false,1,false
end
function Benefits.back()
    if Benefits.inspect then Benefits.inspect=false
    elseif Benefits.compare then Benefits.compare=false
    elseif Benefits.detail and not Benefits.shortcut then Benefits.detail=nil
    else Benefits.active=false end
end
function Benefits.choose()
    if Benefits.inspect then Benefits.back()
    elseif Benefits.compare then Benefits.inspect=true
    elseif Benefits.detail or Benefits.row==1 then Benefits.compare=true
    else Benefits.detail=Benefits.row-1 end
end
function Benefits.move(d:number)
    if Benefits.inspect then return end
    if Benefits.compare then Benefits.tier=math.clamp(Benefits.tier+d,1,#Config.career.levels)
    elseif Benefits.shortcut then Benefits.detail=math.clamp(Benefits.detail+d,2,3)
    elseif not Benefits.detail then Benefits.row=math.clamp(Benefits.row+d,1,10) end
end

Benefits.names={"Protected cancellations","Pickup grace","Dispatch priority","Booking preferences",
    "After wanted clearance","Higher-value dispatch","Protected decline","Saved presets","Preferred purpose"}
Benefits.icons={"shield","clock","trend","settings","clock","trend","shield","settings","star"}
Benefits.colors={{224,116,62},{157,174,210},GOLD,{144,98,245},{86,159,233}}
function Benefits.level(i:number)
    return Career.benefits({rides=Config.career.levels[i][2]})
end
function Benefits.hold(t)
    local base=Config.career.cooldown
    return if base<=0 then 0 else math.max(15,math.ceil(base*(100-t.holdPercent)/100))
end
function Benefits.wait(t)
    return math.max(0,Config.dispatch.standardDelay-t.discount)
end

function Benefits.rowCard(y,h,on,icon,title,sub,color,badge,a)
    if on then
        Phone.round_rect(LEFT,y,610,h,20,PINK,a)
        Phone.round_rect(42,y+2,606,h-4,19,PLUM,a)
    elseif not Phone.menu("rowOff",LEFT,y,610,h,{20,22,32},a) then
        Phone.rect(LEFT,y,610,h,INK,a)
    end
    local mid=y+h/2
    local x=if icon then 114 else 65
    if icon then glyph(icon,79,mid,36,LILAC,a) end
    local w=(if badge then 477 else 586)-x
    label(x,if sub then mid-18 else mid,title,26,w,WHITE,a)
    if sub then label(x,mid+19,sub,22,w,color,a) end
    if badge then
        Phone.round_rect(482,mid-22,112,44,14,PILL,a)
        Phone.line(538,mid,badge,"semibold",Phone.fit(badge,"semibold",20,102),color,a,"center")
    end
    glyph("chevron",617,mid,25,GREY,a)
end

function Benefits.draw(a:number)
    local s=Stats.now
    local t=Career.benefits(s)
    local dev=Profiles.dev()
    local b=Benefits
    local title=if b.inspect then "Tier benefits" elseif b.compare then "Compare tiers"
        elseif b.detail then "Benefit details" elseif dev then "Preview Benefits" else "Perks & Rewards"
    label(LEFT,149,title,40,462,WHITE,a)
    Phone.round_rect(535,119,115,60,13,INK,a)
    glyph("back",557,149,24,LILAC,a)
    label(575,149,"Back",23,67,WHITE,a)
    local y=202
    if dev then
        glyph("code",58,211,29,LILAC,a)
        label(83,211,"Simulation only  /  Read-only",22,552,WHITE,a)
        y=245
    end

    local function boxHeight(lines) return 81+40*#lines end
    local function box(name,lines)
        local h=boxHeight(lines)
        if not Phone.menu("rowOff",LEFT,y,610,h,{20,22,32},a) then Phone.rect(LEFT,y,610,h,INK,a) end
        label(68,y+40,name,26,554,WHITE,a)
        for i,line in lines do label(68,y+46+40*i,line,22,554,GREY,a) end
        y+=h+20
    end
    local function hero(k,inspect)
        local tone=b.colors[k.index]
        local locked=k.index>t.index
        local status=if locked then "Locked" elseif k.index<t.index then "Unlocked"
            elseif dev then "Simulated tier" else "Your membership"
        Phone.round_rect(LEFT,y,610,if inspect then 164 else 220,29,{6,4,10},a)
        glyph("crown",94,y+54,46,tone,a)
        label(132,y+54,k.name,42,255,tone,a)
        right(y+54,string.upper(status),20,229,tone,a)
        if inspect then
            label(70,y+115,k.minimum.." bookings",25,248,WHITE,a)
            right(y+115,if locked then (k.minimum-s.rides).." to unlock" elseif k.index==t.index then "Current tier" else "Included",24,270,WHITE,a)
            y+=184
            return
        end
        label(70,y+110,s.rides.." completed",23,246,WHITE,a)
        right(y+110,if t.nextName then (t.nextMinimum-s.rides).." to "..t.nextName else "Top tier",24,280,WHITE,a)
        Phone.round_rect(70,y+143,550,10,5,PILL,a)
        local w=550*(if t.nextMinimum then s.rides/t.nextMinimum else 1)
        if w>0 then Phone.round_rect(70,y+143,w,math.min(w,10),math.min(w/2,5),tone,a) end
        local priority=Stats.dispatch()
        local rating=if s.reviews>0 then string.format("%.2f rating",s.stars/s.reviews) else "No reviews"
        local override=if dev and Profiles.value(1)~=t.name then "  /  "..Profiles.value(1).." override" else ""
        label(70,y+184,rating.."  /  "..priority:gsub(" Priority","")..override,21,550,GREY,a)
        y+=240
    end
    if b.inspect then
        local k=b.level(b.tier)
        hero(k,true)
        local included={
            {"Group preferences and full Pool frequency."},
            {"Reduced or Normal Pool frequency."},
            {"Pool Off and Any, Short or Long trips."},
            {"Higher of two eligible service rates.","1.4x selected purposes at a 7 km planning cap."},
            {"One protected decline per day and two presets.","One optional purpose at 2x with a 7 km cap."},
        }
        local lines=included[k.index]
        if k.index>1 then table.insert(lines,"Includes earlier unlocks.") end
        box("Included benefits",lines)
        box("Limits and timing",{
            "Daily / weekly protection     "..k.daily.." / "..k.weekly,
            "Standard extra wait     "..b.wait(k).." s",
            "Post-wanted hold     "..b.hold(k).." s",
            "Qualifying grace     "..Config.pickup.grace.." s"})
        b.rowCard(y,78,true,"crown","All memberships",nil,nil,nil,a)
        return
    end
    if b.compare then
        for i in Config.career.levels do
            local k=b.level(i)
            local locked=i>t.index
            b.rowCard(y,125,b.tier==i,if locked then "lock" else "crown",k.name,k.minimum.." completed bookings",
                if locked then GREY else GREEN,if locked then "Locked" elseif i==t.index then "Current" else "Included",a)
            y+=142
        end
        label(LEFT,y+28,"Select a tier to inspect its benefits.",23,605,GREY,a)
        label(LEFT,y+71,"Your membership stays the same.",23,605,GREY,a)
        return
    end

    -- Never use a tier capacity as the remaining balance.
    local balance=if t.daily>0 and Stats.allowances and (not b.detail or b.detail==1 or b.detail==7) then Stats.allowances() else nil
    local priority,wait=Stats.dispatch()
    local grace=Journal.grace(s.stars,s.reviews)
    local minimum=string.format("%.2f",Config.pickup.minimumRating)
    local function status(i)
        local unlock=if i==1 then 2 elseif i==6 then 4 elseif i>=7 then 5 else 1
        if unlock>t.index then
            local k=b.level(unlock)
            return k.name.."  /  "..k.minimum.." completed bookings",GREY,"lock"
        end
        if i==1 then
            if not balance then return "Balance unavailable",GREY,"shield" end
            if balance.weekly==0 then return "Weekly limit reached",GOLD,"shield","Limit" end
            if balance.daily==0 then return "0 today  /  Resets at midnight",GOLD,"shield","Limit" end
            return balance.daily.." today  /  "..balance.weekly.." this week",GREEN,"shield","Active"
        elseif i==2 then
            if grace==0 then
                return if s.reviews==0 then "Requires a review and a "..minimum.." rating" else "Requires a "..minimum.." rating",GREY,"lock"
            end
            return grace.." extra seconds per pickup",GREEN
        elseif i==3 then
            return priority:gsub(" Priority","").."  /  "..(if wait>0 then "+"..wait.." s extra wait" else "No extra wait"),GREEN
        elseif i==4 then
            return if t.lengthChoice then "Group, Pool and trip length" elseif t.reducedPool then "Group and Pool frequency" else "Group controls",GREEN
        elseif i==5 then return b.hold(t).." s hold  /  "..t.holdPercent.."% reduction",GREEN
        elseif i==6 then return "Best of two eligible draws",GREEN
        elseif i==7 then
            if not balance then return "Balance unavailable",GREY end
            return balance.declines.." today  /  Resets at midnight",if balance.declines==0 then GOLD else GREEN
        elseif i==8 then return t.presets.." dispatch preference slots",GREEN
        elseif Pref.preferredPurpose then return "Optional  /  "..Pref.preferredPurpose(s),GREEN
        else return "Preference unavailable",GREY end
    end
    if not b.detail then
        hero(t,false)
        b.rowCard(y,76,b.row==1,nil,"Compare memberships",nil,nil,nil,a)
        label(LEFT,y+125,if dev then "Simulated benefits" else "Your benefits",27,593,WHITE,a)
        y+=161
        local first=math.max(1,b.row-4)
        local step=if dev then 105 else 120
        for i=first,first+3 do
            local text,color,icon,badge=status(i)
            b.rowCard(y,step-10,b.row==i+1,icon or b.icons[i],b.names[i],text,color,badge,a)
            y+=step
        end
        scrollbar(first,4,#b.names,a,PINK)
        if dev then right(1080,"No real game money",20,550,GREEN,a) end
        return
    end
    local id=b.detail
    label(LEFT,y+21,b.names[id],31,598,WHITE,a)
    y+=67
    local sub=status(id)
    if id==1 then
        -- Submit the complete focus control before the text-heavy cards.
        -- The cards do not overlap it. Use the same height calculation as box.
        local title,lines
        if t.daily==0 then
            title,lines="Unlock at Silver",{"Complete "..b.level(2).minimum.." bookings."}
        elseif not balance then
            title,lines="Balance unavailable",{"Protection paused until usage is verified."}
        else
            title=if balance.weekly==0 then "Weekly limit reached" elseif balance.daily==0 then "Daily limit reached" else "Remaining protection"
            lines={"Today    "..balance.daily.." / "..t.daily.."      This week    "..balance.weekly.." / "..t.weekly,
                "Daily reset    Midnight","Weekly reset    Monday 00:00"}
        end
        local eligible={"Before arrival, deadline, boarding or meter start.",
            "Uses 1 daily + 1 weekly. No review.","No count or pay. Streak ends."}
        local exhausted={"Counts. No charge. Streak ends.",
            tostring(Stats.cancelStars(false)).." stars before boarding / "..Stats.cancelStars(true).." after"}
        local buttonY=y+boxHeight(lines)+boxHeight(eligible)+boxHeight(exhausted)+60
        b.rowCard(buttonY,78,true,"crown","Compare memberships",nil,nil,nil,a)
        box(title,lines)
        box("Before pickup",eligible)
        box("At either limit",exhausted)
        return
    elseif id==2 then
        box("Grace period",{sub,"One review and a rounded rating of at least "..minimum,"give "..Config.pickup.grace.." extra seconds at every tier.","Current rating    "..Stats.rating()})
    elseif id==3 then
        local d=Config.dispatch
        box("Rating and wait",{sub,"Demand sets the base wait.",
            string.format("After %d reviews, High starts at %.2f and",d.minimumReviews,d.priority),
            string.format("Standard at %.2f. Low adds %d seconds.",d.standard,d.lowDelay),
            "Your Standard delay    +"..b.wait(t).." s"})
    elseif id==4 then
        box("Available choices",{sub,"Group controls are available to everyone.","Silver unlocks Reduced or Normal Pool.","Gold unlocks Pool Off and trip length."})
        box("Service access",{"Vehicle, rating and seat requirements still apply.","Preferences affect future offers."})
    elseif id==5 then
        box("Post-wanted hold",{sub,"Timing starts after confirmed clearance.","Active or unknown stars block dispatch.","Longer safety penalties still apply."})
    elseif id==6 then
        box(sub,{"Keep the higher rate of two eligible draws.","At a planning cap of at least 7 km, Airport","transfer, Hospitality and Business receive","1.4x ordinary weight. Fares stay unchanged."})
    elseif id==7 then
        box(sub,{"On a live offer, preserve a positive streak","once per game day. The usual wait applies.","No extra streak step, earnings or progress.","Separate from cancellation protection."})
    elseif id==8 then
        box(sub,{"Each normal driver has two slots.","Eligibility is checked on recall.","Existing preferences survive upgrades."})
    else
        box(sub,{"At a planning cap of at least 7 km, give one","purpose 2x ordinary weight. This replaces","its 1.4x boost. Other boosts stay in place.","No earnings multiplier."})
        box("Options",{"None, Airport transfer, Hospitality, Nightlife,","Business, Shopping, Residential commute,","Transport connection or Leisure."})
    end
    b.rowCard(y,78,true,"crown","Compare memberships",nil,nil,nil,a)
end

local function introduction(a:number)
    label(LEFT,171,"Getting started",43,610,WHITE,a)
    local rows={
        {"home","Set up your shift","Go online from Home to receive requests.","Driver updates show your latest status."},
        {"car","Choose ride types","A check mark shows an enabled ride type.","Drive an eligible vehicle with an accessible free seat."},
        {"bell","Take a request","Accept on the phone or HUD within "..Config.window.." seconds.","RydePool has "..Help.pool},
        {"star","Keep your rating","Wait for boarding and stop safely for the exit.","Late pickups and damage can reduce pay and ratings."},
    }
    for i,row in rows do
        local y=247+(i-1)*179
        panel(y,162,"panel",a)
        glyph(row[1],87,y+44,36,PURPLE,a)
        label(126,y+44,row[2],27,477,WHITE,a)
        label(65,y+93,row[3],22,555,GREY,a)
        label(65,y+128,row[4],22,555,GREY,a)
    end
    button(1032,"Continue to Home",true,false,a)
end

local function report(a: number)
    local s=Stats.now
    local member,goal=Career.membership(s)
    local level,wait=Stats.dispatch()
    local grace=Journal.grace(s.stars,s.reviews)
    label(LEFT,174,"Career",45,610,WHITE,a)
    Phone.line(LEFT,229,"Build your reputation, one ride at a time.","regular",24,GREY,a)
    scrollbar(if cursor==1 then 1 else 2,1,2,a)
    if cursor~=1 then
        local function row(id,y,h,icon,title,detail,value,tone)
            local mid=y+h/2
            panel(y,h,if cursor==id and navFocus==BODY then "selected" else "panel",a)
            glyph(icon,85,mid,36,LILAC,a)
            label(125,if detail then mid-17 else mid,title,26,if value then 329 else 455,WHITE,a)
            if detail then label(125,mid+18,detail,21,455,tone,a) end
            if value then
                Phone.round_rect(453,mid-21,134,42,18,PLUM,a)
                label(466,mid,value,21,109,tone,a)
            end
            glyph("chevron",616,mid,24,GREY,a)
        end
        label(LEFT,282,"Driver benefits",28,610,WHITE,a)
        row(4,311,94,"clock","Late Pickup Protection",if grace>0 then "Available" else string.format("Requires a %.2f rating",Config.pickup.minimumRating),if grace>0 then "+"..grace.."s" else nil,if grace>0 then GREEN else GREY)
        row(5,414,94,"trend","Dispatch priority",if wait>0 then "+"..wait.."s extra wait" else "No extra wait",level,if wait>0 then GOLD else GREEN)
        label(LEFT,546,"Career tools",28,610,WHITE,a)
        row(6,574,75,"settings","Booking preferences")
        row(7,658,75,"trophy","Milestones")
        label(LEFT,772,"Account & support",28,610,WHITE,a)
        local blocked=Career.status()~=nil
        row(2,800,94,"shield","Safety history",if blocked then safetySummary() else "No active suspension",nil,if blocked then RED else GREEN)
        row(3,903,81,"users","Driver profiles",nil,Profiles.name(),WHITE)
        row(8,993,81,"help","Help Centre")
        if U.clock<messageUntil then
            Phone.round_rect(35,965,620,69,19,PILL,a)
            label(54,1000,inline,22,580,PINK,a)
        end
        return
    end
    if Profiles.dev() then glyph("code",84,330,59,GREY,a)
    else Phone.menu("driver"..Profiles.id,LEFT,279,84,104,nil,a) end
    label(147,306,Profiles.name(),28,266,WHITE,a)
    label(147,351,"Your driving career",21,280,GREY,a)
    local tier=Career.benefits(s).index
    local nextLevel=Config.career.levels[tier+1]
    local fill=if member=="Gold" then {13,8,5} elseif member=="Platinum" then {10,8,13} else {3,2,5}
    local tone=if member=="Gold" then GOLD elseif member=="Platinum" then WHITE else GREY
    Phone.round_rect(LEFT,410,610,393,27,PILL,a)
    Phone.round_rect(LEFT+2,412,606,389,25,fill,a)
    label(72,461,"YOUR MEMBERSHIP",21,437,tone,a)
    glyph("crown",597,461,47,tone,a)
    label(72,527,member,50,539,WHITE,a)
    local warning=s.rides==Config.career.levels[2][2]-1
    label(72,583,if warning then "Silver at 10. Rating may limit ride types." else benefits[tier],23,543,if warning then GOLD else GREY,a)
    label(72,642,if nextLevel then "Next   "..nextLevel[1] else "Highest membership reached",23,348,WHITE,a)
    right(642,if nextLevel then s.rides.." / "..nextLevel[2] else s.rides.." rides",23,180,WHITE,a)
    Phone.round_rect(72,669,546,9,4,PILL,a)
    Phone.round_rect(72,669,546*(if nextLevel then s.rides/nextLevel[2] else 1),9,4,tone,a)
    label(72,706,goal,23,546,WHITE,a)
    Phone.round_rect(72,735,546,53,17,if navFocus==BODY then SELECTED else PILL,a)
    Phone.line(345,761,"Perks & Rewards","semibold",24,WHITE,a,"center")
    metric(1,874,"star","Rating / 5",if s.reviews>0 then string.format("%.2f",s.stars/s.reviews) else "--",a)
    metric(2,874,"car","Completed",tostring(s.rides),a)
    metric(3,874,"trophy","Best streak",tostring(s.best),a)
    glyph("money",60,1008,35,GREY,a)
    label(94,1008,"Career earnings",25,310,WHITE,a)
    right(1008,Text.money(s.money),32,224,WHITE,a)
end

local stages: {[string]: string} = {
    pickup = "Head to pickup", find = "Finding your rider", wait = "Wait for your rider",
    board = "Boarding", choose_dest = "Planning your route", ride = "Trip in progress",
    leave = "Trip complete",
}

local function requestCard(info,remaining,a)
    local timer=if remaining<=3 then RED elseif remaining<=8 then GOLD else GREEN
    label(LEFT,171,"New ride request",38,478,WHITE,a)
    right(171,remaining.."s",35,115,timer,a)
    Phone.rect(LEFT,207,610,6,CARD,a)
    Phone.rect(LEFT,207,610*math.clamp(remaining/math.max(1,Config.window),0,1),6,timer,a)
    panel(231,204,"panel",a)
    local accent=if info.rideId=="Saver" then {143,191,131} elseif info.rideId=="Economy" then {104,159,239} else LILAC
    Phone.rect(LEFT,250,5,166,accent,a)
    glyph("car",91,265,38,accent,a)
    label(122,265,if info.rideId then Config.rideName(info.rideId) else info.title,29,252,accent,a,if info.rideId then "request" else nil)
    local n=info.pax or 1
    right(265,if info.via then "RydePool, "..n.." riders" elseif n>1 then "Group of "..n else "Solo, 1 rider",23,244,GREY,a)
    local note=info.note or ""
    local test=info.test or string.sub(note,1,16)=="TEST / No payout"
    if test then note=string.gsub(note,"^TEST / No payout */? *","") end
    local footer=test or #note>24
    local y=if footer then 311 else 329
    label(70,y,"Estimated fare",22,222,GREY,a)
    label(68,y+50,info.amount or "--",58,225,WHITE,a)
    right(y+12,info.displayPurpose or info.purpose or "",23,312,GREY,a)
    if #note<=24 then right(y+53,note,23,318,GOLD,a) end
    if footer then
        Phone.rect(65,393,560,2,PILL,a)
        local text=if test then (if #note>24 then "No payout" else "Test booking / No payout") else ""
        if #note>24 then
            local compact=string.gsub(note,"Distance up to","Dist. up to")
            text..=(if test then " / " else "")..compact
        end
        label(68,414,text,21,555,GOLD,a)
    end
    local drops=info.drops or {{name=info.destination,km=info.far}}
    local pickups=if info.via3 then 3 elseif info.via then 2 else 1
    local total=pickups+#drops
    panel(450,359,"panel",a)
    label(65,486,"Your route",29,352,WHITE,a)
    right(486,total.." stops",22,154,GREY,a)
    local step=280/total
    Phone.rect(84,515+step/2,3,step*(total-1),PILL,a)
    local function point(i,kind,name,km)
        local y=515+(i-0.5)*step
        Phone.circle(85,y,18,if i<=pickups then LILAC else accent,a)
        label(78,y,tostring(i),22,22,{17,17,28},a)
        if total>=5 then
            label(119,y,kind,19,112,GREY,a)
            label(237,y,name,24,281,WHITE,a)
        else
            label(119,y-17,kind,20,360,GREY,a)
            label(119,y+14,name,if total==2 then 32 else 26,400,WHITE,a)
        end
        if km then right(y,km,21,100,GREY,a) end
    end
    point(1,if info.via then "Pickup 1" else "Pickup",info.pickup,info.near)
    if info.via then point(2,"Pickup 2",info.via,info.leg) end
    if info.via3 then point(3,"Pickup 3",info.via3,info.leg3) end
    for i,d in drops do point(pickups+i,if #drops==1 then "Destination" else "Drop-off "..i,d.name,d.km) end
    panel(824,168,"panel",a)
    label(64,856,"Vehicle condition",23,235,GREY,a,"detail")
    right(856,"Body "..(if profile.body then profile.body.."%" else "--").." / Engine "..(if profile.engine then profile.engine.."%" else "--"),22,316,WHITE,a)
    label(64,907,"Driver rating",23,228,GREY,a)
    glyph("star",508,907,26,GOLD,a)
    right(907,Stats.rating(),24,94,WHITE,a)
    local grace=Journal.grace(Stats.now.stars,Stats.now.reviews)
    label(64,958,"Dispatch & protection",22,255,GREY,a,"caption")
    right(958,Stats.dispatch()..(if grace>0 then " / +"..grace.."s grace" else " / No protection"),22,298,if grace>0 then GREEN else WHITE,a)
    -- Refresh at most once per displayed second. Selection freezes the preview
    -- so a midnight reset or another spend cannot silently redirect this press.
    local b=shown
    if b.previewSecond~=remaining and not b.keep then
        b.previewSecond=remaining
        b.preview=Ride.declineBalance(b)
    end
    local balance=b.keep or b.preview
    if balance then
        Phone.menu(if second and not b.keep then "selected" else "panel",40,1009,141,82,nil,a)
        Phone.menu(if b.keep then "selected" else "panel",190,1009,283,82,nil,a)
        Phone.menu(if second then "panel" else "primary",482,1009,168,82,nil,a)
        label(60,1050,"Decline",24,108,RED,a)
        label(202,1036,"Decline & keep streak",21,258,if balance.declines>0 then WHITE else GREY,a)
        label(227,1068,if b.protectionFailed then "Reselect to refresh" else balance.declines.." left today",19,211,GREY,a)
        label(496,1050,"Accept ride",23,145,WHITE,a)
        return
    end
    Phone.menu(if second then "selected" else "panel",40,1009,251,82,nil,a)
    Phone.menu(if second then "panel" else "primary",305,1009,345,82,nil,a)
    label(111,1050,"Decline",28,165,RED,a)
    label(395,1050,"Accept ride",29,230,WHITE,a)
end

local function booking(a: number)
    local b = shown
    local info = b.info
    if b==Offer.peek() then requestCard(info,Offer.visible(b),a) return end
    local count=if b.record then b.record.row.riders or 1 else info.pax or 1
    local heading = if confirm then "Cancel this ride?"
        elseif Services.active and Services.active.waiting then "Awaiting repair"
        elseif Services.active then Services.active.point.kind.." stop"
        elseif b.exiting then "Wait for rider to exit"
        elseif b.phase=="ride" then "Drive to "..info.destination
        elseif b.phase=="pickup" then "Head to "..(if b.third and info.via3 then info.via3 elseif b.first and info.via then info.via else info.pickup)
        elseif b.phase=="board" then (if count==2 then "Passengers boarding" else "Passenger boarding")
        else stages[b.phase] or "Trip"
    label(LEFT,172,heading,32,610,if confirm then RED else GREEN,a)
    local rideId=if b.ticket then b.ticket.name else info.rideId
    if rideId=="Comfort" then rideId="Economy" end
    local hasArt=rideId and Phone.menu(rideId,LEFT,236,106,77,nil,a)
    label(if hasArt then 161 else LEFT,274,info.title,if info.purpose then 27 else 43,if hasArt then 488 else 610,WHITE,a)
    local riders=if count==1 then "1 rider" elseif info.via then "RydePool, "..count.." riders" else "Group of "..count
    local caption=b.tracker or info.note
    if b.phase=="ride" and b.record and b.record.journey and not b.record.closed then
        caption=b.record.journey.status..(if b.record.journey.traffic>=1 then ", adjusted for traffic" else "")
    end
    label(LEFT,330,riders,24,216,GREY,a)
    if caption then right(330,caption,23,382,GREEN,a) end
    Phone.round_rect(LEFT, 352, 610, 336, 26, CARD, a)
    if info.via3 then
        local drops=info.drops or {{name=info.destination,km=info.far}}
        local step=316/(3+#drops)
        local current=if b.dest then 3+(b.stopIndex or 1) elseif b.third then 3 elseif b.first then 2 else 1
        local function line(i,kind,name,km)
            local y=362+(i-0.5)*step
            label(60,y,kind,21,125,if current==i then GREEN else GREY,a)
            label(188,y,name,24,333,WHITE,a)
            right(y,km,21,112,GREY,a)
        end
        line(1,"Pickup 1",info.pickup,info.near)
        line(2,"Pickup 2",info.via,info.leg)
        line(3,"Pickup 3",info.via3,info.leg3)
        for i,d in drops do line(i+3,"Drop "..i.."/"..#drops,d.name,d.km) end
    elseif info.drops then
        local function point(n,kind,name,km,active)
            local y=378+79*(n-1)
            label(68,y,kind,20,330,if active then GREEN else GREY,a)
            right(y,km,21,220,GREY,a)
            label(68,y+33,name,27,550,WHITE,a)
        end
        point(1,"Pickup",info.pickup,info.near,not b.first and not b.dest)
        if info.via then point(2,"Second pickup",info.via,info.leg,b.first and not b.dest) end
        for i,d in info.drops do
            point(i+(if info.via then 2 else 1),"Drop "..i.."/"..#info.drops,d.name,d.km,b.stopIndex==i)
        end
    elseif info.via then
        local function stop(n:number,y:number,kind:string,where:string,length:string)
            local active=n==(if b.both or b.reduced then 3 elseif b.first then 2 else 1)
            label(68,y,kind,21,330,if active then GREEN else GREY,a)
            right(y,length,21,220,if active then GREEN else GREY,a)
            label(68,y+43,where,31,550,WHITE,a)
        end
        stop(1,387,"First pickup",info.pickup,info.near)
        stop(2,495,"Second pickup",info.via,info.leg)
        stop(3,603,"Destination",info.destination,info.far)
    else
        label(68,404,"Pickup",24,260,GREY,a)
        right(404,info.near,24,240,GREY,a)
        label(68, 466, info.pickup, 37, 550, WHITE, a)
        Phone.rect(68, 520, 550, 2, PILL, a)
        label(68,568,"Destination",24,260,GREY,a)
        right(568,info.far,24,240,GREY,a)
        label(68, 627, info.destination, 37, 550, WHITE, a)
    end
    local level = Stats.dispatch()
    local detail = "Rating "..Stats.rating() .. "    /    " .. level
    if b.record and not b.record.arrived then detail = Journal.timer(b.record)
    elseif b.record and b.record.late>0 then detail = "Late pickup   /   -"..b.record.late.."%" end
    if b.phase == "leave" then
        detail = Stats.last
    end
    local color = if confirm then RED else GREY
    if not confirm and b.record and not b.record.arrived then
        color = if b.record.left<=30 then RED elseif b.record.left<=60 then {220,110,10} else GREEN
    end
    if confirm then
        local c=cancellation
        local v=c.balance
        local title=if c.blocked then "Cannot verify protection"
            elseif c.covered then "Use 1 protection / No review or cancellation count"
            else string.format("Cancellation counts / %d-star review",c.stars)
        local limit=if c.blocked then "Keep ride and try again"
            elseif c.covered then string.format("Available %d today / %d this week",v.daily,v.weekly)
            elseif not c.early then "Outside pickup protection"
            elseif not v then "No cancellation protection at Bronze"
            elseif v.weekly==0 then "Weekly limit reached / Resets Monday midnight"
            else "Daily limit reached / Resets at midnight"
        label(LEFT,721,title,23,610,if c.covered then GREEN else RED,a)
        label(LEFT,766,limit,22,610,WHITE,a)
        if not c.blocked then label(LEFT,811,"$0 earnings / Streak ends / No funds deducted",22,610,GREY,a) end
    elseif b.record and b.record.comfort and b.phase~="leave" then
        local c=b.record.comfort
        local feeling = Pref.feeling(c)
        label(LEFT,749,string.format("Comfort  %d%%    /    %s",math.floor(c),feeling),28,604,
            if c<50 then RED elseif c<75 then {220,110,10} else GREEN,a)
        if b.record.damage>0 then detail="Damage  -"..b.record.damage.."%    /    "..detail end
        label(LEFT,789,detail,24,605,GREY,a)
    else
        label(LEFT,760,detail,27,610,color,a)
    end
    if not confirm and b.phase~="leave" then
        local body=if profile.body then profile.body.."%" else "--"
        local engine=if profile.engine then profile.engine.."%" else "--"
        label(LEFT,709,"Body "..body.."    /    Engine "..engine,21,610,WHITE,a)
    end
    if b.record and b.record.pull then
        label(LEFT,905,"Ride cancelled",35,608,RED,a)
        label(LEFT,978,"Pull over so your riders can get out",27,608,WHITE,a)
        return
    end
    if b.phase == "leave" then
        label(LEFT, 915, if count==2 then "Passengers exiting" else "Passenger exiting", 34, 600, GREEN, a)
        return
    else
        local why = Ride.cancelReason(b)
        if confirm and cancellation.blocked then why="Protection unavailable" end
        button(886, if confirm then "Keep ride" elseif Services.active then "Skip stop and go to pickup" else "View career", not second, false, a)
        button(998, why or (if confirm then "Confirm cancellation" else "Cancel ride"), second, not why, a)
    end
end

local function moneyField(value:number?,prefix:string?):string
    return if value==0 then "$0" elseif value then (prefix or "").."$"..value else "--"
end
local function payment(r:any):string
    if r.status=="Unconfirmed" or r.reason=="No final receipt" or not r.total then return "Unknown" end
    return moneyField(r.total)
end

local function activityTabs(active,a)
    heading(if active==2 then "Ride history" else "Driving insights",if Profiles.dev() then "Simulation" else "All saves",a,false)
    Phone.round_rect(LEFT,232,610,76,20,INK,a)
    for i,name in {"Rides","Insights"} do
        local x=48+(i-1)*300
        local selected=active==i*2
        if selected then Phone.round_rect(x,240,294,60,15,PLUM,a) end
        Phone.line(x+147,270,name,"semibold",25,if selected then LILAC else GREY,a,"center")
    end
end

local function serviceTitle(r)
    local name=Config.rideName(r.service)
    if r.kind=="Shared" or r.via then return name.."  /  RydePool" end
    if r.kind=="Group" then return name.."  /  Group" end
    return name
end

local function overview(a:number,preview:boolean?)
    local total,done=0,0
    for _,r in listRows do
        if r.status=="Completed" and r.total then total+=r.total done+=1 end
    end
    local offset=if preview then 58 else 0
    if not preview then activityTabs(2,a) end
    if Journal.count==0 then label(LEFT,425,"No trips yet",36,600,WHITE,a) return end
    local y=339+offset
    Phone.round_rect(LEFT,y,610,137,22,MINT,a)
    label(68,y+36,if Profiles.dev() then "Simulated fares" else "Paid on this page",23,321,GREY,a)
    label(68,y+91,Text.money(total),45,309,GREEN,a)
    right(y+49,tostring(done),34,188,WHITE,a)
    right(y+97,if done==1 then "completed ride" else "completed rides",21,225,GREY,a)
    label(LEFT,y+184,"Recent rides",28,355,WHITE,a)
    right(y+184,if preview then "Ride history" else (Journal.count-index+1).." / "..Journal.count,21,216,GREY,a)
    for n=newest,math.max(1,newest-PAGE_SIZE+1),-1 do
        local r=listRows[n]
        local cy=y+289+141*(newest-n)
        local active=n==index and (not preview or navFocus==BODY)
        Phone.round_rect(LEFT,cy-62,610,124,21,if active then PLUM else INK,a)
        if not r then label(66,cy,"Receipt unavailable",25,508,GREY,a) continue end
        local accent=if r.service=="Saver" then TYPE_GREEN elseif r.service=="Economy" or r.service=="Comfort" then {30,83,212} else LILAC
        Phone.rect(LEFT+5,cy-39,5,78,accent,a)
        Phone.circle(100,cy,32,PILL,a)
        glyph(if r.service=="Moto" then "bike" else "car",100,cy,34,accent,a)
        label(148,cy-21,serviceTitle(r),26,300,WHITE,a,"history")
        local km=if r.km then string.format("%.1f km",r.km) else "--"
        label(148,cy+25,"Trip #"..n.."  /  "..km,20,196,GREY,a)
        if (r.stars or 0)>0 then
            glyph("star",365,cy+25,20,GOLD,a)
            label(383,cy+25,r.stars.."/5",20,58,GREY,a)
        end
        local paid=r.status=="Completed"
        local amount=payment(r)
        Phone.line(590,cy-21,amount,"bold",Phone.fit(amount,"bold",28,134),if paid then GREEN else GREY,a,"right")
        Phone.line(590,cy+25,r.status,"medium",Phone.fit(r.status,"medium",19,144),GREY,a,"right")
        glyph("chevron",619,cy,25,if active then LILAC else GREY,a)
    end
    glyph("info",58,1026+offset/2,27,LILAC,a)
    label(87,1026+offset/2,if preview then "Select a ride to view its receipt." else "Select a ride for its receipt. Totals cover this page.",22,555,GREY,a)
end

local function drivingInsights(a)
    local v=insights
    activityTabs(4,a)
    label(LEFT,353,"Last "..v.n..(if v.n==1 then " ride" else " rides").."   /   "..v.done.." completed",24,605,GREY,a)
    local function tile(i,art,title,value,n,total)
        local x,y=LEFT+(i%2)*312,390+math.floor(i/2)*133
        Phone.round_rect(x,y,298,119,19,INK,a)
        glyph(art,x+31,y+30,25,LILAC,a)
        label(x+55,y+30,title,21,230,GREY,a)
        label(x+21,y+71,if total>0 then value else "--",29,258,WHITE,a)
        Phone.rect(x+21,y+99,255,5,PILL,a)
        if n>0 and total>0 then Phone.rect(x+21,y+99,255*math.min(1,n/total),5,TYPE_GREEN,a) end
    end
    tile(0,"star","Average rating",string.format("%.2f / 5",v.stars/math.max(1,v.reviews)),v.stars,v.reviews*5)
    tile(1,"clock","On time before grace",v.onTime.." / "..v.pickups,v.onTime,v.pickups)
    tile(2,"shield","Damage free",v.clean.." / "..v.samples,v.clean,v.samples)
    tile(3,"checkCircle","Completed",v.done.." / "..v.n,v.done,v.n)
    Phone.round_rect(LEFT,661,610,216,20,INK,a)
    label(65,697,"Earnings insights",26,421,WHITE,a)
    local function line(y,title,amount,tone)
        label(65,y,title,21,311,GREY,a)
        right(y,amount,23,240,tone,a)
    end
    line(742,if Profiles.dev() then "Simulated" else "Take home",Text.money(v.paid),GREEN)
    line(779,"Highest earnings",v.top or "--",WHITE)
    line(816,"Surge before fees",moneyField(v.bonus,"+"),WHITE)
    line(853,"Deductions",moneyField(v.fees,"-"),if v.fees>0 then RED else GREY)
    Phone.round_rect(LEFT,896,610,110,19,PLUM,a)
    glyph("trend",78,928,29,LILAC,a)
    label(105,928,"Driving recommendation",23,485,WHITE,a)
    label(65,973,v.tip or "No recurring issues recorded",22,560,GREY,a)
    label(LEFT,1046,"Some older trips lack driving data.",21,610,GREY,a)
end

local function routeCard(r,top,compact,a)
    local paid=r.status=="Completed" and r.total~=nil
    panel(top,if compact then 226 else 301,"panel",a)
    label(65,top+33,serviceTitle(r),26,314,WHITE,a,"history")
    local pax=if r.riders then (if r.riders==1 then "1 rider" else r.riders.." riders") else "-- riders"
    local km=if r.km then string.format("%.2f km",r.km) else "--"
    right(top+33,pax.."  /  "..km,21,236,GREY,a)
    local pickups=if r.via3 then 3 elseif r.via then 2 else 1
    local count=pickups+(if r.stop2 then 3 elseif r.stop1 then 2 else 1)
    local step=math.min(49,162/count)
    local start=top+140-(count-1)*step/2
    Phone.rect(80,start,2,(count-1)*step,GREY,a)
    local n=0
    local function point(name)
        local y=start+n*step
        n+=1
        if n<=pickups then
            Phone.circle(81,y,12,LILAC,a)
            Phone.line(81,y,tostring(n),"bold",17,BG,a,"center")
        else
            Phone.rect(72,y-9,18,18,if paid or n-pickups<=(r.completedStops or 0) then GREEN else GREY,a)
        end
        label(111,y,name,math.min(24,step-5),510,WHITE,a)
    end
    point(r.pickup or "--")
    if r.via then point(r.via) end
    if r.via3 then point(r.via3) end
    if r.stop1 then point(r.stop1) end
    if r.stop2 then point(r.stop2) end
    point(r.drop or "--")
end

local function performance(r,a)
    heading("Ride performance","Trip #"..r.id,a,true)
    label(LEFT,227,r.status,22,590,if r.status=="Completed" then GREEN else GREY,a)
    routeCard(r,251,true,a)
    local function metricCard(x,icon,title,value,tone)
        Phone.menu("panel",x,489,298,93,nil,a)
        glyph(icon,x+30,515,27,LILAC,a)
        label(x+55,515,title,21,229,GREY,a,"metric")
        label(x+21,555,value,29,256,tone,a)
    end
    metricCard(LEFT,"star","Passenger rating",if (r.stars or 0)>0 then r.stars.." / 5" else "--",WHITE)
    metricCard(352,"clock","Pickup",r.arrival or "--",if r.arrival=="On time" then GREEN else WHITE)
    local function percent(n) return if n then n.."%" else "--" end
    panel(594,114,"panel",a)
    glyph("comfort",72,621,28,LILAC,a)
    label(100,621,"Passenger comfort",23,342,WHITE,a)
    right(621,percent(r.comfort),26,150,GREEN,a)
    Phone.rect(65,651,562,9,PILL,a)
    if r.comfort and r.comfort>0 then Phone.rect(65,651,562*math.min(1,r.comfort/100),9,TYPE_GREEN,a) end
    label(65,683,"Lowest "..percent(r.minimum),20,249,GREY,a)
    right(683,"Final "..percent(r.comfort),20,240,GREY,a)
    label(LEFT,740,"Driving record",26,580,WHITE,a)
    panel(767,99,"panel",a)
    Phone.rect(345,779,2,74,PILL,a)
    Phone.rect(65,816,560,2,PILL,a)
    local function item(x,y,title,value)
        label(x,y,title,20,183,GREY,a)
        Phone.line(x+259,y,value,"semibold",Phone.fit(value,"semibold",23,73),WHITE,a,"right")
    end
    item(65,792,"Impacts",tostring(r.impacts or "--"))
    item(367,792,"Vehicle damage",percent(r.loss))
    item(65,840,"Hard turns",tostring(r.corners or "--"))
    item(367,840,"Speeding",if r.fast then r.fast.."s" else "--")
    Phone.round_rect(LEFT,879,610,103,18,MINT,a)
    label(65,905,if Profiles.dev() then "Simulated" else "Take home",21,252,GREY,a)
    label(65,948,payment(r),36,254,GREEN,a)
    item(367,905,"Tip",moneyField(r.tip,"+"))
    item(367,951,"Deductions",moneyField(if r.damage and r.late then r.damage+r.late+(r.fuel or 0) else nil,"-"))
    Phone.round_rect(LEFT,995,610,98,17,PLUM,a)
    label(65,1023,"Next ride",22,146,LILAC,a)
    if r.journey and r.status=="Completed" then
        right(1023,string.format("%s / +$%d bonus / %ds traffic",r.journey,r.reward or 0,r.traffic or 0),19,402,GREY,a)
    end
    label(65,1063,Journal.advice(r),22,560,WHITE,a)
end

local function historyPage(a: number)
    if detailMode==2 then
        scrollbar(Journal.count-newest+1,PAGE_SIZE,Journal.count,a)
        overview(a)
        return
    end
    if detailMode==4 then drivingInsights(a) return end
    scrollbar(Journal.count-index+1,1,Journal.count,a)
    if detailMode==3 and receipt then performance(receipt,a) return end
    heading("Ride receipt",if Profiles.dev() then "Simulation" else "All saves",a,true)
    local r=receipt
    if not r then
        label(LEFT,290,if Journal.count==0 then "No trips yet" else "Receipt unavailable",36,600,WHITE,a)
        return
    end
    local paid=r.status=="Completed" and r.total~=nil
    local tone=if paid then GREEN else GREY
    Phone.round_rect(LEFT,222,610,137,22,if paid then MINT else INK,a)
    glyph(if paid then "checkCircle" else "info",81,260,30,tone,a)
    label(109,260,r.status,23,235,tone,a)
    label(65,312,payment(r),46,270,tone,a)
    right(254,"Trip #"..r.id,24,275,WHITE,a)
    right(294,r.date or "--",21,275,GREY,a)
    right(329,r.car or "--",21,275,GREY,a)

    routeCard(r,374,false,a)
    Phone.rect(66,600,557,2,PILL,a)
    local function mini(x,title,value)
        Phone.line(x,624,value,"semibold",24,WHITE,a,"center")
        Phone.line(x,653,title,"medium",19,GREY,a,"center","durations")
    end
    mini(147,"Pickup",if r.wait then Journal.time(r.wait) else "--")
    mini(345,"Boarding",if r.boardSeconds then r.boardSeconds.."s" else "--")
    mini(543,"Total",if r.duration then Journal.time(r.duration) else "--")

    panel(689,263,"panel",a)
    label(65,720,"Fare breakdown",26,289,WHITE,a,"fare")
    local rate=if r.rate then string.format("%.2fx rate",r.rate) else "--"
    if (r.surge or 1)>1 then rate..=string.format(" / %.2fx surge",r.surge)..(if r.bonus then " (+$"..r.bonus..")" else "") end
    right(720,rate,19,287,GREY,a)
    local bonus=(r.reward or 0)+(r.incentive or 0)
    local rows=4+(if bonus>0 or r.journey and paid then 1 else 0)+(if r.distanceBonus then 1 else 0)
    local dy=159/rows
    local y=739+dy/2
    local function amount(title,value,color)
        label(65,y,title,math.min(23,dy-4),344,WHITE,a)
        right(y,value,math.min(23,dy-4),202,color,a)
        y+=dy
    end
    amount("Quoted fare",moneyField(r.gross),WHITE)
    amount("Tip",moneyField(r.tip,"+"),GREEN)
    amount("Late pickup",moneyField(r.late,"-"),GREY)
    amount(if (r.fuel or 0)>0 then "Damage / Fuel stop" else "Vehicle damage",
        moneyField(r.damage,"-")..(if (r.fuel or 0)>0 then " / -$"..r.fuel else ""),GREY)
    if bonus>0 or r.journey and paid then
        amount(if (r.incentive or 0)==0 then "Journey bonus" elseif (r.reward or 0)>0 then "Journey + partner bonuses" else "Partner bonus","+$"..bonus,GREEN)
    end
    if r.distanceBonus then amount("Long distance","+$"..r.distanceBonus,GREEN) end
    Phone.rect(65,901,558,2,PILL,a)
    label(65,926,if Profiles.dev() then "Simulated" elseif paid then "Total paid" else "Payment",24,352,tone,a,"action")
    right(926,payment(r),26,201,tone,a)
    local function result(x,art,value,title)
        Phone.menu("panel",x,965,298,82,nil,a)
        glyph(art,x+39,1006,33,if art=="star" then GOLD else LILAC,a)
        label(x+73,991,value,24,202,WHITE,a)
        label(x+73,1022,title,19,214,GREY,a,"result")
    end
    result(LEFT,"star",if (r.stars or 0)>0 then r.stars.." / 5" else "--","Passenger rating")
    result(352,"comfort",if r.comfort then r.comfort.."%" else "--","Comfort")
    Phone.menu("selected",LEFT,1057,610,47,nil,a)
    label(62,1080,"View ride performance",22,255,WHITE,a,"caption")
    if r.boardIssue or not paid then right(1080,r.boardIssue or r.reason or r.status,19,286,GREY,a)
    else glyph("chevron",614,1080,24,LILAC,a) end
end

-- Profile controls have their own focus. Changing rows never changes a driver.
-- Home tab 0 is Overview. Configuration rows keep their persisted tool IDs.
-- Focus 0 is Review, 1 is the tab strip. Sheets own all navigation until closed.
local devRows={{0,3,4,5,6,8,9,7},{1,2},{10,11,12,13}}
local devTabs={"Overview","Scenario","Driver","Runtime"}
local presets={"Solo ride","Group / 3 drops","RydePool / 3 pickups / 3 drops","Airport arrival"}
local descriptions={"One passenger / normal dispatch","One pickup / three destinations","Three pickups / three destinations","From Central airport"}
local devIcons={"crown","star","users","car","route","bolt","plane","activity","route","clock","code","seat","reset"}
local lilac,soft={146,73,255},{195,152,242}
local tierColors:{[string]:Phone.Colour}={Bronze={121,67,42},Silver={144,155,177},Gold={198,141,64},Platinum={179,171,207},Diamond={97,166,229}}

local function locked():boolean
    return view.online or Ride.busy() or Offer.pending() or not not Services.active
end
function Dev.openTab(tab:number)
    Dev.tab,Dev.review,Dev.sheet=tab,false,-1
    focus=if tab==0 then 2 else 1
end
local function optionCount():number
    if Dev.sheet==0 then return #presets end
    if Dev.sheet==13 then return 1 end
    return #Profiles.tools[Dev.sheet][2]
end
local function devMove(dx:number,dy:number)
    if Dev.review then return end
    if Dev.sheet>=0 then
        Dev.choice=(Dev.choice-1+dy+dx)%(optionCount()+1)+1
    elseif dx~=0 then
        Dev.openTab((Dev.tab+dx)%#devTabs)
    elseif dy~=0 then
        if Dev.tab==0 and focus==2 and (cursor>1 or dy>0) then
            cursor=math.clamp(cursor+dy,1,6)
        elseif focus==0 and dy<0 then
            navFocus=UPDATES
        elseif Dev.tab~=0 and locked() then
            focus=if focus==1 then 0 else 1
        else
            local last=if Dev.tab==0 then 2 elseif Dev.tab==2 then 4 else #devRows[Dev.tab]+1
            focus=math.clamp(focus+dy,0,last)
        end
    end
end
local function toolValue(value:string):string
    local drops=value:match("^Pool 3P / (%d)D$")
    if drops then return "Pool / 3 pickups, "..drops..(if drops=="1" then " drop" else " drops") end
    return Config.rideName(value)
end
local function toolCenter(y:number,text:string,color:Phone.Colour,a:number)
    Phone.line(345,y,text,"semibold",24,color,a,"center")
end
-- The menu rows contain coloured, opaque pixels. Modulate their RGB on
-- the bright phone target. Solid fallback rectangles need the final colour.
type WorkspaceSurface = {art:string,tint:Phone.Colour,flat:Phone.Colour}
Dev.card={art="rowOff",tint={20,22,32},flat=CARD}
Dev.dispatch={art="rowOff",tint={29,22,40},flat={3,2,5}}
Dev.button={art="rowOff",tint={49,44,64},flat={5,4,8}}
Dev.selected={art="rowOn",tint={78,47,102},flat={11,5,18}}
Dev.disabled={art="rowOff",tint={20,22,24},flat={2,2,3}}
Dev.start={art="primary",tint={29,37,34},flat={16,7,31}}
function Dev.box(x:number,y:number,w:number,h:number,surface:WorkspaceSurface,a:number)
    if not Phone.menu(surface.art,x,y,w,h,surface.tint,a) then
        Phone.rect(x,y,w,h,surface.flat,a)
    end
end

-- Developer Home shares the dispatch gate and booking flow with the entry point.
function Dev.dispatchCard(y:number,a:number)
    local status,detail,state,action="Offline","Ready for your next test","Offline","Start testing"
    local tone=TYPE_MUTED
    local blocked=false
    if shown then
        state,action,tone="","Open booking",GREEN
        if shown==Offer.peek() then
            state=tostring(Offer.visible(shown)).."s"
            status,detail="Offer awaiting response","Review the request"
        elseif shown.exiting or shown.phase=="leave" or (shown.record and shown.record.pull) then
            status,detail="Ending ride safely","Wait for safe exit"
        else
            status,detail="Ride in progress",stages[shown.phase] or "Open for details"
            local info=shown.info
            local target=if shown.phase=="ride" then info.destination elseif shown.phase=="pickup" then
                (if shown.third and info.via3 then info.via3 elseif shown.first and info.via then info.via else info.pickup) else nil
            if target and #target<=24 and Phone.supports(target,"semibold") then
                detail=(if shown.phase=="ride" then "Drive to " else "Pickup · ")..target
            end
        end
    elseif Career.status() then
        status,detail,state,action,tone="Unable to start",safetySummary(),"Blocked","View safety history",GOLD
    elseif Services.active and not view.online then
        status,detail,state,action="Service navigation active","Finish navigation to edit","Busy","End navigation"
    elseif view.online then
        action="Stop testing"
        if Dev.pendingStart and Dev.pendingStart() then
            status,detail,state="Sign-in pending","Close phone to begin dispatch","Pending"
        elseif profile.reason or Services.paused() then
            status,detail,state,tone="Dispatch paused",profile.reason or "Service navigation active","Paused",GOLD
        else
            status,detail,state,tone="Testing online","Waiting for an eligible request","Online",GREEN
        end
    elseif Dev.restriction then
        status,detail,state,tone,blocked="Unable to start",Dev.restriction,"Blocked",GOLD,true
    end
    if U.clock<messageUntil then detail=inline end
    Dev.box(LEFT,y,610,180,Dev.dispatch,a)
    label(63,y+25,"Dispatch",20,300,TYPE_MUTED,a)
    if state~="" and state~=status then right(y+25,state,20,230,tone,a) end
    label(63,y+62,status,35,560,WHITE,a)
    label(63,y+99,detail,22,560,if tone==GOLD then GOLD else TYPE_MUTED,a)
    local on=cursor==1 and focus==2 and navFocus==BODY and not Dev.stopping
    local surface=if blocked then Dev.disabled elseif not on then Dev.button
        elseif not view.online and not Services.active and not Career.status() then Dev.start else Dev.selected
    Dev.box(62,y+121,566,48,surface,a)
    if on then Phone.rect(63,y+129,5,32,if blocked then GOLD else lilac,a) end
    toolCenter(y+145,action,if blocked then {48,43,63} elseif on then WHITE else soft,a)
end

function Dev.metric(x:number,y:number,title:string,value:string,a:number)
    Dev.box(x,y,196,102,Dev.card,a)
    label(x+14,y+26,title,19,170,TYPE_MUTED,a)
    label(x+14,y+68,value,35,170,WHITE,a)
end
function Dev.summary(a:number)
    local on=cursor==2 and focus==2 and navFocus==BODY
    local busy=locked()
    Dev.box(LEFT,668,610,138,if on then Dev.selected else Dev.button,a)
    if on then Phone.rect(44,695,5,84,lilac,a) end
    label(63,696,Config.rideName(Profiles.value(3)),26,372,WHITE,a)
    label(461,696,if busy then "Locked" else "Edit scenario",20,139,if busy then GOLD else soft,a)
    glyph("chevron",615,696,24,soft,a)
    label(63,738,toolValue(Profiles.value(4)).." · "..Profiles.value(5),21,230,TYPE_MUTED,a)
    right(738,Profiles.value(8).." · "..Profiles.value(7),21,326,WHITE,a)
    label(63,777,"Timing / policy",20,245,TYPE_MUTED,a)
    right(777,Profiles.value(10).." · "..Profiles.value(12),21,310,WHITE,a)
end
function Dev.session(a:number)
    for i,name in {"Session activity","Diagnostics","Fuel & repair","RydeVans Test"} do
        local y=819+58*(i-1)
        local on=cursor==i+2 and focus==2 and navFocus==BODY
        Dev.box(LEFT,y,610,55,if on then Dev.selected else Dev.button,a)
        if on then Phone.rect(43,y+8,5,39,lilac,a) end
        glyph(if i==1 then "activity" elseif i==2 then "code" elseif i==3 then "fuel" else "users",80,y+27,29,soft,a)
        local sub=if i==2 then Profiles.value(11).." · Runtime" else nil
        label(111,y+27,name,23,261,WHITE,a,"action")
        if sub then label(378,y+27,sub,18,210,TYPE_MUTED,a) end
        glyph("chevron",615,y+27,24,TYPE_MUTED,a)
    end
end
function Dev.overview(a:number)
    local s=Stats.now
    Dev.dispatchCard(354,a)
    Dev.metric(40,550,"Completed rides",tostring(s.rides),a)
    Dev.metric(247,550,"Rating",if s.reviews>0 then string.format("%.2f",s.stars/s.reviews) else "--",a)
    Dev.metric(454,550,"Sim. earnings",Text.money(s.money),a)
    if Dev.stopping then
        Phone.rect(0,0,690,1206,{0,0,1},a*.81)
        Phone.round_rect(19,874,652,308,25,{3,2,5},a)
        label(49,922,"Stop testing?",32,590,WHITE,a)
        label(49,970,"Stop dispatch and withdraw any pending offer.",21,590,TYPE_MUTED,a)
        Dev.box(46,1015,598,66,if Dev.stopYes then Dev.selected else Dev.button,a)
        toolCenter(1048,"Confirm",RED,a)
        Dev.box(46,1099,598,66,if Dev.stopYes then Dev.button else Dev.selected,a)
        toolCenter(1132,"Back",if Dev.stopYes then soft else WHITE,a)
        return
    end
    Dev.summary(a)
    Dev.session(a)
end

function Dev.vanPanel(a:number)
    local v=Dev.vans
    local modeId,route,n,side=v.options()
    local state,detail=v.info()
    label(LEFT,152,"RydeVans Test",40,610,WHITE,a)
    label(LEFT,205,"Developer only  /  No pay or progress",22,610,soft,a)
    Dev.box(LEFT,248,610,150,Dev.card,a)
    label(63,295,state,28,564,WHITE,a)
    label(63,350,detail,22,564,TYPE_MUTED,a)
    local rows={
        {"Test",if modeId==2 then "Parked" else "Journey"},
        {"Route",if modeId==2 then "Stay here" elseif route==1 then "VCIA lower to Banner" else "Banner to VCIA lower"},
        {"Passengers",tostring(n)},
        {"Spawn side",if side==1 then "Right" else "Left"},
        {if v.active() then (if v.canUnload() then "Exit clear / Unload" else "Test in progress") else "Check seats",""},
        {if v.active() then "Cancel test" elseif v.ready() then "Bay clear / Start test" else "Check seats first",""},
    }
    for i,row in rows do
        local y=420+(i-1)*94
        local enabled=if v.active() then i==6 or (i==5 and v.canUnload()) else (i~=6 or v.ready()) and (i~=2 or modeId==1)
        local selected=Dev.vanRow==i
        Dev.box(LEFT,y,610,85,if selected then Dev.selected elseif enabled then Dev.button else Dev.disabled,a)
        if selected then Phone.rect(44,y+17,5,51,lilac,a) end
        label(65,y+42,row[1],25,if i>4 then 555 else 217,if enabled then WHITE else TYPE_MUTED,a)
        if i<=4 then right(y+42,row[2],23,345,if enabled then soft else TYPE_MUTED,a) end
    end
    label(LEFT,1025,if v.active() then "Stop safely before unloading or cancelling." else "Select to change. Park by clear pavement.",21,610,TYPE_MUTED,a)
    label(LEFT,1080,if v.active() then "Close the phone to drive. Reopen for controls." else "Back to Developer",21,610,soft,a)
end

local function toolSheet(a:number)
    local id,n=Dev.sheet,optionCount()
    local reset,quick=id==13,id==0
    local title=if reset then "Reset simulation?" elseif quick then "Quick test presets" else Profiles.tools[id][1]
    local sub=if reset then "Clear test rides and restore defaults. Normal records stay." elseif quick then "Only scenario filters change." else "Select a value for the Developer profile."
    local step=if quick then 100 else 76
    local top=1182-218-step*n
    Phone.rect(0,0,690,1206,{0,0,1},a*.81)
    Phone.round_rect(19,top,652,1182-top,25,{3,2,5},a)
    label(49,top+44,title,32,590,WHITE,a)
    label(49,top+91,sub,21,590,TYPE_MUTED,a)
    for i=1,n do
        local y=top+128+(i-1)*step
        local on=Dev.choice==i
        local value=if reset then "Confirm reset" elseif quick then presets[i] else Profiles.tools[id][2][i]
        Dev.box(46,y,598,step-8,if on then Dev.selected else Dev.button,a)
        if on then Phone.rect(49,y+15,5,step-38,lilac,a) end
        label(70,y+(if quick then 28 else 34),toolValue(value),24,504,if reset then RED elseif on then soft else WHITE,a)
        if quick then
            label(70,y+65,descriptions[i],20,500,TYPE_MUTED,a)
            glyph("chevron",608,y+46,29,lilac,a)
        elseif not reset and Profiles.value(id)==value then
            if not Phone.menu("checkCircle",592,y+18,32,32,lilac,a) then
                Phone.rect(601,y+27,14,14,lilac,a)
            end
        end
    end
    local cancel=Dev.choice>n
    if reset and not cancel then Guard.markChoice("simulation",a) end
    Dev.box(46,1099,598,66,if cancel then Dev.selected else Dev.button,a)
    toolCenter(1132,"Cancel / Back",if cancel then soft else WHITE,a)
end
function Dev.sessionBar(y:number,busy:boolean,a:number)
    local tier=Career.membership(Stats.now)
    local tone=tierColors[tier] or GOLD
    local status=if Ride.trip() or Offer.pending() then "Active booking / edits locked"
        elseif Services.active then "Service stop / edits locked" elseif busy then "Online / edits locked"
        else "Simulation only"
    Dev.box(LEFT,y,610,78,Dev.card,a)
    glyph(if busy then "lock" else "code",81,y+39,32,if busy then GOLD else soft,a)
    label(111,y+39,status,21,342,if busy then GOLD else WHITE,a)
    Dev.box(468,y+15,164,48,Dev.button,a)
    glyph("crown",491,y+39,26,tone,a)
    label(512,y+39,tier,21,110,tone,a)
end
local function toolReview(a:number)
    glyph("back",68,143,36,WHITE,a)
    label(108,125,"Test setup",40,465,WHITE,a)
    label(108,171,"Review your next test",22,500,TYPE_MUTED,a)
    Dev.box(LEFT,316,610,575,Dev.card,a)
    label(65,351,"Current test configuration",21,550,TYPE_MUTED,a)
    label(65,410,toolValue(Profiles.value(3)),39,550,WHITE,a)
    -- Booking already occupies the headline, including long Pool layouts.
    local y=465
    for i,tool in Profiles.tools do
        if i==3 then continue end
        label(65,y,tool[1],21,220,TYPE_MUTED,a)
        right(y,toolValue(Profiles.value(i)),22,332,WHITE,a)
        y+=39
    end
    glyph("info",65,936,29,lilac,a)
    label(94,936,"Accept requests on Home.",21,549,TYPE_MUTED,a)
    Dev.box(LEFT,978,610,64,Dev.selected,a)
    toolCenter(1010,"Back to workspace",WHITE,a)
end
local function toolGroup(y:number,title:string,start:number,count:number,a:number)
    label(LEFT,y,title,24,610,WHITE,a)
    Dev.box(LEFT,y+32,610,60*count,Dev.card,a)
    for i=0,count-1 do
        local row=start+i
        local id=devRows[Dev.tab][row]
        local cy=y+62+60*i
        local on=focus==row+1 and navFocus==BODY
        if i>0 then Phone.rect(59,cy-30,572,2,{9,7,14},a) end
        if on then
            Phone.round_rect(48,cy-29,594,58,11,Dev.selected.flat,a)
            Phone.rect(49,cy-16,5,32,lilac,a)
        end
        local reset=id==13
        glyph(devIcons[id],81,cy,30,if reset then RED else soft,a)
        label(111,cy,if reset then "Reset simulation" else Profiles.tools[id][1],23,227,if reset then RED else WHITE,a)
        local value=if reset then "Review" else toolValue(Profiles.value(id))
        Phone.line(590,cy,value,"semibold",Phone.fit(value,"semibold",22,265),soft,a,"right")
        glyph("chevron",615,cy,24,TYPE_MUTED,a)
    end
end
local function toolNotice(y:number,first:string,secondLine:string,a:number)
    Dev.box(LEFT,y,610,102,Dev.card,a)
    glyph("info",74,y+33,28,lilac,a)
    label(103,y+32,first,20,522,TYPE_MUTED,a)
    label(103,y+69,secondLine,20,522,TYPE_MUTED,a)
end
local function toolBody(a:number)
    if Dev.tab==1 then
        Dev.box(LEFT,358,610,95,if focus==2 then Dev.selected else Dev.button,a)
        if focus==2 then Phone.rect(45,376,6,59,lilac,a) end
        Phone.round_rect(60,377,56,56,14,Dev.selected.flat,a)
        glyph("bolt",88,405,32,soft,a)
        label(136,387,"Quick test presets",24,445,WHITE,a)
        label(136,423,"Start with a common booking scenario",19,445,TYPE_MUTED,a)
        glyph("chevron",612,405,32,lilac,a)
        toolGroup(498,"Booking setup",2,4,a)
        toolGroup(810,"Route filters",6,3,a)
    elseif Dev.tab==2 then
        for i=1,2 do
            local x=if i==1 then LEFT else 353
            Dev.box(x,358,297,178,Dev.card,a)
            label(x+21,400,if i==1 then "Completed rides" else "Driver rating",21,255,TYPE_MUTED,a)
            label(x+21,456,if i==1 then tostring(Stats.now.rides) else Stats.rating(),41,255,WHITE,a)
            label(x+21,505,if i==1 then "Developer session" else "Simulated rating",20,255,TYPE_MUTED,a)
        end
        toolGroup(588,"Driver overrides",1,2,a)
        Benefits.rowCard(766,105,focus==4 and navFocus==BODY,"crown","Preview Benefits",
            "Read-only  /  "..Career.benefits(Stats.now).name,soft,nil,a)
        toolNotice(894,"Overrides affect only this test profile.","Vehicle, seat and safety rules still apply.",a)
    else
        toolGroup(398,"Execution",1,3,a)
        toolGroup(673,"Simulation data",4,1,a)
        toolNotice(810,"Test progress is session-only. Preferences save.","No payouts or changes to normal driver records.",a)
    end
end
function Dev.workspace(a:number)
    local busy=locked()
    if busy and Dev.tab~=0 then
        Dev.sheet=-1
        if focus>1 then focus=1 end
    end
    if Dev.review then
        Dev.sessionBar(212,busy,a)
        toolReview(a)
    else
        local body=navFocus==BODY
        local title=if body then "Developer profile" elseif navFocus==SETTINGS then "Settings" else "Driver updates"
        label(LEFT,137,title,39,442,WHITE,a)
        Dev.box(505,110,145,53,if body and focus==0 then Dev.selected else Dev.button,a)
        label(524,137,"Review",22,91,if body and focus==0 then WHITE else soft,a)
        glyph("chevron",624,137,23,soft,a)
        -- Avoid submitting rows hidden behind long selection sheets.
        if Dev.sheet<0 or optionCount()<9 then
            Dev.box(LEFT,180,610,68,Dev.card,a)
            for i,name in devTabs do
                local x=45+(i-1)*150
                local active=Dev.tab==i-1
                if active then
                    Dev.box(x,186,150,56,Dev.selected,a)
                    if body and focus==1 then Phone.rect(x+17,238,116,4,lilac,a) end
                end
                Phone.line(x+75,214,name,"semibold",22,if active then WHITE else TYPE_MUTED,a,"center")
            end
            Dev.sessionBar(262,busy,a)
        end
        if Dev.sheet>=0 then
            if Dev.tab==3 then toolGroup(398,"Execution",1,3,a) end
            toolSheet(a)
            return
        end
        if Dev.tab==0 then Dev.overview(a)
        else toolBody(if busy then .62*a else a) end
    end
    if Dev.stopping or Dev.review then return end
    Phone.rect(0,1056,690,62,{1,1,3},a)
    Phone.rect(0,1056,690,2,{9,7,14},a)
    if busy and Dev.tab~=0 then
        label(LEFT,1086,"Finish work and go offline to edit.",21,600,GOLD,a)
    else
        label(LEFT,1086,"Left / Right   Tabs",20,302,TYPE_MUTED,a)
        right(1086,"No real game money",20,300,GREEN,a)
    end
end

local function profileCount(): number
    if mode=="slots" then return 5 end
    if mode=="manage" then return if Profiles.id==2 then 4 else 3 end
    return 2
end
function Dev.returnHome()
    local row=Dev.homeReturn
    switchPage(1)
    if row>0 and Profiles.dev() then cursor=row end
end
local function leaveProfiles()
    if mode=="slots" then submenu=false
    elseif mode=="reset" or mode=="delete" then profilePage("manage")
    else profilePage("slots",Profiles.id) end
end
local function displayName(id:number):string
    local name=Profiles.names[id]
    return name
end

local function driverCards(a:number)
    label(LEFT,94,"Select Driver",45,390,WHITE,a)
    right(94,"v"..Config.version,21,210,GREY,a)
    Phone.line(LEFT,152,"Choose a driver profile to continue.","regular",24,GREY,a,nil,"intro")
    for i=1,3 do
        if i==3 and not Pref.values.developer then break end
        local y=216+(i-1)*229
        local dev=i==3
        local selected=i==pendingDriver
        local data=Stats.preview(i)
        panel(y,210,if focus==i then "selected" else "panel",a)
        if dev then
            Phone.round_rect(60,y+47,116,116,18,PILL,a)
            glyph("code",118,y+105,64,GREY,a)
        elseif not Phone.menu("driver"..i,60,y+32,116,146,nil,a) then
            Phone.drawing("mark",60,y+46,116,116,WHITE,a)
        end
        label(199,y+45,displayName(i),29,330,WHITE,a)
        local meta=if dev then "Testing workspace" elseif data then Career.membership(data).."   /   "..data.rides.." rides" else "New profile"
        Phone.line(199,y+87,meta,"regular",23,GREY,a)
        label(199,y+134,if dev then "Simulated earnings only" elseif data then Text.money(data.money).." earned" else "$0 earned",25,352,WHITE,a)
        glyph("star",210,y+172,23,GREY,a)
        label(233,y+172,if data and data.reviews>0 then string.format("%.2f rating",data.stars/data.reviews) elseif dev then "No game money" else "New driver",21,319,GREY,a)
        glyph(if dev then "settings" else "crown",606,y+46,32,if dev then GREY else GOLD,a)
        Phone.circle(606,y+166,17,if selected then PINK else PILL,a)
        if selected then glyph("check",606,y+166,23,BG,a)
        else Phone.circle(606,y+166,14,CARD,a) end
    end
    panel(925,83,if focus==4 then "primary" else "panel",a)
    Phone.line(345,966,"Continue","semibold",28,WHITE,a,"center")
    panel(1024,83,if focus==5 then "primary" else "panel",a)
    if welcome then
        glyph("settings",276,1065,31,WHITE,a)
        label(308,1065,"Settings",27,240,WHITE,a)
    else
        Phone.line(345,1065,if Profiles.dev() then "Return to Home" else "Manage active profile","semibold",27,WHITE,a,"center")
    end
    local hint=if notice~="" then notice elseif focus==4 then "Continue as "..displayName(pendingDriver)
        elseif not welcome then "Active driver: "..displayName(Profiles.id) else "Each profile keeps its own driving record."
    Phone.line(345,1154,hint,"regular",Phone.fit(hint,"regular",23,610),if notice~="" then PINK else GREY,a,"center")
end

local function drawProfiles(a:number)
    local title=if mode=="manage" then "MANAGE PROFILE"
        elseif mode=="delete" then "DELETE PROFILE?" else "RESET PROFILE?"
    label(LEFT,181,title,32,610,WHITE,a)
    label(LEFT,249,Profiles.name().."   /   "..Career.membership(Stats.now).."   /   "..Stats.now.rides.." trips",27,610,GREEN,a)
    local function row(i:number,name:string,state:string)
        local y=337+(i-1)*130
        local on=focus==i
        Phone.round_rect(LEFT,y-36,610,72,18,if on then SELECTED else CARD,a)
        if on then Phone.rect(51,y-15,5,30,GREEN,a) end
        label(70,y,name,28,334,WHITE,a)
        Phone.line(617,y,state,"semibold",Phone.fit(state,"semibold",25,205),if on then GREEN else GREY,a,"right")
    end
    local hint=""
    if mode=="manage" then
        row(1,"Help Centre","Open")
        row(2,"Reset career","Review")
        if Profiles.id==2 then row(3,"Delete profile","Review") end
        row(profileCount(),"Back","")
        hint="Each driver keeps a separate record."
    else
        row(1,"Keep profile","Cancel")
        row(2,if mode=="delete" then "Confirm deletion" else "Confirm reset","Permanent")
        if focus==2 then Guard.markChoice(mode,a) end
        label(LEFT,595,"Clears totals, rating and booking preferences.",25,610,WHITE,a)
        label(LEFT,660,"Hides this profile's history across all saves.",25,610,WHITE,a)
        label(LEFT,725,"Game money and normal suspensions stay.",25,610,WHITE,a)
        hint="Changes require confirmation."
    end
    label(LEFT,1030,if notice~="" then notice else hint,24,610,if notice~="" then PINK else GREY,a)
end

local function activate(id:number,action:string?)
    local old=Profiles.id
    if not Stats.activate(id,action) then notice="Storage unavailable. No switch." return end
    local reset=action~=nil
    Career.switch(old,reset)
    Pref.switch(old,reset)
    Tiers.switch(old,reset)
    Journal.switch(old,reset)
    Demand.reset()
    refresh(true)
    if not reset then
        if welcome then startDriver() end
        confirmPhase,fromList,detailMode="",false,1
        switchPage(1)
        return
    end
    if Profiles.dev() then
        Dev.openTab(1)
        return
    end
    profilePage("slots",id)
    notice=Profiles.name().." active"
end
local function chooseTool()
    if Dev.review then Dev.review=false return end
    if Dev.sheet<0 then
        if focus==0 then Dev.review=true
        elseif focus==1 then devMove(0,1)
        elseif not locked() then
            if Dev.tab==2 and focus==4 then Benefits.open() return end
            local id=devRows[Dev.tab][focus-1]
            Dev.sheet=id
            if id==13 then
                Dev.choice=2 -- Cancel by default.
                Guard.begin("simulation")
            elseif id==0 then Dev.choice=1
            else Dev.choice=table.find(Profiles.tools[id][2],Profiles.value(id)) or 1 end
        end
        return
    end
    local id,choice,n=Dev.sheet,Dev.choice,optionCount()
    Dev.sheet=-1
    if choice>n or locked() then Guard.pending=nil return end
    if id==13 then
        if Guard.consume("simulation") then activate(3,"reset") end
        return
    end
    if id==0 then Profiles.preset(choice)
    else
        Profiles.choose(id,choice)
        if id<=2 then Profiles.seed(Stats.now,id) end
    end
    Demand.reset()
    refresh(true)
end
local function chooseProfile()
    if locked() then
        notice="Go offline and end service navigation first"
        return
    end
    notice=""
    if mode=="slots" then
        if focus<=3 then pendingDriver,focus=focus,4
        elseif focus==5 then
            if welcome then settingsOpen,settingIndex=true,1
            elseif Profiles.dev() then switchPage(1) else profilePage("manage") end
        elseif pendingDriver~=Profiles.id then activate(pendingDriver,nil)
        elseif welcome then startDriver() switchPage(1)
        else leaveProfiles() end
    elseif mode=="manage" then
        if focus==1 then
            settingsOpen=true
            Help.open(true)
        elseif focus==profileCount() then leaveProfiles()
        else
            profilePage(if focus==2 then "reset" else "delete")
            Guard.begin(mode)
        end
    elseif focus==1 then Guard.pending=nil leaveProfiles()
    elseif Guard.consume(mode) then
        focus=1
        activate(if mode=="delete" then 1 else Profiles.id,mode)
    else notice="Open the confirmation again." end
end

local function detailHeader(title:string,subtitle:string,a:number)
    Phone.round_rect(LEFT,157,62,62,17,CARD,a)
    glyph("back",71,188,38,WHITE,a)
    label(122,169,title,40,520,WHITE,a)
    label(122,222,subtitle,23,520,GREY,a,"detail")
end

local function safetyPage(a:number)
    scrollbar(if safetyLog then 2 else 1,1,2,a)
    detailHeader("Safety history","Restrictions and recent incidents.",a)
    local state,left=Career.safety()
    local wanted,cool,clear=state=="wanted",state=="cooldown",state=="clear"
    local tone=if wanted then {255,87,104} elseif clear then GREEN else {229,141,57}
    local edge=if wanted then {42,9,17} elseif clear then {10,25,20} else {36,20,8}
    local fill=if wanted then {8,4,6} elseif clear then {3,7,6} else {9,5,3}
    if not safetyLog then
        local h=if clear then 297 else 389
        if not Phone.menu(if clear then "safe" elseif wanted then "wanted" else "timed",LEFT,266,610,h,nil,a) then
            Phone.round_rect(LEFT,266,610,h,29,edge,a)
            Phone.round_rect(42,268,606,h-4,27,fill,a)
        end
        label(68,313,"DRIVER SAFETY",20,252,GREY,a)
        Phone.round_rect(382,291,241,44,22,edge,a)
        Phone.circle(403,313,6,tone,a)
        local pill=if wanted then "No countdown yet" elseif cool then "Cooldown active" elseif clear then "All clear" else "Suspension active"
        label(422,313,pill,20,188,tone,a)
        Phone.round_rect(68,366,84,84,21,edge,a)
        glyph(if wanted then "shield" elseif cool then "clock" elseif clear then "checkCircle" else "warning",110,408,49,tone,a)
        label(174,386,if clear then "Dispatch available" else "Dispatch blocked",37,445,WHITE,a)
        label(174,433,if wanted then "Wanted level active" elseif cool then "Safety cooldown" elseif clear then "No active suspension" else Career.reason(),24,442,tone,a)
        local top,bottom
        if wanted then
            top,bottom="Lose your wanted level first.","The cooldown starts at zero stars."
        elseif cool then
            top,bottom="Your wanted level is clear.","Dispatch resumes after the cooldown."
        elseif clear then
            top,bottom="You can receive requests.","Vehicle and dispatch rules still apply."
        else
            top,bottom="A vehicle incident temporarily blocked dispatch.","Wait for the suspension to end."
        end
        label(68,493,top,23,552,GREY,a)
        label(68,528,bottom,23,552,GREY,a)
        if not clear then
            Phone.rect(68,558,552,2,edge,a)
            label(68,591,if wanted then "NEXT STEP" else "TIME REMAINING",19,331,WHITE,a)
            label(68,623,if wanted then "Lose wanted level first" else "Active game time",21,353,GREY,a)
            right(603,if wanted then "--" else timerText(left),44,180,tone,a)
            label(LEFT,709,"How to return to driving",30,609,WHITE,a,"safety")
            panel(748,if wanted or cool then 269 else 181,"panel",a)
            local function step(n:number,title:string,detail:string,done:boolean)
                local y=793+(n-1)*89
                if n>1 then Phone.rect(66,y-45,558,2,PILL,a) end
                Phone.round_rect(65,y-21,42,42,12,if done then {5,16,11} else SELECTED,a)
                if done then glyph("check",86,y,28,GREEN,a)
                else Phone.line(86,y,tostring(n),"semibold",23,WHITE,a,"center") end
                label(125,y-15,title,24,487,WHITE,a,"action")
                label(125,y+17,detail,20,495,GREY,a,"section")
            end
            if wanted or cool then
                step(1,"Clear wanted level",if cool then "Wanted level cleared." else "Starts the cooldown.",cool)
                step(2,"Finish safety cooldown","Normally "..Config.career.cooldown.." seconds of active game time.",false)
            else step(1,"Wait for the suspension to end","The timer shows your remaining hold.",false) end
            step(if wanted or cool then 3 else 2,"Return to normal dispatch","Go online when eligible.",false)
        end
    end
    if safetyLog or clear then
        local y=if safetyLog then 298 else 617
        local events=Career.history()
        label(LEFT,y,"Recent suspensions",29,355,WHITE,a)
        right(y,"Up to 5  /  All saves",20,230,GREY,a)
        local count=if safetyLog then #events else math.min(2,#events)
        panel(y+42,math.max(1,count)*100,"panel",a)
        if count==0 then
            label(68,y+71,"No incidents recorded.",23,550,WHITE,a)
            label(68,y+111,"Wanted levels are logged when they clear.",21,550,GREY,a)
        end
        for i=1,count do
            local cy=y+92+(i-1)*100
            local name,seconds=string.match(events[i],"^(.-)%s+/%s+(%d+)s$")
            if i>1 then Phone.rect(66,cy-50,558,2,PILL,a) end
            glyph(if name=="Wanted level" then "shield" else "car",92,cy,40,PURPLE,a)
            label(137,cy-17,name or events[i],24,350,WHITE,a)
            label(137,cy+17,if i==1 then "Most recent" else "Earlier incident",20,348,GREY,a)
            if seconds then right(cy,timerText(tonumber(seconds) or 0),26,118,WHITE,a) end
        end
        local noteY=math.min(885,y+math.max(1,count)*100+99)
        glyph("info",61,noteY,33,PURPLE,a)
        label(91,noteY,"Restrictions apply across saves.",21,555,GREY,a)
        label(91,noteY+33,"Repeat incidents can extend the hold.",21,555,GREY,a)
    end
    if safetyLog then
        button(1046,if safetyHome then "Back to Home" else "Back to Career",true,false,a)
    end
end

local tierColors={{173,110,77},{163,166,192},{224,154,59},{199,177,240},{126,146,255}}
local function milestones(a:number)
    scrollbar(if achievementsOpen then 2 else 1,1,2,a)
    detailHeader("Milestones","Your progress and driving goals.",a)
    local s,c=Stats.now,Config.career
    local function bar(x:number,y:number,w:number,n:number,max:number,tone:Phone.Colour)
        Phone.round_rect(x,y,w,9,4,PILL,a)
        if n>0 then Phone.round_rect(x,y,w*math.min(1,n/max),9,4,tone,a) end
    end
    local function tile(y:number,icon:string,done:boolean)
        Phone.round_rect(65,y-29,58,58,15,if done then {4,13,9} else {9,5,17},a)
        glyph(icon,94,y,34,if done then GREEN else PURPLE,a)
    end
    if not achievementsOpen then
        local member,_,discount=Career.membership(s)
        local tier=Career.benefits(s).index
        local tone=tierColors[tier]
        local nextRule=c.levels[tier+1]
        local left=if nextRule then nextRule[2]-s.rides else 0
        if not Phone.menu("tier"..tier,LEFT,260,610,281,nil,a) then panel(260,281,"panel",a) end
        Phone.round_rect(66,289,78,78,20,PILL,a)
        glyph("crown",105,328,49,tone,a)
        label(162,302,"CURRENT MEMBERSHIP",19,286,GREY,a)
        label(162,348,member,38,267,tone,a)
        right(310,tostring(s.rides),39,171,WHITE,a)
        right(351,"completed rides",20,174,GREY,a)
        bar(67,393,556,s.rides,(nextRule or c.levels[tier])[2],tone)
        label(67,438,if nextRule then "Next   "..nextRule[1] else "Top membership reached",23,340,WHITE,a)
        right(438,if nextRule then left..(if left==1 then " ride left" else " rides left") else "Complete",23,206,tone,a)
        Phone.rect(67,469,556,2,PILL,a)
        glyph("clock",82,505,29,GREY,a)
        label(109,505,"Standard Priority   /   "..discount.."s saved per wait",22,505,GREY,a)
        local review=Guard.paymentReview
        if review then
            label(LEFT,599,"Payment unconfirmed",30,585,GOLD,a)
            panel(639,286,"panel",a)
            label(65,688,"Amount due",24,298,WHITE,a)
            right(688,if review.due then Text.money(review.due) else "Unknown",25,249,GOLD,a)
            label(65,742,"Goal bonus included",24,298,WHITE,a)
            right(742,if review.bonus then Text.money(review.bonus) else "Unknown",25,249,GOLD,a)
            label(65,811,"Paid trips and goals paused.",24,554,WHITE,a)
            label(65,865,"Check bank and receipt. Do not retry.",23,554,GREY,a)
            return
        end
        label(LEFT,599,"Ride goals",31,340,WHITE,a)
        right(599,"Incentives",22,210,GREY,a)
        local function goal(y:number,title:string,icon:string,n:number,rule:any)
            local done=n>=rule[1]
            panel(y-68,136,"panel",a)
            tile(y,if done then "check" else icon,done)
            label(144,y-22,title,25,176,WHITE,a)
            Phone.line(435,y-22,n.." / "..rule[1],"medium",21,GREY,a,"right")
            bar(144,y+19,291,n,rule[1],if done then GREEN else PURPLE)
            right(y-19,"+$"..rule[2],29,165,if done then GREEN else WHITE,a)
            right(y+21,if done then "Goal complete" else "Goal reward",20,163,if done then GREEN else GREY,a)
        end
        local daily,weekly=Stats.progress()
        goal(707,"Today","calendar",daily,c.daily)
        goal(858,"This week","week",weekly,c.weekly)
    else
        label(LEFT,286,"Booking performance",30,388,WHITE,a)
        right(286,"Since v0.2.3",21,180,GREY,a)
        panel(326,216,"panel",a)
        local function count(x:number,y:number,value:string,caption:string)
            Phone.line(x,y,value,"semibold",32,WHITE,a,"center")
            Phone.line(x,y+37,caption,"medium",21,GREY,a,"center")
        end
        count(146,365,tostring(s.accepted),"Accepted")
        count(345,365,tostring(s.declined),"Declined")
        count(544,365,tostring(s.expired),"Missed")
        Phone.rect(67,431,556,2,PILL,a)
        local function rate(n:number,total:number):string
            return if total>0 then string.format("%.0f%%",n*100/total) else "--"
        end
        count(199,470,rate(s.accepted,s.accepted+s.declined+s.expired),"Acceptance rate")
        count(490,470,rate(s.cancelled,s.accepted),"Driver cancellations")
        label(LEFT,595,"Achievements",30,355,WHITE,a)
        local earned=0
        local function award(y:number,title:string,icon:string,n:number,max:number,unit:string)
            local done=n>=max
            if done then earned+=1 end
            panel(y-52,104,"panel",a)
            tile(y,icon,done)
            label(145,y-16,title,25,280,WHITE,a)
            bar(145,y+17,278,n,max,if done then GREEN else PURPLE)
            right(y,if done then "Earned" else n.." / "..max..unit,22,188,if done then GREEN else GREY,a)
            if done then glyph("check",517,y,27,GREEN,a) end
        end
        award(682,"First fare","money",s.rides,1,"")
        award(795,"Five in a row","trophy",s.best,5,"")
        award(908,"100 km club","route",s.meters//1000,100," km")
        right(595,earned.." / 3 earned",22,214,GREY,a)
    end
    button(1054,"Booking preferences",true,false,a)
end

local BookingMenu={order={1,2,3,4,7,8,9,5,6},replace=false}
local function changeBooking(direction:number)
    if Offer.pending() or Ride.trip() then feedback("Respond on Home first") return end
    if bookingRow>=8 then
        local slot=bookingRow-7
        if Profiles.dev() or Career.benefits(Stats.now).presets<slot then bookingDialog="diamond"
        elseif bookingDialog~="preset" then
            BookingMenu.replace=not Pref.preset(slot,Stats.now)
            bookingDialog="preset"
        else
            local action=if BookingMenu.replace then Pref.savePreset else Pref.recallPreset
            local saved,why=action(slot,Stats.now)
            bookingDialog=""
            feedback(if saved then (if BookingMenu.replace then "Preset saved" else "Preset applied") else why)
        end
        return
    end
    local saved,why=Pref.changeBooking(bookingRow,direction,Stats.now)
    if why=="Locked" then bookingDialog=if bookingRow==7 then "diamond" else "lock"
    elseif not saved then Journal.notify("Preferences unavailable",why or "Session only",true) end
end

local LILAC={154,94,224}
local EDGE={10,7,14}
local membershipInk={
    Bronze={224,116,62}, Silver={157,174,210}, Gold={236,161,58},
    Platinum={118,215,207}, Diamond={133,158,255},
}
local function bookingHelp(a:number)
    local info=bookingDialog=="info"
    local title=if info then "Booking preferences" elseif bookingDialog=="lock" then (if bookingRow==2 then "Unlocks at Silver" else "Unlocks at Gold")
        elseif bookingDialog=="preset" then "Preset "..(bookingRow-7)
        elseif bookingDialog=="diamond" then "Diamond preferences" else "Membership benefits"
    Phone.round_rect(LEFT,222,610,748,28,EDGE,a)
    Phone.round_rect(LEFT+2,224,606,744,26,CARD,a)
    glyph(if info then "info" else "crown",97,291,45,LILAC,a)
    label(137,291,title,37,480,WHITE,a)
    local function item(y:number,name:string,detail:string)
        label(78,y,name,28,535,WHITE,a)
        label(78,y+40,detail,24,535,GREY,a)
    end
    if bookingDialog=="preset" then
        local stored=Pref.preset(bookingRow-7,Stats.now)
        local function describe(v:any):string
            local pool=if not v.shared then "Off" elseif v.reduced then "Reduced" else "Normal"
            return "Group "..(if v.group then "On" else "Off").." / Pool "..pool.." / "..v.length
        end
        item(380,"Current preferences",describe(Pref.values))
        label(78,460,Pref.values.preferred,24,535,GREY,a)
        item(548,"Saved preferences",if stored then describe(stored) else "Empty")
        if stored then label(78,628,stored.preferred,24,535,GREY,a) end
        label(78,728,if stored then "Left / right to choose. Select to confirm." else "Select to save these four preferences.",24,535,LILAC,a)
        label(78,774,"Vehicle, rating and route limits still apply.",23,535,GREY,a)
        Phone.round_rect(78,843,534,83,18,{68,20,141},a)
        Phone.line(345,884,if not stored then "Save preset" elseif BookingMenu.replace then "Replace preset" else "Recall preset","semibold",30,WHITE,a,"center")
        return
    elseif bookingDialog=="lock" and bookingRow==2 then
        item(380,"Bronze","Pool stays at its normal frequency.")
        item(500,"Silver / 10 bookings","Choose Reduced or Normal Pool frequency.")
        item(620,"Unlocks at Gold","Turn off Pool after 30 bookings.")
    elseif bookingDialog=="diamond" then
        item(388,if Profiles.dev() then "Normal drivers only" else "Unlock at 150 bookings","Diamond drivers can save two presets.")
        item(502,"Preferred purpose","One purpose at double its ordinary weight.")
        item(616,"Planning range of 7 km or more","Replaces the 1.4x boost for that purpose.")
        label(78,745,"Ride earnings stay the same.",24,535,LILAC,a)
    elseif info then
        item(376,"Group bookings","2 or 3 riders, up to 3 destinations.")
        item(483,"RydePool bookings",Help.pool)
        label(78,561,"Changes apply to new requests only.",24,535,GREY,a)
        item(631,"Trip length","Short or Long triples its weight within limits.")
        item(734,"Saved presets","Save or recall all four choices for this driver.")
    else
        item(373,"Silver / 10 bookings","Choose Reduced or Normal RydePool frequency.")
        item(480,"Gold / 30 bookings","Turn Pool off or favour Short or Long trips.")
        item(587,"Platinum & Diamond","Higher-rate eligible ride types are favoured.")
        item(694,"Diamond / 150 bookings","Two presets and an optional preferred purpose.")
    end
    Phone.round_rect(78,843,534,83,18,{68,20,141},a)
    Phone.line(345,884,"Done","semibold",30,WHITE,a,"center")
end

local function bookingPreferences(a:number)
    if bookingDialog~="" then bookingHelp(a) return end
    local tier=Career.benefits(Stats.now)
    local dev=Profiles.dev()
    local ink=membershipInk[tier.name] or GREY
    local diamond=tier.preferredPurpose and not dev
    local function tile(x:number,y:number,name:string,focus:boolean)
        Phone.round_rect(x-29,y-29,58,58,16,if focus then {54,19,99} else {6,3,11},a)
        glyph(name,x,y,34,if focus then WHITE else LILAC,a)
    end
    tile(71,155,"back",bookingRow==5)
    label(123,155,"Booking preferences",40,449,WHITE,a)
    tile(619,155,"info",bookingRow==6)
    Phone.round_rect(LEFT,216,610,96,23,{ink[1]*.14,ink[2]*.14,ink[3]*.14},a)
    glyph("crown",89,264,38,ink,a)
    label(130,264,tier.name.." Partner",29,285,ink,a)
    right(264,if dev then "Session only" elseif tier.lengthChoice then "Controls unlocked" else "Basic controls",22,217,ink,a)
    local function row(i:number,y:number,icon:string,title:string,value:string,lock:string?)
        local focus=bookingRow==i
        Phone.round_rect(LEFT,y-42,610,84,18,if focus then SELECTED else CARD,a)
        tile(88,y,if lock then "lock" else icon,focus)
        label(132,y,title,26,270,WHITE,a)
        right(y,lock or value,24,218,if lock then membershipInk[lock] or GREY elseif focus then WHITE else LILAC,a)
    end
    row(1,382,"users","Group bookings",if Pref.values.group then "On" else "Off",nil)
    row(2,474,"route","RydePool bookings",Pref.poolMode(Stats.now),if dev or tier.reducedPool then nil else "Silver")
    label(LEFT,545,"TRIP PREFERENCE",20,550,GREY,a)
    row(3,610,"route","Trip length",Pref.values.length,if dev or tier.lengthChoice then nil else "Gold")
    local lock=if diamond then nil elseif dev then "Normal profiles" else "Diamond"
    row(4,702,"crown","Membership benefits","View",nil)
    row(7,794,"star","Preferred purpose",Pref.preferredPurpose(Stats.now),lock)
    for slot=1,2 do
        local stored=Pref.preset(slot,Stats.now)
        row(7+slot,794+slot*92,"settings","Preset "..slot,if stored then "Recall / replace" else "Save current",lock)
    end
    local hint=if bookingRow==2 and tier.reducedPool and not dev then
        (if tier.poolOff then "Reduced / Off / Normal" else "Reduced / Normal. Off unlocks at Gold.")
        elseif bookingRow==7 and diamond then "2x weight at a planning range of 7 km or more."
        elseif bookingRow>=8 and diamond then "Select to manage the current preset."
        else "Changes apply to new requests only."
    label(LEFT,1055,hint,23,610,GREY,a)
end

local function mainPage():boolean
    return not (Dev.vanOpen or Benefits.active or Dev.stopping or Dev.review or Dev.sheet>=0 or welcome or settingsOpen or updatesOpen or bookingOpen or history or submenu or firstGuide)
end

local function app(a: number)
    if not settingsOpen and (welcome or (page==4 and cursor==3 and submenu and mode=="slots")) then
        driverCards(a)
        return
    end
    local head=61
    if not Phone.menu("headerLogo",LEFT,head-31,62,62,nil,a) then Phone.drawing("mark",LEFT,head-31,62,62,WHITE,a) end
    local wordmark=Phone.menu("wordmark",113,head-36,232,72,nil,a)
    if not wordmark then label(113,head,Text.TITLE,32,232,WHITE,a) end
    local main=mainPage()
    local landing=page==1 and Profiles.dev() and (main or Dev.stopping or Dev.review or Dev.sheet>=0)
    -- Gate sampling is read-only. Select always rechecks the real sign-in guard.
    if landing and Dev.tab==0 and not view.online and not shown and Dev.probe and U.clock>=Dev.probeAt then
        local reason=Dev.probe()
        -- The game can supply a driver-seat translation outside the installed glyph set.
        if reason and (#reason>54 or not Phone.supports(reason,"semibold")) then
            reason=if reason==Text.get(Text.DRIVER_SEAT) then Text.DRIVER_SEAT.en else Text.UNAVAILABLE_NOW.en
        end
        Dev.restriction,Dev.probeAt=reason,U.clock+0.75
    end
    local statusY=if main then 110 else head
    if landing then
        label(519,61,"TEST MODE",20,131,{200,98,160},a)
    elseif Profiles.dev() and (not shown or bookingOpen) then label(367,statusY,"TEST MODE",19,130,PINK,a) end
    if shown and not bookingOpen and not landing then
        label(359,statusY,if shown==Offer.peek() then tostring(Offer.visible(shown)).."s" else "Active ride",22,137,PINK,a)
    end
    if firstGuide and not welcome and not shown and not settingsOpen then
        if skipGuide then
            label(LEFT,218,"Skip the introduction?",41,610,WHITE,a)
            label(LEFT,307,"Find the Help Centre in Career or Settings.",25,610,GREY,a)
            button(524,"Keep reading",not confirmSkip,false,a)
            button(640,"Skip introduction",confirmSkip,false,a)
        else introduction(a) end
        return
    end
    if landing then
        for i,name in {"bell","settings"} do
            local x=if i==1 then 388 else 460
            if navFocus==i then Phone.round_rect(x-30,34,60,54,12,Dev.selected.flat,a) end
            if not Phone.menu(name,x-18,43,36,36,if navFocus==i then WHITE else TYPE_MUTED,a) then
                Phone.line(x,head,if i==1 then "News" else "Setup","medium",18,WHITE,a,"center")
            end
        end
    elseif main then
        if navFocus==UPDATES then Phone.round_rect(358,head-28,234,56,15,SELECTED,a) end
        label(372,head,"Driver updates",22,160,if navFocus==UPDATES then WHITE else GREY,a,"caption")
        for i,name in {"bell","settings"} do
            local x=if i==1 then 564 else 632
            if navFocus==SETTINGS and i==SETTINGS then Phone.round_rect(x-28,head-28,56,56,15,SELECTED,a) end
            if not Phone.menu(name,x-20,head-20,40,40,if navFocus==i then WHITE else GREY,a) then
                label(x-30,head,if i==1 then "News" else "Settings",18,63,WHITE,a)
            end
        end
        if shown then Phone.circle(581,44,6,PINK,a) end
    end
    if updatesOpen then
        label(LEFT,182,"Driver updates",42,610,WHITE,a)
        panel(249,157,"panel",a)
        label(66,302,if shown then shown.info.title elseif view.online then "You're Online" else "You're Offline",30,550,WHITE,a)
        label(66,357,Career.status() or (if shown then "Open booking" else Stats.last~="" and Stats.last or serviceStatus()),23,555,GREY,a)
        local messages=Journal.messages
        for i,message in messages do
            local top=431+(i-1)*143
            panel(top,126,"panel",a)
            label(66,top+39,message.title,23,550,GREEN,a)
            label(66,top+85,message.body,22,550,WHITE,a)
        end
        button(500+143*#messages,if shown then "Open booking" else "Back",true,false,a)
        return
    end
    if settingsOpen then settings(a) return end
    tabs(a)
    if Dev.vanOpen then Dev.vanPanel(a) return end
    if Benefits.active then Benefits.draw(a) return end
    if history then historyPage(a) return end
    if submenu and page==1 then services(a) return end
    if submenu and page==4 and cursor==3 then drawProfiles(a) return end
    if submenu and page==4 and cursor==2 then
        safetyPage(a)
        return
    end
    if submenu and page==4 then
        if bookingRow>0 then bookingPreferences(a) return end
        milestones(a)
        return
    end
    if page==4 then report(a) return end
    if page==1 and bookingOpen and shown then booking(a) return end
    if page==1 and Profiles.dev() then Dev.workspace(a) return end
    if page~=3 then dashboard(a) return end

    label(LEFT,174,"Activity",45,610,WHITE,a)
    Phone.line(LEFT,229,"Your rides, earnings and progress.","regular",24,GREY,a,nil,"intro")
    local sectionId=math.min(cursor,3)
    Phone.round_rect(LEFT,278,610,80,19,CARD,a)
    for i,name in {"Rides","Earnings","Insights"} do
        local x=LEFT+7+(i-1)*199
        local focused=sectionId==i and navFocus==BODY
        if sectionId==i then Phone.round_rect(x,285,196,66,15,if focused then FOCUS else PILL,a) end
        Phone.line(x+98,318,name,"medium",22,if focused then BG else GREY,a,"center")
    end
    if sectionId==1 then
        if Journal.count==0 then
            Phone.circle(345,525,74,PILL,a)
            glyph("activity",345,525,74,PURPLE,a)
            Phone.line(345,669,"Your first ride belongs here","semibold",35,WHITE,a,"center")
            Phone.line(345,741,"Completed rides, receipts and driving feedback","regular",24,GREY,a,"center")
            Phone.line(345,779,"will appear after your first booking.","regular",24,GREY,a,"center")
            button(925,"Go to Home",navFocus==BODY,false,a)
        else
            scrollbar(Journal.count-newest+1,PAGE_SIZE,Journal.count,a)
            overview(a,true)
        end
    elseif sectionId==2 then
        local rides,money=Stats.today()
        local s=Stats.now
        label(LEFT,439,"Today's take-home",26,610,GREY,a)
        label(LEFT,524,Text.money(money),66,608,WHITE,a)
        label(LEFT,596,"From "..rides.." completed rides",24,610,GREY,a)
        panel(662,191,"panel",a)
        label(65,719,"Career earnings",26,335,GREY,a)
        right(719,Text.money(s.money),32,242,WHITE,a)
        label(65,794,"Completed rides",26,335,GREY,a)
        right(794,tostring(s.rides),30,242,WHITE,a)
        button(974,"Ride summary",navFocus==BODY,false,a)
    else
        local s=Stats.now
        label(LEFT,426,"Driving insights",32,610,WHITE,a)
        metric(1,549,"star","Rating",Stats.rating(),a)
        metric(2,549,"route","Distance",Text.distance(s.meters),a)
        metric(3,549,"trophy","Best streak",tostring(s.best),a)
        local top=Stats.top_area()
        label(LEFT,710,"Most visited   /   "..(if top~=0 then Text.words_of(top) or "--" else "--"),24,610,GREY,a)
        button(830,"Ride performance",cursor==3 and navFocus==BODY,false,a)
        button(937,"Driving insights",cursor==4 and navFocus==BODY,false,a)
    end
end

local nextLightCheck,daylightStrength=0,0
local function paint()
    Phone.language(Text.cjk())
    -- Read the world clock independently of Developer demand overrides.
    if Pref.values.daylight and U.clock>=nextLightCheck then
        local ok,hour=U.call("CLOCK::GET_CLOCK_HOURS","->i32")
        local _,minute=U.call("CLOCK::GET_CLOCK_MINUTES","->i32")
        local time=if ok and type(hour)=="number" then hour+(tonumber(minute) or 0)/60 else 0
        daylightStrength=math.clamp(math.min(time-7,19-time)/2,0,1)
        nextLightCheck=U.clock+1
    end
    local daylight=Pref.values.daylight and daylightStrength>0
    Phone.rect(0,0,Phone.W,Phone.H,if daylight then {0,0,0} else BG,1)
    local t = if shown then SPLASH + FADE else U.clock - view.opened_at
    if t < SPLASH + FADE then
        splash(if t < SPLASH then 1 else 1 - (t - SPLASH) / FADE)
    end
    if t >= SPLASH then
        app(math.clamp((t - SPLASH) / FADE, 0, 1))
    end
    -- Phone target only. Preserve scene lighting and the night palette.
    if daylight then
        Phone.rect(0,0,Phone.W,Phone.H,{0,0,0},daylightStrength*0.14)
    end
end

-- Keep the borrowed Settings rows stationary under the app.
local NAV_NAMES = { "INPUT_FRONTEND_NAV_UP", "INPUT_FRONTEND_NAV_DOWN", "INPUT_FRONTEND_NAV_LEFT",
    "INPUT_FRONTEND_NAV_RIGHT", "INPUT_FRONTEND_UP", "INPUT_FRONTEND_DOWN", "INPUT_FRONTEND_LEFT",
    "INPUT_FRONTEND_RIGHT",
    "INPUT_GAME_MENU_UP", "INPUT_GAME_MENU_DOWN", "INPUT_GAME_MENU_LEFT", "INPUT_GAME_MENU_RIGHT", "INPUT_CELLPHONE_UP",
    "INPUT_CELLPHONE_DOWN", "INPUT_CELLPHONE_LEFT", "INPUT_CELLPHONE_RIGHT", "INPUT_CELLPHONE_SCROLL_FORWARD",
    "INPUT_CELLPHONE_SCROLL_BACKWARD" }
local NAV: { number } = {}
for _, name in NAV_NAMES do
    table.insert(NAV, vise.joaat(name) :: number)
end

local function hold_navigation()
    for _, control in NAV do
        pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, true)
    end
end

local function current(): any
    return Ride.trip() or Offer.peek()
end

local function sync()
    local active = current()
    if active ~= shown then
        history = false
        shown = active
        if active and active==Offer.peek() then active.keep,active.protectionFailed=nil,nil end
        if active then firstGuide=false end
        switchPage(1)
        bookingOpen=active~=nil
        nextPress = math.max(nextPress, U.clock + 0.25)
    end

    if confirm and (not shown or shown.phase ~= confirmPhase or Ride.cancelReason(shown)) then
        confirm, second = false, false
    end
end

local function bookingSelect()
    local b = shown
    if b.record and b.record.pull then return end
    if b == Offer.peek() then
        if second and b.keep then
            if b.protectionFailed then return end
            Offer.respond(b,"keep",b.keep)
            b.previewSecond=nil
        else
            Offer.respond(b,if second then "decline" else "accept")
        end
    elseif b.phase ~= "leave" then
        if not second then
            if confirm then confirm = false elseif Services.active then Ride.skipStop(b) else switchPage(4) end
        elseif not Ride.cancelReason(b) then
            if confirm and b.phase == confirmPhase then
                if Ride.driverCancel(b,cancellation) then
                    confirm=false
                else
                    cancellation=Ride.cancelPreview(b)
                    confirm=cancellation~=nil
                end
            else
                cancellation=Ride.cancelPreview(b)
                confirm, confirmPhase = cancellation~=nil, b.phase
            end
            second = false
        end
    end
end

function M.back(): boolean
    if not view.open then return false end
    if Dev.vanOpen then
        if Dev.vans.active() then return false end
        Dev.vans.close()
        Dev.vanOpen=false
        nextPress=U.clock+0.2
        return true
    end
    if Benefits.active then Benefits.back() nextPress=U.clock+0.2 return true end
    Guard.pending=nil
    if firstGuide and not welcome and not shown and not settingsOpen then
        skipGuide,confirmSkip=not skipGuide,false
    elseif Dev.stopping then Dev.stopping,Dev.stopYes=false,false
    elseif updatesOpen then updatesOpen=false
    elseif settingsOpen then
        if systemOpen then systemOpen=false
        elseif Help.active() then settingsOpen=Help.back()
        elseif restoring then restoring=false
        elseif configRow>0 then configRow=0
        else settingsOpen=false end
    elseif Dev.sheet>=0 then Dev.sheet=-1
    elseif Dev.review then Dev.review=false
    elseif navFocus~=BODY then navFocus=BODY
    elseif page==1 and Profiles.dev() and not submenu and not bookingOpen and (Dev.tab~=0 or focus<2) then Dev.openTab(0)
    elseif (welcome or (page==4 and cursor==3 and submenu and mode=="slots")) and focus==4 then focus=pendingDriver
    elseif welcome then return false
    elseif confirm then confirm,second=false,false
    elseif bookingOpen then bookingOpen,second=false,false
    elseif history and detailMode==3 and cursor~=3 then detailMode=1
    elseif history and fromList then detailMode,fromList=2,false loadList()
    elseif history then history=false if cursor==1 then loadList() end
    elseif page==4 and cursor==2 and submenu and safetyHome then switchPage(1)
    elseif page==4 and cursor==3 and submenu then leaveProfiles()
    elseif bookingDialog~="" then bookingDialog=""
    elseif bookingRow>0 then bookingRow=0 if cursor==6 then submenu=false end
    elseif submenu then submenu=false if page==1 then cursor=if Profiles.dev() then 5 else 2 end
    elseif page~=1 then Dev.returnHome()
    else return false end
    nextPress=U.clock+0.2
    return true
end

local function chooseService()
    if Offer.pending() or Ride.trip() then feedback("Respond on Home first") return end
    if atPump and cursor==2 then return end
    if cursor==3 then Services.mode=Services.mode%#Services.modes+1 return end
    if cursor==4 then Services.stop() switchPage(1) return end
    local cab=Ride.serviceCab()
    local hit=nearby[if cursor==1 then "Fuel" else "Repair"]
    if not cab or not hit or Services.mission then feedback("Navigation unavailable") return end
    Services.start(cab,hit.point)
    switchPage(1)
end

-- Menu model shared with the phone event handler. Select is consumed once.
function M.select(toggle: () -> (), ready:boolean?)
    if not view.open or U.clock < nextPress or U.paused() then return end
    if current() ~= shown then return end
    if shown and not rendered then
        -- Only the current booking may use a painted, submitted surface.
        -- Recheck the handset on both cancellation presses. bookingSelect
        -- still enforces the stop, phase and explicit second choice.
        if not Guard.actionFrame or not Guard.phoneOpen() then return end
        if shown~=Offer.peek() and (shown~=Ride.trip() or not Phone.tripSurface(H.player_ped())) then return end
    end
    nextPress = U.clock + 0.2
    if Dev.vanOpen then
        if Dev.vanArmed and Guard.actionFrame and Profiles.dev() and not locked() then
            Dev.vanArmed=false
            if Dev.vanRow~=2 or Dev.vans.options()==1 then Dev.vans.choose(Dev.vanRow) end
        end
        return
    end
    if Benefits.active then Benefits.choose() return end
    if firstGuide and not welcome and not shown and not settingsOpen then
        if skipGuide and not confirmSkip then skipGuide=false return end
        firstGuide,guidePending,skipGuide,confirmSkip=false,false,false,false
        local ok,saved=pcall(vise.storage.set,GUIDE_KEY,{seen=true})
        if not ok or saved~=true then feedback("Guide preference saved for this session only") end
        return
    end
    if updatesOpen then
        updatesOpen=false
        if shown then switchPage(1) bookingOpen=true end
        return
    end
    if Dev.stopping then
        Dev.stopping=false
        if Dev.stopYes and view.online and ready~=false and not shown then toggle() end
        Dev.stopYes=false
        return
    end
    if navFocus~=BODY then
        updatesOpen,settingsOpen=navFocus==UPDATES,navFocus==SETTINGS
        navFocus,settingIndex=BODY,1
        return
    end
    if settingsOpen then
        if systemOpen then Pref.reload() elseif Help.active() then Help.select() else changeSetting(1) end
        return
    end
    if page==1 then
        if bookingOpen and shown then bookingSelect()
        elseif submenu then chooseService()
        elseif Profiles.dev() and (Dev.tab~=0 or focus<2 or Dev.review) then chooseTool()
        elseif Profiles.dev() and cursor==6 then
            if locked() then feedback("Go offline first") return end
            Dev.vanOpen,Dev.vanRow,Dev.vanArmed=true,1,false
        elseif Profiles.dev() and cursor==2 then Dev.openTab(1)
        elseif Profiles.dev() and cursor==4 then
            Dev.openTab(3)
            if not locked() then focus=3 end
        elseif cursor==3 then
            switchPage(3)
            if Profiles.dev() then Dev.homeReturn=3 end
        elseif cursor==2 or cursor==5 then
            if shown or Offer.pending() then feedback("Finish your ride first") return end
            local cab=Ride.serviceCab()
            nearby=Services.nearest(if cab then U.position(cab) else nil)
            cursor,submenu=1,true
            checkPump()
        elseif shown then
            bookingOpen,second=true,false
            shown.keep,shown.protectionFailed=nil,nil
        elseif Career.status() then switchPage(4) cursor,submenu,safetyHome=2,true,true
        elseif Profiles.dev() and view.online then Dev.stopping,Dev.stopYes=true,false
        elseif Profiles.dev() and Services.active then Services.stop()
        else
            -- Repeated Select events can outpace the phone's visible status.
            -- Only the Home shift card needs a quiet gap before reversing it.
            if not Guard.actionFrame then
                U.log("phone screen: shift tap ignored without a completed frame")
                return
            end
            local repeatShift=U.clock<Guard.shiftUntil
            Guard.shiftUntil=U.clock+0.45
            if repeatShift then return end
            toggle()
            Dev.probeAt=0
        end
        return
    end
    if page==4 then
        if cursor==3 then
            if submenu then chooseProfile()
            elseif locked() then feedback("Go offline and end navigation first")
            else
                submenu=true
                profilePage("slots",Profiles.id)
            end
        elseif cursor==8 then
            settingsOpen=true
            Help.open(true)
        elseif cursor==7 and not submenu then
            submenu,achievementsOpen=true,false
            Guard.paymentReview=Stats.paymentReview()
        elseif cursor==6 and not submenu then submenu,bookingRow=true,1
        elseif cursor==2 then
            if submenu and safetyHome then switchPage(1)
            else submenu,safetyLog,safetyHome=not submenu,false,false end
        elseif cursor==1 then Benefits.open()
        elseif cursor==4 or cursor==5 then Benefits.open(cursor-2)
        elseif bookingRow==0 then bookingRow=1
        elseif bookingDialog=="preset" then changeBooking(1)
        elseif bookingDialog~="" then bookingDialog=""
        elseif bookingRow==4 then Benefits.open()
        elseif bookingRow==5 then M.back()
        elseif bookingRow==6 then bookingDialog="info"
        else changeBooking(1) end
        return
    end
    if page==3 then
        if not history and cursor==1 and Journal.count==0 then Dev.returnHome() return end
        if not history then
            history,detailMode,fromList=true,cursor,false
            if cursor~=1 or index<1 then index=Journal.count end
            receipt=if index>0 and (detailMode==1 or detailMode==3) then Journal.read(index) else nil
            if detailMode==2 then loadList() elseif detailMode==4 then insights=Journal.insights() end
        elseif detailMode==2 and index>0 then
            receipt=listRows[index]
            detailMode,fromList=1,true
        elseif detailMode==1 and receipt then detailMode=3
        elseif detailMode==3 and cursor~=3 then detailMode=1
        elseif fromList then
            detailMode,fromList=2,false
            loadList()
        else history=false if cursor==1 then loadList() end end
        return
    end
    if Offer.pending() then feedback("Respond on Home first") return end
    refresh(false)
    local row = profile.rows[cursor]
    if not row then return end
    if row.why then feedback(row.why) return end
    if not Tiers.toggle(row) then feedback("Could not save ride type") return end
    feedback(Config.rideName(row.name)..(if row.on then " disabled" else " enabled"))
    refresh(true)
end

local function pressed(key: number, pad: string): boolean
    return vise.input.just_pressed(key) or (vise.input :: any).pad_just_pressed(pad)
end

local function navigate()
    sync()
    if not shown and U.clock<view.opened_at+SPLASH then
        if pressed(38,"DPAD_UP") then
            view.opened_at=U.clock-SPLASH-FADE
            nextPress=U.clock+0.2
            settingsOpen,settingIndex=true,1
        end
        return
    end
    if firstGuide and not welcome and not shown and not settingsOpen then
        if skipGuide and (pressed(38,"DPAD_UP") or pressed(40,"DPAD_DOWN")) then confirmSkip=not confirmSkip end
        return
    end
    if Dev.stopping then
        if pressed(38,"DPAD_UP") or pressed(40,"DPAD_DOWN") then Dev.stopYes=not Dev.stopYes end
        return
    end
    if updatesOpen then return end
    if settingsOpen then
        if systemOpen then return end
        local dy=if pressed(38,"DPAD_UP") then -1 elseif pressed(40,"DPAD_DOWN") then 1 else 0
        local dx=if pressed(37,"DPAD_LEFT") then -1 elseif pressed(39,"DPAD_RIGHT") then 1 else 0
        if Help.active() then
            if dx~=0 or dy~=0 then Help.move(dx,dy) end
        elseif configRow>0 then
            if dy~=0 then
                restoring=false
                Guard.pending=nil
                configRow=(configRow-1+dy)%configurationCount()+1
            elseif dx~=0 and configRow<configurationCount() then changeSetting(dx) end
        else settingIndex=(settingIndex-1+dy)%#settingsOrder+1 end
        return
    end
    local up=pressed(38,"DPAD_UP")
    local down=pressed(40,"DPAD_DOWN")
    if Dev.vanOpen then
        if not Profiles.dev() or locked() then switchPage(1) return end
        if up or down then
            Dev.vanRow=(Dev.vanRow-1+(if up then -1 else 1))%6+1
            Dev.vanArmed=false
        end
        return
    end
    if Benefits.active then
        if Benefits.epoch~=Profiles.epoch or Benefits.generation~=Stats.generation() then
            switchPage(1)
        elseif up or down then Benefits.move(if up then -1 else 1) end
        return
    end
    if Dev.sheet>=0 or Dev.review then
        local dx=if pressed(37,"DPAD_LEFT") then -1 elseif pressed(39,"DPAD_RIGHT") then 1 else 0
        if up or down or dx~=0 then devMove(dx,if dx~=0 then 0 elseif up then -1 else 1) end
        return
    end
    if bookingRow>0 then
        local dx=if pressed(37,"DPAD_LEFT") then -1 elseif pressed(39,"DPAD_RIGHT") then 1 else 0
        if bookingDialog=="preset" then
            if dx~=0 and Pref.preset(bookingRow-7,Stats.now) then BookingMenu.replace=not BookingMenu.replace end
        elseif bookingDialog~="" then return
        elseif up or down then
            local index=table.find(BookingMenu.order,bookingRow) or 1
            bookingRow=BookingMenu.order[(index-1+(if up then -1 else 1))%#BookingMenu.order+1]
        elseif dx~=0 and ((bookingRow==2 and (Profiles.dev() or Career.benefits(Stats.now).reducedPool))
            or (bookingRow==3 and (Profiles.dev() or Career.benefits(Stats.now).lengthChoice))
            or (bookingRow==7 and not Profiles.dev() and Career.benefits(Stats.now).preferredPurpose)) then changeBooking(dx)
        elseif dx~=0 and (bookingRow==5 or bookingRow==6) then bookingRow=if dx<0 then 5 else 6 end
        return
    end
    if welcome or (page==4 and cursor==3 and submenu and mode=="slots") then
        if up or down then
            focus=(focus-1+(if up then -1 else 1))%profileCount()+1
            if focus==3 and not Pref.values.developer then focus=if up then 2 else 4 end
            if focus<=3 then pendingDriver=focus end
            notice=""
        end
        return
    end
    if page==1 and submenu then
        if U.clock>=checkedAt then
            local cab=Ride.serviceCab()
            nearby=Services.nearest(if cab then U.position(cab) else nil)
            checkPump()
            checkedAt=U.clock+1.5
        end
    elseif page==1 or page==2 then
        -- The offline gate already inspects the cab. Avoid a second vehicle scan.
        if page==2 or not Profiles.dev() or view.online or shown or not mainPage() then refresh(false) end
    end
    if mainPage() then
        -- Keep shortcuts out of confirmations, bookings, receipts and setup.
        local pad=vise.input :: any
        local lb,rb=pad.pad_just_pressed("LB"),pad.pad_just_pressed("RB")
        if lb or rb then
            -- VISE reserves the combined bumpers for its mods menu.
            if (lb and rb) or (pad.pad_is_down and pad.pad_is_down(if lb then "RB" else "LB")) then return end
            switchPage(page+(if lb then -1 else 1))
            return
        end
        local options=pressed(88,"X")
        if options or pressed(89,"Y") then
            settingsOpen=options
            updatesOpen=not settingsOpen
            navFocus,settingIndex=BODY,1
            nextPress=U.clock+0.2
            return
        end
        -- Activity has a horizontal section selector and two vertical actions in Insights.
        local first=if page==3 then math.min(cursor,3) else 1
        local last=if page==2 then #profile.rows elseif page==3 then (if first==3 then 4 else first) elseif page==4 then 8 else 3
        local delta=if pressed(37,"DPAD_LEFT") then -1 elseif pressed(39,"DPAD_RIGHT") then 1 else 0
        if delta~=0 then
            if navFocus==UPDATES or navFocus==SETTINGS then
                navFocus=if delta<0 then UPDATES else SETTINGS
            elseif page==1 and Profiles.dev() then
                devMove(delta,0)
            elseif page==1 and cursor>=2 then
                cursor=if delta<0 then 2 else 3
            elseif page==3 then
                cursor=(first-1+delta)%3+1
            end
            return
        end
        if navFocus==UPDATES then
            if up then navFocus=SETTINGS elseif down then navFocus=BODY end
            return
        elseif navFocus==SETTINGS then
            if down then navFocus=UPDATES end
            return
        end
        if page==1 and Profiles.dev() then
            if up or down then devMove(0,if up then -1 else 1) end
            return
        end
        if page==3 and cursor==1 and Journal.count>0 and (down or (up and index<Journal.count)) then
            index=math.clamp(index+(if down then -1 else 1),1,Journal.count)
            if index>newest or index<=newest-PAGE_SIZE then loadList() end
            return
        end
        if up and cursor==first then
            if page~=2 then navFocus=UPDATES end
            return
        end
        if down and cursor==last then return end
    end
    if history and (detailMode==2 or detailMode==4) then
        if detailMode==2 and pressed(39,"DPAD_RIGHT") then detailMode,insights=4,Journal.insights() return end
        if detailMode==4 and pressed(37,"DPAD_LEFT") then detailMode=2 loadList() return end
    end
    if page==1 and bookingOpen and shown and shown==Offer.peek() then
        local left,rightKey=pressed(37,"DPAD_LEFT"),pressed(39,"DPAD_RIGHT")
        if left or rightKey or up or down then
            local b=shown
            local keep=b.preview and b.preview.declines>0
            local i=if not second then 2 elseif b.keep then 1 else 0
            if left then i=math.max(0,i-1)
            elseif rightKey then i=math.min(2,i+1)
            else i=(i+(if up then -1 else 1))%3 end
            if i==1 and not keep then i=if left then 0 elseif rightKey then 2 elseif second then 2 else 0 end
            b.protectionFailed=nil
            b.keep=if i==1 then b.preview else nil
            second=i~=2
            return
        end
    end
    if not up and not down then return end
    if page==4 and submenu and cursor==2 then safetyLog=down return end
    if page==4 and submenu and cursor==7 and bookingRow==0 then achievementsOpen=down return end
    if history then
        if detailMode==4 then return end
        local before=index
        if up then index=math.min(index+1,Journal.count)
        elseif index>1 then index-=1 end
        if index~=before then
            if detailMode==2 then
                if index>newest or index<=newest-PAGE_SIZE then loadList() end
            else receipt=Journal.read(index) end
        end
    elseif page==3 then cursor=if up then 3 else 4
    elseif page==1 and submenu then
        cursor=(cursor-1+(if up then -1 else 1))%4+1
        if atPump and cursor==2 then cursor=if up then 1 else 3 end
    elseif page==4 and submenu and cursor==3 then
        focus=(focus-1+(if up then -1 else 1))%profileCount()+1
        notice=""
    elseif page==4 and not submenu then
        local pos=table.find(careerOrder,cursor) or 1
        cursor=careerOrder[(pos-1+(if up then -1 else 1))%#careerOrder+1]
    elseif page==1 and not bookingOpen then
        cursor=(cursor-1+(if up then -1 else 1))%3+1
    elseif page==1 and bookingOpen then
        second=not second
    elseif page==2 then
        local count=#profile.rows
        cursor=(cursor-1+(if up then -1 else 1))%count+1
    end
end

-- Every tick: our display on the phone while our screen is open, the phone's own back otherwise.
function M.tick()
    Phone.load()
    Phone.game_release()
    if not view.open then
        Phone.detach()
        return
    end
    hold_navigation()
    navigate()
    local me = H.player_ped()
    local c=Guard.pending
    if c then c.painted,c.armed=false,false end
    if not me then
        rendered,Guard.actionFrame=false,false
        Phone.detach()
    else
        local verified,painted=Phone.frame(me,paint)
        rendered=verified==true
        Guard.actionFrame=rendered or painted==true
    end
    if Dev.vanOpen then
        local input=vise.input :: any
        Dev.vanArmed=Guard.actionFrame and input.is_down~=nil and input.pad_is_down~=nil
            and input.is_down(13)==false and input.pad_is_down("A")==false
    end
    if c and Guard.pending==c then
        if not Guard.valid(c,true) then Guard.invalidate() return end
        -- The opening Select cannot confirm, even with repeated queue messages.
        -- Require a neutral frame on the destructive row before a fresh press.
        local input=vise.input :: any
        if c.painted and not c.first and input.is_down and input.pad_is_down then
            c.armed=input.is_down(13)==false and input.pad_is_down("A")==false
        end
        c.first=false
    end
end

function M.canPage(): boolean
    return view.open and rendered and mainPage() and (shown ~= nil or U.clock >= view.opened_at + SPLASH + FADE)
        and not U.paused()
end

function M.unload()
    Guard.invalidate()
    Phone.detach()
    Phone.game_release(true)
end

return M
