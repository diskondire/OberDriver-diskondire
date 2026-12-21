--!strict
-- Native phone surface. The borrowed Settings page supplies navigation events.
local Pump=require("rdyeme_pump")
local Profiles=require("rdyeme_profiles")
local Career=require("rdyeme_career")
local Services = require("rdyeme_services")
local Demand = require("rdyeme_demand")
local H = require("vise_helpers")
local Text = require("rdyeme_text")
local Cabs = require("rdyeme_cabs")
local Tiers = require("rdyeme_tiers")
local Stats = require("rdyeme_stats")
local Phone = require("rdyeme_phone")
local Pics = require("rdyeme_area_pics")
local U = require("rdyeme_util")

local Ride = require("rdyeme_ride")
local Offer = require("rdyeme_offer")
local Config = require("rdyeme_config")
local M = {}

local SPLASH, FADE = 2.35, 0.15
local firstLaunch=true

-- The phone's display takes these as linear light and shows them far brighter: 1 as about 13, 3 as 28, 100 as 168.
local BG = { 2, 1, 5 }
local CARD = { 6, 4, 14 }
local PILL = { 15, 10, 31 }
local WHITE = { 244, 235, 255 }
local SELECTED = { 32, 14, 72 }
local GREY = { 139, 123, 173 }
local GREEN = { 20, 218, 137 }
local PINK = { 249, 34, 116 }
local RED = { 255, 55, 46 }
local STREETS = { 7, 4, 18 }
-- The game's photos darkened, so that they look as they do elsewhere and leave the words to be read.
local PHOTO = { 70, 70, 70 }

-- What stands before a caption: a picture of the game's (its key, the part of it that is drawn on), and a drawing of our
-- own where VISE cannot give single pictures. Grey like the captions: in colour they drew the eye from the figures (user
-- 12-18); colour is left to the area's photo and lettering and to the status dot.
type Icon = { key: string, box: { number }, own: string }
local ICONS: { [string]: Icon } = {
    jobs = { key = "0x45EFAC564657A2B2", box = { 0.094, 0.094, 0.906, 0.906 }, own = "case" }, -- vise-validate: ignore
    money = { key = "0x87E97F22E7FB9797", box = { 0.188, 0.172, 0.812, 0.828 }, own = "coins" }, -- vise-validate: ignore
    way = { key = "0x54ED4403C2C3E1D0", box = { 0.000, 0.000, 1.000, 1.000 }, own = "pin" }, -- vise-validate: ignore
    streak = { key = "0x4251C4699AF180FF", box = { 0.000, 0.000, 1.000, 1.000 }, own = "cup" }, -- vise-validate: ignore
    place = { key = "0xC91C9C8D7A02DCB5", box = { 0.094, 0.000, 0.891, 1.000 }, own = "pin" }, -- vise-validate: ignore
}

-- An icon, its drawing `size` high or wide around cx, cy.
local function icon(what: string, cx: number, cy: number, size: number, a: number)
    local i = ICONS[what]
    local b = i.box
    local w, h = b[3] - b[1], b[4] - b[2]
    local k = size / math.max(w, h)
    if not Phone.game_image(i.key, cx - w * k / 2, cy - h * k / 2, w * k, h * k, GREY, a, b[1], b[2], b[3], b[4]) then
        Phone.drawing(i.own, cx - size / 2, cy - size / 2, size, size, GREY, a)
    end
end

type View = { open: boolean, opened_at: number, online: boolean }
local view: View = { open = false, opened_at = 0, online = false }

function M.available(): boolean
    return Phone.ready()
end

local cursor = 0
local Journal = require("rdyeme_journal")
local Pref = require("rdyeme_preferences")
local pages={"Home","Ride Types","Activity","Career"}
local page=1
local submenu=false
local settingsOpen=false
local settingIndex=1
local bookingOpen=false
local bookingRow=0
local welcome=true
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
end
local insights:any=nil
local inline=""
local messageUntil=0
local function feedback(text:string)
    inline,messageUntil=text,U.clock+2.5
end
local history = false
local detailMode=1
local listRows: any={}
local newest=0
local fromList=false
local index = 0
local function loadList()
    listRows={}
    newest=Journal.count-math.floor((Journal.count-index)/8)*8
    for n=newest,math.max(1,newest-7),-1 do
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
local shown: any = nil
local rendered = false

local function switchPage(n: number)
    bookingRow=0
    settingsOpen,bookingOpen=false,false
    profilePage("slots")
    submenu=false
    messageUntil=0
    page=(n-1)%#pages+1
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
    if veh then v.condition,v.body,v.engine = require("rdyeme_condition").inspect(veh) end
    profile = Tiers.classify(v)
    profile.condition,profile.body,profile.engine = v.condition,v.body,v.engine
    if veh ~= lastVehicle or force then
        U.log(string.format("dashboard %s %s %s", tostring(v.model), profile.name, profile.reason or profile.rank))
    end
    lastVehicle = veh
end

function M.show(open: boolean, online: boolean)
    if open and not view.open then
        history = false
        view.opened_at = if firstLaunch then U.clock else U.clock-SPLASH-FADE
        firstLaunch=false
        switchPage(1)
        if Pref.values.chooseEveryOpen and not online and not Ride.busy() and not Offer.pending() and not Services.active then
            welcome=true
        end
        if welcome and not online then
            switchPage(4)
            cursor,submenu=3,true
            focus=Profiles.id
        end
        shown, confirm, second, rendered = nil, false, false, false
        nextPress = math.max(nextPress,view.opened_at + SPLASH)
        refresh(true)
    end
    view.open, view.online = open, online
end

-- The phone's own line with the clock shows on its home screen only: the surface is ours from edge to edge.
local LEFT, RIGHT, BOTTOM = 40, 650, 1160

-- The captions of the cards share one size: what the longest of them can have on its line.
local ICON, GAP, PAD, CAPTION = 38, 12, 26, 22
local function caption_size(captions: { string }, room: number): number
    local size = CAPTION
    for _, s in captions do
        size = math.min(size, Phone.fit(s, "regular", CAPTION, room))
    end
    return size
end

local function card(x: number, y: number, w: number, h: number, what: string, words: string, size: number, value: string, a: number)
    Phone.round_rect(x, y, w, h, 28, CARD, a)
    local cy = y + h * 0.3
    icon(what, x + PAD + ICON / 2, cy, ICON, a)
    Phone.line(x + PAD + ICON + GAP, cy, words, "regular", size, GREY, a)
    Phone.line(x + PAD, y + h * 0.69, value, "bold", Phone.fit(value, "bold", 50, w - 2 * PAD), WHITE, a)
end

