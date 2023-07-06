local Container = require("tiling.container")

local class = require("utils.class")

--[[ LOGIC ]]

---@class Layout: Container
local Layout = class("Layout", {base_cls=Container})

---@param w Window
---@return boolean
function Layout:add_window(w)
	error("must implement in subclass")
end

---@param w Window
function Layout:remove_window(w)
	error("must implement in subclass")
end

--[[ MODULE ]]

return Layout
