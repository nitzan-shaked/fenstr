print("testing tiling")

local Point = require("geom.point")
local Rect = require("geom.rect")
local Size = require("geom.size")

local tiling_constraint = require("tiling.tiling_constraint")
local Constraint = tiling_constraint.Constraint
local ConstraintAbsolute = tiling_constraint.ConstraintAbsolute
local ConstraintRatio = tiling_constraint.ConstraintRatio

local tiling_layout = require("tiling.tiling_layout")
local SplitMode = tiling_layout.SplitMode
local Container = tiling_layout.Container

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
main:set_rect(Rect(Point(0, 0), Size(1000, 1000)))

local left = main:add_child(ConstraintRatio(0.5))
left:add_child(ConstraintAbsolute(10))
left:add_child(ConstraintAbsolute(20))

local middle = main:add_child(Constraint())
middle:add_child(ConstraintAbsolute(20))
middle:add_child(Constraint())
middle:add_child(Constraint())

local right = main:add_child(Constraint())
right:add_child(Constraint())
right:add_child(Constraint())
right:add_child(Constraint())

print_container(main)
