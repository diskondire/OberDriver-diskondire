--!strict
local Profiles=require("rdyeme_profiles")
local Cabs = require("rdyeme_cabs")
local Config = require("rdyeme_config")
local DB = require("rdyeme_vehicle_db")
local U = require("rdyeme_util")
local Condition = require("rdyeme_condition")
local Stats = require("rdyeme_stats")
local Pref = require("rdyeme_preferences")
local Career=require("rdyeme_career")
local M = {}
local disabled: { [string]: boolean } = {}
local ok, saved = pcall(vise.storage.get, "pro_disabled")
if ok and type(saved) == "table" then
    for _, item in Config.services do
        if saved[item.name] == true then disabled[item.name] = true end
    end
end
-- An existing Premium-only driver must explicitly opt in to Saver.
if not (ok and type(saved)=="table" and saved.Saver==false) then disabled.Saver=true
else disabled.Saver=false end
local ordinary=disabled
local sandbox:{[string]:boolean}={}
local second:{[string]:boolean}={Saver=true}
local read,other=pcall(vise.storage.get,"rdyeme_second_services")
if read and type(other)=="table" then
    for _,item in Config.services do
        if type(other[item.name])=="boolean" then second[item.name]=other[item.name] end
    end
end
function M.switch(old:number,reset:boolean)
    if reset then
        if old==3 then sandbox={}
        elseif old==2 then
            second={Saver=true}
            pcall(vise.storage.set,"rdyeme_second_services",second)
        else
            ordinary={Saver=true}
            pcall(vise.storage.set,"pro_disabled",ordinary)
        end
    end
    disabled=if Profiles.dev() then sandbox elseif Profiles.id==2 then second else ordinary
end
local levels: { [string]: number } = { Economy = 1, Comfort = 2, Premium = 3, Executive = 4 }
-- Common road classes. A known passenger model may extend this list.
local road: { [number]: boolean } = {
    [0]=true, [1]=true, [2]=true, [3]=true, [4]=true, [5]=true, [6]=true,
    [7]=true, [9]=true, [12]=true, [17]=true, [29]=true,
}

function M.classify(v: any): any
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
        model = v.model, rank = "Unavailable", reason = reason, rows = {}, enabled = {} }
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
        local row = { name = name, rate = item.rate, why = why, on = not why and not disabled[name] }
        result.rows[i] = row
        if not why then result.rank = name end
        if row.on then table.insert(result.enabled, row) end
    end
    if #result.enabled == 0 and not reason then
        result.reason = if result.rank=="Saver" then "Enable Saver on Drive" else "Check Drive services"
    end
    return result
end

-- Keep initial seat geometry while a rider occupies a seat.
local snapshot: any = nil
local function band(percent: number): string
    snapshot.condition = percent
    local profile = M.classify(snapshot)
    if profile.rank == "Unavailable" then return "Repair required" end
    return "Up to " .. profile.rank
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

function M.check(cab: string): any
    local v: any = Cabs.inspect(cab)
    v.condition = Condition.percent(cab)
    local profile = M.classify(v)
    U.log(string.format("vehicle %s %s class=%s doors=%s usable=%s free=%s tier=%s enabled=%d %s",
        tostring(v.model), profile.name, tostring(v.class), tostring(v.doors), tostring(v.usable),
        tostring(v.free), profile.rank, #profile.enabled, profile.reason or ""))
    return profile
end

function M.toggle(row: any)
    if row == nil or row.why then return end
    disabled[row.name] = if row.on then true else nil
    if row.name=="Saver" then disabled.Saver=row.on end
    if Profiles.dev() then return end
    local stored, done = pcall(vise.storage.set, if Profiles.id==2 then "rdyeme_second_services" else "pro_disabled", disabled)
    U.log(string.format("service %s enabled=%s persisted=%s", row.name, tostring(not row.on), tostring(stored and done)))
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
    local kind=Profiles.value(3)
    if kind=="Group" or kind=="Shared" then
        local options={}
        for _,v in enabled do
            local w=Config.groups.weights[v.name]
            if w and w[if kind=="Group" then 2 else 3]>0 then table.insert(options,v) end
        end
        if #options==0 then return nil end
        enabled=options
    end
    local row = enabled[math.random(#enabled)]
    -- One extra draw from enabled services only. Never change a quoted fare.
    if #enabled>1 and Career.platinum(Stats.now) then
        local alternate=enabled[math.random(#enabled)]
        if alternate.rate>row.rate then row=alternate end
    end
    return table.freeze({ name = row.name, rate = row.rate, model = profile.model })
end

function M.valid(cab: string, quote: any, current: any?): boolean
    local profile = current or M.check(cab)
    if not quote or profile.model ~= quote.model then return false end
    for _, row in profile.enabled do
        if row.name == quote.name and row.rate == quote.rate then return true end
    end
    return false
end
return M
