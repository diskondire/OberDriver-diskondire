--!strict
local Config = require("rdyeme_config")
local M = {}
function M.write(text: string, important: boolean?)
    if Config.diagnostics or important then
        vise.log("[RdyeMe] " .. text)
    end
end
return M
