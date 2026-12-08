local reload_hammerspoon = require("core.reload_hammerspoon.reload_hammerspoon")

-- Ported to Win-Tool's Hyper tab (id.oak.win-tool). Not `require`d at all,
-- rather than loaded-but-disabled, so its hidutil remap and eventtap never
-- start here again by accident.
local core_modules = {
	reload_hammerspoon=reload_hammerspoon,
}

return core_modules
