local SizeHint = require("tiling.size_hint")
local Container = require("tiling.container")
local Layout = require("tiling.layout")

local class = require("utils.class")

--[[ LOGIC ]]

---@class LayoutN: Layout
---@operator call: LayoutN
local LayoutN = class("LayoutN", {base_cls=Layout})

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
		self:set_window(w)
		return true
	end

	self:wrap_window()
	n_children = #self._children

	local new_size_hint = SizeHint(1 / (n_children + 1))
	for i = 1, #self._children do
		self._children_size_hints[i] = new_size_hint
	end

	local new_container = Container()
	self:add_child(new_container, new_size_hint)
	new_container:set_window(w)

	return true
end

--[[ MODULE ]]

return LayoutN
