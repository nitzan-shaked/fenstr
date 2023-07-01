local Container = require("tiling.container")

local class = require("utils.class")

--[[ LOGIC ]]

---@class Layout: Container
local Layout = class("Layout", {base_cls=Container})

---@param w Window
---@return boolean
function Layout:add_window(w) return false end

---@param win_id integer
function Layout:remove_window(win_id)
    local c = self:find_window(win_id)
    assert(c)
    c:delete()
end

--[[ MODULE ]]

return Layout
