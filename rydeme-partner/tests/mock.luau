-- Deterministic, in-memory host. No connection to the game or real filesystem.
local function noop() end
local function yes() return true end
local function stub(fields) return setmetatable(fields or {},{__index=function() return noop end}) end
local checks = 0
local function check(v,what)
    assert(v,what)
    checks += 1
end
local kv, blobs, logs, keys, buttons, ids = {}, {}, {}, {}, {}, {}
if not firstUse then kv.rdyeme_guide_v1={seen=true} end
-- Use the R3 Economy-only test driver's explicit preferences in fare fixtures.
-- The 0.4 migration suite also starts with empty storage for default checks.
if not freshProfile then
    kv.pro_disabled={Saver=true}
    kv.rdyeme_second_services={Saver=true}
end
local gen, writes, credits, money, health, mode, status = 1, 0, 0, 0, 1, "bank", nil
local low, high, xl = "0xE72C86983FEF4C16", "0x503D4B6178ED53FF", "0x96CED66C211414ED"
local model, class, doors, seats, bike, blocked, dead, full = low, 1, 6, 3, false, false, false, false
local passengerSeat=false
local cab, x, seated, spawned, phone, paused, warp = "cab", 0, false, false, false, false, false
local action, opened, pending, outcome, tick, unload, reenter, failedWrites
local hour,minute,rain=11,30,0
local natives = {}
local words, promptLabels = {}, {}
local function native(name,sig,a,b,c,d)
    natives[name] = (natives[name] or 0)+1
    if name=="ENTITY::DOES_ENTITY_EXIST" and (a=="cab" or a=="rider" or a=="A" or a=="B" or a=="C") then return true end
    if name=="ENTITY::IS_ENTITY_A_MISSION_ENTITY" and (a=="rider" or a=="A" or a=="B" or a=="C") then return true end
    if name=="ENTITY::GET_ENTITY_MODEL" then return if a=="cab" then model else "human"
    elseif name=="VEHICLE::_GET_NUM_AVAILABLE_VEHICLE_SEATS" then error("legacy vehicle fixture")
    elseif name=="VEHICLE::GET_VEHICLE_CLASS" then return class
    elseif name=="VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS" then return doors
    elseif name=="VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS" then return seats
    elseif name=="VEHICLE::IS_THIS_MODEL_A_BIKE" then return bike
    elseif name=="VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE" then return blocked
    elseif name=="VEHICLE::IS_SEAT_WARP_ONLY" then return warp
    elseif name=="VEHICLE::IS_VEHICLE_SEAT_FREE" then return not full
    elseif name=="ENTITY::IS_ENTITY_DEAD" then return dead
    elseif name=="VEHICLE::GET_PED_IN_VEHICLE_SEAT" then return if b==-1 and not passengerSeat then "player" else "rider"
    elseif name=="PED::IS_PED_SITTING_IN_VEHICLE" or name=="PED::IS_PED_IN_VEHICLE" then return a=="player" or seated
    elseif name=="TASK::TASK_ENTER_VEHICLE" then seated=true
    elseif name=="MISC::_GET_PAUSE_STATE_FLAGS" then return if paused then 1 else 0
    elseif name=="HUD::_UI_PROMPT_REGISTER_BEGIN" then return natives[name]
    elseif name=="HUD::_UI_PROMPT_SET_CONTROL_ACTION" then ids[a]=b
    elseif name=="HUD::_UI_PROMPT_IS_PRESSED" then return buttons[ids[a]]==true
    elseif name=="HUD::_UI_PROMPT_DELETE" then ids[a]=nil
    elseif name=="HUD::_UI_PROMPT_IS_VALID" then return ids[a]~=nil
    elseif name=="VISE::_SET_TEXT_LABEL" then words[a]=b return true
    elseif name=="VISE::_CLEAR_TEXT_LABEL" then words[a]=nil return true
    elseif name=="HUD::UI_PROMPT_SET_TEXT" then promptLabels[a]=b%0x100000000
    elseif name=="VISE::_BANK_ROOM" then
        assert(sig=="->i64")
        return if mode=="wallet" then -1 else 999999999-money
    elseif name=="VISE::_ADD_CASH" then
        if mode=="error" then error("unavailable") end
        if mode=="ambiguous" then return nil end
        if mode=="none" or (mode=="wallet" and a==0x545AA73A) then return -1 end
        if b==0 then return money end
        credits+=1
        money+=b
        if reenter then reenter() end
        return money
    elseif name=="VISE::_CREATE_PED" then spawned=true return 1
    elseif name=="MISC::_REQUEST_OUTFIT_COLLECTION" or name=="PED::GET_PED_RELATIONSHIP_GROUP_HASH" then return 1
    elseif string.find(name,"OUTFIT") then return true
    elseif string.find(name,"_HEALTH") then return health
    elseif name=="CLOCK::GET_CLOCK_HOURS" then return hour
    elseif name=="CLOCK::GET_CLOCK_MINUTES" then return minute
    elseif name=="MISC::GET_RAIN_LEVEL" then return rain
    elseif string.find(name,"CLOCK::") then return 1
    elseif name=="UIEVENTS::EVENTS_UI_IS_PENDING" then return pending
    elseif name=="UIEVENTS::EVENTS_UI_PEEK_MESSAGE" then
        buffer.writeu32(b,0,0xB841988C)
        buffer.writeu32(b,8,action)
        pending=false
        opened=action==0xE15DE0A1
        return true
    elseif name=="VISE::_SHOW_OBJECTIVE" then outcome=a return 5 end
    if string.find(sig,"%->b$") then return false end
    return 0
