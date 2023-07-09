local SplitMode = require("tiling.split_mode")
local SizeHint = require("tiling.size_hint")

local Point = require("geom.point")
local Rect = require("geom.rect")
local Size = require("geom.size")

local class = require("utils.class")

--[[ CONFIG ]]

local GAP = 11

local RESIZER_THICKNESS = 3
local RESIZER_COLOR = {red=0, green=1, blue=1, alpha=1}
local RESIZER_HOVER_COLOR = {red=1, green=0, blue=0, alpha=1}

--[[ STATE ]]

local show_resizers = false

--[[ LOGIC ]]

---@class Container: Class
---@operator call: Container
---@field parent Container?
---@field rect Rect
---@field window Window?
---@field split_mode SplitMode
---@field children Container[]
local Container = class("Container", {
	props={"parent", "rect", "window", "split_mode", "children"},
})
---@type table<integer, Container>
Container._win_id_to_container = {}

function Container:__init()
	self._parent = nil
	self._rect = Rect(Point(0, 0), Size(0, 0))
	self._window = nil
	self._split_mode = SplitMode.LONG_SIDE
	self._resizer_canvases = {}
	self._children_size_hints = {}
	self._children = {}
end

function Container:delete()
	assert(#self._children == 0)
	if self._parent then
		self._parent:remove_child(self)
	end
	self:set_window(nil)
	for _, canvas in ipairs(self._resizer_canvases) do
		canvas:hide()
	end
	self._resizer_canvases = {}
	self._children_size_hints = {}
	self._children = {}
end

---@return Container?
function Container:get_parent() return self._parent end

---@return Rect
function Container:get_rect() return self._rect end

---@return Window
function Container:get_window() return self._window end

---@return SplitMode
function Container:get_split_mode() return self._split_mode end

---@return Container[]
function Container:get_children() return self._children end


---@param rect Rect
function Container:set_rect(rect)
	self._rect = rect
	if self._window then
		self._window:setFrame(self._rect)
	else
		self:recalc()
	end
end

---@param w Window?
function Container:set_window(w)
	assert(#self._children == 0)
	local curr_w = self._window
	if (
		(curr_w == nil and w == nil) or
		(curr_w ~= nil and w ~= nil and curr_w:id() == w:id())
	) then
		return
	end
	if curr_w then
		Container._win_id_to_container[curr_w:id()] = nil
		self._window = nil
	end
	if w then
		Container._win_id_to_container[w:id()] = self
		self._window = w
		self._window:setFrame(self._rect)
	end
end

---@param w Window
---@return boolean
function Container:has_window(w)
	local c = Container.of(w)
	while true do
		if c == nil then return false end
		if c == self then return true end
		c = c.parent
	end
end

---@param child_to_add Container
---@param size_hint SizeHint
function Container:add_child(child_to_add, size_hint)
	assert(not self._window)
	assert(child_to_add._parent == nil)
	---@type Canvas?
	local newly_added_resizer = nil
	if #self._children > 0 then
		local i_resizer = #self._resizer_canvases + 1
		newly_added_resizer = self:new_resizer(i_resizer)
		table.insert(self._resizer_canvases, newly_added_resizer)
	end
	table.insert(self._children_size_hints, size_hint)
	table.insert(self._children, child_to_add)
	child_to_add._parent = self
	self:recalc()
	if newly_added_resizer and show_resizers then
		newly_added_resizer:show()
	end
end

---@param child_to_remove Container
function Container:remove_child(child_to_remove)
	for i, child in ipairs(self._children) do
		if child == child_to_remove then
			if #self._resizer_canvases > 0 then
				local canvas = table.remove(self._resizer_canvases)
				canvas:hide()
			end
			table.remove(self._children_size_hints, i)
			table.remove(self._children, i)
			child_to_remove._parent = nil
			if #self._children == 0 then
				if self.parent then
					self:delete()
				end
			else
				self:recalc()
			end
			return
		end
	end
	error("child not found")
end

---@param child_to_remove Container
---@param child_to_add Container
function Container:replace_child(child_to_remove, child_to_add)
	for i, child in ipairs(self._children) do
		if child == child_to_remove then
			self._children[i] = child_to_add
			child_to_remove._parent = nil
			child_to_add._parent = self
			child_to_add:set_rect(child_to_remove._rect)
			return
		end
	end
	error("child not found")
end

function Container:wrap_window()
	local w = self._window
	if w == nil then
		return
	end
	self._window = nil
	local new_child = Container()
	new_child._parent = self
	new_child._rect = self._rect
	new_child._window = w
	table.insert(self._children_size_hints, SizeHint(1))
	table.insert(self._children, new_child)
	Container._win_id_to_container[w:id()] = new_child
end

function Container:unwrap()
	while #self._children == 1 do
		local child = self._children[1]
		local child_w = child._window
		self._window = child_w
		if child_w then
			Container._win_id_to_container[child_w:id()] = self
		end
		self._split_mode = child._split_mode
		self._resizer_canvases = child._resizer_canvases
		self._children_size_hints = child._children_size_hints
		self._children = child._children
		for _, adopted_child in ipairs(self._children) do
			adopted_child._parent = self
		end
		child._parent = nil
		child._window = nil
		child._children = {}
		child:delete()
	end
end

---@param win_id Window | integer
---@return Container?
function Container.of(win_id)
	if type(win_id) ~= "number" then
		---@cast win_id Window
		if not win_id.id then
			return nil
		end
		win_id = win_id:id()
	end
	return Container._win_id_to_container[win_id]
end

---@param i_resizer integer
---@return Canvas
function Container:new_resizer(i_resizer)
	local canvas = hs.canvas.new({})
	canvas:appendElements({
		id="rectangle",
		type="rectangle",
		action="fill",
		fillColor=RESIZER_COLOR,
	})

	local function highlight_resizer()
		canvas["rectangle"].fillColor = RESIZER_HOVER_COLOR
	end

	local function unhighlight_resizer()
		canvas["rectangle"].fillColor = RESIZER_COLOR
	end

	local is_dragging = false
	local canvas_ignore_next_mouse_up = false

	---@type Point
	local drag_initial_mouse_pos
	---@type Point
	local drag_initial_resizer_pos
	---@type string
	local drag_axis_name
	---@type string
	local drag_other_axis_name
	---@type string
	local size_axis_name

	---@type number
	local resizer_min_value
	---@type number
	local resizer_max_value

	---@type number
	local min_drag_axis_value
	---@type number
	local max_drag_axis_value

	---@type EventTap
	local drag_event_tap

	local function start_drag()
		assert(not is_dragging)
		local drag_axis_number, other_axis_number = self:resolve_split_mode()
		drag_axis_name = Point:axis_name(drag_axis_number)
		size_axis_name = Size:axis_name(drag_axis_number)
		drag_other_axis_name = Point:axis_name(other_axis_number)

		local r = self.rect
		resizer_min_value = 0
		resizer_max_value = r[size_axis_name]
		-- min_drag_axis_value = r[drag_axis_name .. "1"]
		-- max_drag_axis_value = r[drag_axis_name .. "2"]

		drag_initial_resizer_pos = Point(canvas:topLeft())
		drag_initial_mouse_pos = Point(hs.mouse.absolutePosition())
		highlight_resizer()
		is_dragging = true
		drag_event_tap:start()
	end

	local function stop_drag()
		assert(is_dragging)
		drag_event_tap:stop()
		is_dragging = false
		unhighlight_resizer()
	end

	---@param e Event
	local function drag_event_handler(e)
		assert(is_dragging)
		local e_type = e:getType()
		if e_type == hs.eventtap.event.types.mouseMoved then
			local curr_mouse_pos = Point(hs.mouse.absolutePosition())
			local d_mouse = curr_mouse_pos - drag_initial_mouse_pos
			d_mouse[drag_other_axis_name] = 0
			local new_resizer_pos = drag_initial_resizer_pos + d_mouse
			local new_resizer_value = new_resizer_pos[drag_axis_name]
			if (
				new_resizer_value >= min_drag_axis_value and
				new_resizer_value <= max_drag_axis_value
			) then
				canvas:topLeft(new_resizer_pos)
				self:set_resizer(i_resizer, new_resizer_value)
			end
		elseif e_type == hs.eventtap.event.types.leftMouseUp then
			canvas_ignore_next_mouse_up = true
			stop_drag()
		end
	end

	drag_event_tap = hs.eventtap.new({
		hs.eventtap.event.types.mouseMoved,
		hs.eventtap.event.types.leftMouseUp,
	}, drag_event_handler)

	local function on_canvas_enter()
		if is_dragging then return end
		canvas_ignore_next_mouse_up = false
		highlight_resizer()
	end

	local function on_canvas_exit()
		if is_dragging then return end
		canvas_ignore_next_mouse_up = false
		unhighlight_resizer()
	end

	local function on_canvas_mouse_up()
		if is_dragging then return end
		if canvas_ignore_next_mouse_up then
			canvas_ignore_next_mouse_up = false
			return
		end
		start_drag()
	end

	---@param ev_canvas Canvas
	---@param ev_type string
	---@param elem_id integer | string
	---@param x number
	---@param y number
	local function canvas_mouse_callback(ev_canvas, ev_type, elem_id, x, y)
		if ev_type == "mouseEnter" then
			on_canvas_enter()
		elseif ev_type == "mouseExit" then
			on_canvas_exit()
		elseif ev_type == "mouseUp" then
			on_canvas_mouse_up()
		end
	end
	canvas:canvasMouseEvents(nil, true, true, nil)
	canvas:mouseCallback(canvas_mouse_callback)

	return canvas
end

---@param i_resizer integer
---@param value number
function Container:set_resizer(i_resizer, value)
	local drag_axis_number, other_axis_number = self:resolve_split_mode()
end

---@param show boolean
---@return Container?
function Container:show_resizers(show)
	show_resizers = show
	for _, canvas in ipairs(self._resizer_canvases) do
		if show then canvas:show() else canvas:hide() end
	end
	for _, child in ipairs(self._children) do
		child:show_resizers(show)
	end
end

---@return number, number
function Container:resolve_split_mode()
	local split_mode = self._split_mode
	if split_mode == SplitMode.LONG_SIDE then
		local rect = self._rect
		split_mode = rect.w >= rect.h and SplitMode.HORIZ or SplitMode.VERT
	elseif split_mode == SplitMode.SHORT_SIDE then
		local rect = self._rect
		split_mode = rect.w <= rect.h and SplitMode.HORIZ or SplitMode.VERT
	end
	local split_axis_number = split_mode == SplitMode.HORIZ and 1 or 2
	local other_axis_number = 3 - split_axis_number
	return split_axis_number, other_axis_number
end

function Container:recalc()
	local n_children = #self._children
	if n_children == 0 then
		return
	end

	local split_axis_number = self:resolve_split_mode()
	local split_axis = Point:axis(split_axis_number)
	local size_axis_name = Size:axis_name(split_axis_number)

	local gap_before_resizer = math.floor(GAP - RESIZER_THICKNESS) / 2
	local gap_after_resizer = GAP - (gap_before_resizer + RESIZER_THICKNESS)
	local resizer_size = Size(self._rect.size)
	resizer_size[size_axis_name] = RESIZER_THICKNESS
	local curr_cell_size = Size(self._rect.size)

	local lengths = self:recalc_lengths()
	local curr_pos = Point(self._rect.top_left)
	for i, child in ipairs(self._children) do
		local curr_len = math.floor(lengths[i])
		curr_cell_size[size_axis_name] = curr_len
		child:set_rect(Rect(curr_pos, curr_cell_size))
		curr_pos = curr_pos + split_axis * curr_len

		curr_pos = curr_pos + split_axis * gap_before_resizer
		if i < n_children then
			self._resizer_canvases[i]:frame(Rect(curr_pos, resizer_size))
		end
		curr_pos = curr_pos + split_axis * (RESIZER_THICKNESS + gap_after_resizer)
	end
end

---@return number[]
function Container:recalc_lengths()
	local n_children = #self._children
	if n_children == 0 then
		return {}
	end

	local split_axis_number = self:resolve_split_mode()
	local size_axis_name = Size:axis_name(split_axis_number)
	local total_supply = self._rect[size_axis_name] - GAP * (n_children - 1)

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
	local rect = Rect(screen:frame())
	local margin = Size(GAP, GAP)
	local container = Container()
	container:set_rect(rect:with_margins(margin))
	return container
end

--[[ MODULE ]]

return Container
