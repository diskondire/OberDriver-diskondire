--!strict
local Profiles=require("rydeme/career/profiles")
local Cabs = require("rydeme/vehicles/cabs")
local Config = require("rydeme/core/config")
local DB = require("rydeme/vehicles/vehicle_db")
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
    local result: any = { name = if record then record.name elseif v.class == 29 then "Pickup truck" elseif v.model then "Class " .. tostring(v.class) else "No vehicle",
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
                elseif level < need then why = "Higher tier" end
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

function M.valid(cab: string, quote: any, current: any?): boolean
    local profile = current or M.check(cab,true)
    if not quote or profile.model ~= quote.model then return false end
    for _, row in profile.enabled do
        if row.name == quote.name and row.rate == quote.rate then return true end
    end
    return false
end
return M
