local class = require("utils.class")

--[[ LOGIC ]]

---@class Constraint: Class
---@field min_len integer
local Constraint = class("Constraint")

---@param min_len integer?
function Constraint:__init(min_len)
	min_len = min_len or 0
	self.min_len = min_len
end

---@param total_len integer
---@return integer?
function Constraint:req_len(total_len)
	return nil
end


---@class ConstraintAbsolute: Constraint
---@field pixels integer
local ConstraintAbsolute = class("ConstraintAbsolute", {base_cls=Constraint})

---@param pixels integer
---@param min_len integer
function ConstraintAbsolute:__init(pixels, min_len)
	Constraint.__init(self, min_len)
	self.pixels = pixels
end

---@param total_len integer
---@return integer?
function ConstraintAbsolute:req_len(total_len)
	return self.pixels
end


---@class ConstraintRatio: Constraint
---@field ratio number
local ConstraintRatio = class("ConstraintRatio", {base_cls=Constraint})

---@param ratio number
function ConstraintRatio:__init(ratio, min_len)
	Constraint.__init(self, min_len)
	self.ratio = ratio
end

---@param total_len integer
---@return integer?
function ConstraintRatio:req_len(total_len)
	return math.floor(total_len * self.ratio)
end


--[[ MODULE ]]

return {
	Constraint=Constraint,
	ConstraintAbsolute=ConstraintAbsolute,
	ConstraintRatio=ConstraintRatio,
}
