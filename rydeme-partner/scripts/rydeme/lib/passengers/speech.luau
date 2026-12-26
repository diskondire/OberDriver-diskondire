--!strict
-- Conversation choices and timing. Voice owns playback and the turn queue.
local U = require("rydeme/core/util")
local H = require("vise_helpers")
local Voice = require("rydeme/passengers/voice")
local call, log = U.call, U.log
local M = {}
type Job = { hails: boolean?, hailed: boolean?, hailed_at: number? }
type Turn = Voice.Turn
-- A tip of this share of the fare or more is thanked warmly.
local BIG_TIP = 0.3
-- Without a tip the driver says the grudging thanks this often, else a goodbye where they have one for this fare.
local MEH_SHARE = 0.5
local BYE_GAP = 0.3
local BACK_SHARE = 0.5
local BYE_SHARE = 0.3
local last_answer: number? = nil
-- Two lines that answer each other start this far apart: close together, never a pause between them.
local TALK_GAP_MIN, TALK_GAP_MAX = 0.4, 1.0
local HELLO_TALK = 0.5
-- Within 10 s of the fare's greeting the game's rules give the driver a remark on them instead of the answer.
local HAIL_MEMORY = 10.5

local function in_sight(of: string, what: string): boolean
    local ok, clear = call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", of, what, true, true)
    return ok and clear == true
end

local function is_man(ped: string): boolean
    local ok, male = call("PED::IS_PED_MALE", "h->b", ped)
    return ok and male == true
end

local function byes_for(driver: string, fare: string): { number }
    local byes: { number } = {}
    local to_man = is_man(fare)
    if to_man then
        table.insert(byes, Voice.DRIVER_BYE_MAN)
    end
    if not is_man(driver) then
        table.insert(byes, Voice.DRIVER_BYE_ANY)
        if not to_man then
            table.insert(byes, Voice.DRIVER_BYE_WOMAN)
        end
    end
    return byes
end

