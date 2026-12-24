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

local function line(x:number,y:number,text:string,face:string,size:number,room:number,color:Draw.Colour,right:boolean?)
    Draw.line(x,y,text,face,Draw.fit(text,face,size,room),color,1,if right then "right" else "left")
end

-- Only abbreviate the HUD copy. Full route names stay on the phone.
local function stopName(text:string,fallback:string,limit:number?):string
    if (not limit or #text<=limit) and Draw.supports(text,"semibold") and Draw.width(text,"semibold",12)<=197 then return text end
    local clean=string.gsub(text,"[^ -~]","")
    local n=math.min(#clean,if limit then limit-3 else 36)
    while n>=3 do
        local short=string.sub(clean,1,n).."..."
        if Draw.width(short,"semibold",12)<=197 then return short end
        n-=1
    end
    return fallback
end

function M.prepare(info:any): any
    if not Pref.values.card or not Config.bookingCard or not info or not Draw.ready() then return nil end
    local c=table.clone(info)
    c.pickup=stopName(info.pickup,"Pickup")
    c.destination=stopName(info.destination,"Destination")
    if info.via then c.via=stopName(info.via,"Second pickup") end
    c.heading=info.heading or info.title
    if not Draw.supports(c.heading,"bold") then return nil end
    c.badge=if info.surge and info.surge>1 then string.format("Surge %.2fx  +$%d",info.surge,info.bonus) else nil
    c.note=if info.extra and info.extra>0 then "Stop +"..info.extra.."s" else nil
    if info.test then c.note="Test ride, no payout"..(if c.note then "  /  "..c.note else "") end
    c.eta=if info.minutes then "ETA "..info.minutes.." min" else "ETA --"
    if (info.distanceBonus or 0)>0 then
        c.note=(if c.note then c.note.." / " else "").."Distance +$"..info.distanceBonus.." max"
    end
    if info.drops then
        -- Budget the extra stop rows once per offer. Full names, purpose
        -- and individual leg distances remain on the phone.
        c.heading=if info.rideId then Config.rideName(info.rideId) else c.heading
        c.footer=(if info.via then "RydePool" else "Group").." / "..#info.drops.." drops"
        c.pickup=stopName(info.pickup,"Pickup",12)
        if info.via then c.via=stopName(info.via,"Pickup 2",12) end
        c.eta=if info.minutes then info.minutes.." min" else "--"
        if c.badge then c.badge=string.format("%.2fx +$%d",info.surge,info.bonus) end
        local notes={}
        if info.test then table.insert(notes,"No payout") end
        if (info.extra or 0)>0 then table.insert(notes,"+"..info.extra.."s") end
        if (info.distanceBonus or 0)>0 then table.insert(notes,"Dist max $"..info.distanceBonus) end
        c.note=if #notes>0 then table.concat(notes," / ") else nil
        c.drops={}
        for i,drop in info.drops do
            table.insert(c.drops,{name=stopName(drop.name,"Drop "..i,12),km=if i==#info.drops then info.far else ""})
        end
    end
    if info.via3 then
        -- Summarize the two onward pickups on the HUD. The phone lists every address.
        c.via,c.leg="+ 2 pickups",""
        if c.drops and #c.drops==3 then
            c.pickup=stopName(info.pickup,"Pickup",10)
            for i,d in c.drops do d.name=stopName(info.drops[i].name,"Drop "..i,10) end
        end
        c.footer="RydePool / "..(if c.drops then #c.drops.." drops" else "1 drop")
    end
    c.height=H+(if c.drops then (#c.drops-1)*22 else 0)+(if c.via then 22 else 0)+(if c.note then 19 else 0)
    return {info=c,aspect=aspect()}
end

function M.draw(card:any,left:number,duration:number):boolean
    local c=card.info
    local fraction=math.clamp(left/duration,0,1)
    local accent=colors[if fraction<=0.2 then RED elseif fraction<=0.4 then AMBER else GREEN]
    local ok,why=Draw.on_screen(card.aspect,scale(card.aspect),function(sw:number,sh:number)
        local x,y=anchor(sw,sh,c.height)
        Draw.hudArt(x,y,W,c.height,0,0,W,H,RAW)
        Draw.drawing("mark",x+10,y+6,26,26,RAW)
        line(x+44,y+19,c.heading,"bold",if c.purpose then 12 else 17,145,WHITE)
        line(x+246,y+19,if (c.pax or 1)>1 then c.pax.." riders" else "1 rider","medium",12,54,LIGHT,true)
        line(x+293,y+19,math.ceil(left).."s","bold",17,43,accent,true)
        Draw.rect(x+11,y+36,282,3,TRACK)
        Draw.rect(x+11,y+36,282*fraction,3,accent)
        Draw.line(x+11,y+53,if c.drops then "Est." else "Estimated fare","medium",11,MUTED)
        line(x+11,y+76,c.amount or "--","bold",26,141,RAW)
        if c.badge then
            Draw.hudArt(x+161,y+54,132,26,320,140,112,24,RAW)
            line(x+168,y+67,c.badge,"semibold",13,118,colors[AMBER])
        end
        local last=(if c.via then 154 else 132)+(if c.drops then (#c.drops-1)*22 else 0)
        Draw.rect(x+11,y+95,282,1,TRACK)
        Draw.rect(x+16,y+110,1,last-110,LINE)
        local function stop(dy:number,name:string,km:string,finish:boolean)
            Draw.hudArt(x+11,y+dy-5,11,11,if finish then 336 else 320,172,12,12,RAW)
            line(x+29,y+dy,name,"semibold",15,197,WHITE)
            if km~="" then line(x+293,y+dy,km,"semibold",14,62,LIGHT,true) end
        end
        stop(110,c.pickup,c.near,false)
        if c.via then stop(132,c.via,if c.drops then "" else c.leg,false) end
        if c.drops then
            for i,drop in c.drops do stop(last-(#c.drops-i)*22,drop.name,drop.km,true) end
        else stop(last,c.destination,c.far,true) end
        Draw.rect(x+11,y+last+14,282,1,TRACK)
        line(x+11,y+last+31,c.footer or "Solo  /  1 pickup","semibold",13,187,LIGHT)
        line(x+293,y+last+31,c.eta,"medium",13,90,MUTED,true)
        if c.note then line(x+11,y+last+51,c.note,"medium",12,282,colors[AMBER]) end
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
    line(x+57,y+(if progress then 18 elseif detail=="" then 34 else 24),title,"bold",16,room,if icon==icons.money then accent else WHITE)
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
    local live=pull or fuel or timing or tracker or comfort or journey
    if not live and not event then return end
    if U.clock>=refreshAt then ratio,refreshAt=aspect(),U.clock+3 end
    local ok=Draw.on_screen(ratio,scale(ratio),function(sw:number,sh:number)
        local offset=if live and event then 76 elseif offer and offer.up and offer.card then offer.card.info.height+8 else 0
        local x,top=anchor(sw,sh,68+offset)
        local y=top+offset
        if event then notice(x,top,event) end
        if pull then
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
    if not ok and U.clock>=fallbackTick then
        fallbackTick=U.clock+3
        local msg=if pull then "Pull over safely" elseif fuel then "Fuel stop "..clockText(s.fuelLeft)
            elseif timing then Journal.timer(s) elseif tracker then j.tracker or "Waiting for riders"
            elseif comfort then "Comfort "..math.floor(s.comfort).."%" elseif journey then s.journey.status else ""
        if event then msg..="  "..event.title.."  "..event.detail.."  "..(event.value or "") end
        U.hud(6,msg,3)
    end
end

return M
