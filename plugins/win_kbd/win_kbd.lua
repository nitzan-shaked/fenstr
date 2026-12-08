local Module = require("module")
local class = require("utils.class")

local Point = require("geom.point")
local Size = require("geom.size")
local WinGrid = require("win_grid")
local wu = require("utils.win_utils")

-- Optional native helper (cursorhider/) to hide the cursor during the synthetic
-- drag, so its warp to the grab point and back isn't visible. The carry works
-- without it; it just stays visible.
package.cpath = package.cpath .. ";" .. hs.configdir .. "/cursorhider/?.so"
local _ch_ok, _ch = pcall(require, "cursorhider")
local cursorhider = _ch_ok and _ch or nil


---@class WinKbd: Module
local WinKbd = class.make_class("WinKbd", Module)


function WinKbd:__init__()
	Module.__init__(
		self,
		"win_kbd",
		"Win-Kbd",
		"Control window positions and sizes with the keyboard.",
		{{
			name="move_mods",
			title="Move modifiers",
			descr="Modifiers to hold down for 'move' mode.",
			control="mods",
			default={"ctrl", "cmd"},
		}, {
			name="resize_mods",
			title="Resize modifiers",
			descr="Modifiers to hold down for 'resize' mode.",
			control="mods",
			default={"ctrl", "alt"},
		}},
		{}
	)
end


function WinKbd:loadImpl(settings)
	self._grid = WinGrid(Size(32, 16))
	self._carry_in_progress = false
	local move_mods = settings.move_mods
	local resize_mods = settings.resize_mods

	if move_mods and #move_mods > 0 then
		self:_bind_hotkey(move_mods, ",", function ()
			self:_center_win(hs.window.focusedWindow(), true, true)
		end)
		self:_bind_hotkey(move_mods, "/", function ()
			self:_maximize_win(hs.window.focusedWindow(), true, true)
		end)
		-- Disabled: moved to Win-Tool (win-space). Restore if reverting.
		-- self:_bind_hotkey(move_mods, "[", function ()
		-- 	self:_send_win_under_pointer_to_adjacent_space(-1)
		-- end)
		-- self:_bind_hotkey(move_mods, "]", function ()
		-- 	self:_send_win_under_pointer_to_adjacent_space(1)
		-- end)
	end

	local function op(grid, fn, ...)
		local args = {...}
		return function ()
			return fn(grid, hs.window.focusedWindow(), table.unpack(args))
		end
	end

	if move_mods and #move_mods > 0 then
		self:_bind_hotkey(move_mods, "LEFT",  op(self._grid, WinGrid.moveWin, Point(-1,  0)), true)
		self:_bind_hotkey(move_mods, "RIGHT", op(self._grid, WinGrid.moveWin, Point( 1,  0)), true)
		self:_bind_hotkey(move_mods, "UP",    op(self._grid, WinGrid.moveWin, Point( 0, -1)), true)
		self:_bind_hotkey(move_mods, "DOWN",  op(self._grid, WinGrid.moveWin, Point( 0,  1)), true)
	end

	if resize_mods and #resize_mods > 0 then
		self:_bind_hotkey(resize_mods, "LEFT",  op(self._grid, WinGrid.resizeWin, Point(-1,  0)), true)
		self:_bind_hotkey(resize_mods, "RIGHT", op(self._grid, WinGrid.resizeWin, Point( 1,  0)), true)
		self:_bind_hotkey(resize_mods, "UP",    op(self._grid, WinGrid.resizeWin, Point( 0, -1)), true)
		self:_bind_hotkey(resize_mods, "DOWN",  op(self._grid, WinGrid.resizeWin, Point( 0,  1)), true)
	end
end


function WinKbd:unloadImpl()
	self._grid = nil
end


---@param win Window
---@param center_horiz boolean
---@param center_vert boolean
function WinKbd:_center_win(win, center_horiz, center_vert)
	if not win then return end
	local screen_frame = win:screen():frame()
	local win_frame = win:frame()
	win_frame.center = {
		x=(center_horiz and screen_frame or win_frame).center.x,
		y=(center_vert  and screen_frame or win_frame).center.y,
	}
	win:setFrame(win_frame)
end


---@param win Window
---@param maximize_horiz boolean
---@param maximize_vert boolean
function WinKbd:_maximize_win(win, maximize_horiz, maximize_vert)
	if not win then return end
	local screen_frame = win:screen():frame()
	local win_frame = win:frame()
	if maximize_horiz then
		win_frame.x = screen_frame.x
		win_frame.w = screen_frame.w
	end
	if maximize_vert then
		win_frame.y = screen_frame.y
		win_frame.h = screen_frame.h
	end
	win:setFrame(win_frame)
end


