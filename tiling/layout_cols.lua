local SizeHint = require("tiling.size_hint")
local SplitMode = require("tiling.split_mode")
local Container = require("tiling.container")
local Layout = require("tiling.layout")
local LayoutN = require("tiling.layout_n")

local class = require("utils.class")

--[[ LOGIC ]]

---@class LayoutCols: Layout
---@operator call: LayoutCols
local LayoutCols = class("LayoutCols", {base_cls=Layout})

function LayoutCols:__init()
	Layout.__init(self)
	self.split_mode = SplitMode.LONG_SIDE
end

---@param max_cols integer
function LayoutCols:set_max_cols(max_cols)
	assert(self._max_cols == nil)
	assert(max_cols >= 1)
	self._max_cols = max_cols
end

---@param w Window
---@return boolean
function LayoutCols:add_window(w)
	assert(self._max_cols)

	if self._last_col then
		return self._last_col:add_window(w)
	end

	local n_cols = #self._children
	local new_size_hint = SizeHint(1 / (n_cols + 1))

	for i = 1, #self._children do
		self._children_size_hints[i] = new_size_hint
	end

	if n_cols == self._max_cols - 1 then
		self._last_col = LayoutN()
		self:add_child(self._last_col, new_size_hint)
		return self._last_col:add_window(w)
	else
		local new_col = Container()
		self:add_child(new_col, new_size_hint)
		new_col.window = w
		return true
	end
end

--[[ MODULE ]]

return LayoutCols