-- The card of the area most visited: its photo on the right, fading into the card, its name (or the game's lettering
-- for it) over it.
local function area_card(x: number, y: number, w: number, h: number, words: string, size: number, name: string, pic: any,
    a: number)
    Phone.round_rect(x, y, w, h, 28, CARD, a)
    local photo = if pic ~= nil then pic.photo else nil
    if photo ~= nil then
        local pw = h * 2.6
        local px = x + w - pw
        if Phone.game_image(photo.key, px, y, pw, h, PHOTO, a, photo.u1, photo.v1, photo.u2, photo.v2) then
            Phone.fade_left(px, y, pw * 0.75, h, CARD, a)
            Phone.round_right(px, y, pw, h, 28, BG, a)
        end
    end
    local cy = y + h * 0.3
    icon("place", x + PAD + ICON / 2, cy, ICON, a)
    local tx = x + PAD + ICON + GAP
    Phone.line(tx, cy, words, "regular", Phone.fit(words, "regular", size, 340), GREY, a)
    local logo = if pic ~= nil then pic.logo else nil
    local k = if logo ~= nil then logo.scale or 1 else 1
    if logo ~= nil and Phone.game_image(logo.key, x + PAD - 4, y + h * 0.69 - 28 * k, (logo.u2 - logo.u1) * 224 * k, 56 * k,
        WHITE, a, logo.u1, 0, logo.u2, 1) then
        return
    end
    Phone.line(x + PAD, y + h * 0.69, name, "semibold", Phone.fit(name, "semibold", 37, w - 2 * PAD), WHITE, a)
end

local function splash(a: number)
    local mid = Phone.W / 2
    Phone.drawing("mark",mid-150,308,300,300,WHITE,a)
    Phone.line(mid,684,Text.TITLE,"semibold",Phone.fit(Text.TITLE,"semibold",54,610),WHITE,a,"center")
    Phone.line(mid,764,if Pref.values.humour then "Going places. At your expense." else "Driver dashboard","medium",30,PINK,a,"center")
end

local CAR_X, CAR_Y = 510, 207
local function label(x: number, y: number, words: string, size: number, width: number, color: Phone.Colour, a: number)
    Phone.line(x, y, words, "semibold", Phone.fit(words, "semibold", size, width), color, a)
end

local function tabs(a: number)
    Phone.rect(LEFT,1141,610,2,PILL,a)
    for i,name in pages do
        local x=LEFT+152.5*(i-1)
        if page==i then
            Phone.round_rect(x+2,1148,148,45,14,SELECTED,a)
            Phone.rect(x+22,1141,108,5,PINK,a)
        end
        Phone.line(x+76,1170,name,"semibold",Phone.fit(name,"semibold",23,138),if page==i then GREEN else GREY,a,"center")
    end
end

-- Keep the storage and policy indices independent of their display order.
local settingsOrder={11,10,8,5,1,2,3,4,6,7,9}
local section: {[number]:string}={[1]="General",[3]="Notifications",[6]="Gameplay"}
local function settings(a: number)
    label(LEFT,165,"Settings",33,610,WHITE,a)
    local y=177
    for i,id in settingsOrder do
        local item=Pref.items[id]
        if section[i] then
            y+=42
            label(LEFT,y,section[i],23,610,PINK,a)
        end
        y+=59
        local selected=i==settingIndex
        Phone.round_rect(LEFT,y-26,610,52,14,if selected then SELECTED else CARD,a)
        label(63,y,item[2],26,312,WHITE,a)
        local state=Pref.label(item[1])
        Phone.line(623,y,state,"semibold",Phone.fit(state,"semibold",25,242),if selected then GREEN else WHITE,a,"right")
    end
    label(LEFT,1018,Pref.items[settingsOrder[settingIndex]][4],24,610,GREEN,a)
    label(LEFT,1092,"Select   Change       Back   Return",23,610,GREY,a)
end

local function button(y: number, words: string, focus: boolean, danger: boolean, a: number)
    Phone.round_rect(LEFT, y - 44, 610, 88, 36, if focus then SELECTED else CARD, a)
    if focus then Phone.rect(67, y - 18, 6, 36, PINK, a) end
    label(92, y, words, 32, 510, if danger then RED elseif focus then GREEN else WHITE, a)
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
    label(LEFT,822,if Services.active and Services.active.waiting then "Awaiting repair" elseif Services.active then "GPS   /   "..Services.active.point.name else "Select a location to start GPS",25,610,GREEN,a)
    button(929,if Services.active then "End navigation" else "Return Home",cursor==4,false,a)
    label(LEFT,1027,if U.clock<messageUntil then inline else "A stop can add up to "..Config.stops.maximum.."s to pickup",24,610,GREY,a)
    label(LEFT,1090,"Up / Down   Choose      Back   Return",23,610,WHITE,a)
end

local function serviceStatus(): string
    local n = #profile.enabled
    return profile.reason or (Config.rideName(profile.rank).."   /   "..n..(if n==1 then " ride type enabled" else " ride types enabled"))
end

