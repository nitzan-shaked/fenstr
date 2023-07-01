local SizeHint = require("tiling.size_hint")
local SplitMode = require("tiling.split_mode")
local Container = require("tiling.container")
local Layout = require("tiling.layout")

local class = require("utils.class")

--[[ LOGIC ]]

---@class LayoutN: Layout
---@operator call: LayoutN
local LayoutN = class("LayoutN", {base_cls=Layout})

function LayoutN:__init()
	Layout.__init(self)
	self.split_mode = SplitMode.LONG_SIDE
end

---@param max_children integer
function LayoutN:set_max_children(max_children)
	assert(self._max_children == nil)
	assert(max_children >= 1)
	self._max_children = max_children
end

---@param w Window
---@return boolean
function LayoutN:add_window(w)
	local n_children = #self._children

	if n_children == self._max_children then
		return false
	end

	if n_children == 0 and not self._window then
		self.window = w
		return true
	end

	local new_n_children = self._window and 2 or n_children + 1
	local new_size_hint = SizeHint(1 / new_n_children)

	if self._window then
		self:wrap_window(new_size_hint)
	end

	for i = 1, #self._children do
		self._children_size_hints[i] = new_size_hint
	end

	local new_container = Container()
	self:add_child(new_container, new_size_hint)
	new_container.window = w

	return true
end

--[[ MODULE ]]

return LayoutN
