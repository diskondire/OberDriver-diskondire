--!strict
local Config = require("pro_ober_config")
local M = {}
function M.write(text: string, important: boolean?)
    if Config.diagnostics or important then
        vise.log("[Ober Pro] " .. text)
    end
end
return M
