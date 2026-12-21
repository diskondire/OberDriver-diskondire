--!strict
local Profiles=require("rdyeme_profiles")
local Config = require("rdyeme_config")
local M = {}
function M.write(text: string, important: boolean?)
    if not important and Profiles.value(7)=="Off" and
        (text:find(" ms",1,true) or text:find("ticks:",1,true)) then return end
    if Config.diagnostics or important then
        vise.log("[RdyeMe] " .. text)
    end
end
return M