end
vise.native={call=native,available=yes}
vise.on_tick=function(f) tick=f end
vise.on_unload=function(f) unload=f end
vise.joaat=function(n)
    if n=="INPUT_GAME_MENU_TAB_LEFT" then return 3 end
    if n=="INPUT_GAME_MENU_TAB_RIGHT" then return 4 end
    return if n=="INPUT_CONTEXT_A" then 1 else 2
end
vise.time={clock=function() return 1 end}
vise.input={just_pressed=function(k) return keys[k]==true end,pad_just_pressed=function(k) return keys[k]==true end}
vise.log=function(s) table.insert(logs,s) end
vise.storage={get=function(k) return kv[k] end,set=function(k,v) kv[k]=v return true end,remove=function(k) kv[k]=nil end}
vise.gameui={save_get=function(k) return gen,blobs[k],status end,
    save_set=function(k,g,s)
        assert((k=="Ober Pro Stats" or k=="RydeME Benefits 1") and #s<=4096 and gen==g)
        if failedWrites then return false,"not_found" end
        writes+=1 blobs[k]=s return true
    end,
    phone={is_open=function() return phone end,app_add=function() return 7 end,
        app_poll=function() if opened then opened=false return 7 end return 0 end,
        label_show=yes,app_lock=yes, label_watch=yes,label_rows=yes}}
loaded.vise_helpers={get_wanted_level=function() return true,0 end,player_ped=function() return "player" end,current_vehicle=function() return cab end,
    entity_exists=yes,entity_coords=function(p) return true,if p=="cab" or p=="player" then x else 100,0,0 end}
loaded["rydeme/economy/pump"]={at=function() return false end}
loaded["rydeme/locations/marks"]=stub()
local U, Stats, Tiers, Pay, Offer, Line = require("rydeme/core/util"), require("rydeme/storage/stats"),require("rydeme/dispatch/tiers"),
    require("rydeme/economy/pay"),require("rydeme/dispatch/offer"),require("rydeme/ui/line")
local function draw()
    Offer.start("test",{}, {},{title="Offer",pickup="P",destination="D",near="1",far="2"})
    Offer.tick(0,true,cab)
    Line.tick(0)
    Offer.tick(0,true,cab)
end
