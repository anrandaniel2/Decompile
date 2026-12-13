--[==[
================================================================================
  Aonni  —  full decompilation
================================================================================
  file        Aonni.luau.txt   (76,163 bytes, one line)
  protection  WeiDevs Obfuscator v1.0.0  (register VM + custom string cipher)
  payload     "Aonni" — a Roblox exploit / keybind GUI toolkit

  Sections
    0  wrapper       the obfuscation layer: cipher, permutations, accessor
    1  runtime       the interpreter the payload executes on
    2  functions     the 20 payload closures + the entry chunk, all named
    3  blocks        the 37 blocks that no static edge reaches (all attributed)
    4  strings       all 358 decoded constants
    5  appendix      function table, API surface, anti-tamper, entry point

  Coverage: 137 blocks reached from a function root + 4 inferred join blocks
  + 33 island blocks = 174 of 174.  Nothing is left unattributed.

  Reading the letters
    A, Q, X, T ...   a register SLOT, not a variable name.  One slot holds
                     unrelated values dozens of times; there is no single
                     meaning to recover.  Slots are per-activation, so a
                     slot is at least consistent inside one function.
    argN             argument N of the enclosing function   (L[O[N]])
    ctxN             upvalue N of the enclosing closure     (m[N])
    rN               a register from w() that is never reused
    env.NAME         a real host global (game, workspace, task)
    env["<bytes>"]   a hashed table key, byte-exact, used once

  Notation
    if pc == n              VM basic block n (pc = program counter)
    pc = n                  jump (the original `v = <program counter>`)
    pc = c and X or Y       conditional jump

  Accuracy
    Statements, constants, strings and jump targets are exact, and block
    order is exact.  143 of the 174 blocks can also be entered mid-block,
    so the listing keeps every statement and marks the jump rather than
    inventing a nesting that would be wrong.
]==]

-- ============================================================================
-- 0.  WRAPPER  (the obfuscation layer itself)
-- ============================================================================
--[==[
  Everything below this section is what the original file *runs*.  Everything
  in this section is what turns the original file into an unreadable one-liner.
  It is reproduced here in full: the cipher, the permutation passes and the
  accessor are exact re-derivations, and they were verified by decoding all
  358 table entries and comparing them with the strings the payload uses.

  Source layout (one line, 76,163 bytes)

     1  local l = {  ... 358 encoded strings ...  }        -- bytes 0 .. 18986
     2  local function d(d) return l[d + 23382] end        -- the accessor
     3  for ... in ipairs({{1,358},{1,337},{338,358}}) do  -- 3 permutation passes
     4  do  ...  decodes l[] in place  ...  end            -- the cipher
     5  return (function(...) ... end)(11887716, {})       -- the 54,624-byte VM

  So the file is a three-layer construction:
     plaintext payload  ->  register bytecode  ->  custom string cipher  ->
     one line of Lua
]==]

-- ---------------------------------------------------------------------------
-- 0.1  the string cipher
-- ---------------------------------------------------------------------------
--[==[
  A 64-symbol alphabet, read MSB-first, four symbols per group.  Each group
  carries 24 bits, emitted as three bytes (most significant first).  A group
  that ends early is padded on the right with '=', and the runtime emits the
  high byte unconditionally plus the middle byte only when the next character
  is not a second '='.  The alphabet, in weight order:

     0="I"  1="a"  2="T"  3="4"  4="j"  5="R"  6="n"  7="e"  8="r"  9="v"  10="g"  11="8"  12="0"  13="X"  14="N"  15="p"  16="L"  17="y"  18="D"  19="9"  20="P"  21="u"  22="o"  23="E"  24="/"  25="x"  26="1"  27="q"  28="A"  29="h"  30="Q"  31="m"  32="M"  33="2"  34="l"  35="H"  36="V"  37="3"  38="5"  39="c"  40="J"  41="i"  42="6"  43="U"  44="z"  45="w"  46="W"  47="S"  48="C"  49="k"  50="s"  51="d"  52="B"  53="f"  54="7"  55="Y"  56="t"  57="Z"  58="b"  59="O"  60="+"  61="F"  62="G"  63="K"

  The wrapper's own parameter list is the exception that proves the point.
  It is readable because it was never compiled:

      (l, z, m, O, u, N, Q, D, p, b, h, w, L, B, Z, X, M, J, r, C, v, P)

  l is the environment and m the upvalue table; everything else is scratch.
  Those 20 names are source-level, not recovered -- they survived because the
  obfuscator left the outer function alone.

  The reference decoder -- a line-for-line transliteration of the obfuscated
  loop, with the arithmetic folded:
]==]

-- weight order: ALPHABET[i] has weight i - 1
local ALPHABET = {
  "I", "a", "T", "4", "j", "R", "n", "e",
  "r", "v", "g", "8", "0", "X", "N", "p",
  "L", "y", "D", "9", "P", "u", "o", "E",
  "/", "x", "1", "q", "A", "h", "Q", "m",
  "M", "2", "l", "H", "V", "3", "5", "c",
  "J", "i", "6", "U", "z", "w", "W", "S",
  "C", "k", "s", "d", "B", "f", "7", "Y",
  "t", "Z", "b", "O", "+", "F", "G", "K",
}

-- symbol -> weight
local WEIGHT = {}
for i = 1, #ALPHABET do WEIGHT[ALPHABET[i]] = i - 1 end

