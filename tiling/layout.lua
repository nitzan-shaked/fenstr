local Container = require("tiling.container")

local class = require("utils.class")

--[[ LOGIC ]]

---@class Layout: Container
local Layout = class("Layout", {base_cls=Container})

---@param w Window
---@return boolean
function Layout:add_window(w) return false end

---@param w Window
function Layout:remove_window(w)
    local c = self:find_window(w)
    if c then
        c:delete()
    end
end

--[[ MODULE ]]

return Layout
