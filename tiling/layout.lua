local Container = require("tiling.container")

local class = require("utils.class")

--[[ LOGIC ]]

---@class Layout: Container
local Layout = class("Layout", {base_cls=Container})

---@param w Window
---@return boolean
function Layout:add_window(w) return false end

--[[ MODULE ]]

return Layout
