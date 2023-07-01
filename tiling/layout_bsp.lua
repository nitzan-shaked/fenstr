local SizeHint = require("tiling.size_hint")
local SplitMode = require("tiling.split_mode")
local Container = require("tiling.container")
local Layout = require("tiling.layout")

local class = require("utils.class")

--[[ LOGIC ]]

---@class LayoutBsp: Layout
---@operator call: LayoutBsp
local LayoutBsp = class("LayoutBsp", {base_cls=Layout})

function LayoutBsp:__init()
	Layout.__init(self)
	self._curr_container = self
end

---@param w Window
---@return boolean
function LayoutBsp:add_window(w)
	local curr_win = self._curr_container.window
	if not curr_win then
		self._curr_container.window = w
		return true
	end

	local new_size_hint = SizeHint(0.5)

	self._curr_container.split_mode = SplitMode.LONG_SIDE
	self._curr_container:wrap_window(new_size_hint)

	local new_container = Container()
	self._curr_container:add_child(new_container, new_size_hint)
	new_container.window = w

	self._curr_container = new_container
	return true
end

--[[ MODULE ]]

return LayoutBsp
