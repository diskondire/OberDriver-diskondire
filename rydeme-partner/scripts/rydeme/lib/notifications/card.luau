--!strict
-- One sprite pass for the supplied notification design. Offer owns the
-- deadline and input. This renderer never takes a prompt or settles a fare.
local Config = require("rydeme/core/config")
local Draw = require("rydeme/ui/phone")
local U = require("rydeme/core/util")
local Pref = require("rydeme/storage/preferences")
local Services = require("rydeme/economy/services")
local Journal = require("rydeme/notifications/journal")
local Career = require("rydeme/career/career")
local Profiles = require("rydeme/career/profiles")
local Stats = require("rydeme/storage/stats")
local M = {}
local W,H = 304,180
local RAW,WHITE,LIGHT,MUTED = {255,255,255},{247,244,255},{224,217,234},{195,182,214}
local TRACK,LINE = {61,53,77},{100,85,124}
local PURPLE,GREEN,AMBER,RED = 1,2,3,4
local colors = {{185,151,255},{116,232,185},{255,196,109},{255,128,142}}
local icons = {check=0,clock=1,pin=2,users=3,warn=4,shield=5,money=6,star=7,fuel=8,seat=9,route=10,close=11}

local function anchor(sw:number,sh:number,h:number): (number,number)
    return math.clamp(sh*Config.cardX,8,sw-W-8), math.clamp(sh*Config.cardY,h+8,sh-8)-h
end

local function aspect(): number
    local w,h=buffer.create(8),buffer.create(8)
    local ok=U.call("GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION","buf,buf->",w,h)
    local x,y=buffer.readi32(w,0),buffer.readi32(h,0)
    if ok and x>=320 and y>=200 and x<=16384 and y<=16384 then return x/y end
    return 16/9
end

local function scale(ratio:number):number
    return math.min(math.clamp(Config.cardScale,0.7,1.6),1080*ratio/(W+24))
end

local function line(x:number,y:number,text:string,face:string,size:number,room:number,color:Draw.Colour,right:boolean?,group:string?)
    Draw.line(x,y,text,face,Draw.fit(text,face,size,room),color,1,if right then "right" else "left",group)
end

-- Measure once per offer. UTF-8 boundaries keep accented and CJK names intact.
local function ink(s:string):number
    local _,count=s:gsub("[^ \128-\191]","")
    return count
end

