// cursorhider -- a tiny Lua C module for Hammerspoon that hides/shows the
// system mouse cursor, even though Hammerspoon is a background (non-frontmost)
// app.
//
// CGDisplayHideCursor / [NSCursor hide] only take effect while the calling app
// is frontmost. To make it work from the background we first flip the private
// CoreGraphics Services property "SetsCursorInBackground" on our connection.
// These CGS symbols are undocumented and could change in a future macOS.
//
// Build: see Makefile (compiled against Lua 5.4 headers, loaded into
// Hammerspoon's embedded Lua 5.4.7 via -undefined dynamic_lookup).

#import <CoreGraphics/CoreGraphics.h>
#import <CoreFoundation/CoreFoundation.h>

#include "lua.h"
#include "lauxlib.h"

typedef int CGSConnectionID;
extern CGSConnectionID _CGSDefaultConnection(void);
extern CGError CGSSetConnectionProperty(
	CGSConnectionID cid, CGSConnectionID targetCID,
	CFStringRef key, CFTypeRef value);

static void allow_background_cursor_changes(void) {
	static bool configured = false;
	if (configured) return;
	configured = true;
	CGSConnectionID cid = _CGSDefaultConnection();
	CFStringRef key = CFSTR("SetsCursorInBackground");
	CGSSetConnectionProperty(cid, cid, key, kCFBooleanTrue);
}

static int cursorhider_hide(lua_State *L) {
	allow_background_cursor_changes();
	CGDisplayHideCursor(kCGDirectMainDisplay);
	return 0;
}

static int cursorhider_show(lua_State *L) {
	CGDisplayShowCursor(kCGDirectMainDisplay);
	return 0;
}

static const luaL_Reg cursorhider_lib[] = {
	{"hide", cursorhider_hide},
	{"show", cursorhider_show},
	{NULL, NULL},
};

int luaopen_cursorhider(lua_State *L) {
	luaL_newlib(L, cursorhider_lib);
	return 1;
}
