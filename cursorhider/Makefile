# Builds cursorhider.so, a Lua C module loaded into Hammerspoon's embedded
# Lua 5.4. Symbols (lua_*, luaL_*) are resolved at load time from the host
# process, so we don't link Lua -- only compile against its 5.4 headers.
#
# Hammerspoon is universal; it runs arm64 on Apple Silicon. Add x86_64 to ARCHS
# if you run Hammerspoon under Rosetta.

ARCHS  := -arch arm64
CFLAGS := -O2 -Wall -fobjc-arc -Ilua54 $(ARCHS)
FRAMEWORKS := -framework CoreGraphics -framework CoreFoundation
LDFLAGS := -dynamiclib -undefined dynamic_lookup $(ARCHS) $(FRAMEWORKS)

cursorhider.so: cursorhider.m
	clang $(CFLAGS) $(LDFLAGS) -o $@ $<

clean:
	rm -f cursorhider.so

.PHONY: clean
