--!strict
-- RydeME Partner's screen inside the phone: a display surface of ours put on the phone in the hand, drawn every frame with
-- sprites of our own pictures (as VICEHUSTLING's TRAP app does). Needs VISE ticking every game frame (0.6.0,
-- game_tick = frame): a frame without the sprites shows the surface empty.
-- 1.0.2.1: _ALLOCATE_RENDER_TARGET i32,i32,i32,b->i32 (690 x 1206 as the phone's), _UPDATE_RENDER_TARGET_ON_ENTITY
-- h,i32,i32 (entity, 0, surface), HUD::_GET_ENTITY_RENDER_TARGET_ID h,i32->i32 (the phone's own, given back),
-- HUD::SET_TEXT_RENDER_ID i32 (0: the screen), _DRAW_SCRIPT_SPRITE_WITH_UV (picture's store key, its name hash, middle
-- x, y, w, h in parts of the surface, turn, r, g, b, a 0..255, u1, v1, u2, v2).

local U = require("rydeme/core/util")
local Glyphs = require("rydeme/ui/glyphs")
local Cjk = require("rydeme/ui/cjk")

local call, log = U.call, U.log

local M = {}

M.W, M.H = 690, 1206
-- Frames drawn into the surface before it goes on the phone (an empty one showed the phone's lock screen).
local WARM = 3

export type Colour = { number }
type Pic = { key: string, hash: number, w: number, h: number }
local pics: { [string]: Pic } = {}
type Face = { px: number, ascent: number, descent: number, glyphs: { [number]: { number } }, kern: { [number]: number } }
local FACES = (Glyphs.faces :: any) :: { [string]: Face }
local loaded = false

local rt, rt_was, phone: string?, linked, drawn = -1, -1, nil, false, 0
local attempts, retryAt, binding = 0, 0, 0
local submitted, probeAt, reportsOriginal = false, 0, false

local function load(path: string, name: string, w: number, h: number)
    local g = (vise :: any).gameui
    if g == nil or g.picture_load == nil then
        return
    end
    local ok, key, err = pcall(g.picture_load, path, name)
    if ok and key then
        pics[name] = { key = tostring(key), hash = vise.joaat(name), w = w, h = h }
    else
        log(string.format("phone screen: picture %s not loaded: %s", name, tostring(if ok then err else key)))
    end
end

type LabelGroup = { face:string, size:number, align:string, scale:number, words:{[string]:{number}} }
-- BEGIN label artwork (tools/label_art.ps1)
local LABEL_W, LABEL_H = 1024, 512
local LABELS: {[string]: LabelGroup} = {
    action = { face="semibold", size=24, align="left", scale=1, words={
        ["Total paid"] = {124,416,107,24,-1,-10},
        ["Fuel & repair"] = {692,388,137,24,-1,-10},
        ["Ride activity"] = {833,388,136,24,-1,-10},
        ["Return to normal dispatch"] = {407,388,281,24,-1,-10},
    }},
    caption = { face="semibold", size=22, align="left", scale=1, words={
        ["Driver updates"] = {853,416,147,22,-1,-9},
        ["View ride performance"] = {235,416,228,22,-1,-9},
        ["Dispatch & protection"] = {467,416,217,22,-1,-9},
    }},
    detail = { face="semibold", size=23, align="left", scale=1, words={
        ["Restrictions and recent incidents."] = {319,444,348,20,-1,-10},
        ["Your progress and driving goals."] = {633,358,332,24,-1,-10},
        ["Move up or down to view each benefit."] = {2,388,401,24,-1,-10},
        ["Current vehicle"] = {404,470,160,20,-1,-10},
        ["Go online to receive rides"] = {671,444,263,20,-1,-10},
        ["Vehicle condition"] = {220,470,180,20,-1,-10},
    }},
    durations = { face="medium", size=19, align="center", scale=1, words={
        ["Pickup"] = {644,470,64,20,-32,-8},
        ["Boarding"] = {938,444,84,20,-42,-8},
        ["Total"] = {973,388,46,16,-23,-8},
    }},
    fare = { face="semibold", size=26, align="left", scale=1, words={
        ["Fare breakdown"] = {124,444,191,21,-1,-10},
    }},
    heading = { face="bold", size=16, align="left", scale=2, words={
        ["Head to pickup"] = {513,158,224,32,-1,-13},
        ["Pickup due soon"] = {263,158,246,32,-1,-13},
        ["Pickup grace period"] = {612,86,296,32,-1,-13},
        ["Late pickup"] = {2,194,174,32,-1,-13},
        ["First pickup"] = {741,158,176,32,-1,-13},
        ["Second pickup"] = {454,44,222,33,-1,-14},
        ["Third pickup"] = {835,122,187,32,-1,-13},
        ["Passenger boarding"] = {311,86,297,32,-1,-13},
        ["Passengers boarding"] = {680,44,314,32,-1,-13},
        ["At pickup"] = {180,194,142,32,-1,-13},
        ["Passenger comfort"] = {2,122,284,32,-1,-13},
        ["Booking accepted"] = {290,122,269,32,-1,-13},
        ["Booking declined"] = {2,158,257,32,-1,-13},
        ["Fuel stop"] = {326,194,138,32,-1,-13},
        ["Drop-off"] = {468,194,129,32,-1,-13},
        ["Ride cancelled"] = {408,328,218,26,-1,-13},
        ["Dispatch suspended"] = {2,86,305,32,-1,-13},
        ["Vehicle destroyed"] = {563,122,268,32,-1,-13},
    }},
    history = { face="semibold", size=26, align="left", scale=1, words={
        ["RydeBike"] = {127,296,113,27,-1,-11},
        ["RydeLite"] = {244,296,106,27,-1,-11},
        ["RydeGo"] = {926,194,96,27,-1,-11},
        ["RydeXL"] = {911,328,94,26,-1,-10},
        ["RydePlus"] = {119,358,112,26,-1,-10},
        ["RydePlus XL"] = {630,328,151,26,-1,-10},
        ["RydeBlack"] = {882,296,128,26,-1,-10},
        ["RydePool"] = {2,358,113,26,-1,-10},
    }},
    intro = { face="regular", size=24, align="left", scale=1, words={
        ["Choose a driver profile to continue."] = {2,328,402,26,-1,-11},
        ["Choose the types of rides you want to accept."] = {354,296,524,26,-1,-11},
        ["Your rides, earnings and progress."] = {235,358,394,25,-1,-10},
    }},
    metric = { face="semibold", size=21, align="left", scale=1, words={
        ["Passenger rating"] = {688,416,161,22,-1,-9},
    }},
    offer = { face="bold", size=19, align="left", scale=2, words={
        ["RydeBike"] = {596,2,168,38,-1,-16},
        ["RydeLite"] = {2,44,158,38,-1,-16},
        ["RydeGo"] = {164,44,142,38,-1,-16},
        ["RydeXL"] = {310,44,140,38,-1,-16},
        ["RydePlus"] = {768,2,167,38,-1,-16},
        ["RydePlus XL"] = {2,2,223,38,-1,-16},
        ["RydeBlack"] = {229,2,190,38,-1,-16},
        ["RydePool"] = {423,2,169,38,-1,-16},
    }},
    preferences = { face="semibold", size=29, align="left", scale=1, words={
        ["Booking preferences"] = {2,230,273,29,-1,-12},
    }},
    request = { face="semibold", size=29, align="left", scale=1, words={
        ["RydeBike"] = {597,230,126,29,-1,-12},
        ["RydeLite"] = {127,263,118,29,-1,-12},
        ["RydeGo"] = {912,86,107,29,-1,-12},
        ["RydeXL"] = {367,263,105,29,-1,-12},
        ["RydePlus"] = {857,230,125,29,-1,-12},
        ["RydePlus XL"] = {279,230,168,29,-1,-12},
        ["RydeBlack"] = {451,230,142,29,-1,-12},
        ["RydePool"] = {727,230,126,29,-1,-12},
    }},
    result = { face="semibold", size=19, align="left", scale=1, words={
        ["Passenger rating"] = {712,470,146,19,-1,-8},
        ["Comfort"] = {930,470,73,16,-1,-8},
    }},
    rideType = { face="semibold", size=28, align="left", scale=1, words={
        ["RydeBike"] = {2,263,121,29,-1,-12},
        ["RydeLite"] = {249,263,114,29,-1,-12},
        ["RydeGo"] = {476,263,103,29,-1,-12},
        ["RydeXL"] = {921,158,101,28,-1,-11},
        ["RydePlus"] = {2,296,121,28,-1,-11},
        ["RydePlus XL"] = {583,263,162,28,-1,-11},
        ["RydeBlack"] = {749,263,137,28,-1,-11},
        ["RydePool"] = {890,263,122,28,-1,-11},
    }},
    safety = { face="semibold", size=30, align="left", scale=1, words={
        ["How to return to driving"] = {601,194,321,31,-1,-13},
    }},
    section = { face="semibold", size=20, align="left", scale=1, words={
        ["PARTNER PROGRAMME"] = {2,494,226,16,-1,-8},
        ["Go online when eligible."] = {2,470,214,20,-1,-8},
    }},
    simulation = { face="semibold", size=13, align="left", scale=2, words={
        ["No payout"] = {785,328,122,26,-1,-11},
    }},
    tabs = { face="semibold", size=23, align="center", scale=1, words={
        ["Home"] = {862,470,64,19,-32,-9},
        ["Ride Types"] = {2,416,118,24,-59,-10},
        ["Activity"] = {939,2,82,24,-41,-10},
        ["Career"] = {568,470,72,20,-36,-10},
    }},
    topics = { face="regular", size=21, align="left", scale=1, words={
        ["2 questions"] = {2,444,118,22,-1,-9},
    }},
}
-- END label artwork

-- Once, on the game's script thread.
function M.load()
    if loaded then
        return
    end
    loaded = true
    load("rydeme/media/rdyeme_px.png", "rdyeme_px", 8, 8)
    load("rydeme/media/rdyeme_round.png", "rdyeme_round", 256, 256)
    load("rydeme/media/rdyeme_glyphs.png", "rdyeme_glyphs", Glyphs.width, Glyphs.height)
    load("rydeme/media/rdyeme_masks.png", "rdyeme_masks", 512, 256)
    load("rydeme/media/icons/rdyeme_timer.png", "rdyeme_timer", 1024, 1024)
    load("rydeme/media/icons/rdyeme_ui.png", "rdyeme_ui", 1024, 1024)
    load("rydeme/media/branding/rdyeme_mark.png", "rdyeme_mark", 1254, 1254)
    load("rydeme/media/icons/rdyeme_menu.png", "rdyeme_menu", 1536, 1632)
    load("rydeme/media/rdyeme_labels.png", "rdyeme_labels", LABEL_W, LABEL_H)
end

function M.ready(): boolean
    return pics.rdyeme_px ~= nil and pics.rdyeme_glyphs ~= nil
end

local function find_phone(me: string): string?
    local okm, model = call("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", me)
    if not okm or model == nil then
        return nil
    end
    local hands = { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" }
    for _, name in hands do
        local ok, e = call(name, "h->h", me)
        if ok and e ~= nil and vise.native.handle_valid(e) then
            local ok2, m = call("ENTITY::GET_ENTITY_MODEL", "h->u32", e)
            if ok2 and m == model then
                return e
            end
        end
    end
    return nil
end

local function target(p: string): number?
    local ok, id = call("HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", p, 0)
    return if ok and type(id) == "number" and id >= 0 then id else nil
end

-- Recheck the device at the point of input. A phone or target can change
-- between the last paint and the next UI message, even with a reused ID.
function M.binding(me: string?): number?
    local p = phone
    -- Immediately after frame(), attach() has already checked the player's hand.
    if not linked or not p or (me and find_phone(me) ~= p) then return nil end
    if target(p) ~= rt then return nil end
    return binding
end

-- Some VISE builds leave the original target ID visible after a successful
-- submission. Recheck the actual handset and target at each trip action.
-- This is deliberately separate from verified binding for reset and delete.
function M.tripSurface(me: string?): boolean
    local p = phone
    if not me or not p or not submitted or linked or not reportsOriginal or find_phone(me) ~= p then return false end
    local live = target(p)
    return live == rt_was or live == rt
end

-- The phone's display back to the game, our surface released.
function M.detach()
    if rt >= 0 then
        -- A failed bind may have taken effect. Never overwrite another owner's target.
        if attempts > 0 and phone ~= nil and vise.native.handle_valid(phone :: string) and rt_was >= 0 then
            local current = target(phone :: string)
            -- Cancel a delayed update before freeing its surface, even when
            -- the phone still reports its original display.
            if current == rt or (submitted and not linked and current == rt_was) then
                call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", -- vise-validate: ignore
                    phone, 0, rt_was)
            end
        end
        call("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", rt)
    end
    rt, rt_was, phone, linked, drawn = -1, -1, nil, false, 0
    attempts, retryAt = 0, 0
    submitted, probeAt, reportsOriginal = false, 0, false
end

-- A surface ready to draw into for the phone in the hand; false when there is no phone in a hand.
local function attach(me: string): boolean
    local p = find_phone(me)
    if p == nil then
        return false
    end
    if phone ~= nil and p ~= phone then
        M.detach()
    end
    if rt < 0 then
        local was = target(p)
        if was == nil then return false end
        local ok, id = call("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", M.W, M.H, 28, false)
        if not ok or type(id) ~= "number" or id <= 0 or id == was then
            return false
        end
        rt, phone, linked, drawn = id, p, false, 0
        rt_was = was
    end
    return true
end

-- A submission may take effect before the target query reflects it. Keep
-- painting every frame, but grant a binding only after positive readback.
-- The second result only reports a completed paint on a submitted surface.
-- It cannot authorize a booking or a destructive profile action.
function M.frame(me: string, paint: () -> ()): (boolean, boolean)
    if not M.ready() or not attach(me) then
        M.detach()
        return false, false
    end
    -- A rejected submission cannot show any pixels. Avoid redrawing a
    -- disconnected surface after a throw or a change of owner.
    if not submitted and (attempts >= 3 or U.clock < retryAt) then return false, false end
    if not call("HUD::SET_TEXT_RENDER_ID", "i32->", rt) then
        call("HUD::SET_TEXT_RENDER_ID", "i32->", 0)
        return false, false
    end
    local ok, err = pcall(paint)
    local restored = call("HUD::SET_TEXT_RENDER_ID", "i32->", 0)
    if not ok then
        log("phone screen: " .. tostring(err))
        return false, false
    end
    if not restored then return false, false end
    if not linked then
        drawn += 1
        if drawn < WARM or U.clock < probeAt then return false, submitted and reportsOriginal end
        local current = target(phone :: string)
        reportsOriginal = current == rt_was
        if submitted and current == rt then
            log("phone screen: delayed target confirmed")
        else
            -- Check again one frame after submission, then at the retry deadline.
            -- Once retries run out, only poll for late confirmation twice a second.
            if attempts >= 3 or U.clock < retryAt then
                probeAt = if attempts >= 3 then U.clock + 0.5 else retryAt
                return false, submitted and reportsOriginal
            end
            attempts += 1
            retryAt = U.clock + 0.25
            if current ~= rt_was then
                probeAt = retryAt
                if attempts == 1 then log("phone screen: original target changed before bind") end
                return false, false
            end
            local okBind = call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", phone, 0, rt) -- vise-validate: ignore
            submitted = submitted or okBind
            local actual = if okBind then target(phone :: string) else nil
            reportsOriginal = actual == rt_was
            if actual ~= rt then
                if attempts == 1 then log("phone screen: awaiting target confirmation") end
                if attempts == 3 then log("phone screen: target unconfirmed, bind retries stopped") end
                return false, submitted and reportsOriginal
            end
        end
        linked = true
        binding += 1
    end
    return true, true
end

-- ---- drawing, in surface pixels (690 x 1206, y down) ----

local N = vise.native.call
local SPRITE = "GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV"
local SIG = "u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->"

-- A synchronous HUD pass borrows only the sprite helpers. No render-target
-- switch or external overlay. Always restore the phone coordinate system.
local width, height = M.W, M.H

function M.on_screen(aspect: number, scale: number, paint: (number, number) -> ()): (boolean, any)
    if not M.ready() or not pics.rdyeme_timer or not pics.rdyeme_round or not pics.rdyeme_ui then
        return false, "missing sprite atlas"
    end
    height = 1080 / scale
    width = height * aspect
    local ok, why = pcall(paint, width, height)
    width, height = M.W, M.H
    return ok, why
end

local function sprite(p: Pic, x: number, y: number, w: number, h: number, c: Colour, a: number, u1: number,
    v1: number, u2: number, v2: number)
    N(SPRITE, SIG, p.key, p.hash, (x + w / 2) / width, (y + h / 2) / height, w / width, h / height, 0, c[1], c[2], c[3],
        math.floor(a * 255 + 0.5), u1, v1, u2, v2)
end

-- tools/notification_art.mjs packs the HUD in a 512-unit viewBox at 2x.
function M.hudArt(x:number,y:number,w:number,h:number,u:number,v:number,uw:number,vh:number,c:Colour)
    sprite(pics.rdyeme_timer,x,y,w,h,c,1,u/512,v/512,(u+uw)/512,(v+vh)/512)
end

function M.rect(x: number, y: number, w: number, h: number, c: Colour, a: number?)
    if w <= 0 or h <= 0 then return end
    sprite(pics.rdyeme_px, x, y, w, h, c, a or 1, 0.25, 0.25, 0.75, 0.75)
end

function M.circle(cx: number, cy: number, r: number, c: Colour, a: number?)
    sprite(pics.rdyeme_round, cx - r, cy - r, 2 * r, 2 * r, c, a or 1, 0, 0, 1, 1)
end

-- A box with round corners of radius r: the middle as three boxes, the corners as quarters of the disc.
function M.round_rect(x: number, y: number, w: number, h: number, r: number, c: Colour, a: number?)
    local al = a or 1
    r = math.min(r, w / 2, h / 2)
    if r < 1 then
        M.rect(x, y, w, h, c, al)
        return
    end
    M.rect(x + r, y, w - 2 * r, h, c, al)
    M.rect(x, y + r, r, h - 2 * r, c, al)
    M.rect(x + w - r, y + r, r, h - 2 * r, c, al)
    local d = pics.rdyeme_round
    sprite(d, x, y, r, r, c, al, 0, 0, 0.5, 0.5)
    sprite(d, x + w - r, y, r, r, c, al, 0.5, 0, 1, 0.5)
    sprite(d, x, y + h - r, r, r, c, al, 0, 0.5, 0.5, 1)
    sprite(d, x + w - r, y + h - r, r, r, c, al, 0.5, 0.5, 1, 1)
end

-- Our own drawings (ui_build.py): x, y, width and height in the picture.
local UI = {
    streets = { 0, 0, 690, 450 }, route = { 0, 450, 690, 450 }, mark = { 704, 340, 304, 304 }, car = { 804, 4, 96, 96 },
    play = { 908, 4, 96, 96 }, stop = { 700, 108, 96, 96 }, case = { 804, 108, 96, 96 }, coins = { 908, 108, 96, 96 },
    cup = { 700, 212, 96, 96 }, pin = { 804, 212, 96, 96 }, halo = { 908, 212, 96, 96 },

} :: { [string]: { number } }

-- Pixel bounds in the approved menu sheet compiled by tools/menu_art.mjs.
local MENU: {[string]:{number}} = {
    logo={3,1220,392,392}, headerLogo={1160,1480,128,128}, wordmark={415,1257,370,115}, background={1060,1500,20,20}, footer={1110,1500,20,20},
    rowOff={406,1455,607,170}, rowOn={808,1279,607,170},
    sunset={0,0,690,1206}, driver1={704,196,168,212}, driver2={880,196,168,212},
    pickupArt={1056,196,228,212}, dispatchArt={1296,196,228,212},
}
for i,name in {"home","car","activity","career","settings","bell","star","clock","power","crown","fuel","receipt",
    "sun","chevron","check","checkCircle","lock","route","code","shield","trend","users","user","trophy",
    "pin","money","flag","wrench","help","info","back","close","play","pause","comfort","bike"} do
    MENU[name] = {704+(i-1)%12*64,math.floor((i-1)/12)*64,64,64}
end
for i,name in {"calendar","week","warning","bolt","plane","seat"} do
    MENU[name]={416+(i-1)*64,1380,64,64}
end
MENU.reset={1472,0,64,64}
for i,name in {"tier1","tier2","tier3","tier4","tier5","safe","wanted","timed"} do
    MENU[name]={1424,1280+(i-1)*43,108,40}
end
for i,name in {"offline","online","selected","panel","primary"} do
    MENU[name] = {704,420+(i-1)*168,610,156}
end
for i,name in {"Moto","Saver","Economy","Economy XL","Premium","Premium XL","Executive"} do
    MENU[name] = {1328,420+(i-1)*120,154,112}
end

-- Dark atlas fills brighten on the phone's linear target. Attenuate only
-- surfaces. Leave glyphs, portraits, vehicles and branding at full colour.
local DARK = {40, 38, 48}
local BANNER = {84, 72, 100}
local ACCENT = {144, 102, 172}
local SURFACE: {[string]: Colour} = {
    panel=DARK, rowOff=DARK, rowOn=DARK, offline=BANNER, online=BANNER,
    selected=ACCENT, primary=ACCENT, sunset=BANNER,
    tier1=DARK, tier2=DARK, tier3=DARK, tier4=DARK, tier5=DARK,
    safe=DARK, wanted=DARK, timed=DARK,
}
local UNTINTED={255,255,255}
function M.menu(name:string,x:number,y:number,w:number,h:number,c:Colour?,a:number): boolean
    local p,b=pics.rdyeme_menu,MENU[name]
    if not p or not b then return false end
    sprite(p,x,y,w,h,c or SURFACE[name] or UNTINTED,a,b[1]/p.w,b[2]/p.h,(b[1]+b[3])/p.w,(b[2]+b[4])/p.h)
    return true
end

function M.drawing(name: string, x: number, y: number, w: number, h: number, c: Colour, a: number?)
    -- Preserve the transparent border and original colours. The old atlas
    -- still supplies a fallback on hosts that reject the standalone picture.
    if name=="mark" and pics.rdyeme_mark then
        sprite(pics.rdyeme_mark,x,y,w,h,UNTINTED,a or 1,0,0,1,1)
        return
    end
    local p, b = pics.rdyeme_ui, UI[name]
    if p ~= nil then
        sprite(p, x, y, w, h, c, a or 1, b[1] / p.w, b[2] / p.h, (b[1] + b[3]) / p.w, (b[2] + b[4]) / p.h)
    end
end

-- Parts of the mask picture (make_masks.py), half a pixel in: the ramp runs from clear to solid.
local MASKS = {
    ramp = { 0.5 / 512, 0.5 / 256, 255.5 / 512, 255.5 / 256 },
    corner = { 320.5 / 512, 0.5 / 256, 447.5 / 512, 127.5 / 256 },
}

-- A fade into `c`, solid at its left side.
function M.fade_left(x: number, y: number, w: number, h: number, c: Colour, a: number?)
    local p = pics.rdyeme_masks
    if p ~= nil then
        local m = MASKS.ramp
        sprite(p, x, y, w, h, c, a or 1, m[3], m[2], m[1], m[4])
    end
end

-- Round corners for a picture's right side: what lies outside them painted over with `c`, the colour behind.
function M.round_right(x: number, y: number, w: number, h: number, r: number, c: Colour, a: number?)
    local p = pics.rdyeme_masks
    if p == nil then
        return
    end
    local m = MASKS.corner
    sprite(p, x + w - r, y, r, r, c, a or 1, m[3], m[2], m[1], m[4])
    sprite(p, x + w - r, y + h - r, r, r, c, a or 1, m[3], m[4], m[1], m[2])
end

-- ---- the game's own UI pictures, by key (needs a VISE whose texture_set takes single pictures) ----

local KEEP = 2.0 -- seconds a picture is held after it was last drawn
local held: { [string]: number } = {}

-- Asks for a picture of the game; true once it can be drawn.
function M.game_ready(key: string): boolean
    local g = (vise :: any).gameui
    if g == nil or g.texture_set == nil then
        return false
    end
    local ok, there = pcall(g.texture_set, key)
    if ok and there ~= nil then
        held[key] = U.clock
    end
    return ok and there == true
end

-- The part u1, v1 to u2, v2 of a picture of the game (0 to 1; all of it when left out); false while there is none.
function M.game_image(key: string, x: number, y: number, w: number, h: number, c: Colour, a: number?, u1: number?,
    v1: number?, u2: number?, v2: number?): boolean
    if not M.game_ready(key) then
        return false
    end
    -- a picture's key is its group's handle too (a group of one)
    N("GRAPHICS::_DRAW_SPRITE_WITH_UV", "u64,u64,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->", key, key,
        (x + w / 2) / M.W, (y + h / 2) / M.H, w / M.W, h / M.H, 0, c[1], c[2], c[3],
        math.floor((a or 1) * 255 + 0.5), u1 or 0, v1 or 0, u2 or 1, v2 or 1)
    return true
end

-- Pictures not drawn for a while go back to the game; all of them when `all`.
function M.game_release(all: boolean?)
    for key, at in held do
        if all or U.clock - at > KEEP then
            held[key] = nil
            pcall((vise :: any).gameui.texture_set_release, key)
        end
    end
end

-- The character codes of a UTF-8 text (forms of one to three bytes; others are left out). VISE's Luau has no utf8.
local function codes(s: string): { number }
    local out = {}
    local i, n = 1, #s
    while i <= n do
        local b = string.byte(s, i)
        if b < 0x80 then
            table.insert(out, b)
            i += 1
        elseif b >= 0xC2 and b <= 0xDF and i < n then
            table.insert(out, (b - 0xC0) * 64 + (string.byte(s, i + 1) - 0x80))
            i += 2
        elseif b >= 0xE0 and b <= 0xEF and i + 1 < n then
            table.insert(out, (b - 0xE0) * 4096 + (string.byte(s, i + 1) - 0x80) * 64 + (string.byte(s, i + 2) - 0x80))
            i += 3
        else
            i += if b >= 0xF0 then 4 else 1
        end
    end
    return out
end

-- Chinese, Japanese and Korean characters (Noto Sans), only the ones the screen's words hold in that language: the
-- language's faces, nil for the languages Inter covers.
local cjk: any = nil
-- Cache at atlas size so different font sizes, screen scales and alignments share a run.
type Run = { codes: {number}, width: number, supported: boolean }
local runs: { [string]: { [string]: Run } } = {}
local runCount = 0
local function clearRuns()
    table.clear(runs)
    runCount = 0
end

function M.language(lang: string?)
    local before = cjk
    cjk = if lang ~= nil then (Cjk.languages :: any)[lang] else nil
    if cjk ~= nil and pics.rdyeme_cjk == nil then
        load("rydeme/media/rdyeme_cjk.png", "rdyeme_cjk", Cjk.width, Cjk.height)
        if pics.rdyeme_cjk == nil then
            cjk = nil
        end
    end
    if before ~= cjk then clearRuns() end
end

local HEAVY = { semibold = true, bold = true } :: { [string]: boolean }
local function cjk_glyph(face: string, code: number): { number }?
    if cjk == nil then
        return nil
    end
    return (if HEAVY[face] then cjk.bold else cjk.regular)[code]
end

local function layout(s: string, face: string): Run
    local cache = runs[face]
    if cache and cache[s] then return cache[s] end
    local f = FACES[face]
    local chars = codes(s)
    local supported = true
    local w, last = 0, 0
    for _, code in chars do
        local g = f.glyphs[code]
        if g ~= nil then
            w += g[7] + (f.kern[last * 65536 + code] or 0)
            last = code
        else
            local other = cjk_glyph(face, code)
            if other ~= nil then
                w += other[7] * f.px / Cjk.px
                last = 0
            else
                supported = false
            end
        end
    end
    local run = { codes = chars, width = w, supported = supported }
    if #s <= 256 then
        if runCount >= 128 then clearRuns() end
        if not runs[face] then runs[face] = {} end
        runs[face][s] = run
        runCount += 1
    end
    return run
end

function M.supports(s: string, face: string): boolean
    return layout(s, face).supported
end

function M.width(s: string, face: string, size: number): number
    return layout(s, face).width * size / FACES[face].px
end

-- Text with its top-left at x, y (`align` "right" or "center": x is that edge or the middle); its width.
function M.text(x: number, y: number, s: string, face: string, size: number, c: Colour, a: number?,
    align: string?): number
    local f = FACES[face]
    local p = pics.rdyeme_glyphs
    local scale = size / f.px
    local run = layout(s, face)
    local w = run.width * size / f.px
    local pen = if align == "right" then x - w elseif align == "center" then x - w / 2 else x
    local aw, ah = Glyphs.width, Glyphs.height
    local last = 0
    for _, code in run.codes do
        local g = f.glyphs[code]
        if g ~= nil then
            pen += (f.kern[last * 65536 + code] or 0) * scale
            last = code
            if g[3] > 0 then
                sprite(p, pen + g[5] * scale, y + g[6] * scale, g[3] * scale, g[4] * scale, c, a or 1, g[1] / aw,
                    g[2] / ah, (g[1] + g[3]) / aw, (g[2] + g[4]) / ah)
            end
            pen += g[7] * scale
        else
            local other = cjk_glyph(face, code)
            if other ~= nil then
                -- its offsets count from the base line
                local k = size / Cjk.px
                sprite(pics.rdyeme_cjk, pen + other[5] * k, y + f.ascent * scale + other[6] * k, other[3] * k, other[4] * k, c,
                    a or 1, other[1] / Cjk.width, other[2] / Cjk.height, (other[1] + other[3]) / Cjk.width,
                    (other[2] + other[4]) / Cjk.height)
                pen += other[7] * k
                last = 0
            end
        end
    end
    return w
end

local CAP = 0.727 -- the height of Inter's capitals, in parts of the size

-- Text whose capitals have their middle at `cy`.
function M.line(x: number, cy: number, s: string, face: string, size: number, c: Colour, a: number?,
    align: string?, group: string?): number
    -- Opt in at static call sites only. A different fit, face, alignment or translation
    -- takes the full glyph path. Keep the measured advance independent of the ink box.
    if group and pics.rdyeme_labels then
        local spec = LABELS[group]
        if spec and face == spec.face and size == spec.size and (align or "left") == spec.align then
            local b = spec.words[s]
            if b then
                local p, k = pics.rdyeme_labels, spec.scale
                sprite(p, x+b[5]/k, cy+b[6]/k, b[3]/k, b[4]/k, c, a or 1,
                    b[1]/p.w, b[2]/p.h, (b[1]+b[3])/p.w, (b[2]+b[4])/p.h)
                return M.width(s, face, size)
            end
        end
    end
    local f = FACES[face]
    return M.text(x, cy + size * CAP / 2 - f.ascent * size / f.px, s, face, size, c, a, align)
end

-- The size, `size` at most, at which a text is no wider than `room`.
function M.fit(s: string, face: string, size: number, room: number): number
    local w = M.width(s, face, size)
    return if w > room then size * room / w else size
end

return M
