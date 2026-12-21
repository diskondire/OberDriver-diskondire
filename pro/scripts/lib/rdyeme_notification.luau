--!strict
-- Booking notification. Single-frame native game sprites, no queued notices.
-- Offer.tick owns the deadline and prompt lifecycle.
local Config = require("rdyeme_config")
local Draw = require("rdyeme_phone")
local U = require("rdyeme_util")
local Pref = require("rdyeme_preferences")
local Services = require("rdyeme_services")
local M = {}
local PANEL, WELL, TRACK = {20, 14, 40}, {41, 27, 73}, {99, 79, 136}
local WHITE, LIGHT = {255, 255, 255}, {226, 230, 235}
local GREEN, AMBER, RED = {78, 255, 196}, {255, 178, 62}, {255, 83, 81}
local ORIGIN, DEST = {255, 128, 192}, {193, 167, 255}
local W, H = 304, 134
local function anchor(sw: number, sh: number, h: number): (number, number)
    local x = math.clamp(sh*Config.cardX, 8, sw-W-8)
    local bottom = math.clamp(sh*Config.cardY,H+98,sh-8)
    return x, bottom-h
end

local function aspect(): number
    -- Same buffers and signature as VISE 0.9.0 ui_kit_game.screen.
    local w, h = buffer.create(8), buffer.create(8)
    local ok = U.call("GRAPHICS::GET_ACTUAL_SCREEN_RESOLUTION", "buf,buf->", w, h)
    local x, y = buffer.readi32(w, 0), buffer.readi32(h, 0)
    if ok and x >= 320 and y >= 200 and x <= 16384 and y <= 16384 then return x / y end
    return 16 / 9
end

local function fit(words: string, face: string, size: number, room: number): number?
    if not Draw.supports(words, face) then return nil end
    local result = Draw.fit(words, face, size, room)
    return if result>=11 then result else nil
end

