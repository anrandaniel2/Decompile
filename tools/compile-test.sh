#!/bin/sh
# Compile test for the decompilation.
#
# `luaparse` only checks syntax.  This runs the real PUC-Rio Lua 5.1 compiler
# (the reference implementation), which builds the actual bytecode: it catches
# register-allocation, upvalue and jump-offset problems that a parser misses.
#
# Usage:  sh tools/compile-test.sh [file.lua]
#
# The script needs a `lua` binary.  It looks for one on PATH first; if none is
# found it builds Lua 5.1 from source into /tmp (no root, no network once
# downloaded).

set -e

FILE=${1:-decompiled/Aonni.decompiled.lua}
LUA=${LUA:-}

if [ -z "$LUA" ]; then
  for c in lua5.1 lua5.4 lua luac5.1 luac; do
    if command -v "$c" >/dev/null 2>&1; then LUA=$(command -v "$c"); break; fi
  done
fi

if [ -z "$LUA" ]; then
  echo "no lua binary found; building Lua 5.1 from source into /tmp/lua51-build" >&2
  BUILD=/tmp/lua51-build
  mkdir -p "$BUILD"
  if [ ! -x "$BUILD/lua" ]; then
    ( cd "$BUILD" &&
      curl -sL -o lua.tgz "https://codeload.github.com/lua/lua/tar.gz/refs/tags/v5.1" &&
      tar xzf lua.tgz &&
      cd lua-5.1 &&
      gcc -O1 -std=gnu99 -DLUA_USE_POSIX -o ../lua \
        lua.c lapi.c lcode.c ldebug.c ldo.c ldump.c lfunc.c lgc.c llex.c \
        lmem.c lobject.c lopcodes.c lparser.c lstate.c lstring.c ltable.c \
        ltm.c lundump.c lvm.c lzio.c lauxlib.c lbaselib.c ldblib.c liolib.c \
        lmathlib.c loslib.c ltablib.c lstrlib.c loadlib.c linit.c -lm -ldl )
  fi
  LUA="$BUILD/lua"
fi

echo "compiler: $("$LUA" -v 2>&1)"
echo "file    : $FILE"

TMP=$(mktemp)
cat > "$TMP" <<'LUA'
local path = os.getenv("LUA_FILE")
local chunk, err = loadfile(path)
if not chunk then
  io.stderr:write("COMPILE FAILED\n" .. tostring(err) .. "\n")
  os.exit(1)
end
local code = string.dump(chunk)
io.write("compile   : OK\n")
io.write("bytecode  : ", #code, " bytes\n")
local again, err2 = (loadstring or load)(code)
if not again then
  io.stderr:write("ROUND-TRIP FAILED: " .. tostring(err2) .. "\n")
  os.exit(1)
end
io.write("round-trip: OK\n")
LUA

LUA_FILE="$FILE" "$LUA" "$TMP"
status=$?
rm -f "$TMP"
exit $status