---@param win Window
---@return {x: number, y: number} grab A screen-coordinate point to drag from.
---@return boolean has_titlebar Whether the grab point is a real title bar.
function WinKbd:_win_drag_grab_point(win)
	local f = win:frame()
	local rect = win:zoomButtonRect()
	-- A real title bar has its buttons inside the frame, just below the top edge.
	-- Some apps (e.g. iTerm2) report a phantom button rect *above* the content
	-- frame and aren't draggable there; treat those as titleless.
	if rect and rect.w > 0 and rect.y >= f.y then
		-- Just right of the traffic-light buttons, in the title bar.
		return {x = rect.x + rect.w + 5, y = rect.y + rect.h / 2}, true
	end
	-- Titleless: grab just inside the top border (the resize strip straddles the
	-- top edge), where windows like iTerm2 move on a horizontal drag. Stay inside
	-- the frame (+1, not -1) so it still works when the window is flush against
	-- the top of the screen, where above the edge is the menu bar.
	return {x = f.x + f.w / 2, y = f.y + 1}, false
end


-- Carry the window under the pointer to the adjacent space and follow it.
--
-- hs.spaces.moveWindowToSpace is a no-op since macOS 15, so instead we mimic a
-- manual drag: grab the title bar with a synthetic mouse-down, post the user's
-- own "switch space" shortcut (ctrl+[ / ctrl+]), and release once the space has
-- changed. The window rides along because macOS carries a window held in a real
-- drag into whichever space becomes visible.
--
---@param offset integer -1 for the space to the left, 1 for the right.
function WinKbd:_send_win_under_pointer_to_adjacent_space(offset)
	if self._carry_in_progress then return end
	local win = wu.window_under_pointer()
	if not win then return end

	local screen = win:screen()
	local user_spaces = hs.fnutils.filter(
		hs.spaces.spacesForScreen(screen),
		function (space_id) return hs.spaces.spaceType(space_id) == "user" end
	)
	local active = hs.spaces.activeSpaceOnScreen(screen)

	local active_idx
	for i, space_id in ipairs(user_spaces) do
		if space_id == active then active_idx = i; break end
	end
	if not active_idx then return end

	local target_idx = active_idx + offset
	if target_idx < 1 or target_idx > #user_spaces then return end

	local grab, has_titlebar = self:_win_drag_grab_point(win)

	local types = hs.eventtap.event.types
	local restore_pos = hs.mouse.absolutePosition()
	local switch_key = offset < 0 and "[" or "]"
	local orig_x = win:frame().x

	self._carry_in_progress = true
	if cursorhider then cursorhider.hide() end

	local function mouse(t, p) hs.eventtap.event.newMouseEvent(t, p):post() end

	-- ctrl+[ / ctrl+]; force flags to ctrl-only so the ctrl+cmd still held from
	-- the trigger hotkey doesn't leak cmd into the posted shortcut.
	local function post_switch()
		hs.eventtap.event.newKeyEvent(switch_key, true):setFlags({ctrl=true}):post()
		hs.eventtap.event.newKeyEvent(switch_key, false):setFlags({ctrl=true}):post()
	end

	local function moved_by(px) return math.abs(win:frame().x - orig_x) >= px end

	-- The carry is a sequence of steps. Each posts its event(s), then waits until
	-- its `ok` state holds before the next runs (so we never race ahead of the
	-- system under load), capped by `wait` so a state we can't observe -- the
	-- mouse-button press, or a window whose frame doesn't update live -- can't
	-- hang us. The space switch commits the window to the target space at once, so
	-- the final step releases shortly after firing it rather than waiting out the
	-- (slow) switch animation; `finish` does the mouse-up and restores the cursor.
	local steps
	if has_titlebar then
		-- A bare title-bar mouse-down is enough for macOS to carry the window.
		steps = {
			{act = function () mouse(types.leftMouseDown, grab) end, wait = 0.02},
			{act = post_switch, wait = 0.02},
		}
	else
		-- Titleless: the top edge moves the window on a horizontal drag, which
		-- opens the move session that carries it. Engage with a move right (the
		-- frame x shifting confirms it), slide back to the origin, then switch.
		steps = {
			{act = function () hs.mouse.absolutePosition(grab); mouse(types.mouseMoved, grab) end, wait = 0.03},
			{act = function () mouse(types.leftMouseDown, grab) end, wait = 0.02},
			{act = function () mouse(types.leftMouseDragged, {x = grab.x + 5, y = grab.y}) end, ok = function () return moved_by(3) end, wait = 0.06},
			{act = function () mouse(types.leftMouseDragged, grab) end, ok = function () return not moved_by(2) end, wait = 0.06},
			{act = post_switch, wait = 0.02},
		}
	end

	local done = false
	local function finish()
		if done then return end
		done = true
		mouse(types.leftMouseUp, grab)
		hs.mouse.absolutePosition(restore_pos)
		if cursorhider then cursorhider.show() end
		self._carry_in_progress = false
	end

	local function run_from(idx)
		local s = steps[idx]
		if not s then finish(); return end
		s.act()
		local advanced = false
		local poll, deadline
		local function advance()
			if advanced then return end
			advanced = true
			if poll then poll:stop() end
			if deadline then deadline:stop() end
			run_from(idx + 1)
		end
		if s.ok then poll = hs.timer.waitUntil(s.ok, advance, 0.004) end
		deadline = hs.timer.doAfter(s.wait, advance)
	end
	run_from(1)
end


return WinKbd()
