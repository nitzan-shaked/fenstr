local Point = require("geom.point")
local Rect = require("geom.rect")
local Size = require("geom.size")
local class = require("utils.class")

local tiling_constraint = require("tiling.tiling_constraint")

--[[ LOGIC ]]

---@enum SplitMode
local SplitMode = {
	HORIZ="HORIZ",
	VERT="VERT",
	LONG_SIDE="LONG_SIDE",
}

---@class ChildContainer
---@operator call: ChildContainer
---@field constraint Constraint?
---@field container Container
local ChildContainer = class("ChildContainer")

---@param constraint Constraint?
---@param container Container
function ChildContainer:__init(constraint, container)
	self.constraint = constraint
	self.container = container
end

---@class Container: Class
---@operator call: Container
---@field parent Container?
---@field rect Rect
---@field split_mode SplitMode
---@field children ChildContainer[]
local Container = class("Container")

---@param parent Container?
---@param split_mode SplitMode
function Container:__init(parent, split_mode)
	self.parent = parent
	self.split_mode = split_mode
	self.children = {}
	self.rect = nil
end

function Container:delete()
	assert(#self.children == 0)
	for _, child in pairs(self.children) do
		child.container:delete()
		child.container = nil
	end
	if self.parent then
		self.parent:remove_child(self)
		self.parent = nil
	end
end

---@return SplitMode
function Container:resolve_split_mode()
	local split_mode = self.split_mode
	if split_mode == SplitMode.LONG_SIDE then
		split_mode = self.rect.w >= self.rect.h and SplitMode.HORIZ or SplitMode.VERT
	end
	return split_mode
end

---@param rect Rect
function Container:set_rect(rect)
	self.rect = rect
	self:recalc()
end

---@param constraint Constraint?
---@return Container
function Container:add_child(constraint)
	local new_split_mode = (
		self.split_mode == SplitMode.HORIZ and SplitMode.VERT
		or self.split_mode == SplitMode.VERT  and SplitMode.HORIZ
		or SplitMode.LONG_SIDE
	)
	local new_container = Container(self, new_split_mode)
	local child = ChildContainer(constraint, new_container)
	table.insert(self.children, child)
	self:recalc()
	return new_container
end

---@param container Container
function Container:remove_child(container)
	for i, child in ipairs(self.children) do
		if child.container == container then
			table.remove(self.children, i)
			if #self.children == 0 then
				self:delete()
			else
				self:recalc()
			end
			return
		end
	end
end

function Container:recalc()
	local split_mode = self:resolve_split_mode()
	local split_dim = split_mode == SplitMode.HORIZ and "x" or "y"
	local len_dim   = split_mode == SplitMode.HORIZ and "w" or "h"

	local total_len = self.rect[len_dim]
	local n_children = #self.children
	local cell_len = total_len / n_children

	for i=1,n_children do
		local t1 = math.floor(i * cell_len)
		local t2 = math.floor((i + 1) * cell_len)

		local cell_pos = Point(self.rect.top_left)
		cell_pos[split_dim] = t1

		local cell_size = Size(self.rect.size)
		cell_size[len_dim] = t2 - t1

		self.children[i].container:set_rect(Rect(cell_pos, cell_size))
	end
end

--[[ MODULE ]]

--return Container

---@param c Container
---@param prefix string?
local function print_container(c, prefix)
	prefix = prefix or ""
	print(prefix .. tostring(c.rect.size) .. " " .. c.split_mode)
	for _, sub_c in pairs(c.children) do
		print_container(sub_c.container, prefix .. "    ")
	end
end

local main = Container(nil, SplitMode.LONG_SIDE)
main.rect = Rect(Point(0, 0), Size(1000, 1000))
local l = main:add_child()
l:add_child()
l:add_child()
local r = main:add_child()
r:add_child()
r:add_child()
r:add_child()
print_container(main)
