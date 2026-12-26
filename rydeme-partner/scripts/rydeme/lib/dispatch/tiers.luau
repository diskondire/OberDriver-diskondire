--!strict
local Profiles=require("rydeme/career/profiles")
local Cabs = require("rydeme/vehicles/cabs")
local Config = require("rydeme/core/config")
local Catalogue = require("rydeme/vehicles/vehicle_db")
local DB = Catalogue.eligibility
local Text = require("rydeme/ui/text")
local U = require("rydeme/core/util")
local Condition = require("rydeme/driving/condition")
local Stats = require("rydeme/storage/stats")
local Pref = require("rydeme/storage/preferences")
local Career=require("rydeme/career/career")
local M = {}
type Flags = { [string]: boolean }
local keys={"pro_disabled","rdyeme_second_services"}
local slots: {Flags} = {{},{},{}}
local unreadable: {[number]:boolean}={}
for id,key in keys do
    local ok, saved = pcall(vise.storage.get,key)
    if not ok or (saved~=nil and type(saved)~="table") then
        unreadable[id]=true
    elseif type(saved)=="table" then
        for name,value in saved do
            if type(name)=="string" and type(value)=="boolean" then slots[id][name]=value end
        end
    end
end
local function save(id:number, flags:Flags):boolean
    if id~=3 then
        if unreadable[id] then return false end
        local ok,done=pcall(vise.storage.set,keys[id],flags)
        if not ok or done~=true then return false end
    end
    slots[id]=flags
    return true
end
function M.switch(old:number,reset:boolean)
    if reset and not save(old,{}) then U.log("Ride type reset unavailable") end
end
local levels: { [string]: number } = { Economy = 1, Comfort = 2, Premium = 3, Executive = 4 }
-- Common road classes. A known passenger model may extend this list.
local road: { [number]: boolean } = {
    [0]=true, [1]=true, [2]=true, [3]=true, [4]=true, [5]=true, [6]=true,
    [7]=true, [9]=true, [12]=true, [17]=true, [29]=true,
}

local categories: {[number]:string} = {
    [0]="Compact car", [1]="Sedan", [2]="SUV", [3]="Coupe", [4]="Muscle car",
    [5]="Sports classic", [6]="Sports car", [7]="Supercar", [8]="Motorcycle",
    [9]="Off-road vehicle", [10]="Industrial vehicle", [11]="Utility vehicle",
    [12]="Van", [13]="Bicycle", [14]="Boat", [15]="Helicopter", [16]="Plane",
    [17]="Service vehicle", [18]="Emergency vehicle", [19]="Military vehicle",
    [20]="Commercial vehicle", [21]="Train", [29]="Pickup truck",
}
local cache: {[string]:string} = {}
local cached=0
-- The phone renders one to three byte UTF-8. Reject malformed or truncated labels.
local function readable(text:string):boolean
    local i=1
    while i<=#text do
        local b=string.byte(text,i)
        if b<0x80 then i+=1 continue end
        if b<0xC2 or b>0xEF then return false end
        local c=string.byte(text,i+1)
        if not c or c<0x80 or c>0xBF or (b==0xE0 and c<0xA0) or (b==0xED and c>=0xA0) then return false end
        if b>=0xE0 then
            local d=string.byte(text,i+2)
            if not d or d<0x80 or d>0xBF then return false end
            i+=1
        end
        i+=2
    end
    return true
end
local function nativeName(key:string):string?
    local ok,id=U.call("VEHICLE::GET_DISPLAY_NAME_FROM_VEHICLE_MODEL","u64->u32",key)
    if not ok or type(id)~="number" or id%1~=0 or id<=0 or id>=0xFFFFFFFF then return nil end
    local read,label=pcall(Text.words_of,id)
    if not read or type(label)~="string" or #label>96 or label:find("%c") or label:find("~")
        or label:find("�") or not readable(label) then return nil end
    local value=label:match("^%s*(.-)%s*$") or ""
    local upper=value:upper()
    if value=="" or upper=="NULL" or upper=="UNKNOWN" or upper=="NOT FOUND"
        or upper:find("^PROG_VEHICLES_") or upper:find("^0X%x+$") or upper:find("^CLASS %d+$")
        or tonumber(value) then return nil end
    return value
end

local function displayName(v:any,key:string):string
    if not v.model and not v.class then return if v.reason=="Vehicle data unavailable" then "Unknown vehicle" else "No vehicle" end
    if #key==18 and key:match("^0x%x+$") and key~="0x0000000000000000" and key~="0xFFFFFFFFFFFFFFFF" then -- vise-validate: ignore
        if not cache[key] then
            if cached>=512 then table.clear(cache) cached=0 end
            local record=DB[key]
            cache[key]=nativeName(key) or (record and record.name) or Catalogue.names[key] or ""
            cached+=1
        end
        if cache[key]~="" then return cache[key] end
    end
    return if v.bike then "Motorcycle" else categories[v.class] or "Unknown vehicle"
end