local function dashboard(a: number)
    local n=profile.condition
    local tint = if not n then GREY elseif n>=85 then GREEN elseif n>=60 then {220,110,10} else RED
    local function percent(value: number?): string
        return if value then tostring(value).."%" else "--"
    end
    if page==1 then
        local rides,money=Stats.today()
        Phone.round_rect(LEFT,145,610,244,30,CARD,a)
        label(66,191,"TODAY   /   "..rides..(if rides==1 then " trip" else " trips"),23,302,PINK,a)
        label(408,191,"DRIVER RATING",23,215,GREY,a)
        label(66,260,Text.money(money),70,318,WHITE,a)
        label(408,260,Stats.rating(),38,218,GREEN,a)
        Phone.rect(66,310,558,2,PILL,a)
        label(66,348,profile.name,25,320,WHITE,a)
        label(400,348,"Health  "..percent(n),24,222,tint,a)
        label(LEFT,420,serviceStatus(),24,610,if profile.reason then RED else GREY,a)
        local level,delay=Stats.dispatch()
        local d=Demand.current()
        local tone=if d.rate>=2 then RED elseif d.rate>=1.5 then {235,90,8} elseif d.rate>=1.25 then {235,175,25} elseif d.rate>1 then GREEN else GREY
        Phone.round_rect(LEFT,457,610,175,24,CARD,a)
        label(64,498,d.level.." demand",30,328,WHITE,a)
        label(414,498,string.format("%.2fx surge",d.rate),29,216,tone,a)
        label(64,548,d.reason,26,552,tone,a)
        label(64,596,if Profiles.dev() then "Test mode   /   One request per tap" else string.format("%s   /   Dispatch wait %d-%ds",level,d.low+delay,d.high+delay),23,555,GREY,a)
        local hold=Career.status()
        local daily,weekly=Stats.progress()
        local c=Config.career
        label(LEFT,669,string.format("Today  %d/%d  +$%d      Week  %d/%d  +$%d",daily,c.daily[1],c.daily[2],weekly,c.weekly[1],c.weekly[2]),24,610,PINK,a)
        local status=hold or (if shown then "Booking in progress" elseif not view.online then "Offline"
            elseif Services.paused() then "Requests paused" elseif profile.reason then "Online   /   Waiting for eligibility"
            else "Searching for riders")
        label(LEFT,722,status,29,610,if hold then RED else GREEN,a)
        button(806,if shown then "Open booking" elseif hold then "View suspension" elseif Profiles.dev() then (if view.online then "Cancel search" else "Generate request") elseif view.online then "Go offline" else "Go online",cursor==1,hold~=nil,a)
        button(905,"Fuel & repair",cursor==2,false,a)
        button(1004,"Settings",cursor==3,false,a)
        local hint=if U.clock<messageUntil then inline elseif hold then Career.reason()
            elseif Services.active and Services.active.waiting then "Awaiting repair"
            elseif Services.active then "GPS   /   "..Services.active.point.name
            elseif Profiles.dev() then "Close phone after generating. No real payouts."
            elseif view.online and profile.reason then profile.reason
            else "Up / Down   Choose      Left / Right   Pages"
        label(LEFT,1090,hint,23,610,GREY,a)
        return
    end
    Phone.round_rect(LEFT,143,610,247,26,CARD,a)
    label(66,185,profile.name,34,395,WHITE,a)
    label(480,185,"Health "..percent(n),22,147,tint,a)
    label(66,248,"Body "..percent(profile.body).."   Engine "..percent(profile.engine).."   Usable seats "..tostring(profile.usable or "--"),24,550,GREY,a)
    Phone.rect(66,290,557,10,PILL,a)
    if n and n>0 then Phone.rect(66,290,557*n/100,10,tint,a) end
    label(66,343,serviceStatus(),26,550,if profile.reason then RED else GREEN,a)
    label(LEFT,433,"Ride Types",32,610,WHITE,a)
    label(LEFT,479,"Choose the types of rides you want to accept.",24,610,GREY,a)
    for i, row in profile.rows do
        local y = 546 + (i - 1) * 72
        local focus = cursor == i
        if focus then
            Phone.round_rect(LEFT, y - 33, 610, 66, 18, SELECTED, a)
            Phone.rect(LEFT + 6, y - 16, 5, 32, GREEN, a)
        end
        local color = if focus then WHITE elseif row.why then GREY else WHITE
        label(60, y, Config.rideName(row.name), 29, 220, color, a)
        label(286, y, string.format(if row.name=="Saver" then "%.2fx" else "%.1fx", row.rate), 24, 81, color, a)
        local state = row.why or (if row.on then "ON" else "OFF")
        label(390, y, state, 23, 243, if row.on then GREEN elseif focus then WHITE else GREY, a)
    end
    label(LEFT,1040,if U.clock<messageUntil then inline elseif shown then "Changes apply to future requests" elseif #profile.enabled==0 then "Enable an eligible ride type to receive offers" else "Select   Toggle ride type",24,610,GREEN,a)
    label(LEFT,1095,"Up / Down   Choose      Left / Right   Pages",23,610,GREY,a)
end

local function report(a: number)
    local level=Stats.dispatch()
    local d,s=Config.dispatch,Stats.now
    local rating=if s.reviews>0 then tonumber(string.format("%.2f",s.stars/s.reviews)) or 0 else 0
    local grace=Journal.grace(s.stars,s.reviews)
    local qualified=s.reviews>=d.minimumReviews
    label(LEFT,165,"DRIVER RATING",23,600,PINK,a)
    label(LEFT,241,if s.reviews>0 then Stats.rating() else "Unrated",53,357,WHITE,a)
    label(407,225,level,32,235,GREEN,a)
    label(407,273,s.reviews..(if s.reviews==1 then " review" else " reviews"),23,235,GREY,a)
    Phone.round_rect(LEFT,321,610,196,26,CARD,a)
    local nextGoal,progress="High Priority unlocked",1
    if not qualified then
        nextGoal=string.format("Build your profile   /   %d of %d reviews",s.reviews,d.minimumReviews)
        progress=s.reviews/d.minimumReviews
    elseif rating<d.standard then
        nextGoal=string.format("Standard Priority at %.2f",d.standard)
        progress=rating/d.standard
    elseif grace==0 then
        nextGoal=string.format("Late Pickup Protection at %.2f",Config.pickup.minimumRating)
        progress=rating/Config.pickup.minimumRating
    elseif rating<d.priority then
        nextGoal=string.format("High Priority at %.2f",d.priority)
        progress=rating/d.priority
    end
    label(67,362,if level=="High Priority" then "MILESTONE REACHED" else "NEXT MILESTONE",22,550,GREY,a)
    label(67,416,nextGoal,32,550,WHITE,a)
    Phone.rect(68,466,550,10,PILL,a)
    if progress>0 then Phone.rect(68,466,550*math.min(1,progress),10,GREEN,a) end
    label(LEFT,577,"DRIVER BENEFITS",23,610,GREY,a)
    local function benefit(y:number,title:string,word:string,active:boolean)
        label(LEFT,y,title,26,330,WHITE,a)
        Phone.line(RIGHT,y,word,"semibold",Phone.fit(word,"semibold",25,260),if active then GREEN else GREY,a,"right")
    end
    benefit(625,"Dispatch",level,level=="High Priority" or level=="Standard Priority")
    benefit(682,"Late Pickup Protection",if grace>0 then "+"..grace.."s active" else string.format("Unlock at %.2f",Config.pickup.minimumRating),grace>0)
    benefit(739,"Ride type access",if s.rides<10 then (10-s.rides).." trial trips left" else "See Ride Types",s.rides>=10)
    label(LEFT,796,if U.clock<messageUntil then inline elseif Stats.last=="" then "Complete a job to see your review" else Stats.last,25,610,WHITE,a)
    button(879,"Partner programme",cursor==1,false,a)
    button(974,Career.status() or "Safety history",cursor==2,Career.status()~=nil,a)
    button(1069,"Driver profiles   /   "..Profiles.name(),cursor==3,false,a)
end

local stages: {[string]: string} = {
    pickup = "Drive to pickup", find = "Finding rider", wait = "Waiting for rider",
    board = "Boarding", choose_dest = "Setting route", ride = "Drive to destination",
    leave = "Trip complete",
}

local function booking(a: number)
    local b = shown
    local info = b.info
    local incoming = b == Offer.peek()
    local remaining = if incoming then Offer.visible(b) else 0
    local heading = if incoming then "NEW REQUEST" elseif confirm then "CANCEL JOB?"
        elseif Services.active and Services.active.waiting then "Awaiting repair"
        elseif Services.active then Services.active.point.kind.." stop" else stages[b.phase] or "Trip"
    if info.kind and not confirm then
        heading=heading.." / "..Config.rideName(info.kind).." / "..(if b.reduced then 1 else info.pax).." PAX"
    end
    label(LEFT, 172, heading, 28, 476, if confirm then RED else GREEN, a)
    if incoming then
        label(546, 172, tostring(remaining) .. "s", 34, 102, if remaining <= 3 then RED else WHITE, a)
        Phone.rect(LEFT, 214, 610, 6, CARD, a)
        Phone.rect(LEFT, 214, 610 * math.clamp(remaining / math.max(1,Config.window), 0, 1), 6, GREEN, a)
    end
    label(LEFT, 274, info.title, 43, 610, WHITE, a)
    local caption=b.tracker or info.note
    if b.record and b.record.journey and not b.record.closed then
        caption="Journey   /   "..b.record.journey.status
        if b.record.journey.traffic>=1 then caption..="   /   Traffic adjusted" end
    elseif incoming and Pref.values.journey then
        caption=(if caption then caption.."   /   " else "").."Journey up to +15%"
    end
    if caption then label(LEFT,324,caption,24,610,GREEN,a) end
    Phone.round_rect(LEFT, 352, 610, 336, 26, CARD, a)
    if info.via then
        local function stop(n:number,y:number,kind:string,where:string,length:string)
            local active=not incoming and n==(if b.both or b.reduced then 3 elseif b.first then 2 else 1)
            label(68,y,kind.."   /   "..length,21,550,if active then GREEN else GREY,a)
            label(68,y+43,where,31,550,WHITE,a)
        end
        stop(1,387,"PICKUP 1",info.pickup,info.near)
        stop(2,495,"PICKUP 2",info.via,info.leg)
        stop(3,603,"DESTINATION   /   TOTAL",info.destination,info.far)
    else
        label(68, 404, "PICKUP    /    " .. info.near, 24, 550, GREY, a)
        label(68, 466, info.pickup, 37, 550, WHITE, a)
        Phone.rect(68, 520, 550, 2, PILL, a)
        label(68, 568, "DESTINATION    /    " .. info.far, 24, 550, GREY, a)
        label(68, 627, info.destination, 37, 550, WHITE, a)
    end
    local level = Stats.dispatch()
    local detail = Stats.rating() .. "    /    " .. level
    if incoming then
        local bonus = Journal.grace(Stats.now.stars,Stats.now.reviews)
        detail = detail .. (if bonus>0 then "   /   +"..bonus.."s grace" else "   /   No protection")
    end
    if b.record and not b.record.arrived then detail = Journal.timer(b.record)
    elseif b.record and b.record.late>0 then detail = "Late pickup   /   -"..b.record.late.."%" end
    if confirm then
        detail = string.format("$0 payout   /   %d of 5 stars   /   Streak ends", Stats.cancelStars(b.boarded == true))
    elseif b.phase == "leave" then
        detail = Stats.last
    end
    local color = if confirm then RED else GREY
    if not confirm and b.record and not b.record.arrived then
        color = if b.record.left<=30 then RED elseif b.record.left<=60 then {220,110,10} else GREEN
    end
    if b.record and b.record.comfort and not confirm and b.phase~="leave" then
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
        label(LEFT,978,"Stop safely to let the passenger out",27,608,WHITE,a)
        return
    end
    if incoming then
        button(886, "Accept job", not second, false, a)
        button(998, "Decline", second, false, a)
    elseif b.phase == "leave" then
        label(LEFT, 915, "Passenger exiting", 34, 600, GREEN, a)
        return
    else
        local why = Ride.cancelReason(b)
        button(886, if confirm then "Keep job" elseif Services.active then "Skip stop and go to pickup" else "Driver rating", not second, false, a)
        button(998, why or (if confirm then "Confirm cancellation" else "Cancel job"), second, not why, a)
    end
    label(LEFT, 1096, "Up / Down    Select       Left / Right    Pages", 25, 605, GREY, a)
end

local function moneyField(value:number?,prefix:string?):string
    return if value then (prefix or "").."$"..value else "--"
end
local function payment(r:any):string
    if r.status=="Unconfirmed" or r.reason=="No final receipt" or not r.total then return "Unknown" end
    return moneyField(r.total)
end

local function overview(a: number)
    label(LEFT,172,"RIDE SUMMARY   /   ALL SAVES",26,600,GREY,a)
    if Journal.count==0 then
        label(LEFT,340,"No trips yet",36,600,WHITE,a)
    else
        label(54,247,"Trip",21,74,GREY,a)
        label(139,247,"Ride type",21,210,GREY,a)
        label(360,247,"km",21,85,GREY,a)
        label(455,247,"Stars",21,75,GREY,a)
        label(546,247,"Paid",21,96,GREY,a)
        local total,done=0,0
        for n=newest,math.max(1,newest-7),-1 do
            local r=listRows[n]
            local y=312+82*(newest-n)
            Phone.round_rect(LEFT,y-34,610,68,15,if n==index then SELECTED else CARD,a)
            label(54,y,"#"..n,23,76,if n==index then GREEN else WHITE,a)
            if r then
                label(139,y,Config.rideName(r.service),23,206,WHITE,a)
                label(360,y,if r.km then string.format("%.1f",r.km) else "--",23,85,GREY,a)
                label(455,y,if (r.stars or 0)>0 then tostring(r.stars) else "-",23,75,WHITE,a)
                if r.status=="Completed" and r.total then
                    total+=r.total
                    done+=1
                    label(546,y,Text.money(r.total),23,94,GREEN,a)
                else
                    label(546,y,payment(r),23,94,GREY,a)
                end
            else label(139,y,"Unavailable",23,300,GREY,a) end
        end
        label(LEFT,970,string.format("This page   /   %d completed   /   $%d",done,total),27,610,GREEN,a)
        label(LEFT,1030,"Up / Down   Browse      Select   View ride",24,610,WHITE,a)
    end
    label(LEFT,1090,"Left / Right   Back to Activity",23,610,GREY,a)
end

local function historyPage(a: number)
    if detailMode==2 then overview(a) return end
    if detailMode==4 then
        local v=insights
        label(LEFT,173,"DRIVING INSIGHTS   /   ALL SAVES",27,610,GREEN,a)
        label(LEFT,236,"Last "..v.n..(if v.n==1 then " job" else " jobs").."   /   "..v.done.." completed",31,610,WHITE,a)
        local function metric(i:number,title:string,value:string)
            local y=335+i*88
            Phone.round_rect(LEFT,y-36,610,72,17,CARD,a)
            label(62,y,title,25,320,GREY,a)
            label(390,y,value,26,240,WHITE,a)
        end
        metric(0,"Average rating",if v.reviews>0 then string.format("%.2f / 5",v.stars/v.reviews) else "--")
        metric(1,"On time before grace",if v.pickups>0 then v.onTime.." / "..v.pickups else "--")
        metric(2,"Damage free",if v.samples>0 then v.clean.." / "..v.samples else "--")
        metric(3,"Highest earnings",v.top or "--")
        metric(4,"Surge before fees","+$"..v.bonus)
        metric(5,"Deductions","-$"..v.fees)
        metric(6,"Take home","$"..v.paid)
        label(LEFT,964,v.tip or "No recurring issues recorded",24,610,GREEN,a)
        label(LEFT,1030,"Some older trips lack driving data",22,610,GREY,a)
        label(LEFT,1092,"Select   Back to Activity",23,610,WHITE,a)
        return
    end
    if detailMode==3 and receipt then
        local r=receipt
        label(LEFT,168,"RIDE PERFORMANCE   /   #"..r.id,27,610,GREEN,a)
        label(LEFT,239,Config.rideName(r.service).."  /  "..r.status,32,610,WHITE,a)
        label(LEFT,300,(r.pickup or "--")..(if r.via then "  via  "..r.via else "").."  to  "..(r.drop or "--"),25,610,GREY,a)
        local function stat(i:number,name:string,v:string)
            local y=384+82*i
            Phone.round_rect(LEFT,y-35,610,70,16,CARD,a)
            label(62,y,name,24,330,GREY,a)
            label(410,y,v,25,217,WHITE,a)
        end
        stat(0,"Passenger rating",if (r.stars or 0)>0 then r.stars.." / 5" else "--")
        stat(1,"Pickup",r.arrival or "--")
        stat(2,"Lowest / final comfort",if r.minimum and r.comfort then r.minimum.."% / "..r.comfort.."%" else "--")
        stat(3,"Impacts / damage",if r.loss and r.impacts then r.impacts.." / "..r.loss.."%" else "--")
        stat(4,"Hard turns / speeding",(if r.corners then tostring(r.corners) else "--").." / "..(if r.fast then r.fast.."s" else "--"))
        stat(5,"Tip / deductions",moneyField(r.tip).." / "..moneyField(if r.damage and r.late then r.damage+r.late+(r.fuel or 0) else nil,"-"))
        stat(6,"Take home",payment(r))
        local summary=if r.journey and r.status=="Completed" then
            string.format("%s   /   +$%d bonus   /   %ds traffic",r.journey,r.reward or 0,r.traffic or 0) else "NEXT RIDE"
        label(LEFT,965,summary,22,610,GREY,a)
        label(LEFT,1020,Journal.advice(r),26,610,GREEN,a)
        label(LEFT,1092,"Up / Down   Browse       Select   Back",23,610,WHITE,a)
        return
    end
    label(LEFT,170,"RIDE HISTORY   /   ALL SAVES",25,600,GREY,a)
    local r = receipt
    if not r then
        label(LEFT,290,if Journal.count == 0 then "No trips yet" else "Receipt unavailable",36,600,WHITE,a)
    else
        label(LEFT,235,string.format("#%d   %s",r.id,r.status),37,607,WHITE,a)
        label(LEFT,290,(r.date or "--") .. "  /  " .. (r.car or "--"),24,606,GREY,a)
        Phone.round_rect(LEFT,338,610,184,24,CARD,a)
        local kind=Config.rideName(r.kind or (if r.via then "Shared" else nil))
        local pax=if r.riders then r.riders.." PAX" else "-- PAX"
        local rate=if r.rate then string.format("%.2fx",r.rate) else "--"
        local km=if r.km then string.format("%.2f km",r.km) else "--"
        label(66,376,table.concat({Config.rideName(r.service),kind,pax,rate,km}," / "),25,550,GREEN,a)
        if r.via then
            label(66,415,"1    "..(r.pickup or "--"),23,550,WHITE,a)
            label(66,453,"2    "..r.via,23,550,WHITE,a)
            label(66,491,"To  "..(r.drop or "--"),23,550,WHITE,a)
        else
            label(66,431,"From    " .. (r.pickup or "--"),29,550,WHITE,a)
            label(66,482,"To         " .. (r.drop or "--"),29,550,WHITE,a)
        end
        local board=if r.boardSeconds then " / Boarding "..r.boardSeconds.."s" else ""
        label(LEFT,566,"Pickup "..(if r.wait then Journal.time(r.wait) else "--")..board.." / Total "..(if r.duration then Journal.time(r.duration) else "--"),25,608,GREY,a)
        local function amount(y: number, title: string, value: string, tone: any)
            label(LEFT,y,title,27,386,WHITE,a)
            Phone.line(RIGHT,y,value,"semibold",29,tone,a,"right")
        end
        amount(635,if (r.surge or 1)>1 then string.format("Fare incl. %.2fx",r.surge)..(if r.bonus then " (+$"..r.bonus..")" else "") else "Quoted fare",moneyField(r.gross),WHITE)
        amount(691,"Tip",moneyField(r.tip,"+"),GREEN)
        if (r.incentive or 0)>0 then
            amount(853,if (r.reward or 0)>0 then "Journey + partner bonuses" else "Partner bonus","+$"..((r.reward or 0)+r.incentive),GREEN)
        elseif r.journey and r.status=="Completed" then amount(853,"Journey bonus","+$"..(r.reward or 0),GREEN) end
        amount(747,"Late pickup",moneyField(r.late,"-"),GREY)
        amount(803,if (r.fuel or 0)>0 then "Damage / Fuel stop" else "Vehicle damage",
            moneyField(r.damage,"-")..(if (r.fuel or 0)>0 then " / -$"..r.fuel else ""),GREY)
        Phone.rect(LEFT,882,610,2,GREY,a)
        amount(921,if Profiles.dev() then "Simulated" else "Paid",payment(r),GREEN)
        label(LEFT,974,(r.reason or r.status)..(if r.boardIssue then " / "..r.boardIssue else ""),26,606,WHITE,a)
        local stars=if (r.stars or 0)>0 then r.stars.." / 5 stars" else "No review"
        label(LEFT,1023,stars..(if r.comfort then "    /    Comfort "..r.comfort.."%" else ""),25,600,GREY,a)
    end
    label(LEFT,1097,"Up newer   /   Down older   /   Select back",25,610,WHITE,a)
end

-- Profile controls have their own focus. Changing rows never changes a driver.
local function profileCount(): number
    if mode=="slots" then return 4 end
    if mode=="tools" then return #Profiles.tools+1 end
    if mode=="manage" then return if Profiles.id==2 then 4 else 3 end
    return 2
end
local function leaveProfiles()
    if mode=="slots" then submenu=false
    elseif mode=="reset" or mode=="delete" then
        profilePage(if Profiles.dev() then "tools" else "manage")
    else profilePage("slots",Profiles.id) end
end
local function drawProfiles(a:number)
    local testing=Profiles.dev()
    local title=if welcome then "CHOOSE DRIVER" elseif mode=="slots" then "DRIVER PROFILES" elseif mode=="manage" then "MANAGE PROFILE"
        elseif mode=="tools" then "DEVELOPER TOOLS" elseif mode=="delete" then "DELETE PROFILE?" else "RESET PROFILE?"
    label(LEFT,181,title,32,610,WHITE,a)
    label(LEFT,249,Profiles.name().."   /   "..Career.membership(Stats.now).."   /   "..Stats.now.rides.." trips",27,610,if testing then PINK else GREEN,a)
    local function row(i:number,name:string,state:string)
        local y=337+(i-1)*(if mode=="tools" then 81 else 130)
        local on=focus==i
        Phone.round_rect(LEFT,y-36,610,72,18,if on then SELECTED else CARD,a)
        if on then Phone.rect(51,y-15,5,30,GREEN,a) end
        label(70,y,name,28,334,WHITE,a)
        Phone.line(617,y,state,"semibold",Phone.fit(state,"semibold",25,205),if on then GREEN else GREY,a,"right")
    end
    local hint=""
    if mode=="slots" then
        for i,name in Profiles.names do
            row(i,name,if i==Profiles.id then "Active" elseif i==2 and not Profiles.exists() then "Create" elseif i==3 then "Test mode" else "Switch")
        end
        row(4,if welcome then "Settings" elseif testing then "Developer tools" else "Manage active profile","Open")
        hint=if focus==4 and welcome then "Review settings before choosing a driver." elseif focus==3 then "Simulated fares only. No game money." elseif focus==2 then "Second career shared across story saves." else "Switch while offline. Main loads on restart."
        label(LEFT,879,"Normal profiles share safety suspensions.",23,610,GREY,a)
    elseif mode=="manage" then
        row(1,"Change name",Profiles.name())
        row(2,"Reset career","Review")
        if Profiles.id==2 then row(3,"Delete profile","Review") end
        row(profileCount(),"Back","")
        hint="Select Change name to cycle preset names."
    elseif mode=="tools" then
        for i,tool in Profiles.tools do row(i,tool[1],Config.rideName(Profiles.value(i))) end
        row(profileCount(),"Reset simulation","Review")
        hint="Select to cycle. Vehicle and seat rules apply."
    else
        row(1,"Keep profile","Cancel")
        row(2,if mode=="delete" then "Confirm deletion" else "Confirm reset","Permanent")
        label(LEFT,595,"Clears totals, rating and booking preferences.",25,610,WHITE,a)
        label(LEFT,660,if testing then "Clears test rides and restores defaults." else "Hides this profile's history across all saves.",25,610,WHITE,a)
        label(LEFT,725,"Game money and normal suspensions stay.",25,610,WHITE,a)
        hint="Back cancels without changing anything."
    end
    label(LEFT,1030,if notice~="" then notice else hint,24,610,if notice~="" then PINK else GREY,a)
    label(LEFT,1090,"Up / Down   Choose      Select   Apply",22,610,GREY,a)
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
    profilePage(if Profiles.dev() then "tools" else "slots",if Profiles.dev() then 1 else id)
    if welcome then welcome=false switchPage(1) return end
    notice=if Profiles.dev() then "TEST MODE   /   No real payouts" else Profiles.name().." active"
end
local function chooseProfile()
    if view.online or Ride.busy() or Offer.pending() or Services.active then
        notice="Go offline and end service navigation first"
        return
    end
    notice=""
    if mode=="slots" then
        if welcome then
            if focus==4 then settingsOpen,settingIndex=true,1
            elseif focus==Profiles.id then welcome=false switchPage(1)
            else activate(focus,nil) end
        elseif focus==4 then profilePage(if Profiles.dev() then "tools" else "manage")
        elseif focus~=Profiles.id then activate(focus,nil)
        elseif Profiles.dev() then profilePage("tools") end
    elseif mode=="tools" then
        if focus==profileCount() then profilePage("reset") return end
        Profiles.cycle(focus)
        if focus==1 or focus==2 then Profiles.seed(Stats.now,focus) end
        Demand.reset()
        refresh(true)
    elseif mode=="manage" then
        if focus==1 then
            if not Profiles.rename() then notice="Could not save name" end
        elseif focus==profileCount() then leaveProfiles()
        else profilePage(if focus==2 then "reset" else "delete") end
    elseif focus==1 then leaveProfiles()
    else activate(if mode=="delete" then 1 else Profiles.id,mode) end
end

local function app(a: number)
    Phone.drawing("streets", 0, -48, 690, 450, STREETS, a)
    if view.online and page==3 and not history then
        Phone.drawing("halo", CAR_X - 46, CAR_Y - 46, 92, 92, { 2, 2, 2 }, a)
        Phone.drawing("route", 110, -48, 535, 342, { 170, 170, 170 }, a)
        Phone.drawing("car", CAR_X - 28, CAR_Y - 30, 56, 56, { 190, 190, 190 }, a)
    end

    -- App header
    local head = 76
    Phone.drawing("mark", LEFT, head - 36, 72, 72, WHITE, a)
    local named = LEFT + 86 + Phone.line(LEFT + 86, head, Text.TITLE, "semibold", Phone.fit(Text.TITLE,"semibold",40,364), WHITE, a)

    -- status pill
    local status = if welcome then "Profiles" elseif Profiles.dev() then "TEST MODE" else Profiles.name().." / "..(if view.online then "Online" else "Offline")
    local size = Phone.fit(status, "medium", 23, RIGHT - named - 24 - 66)
    local pw, ph = Phone.width(status, "medium", size) + 66, 54
    local px, py = RIGHT - pw, head - ph / 2
    Phone.round_rect(px, py, pw, ph, ph / 2, PILL, a)
    Phone.circle(px + 28, head, 9.5, if view.online then GREEN else RED, a)
    Phone.line(px + 47, head, status, "medium", size, WHITE, a)

    if settingsOpen then settings(a) return end
    if welcome then drawProfiles(a) return end
    tabs(a)
    if history then historyPage(a) return end
    if submenu and page==1 then services(a) return end
    if submenu and page==4 and cursor==3 then drawProfiles(a) return end
    if submenu and page==4 and cursor==2 then
        label(LEFT,185,"SAFETY HISTORY",33,610,WHITE,a)
        local hold=Career.status()
        label(LEFT,275,hold or "No active suspension",32,610,if hold then RED else GREEN,a)
        label(LEFT,332,if hold then Career.reason() else "Dispatch available",26,610,GREY,a)
        label(LEFT,436,"RECENT SUSPENSIONS   /   ALL SAVES",23,610,PINK,a)
        local events=Career.history()
        if #events==0 then label(LEFT,523,"No incidents recorded",26,610,WHITE,a) end
        for i,line in events do label(LEFT,443+i*78,line,27,610,WHITE,a) end
        label(LEFT,930,"Repeat offences extend the suspension.",22,610,GREY,a)
        button(1044,"Back to Career",true,false,a)
        return
    end
    if submenu and page==4 then
        if bookingRow>0 then
            local s=Stats.now
            local gold=Profiles.dev() or Career.gold(s)
            label(LEFT,185,"BOOKING PREFERENCES",33,610,WHITE,a)
            local tier=Career.membership(s)
            label(LEFT,256,tier.." partner",32,610,GREEN,a)
            local function choice(i:number,title:string,value:string,help:string)
                local y=358+(i-1)*162
                Phone.round_rect(LEFT,y-48,610,131,20,if bookingRow==i then SELECTED else CARD,a)
                label(65,y,title,29,333,WHITE,a)
                Phone.line(620,y,value,"semibold",25,GREEN,a,"right")
                label(65,y+46,help,22,555,GREY,a)
            end
            choice(1,"Group bookings",Pref.label("group"),"Two riders at one pickup")
            choice(2,"RydePool bookings",if gold then Pref.label("shared") else "Gold required","Two pickups with one destination")
            choice(3,"Trip length",if gold then Pref.values.length else "Gold required","Favour short, long or any distance")
            label(LEFT,811,if Career.silver(s) then "Silver perk   /   Fewer RydePool offers" else "Silver unlocks fewer RydePool offers",25,610,PINK,a)
            label(LEFT,867,if Career.platinum(s) then "Higher rates favoured" else "Platinum favours higher rates",25,610,GREEN,a)
            label(LEFT,935,"Applies to new requests only",23,610,GREY,a)
            button(1044,"Back to programme",bookingRow==4,false,a)
            return
        end
        label(LEFT,185,"PARTNER PROGRAMME",33,610,WHITE,a)
        local s,c=Stats.now,Config.career
        local member,goal,discount=Career.membership(s)
        local daily,weekly=Stats.progress()
        local requests=s.accepted+s.declined+s.expired
        local function rate(n:number,total:number):string
            return if total>0 then string.format("%.0f%%",n*100/total) else "--"
        end
        label(LEFT,252,member.."   /   "..s.rides.." trips",40,610,GREEN,a)
        label(LEFT,311,goal,26,610,WHITE,a)
        label(LEFT,361,Career.status() or ("Standard Priority   /   "..discount.."s saved per wait"),24,610,if Career.status() then RED else GREY,a)
        Phone.round_rect(LEFT,408,610,170,22,CARD,a)
        local function target(y:number,name:string,n:number,rule:any)
            label(65,y,string.format("%s   %d / %d trips",name,n,rule[1]),26,365,WHITE,a)
            Phone.line(624,y,"+$"..rule[2]..(if n>=rule[1] then " done" else ""),"semibold",25,GREEN,a,"right")
        end
        target(457,"Today",daily,c.daily)
        target(528,"This week",weekly,c.weekly)
        label(LEFT,628,"REQUESTS SINCE v0.2.3",22,610,PINK,a)
        label(LEFT,686,string.format("%d accepted   /   %d declined   /   %d missed",s.accepted,s.declined,s.expired),26,610,WHITE,a)
        label(LEFT,743,"Acceptance "..rate(s.accepted,requests).."   /   Driver cancellations "..rate(s.cancelled,s.accepted),25,610,WHITE,a)
        label(LEFT,822,"ACHIEVEMENTS",22,610,PINK,a)
        label(LEFT,880,(if s.rides>0 then "First fare earned" else "Finish your first fare").."   /   "..(if s.best>=5 then "Five in a row earned" else "Best streak "..s.best.." / 5"),25,610,GREEN,a)
        label(LEFT,936,if s.meters>=100000 then "100 km club earned" else string.format("Distance   /   %d of 100 km",s.meters//1000),25,610,GREY,a)
        button(1044,"Booking preferences",true,false,a)
        return
    end
    if page==4 then report(a) return end
    if page==1 and bookingOpen and shown then booking(a) return end
    if page~=3 then dashboard(a) return end

    -- today
    local rides, money = Stats.today()
    Phone.line(LEFT, 150, Text.get(Text.TODAY), "semibold", 36, PINK, a)
    local sum = Text.money(money)
    Phone.line(LEFT - 3, 237, sum, "huge", Phone.fit(sum, "huge", 84, if view.online then 400 else RIGHT - LEFT), WHITE, a)
    local jobs = Text.get(Text.JOBS_DONE)
    icon("jobs", LEFT + 16, 311, 32, a)
    local tx = LEFT + 32 + GAP
    local line = string.format("%s: %d", jobs, rides)
    Phone.line(tx, 311, line, "regular", Phone.fit(line, "regular", 26, RIGHT - tx - 204), GREY, a)

    -- totals
    Phone.line(RIGHT,311,"CAREER TOTALS","semibold",21,PINK,a,"right")
    local s = Stats.now
    local gap = 20
    local cw, ch = (RIGHT - LEFT - gap) / 2, 146
    local gy = 342
    local earned, driven, streak = Text.get(Text.EARNINGS), Text.get(Text.DISTANCE), Text.get(Text.WINNING_STREAK)
    local done = Text.get(Text.COMPLETED)
    local cs = caption_size({ done, earned, driven, streak }, cw - PAD - ICON - GAP - 16)
    card(LEFT, gy, cw, ch, "jobs", done, cs, tostring(s.rides), a)
    card(LEFT + cw + gap, gy, cw, ch, "money", earned, cs, Text.money(s.money), a)
    card(LEFT, gy + ch + gap, cw, ch, "way", driven, cs, Text.distance(s.meters), a)
    card(LEFT + cw + gap, gy + ch + gap, cw, ch, "streak", streak, cs, tostring(s.best), a)
    button(710,"Ride history",cursor==1,false,a)
    button(808,"Ride summary",cursor==2,false,a)
    button(906,"Ride performance",cursor==3,false,a)
    button(1004,"Driving insights",cursor==4,false,a)
    local top=Stats.top_area()
    local place=if top~=0 then Text.words_of(top) else nil
    label(LEFT,1092,"Most visited   /   "..(place or "-").."     Select   Open",23,610,GREY,a)
end

-- Asked for while the logo shows, the game's pictures are there when it goes.
local function ask()
    for _, i in ICONS do
        Phone.game_ready(i.key)
    end
    local pic = Pics.areas[Stats.top_area()]
    for _, p in { if pic ~= nil then pic.photo else nil, if pic ~= nil then pic.logo else nil } :: { any } do
        Phone.game_ready(p.key)
    end
end

local function paint()
    Phone.language(Text.cjk())
    Phone.rect(0, 0, Phone.W, Phone.H, BG, 1)
    local t = if shown then SPLASH + FADE else U.clock - view.opened_at
    if t < SPLASH + FADE then
        ask()
        splash(if t < SPLASH then 1 else 1 - (t - SPLASH) / FADE)
    end
    if t >= SPLASH then
        app(math.clamp((t - SPLASH) / FADE, 0, 1))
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
        Offer.respond(b, if second then "decline" else "accept")
    elseif b.phase ~= "leave" then
        if not second then
            if confirm then confirm = false elseif Services.active then Ride.skipStop(b) else switchPage(4) end
        elseif not Ride.cancelReason(b) then
            if confirm and b.phase == confirmPhase then
                Ride.driverCancel(b)
            else
                confirm, confirmPhase = true, b.phase
            end
            second = false
        end
    end
end

function M.back(): boolean
    if not view.open then return false end
    if settingsOpen then settingsOpen=false
    elseif welcome then return false
    elseif confirm then confirm,second=false,false
    elseif bookingOpen then bookingOpen,second=false,false
    elseif history and fromList then detailMode,fromList=2,false loadList()
    elseif history then history=false
    elseif page==4 and cursor==3 and submenu then leaveProfiles()
    elseif bookingRow>0 then bookingRow=0
    elseif submenu then submenu=false if page==1 then cursor=2 end
    elseif page~=1 then switchPage(1)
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
function M.select(toggle: () -> ())
    if not view.open or U.clock < nextPress or U.paused() then return end
    if current() ~= shown or (shown and not rendered) then return end
    nextPress = U.clock + 0.2
    if settingsOpen then
        local saved=Pref.toggle(settingsOrder[settingIndex])
        if not saved then Journal.notify("Settings unavailable","Session only",true) end
        return
    end
    if page==1 then
        if bookingOpen and shown then bookingSelect()
        elseif submenu then chooseService()
        elseif cursor==3 then settingsOpen,settingIndex=true,1
        elseif cursor==2 then
            if shown or Offer.pending() then feedback("Finish the current job first") return end
            local cab=Ride.serviceCab()
            nearby=Services.nearest(if cab then U.position(cab) else nil)
            cursor,submenu=1,true
            checkPump()
        elseif shown then bookingOpen,second=true,false
        elseif Career.status() then switchPage(4) cursor,submenu=2,true
        else toggle() end
        return
    end
    if page==4 then
        if cursor==3 then
            if submenu then chooseProfile()
            elseif view.online or Ride.busy() or Offer.pending() or Services.active then feedback("Go offline and end navigation first")
            else
                submenu=true
                profilePage("slots",Profiles.id)
            end
        elseif not submenu or cursor==2 then submenu=not submenu
        elseif bookingRow==0 then bookingRow=1
        elseif bookingRow==4 then bookingRow=0
        elseif bookingRow==1 or Profiles.dev() or Career.gold(Stats.now) then
            local saved=Pref.toggle(bookingRow,true)
            U.log("booking preference "..bookingRow.." saved="..tostring(saved))
            if not saved then Journal.notify("Preferences unavailable","Session only",true) end
        end
        return
    end
    if page==3 then
        if not history then
            history,detailMode,index,fromList=true,cursor,Journal.count,false
            receipt=if index>0 and cursor~=2 and cursor~=4 then Journal.read(index) else nil
            if detailMode==2 then loadList() elseif detailMode==4 then insights=Journal.insights() end
        elseif detailMode==2 and index>0 then
            receipt=listRows[index]
            detailMode,fromList=3,true
        elseif fromList then
            detailMode,fromList=2,false
            loadList()
        else history=false end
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
    if not shown and U.clock<view.opened_at+SPLASH then return end
    if settingsOpen then
        if pressed(38,"DPAD_UP") then settingIndex=(settingIndex-2)%#settingsOrder+1
        elseif pressed(40,"DPAD_DOWN") then settingIndex=settingIndex%#settingsOrder+1 end
        return
    end
    if welcome then
        if pressed(38,"DPAD_UP") then focus=(focus-2)%profileCount()+1
        elseif pressed(40,"DPAD_DOWN") then focus=focus%profileCount()+1 end
        return
    end
    if (history or submenu) and (pressed(37,"DPAD_LEFT") or pressed(39,"DPAD_RIGHT")) then
        if page==4 and cursor==3 and submenu then leaveProfiles() return end
        if bookingRow>0 then bookingRow=0 return end
        history,submenu=false,false
        if page==1 then cursor=2 end
        return
    end
    if pressed(37,"DPAD_LEFT") then switchPage(page-1)
    elseif pressed(39,"DPAD_RIGHT") then switchPage(page+1) end
    if page==1 and submenu then
        if U.clock>=checkedAt then
            local cab=Ride.serviceCab()
            nearby=Services.nearest(if cab then U.position(cab) else nil)
            checkPump()
            checkedAt=U.clock+1.5
        end
    elseif page==1 or page==2 then refresh(false) end
    local up=pressed(38,"DPAD_UP")
    local down=pressed(40,"DPAD_DOWN")
    if not up and not down then return end
    if history then
        if detailMode==4 then return end
        local before=index
        if up then index=math.min(index+1,Journal.count)
        elseif index>1 then index-=1 end
        if index~=before then
            if detailMode==2 then
                if index>newest or index<=newest-8 then loadList() end
            else receipt=Journal.read(index) end
        end
    elseif bookingRow>0 then bookingRow=(bookingRow-1+(if up then -1 else 1))%4+1
    elseif page==3 or (page==1 and submenu) then
        cursor=(cursor-1+(if up then -1 else 1))%4+1
        if page~=3 and atPump and cursor==2 then cursor=if up then 1 else 3 end
    elseif page==4 and submenu and cursor==3 then
        focus=(focus-1+(if up then -1 else 1))%profileCount()+1
        notice=""
    elseif page==4 and not submenu then cursor=(cursor-1+(if up then -1 else 1))%3+1
    elseif page==1 and not bookingOpen then cursor=(cursor-1+(if up then -1 else 1))%3+1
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
    rendered = me ~= nil and Phone.frame(me, paint) == true
    if not rendered then
        Phone.detach()
    end
end

function M.unload()
    Phone.detach()
    Phone.game_release(true)
end

return M
