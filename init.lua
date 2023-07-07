---@module "hs"

--[[ CONFIG ]]

hs.window.animationDuration = 0

local KBD_WIN_PLACE			= {"ctrl", "cmd"}
local KBD_WIN_MOVE			= {"ctrl", "cmd"}
local KBD_WIN_RESIZE		= {"ctrl", "alt"}
local KBD_DRAG_LIMIT_AXIS	= {"shift"}

--[[ RELOAD ]]

local reload = require("reload")
reload.start()

--[[ HYPER-OR-ESC ]]

local hyper_or_esc = require("hyper_or_esc")

--[[ HIGHLIGHT-MOUSE-CURSOR ]]

local highlight_mouse_cursor = require("highlight_mouse_cursor")
highlight_mouse_cursor.bind_hotkey(KBD_WIN_MOVE, "m")

--[[ HIGHLIGHT-MOUSE-CLICKS ]]
-- local highlight_mouse_clicks = require("highlight_mouse_clicks")
-- highlight_mouse_clicks:start()

--[[ KEY-CASTR ]]
-- local key_castr = require("key_castr")
-- key_castr:start()

--[[ HYPER-LAUNCH ]]

local launch = require("launch")
hyper_or_esc.bind("f", launch.new_finder_window)
hyper_or_esc.bind("b", launch.new_chrome_window)
hyper_or_esc.bind("t", launch.new_iterm2_window)
hyper_or_esc.bind("k", launch.launch_mac_pass)
hyper_or_esc.bind("n", launch.launch_notes)
hyper_or_esc.bind("l", launch.start_screen_saver)

--[[ DARK-BG ]]

local dark_bg = require("dark_bg")
hyper_or_esc.bind("-", dark_bg.darker, true)
hyper_or_esc.bind("=", dark_bg.lighter, true)

--[[ MINI-PREVIEWS ]]

local mini_preview = require("mini_preview")
local win_utils = require("win_utils")

hyper_or_esc.bind("m", function ()
	mini_preview.toggle_for_window(win_utils.window_under_pointer())
end)

--[[ KBD-WIN ]]

local kbd_win = require("kbd_win")
kbd_win.bind_hotkeys(
	hs.hotkey.bind,
	KBD_WIN_PLACE,
	KBD_WIN_MOVE,
	KBD_WIN_RESIZE
)

--[[ DRAG-TO-MOVE/RESIZE ]]

local drag = require("drag")
drag.set_kbd_mods(
	KBD_WIN_MOVE,
	KBD_WIN_RESIZE,
	KBD_DRAG_LIMIT_AXIS
)

--[[ TILING ]]
---[[

local Container = require("tiling.container")
local PolicyManager = require("tiling.policy_manager")

---@param w Window
---@return boolean
local function window_filter_func(w)
	if not w then return false end
	if not w.id then return false end
	local w_id = w:id()
	if not w_id then return false end
	-- local app = w:application()
	-- assert(app)
	-- local app_name = app:name()
	-- assert(app_name)
	-- if app_name == "" then return false end
	-- local role = w:role()
	-- local subrole = w:subrole()
	return w:isStandard() and w:isVisible()
end

local window_filter = hs.window.filter.new(window_filter_func)
window_filter:setCurrentSpace(true)

---@param w Window
---@param app_name string
---@param ev_name string
local function filter_cb_func(w, app_name, ev_name)
	if ev_name == "windowAllowed" then
		PolicyManager.add_window(w)
	elseif ev_name == "windowRejected" then
		PolicyManager.remove_window(w)
	end
end

----[[
window_filter:subscribe({
	hs.window.filter.windowAllowed,
	hs.window.filter.windowRejected,
	-- hs.window.filter.windowCreated,
	-- hs.window.filter.windowDestroyed,
	-- hs.window.filter.windowFullscreened,
	-- hs.window.filter.windowHidden,
	-- hs.window.filter.windowInCurrentSpace,
	-- hs.window.filter.windowMinimized,
	-- hs.window.filter.windowMoved,
	-- hs.window.filter.windowNotInCurrentSpace,
	-- hs.window.filter.windowNotOnScreen,
	-- hs.window.filter.windowNotVisible,
	-- hs.window.filter.windowOnScreen,
	-- hs.window.filter.windowUnfullscreened,
	-- hs.window.filter.windowUnhidden,
	-- hs.window.filter.windowUnminimized,
	-- hs.window.filter.windowVisible,
}, filter_cb_func)

for _, w in ipairs(hs.window.allWindows()) do
	if window_filter:isWindowAllowed(w) and not Container.of(w) then
		PolicyManager.add_window(w)
	end
end

local show_resizers = false
hyper_or_esc.bind("r", function ()
	show_resizers = not show_resizers
	local curr_policy = PolicyManager.current_policy()
	curr_policy.top_container:show_resizers(show_resizers)
end)

---@param d_fraction number
local function make_container_larger(d_fraction)
	local w = hs.window.focusedWindow()
	if not w then return end
	local container = Container.of(w)
	if not container then return end
	local parent = container.parent
	if not parent then return end
	local n_children = #parent._children
	if n_children < 2 then return end
	local d_other_fraction = -d_fraction / (n_children - 1)
	for i, child in ipairs(parent._children) do
		local d = child == container and d_fraction or d_other_fraction
		local sh = parent._children_size_hints[i]
		parent._children_size_hints[i] = sh.__cls(sh.fraction + d, sh.min_len)
	end
	parent:recalc()
end

hyper_or_esc.bind("9", function () make_container_larger(-0.1) end)
hyper_or_esc.bind("0", function () make_container_larger( 0.1) end)
--]]