function M.classify(v: any): any
    local disabled=slots[Profiles.id]
    local key = "0x" .. string.upper(string.gsub(tostring(v.model), "^0[xX]", ""))
    local record = DB[key]
    local rank = if record then record.rank elseif v.bike then "Moto" else "Economy"
    local level = levels[rank] or 0
    local reason = v.reason or Condition.restrict(v.condition,if v.bike then "Moto" else "Economy")
    if not reason then
        if v.class == 13 or rank == "Blocked" or (not record and not v.bike and not road[v.class]) then
            reason = "Unsupported vehicle"
        elseif v.bike ~= (rank == "Moto") or (not v.bike and level == 0) then
            reason = "Model type mismatch"
        elseif not v.bike and v.doors < 2 then reason = "No passenger door"
        elseif v.free < 1 then reason = "No accessible free seat" end
    end
    local result: any = { name = displayName(v,key),
        model = v.model, usable = v.usable, rank = "Unavailable", reason = reason, rows = {}, enabled = {} }
    for i, item in Config.services do
        local name = item.name
        local why = reason
        if not why then
            local xl = name == "Economy XL" or name == "Premium XL"
            if (name == "Moto") ~= v.bike then
                why = if v.bike then "Car only" else "Bike only"
            elseif not v.bike and name ~= "Economy" and name ~= "Saver" then
                local need = if xl then (if name == "Economy XL" then 1 else 3) else levels[name] or 99
                if v.doors <= 4 then why = "Rear doors"
                elseif v.usable < (if xl then Config.xlSeats else 3) then
                    why = if xl then "Needs " .. Config.xlSeats .. " seats" else "Needs 3 seats"
                elseif xl and not (record and record.xl==true) then why = "Model not XL"
                elseif level < need then why = "Requires a higher vehicle class" end
            end
        end
        why = why or Condition.restrict(v.condition,name) or Pref.lock(name,Stats.now)
        if not why and (not (item.rate > 0) or item.rate > 100) then why = "Invalid rate" end
        -- Economy already admits every Comfort model. Keep one draw and one
        -- preference, enabled if either of the two R3 choices was enabled.
        local off = disabled[name] and (name~="Economy" or disabled.Comfort)
        local row = { name = name, rate = item.rate, why = why, on = not why and not off }
        result.rows[i] = row
        if not why then result.rank = name end
        if row.on then table.insert(result.enabled, row) end
    end
    if #result.enabled == 0 and not reason then
        result.reason = if result.rank=="Saver" then "Enable RydeLite in Ride Types" else "Check Ride Types"
    end
    return result
end

-- Keep initial seat geometry while a rider occupies a seat.
local snapshot: any = nil
local function band(percent: number): string
    snapshot.condition = percent
    local profile = M.classify(snapshot)
    if profile.rank == "Unavailable" then return "Repair required" end
    return "Up to " .. Config.rideName(profile.rank)
end

function M.monitor(cab: string?)
    if not cab then
        snapshot=nil
        Condition.watch(nil,band)
        return
    end
    if not snapshot or snapshot.cab~=cab then
        snapshot=Cabs.inspect(cab)
        snapshot.cab=cab
    end
    Condition.watch(cab,band)
end

-- Avoid writing the identical unavailable vehicle every dispatch tick.
local lastVehicle,lastLogged="",-60
function M.check(cab: string, quiet: boolean?): any
    local v: any = Cabs.inspect(cab)
    v.condition = Condition.percent(cab)
    local profile = M.classify(v)
    if quiet then return profile end
    local detail=string.format("vehicle %s %s class=%s doors=%s usable=%s free=%s tier=%s enabled=%d %s",
        tostring(v.model), profile.name, tostring(v.class), tostring(v.doors), tostring(v.usable),
        tostring(v.free), profile.rank, #profile.enabled, profile.reason or "")
    if detail~=lastVehicle or U.clock<lastLogged or U.clock-lastLogged>=60 then
        U.log(detail)
        lastVehicle,lastLogged=detail,U.clock
    end
    return profile
end

function M.toggle(row: any):boolean
    if row == nil or row.why then return false end
    local flags=table.clone(slots[Profiles.id])
    flags[row.name]=row.on
    if row.name=="Economy" then flags.Comfort=row.on end
    return save(Profiles.id,flags)
end

local weights: {[string]:number} = {Moto=100,Saver=30,Economy=35,["Economy XL"]=15,
    Premium=12,["Premium XL"]=5,Executive=3}
local function weighted(enabled:any):any
    local total=0
    for _,v in enabled do total+=weights[v.name] or 1 end
    local roll=math.random()*total
    for _,v in enabled do
        roll-=weights[v.name] or 1
        if roll<0 then return v end
    end
    return enabled[#enabled]
end

function M.premiumOnly(profile:any):boolean
    for _,v in profile.enabled do
        if v.name~="Premium" and v.name~="Premium XL" and v.name~="Executive" then return false end
    end
    return #profile.enabled>0
end

function M.choose(profile: any): any
    if #profile.enabled == 0 then return nil end
    local forced=Profiles.value(4)
    if forced and forced~="Any" then
        for _,v in profile.enabled do
            if v.name==forced then return table.freeze({name=v.name,rate=v.rate,model=profile.model}) end
        end
        U.log("Test service unavailable")
        return nil
    end
    local enabled=profile.enabled
    local kind=Profiles.booking()
    if kind=="Group" or kind=="Shared" then
        local options={}
        for _,v in enabled do
            local w=Config.groups.weights[v.name]
            if w and w[if kind=="Group" then 2 else 3]>0 then table.insert(options,v) end
        end
        if #options==0 then return nil end
        enabled=options
    end
    local row = weighted(enabled)
    -- One extra draw from enabled services only. Never change a quoted fare.
    if #enabled>1 and Career.platinum(Stats.now) then
        local alternate=weighted(enabled)
        if alternate.rate>row.rate then row=alternate end
    end
    return table.freeze({ name = row.name, rate = row.rate, model = profile.model })
end

function M.valid(cab: string, quote: any, current: any?, displayed:boolean?): boolean
    local profile = current or M.check(cab,true)
    if not quote or profile.model ~= quote.model then return false end
    -- A request already on screen keeps its service even after a preference
    -- toggle. A lock, physical restriction or changed rate still invalidates it.
    local rows=if displayed then profile.rows else profile.enabled
    for _, row in rows do
        if not row.why and row.name == quote.name and row.rate == quote.rate then return true end
    end
    return false
end
return M