local function wrap(name:string,room:number,budget:number):{string}
    local text=name
    if not Draw.supports(text,"semibold") then text=text:gsub("[^ -~]","") end
    if text=="" then text="Stop" end

    local lines={}
    for row=1,2 do
        if ink(text)<=budget and Draw.width(text,"semibold",14)<=room then
            table.insert(lines,text)
            break
        end
        local suffix=if row==2 then "..." else ""
        -- VISE has no utf8 library. Split on leading bytes only.
        local starts={}
        for pos in text:gmatch("()[^\128-\191]") do table.insert(starts,pos) end
        local function prefix(n:number):string
            return text:sub(1,(starts[n+1] or (#text+1))-1)
        end
        local lo,hi=0,#starts
        while lo<hi do
            local mid=math.ceil((lo+hi)/2)
            local candidate=prefix(mid)..suffix
            if ink(candidate)<=budget and Draw.width(candidate,"semibold",14)<=room then lo=mid else hi=mid-1 end
        end
        local chunk=prefix(lo)
        local word=chunk:match("^(.*)%s+%S*$")
        if word and #word>=#chunk*0.6 and not text:sub(#chunk+1):match("^%s") then chunk=word end
        if row==1 and budget-ink(chunk)<5 then
            -- A glyph-limited name that fits one line still needs an ellipsis.
            continue
        end
        table.insert(lines,chunk..suffix)
        text=text:sub(#chunk+1):gsub("^%s+","")
        budget-=ink(chunk)
    end
    return lines
end

function M.prepare(info:any): any
    if not Pref.values.card or not Config.bookingCard or not info or not Draw.ready() then return nil end
    local c:any=table.clone(info)
    c.heading=if info.rideId then Config.rideName(info.rideId) else info.heading or info.title
    if not Draw.supports(c.heading,"bold") then return nil end
    local count=if info.drops then #info.drops else 1
    local pickups=if info.via3 then 3 elseif info.via then 2 else 1
    c.riders=if (info.pax or 1)>1 then info.pax.." riders" else "1 rider"
    local kind=if info.via then "RydePool" elseif info.kind=="Group" or (info.pax or 1)>1 then "Group" else "Solo"
    c.label=kind.." / "..count..(if count==1 then " drop" else " drops")
    c.eta=if info.minutes then "ETA "..info.minutes.." min" else "ETA --"
    c.badge=if info.surge and info.surge>1 then string.format("Surge %.2fx  +$%d",info.surge,info.bonus) else nil
    local notes={}
    if info.test then table.insert(notes,"No payout") end
    if (info.extra or 0)>0 then table.insert(notes,(if info.test then "+" else "Stop +")..info.extra.."s") end
    if (info.distanceBonus or 0)>0 then table.insert(notes,"Dist max $"..info.distanceBonus) end
    c.note=if #notes>0 then table.concat(notes," / ") else nil

    -- Always budget the original heading glyphs, even with a mask. Reserve the fixed art,
    -- countdown, quote and distances before allocating the route's share.
    local remaining=153-(if c.note then 13 else 11)-ink(c.heading)-ink(c.riders)-ink(c.amount or "--")-ink(c.label)
        -ink(c.eta)-ink(c.badge or "")-ink(c.note or "")-ink(info.near)-ink(info.far)-ink("Est.")
    local rows:any={}
    local function add(name,km,drop,muted)
        table.insert(rows,{name=name,km=km,drop=drop,muted=muted})
    end
    add(info.pickup,info.near,false)
    if info.via3 then add("+ 2 pickups","",false,true)
    elseif info.via then add(info.via,if info.drops then "" else info.leg or "",false) end
    if info.drops then
        for i,d in info.drops do add(d.name,if i==count then info.far else "",true) end
    else add(info.destination,info.far,true) end
    local need=#rows
    for i,r in rows do
        need+=ink(r.name)
        if i>1 and i<#rows then need+=ink(r.km) end
    end
    if need>remaining and c.badge then
        local short=string.format("%.2fx +$%d",info.surge,info.bonus)
        remaining+=ink(c.badge)-ink(short)
        c.badge=short
    end
    if need>remaining and info.minutes then
        remaining+=3
        c.eta=info.minutes.." min"
    end
    if need>remaining and #rows>2 then
        local middle={}
        if pickups>1 then table.insert(middle,"+ "..(pickups-1)..(if pickups==2 then " pickup" else " pickups")) end
        if count>1 then table.insert(middle,(count-1)..(if count==2 then " earlier drop" else " earlier drops")) end
        local first,last=rows[1],rows[#rows]
        rows={first}
        local summary=table.concat(middle," / ")
        if pickups>1 and count>1 and ink(first.name)+ink(summary)+ink(last.name)+3>remaining then
            summary="+"..(pickups-1)..(if pickups==2 then " pickup" else " pickups").."   +"..(count-1)..(if count==2 then " drop" else " drops")
        end
        add(summary,"",false,true)
        table.insert(rows,last)
        c.collapsed=true
    end
    remaining-=#rows
    for i=2,#rows-1 do remaining-=ink(rows[i].name)+ink(rows[i].km) end
    local first=math.min(ink(rows[1].name),math.max(math.ceil(remaining/2),remaining-ink(rows[#rows].name)))
    local y=115
    for i,r in rows do
        local budget=if i==1 then first elseif i==#rows then remaining-first else ink(r.name)
        local room=if r.km=="" then 258 else 252-math.min(64,Draw.width(r.km,"semibold",13))
        r.lines=wrap(r.name,room,math.max(5,budget))
        r.y=y
        y+=26+17*(#r.lines-1)
    end
    c.rows=rows
    c.height=y+(if c.note then 31 else 3)
    return {info=c,aspect=aspect()}
end

function M.draw(card:any,left:number,duration:number):boolean
    local c=card.info
    local fraction=math.clamp(left/duration,0,1)
    local accent=colors[if fraction<=0.2 then RED elseif fraction<=0.4 then AMBER else GREEN]
    local ok,why=Draw.on_screen(card.aspect,scale(card.aspect),function(sw:number,sh:number)
        local x,y=anchor(sw,sh,c.height)
        Draw.hudArt(x,y,W,c.height,0,0,W,H,RAW)
        Draw.menu(if c.rideId=="Moto" then "bike" else "car",x+11,y+8,24,24,colors[PURPLE],1)
        line(x+43,y+20,c.heading,"bold",19,140,colors[PURPLE],false,"offer")
        line(x+246,y+20,c.riders,"medium",13,56,LIGHT,true)
        line(x+292,y+20,math.ceil(left).."s","bold",18,42,accent,true)
        Draw.rect(x+11,y+39,282,3,TRACK)
        Draw.rect(x+11,y+39,282*fraction,3,accent)
        Draw.line(x+12,y+66,"Est.","medium",13,MUTED)
        line(x+42,y+64,c.amount or "--","bold",27,106,RAW)
        if c.badge then line(x+12,y+86,c.badge,"semibold",12,141,colors[AMBER]) end
        Draw.menu("panel",x+160,y+50,133,23,{215,181,255},1)
        line(x+284,y+62,c.label,"semibold",12,116,colors[PURPLE],true)
        Draw.menu("clock",x+271-math.min(74,Draw.width(c.eta,"medium",12)),y+79,14,14,LIGHT,1)
        line(x+291,y+86,c.eta,"medium",12,74,LIGHT,true)
        Draw.rect(x+11,y+99,282,1,TRACK)
        Draw.rect(x+17,y+115,1,c.rows[#c.rows].y-115,LINE)
        for _,r in c.rows do
            local cy=y+r.y
            Draw.hudArt(x+12,cy-5,11,11,if r.drop then 336 else 320,172,12,12,RAW)
            for i,words in r.lines do
                Draw.line(x+32,cy+17*(i-1),words,"semibold",14,if r.muted then MUTED else WHITE)
            end
            if r.km~="" then line(x+292,cy,r.km,"semibold",13,64,LIGHT,true) end
        end
        if c.note then
            Draw.rect(x+11,y+c.height-38,282,1,TRACK)
            Draw.menu("money",x+12,y+c.height-28,18,18,colors[AMBER],1)
            line(x+38,y+c.height-19,c.note,"semibold",13,253,colors[AMBER],false,"simulation")
        end
    end)
    if not ok then U.log("booking card failed, using objective: "..tostring(why)) end
    return ok
end

local function panel(x:number,y:number,title:string,detail:string,icon:number,tone:number,value:string?,progress:number?)
    local accent=colors[tone]
    Draw.hudArt(x,y,W,68,0,188+(tone-1)*76,W,68,RAW)
    Draw.hudArt(x+21,y+24,20,20,320+icon%4*44,4+math.floor(icon/4)*44,36,36,accent)
    local room=235
    if value then
        local size=if icon==icons.money then 22 else 19
        room-=math.min(92,Draw.width(value,"bold",size))+9
        line(x+292,y+34,value,"bold",size,92,accent,true)
    end
    line(x+57,y+(if progress then 18 elseif detail=="" then 34 else 24),title,"bold",16,room,if icon==icons.money then accent else WHITE,false,"heading")
    line(x+57,y+(if progress then 38 else 45),detail,"medium",13,room,LIGHT)
    if progress then
        Draw.rect(x+57,y+54,room,3,TRACK)
        Draw.rect(x+57,y+54,room*math.clamp(progress,0,1),3,accent)
    end
end

local styles: {[string]:{number}} = {
    ["Booking accepted"]={icons.check,GREEN},["Booking missed"]={icons.clock,PURPLE},
    ["Booking declined"]={icons.close,PURPLE},["Booking unavailable"]={icons.warn,PURPLE},
    ["At pickup"]={icons.pin,GREEN},["Boarding delayed"]={icons.users,AMBER},
    ["Passenger onboard"]={icons.route,GREEN},["Both riders aboard"]={icons.route,GREEN},
    ["3 riders aboard"]={icons.route,GREEN},["2 riders aboard"]={icons.route,GREEN},
    ["1 rider aboard"]={icons.users,GREEN},["Rider 2 unavailable"]={icons.users,AMBER},
    ["Second pickup"]={icons.users,PURPLE},["Stop skipped"]={icons.route,PURPLE},
    ["Rider waiting"]={icons.clock,AMBER},["Awaiting repair"]={icons.clock,AMBER},
    ["Suspension ended"]={icons.check,GREEN},["Final warning"]={icons.warn,RED},
    ["Driver rating"]={icons.star,GREEN},["Ride complete"]={icons.money,GREEN},
    ["Passenger upset"]={icons.seat,AMBER},["Passenger concerned"]={icons.seat,AMBER},
    ["Fuel stop"]={icons.fuel,AMBER},["Fuel stop overdue"]={icons.fuel,RED},
    ["Rollover"]={icons.shield,RED},["Vehicle destroyed"]={icons.shield,RED},
    ["Ride cancelled"]={icons.warn,RED},["Driver cancelled"]={icons.close,RED},["Passenger cancelled"]={icons.warn,RED},
    ["Damage cancellation"]={icons.warn,RED},["Safety cancellation"]={icons.shield,RED},
}
local function clockText(seconds:number):string
    local time=Journal.time(seconds)
    return if math.ceil(seconds)<600 then string.sub(time,2) else time
end
local function notice(x:number,y:number,event:any)
    local title,detail=event.title,event.detail
    if title=="Dispatch suspended" or title=="Vehicle destroyed" or title=="Rollover" then
        local state,left=Career.safety()
        if state=="cooldown" then
            panel(x,y,title,"Safety cooldown",icons.shield,AMBER,clockText(left),left/Config.career.cooldown)
        elseif state=="timed" then
            panel(x,y,title,"Dispatch suspended",icons.shield,RED,clockText(left))
        elseif state=="wanted" then panel(x,y,title,"Lose your wanted level",icons.shield,RED) end
        return
    end
    if title=="At pickup" and event.warning then
        panel(x,y,title,detail,icons.pin,AMBER)
        return
    end
    local style=styles[title]
    local icon=if style then style[1] elseif event.warning then icons.warn else icons.check
    local tone=if style then style[2] elseif event.warning then AMBER else GREEN
    panel(x,y,title,detail,icon,tone,event.value)
end

-- RydePool boards one rider at a time.
-- Party polls seats already. Use those confirmations without any more native queries.
local function boarding(j:any): (boolean,string)
    local p=j.party
    if p and p.pending and p.pending>1 then
        return true,"Wait for "..p.pending.." passengers to enter."
    end
    if not j.dest and not j.reduced then
        if j.info.kind=="Shared" then
            if j.third then return false,"Wait for the third passenger to enter." end
            if j.first then return false,"Wait for the second passenger to enter." end
            return false,"Wait for the first passenger to enter."
        elseif j.info.kind=="Group" and p and p.fare and j.fare and not p.failed
            and p.started and p.seat and not p.a and not p.b then
            return true,"Wait for both passengers to enter."
        end
    end
    return false,"Wait for the passenger to enter."
end

local ratio,refreshAt,fallbackTick=16/9,-1,-1
function M.events(j:any,offer:any?)
    local event=Journal.current()
    local s=j and j.record
    local pull=s and s.pull
    local fuel=s and s.fuelLeft and not s.closed and not pull
    local timing=s and not s.arrived and not s.closed
    local comfort=s and s.comfort and not s.closed and Pref.values.hud and U.clock<(s.meterUntil or 0)
    local journey=s and s.journey and not s.closed and U.clock<s.journey.showUntil
    local tracker=s and j.info and j.info.kind and (j.exiting or j.phase=="leave" or (not s.closed and
        (j.phase=="find" or j.phase=="pickup" or j.phase=="wait" or j.phase=="board")))
    local pool=tracker and j.info.kind=="Shared"
    if pool and s.arrived and j.phase~="leave" and j.phase~="board" and not j.tracker then
        tracker=false
    end
    if pool and event and (event.title=="Second pickup" or event.title=="Third pickup") then event=nil end
    -- A persistent clock supersedes the matching transient message. Never
    -- stack the same warning twice or show a stale countdown.
    if event and ((timing and (event.title=="Pickup due soon" or event.title=="Grace period" or event.title=="Late pickup"))
        or (fuel and event.title=="Fuel stop overdue")) then event=nil end
    if tracker and event and event.title=="At pickup" and not event.warning then
        if j.phase=="board" or j.tracker then event=nil else tracker=false end
    end
    local prompt=s and s.pickupPrompt
    if prompt then
        local waiting=j.phase=="pickup" or j.phase=="find" or j.phase=="wait"
        local validTime=if prompt.late then -s.left>s.graceTime and -s.left<s.graceTime+s.cancelTime
            else s.left>=0 and s.left<=30
        if not timing or not waiting or j.exiting or pull or fuel or event or offer or not validTime
            or U.clock>=prompt.untilAt or not j.ticket or j.ticket~=s.ticket
            or j.ticket.epoch~=Profiles.epoch or j.ticket.generation~=Stats.generation() then
            s.pickupPrompt=nil
            prompt=nil
        end
    end
    local live=(j and j.van) or pull or fuel or timing or tracker or comfort or journey
    if not live and not event then return end
    if U.clock>=refreshAt then ratio,refreshAt=aspect(),U.clock+3 end
    local ok=Draw.on_screen(ratio,scale(ratio),function(sw:number,sh:number)
        local offset=if live and (event or prompt) then 76 elseif offer and offer.up and offer.card then offer.card.info.height+8 else 0
        local x,top=anchor(sw,sh,68+offset)
        local y=top+offset
        if event then notice(x,top,event)
        elseif prompt then panel(x,top,prompt.title,prompt.detail,icons.users,PURPLE) end
        if j and j.van then
            local title=if j.phase=="pickup" then "Pickup" elseif j.phase=="board" then "Passengers boarding"
                elseif j.phase=="ride" then "Drive to "..j.dest.name else "Drop-off"
            panel(x,y,title,j.tracker or j.pickup.name,if j.phase=="pickup" then icons.pin else icons.users,PURPLE)
        elseif pull then
            panel(x,y,"Ride cancelled","Pull over for a safe exit",icons.warn,RED)
        elseif fuel then
            local rule=Config.fuel.rules[s.row.service] or Config.fuel.rules.Economy
            local limit=if s.fuelFee then Config.fuel.overtime else rule[1]
            panel(x,y,if s.fuelFee then "Leave pump  -"..s.fuelFee.."%" else "Fuel stop",
                if s.fuelFee then "Cancellation in" else "Fare penalty in",icons.fuel,
                if s.fuelFee then RED else AMBER,clockText(s.fuelLeft),s.fuelLeft/limit)
        elseif timing then
            Journal.timer(s)
            local stop=Services.active
            local at=if s.thirdPickup then s.row.via3 elseif s.pickupStart and s.row.via then s.row.via else s.row.pickup
            local title,detail,icon,tone="Head to pickup",at,icons.pin,PURPLE
            local limit=s.row.limit
            if s.timerMode=="late" then
                title,detail,icon,tone,limit="Late pickup","-"..s.late.."% fare, cancellation in",icons.warn,RED,s.cancelTime
            elseif s.timerMode=="grace" then
                title,detail,icon,tone,limit="Pickup grace period","Reach pickup to avoid a fee",icons.clock,AMBER,s.graceTime
            elseif s.left<=30 then title,icon,tone="Pickup due soon",icons.clock,AMBER
            elseif stop then detail=if stop.waiting then "Awaiting repair" else stop.point.kind.." stop first"
            elseif s.row.via then title=if s.thirdPickup then "Third pickup" elseif s.pickupStart then "Second pickup" else "First pickup" end
            panel(x,y,title,detail,icon,tone,s.timerValue,s.timerSecond/math.max(1,limit))
        elseif tracker then
            local pair=(s.row.riders or 1)>1
            if j.exiting or j.phase=="leave" then
                panel(x,y,"Drop-off",j.tracker or (if pair then "Passengers exiting" else "Passenger exiting"),icons.users,PURPLE)
            elseif j.phase=="board" or (j.party and j.party.started) then
                local both,instruction=boarding(j)
                panel(x,y,if both then "Passengers boarding" else "Passenger boarding",
                    j.tracker or instruction,icons.users,PURPLE)
            else
                panel(x,y,"At pickup",j.tracker or "Wait for boarding",icons.pin,GREEN)
            end
        elseif comfort then
            local n=math.clamp(s.comfort,0,100)
            local detail=if Pref.values.hitDetails and s.hitDetail and U.clock<(s.hitUntil or 0) then s.hitDetail
                elseif s.feedback and U.clock<(s.feedbackUntil or 0) then s.feedback
                elseif n<50 then "Drive smoothly to recover"
                else Config.rideName(s.row.service).."  /  "..Pref.feeling(n)
            panel(x,y,"Passenger comfort",detail,icons.seat,if n>=85 then GREEN elseif n>=25 then AMBER else RED,
                math.floor(n).."%",n/100)
        elseif journey then
            local onTime=s.journey.status=="On time" or s.journey.status=="Ahead of schedule"
            panel(x,y,s.journey.status,if s.journey.traffic>=1 then "Adjusted for traffic" else "Journey performance",
                if onTime then icons.route else icons.clock,if onTime then GREEN else AMBER)
        end
    end)
    -- Only a successful HUD pass consumes this leg's one reminder. Keep the
    -- longer-lived text fallback for the timer and urgent information alone.
    if prompt then
        if ok then s.pickupPromptShown=true else s.pickupPrompt=nil end
    end
    if not ok and U.clock>=fallbackTick then
        fallbackTick=U.clock+3
        local msg=if j and j.van then j.tracker or "RydeVans" elseif pull then "Pull over safely" elseif fuel then "Fuel stop "..clockText(s.fuelLeft)
            elseif timing then Journal.timer(s) elseif tracker then j.tracker or "Waiting for riders"
            elseif comfort then "Comfort "..math.floor(s.comfort).."%" elseif journey then s.journey.status else ""
        if event then msg..="  "..event.title.."  "..event.detail.."  "..(event.value or "") end
        U.hud(6,msg,3)
    end
end

return M
