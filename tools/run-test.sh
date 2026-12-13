#!/bin/sh
# Run test for the decompilation.
#
# tools/compile-test.sh proves the file *compiles*.  This proves it also *runs*
# to completion: the decompiled runtime is emitted as real Lua, so executing it
# should walk the dispatcher and come back without a runtime error.  (It needs a
# Roblox host to do any work, so "runs" means "no nil-index / nil-call crash".)
#
# Usage: sh tools/run-test.sh [file.lua]

set -e

FILE=${1:-decompiled/Aonni.decompiled.lua}
LUA=${LUA:-}

if [ -z "$LUA" ]; then
  for c in lua5.1 lua5.4 lua luac5.1 luac; do
    if command -v "$c" >/dev/null 2>&1; then LUA=$(command -v "$c"); break; fi
  done
fi
if [ -z "$LUA" ]; then
  echo "no lua binary found; run tools/compile-test.sh first to build one" >&2
  exit 1
fi

TMP=$(mktemp)
cat > "$TMP" <<'LUA'
local path = os.getenv("LUA_FILE")
local chunk, err = loadfile(path)
if not chunk then
  io.stderr:write("LOAD FAILED\n" .. tostring(err) .. "\n")
  os.exit(1)
end
io.write("load      : OK\n")
-- the file must not touch any global at load time beyond defining its own
local ok, rerr = pcall(chunk)
if not ok then
  io.stderr:write("RUNTIME FAILED: " .. tostring(rerr) .. "\n")
  os.exit(1)
end
io.write("run       : OK (no nil-index / nil-call)\n")
LUA

LUA_FILE="$FILE" "$LUA" "$TMP"
status=$?
rm -f "$TMP"
exit $status
