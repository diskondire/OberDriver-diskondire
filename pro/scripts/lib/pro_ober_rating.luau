--!strict
-- Satisfaction is inferred from pickup wait and a confirmed need to reboard.
local M = {}
function M.score(completed: boolean, damage: number, seconds: number, target: number,
    waitTime: number, reboarded: boolean, risky: number): number
    if not completed then return 1 end
    local satisfaction = if reboarded or waitTime > 180 then 0 else 1
    local loss = math.clamp(damage / 0.30, 0, 1) * 2
    if seconds > target * 1.5 then loss += 1 end
    if risky >= 4 then loss += 1 end
    return math.clamp(math.floor(4 + satisfaction - loss + 0.5), 1, 5)
end
function M.display(sum: number, count: number): string
    if count == 0 then return "New driver" end
    return string.format("%.2f / 5", sum / count)
end
return M
