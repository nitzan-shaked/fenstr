local SplitMode = require("tiling.split_mode")
local SizeHint = require("tiling.size_hint")

local Point = require("geom.point")
local Rect = require("geom.rect")
local Size = require("geom.size")

local class = require("utils.class")

local GAP = 4

--[[ LOGIC ]]

---@class Container: Class
---@operator call: Container
---@field parent Container?
---@field rect Rect
---@field window Window?
---@field split_mode SplitMode
---@field children Container[]
local Container = class("Container", {
	props={"rect", "window", "split_mode", "children"},
})
---@type table<integer, Container>
Container._win_id_to_container = {}

function Container:__init()
	self.parent = nil
	self._rect = nil
	self._window = nil
	self._split_mode = nil
	self._children_size_hints = {}
	self._children = {}
end

function Container:delete()
	assert(#self._children == 0)
	for _, child in ipairs(self._children) do
		child:delete()
	end
	self.window = nil
	self._children_size_hints = {}
	self._children = {}
	if self.parent then
		self.parent:remove_child(self)
		self.parent = nil
	end
end

---@return Rect
function Container:get_rect() return assert(self._rect) end

---@return Window
function Container:get_window() return self._window end

---@return SplitMode
function Container:get_split_mode() return assert(self._split_mode) end

---@return Container[]
function Container:get_children() return self._children end

---@param rect Rect
function Container:set_rect(rect)
	self._rect = rect
	self:recalc()
end

---@param w Window?
function Container:set_window(w)
	assert(#self._children == 0)
	local curr_w = self._window
	if curr_w then
		Container._win_id_to_container[curr_w:id()] = nil
		self._window = nil
	end
	if w then
		Container._win_id_to_container[w:id()] = self
		self._window = w
		self:refresh()
	end
end

---@param split_mode SplitMode
function Container:set_split_mode(split_mode)
	self._split_mode = split_mode
	self:recalc()
end

---@param win_id Window | integer
---@return Container?
function Container.of(win_id)
	if type(win_id) == "table" then
		if not win_id.id then
			return nil
		end
		win_id = win_id:id()
	end
	return Container._win_id_to_container[win_id]
end

---@param win_id Window | integer
---@return Container?
function Container:find_window(win_id)
	if type(win_id) == "table" then
		if not win_id.id then
			return nil
		end
		win_id = win_id:id()
	end
	if self.window and self.window:id() == win_id then
		return self
	end
	for _, child in ipairs(self._children) do
		local c = child:find_window(win_id)
		if c then
			return c
		end
	end
	return nil
end

---@param size_hint SizeHint?
function Container:wrap_window(size_hint)
	local w = assert(self.window)
	local c = Container()
	self.window = nil
	self:add_child(c, size_hint or SizeHint(1))
	c.window = w
end

---@param child Container
---@param size_hint SizeHint
function Container:add_child(child, size_hint)
	assert(child.parent == nil)
	assert(not self.window)
	assert(self._split_mode)
	table.insert(self._children_size_hints, size_hint)
	table.insert(self._children, child)
	child.parent = self
	self:recalc()
end

---@param child Container
function Container:remove_child(child)
	for i, c in ipairs(self._children) do
		if c == child then
			table.remove(self._children_size_hints, i)
			table.remove(self._children, i)
			c.parent = nil
			if #self._children == 0 then
				self:delete()
			else
				self:recalc()
			end
			return
		end
	end
	error("child not found")
end

function Container:refresh()
	if self.window then
		self.window:setFrame(self.rect)
	else
		for _, child in ipairs(self._children) do
			child:refresh()
		end
	end
end

---@return string, string
function Container:resolve_split_mode()
	local split_mode = self.split_mode
	local rect = self.rect
	if split_mode == SplitMode.LONG_SIDE then
		split_mode = rect.w >= rect.h and SplitMode.HORIZ or SplitMode.VERT
	end
	local split_dim = split_mode == SplitMode.HORIZ and "x" or "y"
	local len_dim   = split_mode == SplitMode.HORIZ and "w" or "h"
	return split_dim, len_dim
end

function Container:recalc()
	if self.window then
		self.window:setFrame(self.rect)
		return
	end

	if #self._children == 0 then
		return
	end

	local rect = self.rect
	local split_dim, len_dim = self:resolve_split_mode()

	local lengths = self:recalc_lengths()
	local total_len_so_far = 0
	for i, child in ipairs(self._children) do
		local curr_len = math.floor(lengths[i])

		local cell_pos = Point(rect.top_left)
		cell_pos[split_dim] = cell_pos[split_dim] + total_len_so_far
		local cell_size = Size(rect.size)
		cell_size[len_dim] = curr_len
		child:set_rect(Rect(cell_pos, cell_size))

		total_len_so_far = total_len_so_far + curr_len + GAP
	end
end

---@return number[]
function Container:recalc_lengths()
	local n_children = #self._children
	if n_children == 0 then
		return {}
	end

	local _, len_dim = self:resolve_split_mode()
	local total_supply = self.rect[len_dim] - GAP * (n_children - 1)

	---@type number[]
	local min_lengths = {}
	---@type number[]
	local req_lengths = {}

	local total_min_demand = 0
	local total_demand = 0

	for i, size_hint in ipairs(self._children_size_hints) do
		local min_len = size_hint.min_len
		local req_len = math.max(size_hint.fraction * total_supply, min_len)

		min_lengths[i] = min_len
		req_lengths[i] = req_len

		total_min_demand = total_min_demand + min_len
		total_demand = total_demand + req_len
	end

	local not_enough_for_min = total_min_demand > total_supply
	local arr = not_enough_for_min and min_lengths or req_lengths
	local k = total_supply / (not_enough_for_min and total_min_demand or total_demand)

	---@type number[]
	local actual_lengths = {}
	for i = 1, n_children do
		actual_lengths[i] = arr[i] * k
	end
	return actual_lengths
end

---@param screen Screen
---@return Container
function Container:for_screen(screen)
	local f = Rect(screen:frame())
	local margin = Size(GAP, GAP)
	local c = self()
	c.rect = f:with_margins(margin)
	return c
end

Container.SplitMode = SplitMode

--[[ MODULE ]]

return Container
