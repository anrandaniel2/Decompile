#!/usr/bin/env python3
"""
Generate a self-contained Luau trace harness and run it under the stock Luau
CLI, producing a `CONCAT <n> <len> <hex>` trace of the loader's string pool.

This is the oracle used by `tools/eidolon_deobfuscator.py --trace`.

The Luau CLI has no `io` library, so we inline the loader source into the
harness chunk and let the caller redirect stdout.
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile


HARNESS_PRELUDE = r"""
local G = _G
local realsetfenv = setfenv
local realloadstring = loadstring

local concatResults = {}

local env = setmetatable({}, {
	__index = function(_, k)
		if k == "_G" or k == "getgenv" then
			return env
		end
		return G[k]
	end,
	__newindex = function(t, k, v)
		rawset(t, k, v)
	end,
})

local function trap()
	return nil, "blocked by trace harness"
end

env.loadstring = trap
env.load = trap
env.getgenv = function() return env end
env.getfenv = function() return env end
env.setfenv = function(f, t)
	if type(f) == "function" then realsetfenv(f, t) end
	return f
end
env.table = setmetatable({}, { __index = table })
env.table.concat = function(t, sep)
	local result = table.concat(t, sep)
	if type(result) == "string" then
		concatResults[#concatResults + 1] = result
	end
	return result
end

local function hex(s)
	local parts = table.create(#s)
	for i = 1, #s do
		parts[i] = string.format("%02x", string.byte(s, i))
	end
	return table.concat(parts)
end

local SOURCE = [====[
"""

HARNESS_EPILOGUE = r"""
]====]

local chunk = assert(realloadstring(SOURCE, "loader"))
realsetfenv(chunk, env)
pcall(chunk)

print("STRINGS " .. #concatResults)
for i, value in ipairs(concatResults) do
	print(string.format("CONCAT %d %d %s", i, #value, hex(value)))
end
"""


def build_harness(source: str) -> str:
    if "]====]" in source:
        raise SystemExit("input contains the harness long-bracket delimiter")
    return HARNESS_PRELUDE + source + HARNESS_EPILOGUE


def find_luau(explicit: str | None) -> str:
    if explicit:
        return explicit
    for candidate in (shutil.which("luau"), "build/luau", "third_party/luau/luau", "luau"):
        if candidate and os.path.exists(candidate):
            return candidate
    raise SystemExit("luau CLI not found; pass --luau /path/to/luau")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("input", nargs="?", default="samples/input.luau")
    ap.add_argument("--luau", default=None, help="path to the Luau CLI binary")
    ap.add_argument("--output", default="out/runtime_trace.txt")
    args = ap.parse_args(argv)

    with open(args.input, "r", encoding="utf-8-sig") as fh:
        source = fh.read()

    harness = build_harness(source)
    luau = find_luau(args.luau)

    os.makedirs(os.path.dirname(args.output) or ".", exist_ok=True)
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, encoding="utf-8") as fh:
        fh.write(harness)
        harness_path = fh.name

    try:
        proc = subprocess.run(
            [luau, harness_path],
            capture_output=True,
            text=True,
            errors="replace",
            timeout=900,
        )
    finally:
        os.unlink(harness_path)

    lines = [ln for ln in proc.stdout.splitlines() if ln.startswith(("CONCAT ", "STRINGS "))]
    if not lines:
        print(proc.stdout[-2000:], file=sys.stderr)
        print(proc.stderr[-2000:], file=sys.stderr)
        raise SystemExit("harness produced no trace output")

    with open(args.output, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")

    print(lines[0] if lines[0].startswith("STRINGS") else f"wrote {args.output}")
    print(f"trace written to {args.output} ({len(lines)} lines)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