-- Keep full labels on the offer object used by the phone and receipt.
local function shortLabel(text:string, fallback:string):string
    if fit(text,"medium",17,198) then return text end
    local clean=string.gsub(text,"[^ -~]","")
    local lo,hi=0,math.min(40,#clean)
    while lo<hi do
        local mid=math.ceil((lo+hi)/2)
        if fit(string.sub(clean,1,mid).."...","medium",17,198) then lo=mid else hi=mid-1 end
    end
    return if lo>=3 then string.sub(clean,1,lo).."..." else fallback
end

function M.prepare(info: any): any
    if not Pref.values.card or not Config.bookingCard or not info or not Draw.ready() then return nil end
    info=table.clone(info)
    info.pickup=shortLabel(info.pickup,"Pickup")
    info.destination=shortLabel(info.destination,"Destination")
    if info.via then info.via=shortLabel(info.via,"Second pickup") end
    local title = fit(info.heading or info.title, "bold", 19, 181)
    local a = fit(info.pickup, "medium", 17, 198)
    local b = fit(info.destination, "medium", 17, 198)
    local via = if info.via then fit(info.via,"medium",17,198) else 0
    if not (title and a and b and via) then
        U.log("booking: using native text for long or unsupported labels")
        return nil
    end
    return { info = info, aspect = aspect(), title = title, a = a, b = b, via = via }
end

function M.draw(card: any, left: number, duration: number, quick: boolean?): boolean
    local info = card.info
    local fraction = math.clamp(left / duration, 0, 1)
    local accent = if fraction <= 0.2 then RED elseif fraction <= 0.4 then AMBER else GREEN
    local scale = math.min(math.clamp(Config.cardScale, 0.7, 1.6), 1080 * card.aspect / (W + 24))
    local ok, why = Draw.on_screen(card.aspect, scale, function(sw: number, sh: number)
        local gap=if info.via then 25 else 0
        local more=gap+(if info.note then 24 else 0)
        local x,y = anchor(sw,sh,H+more)
        Draw.round_rect(x,y,W,H+more,18,PANEL,0.93)
        Draw.circle(x+33,y+27,19,WELL)
        Draw.ring(x+11,y+5,44,63,TRACK)
        Draw.ring(x+11,y+5,44,math.max(1,math.ceil(63*fraction)),accent)
        Draw.drawing("mark",x+18,y+12,30,30,WHITE)
        if info.heading then
            Draw.line(x+64,y+16,info.heading,"bold",card.title,WHITE)
            Draw.line(x+64,y+39,"Est. "..info.amount,"semibold",16,GREEN)
        else
            Draw.line(x+64,y+27,info.title,"bold",card.title,WHITE)
        end
        Draw.line(x+W-12,y+27,math.ceil(left).."s","bold",17,accent,1,"right")
        Draw.rect(x+21,y+63,2,19+gap,TRACK)
        Draw.circle(x+22,y+60,4,ORIGIN)
        Draw.circle(x+22,y+85+gap,4,DEST)
        if info.via then
            Draw.circle(x+22,y+85,4,ORIGIN)
            Draw.line(x+35,y+85,info.via,"medium",card.via,LIGHT)
            Draw.line(x+W-12,y+85,info.leg,"semibold",Draw.fit(info.leg,"semibold",16,54),LIGHT,1,"right")
        end
        Draw.line(x+35,y+60,info.pickup,"medium",card.a,LIGHT)
        Draw.line(x+35,y+85+gap,info.destination,"medium",card.b,LIGHT)
        Draw.line(x+W-12,y+60,info.near,"semibold",Draw.fit(info.near,"semibold",16,54),LIGHT,1,"right")
        Draw.line(x+W-12,y+85+gap,info.far,"semibold",Draw.fit(info.far,"semibold",16,54),LIGHT,1,"right")
        local hint = if quick then "Use prompts or open "..Config.title else "Open "..Config.title.." on your phone"
        if info.footer then hint=info.footer..(if quick then "" else " / Open phone") end
        if info.note then
            Draw.line(x+W/2,y+111+gap,info.note,"semibold",Draw.fit(info.note,"semibold",16,W-20),AMBER,1,"center")
        end
        Draw.line(x+W/2,y+113+more,hint,"semibold",Draw.fit(hint,"semibold",16,W-20),GREEN,1,"center")
    end)
    if not ok then U.log("booking card failed, using objective: " .. tostring(why)) end
    return ok
end

-- Transient events sit above the persistent pickup or booking card.
local Journal = require("rdyeme_journal")
local ratio, refreshAt = 16/9, -1
local function screenRatio(): number
    if U.clock>=refreshAt then
        ratio,refreshAt=aspect(),U.clock+3
    end
    return ratio
end

-- Immediate HUD sprites only. No prompt registration or extra input consumers.
local function paintControls(w:number,h:number)
    local x,y=math.floor(w*0.95)-302,math.floor(h*0.90)-56
    Draw.round_rect(x,y,302,56,15,PANEL,0.94)
    Draw.round_rect(x+10,y+11,49,34,9,WHITE)
    Draw.round_rect(x+243,y+11,49,34,9,WHITE)
    Draw.line(x+35,y+28,"LB","bold",19,PANEL,1,"center")
    Draw.line(x+267,y+28,"RB","bold",19,PANEL,1,"center")
    Draw.line(x+151,y+28,"Change page","semibold",21,WHITE,1,"center")
end
function M.pageControls(): boolean
    local aspectRatio=screenRatio()
    local ok=Draw.on_screen(aspectRatio,math.min(1,1080*aspectRatio/352),paintControls)
    return ok
end

local fallbackTick = -1
function M.events(j: any)
    local event = Journal.current()
    local s = j and j.record
    local fuel=s and s.fuelLeft and not s.closed and not s.pull
    local timing = s and not s.arrived and not s.closed
    local pull = s and s.pull
    local comfort = s and s.comfort and not s.closed and not pull and not timing and Pref.values.hud and U.clock<(s.meterUntil or 0)
    local journey=s and s.journey and not s.closed and not pull and U.clock<s.journey.showUntil and not comfort
    local tracker=nil
    if s and not timing and not pull and j.info and j.info.kind then
        if j.phase=="leave" then tracker=j.tracker or "Exiting"
        elseif not s.closed and (j.phase=="find" or j.phase=="pickup" or j.phase=="wait" or j.phase=="board") then
            local state=if j.phase=="board" then "Boarding" elseif j.walking or j.meeting then "Approaching" else "Waiting"
            tracker=j.tracker or (if j.first then "1 Seated / 2 "..state else state)
        end
    end
    if not event and not fuel and not timing and not pull and not comfort and not journey and not tracker then return end
    local ratio=screenRatio()
    local scale = math.min(math.clamp(Config.cardScale,0.7,1.6),1080*ratio/(W+24))
    local ok = Draw.on_screen(ratio,scale,function(sw: number, sh: number)
        local x,y = anchor(sw,sh,82)
        local function panel(top: number, title: string, detail: string, tone: any)
            Draw.round_rect(x,top,W,82,19,PANEL,0.93)
            Draw.circle(x+34,top+39,22,WELL)
            Draw.drawing("mark",x+14,top+19,40,40,WHITE)
            Draw.line(x+66,top+26,title,"bold",Draw.fit(title,"bold",19,224),tone)
            Draw.line(x+66,top+51,detail,"medium",Draw.fit(detail,"medium",17,224),LIGHT)
        end
        if event then panel(if fuel or timing or pull or comfort or journey or tracker then y-92 elseif j then y else y-170,event.title,event.detail,if event.warning then AMBER else GREEN) end
        if pull then
            panel(y,"Ride cancelled","Pull over for a safe exit",RED)
        elseif fuel then
            panel(y,if s.fuelFee then "Leave pump / -10%" else "Fuel stop",
                (if s.fuelFee then "Cancellation in " else "Fare penalty in ")..Journal.time(s.fuelLeft),
                if s.fuelFee then RED else AMBER)
        elseif tracker then
            local head=if j.phase=="leave" then "Drop-off" else "Pickup"
            panel(y,head.." / "..(s.row.riders or 1).." PAX",tracker,GREEN)
        elseif comfort then
            local n=math.clamp(s.comfort,0,100)
            local tone=if n>=95 then GREEN elseif n>=85 then LIGHT elseif n>=50 then AMBER
                elseif n>=25 then ORIGIN else RED
            local detail=if Pref.values.hitDetails and s.hitDetail and U.clock<(s.hitUntil or 0) then s.hitDetail
                elseif s.feedback and U.clock<(s.feedbackUntil or 0) then s.feedback
                else Config.rideName(s.row.service).."  /  "..Pref.feeling(n)
            panel(y,string.format("Comfort   %d%%",math.floor(n)),detail,tone)
            Draw.rect(x+18,y+69,W-36,3,TRACK)
            if n>0 then Draw.rect(x+18,y+69,(W-36)*n/100,3,tone) end
        elseif journey then
            panel(y,s.journey.status,if s.journey.traffic>=1 then "Journey / Traffic adjusted" else "Journey performance",
                if s.journey.status=="On time" or s.journey.status=="Ahead of schedule" then GREEN else AMBER)
        elseif timing then
            local tone = if s.left<=30 then RED elseif s.left<=60 then AMBER else GREEN
            local stop=Services.active
            local at=if s.row.via then (if s.pickupStart then "2/2  "..s.row.via else "1/2  "..s.row.pickup) else s.row.pickup
            panel(y,Journal.timer(s),if stop and stop.waiting then "Awaiting repair" elseif stop then stop.point.kind.." then "..at else at,tone)
            local ratioLeft = s.left/math.max(1,s.row.limit)
            if s.left < 0 then
                ratioLeft = if s.late>0 then (s.left+s.graceTime+s.cancelTime)/s.cancelTime
                    else (s.graceTime+s.left)/math.max(1,s.graceTime)
            end
            Draw.rect(x+18,y+69,W-36,3,TRACK)
            Draw.rect(x+18,y+69,(W-36)*math.clamp(ratioLeft,0.01,1),3,tone)
        end
    end)
    if not ok and U.clock >= fallbackTick then
        fallbackTick = U.clock + 3
        local msg = if pull then "Pull over safely" elseif fuel then "Fuel stop "..Journal.time(s.fuelLeft) elseif tracker then tracker elseif timing then Journal.timer(s) elseif comfort then "Comfort "..math.floor(s.comfort).."%" elseif journey then s.journey.status else ""
        if event then msg = msg .. "  " .. event.title .. "  " .. event.detail end
        U.hud(6,msg,3)
    end
end

return M
