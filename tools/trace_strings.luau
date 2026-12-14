--!nolint
-- tools/trace_strings.luau
--
-- Runs an Eidolon/pasteblox-style loader under the *stock* Luau REPL in a
-- sandboxed environment and dumps every `table.concat` result in hex.
--
-- Those results are the loader's own string pool after decoding, so they act
-- as a ground-truth oracle for `tools/eidolon_deobfuscator.py --trace`.
--
-- Usage:
--   luau tools/trace_strings.luau samples/input.luau > trace.txt
--
-- The loader is executed with a stub environment: `loadstring` is trapped so
-- the real payload never runs, `game`/`Instance`/etc. are inert proxies.

local G = _G
local realsetfenv = setfenv
local realloadstring = loadstring

local inputPath = (arg and arg[1]) or "samples/input.luau"

-- The Luau REPL has no `io` library, so the loader source is inlined by the
-- caller through a generated chunk (see tools/run_trace.py).
local SOURCE = __EIDOLON_SOURCE__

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

local function trap(chunk, name)
	-- Never let the payload's second stage run.
	return nil, "blocked by trace harness"
end

env.loadstring = trap
env.load = trap
env.getgenv = function()
	return env
end
env.getfenv = function()
	return env
end
env.setfenv = function(f, t)
	if type(f) == "function" then
		realsetfenv(f, t)
	end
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

local chunk = assert(realloadstring(SOURCE, "loader"))
realsetfenv(chunk, env)
pcall(chunk)

print("STRINGS " .. #concatResults)
for i, value in ipairs(concatResults) do
	print(string.format("CONCAT %d %d %s", i, #value, hex(value)))
end
