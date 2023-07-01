--[[
local Point = require("geom.point")
local Rect = require("geom.rect")
local Size = require("geom.size")
local class = require("utils.class")

local SizeHint = require("tiling.size_hint").SizeHint

local GAP = 4


---@param new_win Window
function Container:add_window(new_win)
	if #self.children > 0 then
		error("not supported yet")
	end
	if self.win then
		self:set_window(new_win)
	else
		self:split(new_win)
	end
end

---@param new_win Window
---@return Container, Container
function Container:split(new_win)
	assert(#self.children == 0)
	local curr_win = assert(self.win)
	self.win = nil
	local new_1 = self:add_child(SizeHint())
	local new_2 = self:add_child(SizeHint())
	new_1:set_window(curr_win)
	new_2:set_window(new_win)
	return new_1, new_2
end

---@param size_hint SizeHint
---@return Container
function Container:add_child(size_hint)
	assert(not self.win)
	local new_split_mode = (
		self.split_mode == SplitMode.HORIZ and SplitMode.VERT
		or self.split_mode == SplitMode.VERT  and SplitMode.HORIZ
		or SplitMode.LONG_SIDE
	)
	local new_container = Container(self, new_split_mode)
	local child = ChildContainer(size_hint, new_container)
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
	local rect = self.rect

	if self.win then
		assert(#self.children == 0)
		self.win:setFrame(rect)
		return
	end

	local n_children = #self.children
	local total_len = rect[len_dim]
	local total_avail_len = total_len - GAP * (n_children - 1)
	local total_min_len = 0
	local total_req_len = 0
	local n_no_hint = 0

	for _, child in ipairs(self.children) do
		local size_hint = child.size_hint
		local min_len = size_hint.min_len
		local req_len = size_hint:req_len(total_avail_len)
		if req_len == nil then
			n_no_hint = n_no_hint + 1
			req_len = 0
		end
		total_min_len = total_min_len + min_len
		total_req_len = total_req_len + math.max(min_len, req_len)
	end

	---@type integer[]
	local lengths = {}

	if total_min_len > total_avail_len then
		-- not enough len for even minimum?
		local k = total_avail_len / total_min_len
		for _, child in ipairs(self.children) do
			local size_hint = child.size_hint
			local min_len = size_hint.min_len
			table.insert(lengths, min_len * k)
		end

	elseif total_req_len > total_avail_len then
		-- enough for minimum but not enough for requested;
		-- give the minimum to those that will settle for it,
		-- and scale the rest.
		local non_min_demand = total_req_len - total_min_len
		local non_min_supply = total_avail_len - total_min_len
		local k = non_min_supply / non_min_demand
		for _, child in ipairs(self.children) do
			local size_hint = child.size_hint
			local min_len = size_hint.min_len
			local req_len = size_hint:req_len(total_avail_len)
			if req_len == nil then
				req_len = min_len
			end
			table.insert(lengths, min_len + (req_len - min_len) * k)
		end

	else
		-- enough for requested lengths, and possibly even "and then some";
		local spare_len = total_avail_len - total_req_len

		if n_no_hint > 0 then
			-- given everyone their requested length,
			-- filling the spare with those that did NOT specify ratio or absolute
			for _, child in ipairs(self.children) do
				local size_hint = child.size_hint
				local min_len = size_hint.min_len
				local req_len = size_hint:req_len(total_avail_len)
				if req_len == nil then
					req_len = min_len + spare_len / n_no_hint
				end
				table.insert(lengths, req_len)
			end
		else
			-- if there are no such children, give the rest to everyone equally.
			for _, child in ipairs(self.children) do
				local size_hint = child.size_hint
				local min_len = size_hint.min_len
				local req_len = size_hint:req_len(total_avail_len)
				if req_len == nil then
					req_len = min_len
				end
				req_len = math.max(req_len, min_len)
				req_len = req_len + spare_len / n_children
				table.insert(lengths, req_len)
			end
		end

	end

	local total_len_so_far = 0
	for i, child in ipairs(self.children) do
		local cell_pos = Point(rect.top_left)
		cell_pos[split_dim] = cell_pos[split_dim] + total_len_so_far

		local curr_len = math.floor(lengths[i])
		local cell_size = Size(rect.size)
		cell_size[len_dim] = curr_len

		child.container:set_rect(Rect(cell_pos, cell_size))

		total_len_so_far = total_len_so_far + curr_len + GAP
	end
end
return Container
--]]
