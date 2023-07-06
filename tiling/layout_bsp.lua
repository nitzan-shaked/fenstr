local SizeHint = require("tiling.size_hint")
local Container = require("tiling.container")
local Layout = require("tiling.layout")

local class = require("utils.class")

--[[ LOGIC ]]

---@class LayoutBsp: Layout
---@operator call: LayoutBsp
local LayoutBsp = class("LayoutBsp", {base_cls=Layout})

---@param w Window
---@return boolean
function LayoutBsp:add_window(w)
	---@type Container
	local parent = self
	while true do
		local parent_n_children = #parent._children
		local new_size_hint = SizeHint(0.5)

		if parent_n_children == 0 and parent._window then
			parent:wrap_window()
			parent._children_size_hints[1] = new_size_hint
			local new_container = Container()
			parent:add_child(new_container, new_size_hint)
			new_container:set_window(w)
			return true
		end

		if parent_n_children == 0 then
			parent:set_window(w)
			return true
		end

		if parent_n_children == 1 then
			parent._children_size_hints[1] = new_size_hint
			local new_container = Container()
			parent:add_child(new_container, new_size_hint)
			new_container:set_window(w)
			return true
		end

		assert(parent_n_children == 2)
		parent = parent._children[2]
	end
end

---@param w Window
function LayoutBsp:remove_window(w)
	local c = Container.of(w)
	if c == nil then
		return
	end
	c:delete()
	if #self._children == 1 then
		self:unwrap()
	else
		for _, child in ipairs(self._children) do
			child:unwrap()
		end
	end
end

--[[ MODULE ]]

return LayoutBsp
