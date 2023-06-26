local class = require("utils.class")

--[[ LOGIC ]]

---@class Constraint: Class
local Constraint = class("Constraint")


---@class ConstraintAbsolute: Constraint
---@field pixels integer
local ConstraintAbsolute = class("ConstraintAbsolute", {base_cls=Constraint})

---@param pixels integer
function ConstraintAbsolute:__init(pixels) self.pixels = pixels end


---@class ConstraintRatio: Constraint
---@field ratio number
local ConstraintRatio = class("ConstraintRatio", {base_cls=Constraint})

---@param fraction number
function ConstraintRatio:__init(fraction) self.ratio = fraction end


---@class ConstraintFill: Constraint
local ConstraintFill = class("ConstraintFill", {base_cls=Constraint})

--[[ MODULE ]]

return {
	Constraint=Constraint,
	ConstraintAbsolute=ConstraintAbsolute,
	ConstraintRatio=ConstraintRatio,
	ConstraintFill=ConstraintFill,
}
