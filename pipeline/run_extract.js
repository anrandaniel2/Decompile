// Run work/extract.lua under fengari (Lua 5.3 VM) and dump the returned payload.
const fs = require('fs');
const path = require('path');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');

const srcPath = process.argv[2] || path.join(__dirname, 'extract.lua');
const outPath = process.argv[3] || path.join(__dirname, 'payload.bin');
const src = fs.readFileSync(srcPath, 'utf8');

const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);

// getfenv() shim -> the globals table
lua.lua_pushcfunction(L, (LL) => {
  lua.lua_rawgeti(LL, lua.LUA_REGISTRYINDEX, lua.LUA_RIDX_GLOBALS);
  return 1;
});
lua.lua_setglobal(L, to_luastring('getfenv'));

// Lua 5.1 compatibility shims (script targets 5.1; fengari is 5.3)
const shim = `
math.ldexp = math.ldexp or function(x, e) return x * 2 ^ e end
math.frexp = math.frexp or function(x)
    if x == 0 then return 0, 0 end
    local sign = x < 0 and -1 or 1
    x = math.abs(x)
    local n = math.floor(math.log(x, 2)) + 1
    local m = x / 2 ^ n
    if m >= 1 then m = m / 2; n = n + 1 end
    return sign * m, n
end
math.mod = math.mod or function(a, b) return a % b end
math.log10 = math.log10 or function(x) return math.log(x, 10) end
unpack = unpack or table.unpack
table.getn = table.getn or function(t) return #t end
table.maxn = table.maxn or function(t)
    local m = 0
    for k in pairs(t) do if type(k) == 'number' and k > m then m = k end end
    return m
end
table.foreach = table.foreach or function(t, f) for k, v in pairs(t) do f(k, v) end return t end
table.foreachi = table.foreachi or function(t, f) for i = 1, #t do f(i, t[i]) end return t end
string.gfind = string.gfind or string.gmatch
loadstring = loadstring or load
setfenv = setfenv or function(fn, env) return fn end
getfenv = getfenv or function() return _G end
`;
const buf = to_luastring(shim + src);
let status = lauxlib.luaL_loadbuffer(L, buf, buf.length, to_luastring('@extract'));
if (status !== lua.LUA_OK) {
  console.error('LOAD ERROR:', to_jsstring(lua.lua_tostring(L, -1)));
  process.exit(1);
}
const t0 = Date.now();
status = lua.lua_pcall(L, 0, 1, 0);
const ms = Date.now() - t0;
if (status !== lua.LUA_OK) {
  console.error('RUN ERROR:', to_jsstring(lua.lua_tostring(L, -1)));
  process.exit(1);
}
console.log('ran in', ms, 'ms; result type:', to_jsstring(lua.lua_typename(L, lua.lua_type(L, -1))));

const t = lua.lua_type(L, -1);
if (t === lua.LUA_TSTRING) {
  const bytes = lua.lua_tolstring(L, -1, null);
  fs.writeFileSync(outPath, Buffer.from(bytes));
  console.log('wrote', outPath, bytes.length, 'bytes');
  console.log('head:', Buffer.from(bytes.slice(0, 48)).toString('latin1').replace(/[^\x20-\x7e]/g, '.'));
} else if (t === lua.LUA_TTABLE) {
  const stats = { nodes: 0, tables: 0, strings: 0, numbers: 0, functions: 0, nils: 0, other: 0 };
  function walk(idx, depth) {
    if (stats.nodes > 400000 || depth > 14) return { truncated: true };
    stats.nodes++;
    const ty = lua.lua_type(L, idx);
    if (ty === lua.LUA_TNUMBER) { stats.numbers++; return lua.lua_tonumber(L, idx); }
    if (ty === lua.LUA_TSTRING) {
      stats.strings++;
      const bytes = lua.lua_tolstring(L, idx, null);
      return { s: Buffer.from(bytes).toString('latin1') };
    }
    if (ty === lua.LUA_TFUNCTION) { stats.functions++; return '<fn>'; }
    if (ty === lua.LUA_TBOOLEAN) return lua.lua_toboolean(L, idx);
    if (ty === lua.LUA_TNIL) { stats.nils++; return null; }
    if (ty !== lua.LUA_TTABLE) { stats.other++; return '<' + lua.lua_typename(L, ty) + '>'; }
    stats.tables++;
    const abs = lua.lua_absindex(L, idx);
    const out = {};
    let n = 0;
    lua.lua_pushnil(L);
    while (lua.lua_next(L, abs) !== 0 && n < 60000) {
      n++;
      let key;
      const kt = lua.lua_type(L, -2);
      if (kt === lua.LUA_TNUMBER) key = String(lua.lua_tonumber(L, -2));
      else if (kt === lua.LUA_TSTRING) key = JSON.stringify(to_jsstring(lua.lua_tolstring(L, -2, null)));
      else { lua.lua_pop(L, 1); continue; }
      out[key] = walk(-1, depth + 1);
      lua.lua_pop(L, 1);
    }
    return out;
  }
  const json = walk(-1, 0);
  const outJson = outPath.replace(/\.[^.]+$/, '') + '.json';
  fs.writeFileSync(outJson, JSON.stringify(json));
  console.log('wrote', outJson, 'stats:', JSON.stringify(stats));
} else {
  console.log('non-string result:', lua.lua_typename(L, t));
}
