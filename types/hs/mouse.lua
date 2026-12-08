---@meta "hs.mouse"

---@class hs.mouse
local module = {}

---@param point {x: number, y: number}? When given, moves the cursor there.
---@return {x: number, y: number}
function module.absolutePosition(point) end

---@return Screen
function module.getCurrentScreen() end

return module
