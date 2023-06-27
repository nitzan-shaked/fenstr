local class = require("utils.class")

--[[ LOGIC ]]

---@class SizeHint: Class
---@field min_len integer
local SizeHint = class("SizeHint")

---@param min_len integer?
function SizeHint:__init(min_len)
	min_len = min_len or 0
	self.min_len = min_len
end

---@param total_len integer
---@return integer?
function SizeHint:req_len(total_len)
	return nil
end


---@class SizeHintAbsolute: SizeHint
---@field pixels integer
local SizeHintAbsolute = class("SizeHintAbsolute", {base_cls=SizeHint})

---@param pixels integer
---@param min_len integer
function SizeHintAbsolute:__init(pixels, min_len)
	SizeHint.__init(self, min_len)
	self.pixels = pixels
end

---@param total_len integer
---@return integer?
function SizeHintAbsolute:req_len(total_len)
	return self.pixels
end


---@class SizeHintRatio: SizeHint
---@field ratio number
local SizeHintRatio = class("SizeHintRatio", {base_cls=SizeHint})

---@param ratio number
function SizeHintRatio:__init(ratio, min_len)
	SizeHint.__init(self, min_len)
	self.ratio = ratio
end

---@param total_len integer
---@return integer?
function SizeHintRatio:req_len(total_len)
	return math.floor(total_len * self.ratio)
end


--[[ MODULE ]]

return {
	SizeHint=SizeHint,
	SizeHintAbsolute=SizeHintAbsolute,
	SizeHintRatio=SizeHintRatio,
}