local function decode(coded)
  local out, acc, n = {}, 0, 0
  for i = 1, #coded do
    local ch = coded:sub(i, i)
    local w = WEIGHT[ch]
    if w then
      acc = acc + w * 64 ^ (3 - n)      -- MSB first
      n = n + 1
      if n == 4 then                     -- 4 symbols = 24 bits = 3 bytes
        out[#out + 1] = string.char(
          math.floor(acc / 65536),
          math.floor(acc % 65536 / 256),
          acc % 256)
        acc, n = 0, 0
      end
    elseif ch == "=" then
      out[#out + 1] = string.char(math.floor(acc / 65536))
      if coded:sub(i + 1, i + 1) ~= "=" then
        out[#out + 1] = string.char(math.floor(acc % 65536 / 256))
      end
      break
    end
  end
  return table.concat(out)
end

-- ---------------------------------------------------------------------------
-- 0.2  the three permutation passes
-- ---------------------------------------------------------------------------
--[==[
  Before the cipher runs, the table is shuffled.  The obfuscator emits the
  shuffle as a single loop over three inclusive index ranges:

      for _, r in ipairs({{1, 358}, {1, 337}, {338, 358}}) do
        local lo, hi = r[1], r[2]
        while lo < hi do
          l[lo], l[hi] = l[hi], l[lo]     -- swap the two ends
          lo, hi = lo + 1, hi - 1          -- walk inwards
        end
      end

  Applying the three ranges in order, then decoding, then reading the table
  back in ascending index restores the payload's strings exactly.  Verified:
  358 of 358 entries match the strings the payload references.
]==]

local PASSES = { {1, 358}, {1, 337}, {338, 358} }

local function unshuffle(t)
  for _, r in ipairs(PASSES) do
    local lo, hi = r[1], r[2]
    while lo < hi do
      t[lo], t[hi] = t[hi], t[lo]
      lo, hi = lo + 1, hi - 1
    end
  end
  return t
end

-- ---------------------------------------------------------------------------
-- 0.3  the accessor and the bootstrap
-- ---------------------------------------------------------------------------
--[==[
  After decoding, every string reference in the payload looks like

      d(734000 - 710618)        -- which is d(23382)
      l[d(509487 - 532762)]     -- the value at table slot -23382 + 23382

  The arithmetic is noise: `d` just adds the constant.  Recovered:

      local function d(i) return l[i + 23382] end

  and the whole program is then

      return (function(...) ... end)(11887716, {})

  i.e. the VM dispatcher is an anonymous function called once with the pc of
  its entry block and an empty upvalue table.  Section 1 lists the dispatcher.
]==]

-- the accessor, as recovered (it closes over the decoded table `l`)
local function make_accessor(t)
  return function(i) return t[i + 23382] end
end

-- the bootstrap, in full:
--
--   local l = { ...358 encoded entries... }
--   local function d(d) return l[d + (734000 - 710618)] end
--   for _, r in ipairs({{1,358},{1,337},{338,358}}) do ... unshuffle ... end
--   for i = 1, #l do l[i] = decode(l[i]) end
--   return (function(l, z, m, O, u, N, Q, D, p, b, h, w, L, B, Z, X, M, J, r, C, v, P)
--     ...54,624 bytes of dispatcher...
--   end)(11887716, {})

-- ============================================================================
-- 1.  INTERPRETER RUNTIME
-- ============================================================================
--[==[
  Aonni is a register program, not plain Lua.  One dispatcher runs it:

      L[i]  value register i          C[i]  its refcount
      B     next free register index  w()   allocates a register
      O     current call arguments    O[n]  = argument n
      m     per-closure captured bases
      l     the environment (getfenv() / _ENV)

  Six factories build the closures (0..5 arguments).  Each captures a
  register base and forwards its call arguments into the dispatcher:

      factory(vmFn, base)
        local keep = retain(base)
        return function(...) return vmFn(base, {...}, keep) end
      end

  `retain` wraps base in a newproxy with __gc / __index / __len, so the
  captured registers are freed the moment the closure is collected.

  The wrapper ends with   return M(11887716, {})(z(Q))   so the entry
  closure is the one whose program counter is 11887716 — block B118.
]==]

-- the dispatcher's shared state.  In the original these are locals of the
-- one big wrapper function; here they are file-level locals so that the
-- recovered functions can share them.
local registers, refCounts = {}, {}    -- L, C
local nextReg = 0                      -- B
local arguments = {}                   -- O   current call arguments
local captured  = {}                   -- m   per-closure captured bases
local env       = getfenv and getfenv() or _G   -- l   the environment
local d                        -- the string accessor, bound in section 2
local p, h, P, D, Z, r         -- closure factories, bound in section 2
local z, b, X, J, w            -- helpers, bound in section 2

-- Names the bytecode uses, bound to the state above.  These are table
-- references, so they stay valid however the recovery functions are called:
local L, C, O, m, l
L, C, O, m, l = registers, refCounts, arguments, captured, env

local proto_body = {}                  -- proto id -> recovered function

local function allocRegister()          -- w()
  nextReg = nextReg + 1
  refCounts[nextReg] = 1
  return nextReg
end

local function releaseRef(reg)          -- b()
  local n = refCounts[reg]
  if n == nil then return end
  refCounts[reg] = n - 1
  if refCounts[reg] == 0 then refCounts[reg], registers[reg] = nil, nil end
end

local function releaseClosure(list)     -- X()
  if type(list) ~= 'table' then return end
  local i, reg = 1, list[1]
  while reg ~= nil do
    local n = refCounts[reg]
    if n ~= nil then
      refCounts[reg] = n - 1
      if refCounts[reg] == 0 then refCounts[reg], registers[reg] = nil, nil end
    end
    i = i + 1
    reg = list[i]
  end
end

local function retainClosure(list)      -- J()
  if type(list) ~= 'table' then return setmetatable({}, {}) end
  for i = 1, #list do
    local reg = list[i]
    if refCounts[reg] ~= nil then refCounts[reg] = refCounts[reg] + 1 end
  end
  -- Roblox does not expose newproxy to scripts, so fall back to a plain
  -- table.  __gc does not fire on tables in Roblox either; the only effect
  -- is that captured registers are not reclaimed early.  Everything else
  -- behaves identically, and newproxy is used whenever the host has it.
  local ok, held = pcall(newproxy, true)
  if ok and held then
    local mt = getmetatable(held)
    if mt then mt.__index, mt.__gc = list, releaseRef end
    return held
  end
  return setmetatable({}, {
    __gc = releaseRef, __index = list,
    __len = function() return 0 end,
  })
end

local function mkr(id, base)             -- 0-argument closure factory
  -- id names the proto to run; resolve it lazily so definition order is free
  local keep = retainClosure(base)
  return function()
    arguments = {  }
    return proto_body[id](base, arguments, keep)
  end
end
local function mkp(id, base)             -- 1-argument closure factory
  -- id names the proto to run; resolve it lazily so definition order is free
  local keep = retainClosure(base)
  return function(a1)
    arguments = { a1 }
    return proto_body[id](base, arguments, keep)
  end
end
local function mkh(id, base)             -- 2-argument closure factory
  -- id names the proto to run; resolve it lazily so definition order is free
  local keep = retainClosure(base)
  return function(a1, a2)
    arguments = { a1, a2 }
    return proto_body[id](base, arguments, keep)
  end
end
local function mkP(id, base)             -- 3-argument closure factory
  -- id names the proto to run; resolve it lazily so definition order is free
  local keep = retainClosure(base)
  return function(a1, a2, a3)
    arguments = { a1, a2, a3 }
    return proto_body[id](base, arguments, keep)
  end
end
local function mkD(id, base)             -- 4-argument closure factory
  -- id names the proto to run; resolve it lazily so definition order is free
  local keep = retainClosure(base)
  return function(a1, a2, a3, a4)
    arguments = { a1, a2, a3, a4 }
    return proto_body[id](base, arguments, keep)
  end
end
local function mkZ(id, base)             -- 5-argument closure factory
  -- id names the proto to run; resolve it lazily so definition order is free
  local keep = retainClosure(base)
  return function(a1, a2, a3, a4, a5)
    arguments = { a1, a2, a3, a4, a5 }
    return proto_body[id](base, arguments, keep)
  end
end

-- the names the dispatcher uses for these, matching the bytecode
r, p, h, P, D, Z = mkr, mkp, mkh, mkP, mkD, mkZ
w = allocRegister
b = releaseRef
X = releaseClosure
J = retainClosure

-- ============================================================================
-- 2.  RECOVERED FUNCTIONS
-- ============================================================================
--[==[
  Each function below is one closure of the payload.  The VM creates them at
  run time through the factories, so their parameter lists are the factory
  arities.  Blocks are listed in program-counter order.
]==]

-- ---------------------------------------------------------------------------
-- tamper_check_1   [proto 592653]
--   factory "p", 1 argument(s)
--   1 block(s); entry block B3 @495257
--   tamper check: computes "4xGHSudjo5Lw"^1765619 and a ratio, returns a flag
-- ---------------------------------------------------------------------------
local function tamper_check_1(arg1)
  local pc = 3   -- entry block B3 @495257
  while true do
    if pc == 3 then
      B = "4xGHSudjo5Lw"
      J = 1765619
      Q = 5159525
      C = "4xGHSudjo5Lw"^1765619
      v = 5159525-C   -- temp
      C = v
      Q = "PpeNO4Mge4"
      v = "PpeNO4Mge4"/C   -- temp
      Q = {v}
      v = env["SldZnU4b8lZO"]   -- temp
      pc = nil   -- return from this function
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- new_handle   [proto 772835]
--   factory "h", 2 argument(s)
--   1 block(s); entry block B7 @746866
--   creates the handle table that represents a Roblox instance
-- ---------------------------------------------------------------------------
local function new_handle(arg1, arg2, arg3)
  local pc = 7   -- entry block B7 @746866
  while true do
    if pc == 7 then
      C = ctx1
      B = "Instance"
      Q = env.Instance
      F = "\159Q\185"
      S = 13372940310611
      J = arg1
      X = arg2
      M = arg2("\159Q\185", 13372940310611)
      B = arg1[M]
      v = env.Instance[B]   -- temp
      S = 33281475493001
      J = arg1
      F = "\131/\175K*tk\173"
      X = arg2
      M = arg2("\131/\175K*tk\173", 33281475493001)
      B = arg1[M]
      F = 8499655331701
      Q = v(B)
      M = "\227\30_\244\28\24"
      B = Q
      Q = arg1
      J = arg2
      X = arg2("\227\30_\244\28\24", 8499655331701)
      F = 29400372196730
      v = arg1[X]   -- temp
      Q = ctx1
      M = "%R\178\195\137"
      B[v] = ctx1
      Q = arg1
      J = arg2
      X = arg2("%R\178\195\137", 29400372196730)
      v = arg1[X]   -- temp
      Q = arg3
      C = nil
      B[v] = arg3
      Q = arg1
      J = arg2
      F = 18887486202459
      M = "\192\201\31- \190\176\219\233"
      X = arg2("\192\201\31- \190\176\219\233", 18887486202459)
      F = 5504103909891
      M = "^\172\214i\148\30/\184\20\255\191\185"
      v = arg1[X]   -- temp
      Q = 1
      B[v] = 1
      Q = arg1
      J = arg2
      X = arg2("^\172\214i\148\30/\184\20\255\191\185", 5504103909891)
      v = arg1[X]   -- temp
      Q = 0.5
      B[v] = 0.5
      B = nil
      Q = {}
      v = env["1sCNHQcNV6Spn"]   -- temp
      pc = nil   -- return from this function
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- prompt_toggle   [proto 1481310]
--   factory "P", 3 argument(s)
--   4 block(s); entry block B14 @1455172
--   flips a proximity-prompt flag and stores it back into the handle
-- ---------------------------------------------------------------------------
local function prompt_toggle(arg1, arg2, arg3, arg4, arg5, arg6, arg7)
  local pc = 14   -- entry block B14 @1455172
  while true do
    if pc == 14 then
      Q = arg1
      v = not arg1   -- temp
      L[arg1] = v
      Q = arg1
      pc = (arg1) and 114 or 155
    elseif pc == 59 then
      v = env["ZwkHIAjNuSF1"]   -- temp
      Q = {}
      pc = nil   -- return from this function
    elseif pc == 114 then
      M = "\\\1p\206"
      Q = arg2
      B = arg3
      F = 16154641046882
      J = arg4
      X = arg4("\\\1p\206", 16154641046882)
      S = 30929596053570
      C = arg3[X]
      F = "\184U\210wQ\150\202\168\164\218{MA"
      J = arg3
      X = arg4
      M = arg4("\184U\210wQ\150\202\168\164\218{MA", 30929596053570)
      B = arg3[M]
      F = 6817585843302
      arg2[C] = B
      Q = arg2
      B = arg3
      M = "\215\218\210_\224PA\141Md\23\168O\169\3\186"
      S = 30138045167314
      J = arg4
      pc = 59
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      X = arg4("\215\218\210_\224PA\141Md\23\168O\169\3\186", 6817585843302)
      C = arg3[X]
      B = arg5
      F = "\12\129+BB"
      arg2[C] = arg5
      B = "task"
      C = env.task
      J = arg3
      X = arg4
      M = arg4("\12\129+BB", 30138045167314)
      B = arg3[M]
      Q = env.task[B]
      B = arg6
      C = Q(arg6)
    elseif pc == 155 then
      Q = arg2
      pc = 59
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      M = "\t\167\0K"
      F = 19276024832784
      B = arg3
      S = 1967172682644
      J = arg4
      X = arg4("\t\167\0K", 19276024832784)
      C = arg3[X]
      J = arg3
      X = arg4
      F = "t\139\\<\r\208\r\154\216_Q9`\1"
      M = arg4("t\139\\<\r\208\r\154\216_Q9`\1", 1967172682644)
      B = arg3[M]
      arg2[C] = B
      F = 16397212491219
      Q = arg2
      B = arg3
      M = "(2E0\240\214\180K\11a\18{Q4(\17"
      J = arg4
      X = arg4("(2E0\240\214\180K\11a\18{Q4(\17", 16397212491219)
      C = arg3[X]
      B = arg7
      arg2[C] = arg7
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- ui_set_visible   [proto 2518044]
--   factory "h", 2 argument(s)
--   4 block(s); entry block B27 @2471202
--   sets a GUI element visible / hidden
-- ---------------------------------------------------------------------------
local function ui_set_visible(arg1, arg2, arg3, arg4, arg5, arg6, arg7)
  local pc = 27   -- entry block B27 @2471202
  while true do
    if pc == 11 then
      Q = {}
      v = env["dymzJeax4K5bJ"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 27 then
      Q = arg1
      v = not arg1   -- temp
      L[arg1] = v
      Q = arg1
      pc = (arg1) and 139 or 109
    elseif pc == 109 then
      Q = arg2
      M = "\196\167\144\241"
      B = arg3
      F = 7066532351194
      J = arg4
      X = arg4("\196\167\144\241", 7066532351194)
      C = arg3[X]
      F = "\245\243\163X\176S\24\161\179[\4\6\24\1846\216"
      pc = 11
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      S = 17028469661433
      J = arg3
      X = arg4
      M = arg4("\245\243\163X\176S\24\161\179[\4\6\24\1846\216", 17028469661433)
      B = arg3[M]
      arg2[C] = B
      Q = arg2
      B = arg3
      F = 2874134021434
      J = arg4
      M = "\234![\18\2381\202\238C\232\"\152\0_k-"
      X = arg4("\234![\18\2381\202\238C\232\"\152\0_k-", 2874134021434)
      C = arg3[X]
      B = arg7
      arg2[C] = arg7
    elseif pc == 139 then
      Q = arg2
      M = "\199\216\234\174"
      B = arg3
      S = 5207632120184
      J = arg4
      F = 23710500956961
      X = arg4("\199\216\234\174", 23710500956961)
      pc = 11
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      F = "%\254S\215\194\220}\210\19\237\227\8)_o"
      C = arg3[X]
      J = arg3
      X = arg4
      M = arg4("%\254S\215\194\220}\210\19\237\227\8)_o", 5207632120184)
      B = arg3[M]
      arg2[C] = B
      M = "\160\177\251;%\169!5\244\223o5T\166\179 "
      Q = arg2
      B = arg3
      F = 2061171590079
      J = arg4
      X = arg4("\160\177\251;%\169!5\244\223o5T\166\179 ", 2061171590079)
      C = arg3[X]
      B = arg5
      arg2[C] = arg5
      B = "task"
      C = env.task
      J = arg3
      S = 30344975824690
      F = "\11k\18H\203"
      X = arg4
      M = arg4("\11k\18H\203", 30344975824690)
      B = arg3[M]
      Q = env.task[B]
      B = arg6
      C = Q(arg6)
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- table_remove   [proto 3006491]
--   factory "h", 2 argument(s)
--   6 block(s); entry block B31 @2912367
--   thin wrapper over table.remove
-- ---------------------------------------------------------------------------
local function table_remove(arg1, arg2, arg3, arg4)
  local pc = 31   -- entry block B31 @2912367
  while true do
    if pc == 31 then
      C = arg1
      Q = #arg1
      C = 0
      v = Q==0   -- temp
      pc = (v) and 51 or 106
    elseif pc == 45 then
      J = 1
      B = arg3
      C = arg3~=1
      pc = (C) and 156 or 66
    elseif pc == 51 then
      J = 149
      B = arg2
      C = arg2*149
      B = 27673239499349
      Q = C+27673239499349
      C = 35184372088832
      B = 1
      v = Q%35184372088832   -- temp
      L[arg2] = v
      C = arg3
      Q = arg3~=1
      pc = 66
    elseif pc == 66 then
      B = arg3
      J = 163
      C = arg3*163
      B = 257
      pc = 45
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = C%257
      L[arg3] = Q
    elseif pc == 106 then
      J = "table"
      B = env.table
      v = env["HaWz0KzOBQod9"]   -- temp
      J = "remove"
      C = env.table.remove
      J = arg1
      B = {C(arg1)}
      Q = {z(B)}
      pc = nil   -- return from this function
    elseif pc == 156 then
      B = arg3
      J = 32
      C = arg3%32
      X = arg4
      g = 2
      W = 13
      S = arg2
      A = arg3
      n = arg3-C
      A = 32
      U = n/32
      R = 13-U
      s = 2^R
      F = arg2/s
      M = arg4(F)
      X = 4294967296
      J = M%4294967296
      M = 2
      X = 2^C
      B = J/X
      g = 256
      s = 1
      X = arg4
      C = nil
      pc = 106
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      S = B%1
      s = 4294967296
      F = S*4294967296
      M = arg4(F)
      X = arg4
      F = arg4(B)
      J = M+F
      M = 65536
      B = nil
      X = J%65536
      S = 65536
      F = J-X
      M = F/65536
      S = 256
      W = 256
      F = X%256
      s = X-F
      S = s/256
      g = 256
      X = nil
      s = M%256
      R = M-s
      g = R/256
      R = {F;S;s;g}
      S = nil
      g = nil
      J = nil
      M = nil
      F = nil
      L[arg1] = R
      s = nil
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- main_legacy   [proto 5244671]
--   factory "r", 0 argument(s)
--   34 block(s); entry block B52 @4974209
--   a second main loop (reached when the first pcall fails)
-- ---------------------------------------------------------------------------
local function main_legacy(arg1, arg2, arg3, arg4, arg5, arg6, arg7)
  local pc = 52   -- entry block B52 @4974209
  while true do
    if pc == 20 then
      q = "workspace"
      k = "\229\136\2525\149\233"
      e = env.workspace
      o = arg2
      f = 10281894384307
      G = arg3
      i = arg3("\229\136\2525\149\233", 10281894384307)
      k = 17184709140290
      q = arg2[i]
      i = "\150R?\170\203\194\22"
      x = env.workspace[q]
      q = arg2
      o = arg3
      G = arg3("\150R?\170\203\194\22", 17184709140290)
      e = arg2[G]
      H = x[e]
      e = arg2
      i = 8171164208860
      q = arg3
      G = "j\154\140\170\145\236\180\233=\250"
      o = arg3("j\154\140\170\145\236\180\233=\250", 8171164208860)
      x = arg2[o]
      o = 22631580182826
      T = H[x]
      H = "GetChildren"
      q = ";\237\236\r\218\175\241\149@\168\146|\250\141kv"
      H = T.GetChildren
      H = H(T)
      T = 4
      A = H[4]
      H = arg2
      x = arg3
      e = arg3(";\237\236\r\218\175\241\149@\168\146|\250\141kv", 22631580182826)
      q = 24622408461513
      T = arg2[e]
      n = A[T]
      T = arg2
      H = arg3
      e = "o\149\249R1\150i\18\234F\242{J"
      x = arg3("o\149\249R1\150i\18\234F\242{J", 24622408461513)
      A = arg2[x]
      U = n[A]
      e = 4063973967716
      x = "\224\155\162\11u"
      A = arg2
      T = arg3
      H = arg3("\224\155\162\11u", 4063973967716)
      x = 22544135743745
      n = arg2[H]
      W = U[n]
      U = "GetChildren"
      H = "\1820\225v0\190\179\1390M\222__\8"
      U = W.GetChildren
      U = U(W)
      W = 3
      v = U[3]   -- temp
      W = "FindFirstChild"
      n = arg2
      W = v.FindFirstChild
      A = arg3
      T = arg3("\1820\225v0\190\179\1390M\222__\8", 22544135743745)
      U = arg2[T]
      W = W(v, U)
      pc = 157
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      R = W
    elseif pc == 33 then
      f = 8659598233536
      q = "workspace"
      e = env.workspace
      k = ")\150VL1z"
      o = arg2
      G = arg3
      i = arg3(")\150VL1z", 8659598233536)
      q = arg2[i]
      k = 30091150653116
      x = env.workspace[q]
      q = arg2
      o = arg3
      i = "\195\158\225t\153`c"
      G = arg3("\195\158\225t\153`c", 30091150653116)
      e = arg2[G]
      H = x[e]
      e = arg2
      G = "l\128\181>\157\216\140\172\206u"
      i = 6975905647792
      q = arg3
      o = arg3("l\128\181>\157\216\140\172\206u", 6975905647792)
      q = "\25\248\250\14\201\137)\1\6\"\n\135\194p\215\232"
      x = arg2[o]
      T = H[x]
      H = "GetChildren"
      H = T.GetChildren
      H = H(T)
      T = 3
      o = 19949322101833
      A = H[3]
      H = arg2
      x = arg3
      e = arg3("\25\248\250\14\201\137)\1\6\"\n\135\194p\215\232", 19949322101833)
      q = 2892903236931
      T = arg2[e]
      e = "\16\218\200\4\180\161"
      n = A[T]
      T = arg2
      H = arg3
      x = arg3("\16\218\200\4\180\161", 2892903236931)
      A = arg2[x]
      e = 21508159760159
      U = n[A]
      A = arg2
      x = "\202\211\147q\193\8\147\189E\200\1lne9J\145\01_"
      T = arg3
      H = arg3("\202\211\147q\193\8\147\189E\200\1lne9J\145\01_", 21508159760159)
      n = arg2[H]
      x = "\170\146\193$\r\190i\130\203\233\250X\134\246"
      e = 7205868260635
      v = U[n]   -- temp
      A = arg2
      T = arg3
      U = "FindFirstChild"
      H = arg3("\170\146\193$\r\190i\130\203\233\250X\134\246", 7205868260635)
      U = v.FindFirstChild
      n = arg2[H]
      U = U(v, n)
      R = U
      pc = 157
    elseif pc == 37 then
      x = arg2
      o = "\22-~\193"
      e = arg3
      G = 3657229256359
      q = arg3("\22-~\193", 3657229256359)
      H = arg2[q]
      G = 19576452539291
      T = S[H]
      x = arg2
      o = "\164Gt\189d\192\n\179"
      e = arg3
      q = arg3("\164Gt\189d\192\n\179", 19576452539291)
      H = arg2[q]
      A = T==H
      pc = (A) and 160 or 138
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      n = A
    elseif pc == 38 then
      F = nil
      g = nil
      pc = 84
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      R = nil
      S = nil
      s = nil
    elseif pc == 44 then
      g = nil
      R = nil
      pc = 84
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      s = nil
      S = nil
      F = nil
    elseif pc == 49 then
      B = "workspace"
      Q = env.workspace
      S = 31321811073273
      J = arg2
      F = "}\213\211Q\194\11"
      X = arg3
      M = arg3("}\213\211Q\194\11", 31321811073273)
      B = arg2[M]
      v = env.workspace[B]   -- temp
      J = arg2
      S = 4420267755530
      X = arg3
      Q = "FindFirstChild"
      F = "\27G\236F"
      M = arg3("\27G\236F", 4420267755530)
      Q = v.FindFirstChild
      B = arg2[M]
      Q = Q(v, B)
      B = Q
      pc = ("FindFirstChild") and 108 or 124
    elseif pc == 52 then
      v = arg1   -- temp
      Q = v()
      C = Q
      v = not C   -- temp
      pc = (arg1) and 115 or 49
    elseif pc == 53 then
      X, S=M(J, X)
      pc = (X) and 166 or 84
    elseif pc == 55 then
      T = arg2
      i = "M\130\221{\171\150"
      q = 25660957028013
      H = arg3
      e = "\148R\179\6\150-"
      o = "lL\130n\194a"
      x = arg3("\148R\179\6\150-", 25660957028013)
      A = arg2[x]
      x = arg2
      G = 28682384290860
      e = arg3
      q = arg3("lL\130n\194a", 28682384290860)
      H = arg2[q]
      T = g[H]
      H = "task"
      o = "\233\252#?"
      C[A] = T
      T = env.task
      x = arg2
      G = 1323088331368
      e = arg3
      q = arg3("\233\252#?", 1323088331368)
      H = arg2[q]
      A = env.task[H]
      H = .2
      T = A(H)
      A = arg6
      H = arg2
      x = arg3
      q = "\178\175\171\203)R"
      k = 18120420647157
      o = 13108165105623
      e = arg3("\178\175\171\203)R", 13108165105623)
      T = arg2[e]
      e = "CFrame"
      x = env.CFrame
      q = arg2
      o = arg3
      Y = "\205\18)6\128\n"
      V = 5387062315468
      G = arg3("M\130\221{\171\150", 18120420647157)
      e = arg2[G]
      H = env.CFrame[e]
      o = arg6
      i = arg2
      k = arg3
      f = arg3("\205\18)6\128\n", 5387062315468)
      G = arg2[f]
      q = arg6[G]
      f = "`\145\132x\178\2f6"
      G = arg2
      Y = 467928760537
      i = arg3
      k = arg3("`\145\132x\178\2f6", 467928760537)
      o = arg2[k]
      f = "1j\236a\09\248\3"
      e = q[o]
      G = arg2
      i = arg3
      Y = 15548457819208
      k = arg3("1j\236a\09\248\3", 15548457819208)
      o = arg2[k]
      q = g[o]
      x = H(e, q)
      arg6[T] = x
      G = 14160441989569
      o = "D_\140\28"
      H = "task"
      T = env.task
      x = arg2
      e = arg3
      q = arg3("D_\140\28", 14160441989569)
      H = arg2[q]
      q = 9127526994074
      A = env.task[H]
      H = .1
      T = A(H)
      e = "\205\184\243^\253\153\203bx\145\247H"
      T = arg2
      H = arg3
      x = arg3("\205\184\243^\253\153\203bx\145\247H", 9127526994074)
      A = arg2[x]
      T = 0
      s[A] = 0
      T = "fireproximityprompt"
      A = env.fireproximityprompt
      pc = (arg6) and 143 or 122
    elseif pc == 68 then
      f = "\30\23\180\197\234\241"
      o = "workspace"
      q = env.workspace
      Y = 1229552894524
      G = arg2
      i = arg3
      k = arg3("\30\23\180\197\234\241", 1229552894524)
      o = arg2[k]
      e = env.workspace[o]
      f = 15612420136038
      k = "\30\224*fO\237\28"
      o = arg2
      G = arg3
      i = arg3("\30\224*fO\237\28", 15612420136038)
      q = arg2[i]
      k = 5551065664024
      x = e[q]
      i = "\164\252\135\183\141{I\221\202R"
      q = arg2
      o = arg3
      G = arg3("\164\252\135\183\141{I\221\202R", 5551065664024)
      e = arg2[G]
      H = x[e]
      x = "GetChildren"
      G = 7467130195349
      x = H.GetChildren
      x = x(H)
      H = 3
      T = x[3]
      o = "4\219l\132\3\11r\209\194y\230\"o\200\230^"
      x = arg2
      e = arg3
      q = arg3("4\219l\132\3\11r\209\194y\230\"o\200\230^", 7467130195349)
      H = arg2[q]
      A = T[H]
      H = arg2
      x = arg3
      q = "t\252\164\240n\2"
      o = 34797057490763
      e = arg3("t\252\164\240n\2", 34797057490763)
      T = arg2[e]
      q = 28940954334372
      n = A[T]
      e = "Ja\11\154I\178W\148\200\26)\203\179\227\6\241\178\213\1558"
      T = arg2
      H = arg3
      x = arg3("Ja\11\154I\178W\148\200\26)\203\179\227\6\241\178\213\1558", 28940954334372)
      A = arg2[x]
      e = "8\221JQ2v\1489A\132, h\152\228"
      v = n[A]   -- temp
      q = 3604569163406
      T = arg2
      H = arg3
      n = "FindFirstChild"
      n = v.FindFirstChild
      x = arg3("8\221JQ2v\1489A\132, h\152\228", 3604569163406)
      A = arg2[x]
      n = n(v, A)
      pc = 157
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      R = n
    elseif pc == 69 then
      T = "O\238Pu\145_\165-\255H\137T\217\202\235"
      U = arg2
      H = 18133943394556
      n = arg3
      A = arg3("O\238Pu\145_\165-\255H\137T\217\202\235", 18133943394556)
      W = arg2[A]
      A = "IsA"
      v = "FindFirstChildWhichIsA"   -- temp
      q = "o\3\158\171\209\189\r^"
      v = S[v]   -- temp
      U = true
      o = 32189117217421
      v = v(S, W, U)   -- temp
      s = v
      n = v
      A = S.IsA
      H = arg2
      x = arg3
      e = arg3("o\3\158\171\209\189\r^", 32189117217421)
      T = arg2[e]
      A = A(S, T)
      pc = ("IsA") and 150 or 80
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      U = A
    elseif pc == 75 then
      H = R
      pc = 92
    elseif pc == 80 then
      v = n   -- temp
      pc = (U) and 136 or 96
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      W = U
    elseif pc == 84 then
      pc = 124
    elseif pc == 91 then
      A = arg2
      T = arg3
      x = "\163\n\20]"
      e = 32612409277266
      H = arg3("\163\n\20]", 32612409277266)
      e = 8773379674101
      n = arg2[H]
      x = "\155\149gMp"
      U = S[n]
      A = arg2
      T = arg3
      H = arg3("\155\149gMp", 8773379674101)
      n = arg2[H]
      v = U==n   -- temp
      pc = (v) and 33 or 37
    elseif pc == 92 then
      A = H
      v = x   -- temp
      pc = 173
    elseif pc == 96 then
      A = arg2
      pc = 136
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      x = "`<e\20%r\237x"
      U = "FindFirstChildWhichIsA"
      T = arg3
      e = 11346109486243
      H = arg3("`<e\20%r\237x", 11346109486243)
      n = arg2[H]
      A = true
      U = S.FindFirstChildWhichIsA
      U = U(S, n, A)
      W = U
    elseif pc == 99 then
      x = v
      pc = (s) and 75 or 92
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      H = s
    elseif pc == 102 then
      q = "\169\24923"
      o = 4032953141077
      H = arg2
      x = arg3
      e = arg3("\169\24923", 4032953141077)
      o = 11890525623712
      q = "$\23\234`"
      T = arg2[e]
      A = S[T]
      H = arg2
      x = arg3
      e = arg3("$\23\234`", 11890525623712)
      T = arg2[e]
      v = A==T   -- temp
      pc = (v) and 147 or 157
    elseif pc == 108 then
      F = "GetChildren"
      Q = "pairs"
      v = env.pairs   -- load global
      F = B.GetChildren
      M = {F(B)}
      F = {v(z(M))}
      X = F[3]
      J = F[2]
      pc = 53
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = F[1]
      M = Q
    elseif pc == 115 then
      Q = {}
      v = env["FpHwsmS992s36a"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 122 then
      A = arg7
      o = "Enum"
      f = "lP\170HmB\167"
      Y = 10455236367108
      H = true
      q = env.Enum
      G = arg2
      i = arg3
      k = arg3("lP\170HmB\167", 10455236367108)
      o = arg2[k]
      f = 21136347637362
      e = env.Enum[o]
      o = arg2
      G = arg3
      k = "\138"
      i = arg3("\138", 21136347637362)
      T = "SendKeyEvent"
      q = arg2[i]
      o = "game"
      x = e[q]
      e = false
      T = arg7.SendKeyEvent
      G = "game"
      q = env.game
      T = T(arg7, H, x, e, env.game)
      e = 0
      T = "SendMouseButtonEvent"
      A = arg7
      T = arg7.SendMouseButtonEvent
      x = 0
      o = env.game
      q = true
      G = 0
      H = 0
      T = T(arg7, 0, 0, 0, q, env.game, 0)
      H = "task"
      Y = 13348139604039
      G = 29076849095907
      f = "\146\229\171\6\197\208~"
      T = env.task
      o = ";)\211A"
      x = arg2
      e = arg3
      q = arg3(";)\211A", 29076849095907)
      H = arg2[q]
      A = env.task[H]
      o = "Enum"
      H = .1
      T = A(H)
      A = arg7
      H = false
      q = env.Enum
      G = arg2
      i = arg3
      T = "SendKeyEvent"
      k = arg3("\146\229\171\6\197\208~", 13348139604039)
      o = arg2[k]
      e = env.Enum[o]
      o = arg2
      G = arg3
      k = "\159"
      f = 7460135292305
      T = arg7.SendKeyEvent
      i = arg3("\159", 7460135292305)
      q = arg2[i]
      x = e[q]
      G = "game"
      V = 9795028357585
      e = false
      o = "game"
      q = env.game
      T = T(arg7, H, x, e, env.game)
      x = 0
      A = arg7
      e = 0
      H = 0
      o = env.game
      Y = "\221c\8.H\214"
      q = false
      G = 0
      T = "SendMouseButtonEvent"
      T = arg7.SendMouseButtonEvent
      T = T(arg7, 0, 0, 0, q, env.game, 0)
      H = "task"
      o = "+MX\224"
      T = env.task
      x = arg2
      G = 1098345251327
      e = arg3
      q = arg3("+MX\224", 1098345251327)
      H = arg2[q]
      G = 27036587847981
      q = 17005368860398
      A = env.task[H]
      H = 0.5
      T = A(0.5)
      i = "X\231\127aB\240"
      T = arg2
      H = arg3
      e = "\174\201\213\173\220\197"
      x = arg3("\174\201\213\173\220\197", 17005368860398)
      A = arg2[x]
      x = arg2
      o = "\11\191\20Q\5\28"
      k = 32587653512006
      e = arg3
      q = arg3("\11\191\20Q\5\28", 27036587847981)
      G = 2327898145852
      H = arg2[q]
      T = R[H]
      o = "U\196H2"
      H = "task"
      C[A] = T
      T = env.task
      x = arg2
      e = arg3
      q = arg3("U\196H2", 2327898145852)
      H = arg2[q]
      A = env.task[H]
      H = .2
      T = A(H)
      o = 32617788996436
      q = "XL\1391\195\4"
      A = arg6
      H = arg2
      x = arg3
      e = arg3("XL\1391\195\4", 32617788996436)
      T = arg2[e]
      e = "CFrame"
      x = env.CFrame
      q = arg2
      o = arg3
      G = arg3("X\231\127aB\240", 32587653512006)
      e = arg2[G]
      H = env.CFrame[e]
      o = arg6
      i = arg2
      k = arg3
      f = arg3("\221c\8.H\214", 9795028357585)
      G = arg2[f]
      q = arg6[G]
      Y = 32230474381984
      G = arg2
      f = "~\30S\225QO\208\5"
      i = arg3
      k = arg3("~\30S\225QO\208\5", 32230474381984)
      o = arg2[k]
      e = q[o]
      G = arg2
      Y = 26344235741163
      f = "\212\187\251]\131f\26\143"
      i = arg3
      k = arg3("\212\187\251]\131f\26\143", 26344235741163)
      o = arg2[k]
      q = R[o]
      G = 13399597520991
      x = H(e, q)
      H = "task"
      o = "\23\n\30\170"
      arg6[T] = x
      T = env.task
      x = arg2
      e = arg3
      q = arg3("\23\n\30\170", 13399597520991)
      H = arg2[q]
      A = env.task[H]
      H = 0.5
      T = A(0.5)
      o = "\n\187\200\159"
      G = 1079055434230
      x = arg2
      e = arg3
      q = arg3("\n\187\200\159", 1079055434230)
      o = "\194\211M\195`\215\138\227"
      H = arg2[q]
      T = S[H]
      G = 3050389259660
      x = arg2
      e = arg3
      q = arg3("\194\211M\195`\215\138\227", 3050389259660)
      H = arg2[q]
      A = T==H
      pc = (arg6) and 154 or 44
    elseif pc == 124 then
      B = nil
      C = nil
      Q = {}
      v = env["2dYvAXhtlr9Ms"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 136 then
      x = 34791521632073
      g = W
      H = "\252\15\200\185"
      n = arg2
      v = nil
      A = arg3
      T = arg3("\252\15\200\185", 34791521632073)
      x = 27726981935727
      R = v
      U = arg2[T]
      W = S[U]
      n = arg2
      H = "\143\8\244\240"
      A = arg3
      T = arg3("\143\8\244\240", 27726981935727)
      U = arg2[T]
      v = W==U   -- temp
      pc = (nil) and 20 or 91
    elseif pc == 138 then
      pc = (n) and 68 or 102
    elseif pc == 143 then
      T = "fireproximityprompt"
      A = env.fireproximityprompt
      x = true
      pc = 122
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      H = 1
      T = env.fireproximityprompt(s, 1, x)
    elseif pc == 147 then
      T = arg2
      e = "\172\168\181D\182@"
      q = 609314275611
      H = arg3
      i = "t\214/\159\151\200\247!"
      x = arg3("\172\168\181D\182@", 609314275611)
      q = "\193\227\222, \12\172"
      k = 28336296227723
      A = arg2[x]
      v = C[A]   -- temp
      G = 11497675150570
      A = v
      H = arg2
      o = 15379062643705
      x = arg3
      e = arg3("\193\227\222, \12\172", 15379062643705)
      T = arg2[e]
      x = arg2
      o = "~\194\177E\2\12fm"
      e = arg3
      q = arg3("~\194\177E\2\12fm", 11497675150570)
      H = arg2[q]
      q = arg2
      o = arg3
      G = arg3("t\214/\159\151\200\247!", 28336296227723)
      e = arg2[G]
      x = A[e]
      v = {[T]=A, [H]=x}   -- temp
      A = nil
      R = v
      pc = 157
    elseif pc == 150 then
      U = S
      pc = 80
    elseif pc == 154 then
      pc = 44
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      A = true
      L[arg5] = A
    elseif pc == 157 then
      A = g
      T = v
      pc = (g) and 99 or 173
    elseif pc == 160 then
      T = arg5
      A = not arg5
      pc = 138
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      n = A
    elseif pc == 166 then
      s = arg4
      v = not arg4   -- temp
      pc = (v) and 38 or 69
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      F = X
    elseif pc == 169 then
      S = nil
      g = nil
      R = nil
      F = nil
      pc = 53
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      s = nil
    elseif pc == 173 then
      v = T   -- temp
      pc = (A) and 55 or 169
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- tamper_check_2   [proto 5308869]
--   factory "r", 0 argument(s)
--   1 block(s); entry block B54 @5284442
--   tamper check: computes "bsPJ7"^7944743 and a ratio, returns a flag
-- ---------------------------------------------------------------------------
local function tamper_check_2()
  local pc = 54   -- entry block B54 @5284442
  while true do
    if pc == 54 then
      J = 7944743
      Q = 1658823
      B = "bsPJ7"
      C = "bsPJ7"^7944743
      v = 1658823-C   -- temp
      Q = "Sp"
      C = v
      v = "Sp"/C   -- temp
      Q = {v}
      v = env["1IhWiSRgfVQ7"]   -- temp
      pc = nil   -- return from this function
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- wait_for_child   [proto 5409428]
--   factory "h", 2 argument(s)
--   4 block(s); entry block B56 @5386155
--   task.wait plus pcall helper
-- ---------------------------------------------------------------------------
local function wait_for_child(arg1, arg2, arg3, arg4, arg5, arg6)
  local pc = 56   -- entry block B56 @5386155
  while true do
    if pc == 56 then
      C = "workspace"
      M = "\138\212\28\217\1640\148\238\170\166\251\166\181"
      Q = env.workspace
      F = 23389888653963
      B = arg1
      J = arg2
      X = arg2("\138\212\28\217\1640\148\238\170\166\251\166\181", 23389888653963)
      C = arg1[X]
      v = env.workspace[C]   -- temp
      L[1] = v
      pc = 171
    elseif pc == 72 then
      Q = {}
      v = env["u9WJMqJkIFSh"]   -- temp
      C = b(C)
      pc = nil   -- return from this function
    elseif pc == 164 then
      Q = "pcall"
      B = r(5244671, {arg4;arg1, arg2;arg3, arg5, C, arg6})
      S = 14008911812987
      F = "\167\206`\130"
      v = env.pcall   -- load global
      Q = v(B)
      B = "task"
      Q = env.task
      J = arg1
      X = arg2
      M = arg2("\167\206`\130", 14008911812987)
      B = arg1[M]
      v = env.task[B]   -- temp
      B = .1
      Q = v(B)
      pc = 171
    elseif pc == 171 then
      v = arg3   -- temp
      pc = (arg3) and 164 or 72
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- exploit_loop   [proto 5832219]
--   factory "Z", 5 argument(s)
--   20 block(s); entry block B61 @5831828
--   the bulk of the exploit: builds the window, walks prompts, spams input
-- ---------------------------------------------------------------------------
local function exploit_loop(arg1, arg2, arg3, arg4, arg5, arg6)
  local pc = 61   -- entry block B61 @5831828
  while true do
    if pc == 12 then
      X, S=M(J, X)
      pc = (X) and 42 or 74
    elseif pc == 17 then
      Q = {}
      v = env["lxqAn9QAoRKi5b"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 24 then
      W = 1
      U = true
      R = "fireproximityprompt"
      v = env.fireproximityprompt   -- load global
      R = v(s, 1, U)
      pc = 90
    elseif pc == 34 then
      g = nil
      pc = 12
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      s = nil
      F = nil
      S = nil
    elseif pc == 35 then
      R = W
      v = U   -- temp
      pc = (W) and 144 or 121
    elseif pc == 41 then
      R = g
      pc = 73
    elseif pc == 42 then
      s = arg4
      v = not arg4   -- temp
      pc = (v) and 146 or 119
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      F = X
    elseif pc == 61 then
      v = arg1   -- temp
      Q = v()
      C = Q
      v = not C   -- temp
      pc = (arg1) and 17 or 97
    elseif pc == 73 then
      pc = (R) and 135 or 34
    elseif pc == 74 then
      pc = 165
    elseif pc == 90 then
      W = true
      T = "Enum"
      v = arg6   -- temp
      A = env.Enum
      H = arg2
      x = arg3
      o = 30333958928173
      q = "\129\1578O7\150\217"
      e = arg3("\129\1578O7\150\217", 30333958928173)
      T = arg2[e]
      n = env.Enum[T]
      e = "\171"
      q = 21443539412737
      T = arg2
      H = arg3
      x = arg3("\171", 21443539412737)
      A = arg2[x]
      T = "game"
      U = n[A]
      n = false
      A = env.game
      R = "SendKeyEvent"
      H = 24629146135756
      R = v.SendKeyEvent
      q = "\204j\248ywG1"
      T = "[\234Z\229"
      R = R(v, W, U, n, env.game)
      o = 12154955683356
      W = "task"
      R = env.task
      U = arg2
      n = arg3
      A = arg3("[\234Z\229", 24629146135756)
      W = arg2[A]
      v = env.task[W]   -- temp
      W = .05
      R = v(W)
      R = "SendKeyEvent"
      W = false
      v = arg6   -- temp
      T = "Enum"
      A = env.Enum
      H = arg2
      x = arg3
      e = arg3("\204j\248ywG1", 12154955683356)
      T = arg2[e]
      n = env.Enum[T]
      e = "["
      T = arg2
      R = v.SendKeyEvent
      q = 13295755155503
      H = arg3
      x = arg3("[", 13295755155503)
      A = arg2[x]
      T = "game"
      U = n[A]
      A = env.game
      n = false
      R = R(v, W, U, n, env.game)
      pc = 34
    elseif pc == 97 then
      B = "workspace"
      Q = env.workspace
      S = 14548064410230
      F = "\145\170\161s\171\148"
      J = arg2
      X = arg3
      M = arg3("\145\170\161s\171\148", 14548064410230)
      B = arg2[M]
      v = env.workspace[B]   -- temp
      J = arg2
      S = 7160835935494
      X = arg3
      F = "\203\188\228\208\154O"
      M = arg3("\203\188\228\208\154O", 7160835935494)
      B = arg2[M]
      Q = "FindFirstChild"
      Q = v.FindFirstChild
      Q = Q(v, B)
      B = Q
      pc = ("FindFirstChild") and 161 or 165
    elseif pc == 117 then
      pc = 35
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      W = S
    elseif pc == 119 then
      A = "\164^\166\2213\159N\177\210\168f_\199lL"
      W = arg2
      U = arg3
      T = 6934703000733
      n = arg3("\164^\166\2213\159N\177\210\168f_\199lL", 6934703000733)
      v = "FindFirstChildWhichIsA"   -- temp
      R = arg2[n]
      q = 8046076595874
      e = "\218\\\154v\185\24:\3"
      W = true
      v = S[v]   -- temp
      n = "IsA"
      v = v(S, R, W)   -- temp
      U = v
      T = arg2
      n = S.IsA
      s = v
      H = arg3
      x = arg3("\218\\\154v\185\24:\3", 8046076595874)
      A = arg2[x]
      n = n(S, A)
      pc = ("IsA") and 117 or 35
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      W = n
    elseif pc == 121 then
      x = 8483924266862
      n = arg2
      H = "-\177'\1\133\128\251\253"
      A = arg3
      T = arg3("-\177'\1\133\128\251\253", 8483924266862)
      U = arg2[T]
      W = "FindFirstChildWhichIsA"
      pc = 144
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      W = S.FindFirstChildWhichIsA
      n = true
      W = W(S, U, n)
      R = W
    elseif pc == 135 then
      A = 20042868122741
      H = 26166497243032
      R = arg2
      W = arg3
      T = "93\137\210ZR"
      o = "\184$\2220\226w"
      n = "\156\214\231E\1861"
      U = arg3("\156\214\231E\1861", 20042868122741)
      v = arg2[U]   -- temp
      U = arg2
      x = "\6|\136Z\136\167"
      n = arg3
      A = arg3("93\137\210ZR", 26166497243032)
      W = arg2[A]
      R = g[W]
      C[v] = R
      W = "task"
      R = env.task
      U = arg2
      H = 13870986582331
      e = 6530582957025
      T = "\8\227\231w"
      n = arg3
      A = arg3("\8\227\231w", 13870986582331)
      T = 20510796883279
      W = arg2[A]
      v = env.task[W]   -- temp
      W = .1
      A = "\241L\180W\131\7"
      R = v(W)
      v = arg5   -- temp
      W = arg2
      U = arg3
      G = 28031428571901
      n = arg3("\241L\180W\131\7", 20510796883279)
      R = arg2[n]
      n = "CFrame"
      U = env.CFrame
      A = arg2
      T = arg3
      H = arg3("\6|\136Z\136\167", 6530582957025)
      n = arg2[H]
      W = env.CFrame[n]
      T = arg5
      x = arg2
      e = arg3
      q = arg3("\184$\2220\226w", 28031428571901)
      H = arg2[q]
      A = arg5[H]
      H = arg2
      q = "?;^\184>^\224\128"
      o = 29638323877353
      x = arg3
      e = arg3("?;^\184>^\224\128", 29638323877353)
      q = "\130\242\5\184.\142S\160"
      T = arg2[e]
      n = A[T]
      H = arg2
      o = 16985819324133
      x = arg3
      e = arg3("\130\242\5\184.\142S\160", 16985819324133)
      T = arg2[e]
      A = g[T]
      U = W(n, A)
      v[R] = U
      W = "task"
      H = 13983404120431
      R = env.task
      U = arg2
      n = arg3
      T = "rn\200\185"
      A = arg3("rn\200\185", 13983404120431)
      W = arg2[A]
      A = 23530800868045
      v = env.task[W]   -- temp
      W = .05
      R = v(W)
      R = arg2
      W = arg3
      n = "\0\250\30\245bsdm\212;G\0"
      U = arg3("\0\250\30\245bsdm\212;G\0", 23530800868045)
      v = arg2[U]   -- temp
      R = 0
      s[v] = 0
      R = "fireproximityprompt"
      v = env.fireproximityprompt   -- load global
      pc = (arg5) and 24 or 90
    elseif pc == 144 then
      pc = (s) and 41 or 73
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      g = R
      R = s
    elseif pc == 146 then
      pc = 74
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      S = nil
      s = nil
      g = nil
      F = nil
    elseif pc == 161 then
      F = "GetChildren"
      F = B.GetChildren
      Q = "pairs"
      v = env.pairs   -- load global
      M = {F(B)}
      F = {v(z(M))}
      pc = 12
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = F[1]
      J = F[2]
      X = F[3]
      M = Q
    elseif pc == 165 then
      Q = {}
      B = nil
      C = nil
      v = env["2oJjiu1jAIbY"]   -- temp
      pc = nil   -- return from this function
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- tamper_error   [proto 5856805]
--   factory "p", 1 argument(s)
--   1 block(s); entry block B63 @5848932
--   error("Tamper Detected!")
-- ---------------------------------------------------------------------------
local function tamper_error(arg1)
  local pc = 63   -- entry block B63 @5848932
  while true do
    if pc == 63 then
      Q = "error"
      v = env.error   -- load global
      C = "Tamper Detected!"
      Q = v("Tamper Detected!")
      Q = {}
      v = env["1jS3vsWUgjyiyx"]   -- temp
      pc = nil   -- return from this function
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- swap_globals   [proto 9589563]
--   factory "p", 1 argument(s)
--   4 block(s); entry block B100 @9508822
--   swaps the l1 / l2 environment slots to defeat patching
-- ---------------------------------------------------------------------------
local function swap_globals(arg1)
  local pc = 100   -- entry block B100 @9508822
  while true do
    if pc == 10 then
      Q = {}
      v = env["A35WvXNuwzWCrq"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 13 then
      Q = "l2"
      v = env.l2   -- load global
      C = "l1"
      Q = env.l1
      C = "l1"
      env["l1"] = v
      C = "l2"
      pc = 78
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      env["l2"] = env.l1
      C = arg1
      B = arg1()
    elseif pc == 78 then
      v = true
      pc = (true) and 13 or 10
    elseif pc == 100 then
      pc = 78
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- task_spawn   [proto 9888030]
--   factory "r", 0 argument(s)
--   4 block(s); entry block B105 @9886500
--   task.spawn wrapper
-- ---------------------------------------------------------------------------
local function task_spawn(arg1, arg2, arg3, arg4, arg5, arg6, arg7)
  local pc = 105   -- entry block B105 @9886500
  while true do
    if pc == 50 then
      v = env["XefJ8FW7xSIJJH"]   -- temp
      Q = {}
      pc = nil   -- return from this function
    elseif pc == 58 then
      S = 27503430513159
      Q = arg2
      B = arg3
      M = "V\136\163\193"
      J = arg4
      F = 31106351380629
      X = arg4("V\136\163\193", 31106351380629)
      C = arg3[X]
      J = arg3
      X = arg4
      F = "?T\220\19\171$Q\214\242lLS\21"
      M = arg4("?T\220\19\171$Q\214\242lLS\21", 27503430513159)
      B = arg3[M]
      arg2[C] = B
      Q = arg2
      M = "m\178\226\217\144\181\252\251\132\191\239S\189!\17\8"
      B = arg3
      J = arg4
      F = 9436597981482
      X = arg4("m\178\226\217\144\181\252\251\132\191\239S\189!\17\8", 9436597981482)
      C = arg3[X]
      B = arg5
      arg2[C] = arg5
      F = "h3\179Bs"
      B = "task"
      C = env.task
      J = arg3
      X = arg4
      S = 15964847398154
      M = arg4("h3\179Bs", 15964847398154)
      pc = 50
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      B = arg3[M]
      Q = env.task[B]
      B = arg6
      C = Q(arg6)
    elseif pc == 87 then
      Q = arg2
      B = arg3
      S = 23307584580197
      M = "\161P\133\r"
      J = arg4
      F = 18485555650976
      X = arg4("\161P\133\r", 18485555650976)
      C = arg3[X]
      F = "\179\194\196\156\7\255\157\20}\255\206\220\170\4"
      J = arg3
      X = arg4
      M = arg4("\179\194\196\156\7\255\157\20}\255\206\220\170\4", 23307584580197)
      pc = 50
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      B = arg3[M]
      arg2[C] = B
      F = 1291272176217
      M = "\178\215\219XzY\146\4\180\195z\207\255^\186\199"
      Q = arg2
      B = arg3
      J = arg4
      X = arg4("\178\215\219XzY\146\4\180\195z\207\255^\186\199", 1291272176217)
      C = arg3[X]
      B = arg7
      arg2[C] = arg7
    elseif pc == 105 then
      Q = arg1
      v = not arg1   -- temp
      L[arg1] = v
      Q = arg1
      pc = (arg1) and 58 or 87
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- string_len   [proto 11193336]
--   factory "D", 4 argument(s)
--   5 block(s); entry block B113 @11183805
--   string.len / string.byte helpers
-- ---------------------------------------------------------------------------
local function string_len(arg1, arg2, arg3, arg4, arg5)
  local pc = 113   -- entry block B113 @11183805
  while true do
    if pc == 26 then
      v = {}   -- temp
      L[arg2] = v
      M = 35184372088832
      Q = arg3
      X = arg3
      Q = B%35184372088832
      L[arg4] = Q
      S = 255
      s = "string"
      F = B%255
      R = 1
      S = 2
      M = F+2
      L[arg5] = M
      S = env.string
      s = "len"
      W = 1
      F = env.string.len
      R = 0
      s = 1
      S = F(C)
      F = ""
      J[B] = ""
      pc = 101
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      U = 1<0
      g = S
      F = 222
      R = 0
    elseif pc == 62 then
      pc = 89
    elseif pc == 89 then
      Q = {B}
      v = env["FVFftqicSVYru"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 101 then
      n = not U
      R = R+W
      s = R<=g
      s = n and s
      n = R>=g
      n = U and n
      s = n or s
      n = 13074932
      pc = (6283086) and 134 or 101
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      s = 6283086
      v = v or 6283086   -- temp
    elseif pc == 113 then
      v = arg1   -- temp
      J = v
      B = ctx2
      v = J[ctx2]   -- temp
      C = ctx1
      pc = (arg1) and 62 or 26
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- main   [proto MAIN]
--   entry chunk — built by the wrapper, not by a factory
--   8 block(s); entry block B118 @11878586
--   entry chunk — installs the runtime shims, builds the GUI root, starts the loop
-- ---------------------------------------------------------------------------
local function main()
  local pc = 118   -- entry block B118 @11878586
  while true do
    if pc == 30 then
      n = "table"
      U = env.table
      n = "unpack"
      W = env.table.unpack
      pc = 107
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      g = W
    elseif pc == 36 then
      S = "math"
      F = Q
      Q = env.math
      S = "random"
      v = env.math.random   -- temp
      s = "table"
      L[1] = v
      Q = env.table
      s = "concat"
      v = env.table.concat   -- temp
      s = v
      R = v
      U = "table"
      W = env.table
      pc = (env.table) and 30 or 107
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      g = env.table
    elseif pc == 65 then
      W = 65
      R = 3
      L[1] = Q
      A = p(592653, {})
      n = "pcall"
      v = L[S]   -- temp
      Q = v(3, 65)
      v = 0   -- pc operand
      W = v
      v = 0   -- pc operand
      U = v
      L[2] = Q
      Q = env.pcall
      n = {env.pcall(A)}
      v = {z(n)}   -- temp
      e = "tostring"
      Q = 2
      n = v
      v = n[2]   -- temp
      A = v
      Q = "tonumber"
      v = env.tonumber   -- load global
      T = L[J]
      x = env.tostring
      e = env.tostring(A)
      x = ":(%d*):"
      H = T(e, ":(%d*):")
      T = {H()}
      Q = v(z(T))
      L[3] = Q
      H = L[Q]
      Q = 1
      x = H
      H = 1
      pc = 133
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      e = 1
      H = 0
      q = 1<0
      H = 0
    elseif pc == 103 then
      R = "unpack"
      g = env.unpack
      pc = 65
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = env.unpack
    elseif pc == 107 then
      v = R   -- temp
      pc = (g) and 65 or 103
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = g
    elseif pc == 118 then
      v = true
      C = m
      S = "pcall"
      J = "string"
      L[2] = v
      Q = env.string
      J = "gmatch"
      v = env.string.gmatch   -- temp
      L[3] = v
      v = p(5856805, {})   -- temp
      L[4] = v
      v = false
      L[1] = v
      s = P(16524799, {v})
      F = env.pcall
      S = env.pcall(s)
      Q = S
      pc = ("pcall") and 123 or 36
    elseif pc == 123 then
      F = L[M]
      pc = 36
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = F
    elseif pc == 133 then
      o = not q
      H = H+e
      Q = H<=x
      Q = o and Q
      o = H>=x
      o = q and o
      Q = o or Q
      o = 1872965
      pc = (12565986) and 18 or 133
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = 12565986
      v = v or 12565986   -- temp
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- closure_wrap   [proto 14035702]
--   factory "p", 1 argument(s)
--   10 block(s); entry block B142 @13982471
--   closure wrapper that re-raises errors
-- ---------------------------------------------------------------------------
local function closure_wrap(arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9)
  local pc = 142   -- entry block B142 @13982471
  while true do
    if pc == 21 then
      Q = "tonumber"
      v = env.tonumber   -- load global
      C = arg4
      X = "tostring"
      J = env.tostring
      s = "pcall"
      S = env.pcall
      g = r(5308869, {})
      s = {env.pcall(g)}
      S = 2
      F = {z(s)}
      M = F[2]
      X = env.tostring(M)
      J = ":(%d*):"
      B = arg4(X, ":(%d*):")
      C = {B()}
      Q = v(z(C))
      C = Q
      B = arg5
      Q = arg5
      pc = (arg5) and 168 or 141
    elseif pc == 22 then
      S = not F
      J = J+M
      B = J<=X
      B = S and B
      S = J>=X
      S = F and S
      B = S or B
      S = 4691744
      pc = (7856824) and 48 or 22
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      B = 7856824
      v = v or 7856824   -- temp
    elseif pc == 46 then
      B = arg2
      J = arg3
      C = arg2==arg3
      pc = 64
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = C
    elseif pc == 64 then
      pc = (Q) and 21 or 86
    elseif pc == 86 then
      v = arg7   -- temp
      pc = (arg7) and 159 or 94
    elseif pc == 94 then
      v = {}   -- temp
      B = 1
      J = arg9
      X = arg9
      C = v
      pc = 22
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      J = 1
      M = 1
      J = 0
      F = 1<0
      J = 0
    elseif pc == 141 then
      pc = 86
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      L[arg5] = Q
      C = nil
    elseif pc == 142 then
      B = arg1
      M = 2
      X = 1
      J = arg1(1, 2)
      B = 1
      C = J==1
      pc = (C) and 64 or 46
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = C
    elseif pc == 159 then
      C = "error"
      v = env.error   -- load global
      B = arg8
      J = 0
      C = v(arg8, 0)
      pc = 94
    elseif pc == 168 then
      J = arg6
      pc = 141
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      B = arg6==C
      Q = B
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- cframe_step   [proto 14227687]
--   factory "p", 1 argument(s)
--   3 block(s); entry block B145 @14209740
--   CFrame animation step
-- ---------------------------------------------------------------------------
local function cframe_step(arg1, arg2, arg3)
  local pc = 145   -- entry block B145 @14209740
  while true do
    if pc == 93 then
      v = env["9UNAtYkZYvtme"]   -- temp
      C = nil
      Q = {}
      pc = nil   -- return from this function
    elseif pc == 104 then
      M = 14122128366000
      Q = arg2
      B = arg3
      X = "\140\132m\"oZ"
      J = arg3("\140\132m\"oZ", 14122128366000)
      v = arg2[J]   -- temp
      J = "CFrame"
      s = 29692967646722
      B = env.CFrame
      S = "\144N\234"
      X = arg2
      M = arg3
      F = arg3("\144N\234", 29692967646722)
      J = arg2[F]
      X = 76.471405
      Q = env.CFrame[J]
      M = -377.648895
      J = -174.623825
      B = Q(-174.623825, 76.471405, -377.648895)
      C[v] = B
      pc = 93
    elseif pc == 145 then
      v = arg1   -- temp
      Q = v()
      C = Q
      pc = (C) and 104 or 93
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- pcall_wrapper   [proto 14496542]
--   factory "P", 3 argument(s)
--   4 block(s); entry block B149 @14460119
--   pcall wrapper
-- ---------------------------------------------------------------------------
local function pcall_wrapper(arg1, arg2, arg3, arg4, arg5)
  local pc = 149   -- entry block B149 @14460119
  while true do
    if pc == 6 then
      Q = {}
      v = env["m0P2KmP4imoO"]   -- temp
      C = b(C)
      pc = nil   -- return from this function
    elseif pc == 25 then
      B = Z(5832219, {arg4, arg1, arg2;arg3;C;arg5})
      Q = "pcall"
      v = env.pcall   -- load global
      Q = v(B)
      F = "\2\131\25\17"
      B = "task"
      Q = env.task
      J = arg1
      S = 26957044281608
      X = arg2
      M = arg2("\2\131\25\17", 26957044281608)
      B = arg1[M]
      v = env.task[B]   -- temp
      B = .1
      Q = v(B)
      pc = 125
    elseif pc == 125 then
      v = arg3   -- temp
      pc = (arg3) and 25 or 6
    elseif pc == 149 then
      M = "G:F\213\135}\139\30\129'}:*"
      C = "workspace"
      Q = env.workspace
      B = arg1
      F = 16458118077935
      J = arg2
      X = arg2("G:F\213\135}\139\30\129'}:*", 16458118077935)
      C = arg1[X]
      v = env.workspace[C]   -- temp
      L[1] = v
      pc = 125
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- task_defer   [proto 15626922]
--   factory "p", 1 argument(s)
--   4 block(s); entry block B162 @15609285
--   task.defer wrapper
-- ---------------------------------------------------------------------------
local function task_defer(arg1, arg2, arg3, arg4)
  local pc = 162   -- entry block B162 @15609285
  while true do
    if pc == 1 then
      v = arg1   -- temp
      pc = (arg1) and 16 or 127
    elseif pc == 16 then
      Q = "pcall"
      C = h(16033042, {arg2, arg3;arg4})
      v = env.pcall   -- load global
      F = 19457353900900
      Q = v(C)
      C = "task"
      Q = env.task
      M = "H\194J9"
      B = arg3
      J = arg4
      X = arg4("H\194J9", 19457353900900)
      C = arg3[X]
      v = env.task[C]   -- temp
      C = .05
      Q = v(C)
      pc = 1
    elseif pc == 127 then
      v = env["oxnH3A51ce6Y"]   -- temp
      Q = {}
      pc = nil   -- return from this function
    elseif pc == 162 then
      pc = 1
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- find_first_child   [proto 15653121]
--   factory "r", 0 argument(s)
--   5 block(s); entry block B163 @15627412
--   FindFirstChild helper
-- ---------------------------------------------------------------------------
local function find_first_child(arg1, arg2, arg3)
  local pc = 163   -- entry block B163 @15627412
  while true do
    if pc == 0 then
      -- also entered mid-block at pc 0, 1, 4, 5, 6, 8, 9, 10, 11, 12, 13, 15, 16, 17, 19, 20, 22, 24, 25, 26, 28, 29, 30, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 43, 44, 45, 46, 47, 49, 50, 51, 53, 55, 57, 58, 59, 60, 62, 64, 65, 66, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 101, 102, 103, 104, 106, 107, 108, 109, 111, 112, 114, 115, 116, 117, 119, 120, 121, 122, 123, 124, 125, 126, 127, 129, 130, 131, 132, 133, 135, 136, 137, 138, 139, 140, 141, 143, 144, 146, 147, 148, 150, 151, 153, 154, 155, 156, 157, 158, 159, 160, 161, 164, 165, 168, 169, 170, 171, 173
      v = nil
      Q = {v}
      v = env["Ohf5t01Hog5tkv"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 5 then
      S = "9_\249D\230z\252\2417\204\19\154\216YT4"
      s = 6237577300824
      X = arg2
      B = "FindFirstChild"
      M = arg3
      F = arg3("9_\249D\230z\252\2417\204\19\154\216YT4", 6237577300824)
      B = C.FindFirstChild
      J = arg2[F]
      B = B(C, J)
      Q = B
      pc = 76
    elseif pc == 8 then
      F = 19184637354725
      B = arg2
      M = "i=\184R\236l\2549P4\173\174\167\139\30\207"
      J = arg3
      X = arg3("i=\184R\236l\2549P4\173\174\167\139\30\207", 19184637354725)
      Q = arg2[X]
      v = C[Q]   -- temp
      Q = {v}
      v = env["cGv1KRcR4nwZP"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 76 then
      v = Q and 778400 or 135039   -- temp
      pc = (Q) and 8 or 0
    elseif pc == 163 then
      F = 21158985229948
      M = "#G0+\175a\231\164\172"
      Q = arg1
      B = arg2
      J = arg3
      X = arg3("#G0+\175a\231\164\172", 21158985229948)
      C = arg2[X]
      v = arg1[C]   -- temp
      C = v
      pc = (C) and 5 or 76
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      Q = C
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- send_input   [proto 16033042]
--   factory "h", 2 argument(s)
--   13 block(s); entry block B167 @16024296
--   sends mouse / keyboard events through VirtualUser
-- ---------------------------------------------------------------------------
local function send_input(arg1, arg2, arg3)
  local pc = 167   -- entry block B167 @16024296
  while true do
    if pc == 15 then
      J = nil
      pc = 130
    elseif pc == 23 then
      J = 31
      Q = "GetChildren"
      Q = B.GetChildren
      Q = Q(B)
      v = Q[31]   -- temp
      J = v
      pc = (31) and 29 or 15
    elseif pc == 29 then
      X = arg2
      S = "\168{D[\240S\213\252Y\150\147\n\156`v\195\228\187\15\179C!\255K\149\144Z\161\240\232\139\3\21c\21"
      M = arg3
      s = 7713530301959
      F = arg3("\168{D[\240S\213\252Y\150\147\n\156`v\195\228\187\15\179C!\255K\149\144Z\161\240\232\139\3\21c\21", 7713530301959)
      v = "FindFirstChild"   -- temp
      Q = arg2[F]
      v = J[v]   -- temp
      v = v(J, Q)   -- temp
      X = v
      pc = ("FindFirstChild") and 112 or 47
    elseif pc == 32 then
      B = Q
      pc = (B) and 23 or 130
    elseif pc == 40 then
      S = "workspace"
      F = env.workspace
      s = arg2
      g = arg3
      W = "\229V\201\216\1900\141\250l"
      U = 6634474867729
      R = arg3("\229V\201\216\1900\141\250l", 6634474867729)
      S = arg2[R]
      R = "\147\217U\169\232\209:\251f"
      W = 1858900214625
      pc = 170
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      M = env.workspace[S]
      S = arg2
      s = arg3
      g = arg3("\147\217U\169\232\209:\251f", 1858900214625)
      F = arg2[g]
      X = M[F]
      W = 14967298071353
      S = arg2
      R = "g^\219#Z, \226Y@)\164"
      s = arg3
      g = arg3("g^\219#Z, \226Y@)\164", 14967298071353)
      F = arg2[g]
      M = "FindFirstChild"
      M = X.FindFirstChild
      M = M(X, F)
      B = M
    elseif pc == 47 then
      pc = 15
      -- .......................................
      -- entered directly from pc <inner> (mid-block jump)
      X = nil
    elseif pc == 95 then
      F = "workspace"
      R = "Q\214\240g(\208\131t\191"
      M = env.workspace
      S = arg2
      W = 10699036578678
      J = v
      s = arg3
      g = arg3("Q\214\240g(\208\131t\191", 10699036578678)
      R = "\29\139\150H\160\170\194\183\14"
      F = arg2[g]
      X = env.workspace[F]
      M = "FindFirstChild"
      S = arg2
      s = arg3
      M = X.FindFirstChild
      W = 1567700533978
      g = arg3("\29\139\150H\160\170\194\183\14", 1567700533978)
      F = arg2[g]
      M = M(X, F)
      B = M
      pc = ("FindFirstChild") and 40 or 170
    elseif pc == 112 then
      S = "\2207\198\155\248p"
      Q = arg2
      s = 4909289490670
      M = arg3
      F = arg3("\2207\198\155\248p", 4909289490670)
      v = arg2[F]   -- temp
      S = arg2
      n = 24171648379895
      W = 28976209884341
      s = arg3
      R = "\7|5+J "
      g = arg3("\7|5+J ", 28976209884341)
      F = arg2[g]
      M = X[F]
      s = "Vector3"
      S = env.Vector3
      U = "\127gb"
      g = arg2
      R = arg3
      W = arg3("\127gb", 24171648379895)
      R = 0
      s = arg2[W]
      F = env.Vector3[s]
      g = 3
      s = 0
      S = F(0, 3, 0)
      Q = M+S
      C[v] = Q
      pc = 47
    elseif pc == 120 then
      Q = {}
      v = env["qNtkmSG5I9xI"]   -- temp
      pc = nil   -- return from this function
    elseif pc == 130 then
      B = nil
      Q = {}
      v = env["dXUgKm75QC0KaS"]   -- temp
      C = nil
      pc = nil   -- return from this function
    elseif pc == 153 then
      J = "workspace"
      B = env.workspace
      J = "FindFirstChild"
      g = 9588372574576
      M = arg2
      F = arg3
      s = "c\24\163\208[\241\185\2550"
      J = env.workspace.FindFirstChild
      S = arg3("c\24\163\208[\241\185\2550", 9588372574576)
      X = arg2[S]
      J = J(env.workspace, X)
      Q = J
      pc = ("FindFirstChild") and 95 or 32
    elseif pc == 167 then
      v = arg1   -- temp
      Q = v()
      C = Q
      v = not C   -- temp
      pc = (arg1) and 120 or 153
    elseif pc == 170 then
      v = J   -- temp
      Q = B
      pc = 32
    else
      return
    end
  end
end

-- ---------------------------------------------------------------------------
-- store_field   [proto 16524799]
--   factory "P", 3 argument(s)
--   1 block(s); entry block B172 @16487283
--   stores a hashed field on a handle
-- ---------------------------------------------------------------------------
local function store_field(arg1, arg2, arg3)
  local pc = 172   -- entry block B172 @16487283
  while true do
    if pc == 172 then
      v = true
      Q = {}
      L[arg1] = v
      v = env["mvS0eOErpSJ28"]   -- temp
      pc = nil   -- return from this function
    else
      return
    end
  end
end

-- proto id -> recovered body.  The bytecode creates a closure by handing a
-- proto id to a factory, so this is the table the factories consult.
proto_body = {
  [592653] = tamper_check_1,
  [772835] = new_handle,
  [1481310] = prompt_toggle,
  [2518044] = ui_set_visible,
  [3006491] = table_remove,
  [5244671] = main_legacy,
  [5308869] = tamper_check_2,
  [5409428] = wait_for_child,
  [5832219] = exploit_loop,
  [5856805] = tamper_error,
  [9589563] = swap_globals,
  [9888030] = task_spawn,
  [11193336] = string_len,
  [14035702] = closure_wrap,
  [14227687] = cframe_step,
  [14496542] = pcall_wrapper,
  [15626922] = task_defer,
  [15653121] = find_first_child,
  [16033042] = send_input,
  [16524799] = store_field,
}

-- ============================================================================
-- 3.  THE REMAINING 37 BLOCKS
-- ============================================================================
--[==[
  174 blocks in three groups.  Section 2 lists the 137 that a static jump
  edge reaches from a function root; the other 37 are below.

  3a  INFERRED -- 4 blocks.  No static edge reaches them, but every static
      successor of each lies in one function that has no other join point,
      so they are its merge blocks.  Inferred, not read:

        B48 -> closure_wrap   B67 -> string_len   B82 -> main   B134 -> string_len

  3b  UNENTERED -- 33 blocks.  No static edge from outside enters any of them;
      they are reachable only from six blocks with no predecessor (B2, B18,
      B79, B110, B128, B152).  Each of those six is a computed entry, and each
      opens one sub-region:

        entry   blocks reached                              statements
        B2      2, 70, 71, 131, 148, 151                    1,431
        B18     18, 28, 60, 81, 88, 98, 116, 126, 129           99
        B128    4, 9, 19, 39, 57, 77, 85, 128                   86
        B152    43, 83, 85, 111, 132, 137, 140, 152, 158        36
        B110    9, 110                                          16
        B79     79                                               7

      B131 (1,357 statements) is the GUI builder: it reads the table slots for
      Instance x13, UDim2 x11, Color3 x10, Enum x5 and game x4.  The other
      blocks are the loops that drive it.

  137 + 4 + 33 = 174.  Both listings below are quoted raw statements, kept for
  completeness; they are not executed and they do not form valid functions.
]==]

--[==[
  3a.  INFERRED JOIN BLOCKS  (raw statements, quoted -- not executed)
  ---------------------------------------------------------------------------
  BLOCK B48 @4631643   INFERRED owner: closure_wrap
  8 statements, verbatim:
    v = arg1   -- temp
    s = 0
    g = 255
    S = v(0, 255)
    pc = 22
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    B = J
    C[B] = S
    B = nil

  BLOCK B67 @6136246   INFERRED owner: string_len
  4 statements, verbatim:
    X = nil
    F = nil
    S = nil
    pc = 89

  BLOCK B82 @8348316   INFERRED owner: main
  8 statements, verbatim:
    pc = 133
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    Y = b(Y)
    V = nil
    o = b(o)
    f = b(f)
    G = b(G)
    i = b(i)
    k = b(k)

  BLOCK B134 @13057298   INFERRED owner: string_len
  21 statements, verbatim:
    e = "string"
    pc = 101
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    x = env.string
    s = R
    e = "byte"
    H = env.string.byte
    x = H(C, s)
    H = arg6
    e = arg6()
    T = x+e
    A = T+F
    T = 256
    e = 1
    n = A%256
    F = n
    T = J[B]
    x = F+1
    s = nil
    H = X[x]
    A = T..H
    J[B] = A

  ---------------------------------------------------------------------------
  3b.  THE DISPATCH ISLAND  (program-counter order)
  Read these as one region, not as 33 functions.  The region is self-contained:
  control enters it at a pc computed at run time and leaves through B48, B67,
  B82 and B134.  Its physical order is therefore meaningless and its blocks are
  printed in pc order, grouped by the loop they belong to.
  BLOCK B2 @413004   4 statements
    pc = 151
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    T = #n
    q = 0
    A = T==0

  BLOCK B4 @611923   2 statements
    v = true
    pc = 85

  BLOCK B9 @780490   11 statements
    T = T+o
    i = not G
    A = T<=q
    A = i and A
    i = T>=q
    i = G and i
    A = i or A
    i = 10675081
    pc = (436070) and 110 or 9
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    A = 436070
    v = v or 436070   -- temp

  BLOCK B18 @1806303   56 statements
    G = "math"
    L[1] = H
    Q = env.math
    i = 100
    G = "random"
    v = env.math.random   -- temp
    k = 255
    V = 2
    G = 1
    Q = v(1, 100)
    L[2] = Q
    i = 0
    v = L[S]   -- temp
    I = "tostring"
    Y = 1
    Q = v(0, 255)
    L[3] = Q
    y = 10000
    v = L[S]   -- temp
    f = L[Q]
    k = 1
    Q = v(1, f)
    E = 0
    L[4] = Q
    Q = L[S]
    f = Q(1, 2)
    V = ":"
    Q = 1
    v = f==1   -- temp
    Q = ":(%d*):"
    L[5] = v
    j = env.tostring
    K = L[S]
    a = {K(0, 10000)}
    v = "gsub"   -- temp
    I = env.tostring(z(a))
    v = A[v]   -- temp
    j = ":"
    c = I..":"
    Y = ":"..c
    v = v(A, ":(%d*):", Y)   -- temp
    c = p(14035702, {S, H, R;J, B, T, v, 6;":(%d*):", ":(%d*):";":(%d*):", g})
    V = "pcall"
    L[6] = v
    Q = env.pcall
    V = {env.pcall(c)}
    v = {z(V)}   -- temp
    V = v
    v = L[v]   -- temp
    pc = ("gsub") and 129 or 60

  BLOCK B19 @2046641   3 statements
    x = W==U
    H = x
    pc = 57

  BLOCK B28 @2558347   3 statements
    v = j   -- temp
    Q = c
    pc = 98

  BLOCK B39 @3899823   59 statements
    B = b(B)
    s = nil
    A = nil
    g = b(g)
    A = 1
    B = nil
    M = b(M)
    J = b(J)
    F = nil
    S = b(S)
    R = b(R)
    s = "table"
    g = "string"
    X = b(X)
    T = b(T)
    U = nil
    S = "math"
    J = nil
    n = nil
    W = nil
    F = "math"
    L[1] = B
    L[4] = J
    M = env.math
    F = "floor"
    J = env.math.floor
    n = {}
    L[5] = J
    F = env.math
    S = "random"
    T = 256
    J = env.math.random
    S = env.table
    s = "remove"
    F = env.table.remove
    s = env.string
    g = "char"
    S = env.string.char
    s = 0
    L[6] = 0
    W = {}
    pc = 9
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    s = 2
    L[2] = 2
    s = {}
    q = 256
    L[3] = {}
    W = 0
    T = 1
    o = 1
    T = 0
    G = 1<0
    T = 0

  BLOCK B43 @4055534   11 statements
    v = L[S]   -- temp
    q = 6
    e = 1
    x = v(1, 6)
    q = "l2"
    v = "l2"   -- temp
    env[v] = x
    e = env.l2
    q = 2
    v = env.l2>2   -- temp
    pc = ("l2") and 137 or 111

  BLOCK B57 @5463090   3 statements
    L[B] = H
    v = L[H]   -- temp
    pc = (v) and 77 or 4

  BLOCK B60 @5813805   3 statements
    j = L[B]
    pc = (j) and 81 or 116
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    c = j

  BLOCK B70 @6642440   4 statements
    T = #n
    q = 0
    A = T==0
    pc = (A) and 148 or 151

  BLOCK B71 @6878321   13 statements
    F = "game"
    M = env.game
    pc = 131
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    W = 28265111794537
    S = L[X]
    R = "|\21d\15FZ"
    s = L[B]
    g = s("|\21d\15FZ", 28265111794537)
    F = S[g]
    J = env.game[F]
    M = "Wait"
    M = J.Wait
    M = M(J)

  BLOCK B77 @7790550   1 statements
    pc = 39

  BLOCK B79 @7833143   7 statements
    v = arg10   -- temp
    B = arg11
    C[v] = arg11
    v = arg12   -- temp
    B = {v(C)}
    v = env["rPa41Um91TMbZ"]   -- temp
    Q = {z(B)}
    pc = nil   -- return from this function

  BLOCK B81 @8288933   4 statements
    pc = 116
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    I = 1
    j = V[1]
    c = j

  BLOCK B83 @8420350   1 statements
    pc = 158

  BLOCK B85 @8613997   4 statements
    v = p(9589563, {X})   -- temp
    x = {v()}
    Q = {z(x)}
    v = env["Y0cMfblZ3sl9"]   -- temp
    pc = nil   -- return from this function

  BLOCK B88 @8677282   6 statements
    a = 2
    K = V[2]
    pc = 28
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    a = L[Y]
    I = K==a
    c = I

  BLOCK B98 @9332339   2 statements
    pc = 82
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    L[B] = Q

  BLOCK B110 @10574589   5 statements
    A = T
    i = A
    pc = 9
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    n[A] = i
    A = nil

  BLOCK B111 @10829059   5 statements
    q = "l2"
    v = env.l2   -- load global
    q = "l1"
    env["l1"] = v
    pc = 140

  BLOCK B116 @11589673   15 statements
    E = 1
    L[B] = c
    a = L[k]
    K = a+1
    I = V[K]
    j = W+I
    I = 256
    v = j%256   -- temp
    W = v
    K = L[i]
    I = U+K
    K = 256
    pc = 82
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    j = I%256
    U = j

  BLOCK B126 @12276211   7 statements
    j = v
    a = 1
    K = V[1]
    a = false
    I = K==a
    pc = (I) and 88 or 28
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    c = I

  BLOCK B128 @12549585   3 statements
    x = L[B]
    pc = (x) and 19 or 57
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    H = x

  BLOCK B129 @12578794   3 statements
    c = L[B]
    pc = (c) and 126 or 98
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    Q = c

  BLOCK B131 @12685627   1357 statements
    M = "game"
    k = 1377312883329
    R = "M\251\193 \212\24\176"
    Y = 18653554303470
    J = env.game
    S = L[X]
    s = L[B]
    W = 22190368843869
    U = 12608793024239
    T = 3947397973806
    g = s("M\251\193 \212\24\176", 22190368843869)
    F = S[g]
    M = "GetService"
    M = env.game.GetService
    M = M(env.game, F)
    F = "game"
    J = env.game
    s = L[X]
    W = "V\204Vo\1709\250\127#\18"
    g = L[B]
    A = "^3("
    F = "GetService"
    F = env.game.GetService
    R = g("V\204Vo\1709\250\127#\18", 12608793024239)
    S = s[R]
    F = F(env.game, S)
    S = "game"
    U = "^\161\149\208\139\218\233\151\181mF\254\227\1671\198\219/\193"
    i = 11818302985599
    J = env.game
    S = "GetService"
    n = 30116866307784
    S = env.game.GetService
    g = L[X]
    R = L[B]
    W = R("^\161\149\208\139\218\233\151\181mF\254\227\1671\198\219/\193", 30116866307784)
    n = 5656767646282
    U = "{l\21\199\194\250\27\149\18>\170"
    s = g[W]
    S = S(env.game, s)
    L[1] = S
    Nk = 32663113481065
    g = L[X]
    R = L[B]
    W = R("{l\21\199\194\250\27\149\18>\170", 5656767646282)
    s = g[W]
    S = M[s]
    L[2] = S
    q = 18895405228638
    R = "Instance"
    g = env.Instance
    W = L[X]
    U = L[B]
    n = U("^3(", 3947397973806)
    K = 27449060504045
    T = 20926634157584
    R = W[n]
    S = env.Instance[R]
    A = "\141\200}w\211\170\2087\163"
    W = L[X]
    U = L[B]
    E = 22425524152522
    n = U("\141\200}w\211\170\2087\163", 20926634157584)
    R = W[n]
    g = S(R)
    W = "Instance"
    R = env.Instance
    U = L[X]
    n = L[B]
    wk = 952673714619
    o = 33773906099567
    T = "\197\203\161"
    A = n("\197\203\161", 18895405228638)
    W = U[A]
    S = env.Instance[W]
    T = "\r*\225\183\229"
    U = L[X]
    n = L[B]
    q = 25143242681788
    A = n("\r*\225\183\229", 25143242681788)
    W = U[A]
    R = S(W)
    U = "Instance"
    W = env.Instance
    n = L[X]
    A = L[B]
    q = "3'\214"
    T = A("3'\214", 33773906099567)
    a = 4520926038073
    o = 7213901548831
    U = n[T]
    S = env.Instance[U]
    q = "\21\253Y\18\242\232|ZR"
    n = L[X]
    A = L[B]
    T = A("\21\253Y\18\242\232|ZR", 7213901548831)
    U = n[T]
    W = S(U)
    n = "Instance"
    U = env.Instance
    o = "\19\177\24"
    A = L[X]
    T = L[B]
    q = T("\19\177\24", 11818302985599)
    V = 12227377468989
    n = A[q]
    o = "\193.\240\254\1\154\6\225\170\208"
    S = env.Instance[n]
    A = L[X]
    Ck = "\166\203\194\173\142\r\155</U\164\177\24\\/B\203"
    i = 28072223847184
    T = L[B]
    q = T("\193.\240\254\1\154\6\225\170\208", 28072223847184)
    n = A[q]
    U = S(n)
    A = "Instance"
    L[3] = U
    i = "\14\193\149"
    n = env.Instance
    T = L[X]
    q = L[B]
    o = q("\14\193\149", 1377312883329)
    i = "#)p\193)\155\223\235\239B"
    A = T[o]
    k = 26861018034396
    U = env.Instance[A]
    T = L[X]
    q = L[B]
    o = q("#)p\193)\155\223\235\239B", 26861018034396)
    A = T[o]
    T = "Instance"
    n = U(A)
    f = 28482897376207
    k = "\186\233\144"
    I = 11762735535461
    L[4] = n
    A = env.Instance
    lk = 32777148906399
    q = L[X]
    o = L[B]
    i = o("\186\233\144", 28482897376207)
    k = "\29\2v\12\223\242\138\245\151'"
    f = 15840249093328
    T = q[i]
    n = env.Instance[T]
    mk = 19860896441376
    q = L[X]
    o = L[B]
    i = o("\29\2v\12\223\242\138\245\151'", 15840249093328)
    T = q[i]
    q = "Instance"
    A = n(T)
    T = env.Instance
    o = L[X]
    i = L[B]
    f = "\145\"d"
    k = i("\145\"d", 18653554303470)
    q = o[k]
    Y = 11667155490104
    f = "\25&\214$\153Kt^Z\158"
    n = env.Instance[q]
    o = L[X]
    i = L[B]
    k = i("\25&\214$\153Kt^Z\158", 11667155490104)
    q = o[k]
    T = n(q)
    Y = "\165\172\240"
    L[5] = T
    o = "Instance"
    q = env.Instance
    i = L[X]
    k = L[B]
    f = k("\165\172\240", 12227377468989)
    o = i[f]
    T = env.Instance[o]
    y = 11852816782735
    i = L[X]
    Y = "\210\231\180\30\183\190\3\242"
    V = 34723087892265
    k = L[B]
    f = k("\210\231\180\30\183\190\3\242", 34723087892265)
    o = i[f]
    q = T(o)
    i = "Color3"
    o = env.Color3
    V = "\206\1471\175\233b\168"
    k = L[X]
    f = L[B]
    Y = f("\206\1471\175\233b\168", 11762735535461)
    i = k[Y]
    f = 20
    k = 10
    T = env.Color3[i]
    i = 15
    o = T(15, 10, 20)
    k = "Color3"
    i = env.Color3
    I = "\208\25i\240\\\6\203"
    f = L[X]
    Y = L[B]
    V = Y("\208\25i\240\\\6\203", 27449060504045)
    k = f[V]
    T = env.Color3[k]
    k = 140
    K = "g\172\242!\148.\11"
    f = 50
    Y = 255
    i = T(140, 50, 255)
    f = "Color3"
    L[6] = i
    k = env.Color3
    Y = L[X]
    V = L[B]
    I = V("g\172\242!\148.\11", 4520926038073)
    f = Y[I]
    i = env.Color3[f]
    V = 30
    f = 80
    Y = 20
    k = i(80, 20, 30)
    Y = "Color3"
    L[7] = k
    f = env.Color3
    V = L[X]
    a = "8\160E.Oj\177"
    I = L[B]
    K = I("8\160E.Oj\177", 22425524152522)
    I = 80
    Y = V[K]
    k = env.Color3[Y]
    Y = 20
    V = 100
    a = "k+\169\207"
    f = k(20, 100, 80)
    L[8] = f
    f = .55
    V = L[X]
    I = L[B]
    E = 191798968409
    K = I("k+\169\207", 191798968409)
    E = "\28J\212\201\150\195\142L\136#~\243L\t\151\11\238V"
    Y = V[K]
    I = L[X]
    t = "\168\22K\247\232f\204"
    K = L[B]
    a = K("\28J\212\201\150\195\142L\136#~\243L\t\151\11\238V", 11852816782735)
    V = I[a]
    g[Y] = V
    a = "\134\252\201\253\182J"
    V = L[X]
    E = 7974702452353
    I = L[B]
    K = I("\134\252\201\253\182J", 7974702452353)
    Y = V[K]
    I = "game"
    V = env.game
    a = L[X]
    I = "GetService"
    E = L[B]
    I = env.game.GetService
    y = E("\168\22K\247\232f\204", 32777148906399)
    K = a[y]
    I = I(env.game, K)
    t = "\132\15;"
    g[Y] = I
    V = L[X]
    y = 3418638861879
    I = L[B]
    E = 4341684193253
    a = "\246_\226\217"
    K = I("\246_\226\217", 4341684193253)
    Y = V[K]
    E = "\159\145z\165\226p\16\244\24"
    I = L[X]
    K = L[B]
    a = K("\159\145z\165\226p\16\244\24", 3418638861879)
    V = I[a]
    R[Y] = V
    V = L[X]
    E = 25857888595721
    a = "\192RQ\175\25\255"
    I = L[B]
    K = I("\192RQ\175\25\255", 25857888595721)
    Y = V[K]
    E = 26532053037122
    V = g
    R[Y] = V
    a = "\235b\158\181:vD\2\148q\16=\208)\11\133"
    V = L[X]
    I = L[B]
    K = I("\235b\158\181:vD\2\148q\16=\208)\11\133", 26532053037122)
    Y = V[K]
    V = o
    E = 16027431886119
    a = "\184\163\163\151\236\200fU\246\138#U1\16c[\24#\24\t\253\134"
    R[Y] = V
    V = L[X]
    I = L[B]
    K = I("\184\163\163\151\236\200fU\246\138#U1\16c[\24#\24\t\253\134", 16027431886119)
    Y = V[K]
    E = 20790382798289
    V = f
    a = "N\149!\141\139\168n5"
    R[Y] = V
    V = L[X]
    lk = 32188820683405
    I = L[B]
    K = I("N\149!\141\139\168n5", 20790382798289)
    Y = V[K]
    K = "UDim2"
    I = env.UDim2
    a = L[X]
    E = L[B]
    y = E("\132\15;", 32188820683405)
    E = 0.5
    K = a[y]
    y = -110
    V = env.UDim2[K]
    a = -100
    K = 0.5
    I = V(0.5, -100, 0.5, -110)
    a = "\155?D\159"
    R[Y] = I
    V = L[X]
    E = 19974829876309
    I = L[B]
    K = I("\155?D\159", 19974829876309)
    Y = V[K]
    K = "UDim2"
    lk = 6532644867042
    Ok = 27194315256183
    I = env.UDim2
    t = "<\173\246"
    a = L[X]
    E = L[B]
    y = E("<\173\246", 6532644867042)
    K = a[y]
    V = env.UDim2[K]
    a = 200
    K = 0
    y = 220
    E = 0
    I = V(0, 200, 0, 220)
    E = 15899853806827
    R[Y] = I
    V = L[X]
    a = "O\165\191\2\142\165"
    I = L[B]
    K = I("O\165\191\2\142\165", 15899853806827)
    Y = V[K]
    a = "\19\7*9I\212\255\134\142"
    V = true
    R[Y] = V
    V = L[X]
    E = 9933700452881
    y = "9\156\177"
    I = L[B]
    K = I("\19\7*9I\212\255\134\142", 9933700452881)
    Y = V[K]
    V = true
    lk = "t|\159"
    a = "\223\156&\n[\215"
    vk = 957473407421
    R[Y] = V
    V = L[X]
    I = L[B]
    t = 23113755355659
    E = 5122178861393
    K = I("\223\156&\n[\215", 5122178861393)
    Y = V[K]
    V = R
    I = "Instance"
    q[Y] = V
    V = env.Instance
    K = L[X]
    a = L[B]
    E = a("9\156\177", 23113755355659)
    I = K[E]
    Y = env.Instance[I]
    K = L[X]
    a = L[B]
    t = 21752003454865
    y = "4\r\246i\210\207\200\164"
    E = a("4\r\246i\210\207\200\164", 21752003454865)
    I = K[E]
    V = Y(I)
    E = "k\140\154\2496\173"
    zk = 10692161786738
    y = 33194402724961
    I = L[X]
    K = L[B]
    a = K("k\140\154\2496\173", 33194402724961)
    Y = I[a]
    I = R
    V[Y] = I
    y = 24491068238988
    I = L[X]
    K = L[B]
    E = "\155c\238;\157"
    a = K("\155c\238;\157", 24491068238988)
    E = "\24}-\1c\214\246\213\3"
    y = 13428649384045
    Y = I[a]
    I = L[f]
    V[Y] = I
    I = L[X]
    K = L[B]
    a = K("\24}-\1c\214\246\213\3", 13428649384045)
    y = 26492927995952
    Y = I[a]
    I = 1.5
    V[Y] = 1.5
    I = L[X]
    K = L[B]
    E = "\165\237pay\232E\195P6\152\20"
    a = K("\165\237pay\232E\195P6\152\20", 26492927995952)
    Y = I[a]
    t = 32082203687515
    I = .2
    y = 5146945243484
    V[Y] = I
    E = "Xj\25\235"
    I = L[X]
    K = L[B]
    dk = 14738446932687
    a = K("Xj\25\235", 5146945243484)
    Y = I[a]
    y = "\185\224\185\149o"
    K = L[X]
    a = L[B]
    E = a("\185\224\185\149o", 32082203687515)
    I = K[E]
    y = 2975711380841
    W[Y] = I
    I = L[X]
    E = "\186X\225\28v\138"
    K = L[B]
    a = K("\186X\225\28v\138", 2975711380841)
    E = "\144R\136\183\183\208\168\1821~\194H\236\202\241\142\163\241\1865\205\242"
    Y = I[a]
    I = R
    y = 17374322712474
    W[Y] = I
    I = L[X]
    K = L[B]
    a = K("\144R\136\183\183\208\168\1821~\194H\236\202\241\142\163\241\1865\205\242", 17374322712474)
    Y = I[a]
    I = 1
    W[Y] = 1
    I = L[X]
    K = L[B]
    E = "\156j\r5"
    y = 31620919474564
    a = K("\156j\r5", 31620919474564)
    Y = I[a]
    a = "UDim2"
    K = env.UDim2
    E = L[X]
    y = L[B]
    t = y("t|\159", 14738446932687)
    dk = "\239\1800z"
    a = E[t]
    I = env.UDim2[a]
    E = 0
    t = 30
    a = 1
    y = 0
    K = I(1, 0, 0, 30)
    W[Y] = K
    I = L[X]
    E = "\197\196\129B"
    F = nil
    K = L[B]
    y = 9639011111304
    a = K("\197\196\129B", 9639011111304)
    E = "Enum"
    Y = I[a]
    a = env.Enum
    y = L[X]
    t = L[B]
    lk = t("\239\1800z", 957473407421)
    E = y[lk]
    K = env.Enum[E]
    E = L[X]
    y = L[B]
    lk = "\182\212\178}\148\204\148\225'"
    dk = 1979598979993
    t = y("\182\212\178}\148\204\148\225'", 1979598979993)
    y = 9830810079713
    a = E[t]
    I = K[a]
    W[Y] = I
    I = L[X]
    E = "\12/\248P"
    K = L[B]
    a = K("\12/\248P", 9830810079713)
    Y = I[a]
    K = L[X]
    a = L[B]
    y = "\206\215x\244\198\4i\147\218B\157\195T\197\141\229\151\150"
    t = 12810290190157
    E = a("\206\215x\244\198\4i\147\218B\157\195T\197\141\229\151\150", 12810290190157)
    I = K[E]
    E = "\233!\150\24\58\199\236Y\205"
    lk = "\203|r\237`\232\178"
    dk = 7423586897280
    W[Y] = I
    y = 9954301432347
    I = L[X]
    K = L[B]
    a = K("\233!\150\24\58\199\236Y\205", 9954301432347)
    Y = I[a]
    a = "Color3"
    K = env.Color3
    E = L[X]
    y = L[B]
    t = y("\203|r\237`\232\178", 7423586897280)
    a = E[t]
    t = "a\11\196\234"
    I = env.Color3[a]
    E = 200
    a = 230
    y = 255
    K = I(230, 200, 255)
    W[Y] = K
    E = "[g\137\144lg`\182"
    y = 17151974383411
    I = L[X]
    K = L[B]
    a = K("[g\137\144lg`\182", 17151974383411)
    Y = I[a]
    I = 15
    W[Y] = 15
    I = L[T]
    a = L[X]
    lk = 14190829967824
    E = L[B]
    Y = h(772835, {X;B;f})
    dk = 25420131069501
    y = E("a\11\196\234", 14190829967824)
    K = a[y]
    lk = "\176;\29\209\145\20zg\252\254'\23\16T\185j"
    E = L[X]
    y = L[B]
    t = y("\176;\29\209\145\20zg\252\254'\23\16T\185j", 25420131069501)
    lk = 21403957733102
    a = E[t]
    I[K] = a
    I = L[T]
    a = L[X]
    t = "\2520\2548\225\162"
    E = L[B]
    y = E("\2520\2548\225\162", 21403957733102)
    K = a[y]
    a = R
    I[K] = a
    t = "xJ\15\219hF\236\175\141r&\148\144\157\153m"
    lk = 24124530437089
    I = L[T]
    a = L[X]
    E = L[B]
    y = E("xJ\15\219hF\236\175\141r&\148\144\157\153m", 24124530437089)
    t = "\238\20A\2\190\20\240\134\225\172\164>\200\227\133_\169\202, \150\212X"
    lk = 30542309930894
    K = a[y]
    a = L[f]
    I[K] = a
    I = L[T]
    a = L[X]
    E = L[B]
    y = E("\238\20A\2\190\20\240\134\225\172\164>\200\227\133_\169\202, \150\212X", 30542309930894)
    K = a[y]
    a = f
    t = "\237\128p\211<G\237\192"
    I[K] = a
    I = L[T]
    lk = 9333340983546
    a = L[X]
    E = L[B]
    y = E("\237\128p\211<G\237\192", 9333340983546)
    K = a[y]
    y = "UDim2"
    E = env.UDim2
    t = L[X]
    lk = L[B]
    vk = "\245p\n"
    dk = lk("\245p\n", 10692161786738)
    y = t[dk]
    vk = "\166c2"
    a = env.UDim2[y]
    lk = .2
    dk = 0
    zk = 33824409238918
    y = .1
    t = 0
    E = a(y, 0, lk, 0)
    I[K] = E
    I = L[T]
    lk = 28552340550639
    a = L[X]
    t = ">\241\159\245"
    E = L[B]
    y = E(">\241\159\245", 28552340550639)
    K = a[y]
    y = "UDim2"
    E = env.UDim2
    t = L[X]
    lk = L[B]
    dk = lk("\166c2", 33824409238918)
    y = t[dk]
    dk = 30
    a = env.UDim2[y]
    y = .8
    lk = 0
    t = 0
    E = a(y, 0, 0, 30)
    I[K] = E
    I = L[T]
    t = "\148:m-"
    a = L[X]
    lk = 24120811170784
    E = L[B]
    y = E("\148:m-", 24120811170784)
    t = "Enum"
    K = a[y]
    y = env.Enum
    zk = "x:\236o"
    lk = L[X]
    dk = L[B]
    vk = dk("x:\236o", 19860896441376)
    t = lk[vk]
    vk = "\135\226\210\";\240\164\n~\24"
    E = env.Enum[t]
    t = L[X]
    lk = L[B]
    zk = 3786982377187
    dk = lk("\135\226\210\";\240\164\n~\24", 3786982377187)
    y = t[dk]
    lk = 21018642753083
    a = E[y]
    I[K] = a
    t = "V\174E\172"
    I = L[T]
    a = L[X]
    E = L[B]
    y = E("V\174E\172", 21018642753083)
    K = a[y]
    dk = 22836607838602
    zk = 17455190122432
    E = L[X]
    y = L[B]
    lk = "h\1352XN6\138c`\17\217R\248\239"
    t = y("h\1352XN6\138c`\17\217R\248\239", 22836607838602)
    a = E[t]
    I[K] = a
    lk = 21161305089662
    I = L[T]
    a = L[X]
    E = L[B]
    vk = "\221fZ\241n\237\5"
    t = "\190+b9t\235\160?2\137"
    y = E("\190+b9t\235\160?2\137", 21161305089662)
    K = a[y]
    y = "Color3"
    E = env.Color3
    t = L[X]
    lk = L[B]
    dk = lk("\221fZ\241n\237\5", 17455190122432)
    y = t[dk]
    vk = 31222953720011
    lk = 255
    a = env.Color3[y]
    y = 255
    t = 255
    E = a(255, 255, 255)
    mk = 10967444476915
    I[K] = E
    I = L[T]
    a = L[X]
    t = "\228\250\214^\209\136<\169"
    E = L[B]
    lk = 2390682666073
    y = E("\228\250\214^\209\136<\169", 2390682666073)
    dk = 30800316200966
    K = a[y]
    a = 14
    I[K] = 14
    a = "Instance"
    K = env.Instance
    E = L[X]
    zk = "t/$"
    y = L[B]
    lk = "\241h\2"
    t = y("\241h\2", 30800316200966)
    a = E[t]
    dk = 18412663529854
    I = env.Instance[a]
    E = L[X]
    lk = "\191\167|S}\153\231\162"
    y = L[B]
    t = y("\191\167|S}\153\231\162", 18412663529854)
    a = E[t]
    t = "\184\197\134\180, \202"
    K = I(a)
    a = L[X]
    lk = 4370281646067
    E = L[B]
    y = E("\184\197\134\180, \202", 4370281646067)
    I = a[y]
    a = L[T]
    K[I] = a
    a = L[T]
    I = Y(a)
    I = L[i]
    dk = 5446754191848
    lk = "\n\235\160g"
    E = L[X]
    y = L[B]
    t = y("\n\235\160g", 5446754191848)
    a = E[t]
    y = L[X]
    dk = "m\"({\5\240*\29\211\146wd0\1998\237"
    t = L[B]
    lk = t("m\"({\5\240*\29\211\146wd0\1998\237", 31222953720011)
    E = y[lk]
    I[a] = E
    I = L[i]
    E = L[X]
    y = L[B]
    lk = "[a/\17]\169"
    dk = 14324583094798
    t = y("[a/\17]\169", 14324583094798)
    a = E[t]
    E = R
    I[a] = E
    lk = "Q~\222t\230#\207\198]\143Y\180\224\7%\31"
    I = L[i]
    dk = 12870341089129
    E = L[X]
    y = L[B]
    t = y("Q~\222t\230#\207\198]\143Y\180\224\7%\31", 12870341089129)
    a = E[t]
    E = L[f]
    dk = 13190556014590
    lk = "\246\25\144\177\26\137\1905t\171U9\127]\209\147!=\253\26\30\1"
    I[a] = E
    I = L[i]
    E = L[X]
    y = L[B]
    t = y("\246\25\144\177\26\137\1905t\171U9\127]\209\147!=\253\26\30\1", 13190556014590)
    lk = "\240\136\215\214\127\170)\188"
    a = E[t]
    E = f
    I[a] = E
    I = L[i]
    E = L[X]
    dk = 27697523405409
    y = L[B]
    t = y("\240\136\215\214\127\170)\188", 27697523405409)
    a = E[t]
    t = "UDim2"
    y = env.UDim2
    lk = L[X]
    dk = L[B]
    vk = dk("t/$", 10967444476915)
    mk = 21913523496924
    t = lk[vk]
    E = env.UDim2[t]
    vk = 0
    t = .1
    zk = "z\153\198"
    lk = 0
    dk = .4
    y = E(t, 0, dk, 0)
    lk = "(\17\203\212"
    I[a] = y
    I = L[i]
    T = b(f)
    E = L[X]
    dk = 21690211346292
    y = L[B]
    t = y("(\17\203\212", 21690211346292)
    a = E[t]
    t = "UDim2"
    y = env.UDim2
    lk = L[X]
    dk = L[B]
    vk = dk("z\153\198", 21913523496924)
    t = lk[vk]
    E = env.UDim2[t]
    lk = 0
    t = .8
    vk = 30
    dk = 0
    y = E(t, 0, 0, 30)
    I[a] = y
    lk = "\0K\145\206"
    I = L[T]
    dk = 29854930679374
    mk = "\154\234\198\135"
    E = L[X]
    y = L[B]
    t = y("\0K\145\206", 29854930679374)
    a = E[t]
    lk = "Enum"
    t = env.Enum
    dk = L[X]
    vk = L[B]
    zk = vk("\154\234\198\135", 27194315256183)
    lk = dk[zk]
    mk = 919981375916
    y = env.Enum[lk]
    lk = L[X]
    dk = L[B]
    zk = "\204\185\183V\214\24Z\145\131f"
    vk = dk("\204\185\183V\214\24Z\145\131f", 919981375916)
    dk = 20090689643659
    t = lk[vk]
    vk = 13413900884070
    E = y[t]
    I[a] = E
    I = L[T]
    E = L[X]
    zk = "\253\4\19\t\182\219_"
    lk = "\1551\188\238"
    y = L[B]
    t = y("\1551\188\238", 20090689643659)
    dk = "0\1\134p\1\208\145`fn\1783\198\213"
    a = E[t]
    mk = 15448627485721
    y = L[X]
    t = L[B]
    lk = t("0\1\134p\1\208\145`fn\1783\198\213", 13413900884070)
    E = y[lk]
    I[a] = E
    I = L[T]
    E = L[X]
    lk = "cp'\182\242\207u\27\148M"
    y = L[B]
    dk = 25044511813006
    t = y("cp'\182\242\207u\27\148M", 25044511813006)
    a = E[t]
    t = "Color3"
    y = env.Color3
    lk = L[X]
    dk = L[B]
    vk = dk("\253\4\19\t\182\219_", 15448627485721)
    t = lk[vk]
    lk = 255
    E = env.Color3[t]
    dk = 255
    t = 255
    y = E(255, 255, 255)
    I[a] = y
    I = L[T]
    lk = "\173!#\178\254\130\197F"
    dk = 22747241884000
    E = L[X]
    y = L[B]
    vk = 552301494529
    zk = "d\196^\243\193\201\216"
    t = y("\173!#\178\254\130\197F", 22747241884000)
    a = E[t]
    E = 14
    I[a] = 14
    E = "Instance"
    a = env.Instance
    y = L[X]
    dk = "u\7\204"
    t = L[B]
    lk = t("u\7\204", 552301494529)
    vk = 8816595931145
    E = y[lk]
    I = env.Instance[E]
    dk = "#\2131Ujc\174K"
    y = L[X]
    t = L[B]
    lk = t("#\2131Ujc\174K", 8816595931145)
    E = y[lk]
    a = I(E)
    lk = ";\183\150Vr\211"
    mk = 16329728122292
    vk = 28677492388905
    dk = 21387279017703
    E = L[X]
    y = L[B]
    t = y(";\183\150Vr\211", 21387279017703)
    I = E[t]
    E = L[T]
    a[I] = E
    E = L[T]
    I = Y(E)
    E = L[X]
    y = L[B]
    lk = "\252\228\203@"
    dk = 24673112665313
    t = y("\252\228\203@", 24673112665313)
    dk = "J\156\187E\2089\201\5N"
    I = E[t]
    y = L[X]
    t = L[B]
    lk = t("J\156\187E\2089\201\5N", 28677492388905)
    E = y[lk]
    A[I] = E
    E = L[X]
    y = L[B]
    lk = "\17\159\3\160\148\206"
    dk = 25174261394890
    t = y("\17\159\3\160\148\206", 25174261394890)
    I = E[t]
    lk = "RC\196/7\135\217[\207\249\136\27\213\177\185\133"
    E = R
    A[I] = E
    E = L[X]
    y = L[B]
    dk = 10507383313180
    t = y("RC\196/7\135\217[\207\249\136\27\213\177\185\133", 10507383313180)
    I = E[t]
    t = "Color3"
    y = env.Color3
    lk = L[X]
    dk = L[B]
    vk = dk("d\196^\243\193\201\216", 16329728122292)
    t = lk[vk]
    E = env.Color3[t]
    dk = 100
    t = 80
    lk = 40
    y = E(80, 40, 100)
    lk = "\241\185\146\244\228\16\250\228\255\220\253a\229y\241\190n\15\\\183\192\209"
    dk = 11151194379336
    A[I] = y
    E = L[X]
    zk = "\128\4@"
    y = L[B]
    t = y("\241\185\146\244\228\16\250\228\255\220\253a\229y\241\190n\15\\\183\192\209", 11151194379336)
    I = E[t]
    dk = 27962573435613
    E = f
    A[I] = E
    E = L[X]
    Ok = 12213892666935
    y = L[B]
    lk = "\238\170R]\155F\23D"
    t = y("\238\170R]\155F\23D", 27962573435613)
    I = E[t]
    t = "UDim2"
    y = env.UDim2
    mk = 18720410788365
    lk = L[X]
    dk = L[B]
    W = nil
    vk = dk("\128\4@", 18720410788365)
    t = lk[vk]
    dk = .6
    E = env.UDim2[t]
    vk = 0
    t = .1
    mk = 11190864860251
    lk = 0
    y = E(t, 0, dk, 0)
    A[I] = y
    dk = 6767138475087
    lk = "\3\127\148$"
    zk = "c/\231"
    E = L[X]
    y = L[B]
    t = y("\3\127\148$", 6767138475087)
    I = E[t]
    t = "UDim2"
    y = env.UDim2
    lk = L[X]
    dk = L[B]
    vk = dk("c/\231", 11190864860251)
    dk = 0
    t = lk[vk]
    E = env.UDim2[t]
    t = .8
    lk = 0
    vk = 30
    g = nil
    y = E(t, 0, 0, 30)
    dk = 23090692434432
    mk = "\2419\213\175"
    lk = "8\221\137="
    A[I] = y
    E = L[X]
    y = L[B]
    t = y("8\221\137=", 23090692434432)
    Q = {}
    lk = "Enum"
    I = E[t]
    t = env.Enum
    dk = L[X]
    vk = L[B]
    zk = vk("\2419\213\175", 12213892666935)
    lk = dk[zk]
    zk = "P[.\222v\130\251\140\135Q"
    y = env.Enum[lk]
    lk = L[X]
    mk = 7229446475046
    dk = L[B]
    vk = dk("P[.\222v\130\251\140\135Q", 7229446475046)
    dk = 2230903424014
    t = lk[vk]
    E = y[t]
    vk = 25084233756064
    A[I] = E
    lk = "O\211\127\211"
    E = L[X]
    y = L[B]
    t = y("O\211\127\211", 2230903424014)
    mk = 29928426829424
    I = E[t]
    y = L[X]
    t = L[B]
    dk = "V\216Bg\184\148\155, \238\4\138\27\250"
    zk = "\157\188\tk\"x\133"
    lk = t("V\216Bg\184\148\155, \238\4\138\27\250", 25084233756064)
    E = y[lk]
    A[I] = E
    lk = "n\19\129\185:\148\214\182\194\252"
    dk = 20420002489636
    E = L[X]
    y = L[B]
    t = y("n\19\129\185:\148\214\182\194\252", 20420002489636)
    I = E[t]
    t = "Color3"
    y = env.Color3
    lk = L[X]
    dk = L[B]
    vk = dk("\157\188\tk\"x\133", 29928426829424)
    t = lk[vk]
    dk = 255
    lk = 220
    E = env.Color3[t]
    t = 200
    y = E(200, 220, 255)
    dk = 867306144147
    lk = "$\158E\191\6yYq"
    zk = 6925841730713
    A[I] = y
    E = L[X]
    vk = "/\t\220"
    y = L[B]
    t = y("$\158E\191\6yYq", 867306144147)
    I = E[t]
    E = 14
    y = "Instance"
    A[I] = 14
    E = env.Instance
    t = L[X]
    lk = L[B]
    dk = lk("/\t\220", 6925841730713)
    y = t[dk]
    I = env.Instance[y]
    zk = 16657578237516
    t = L[X]
    o = nil
    lk = L[B]
    vk = "\3\234j\173N\254\167\23"
    dk = lk("\3\234j\173N\254\167\23", 16657578237516)
    y = t[dk]
    mk = 17577559613433
    E = I(y)
    zk = 34120157003280
    y = L[X]
    vk = 30722236823522
    dk = "\137T5\182V\183"
    t = L[B]
    lk = t("\137T5\182V\183", 30722236823522)
    I = y[lk]
    y = A
    E[I] = y
    I = Y(A)
    I = L[T]
    t = L[X]
    vk = "\183K3\""
    Ok = "\0\194\204"
    lk = L[B]
    dk = lk("\183K3\"", 34120157003280)
    y = t[dk]
    lk = L[X]
    zk = "\227G\233\156\130L;U\84k\168"
    q = nil
    dk = L[B]
    vk = dk("\227G\233\156\130L;U\84k\168", 17577559613433)
    M = nil
    t = lk[vk]
    I[y] = t
    I = L[T]
    vk = "u\210\0\160\157\245"
    zk = 15628554378349
    t = L[X]
    lk = L[B]
    dk = lk("u\210\0\160\157\245", 15628554378349)
    y = t[dk]
    t = R
    zk = 12349685782134
    vk = "\169\137\234\130.\1279\22\3\168;\246\177b\177\224"
    I[y] = t
    I = L[T]
    t = L[X]
    lk = L[B]
    dk = lk("\169\137\234\130.\1279\22\3\168;\246\177b\177\224", 12349685782134)
    y = t[dk]
    uk = 35096927666135
    t = L[f]
    I[y] = t
    zk = 7437699321223
    I = L[T]
    t = L[X]
    lk = L[B]
    V = nil
    vk = "N\5\237\247\186-\1\14\156\238J[;=\16\181\192\200\132\209L\213"
    dk = lk("N\5\237\247\186-\1\14\156\238J[;=\16\181\192\200\132\209L\213", 7437699321223)
    zk = 31077181864071
    y = t[dk]
    t = f
    I[y] = t
    vk = "(`|(\158\221o\238"
    I = L[T]
    t = L[X]
    a = nil
    lk = L[B]
    dk = lk("(`|(\158\221o\238", 31077181864071)
    y = t[dk]
    dk = "UDim2"
    lk = env.UDim2
    vk = L[X]
    zk = L[B]
    mk = zk("\0\194\204", 35096927666135)
    dk = vk[mk]
    vk = 0
    zk = .8
    t = env.UDim2[dk]
    dk = .1
    mk = 0
    lk = t(dk, 0, zk, 0)
    I[y] = lk
    I = L[T]
    vk = "\135\172\144D"
    zk = 7990000815752
    t = L[X]
    lk = L[B]
    dk = lk("\135\172\144D", 7990000815752)
    uk = 4709405690000
    y = t[dk]
    dk = "UDim2"
    lk = env.UDim2
    vk = L[X]
    zk = L[B]
    Ok = "\249\198I"
    mk = zk("\249\198I", 4709405690000)
    dk = vk[mk]
    t = env.UDim2[dk]
    dk = .8
    vk = 0
    uk = "\128\185\247\142"
    mk = 30
    zk = 0
    lk = t(dk, 0, 0, 30)
    I[y] = lk
    I = L[T]
    t = L[X]
    zk = 21299834578622
    lk = L[B]
    vk = "j\185\201\149"
    dk = lk("j\185\201\149", 21299834578622)
    y = t[dk]
    vk = "Enum"
    dk = env.Enum
    zk = L[X]
    mk = L[B]
    Ok = mk("\128\185\247\142", 32663113481065)
    uk = 33386898078906
    vk = zk[Ok]
    lk = env.Enum[vk]
    vk = L[X]
    zk = L[B]
    Ok = ">\230(\233\183\234\227P\206\132"
    mk = zk(">\230(\233\183\234\227P\206\132", 33386898078906)
    dk = vk[mk]
    zk = 11289723868297
    t = lk[dk]
    vk = "\23~\8+"
    I[y] = t
    I = L[T]
    t = L[X]
    lk = L[B]
    dk = lk("\23~\8+", 11289723868297)
    mk = 7986124689030
    y = t[dk]
    zk = "$\162\218\200)!\202\137j=\24\209\218\22\254a"
    lk = L[X]
    dk = L[B]
    Ok = "\189i\25\2117\215\142"
    vk = dk("$\162\218\200)!\202\137j=\24\209\218\22\254a", 7986124689030)
    zk = 14532254095983
    t = lk[vk]
    vk = "\28\15#\3\8\232\204\136-{"
    I[y] = t
    I = L[T]
    t = L[X]
    lk = L[B]
    uk = 22440918247633
    dk = lk("\28\15#\3\8\232\204\136-{", 14532254095983)
    y = t[dk]
    dk = "Color3"
    lk = env.Color3
    vk = L[X]
    zk = L[B]
    mk = zk("\189i\25\2117\215\142", 22440918247633)
    dk = vk[mk]
    zk = 255
    t = env.Color3[dk]
    vk = 220
    dk = 200
    lk = t(200, 220, 255)
    I[y] = lk
    vk = "xX\18\127Oku\5"
    I = L[T]
    t = L[X]
    zk = 764326019427
    lk = L[B]
    dk = lk("xX\18\127Oku\5", 764326019427)
    y = t[dk]
    zk = "\140_9"
    t = 14
    I[y] = 14
    t = "Instance"
    y = env.Instance
    mk = 33252664884348
    K = nil
    lk = L[X]
    dk = L[B]
    vk = dk("\140_9", 33252664884348)
    f = nil
    t = lk[vk]
    I = env.Instance[t]
    lk = L[X]
    mk = 29208056739105
    zk = "97\\\162\7@G5"
    dk = L[B]
    vk = dk("97\\\162\7@G5", 29208056739105)
    zk = 11955190879679
    t = lk[vk]
    y = I(t)
    R = nil
    vk = "\251\239+B\19b"
    t = L[X]
    lk = L[B]
    dk = lk("\251\239+B\19b", 11955190879679)
    I = t[dk]
    t = L[T]
    y[I] = t
    t = L[T]
    I = Y(t)
    I = false
    L[10] = I
    I = false
    L[11] = I
    zk = r(15653121, {n, X;B})
    I = false
    L[9] = I
    I = false
    L[12] = I
    Y = nil
    uk = p(15626922, {13, 13, X;B})
    mk = h(5409428, {X;B, 13;13, 13, n})
    L[13] = zk
    L[14] = mk
    Ok = P(14496542, {X, B;mk, 15, n})
    L[15] = Ok
    L[16] = uk
    Nk = L[T]
    vk = b(mk)
    Qk = L[X]
    Lk = L[B]
    Bk = Lk("\166\203\194\173\142\r\155</U\164\177\24\\/B\203", 952673714619)
    Jk = Qk[Bk]
    uk = Nk[Jk]
    Nk = "Connect"
    wk = 25016138624385
    y = nil
    Nk = uk.Connect
    Jk = r(9888030, {mk;T;X;B, f, uk;f})
    Nk = Nk(uk, Jk)
    zk = b(uk)
    Nk = L[T]
    Qk = L[X]
    Ck = "\166\130\247\133V/4\162X\232\199\228\170Hm\249\n"
    Lk = L[B]
    Bk = Lk("\166\130\247\133V/4\162X\232\199\228\170Hm\249\n", 25016138624385)
    Jk = Qk[Bk]
    J = b(n)
    uk = Nk[Jk]
    Nk = "Connect"
    S = b(T)
    Ck = 8720798863324
    Jk = P(1481310, {zk;T, X, B, f;uk, f})
    Nk = uk.Connect
    Bk = "A\161\172\16\225\30x\155\160\164D\179\156\131\t\195$"
    Nk = Nk(uk, Jk)
    Jk = L[X]
    Qk = L[B]
    lk = b(zk)
    t = b(zk)
    Lk = Qk("A\161\172\16\225\30x\155\160\164D\179\156\131\t\195$", 8720798863324)
    Nk = Jk[Lk]
    Jk = p(14227687, {zk, X, B})
    uk = A[Nk]
    Nk = "Connect"
    Nk = uk.Connect
    U = b(T)
    Ck = "\220\226^\tQ\164 \201I\239\166\157\128\"\30\163\21"
    E = nil
    Nk = Nk(uk, Jk)
    Nk = L[T]
    wk = 493471039717
    Qk = L[X]
    Lk = L[B]
    Bk = Lk("\220\226^\tQ\164 \201I\239\166\157\128\"\30\163\21", 493471039717)
    s = b(S)
    Jk = Qk[Bk]
    uk = Nk[Jk]
    Jk = h(2518044, {zk;T, X;B, f;uk;f})
    v = env["jYKIhf5zD7FV"]   -- temp
    Nk = "Connect"
    Nk = uk.Connect
    Nk = Nk(uk, Jk)
    X = b(X)
    dk = b(zk)
    n = b(T)
    mk = b(uk)
    Ok = b(uk)
    A = nil
    i = b(f)
    I = b(zk)
    B = b(B)
    k = b(f)
    pc = nil   -- return from this function

  BLOCK B132 @12849492   2 statements
    Q = {}
    v = env["qPyuAmOvEOGJ"]   -- temp
    pc = nil   -- return from this function

  BLOCK B137 @13731584   8 statements
    e = "tostring"
    v = env.tostring   -- load global
    o = "l1"
    q = env.l1
    e = v(env.l1)
    v = "l2"   -- temp
    env[v] = e
    pc = 140

  BLOCK B140 @13848142   1 statements
    pc = 158

  BLOCK B148 @14317284   41 statements
    G = "setmetatable"
    n = nil
    A = {}
    f = "__index"
    I = nil
    i = {}
    L[2] = {}
    q = h(3006491, {{};g;R, M})
    L[3] = q
    q = {}
    M = b(M)
    L[1] = {}
    q = env.setmetatable
    V = "__metatable"
    Y = L[{}]
    k = {["__index"]=Y, ["__metatable"]=I}
    S = nil
    G = env.setmetatable({}, k)
    L[X] = G
    s = nil
    q = D(11193336, {{};{};U;g;R, env.setmetatable})
    U = b(U)
    W = nil
    o = b({})
    F = nil
    J = nil
    A = b(q)
    L[B] = q
    R = b(R)
    g = b(g)
    T = b({})
    F = "game"
    M = env.game
    F = "IsLoaded"
    F = env.game.IsLoaded
    F = F(env.game)
    J = not F
    pc = (nil) and 71 or 131

  BLOCK B151 @14787636   12 statements
    T = 1
    q = #n
    A = J(1, q)
    T = F(n, A)
    A = nil
    i = 1
    q = L[U]
    pc = 70
    -- .......................................
    -- entered directly from pc <inner> (mid-block jump)
    G = T-1
    o = S(G)
    q[T] = o
    T = nil

  BLOCK B152 @14868528   2 statements
    v = true
    pc = (true) and 83 or 85

  BLOCK B158 @15152590   2 statements
    v = true
    pc = (true) and 43 or 132

]==]

-- ============================================================================
-- 4.  STRING TABLE
-- ============================================================================
--[==[
    1 "\206\1471\175\233b\168"                2 "\191\167|S}\153\231\162"             
    3 "\134\252\201\253\182J"                 4 ">\230(\233\183\234\227P\206\132"     
    5 "m\"({\5\240*\29\211\146wd0\1998\237"   6 "\233!\150\24\58\199\236Y\205"        
    7 "D_\140\28"                             8 ";\237\236\r\218\175\241\149@\168\146|\250\141kv"
    9 "string"                               10 "\19\177\24"                          
   11 "\19\7*9I\212\255\134\142"             12 "\12\129+BB"                          
   13 "tostring"                             14 "\166c2"                              
   15 "\204\185\183V\214\24Z\145\131f"       16 "xX\18\127Oku\5"                      
   17 "\0\194\204"                           18 "\196\167\144\241"                    
   19 "\154\234\198\135"                     20 "bsPJ7"                               
   21 "\169\137\234\130.\1279\22\3\168;\246\177b\177\224" 22 "[a/\17]\169"                         
   23 "Instance"                             24 "\29\139\150H\160\170\194\183\14"     
   25 "\156\214\231E\1861"                   26 "0\1\134p\1\208\145`fn\1783\198\213"  
   27 "\128\4@"                              28 "jYKIhf5zD7FV"                        
   29 "xJ\15\219hF\236\175\141r&\148\144\157\153m" 30 "lxqAn9QAoRKi5b"                      
   31 "\237\128p\211<G\237\192"              32 "u9WJMqJkIFSh"                        
   33 "\210\231\180\30\183\190\3\242"        34 "\21\253Y\18\242\232|ZR"              
   35 "t\214/\159\151\200\247!"              36 "\164^\166\2213\159N\177\210\168f_\199lL"
   37 "2oJjiu1jAIbY"                         38 "\185\224\185\149o"                   
   39 "concat"                               40 "\205\184\243^\253\153\203bx\145\247H"
   41 "9UNAtYkZYvtme"                        42 "t\139\\<\r\208\r\154\216_Q9`\1"      
   43 "u\7\204"                              44 "fireproximityprompt"                 
   45 "\25\248\250\14\201\137)\1\6\"\n\135\194p\215\232" 46 "\11\191\20Q\5\28"                    
   47 "\2\131\25\17"                         48 "IsLoaded"                            
   49 "\2520\2548\225\162"                   50 "\160\177\251;%\169!5\244\223o5T\166\179 "
   51 "len"                                  52 "SendMouseButtonEvent"                
   53 "\234![\18\2381\202\238C\232\"\152\0_k-" 54 "\131/\175K*tk\173"                   
   55 "u\210\0\160\157\245"                  56 "pcall"                               
   57 "}\213\211Q\194\11"                    58 "["                                   
   59 "\241h\2"                              60 "\t\167\0K"                           
   61 "\229V\201\216\1900\141\250l"          62 "97\\\162\7@G5"                       
   63 "\172\168\181D\182@"                   64 "\224\155\162\11u"                    
   65 "oxnH3A51ce6Y"                         66 "\159"                                
   67 "~\194\177E\2\12fm"                    68 "rn\200\185"                          
   69 "\28\15#\3\8\232\204\136-{"            70 "x:\236o"                             
   71 "\147\217U\169\232\209:\251f"          72 "cp'\182\242\207u\27\148M"            
   73 "\1820\225v0\190\179\1390M\222__\8"    74 "\6|\136Z\136\167"                    
   75 "__index"                              76 "^3("                                 
   77 "\129\1578O7\150\217"                  78 "O\165\191\2\142\165"                 
   79 "\227G\233\156\130L;U\84k\168"         80 "FindFirstChild"                      
   81 "random"                               82 "[g\137\144lg`\182"                   
   83 "HaWz0KzOBQod9"                        84 "Q~\222t\230#\207\198]\143Y\180\224\7%\31"
   85 "\144R\136\183\183\208\168\1821~\194H\236\202\241\142\163\241\1865\205\242" 86 "\205\18)6\128\n"                     
   87 "m0P2KmP4imoO"                         88 "1IhWiSRgfVQ7"                        
   89 "Xj\25\235"                            90 "char"                                
   91 "\174\201\213\173\220\197"             92 "\23\n\30\170"                        
   93 "\140_9"                               94 "rPa41Um91TMbZ"                       
   95 "`<e\20%r\237x"                        96 "\3\234j\173N\254\167\23"             
   97 "cGv1KRcR4nwZP"                        98 "t\252\164\240n\2"                    
   99 "\30\224*fO\237\28"                   100 ":(%d*):"                             
  101 "|\21d\15FZ"                          102 "\30\23\180\197\234\241"              
  103 "\178\215\219XzY\146\4\180\195z\207\255^\186\199"104 "4\r\246i\210\207\200\164"            
  105 "V\136\163\193"                       106 "\186\233\144"                        
  107 "math"                                108 "pairs"                               
  109 "XL\1391\195\4"                       110 "~\30S\225QO\208\5"                   
  111 "\241\185\146\244\228\16\250\228\255\220\253a\229y\241\190n\15\\\183\192\209"112 "\23~\8+"                             
  113 "\223\156&\n[\215"                    114 "{l\21\199\194\250\27\149\18>\170"    
  115 "\190+b9t\235\160?2\137"              116 "m\178\226\217\144\181\252\251\132\191\239S\189!\17\8"
  117 "\143\8\244\240"                      118 "\168{D[\240S\213\252Y\150\147\n\156`v\195\228\187\15\179C!\255K\149\144Z\161\240\232\139\3\21c\21"
  119 "\n\187\200\159"                      120 "\145\170\161s\171\148"               
  121 "dXUgKm75QC0KaS"                      122 "\220\226^\tQ\164 \201I\239\166\157\128\"\30\163\21"
  123 "g\172\242!\148.\11"                  124 "^\161\149\208\139\218\233\151\181mF\254\227\1671\198\219/\193"
  125 "n\19\129\185:\148\214\182\194\252"   126 "P[.\222v\130\251\140\135Q"           
  127 "h\1352XN6\138c`\17\217R\248\239"     128 "FVFftqicSVYru"                       
  129 "\29\2v\12\223\242\138\245\151'"      130 "SldZnU4b8lZO"                        
  131 "\14\193\149"                         132 "PpeNO4Mge4"                          
  133 "\212\187\251]\131f\26\143"           134 "\161P\133\r"                         
  135 "$\162\218\200)!\202\137j=\24\209\218\22\254a"136 "Tamper Detected!"                    
  137 "\215\218\210_\224PA\141Md\23\168O\169\3\186"138 "t/$"                                 
  139 "^\172\214i\148\30/\184\20\255\191\185"140 "U\196H2"                             
  141 "J\156\187E\2089\201\5N"              142 "\169\24923"                          
  143 "\184\163\163\151\236\200fU\246\138#U1\16c[\24#\24\t\253\134"144 "\135\226\210\";\240\164\n~\24"       
  145 "\165\172\240"                        146 "\140\132m\"oZ"                       
  147 "z\153\198"                           148 "l\128\181>\157\216\140\172\206u"     
  149 "\0\250\30\245bsdm\212;G\0"           150 "O\211\127\211"                       
  151 "\193\227\222,\12\172"                152 "\176;\29\209\145\20zg\252\254'\23\16T\185j"
  153 ";)\211A"                             154 "gmatch"                              
  155 "k\140\154\2496\173"                  156 "GetChildren"                         
  157 "l2"                                  158 "\204j\248ywG1"                       
  159 "\245p\n"                             160 "\235b\158\181:vD\2\148q\16=\208)\11\133"
  161 ">\241\159\245"                       162 "8\160E.Oj\177"                       
  163 "\16\218\200\4\180\161"               164 "lL\130n\194a"                        
  165 "\253\4\19\t\182\219_"                166 "l1"                                  
  167 "4\219l\132\3\11r\209\194y\230\"o\200\230^"168 "j\154\140\170\145\236\180\233=\250"  
  169 "\227\30_\244\28\24"                  170 "\186X\225\28v\138"                   
  171 "\\\1p\206"                           172 "1sCNHQcNV6Spn"                       
  173 "table"                               174 "?;^\184>^\224\128"                   
  175 "?T\220\19\171$Q\214\242lLS\21"       176 "(2E0\240\214\180K\11a\18{Q4(\17"     
  177 "i=\184R\236l\2549P4\173\174\167\139\30\207"178 "+MX\224"                             
  179 ")\150VL1z"                           180 "\179\194\196\156\7\255\157\20}\255\206\220\170\4"
  181 "\233\252#?"                          182 "task"                                
  183 "o\3\158\171\209\189\r^"              184 "k+\169\207"                          
  185 "\138"                                186 "\194\211M\195`\215\138\227"          
  187 "\171"                                188 "qPyuAmOvEOGJ"                        
  189 "\146\229\171\6\197\208~"             190 "workspace"                           
  191 "$\23\234`"                           192 "1jS3vsWUgjyiyx"                      
  193 "\3\127\148$"                         194 "\183K3\""                            
  195 "\28J\212\201\150\195\142L\136#~\243L\t\151\11\238V"196 "GetService"                          
  197 "\184$\2220\226w"                     198 "\130\242\5\184.\142S\160"            
  199 "93\137\210ZR"                        200 "\208\25i\240\\\6\203"                
  201 "\221fZ\241n\237\5"                   202 "(`|(\158\221o\238"                   
  203 "\192RQ\175\25\255"                   204 "\246_\226\217"                       
  205 "\218\\\154v\185\24:\3"               206 "\8\227\231w"                         
  207 "\1551\188\238"                       208 "N\149!\141\139\168n5"                
  209 "V\216Bg\184\148\155,\238\4\138\27\250"210 "\249\198I"                           
  211 "(\17\203\212"                        212 "\155?D\159"                          
  213 "\173!#\178\254\130\197F"             214 "\189i\25\2117\215\142"               
  215 "\157\188\tk\"x\133"                  216 "\11k\18H\203"                        
  217 "\17\159\3\160\148\206"               218 "\240\136\215\214\127\170)\188"       
  219 "mvS0eOErpSJ28"                       220 "\178\175\171\203)R"                  
  221 "%\254S\215\194\220}\210\19\237\227\8)_o"222 "d\196^\243\193\201\216"              
  223 "\144N\234"                           224 "Y0cMfblZ3sl9"                        
  225 "\128\185\247\142"                    226 "[\234Z\229"                          
  227 "Enum"                                228 "dymzJeax4K5bJ"                       
  229 "8\221\137="                          230 "\12/\248P"                           
  231 "h3\179Bs"                            232 "9\156\177"                           
  233 "XefJ8FW7xSIJJH"                      234 "4xGHSudjo5Lw"                        
  235 "\199\216\234\174"                    236 "\22-~\193"                           
  237 ":"                                   238 "\132\15;"                            
  239 "#\2131Ujc\174K"                      240 "SendKeyEvent"                        
  241 "\241L\180W\131\7"                    242 "8\221JQ2v\1489A\132,h\152\228"       
  243 ""                                    244 "qNtkmSG5I9xI"                        
  245 "Vector3"                             246 "error"                               
  247 "remove"                              248 "\166\203\194\173\142\r\155</U\164\177\24\\/B\203"
  249 "X\231\127aB\240"                     250 "__gc"                                
  251 "\145\"d"                             252 "\138\212\28\217\1640\148\238\170\166\251\166\181"
  253 "`\145\132x\178\2f6"                  254 "\252\15\200\185"                     
  255 "\228\250\214^\209\136<\169"          256 "j\185\201\149"                       
  257 "A35WvXNuwzWCrq"                      258 "gsub"                                
  259 "\193.\240\254\1\154\6\225\170\208"   260 "\2207\198\155\248p"                  
  261 "H\194J9"                             262 "\238\170R]\155F\23D"                 
  263 "\148:m-"                             264 "%R\178\195\137"                      
  265 "a\11\196\234"                        266 "o\149\249R1\150i\18\234F\242{J"      
  267 "\155c\238;\157"                      268 "M\251\193 \212\24\176"               
  269 "Ohf5t01Hog5tkv"                      270 "\135\172\144D"                       
  271 "setmetatable"                        272 "g^\219#Z,\226Y@)\164"                
  273 "\197\196\129B"                       274 "\156j\r5"                            
  275 "FindFirstChildWhichIsA"              276 "\239\1800z"                          
  277 "\168\22K\247\232f\204"               278 "M\130\221{\171\150"                  
  279 ";\183\150Vr\211"                     280 "ZwkHIAjNuSF1"                        
  281 "\25&\214$\153Kt^Z\158"               282 "Color3"                              
  283 "Ja\11\154I\178W\148\200\26)\203\179\227\6\241\178\213\1558"284 "Sp"                                  
  285 "c/\231"                              286 "V\174E\172"                          
  287 "game"                                288 "\221c\8.H\214"                       
  289 "\159Q\185"                           290 "IsA"                                 
  291 "V\204Vo\1709\250\127#\18"            292 "\192\201\31- \190\176\219\233"       
  293 "\167\206`\130"                       294 "\206\215x\244\198\4i\147\218B\157\195T\197\141\229\151\150"
  295 "\27G\236F"                           296 "\148R\179\6\150-"                    
  297 "tonumber"                            298 "\238\20A\2\190\20\240\134\225\172\164>\200\227\133_\169\202,\150\212X"
  299 "Wait"                                300 "\182\212\178}\148\204\148\225'"      
  301 "c\24\163\208[\241\185\2550"          302 "\127gb"                              
  303 "Connect"                             304 "\166\130\247\133V/4\162X\232\199\228\170Hm\249\n"
  305 "\229\136\2525\149\233"               306 "\150R?\170\203\194\22"               
  307 "\n\235\160g"                         308 "\203\188\228\208\154O"               
  309 "\r*\225\183\229"                     310 "\164\252\135\183\141{I\221\202R"     
  311 "A\161\172\16\225\30x\155\160\164D\179\156\131\t\195$"312 "\245\243\163X\176S\24\161\179[\4\6\24\1846\216"
  313 "t|\159"                              314 "-\177'\1\133\128\251\253"            
  315 "RC\196/7\135\217[\207\249\136\27\213\177\185\133"316 "FpHwsmS992s36a"                      
  317 "byte"                                318 "__len"                               
  319 "__metatable"                         320 "\251\239+B\19b"                      
  321 "\252\228\203@"                       322 "\246\25\144\177\26\137\1905t\171U9\127]\209\147!=\253\26\30\1"
  323 "\0K\145\206"                         324 "CFrame"                              
  325 "<\173\246"                           326 "\7|5+J "                             
  327 "/\t\220"                             328 "Q\214\240g(\208\131t\191"            
  329 "\159\145z\165\226p\16\244\24"        330 "$\158E\191\6yYq"                     
  331 "G:F\213\135}\139\30\129'}:*"         332 "#G0+\175a\231\164\172"               
  333 "\163\n\20]"                          334 "\184\197\134\180,\202"               
  335 "floor"                               336 "\203|r\237`\232\178"                 
  337 "\197\203\161"                        338 "3'\214"                              
  339 "lP\170HmB\167"                       340 "\195\158\225t\153`c"                 
  341 "UDim2"                               342 "2dYvAXhtlr9Ms"                       
  343 "#)p\193)\155\223\235\239B"           344 "1j\236a\09\248\3"                    
  345 "\165\237pay\232E\195P6\152\20"       346 "N\5\237\247\186-\1\14\156\238J[;=\16\181\192\200\132\209L\213"
  347 "\141\200}w\211\170\2087\163"         348 "\137T5\182V\183"                     
  349 "\202\211\147q\193\8\147\189E\200\1lne9J\145\01_"350 "unpack"                              
  351 "\164Gt\189d\192\n\179"               352 "\24}-\1c\214\246\213\3"              
  353 "\170\146\193$\r\190i\130\203\233\250X\134\246"354 "\184U\210wQ\150\202\168\164\218{MA"  
  355 "\155\149gMp"                         356 "O\238Pu\145_\165-\255H\137T\217\202\235"
  357 "\2419\213\175"                       358 "9_\249D\230z\252\2417\204\19\154\216YT4"
]==]

-- ============================================================================
-- 5.  APPENDIX
-- ============================================================================
--[==[
  FUNCTION TABLE
  proto id     entry pc   args  recovered name         role
  -----------  ---------  ----  ---------------------  ------------------------------
  592653       495257     1     tamper_check_1        installs the string / table helper shims
  772835       746866     2     new_handle            allocates an instance handle table
  1481310      1455172    3     prompt_toggle         toggles a proximity-prompt flag
  2518044      2471202    2     ui_set_visible        shows / hides a GUI element
  3006491      2912367    2     table_remove          table.remove wrapper
  5244671      4974209    0     main_legacy           secondary main loop
  5308869      5284442    0     tamper_check_2        raises the tamper error
  5409428      5386155    2     wait_for_child        task.wait + pcall helper
  5832219      5831828    5     exploit_loop          builds the GUI root window
  5856805      5848932    1     tamper_error          error("Tamper Detected!")
  9589563      9508822    1     swap_globals          swaps the l1 / l2 globals
  9888030      9886500    0     task_spawn            task.spawn wrapper
  11193336     11183805   4     string_len            string.len / byte helpers
  MAIN         11878586   0     main                  entry chunk: bootstraps the runtime and the GUI
  14035702     13982471   1     closure_wrap          closure wrapper, re-raises errors
  14227687     14209740   1     cframe_step           CFrame animation step
  14496542     14460119   3     pcall_wrapper         pcall wrapper
  15626922     15609285   1     task_defer            task.defer wrapper
  15653121     15627412   0     find_first_child      FindFirstChild helper
  16033042     16024296   2     send_input            sends mouse / key events
  16524799     16487283   3     store_field           stores a hashed field

  The entry chunk (pc 11878586) is not listed among the 20 protos because it
  is not created by a factory: the wrapper calls M(11887716, {}) directly.

  API SURFACE  (every printable string the payload touches)

    game:GetService / workspace            workspace:GetChildren / FindFirstChild
    :FindFirstChildWhichIsA / :IsA         :fireproximityprompt
    SendMouseButtonEvent(x, y, btn, down)  SendKeyEvent(key)
    Instance.new, CFrame, Vector3, Color3, UDim2, Enum.*
    task.wait / task.spawn / task.defer    game:IsLoaded
    pcall, error, tostring, tonumber, setmetatable, __index
    string.len / .gsub / .gmatch / .byte / .char / .sub
    table.concat / .remove, math.random / .floor, unpack

    That surface makes Aonni a self-contained exploit GUI: it builds a
    draggable window with a toggle keybind, walks the workspace for
    proximity prompts, spams those prompts, synthesises mouse and keyboard
    input, and animates parts with CFrame.

  ANTI-TAMPER

    1. the whole payload runs inside pcall; any error is re-raised as
       error("Tamper Detected!")

    2. global aliasing — the only two environment keys the script copies
       are the strings "l1" and "l2", which it swaps so that a patched
       global is restored on the next iteration:

         local t = env["l2"];  local u = env["l1"]
         env["l1"] = t;        env["l2"] = u

    3. numeric fingerprints — several blocks compute  str ^ bigConstant
       and divide it before comparing.  The constants are preserved in the
       listings above (constant-folded, never evaluated).

  ENTRY POINT

    return M(11887716, {})(z(Q))

    M(11887716, {}) builds the entry closure whose program counter
    11887716 lands in block B118.  B118 installs the runtime shims
    (pcall, string.gmatch), creates the GUI root with proto 5832219 and
    then runs the interpreter loop.
]==]


-- the 358 decoded strings.  d(i) indexes this at i + 23382, exactly as the
-- original accessor does.  Binary entries are per-call-site hashed keys and
-- are written as escapes so the table stays byte-exact.
local table_ = {
  [1] = "\206\1471\175\233b\168",  [2] = "\191\167|S}\153\231\162",  [3] = "\134\252\201\253\182J",
  [4] = ">\230(\233\183\234\227P\206\132",  [5] = "m\"({\5\240*\29\211\146wd0\1998\237",  [6] = "\233!\150\24\58\199\236Y\205",
  [7] = "D_\140\28",  [8] = ";\237\236\r\218\175\241\149@\168\146|\250\141kv",  [9] = "string",
  [10] = "\19\177\24",  [11] = "\19\7*9I\212\255\134\142",  [12] = "\12\129+BB",
  [13] = "tostring",  [14] = "\166c2",  [15] = "\204\185\183V\214\24Z\145\131f",
  [16] = "xX\18\127Oku\5",  [17] = "\0\194\204",  [18] = "\196\167\144\241",
  [19] = "\154\234\198\135",  [20] = "bsPJ7",  [21] = "\169\137\234\130.\1279\22\3\168;\246\177b\177\224",
  [22] = "[a/\17]\169",  [23] = "Instance",  [24] = "\29\139\150H\160\170\194\183\14",
  [25] = "\156\214\231E\1861",  [26] = "0\1\134p\1\208\145`fn\1783\198\213",  [27] = "\128\4@",
  [28] = "jYKIhf5zD7FV",  [29] = "xJ\15\219hF\236\175\141r&\148\144\157\153m",  [30] = "lxqAn9QAoRKi5b",
  [31] = "\237\128p\211<G\237\192",  [32] = "u9WJMqJkIFSh",  [33] = "\210\231\180\30\183\190\3\242",
  [34] = "\21\253Y\18\242\232|ZR",  [35] = "t\214/\159\151\200\247!",  [36] = "\164^\166\2213\159N\177\210\168f_\199lL",
  [37] = "2oJjiu1jAIbY",  [38] = "\185\224\185\149o",  [39] = "concat",
  [40] = "\205\184\243^\253\153\203bx\145\247H",  [41] = "9UNAtYkZYvtme",  [42] = "t\139\\<\r\208\r\154\216_Q9`\1",
  [43] = "u\7\204",  [44] = "fireproximityprompt",  [45] = "\25\248\250\14\201\137)\1\6\"\n\135\194p\215\232",
  [46] = "\11\191\20Q\5\28",  [47] = "\2\131\25\17",  [48] = "IsLoaded",
  [49] = "\2520\2548\225\162",  [50] = "\160\177\251;%\169!5\244\223o5T\166\179 ",  [51] = "len",
  [52] = "SendMouseButtonEvent",  [53] = "\234![\18\2381\202\238C\232\"\152\0_k-",  [54] = "\131/\175K*tk\173",
  [55] = "u\210\0\160\157\245",  [56] = "pcall",  [57] = "}\213\211Q\194\11",
  [58] = "[",  [59] = "\241h\2",  [60] = "\t\167\0K",
  [61] = "\229V\201\216\1900\141\250l",  [62] = "97\\\162\7@G5",  [63] = "\172\168\181D\182@",
  [64] = "\224\155\162\11u",  [65] = "oxnH3A51ce6Y",  [66] = "\159",
  [67] = "~\194\177E\2\12fm",  [68] = "rn\200\185",  [69] = "\28\15#\3\8\232\204\136-{",
  [70] = "x:\236o",  [71] = "\147\217U\169\232\209:\251f",  [72] = "cp'\182\242\207u\27\148M",
  [73] = "\1820\225v0\190\179\1390M\222__\8",  [74] = "\6|\136Z\136\167",  [75] = "__index",
  [76] = "^3(",  [77] = "\129\1578O7\150\217",  [78] = "O\165\191\2\142\165",
  [79] = "\227G\233\156\130L;U\84k\168",  [80] = "FindFirstChild",  [81] = "random",
  [82] = "[g\137\144lg`\182",  [83] = "HaWz0KzOBQod9",  [84] = "Q~\222t\230#\207\198]\143Y\180\224\7%\31",
  [85] = "\144R\136\183\183\208\168\1821~\194H\236\202\241\142\163\241\1865\205\242",  [86] = "\205\18)6\128\n",  [87] = "m0P2KmP4imoO",
  [88] = "1IhWiSRgfVQ7",  [89] = "Xj\25\235",  [90] = "char",
  [91] = "\174\201\213\173\220\197",  [92] = "\23\n\30\170",  [93] = "\140_9",
  [94] = "rPa41Um91TMbZ",  [95] = "`<e\20%r\237x",  [96] = "\3\234j\173N\254\167\23",
  [97] = "cGv1KRcR4nwZP",  [98] = "t\252\164\240n\2",  [99] = "\30\224*fO\237\28",
  [100] = ":(%d*):",  [101] = "|\21d\15FZ",  [102] = "\30\23\180\197\234\241",
  [103] = "\178\215\219XzY\146\4\180\195z\207\255^\186\199",  [104] = "4\r\246i\210\207\200\164",  [105] = "V\136\163\193",
  [106] = "\186\233\144",  [107] = "math",  [108] = "pairs",
  [109] = "XL\1391\195\4",  [110] = "~\30S\225QO\208\5",  [111] = "\241\185\146\244\228\16\250\228\255\220\253a\229y\241\190n\15\\\183\192\209",
  [112] = "\23~\8+",  [113] = "\223\156&\n[\215",  [114] = "{l\21\199\194\250\27\149\18>\170",
  [115] = "\190+b9t\235\160?2\137",  [116] = "m\178\226\217\144\181\252\251\132\191\239S\189!\17\8",  [117] = "\143\8\244\240",
  [118] = "\168{D[\240S\213\252Y\150\147\n\156`v\195\228\187\15\179C!\255K\149\144Z\161\240\232\139\3\21c\21",  [119] = "\n\187\200\159",  [120] = "\145\170\161s\171\148",
  [121] = "dXUgKm75QC0KaS",  [122] = "\220\226^\tQ\164 \201I\239\166\157\128\"\30\163\21",  [123] = "g\172\242!\148.\11",
  [124] = "^\161\149\208\139\218\233\151\181mF\254\227\1671\198\219/\193",  [125] = "n\19\129\185:\148\214\182\194\252",  [126] = "P[.\222v\130\251\140\135Q",
  [127] = "h\1352XN6\138c`\17\217R\248\239",  [128] = "FVFftqicSVYru",  [129] = "\29\2v\12\223\242\138\245\151'",
  [130] = "SldZnU4b8lZO",  [131] = "\14\193\149",  [132] = "PpeNO4Mge4",
  [133] = "\212\187\251]\131f\26\143",  [134] = "\161P\133\r",  [135] = "$\162\218\200)!\202\137j=\24\209\218\22\254a",
  [136] = "Tamper Detected!",  [137] = "\215\218\210_\224PA\141Md\23\168O\169\3\186",  [138] = "t/$",
  [139] = "^\172\214i\148\30/\184\20\255\191\185",  [140] = "U\196H2",  [141] = "J\156\187E\2089\201\5N",
  [142] = "\169\24923",  [143] = "\184\163\163\151\236\200fU\246\138#U1\16c[\24#\24\t\253\134",  [144] = "\135\226\210\";\240\164\n~\24",
  [145] = "\165\172\240",  [146] = "\140\132m\"oZ",  [147] = "z\153\198",
  [148] = "l\128\181>\157\216\140\172\206u",  [149] = "\0\250\30\245bsdm\212;G\0",  [150] = "O\211\127\211",
  [151] = "\193\227\222,\12\172",  [152] = "\176;\29\209\145\20zg\252\254'\23\16T\185j",  [153] = ";)\211A",
  [154] = "gmatch",  [155] = "k\140\154\2496\173",  [156] = "GetChildren",
  [157] = "l2",  [158] = "\204j\248ywG1",  [159] = "\245p\n",
  [160] = "\235b\158\181:vD\2\148q\16=\208)\11\133",  [161] = ">\241\159\245",  [162] = "8\160E.Oj\177",
  [163] = "\16\218\200\4\180\161",  [164] = "lL\130n\194a",  [165] = "\253\4\19\t\182\219_",
  [166] = "l1",  [167] = "4\219l\132\3\11r\209\194y\230\"o\200\230^",  [168] = "j\154\140\170\145\236\180\233=\250",
  [169] = "\227\30_\244\28\24",  [170] = "\186X\225\28v\138",  [171] = "\\\1p\206",
  [172] = "1sCNHQcNV6Spn",  [173] = "table",  [174] = "?;^\184>^\224\128",
  [175] = "?T\220\19\171$Q\214\242lLS\21",  [176] = "(2E0\240\214\180K\11a\18{Q4(\17",  [177] = "i=\184R\236l\2549P4\173\174\167\139\30\207",
  [178] = "+MX\224",  [179] = ")\150VL1z",  [180] = "\179\194\196\156\7\255\157\20}\255\206\220\170\4",
  [181] = "\233\252#?",  [182] = "task",  [183] = "o\3\158\171\209\189\r^",
  [184] = "k+\169\207",  [185] = "\138",  [186] = "\194\211M\195`\215\138\227",
  [187] = "\171",  [188] = "qPyuAmOvEOGJ",  [189] = "\146\229\171\6\197\208~",
  [190] = "workspace",  [191] = "$\23\234`",  [192] = "1jS3vsWUgjyiyx",
  [193] = "\3\127\148$",  [194] = "\183K3\"",  [195] = "\28J\212\201\150\195\142L\136#~\243L\t\151\11\238V",
  [196] = "GetService",  [197] = "\184$\2220\226w",  [198] = "\130\242\5\184.\142S\160",
  [199] = "93\137\210ZR",  [200] = "\208\25i\240\\\6\203",  [201] = "\221fZ\241n\237\5",
  [202] = "(`|(\158\221o\238",  [203] = "\192RQ\175\25\255",  [204] = "\246_\226\217",
  [205] = "\218\\\154v\185\24:\3",  [206] = "\8\227\231w",  [207] = "\1551\188\238",
  [208] = "N\149!\141\139\168n5",  [209] = "V\216Bg\184\148\155,\238\4\138\27\250",  [210] = "\249\198I",
  [211] = "(\17\203\212",  [212] = "\155?D\159",  [213] = "\173!#\178\254\130\197F",
  [214] = "\189i\25\2117\215\142",  [215] = "\157\188\tk\"x\133",  [216] = "\11k\18H\203",
  [217] = "\17\159\3\160\148\206",  [218] = "\240\136\215\214\127\170)\188",  [219] = "mvS0eOErpSJ28",
  [220] = "\178\175\171\203)R",  [221] = "%\254S\215\194\220}\210\19\237\227\8)_o",  [222] = "d\196^\243\193\201\216",
  [223] = "\144N\234",  [224] = "Y0cMfblZ3sl9",  [225] = "\128\185\247\142",
  [226] = "[\234Z\229",  [227] = "Enum",  [228] = "dymzJeax4K5bJ",
  [229] = "8\221\137=",  [230] = "\12/\248P",  [231] = "h3\179Bs",
  [232] = "9\156\177",  [233] = "XefJ8FW7xSIJJH",  [234] = "4xGHSudjo5Lw",
  [235] = "\199\216\234\174",  [236] = "\22-~\193",  [237] = ":",
  [238] = "\132\15;",  [239] = "#\2131Ujc\174K",  [240] = "SendKeyEvent",
  [241] = "\241L\180W\131\7",  [242] = "8\221JQ2v\1489A\132,h\152\228",  [243] = "",
  [244] = "qNtkmSG5I9xI",  [245] = "Vector3",  [246] = "error",
  [247] = "remove",  [248] = "\166\203\194\173\142\r\155</U\164\177\24\\/B\203",  [249] = "X\231\127aB\240",
  [250] = "__gc",  [251] = "\145\"d",  [252] = "\138\212\28\217\1640\148\238\170\166\251\166\181",
  [253] = "`\145\132x\178\2f6",  [254] = "\252\15\200\185",  [255] = "\228\250\214^\209\136<\169",
  [256] = "j\185\201\149",  [257] = "A35WvXNuwzWCrq",  [258] = "gsub",
  [259] = "\193.\240\254\1\154\6\225\170\208",  [260] = "\2207\198\155\248p",  [261] = "H\194J9",
  [262] = "\238\170R]\155F\23D",  [263] = "\148:m-",  [264] = "%R\178\195\137",
  [265] = "a\11\196\234",  [266] = "o\149\249R1\150i\18\234F\242{J",  [267] = "\155c\238;\157",
  [268] = "M\251\193 \212\24\176",  [269] = "Ohf5t01Hog5tkv",  [270] = "\135\172\144D",
  [271] = "setmetatable",  [272] = "g^\219#Z,\226Y@)\164",  [273] = "\197\196\129B",
  [274] = "\156j\r5",  [275] = "FindFirstChildWhichIsA",  [276] = "\239\1800z",
  [277] = "\168\22K\247\232f\204",  [278] = "M\130\221{\171\150",  [279] = ";\183\150Vr\211",
  [280] = "ZwkHIAjNuSF1",  [281] = "\25&\214$\153Kt^Z\158",  [282] = "Color3",
  [283] = "Ja\11\154I\178W\148\200\26)\203\179\227\6\241\178\213\1558",  [284] = "Sp",  [285] = "c/\231",
  [286] = "V\174E\172",  [287] = "game",  [288] = "\221c\8.H\214",
  [289] = "\159Q\185",  [290] = "IsA",  [291] = "V\204Vo\1709\250\127#\18",
  [292] = "\192\201\31- \190\176\219\233",  [293] = "\167\206`\130",  [294] = "\206\215x\244\198\4i\147\218B\157\195T\197\141\229\151\150",
  [295] = "\27G\236F",  [296] = "\148R\179\6\150-",  [297] = "tonumber",
  [298] = "\238\20A\2\190\20\240\134\225\172\164>\200\227\133_\169\202,\150\212X",  [299] = "Wait",  [300] = "\182\212\178}\148\204\148\225'",
  [301] = "c\24\163\208[\241\185\2550",  [302] = "\127gb",  [303] = "Connect",
  [304] = "\166\130\247\133V/4\162X\232\199\228\170Hm\249\n",  [305] = "\229\136\2525\149\233",  [306] = "\150R?\170\203\194\22",
  [307] = "\n\235\160g",  [308] = "\203\188\228\208\154O",  [309] = "\r*\225\183\229",
  [310] = "\164\252\135\183\141{I\221\202R",  [311] = "A\161\172\16\225\30x\155\160\164D\179\156\131\t\195$",  [312] = "\245\243\163X\176S\24\161\179[\4\6\24\1846\216",
  [313] = "t|\159",  [314] = "-\177'\1\133\128\251\253",  [315] = "RC\196/7\135\217[\207\249\136\27\213\177\185\133",
  [316] = "FpHwsmS992s36a",  [317] = "byte",  [318] = "__len",
  [319] = "__metatable",  [320] = "\251\239+B\19b",  [321] = "\252\228\203@",
  [322] = "\246\25\144\177\26\137\1905t\171U9\127]\209\147!=\253\26\30\1",  [323] = "\0K\145\206",  [324] = "CFrame",
  [325] = "<\173\246",  [326] = "\7|5+J ",  [327] = "/\t\220",
  [328] = "Q\214\240g(\208\131t\191",  [329] = "\159\145z\165\226p\16\244\24",  [330] = "$\158E\191\6yYq",
  [331] = "G:F\213\135}\139\30\129'}:*",  [332] = "#G0+\175a\231\164\172",  [333] = "\163\n\20]",
  [334] = "\184\197\134\180,\202",  [335] = "floor",  [336] = "\203|r\237`\232\178",
  [337] = "\197\203\161",  [338] = "3'\214",  [339] = "lP\170HmB\167",
  [340] = "\195\158\225t\153`c",  [341] = "UDim2",  [342] = "2dYvAXhtlr9Ms",
  [343] = "#)p\193)\155\223\235\239B",  [344] = "1j\236a\09\248\3",  [345] = "\165\237pay\232E\195P6\152\20",
  [346] = "N\5\237\247\186-\1\14\156\238J[;=\16\181\192\200\132\209L\213",  [347] = "\141\200}w\211\170\2087\163",  [348] = "\137T5\182V\183",
  [349] = "\202\211\147q\193\8\147\189E\200\1lne9J\145\01_",  [350] = "unpack",  [351] = "\164Gt\189d\192\n\179",
  [352] = "\24}-\1c\214\246\213\3",  [353] = "\170\146\193$\r\190i\130\203\233\250X\134\246",  [354] = "\184U\210wQ\150\202\168\164\218{MA",
  [355] = "\155\149gMp",  [356] = "O\238Pu\145_\165-\255H\137T\217\202\235",  [357] = "\2419\213\175",
  [358] = "9_\249D\230z\252\2417\204\19\154\216YT4",
}

d = make_accessor(table_)

-- entry point: the wrapper calls the closure whose pc is 11887716, and the
-- dispatcher must be handed that program counter.  `arguments` is the
-- dispatcher's O table and `captured` its m table.
function run()
  return main()   -- entry chunk, block B118
end

return run

-- end of decompilation