local function no_tip_answer(driver: string, fare: string): number
    local byes = byes_for(driver, fare)
    if #byes == 0 or math.random() < MEH_SHARE then
        return Voice.DRIVER_THANKS_MEH
    end
    local fresh: { number } = {}
    for _, c in byes do
        if c ~= last_answer then
            table.insert(fresh, c)
        end
    end
    local from = if #fresh > 0 then fresh else byes
    last_answer = from[math.random(1, #from)]
    return last_answer :: number
end

local function tip_answer(driver: string, fare: string, big: boolean): number
    local plain = { Voice.DRIVER_THANKS, Voice.DRIVER_THANKS_TOO }
    local thanks = if big then { Voice.DRIVER_THANKS_BIG } else plain
    local byes = byes_for(driver, fare)
    local bye_first = #byes > 0 and math.random() < BYE_SHARE
    for _, lines in (if bye_first then { byes, thanks, plain } else { thanks, plain, byes }) do
        local fresh: { number } = {}
        for _, c in lines do
            if c ~= last_answer then
                table.insert(fresh, c)
            end
        end
        if #fresh > 0 then
            last_answer = fresh[math.random(1, #fresh)]
            return last_answer :: number
        end
    end
    return thanks[1]
end

function M.back_line(fare: string?)
    local driver = H.player_ped()
    if driver ~= nil and fare ~= nil and is_man(driver) and math.random() < BACK_SHARE then
        Voice.say(driver, Voice.DRIVER_BACK, 0.5, fare)
    end
end

local function talk_gap(): number
    return TALK_GAP_MIN + math.random() * (TALK_GAP_MAX - TALK_GAP_MIN)
end

function M.hail(j: Job, fare: string, cab: string, d: number)
    if not j.hails or j.hailed or not in_sight(fare, cab) then
        return
    end
    j.hailed, j.hailed_at = true, U.clock
    log(string.format("the fare greets the cab from %.0f m", d))
    Voice.say(fare, Voice.FARE_HAILS, 0, H.player_ped())
end

function M.cancel(fare: string, angry: boolean?)
    if angry then
        Voice.say(fare, if math.random() < 0.5 then Voice.FARE_FURIOUS else Voice.FARE_FURIOUS_TOO, 0, H.player_ped())
    else
        Voice.say(fare, Voice.FARE_CANCELLED)
    end
    Voice.say(H.player_ped(), Voice.DRIVER_CANCELLED, 1.5)
end

function M.greet(j: Job, fare: string)
    local driver = H.player_ped()
    local greeting = Voice.DRIVER_GREETS[math.random(1, #Voice.DRIVER_GREETS)]
    local driver_first = math.random() < 0.5
    if driver == nil or math.random() >= HELLO_TALK then
        local gap = talk_gap()
        Voice.say(driver, greeting, if driver_first then 0 else gap, fare)
        Voice.say(fare, Voice.FARE_GREET, if driver_first then gap else 0, driver)
    else
        local hello: Turn = { who = "driver", ped = driver, context = greeting, to = fare, gap = talk_gap() }
        local old: Turn = { who = "fare", ped = fare, context = Voice.FARE_GREET, to = driver }
        local turns: { Turn } = {
            { who = "fare", ped = fare, context = Voice.FARE_ASKS, to = driver, gap = talk_gap(),
                or_else = if driver_first then { old } else { old, hello } },
            { who = "driver", ped = driver, context = Voice.DRIVER_ANSWERS, to = fare,
                after = if j.hailed_at ~= nil then j.hailed_at + HAIL_MEMORY else nil },
            { who = "fare", ped = fare, context = Voice.FARE_AGREES, to = driver },
        }
        if driver_first then
            table.insert(turns, 1, hello)
        end
        Voice.talk("hello", turns)
    end
end

-- One short exchange at most. Use an independent sequence and skip the
-- next eligible trip after an attempt, since we have only one proven opener.
local skipNext=false
local sequence=0
function M.plan(j:any, direct:number)
    local s=j.record
    if not s.policy or not s.policy.smallTalk or direct<1000 or j.ticket.name=="Moto" then return end
    if skipNext then skipNext=false log("journey chat: resting after playback") return end
    sequence+=1
    s.chat={initial=direct, threshold=0.30+((sequence*17)%26)/100, check=U.clock+15}
    log(string.format("journey chat: planned %.0f-70%% of %.0fm",100*s.chat.threshold,direct))
end

local function waiting(chat:any, reason:string)
    if chat.reason~=reason and U.clock>=(chat.reportAt or 0) then
        log("journey chat: waiting / "..reason)
        chat.reason,chat.reportAt=reason,U.clock+5
    end
end

local function blocker(j:any, driver:string):string?
    local phone=vise.gameui and vise.gameui.phone
    if not phone or not phone.is_open then return "phone API" end
    local ok,open=pcall(phone.is_open)
    if not ok or open~=false then return "phone open" end
    local known,busy=call("AUDIO::_IS_ANY_SCRIPTED_CONVERSATION_ONGOING","b->b",false)
    if not known or busy~=false then return "scripted conversation" end
    local visible,prompt=call("HUD::_UI_PROMPT_GET_ACTIVE_PROMPT_TEXT","->u64")
    if not visible or (prompt~=0 and not (type(prompt)=="string" and prompt:match("^0[xX]0+$"))) then return "active prompt" end
    local valid,mission=call("HUD::_UI_IS_MISSION_HUD_TRACKER_PROMPT_VISIBLE","->b")
    if not valid or mission~=false then return "mission prompt" end
    for _,ped in {driver,j.fare,j.first,j.third} do
        if not U.exists(ped) then return "missing participant" end
        local seated,inside=call("PED::IS_PED_SITTING_IN_VEHICLE","h,h->b",ped,j.cab)
        if not seated or inside~=true then return "not seated" end
        local read,state=call("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED","h->i32",ped)
        if not read or type(state)~="number" or (state>=0 and state<0x80000000) then return "mobile phone" end
        local heard,speaking=call("AUDIO::IS_ANY_SPEECH_PLAYING","h->b",ped)
        if not heard or speaking~=false then return "other speech" end
    end
    return nil
end

function M.travel(j:any, toStop:number, velocity:number, driving:boolean)
    local s=j.record
    local chat=s.chat
    if not chat then return end
    local fraction=1-(toStop+(j.straightTail or 0))/chat.initial
    if s.closed or s.pull or fraction>0.70 or j.phase~="ride" or j.exiting then
        if not chat.started then log("journey chat: window ended / "..(chat.reason or "no safe opening")) end
        Voice.stopAmbient()
        s.chat=nil
        return
    end
    local safe=driving and velocity>=3 and velocity<40 and toStop>120 and fraction>=chat.threshold
        and not j.phone_kept and not j.phone_out and not s.fuelLeft and not j.missing
        and not j.verifyAt and not s.turnLocked and (s.fast or 0)==0 and (s.turn or 0)==0
        and U.clock>=(s.hitUntil or 0) and U.clock>=(s.feedbackUntil or 0)
        and (j.unseated or 0)==0 and s.policy.smallTalk
    if not safe then
        if chat.started then Voice.stopAmbient() s.chat=nil
        elseif fraction>=chat.threshold and U.clock>=chat.check then
            waiting(chat,if j.phone_kept or j.phone_out then "passenger phone" else "driving or safety")
        end
        return
    end
    if chat.started or U.clock<chat.check or Voice.busy() then return end
    chat.check=U.clock+3
    local driver=H.player_ped()
    if not driver or not j.fare then return end
    local fare=j.fare
    local companion=if j.info.kind=="Group" then j.first else nil
    local other=companion or driver
    local turns:{Turn}={
        {who="fare",ped=fare,context=Voice.FARE_ASKS,to=other},
        {who=if companion then "fare" else "driver",ped=other,to=fare,
            context=if companion then Voice.FARE_AGREES else Voice.DRIVER_ANSWERS},
    }
    Voice.talk("journey",turns,function()
        if s.chat~=chat or s.closed or s.pull or j.phase~="ride" or j.exiting or j.fare~=fare
            or (companion and j.first~=companion) or H.player_ped()~=driver then return false end
        local reason=blocker(j,driver)
        if reason then waiting(chat,reason) return false end
        return true
    end,function(accepted:boolean)
        -- A blocked turn never reaches playback. Allow another check after three seconds.
        if accepted then
            chat.started=true
            skipNext=true
            log("journey chat: opener accepted")
        else
            s.chat=nil
            log("journey chat: voice refused opener")
        end
    end)
end

function M.goodbye(fare: string, fare_price: number, tip: number)
    local driver = H.player_ped()
    local turns: { Turn } = { { who = "fare", ped = fare, context = Voice.FARE_BYE, to = driver, hand = true, out = fare } }
    local thanks = if driver == nil then nil elseif tip <= 0 then no_tip_answer(driver, fare)
        else tip_answer(driver, fare, tip >= fare_price * BIG_TIP)
    if driver ~= nil and thanks ~= nil then
        table.insert(turns, { who = "driver", ped = driver, context = thanks, to = fare, gap = BYE_GAP })
    end
    Voice.talk("goodbye", turns)
end

return M
