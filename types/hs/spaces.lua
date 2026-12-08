---@meta "hs.spaces"

---@module "hs.spaces.watcher"
local watcher

---@class hs.spaces
local module = {
    watcher=watcher,
}

---@param screen Screen
---@return integer
function module.activeSpaceOnScreen(screen) end

---@param screen Screen
---@return integer[]
function module.spacesForScreen(screen) end

---@param space_id integer
---@return string
function module.spaceType(space_id) end

return module
