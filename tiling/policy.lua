local Container = require("tiling.container")
local class = require("utils.class")

--[[ LOGIC ]]

---@class Policy: Class
---@field screen Screen
---@field space_id integer
---@field top_container Container
local Policy = class("Policy")

---@param screen Screen
---@param space_id integer
function Policy:__init(screen, space_id)
	self.screen = screen
	self.space_id = space_id
	self.top_container = Container:for_screen(screen)
end

---@param w Window
---@return boolean
function Policy:add_window(w)
	error("must implement in subclass")
end

---@param w Window
function Policy:remove_window(w)
	error("must implement in subclass")
end

--[[ MODULE ]]

return Policy
