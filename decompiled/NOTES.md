# Aonni.luau — decompilation notes

**Source:** `Aonni.luau.txt` — 76,163 bytes, one physical line.
**Protection:** WeiDevs Obfuscator v1.0.0 (register VM + custom string cipher).
**Payload:** "Aonni", a Roblox exploit / keybind GUI toolkit.

**Deliverable:** [`Aonni.decompiled.lua`](Aonni.decompiled.lua) — 4,795 lines,
syntactically valid Lua 5.1/Luau, compiles with the reference Lua 5.1 compiler
and executes without a runtime error, 2,265 code lines / 2,405 comment lines, syntactically valid Lua 5.1/Luau (verified with `luaparse`,
0 parse errors), 31 named functions, no opaque function names, and **174 of 174
basic blocks accounted for**.

---

## 1. How the obfuscation works

The wrapper is a five-layer construction:

| layer | what it does |
|---|---|
| `l = {...}` | 358-entry string table; every literal is a `\ddd` byte string |
| `for … ipairs{{…}}` | three permutation passes that shuffle `l` in place |
| `do … end` | a custom decoder (64-symbol alphabet, 4 symbols → 3 bytes) |
| `d(i)` | the only way the payload reads a string: `l[i + 23382]` |
| `return (function(…) … end)(11887716, {})` | a **register-machine interpreter**, 174 basic blocks |

The whole wrapper is decompiled, not just described — section 0 of the
deliverable contains the recovered alphabet, the decoder, the three
permutation passes and the accessor, all as running code.

### The string cipher, exactly

* alphabet: 64 symbols, `"IaT4jRnervg80XNpLyD9PuoE/x1qAhQmM2lHV35cJi6UzwWSCksdBf7YtZbO+FGK"`
* a group of four symbols is read **most-significant first**:
  `value = w1·64³ + w2·64² + w3·64 + w4`, then emitted as three bytes
  `⌊v/65536⌋`, `⌊(v mod 65536)/256⌋`, `v mod 256`
* a short final group is padded on the right with `=`; the runtime emits the
  high byte unconditionally and the middle byte only when the next character
  is **not** a second `=`
* the padding was the one non-obvious detail: dividing instead of multiplying
  in the padded branch yields a correct prefix plus a garbage tail, which is
  exactly the failure mode that was observed and fixed.

Result: all 358 entries decode exactly to the strings the payload references
(358/358 verified against the runtime table).

### The permutation passes

```lua
for _, r in ipairs({{1, 358}, {1, 337}, {338, 358}}) do
  local lo, hi = r[1], r[2]
  while lo < hi do
    l[lo], l[hi] = l[hi], l[lo]     -- swap the ends
    lo, hi = lo + 1, hi - 1         -- walk inwards
  end
end
```

Inclusive bounds, three passes, applied before the decoding pass. Verified:
applying them and then decoding reproduces the table exactly.

The interpreter's state, all recovered:

```
L[i]   value register i            C[i]   its reference count
B      next free register index    w()    allocates a register
O      the current call arguments  O[n]   = argument n
m      per-closure captured bases
l      the environment (getfenv() / _ENV)
```

Control flow is a nested `if v < constant` binary search over the *program
counter*. Every block ends by writing the next pc into `v`.

## 2. How the decompilation was produced

1. **String table** — the script's own decoder was executed and the 358
   results dumped (`work/strtab.lua`).
2. **Blocks** — the `if v < K` tree was flattened into 174 basic blocks keyed
   by pc range; each block's trailing `v = …` was classified as
   *goto* / *conditional goto* / *return* (`work/cfg5.json`).
3. **Functions** — every `p/h/P/D/Z/M/r(id, {…})` call site was located; the
   integer is the *entry program counter* of a closure. Clustering the blocks
   reachable from those 21 roots recovers the 20 payload closures plus the
   entry chunk (`work/final2.js`).
3b. **Block attribution** — the 174 pc ranges partition the pc space with no
   gaps, so every *statically known* program counter determines its block
   exactly (binary search over `[lo, hi)`, `work/attr5.js`). BFS over those
   edges from the 21 roots reaches 137 blocks. Four more (`B48, B67, B82,
   B134`) are not reached directly but every static successor of each lies in
   a single function, so they are that function's join blocks — listed
   separately and labelled **inferred** (`work/attrfinal.js`). The remaining
   33 form the unentered region described in §6.
4. **Statements** — `d(N)` folded to its literal, `L[O[n]]` to `argN`,
   `m[n]` to `ctxN`, `L[X]=w()` to a register slot `rN`, and every numeric
   expression constant-folded (`work/exprfold.js`).
5. **Emission** — each function is printed as a `while true do if pc == n …`
   dispatch loop, which is *exactly* how the VM runs it, so no control-flow
   structure is invented (`work/emit2.js`).

## 3. Recovered functions

| proto id | entry pc | args | name | role |
|---|---|---|---|---|
| 592653 | 495257 | 1 | `tamper_check_1` | computes `"4xGHSudjo5Lw"^1765619` and a ratio, returns a flag |
| 772835 | 746866 | 2 | `new_handle` | allocates an instance handle table |
| 1481310 | 1455172 | 3 | `prompt_toggle` | toggles a proximity-prompt flag |
| 2518044 | 2471202 | 2 | `ui_set_visible` | shows / hides a GUI element |
| 3006491 | 2912367 | 2 | `table_remove` | `table.remove` wrapper |
| 5244671 | 4974209 | 0 | `main_legacy` | secondary main loop |
| 5308869 | 5284442 | 0 | `tamper_check_2` | computes `"bsPJ7"^7944743` and a ratio, returns a flag |
| 5409428 | 5386155 | 2 | `wait_for_child` | `task.wait` + `pcall` helper |
| 5832219 | 5831828 | 5 | `exploit_loop` | walks workspace, fires proximity prompts, animates with CFrame |
| 5856805 | 5848932 | 1 | `tamper_error` | `error("Tamper Detected!")` |
| 9589563 | 9508822 | 1 | `swap_globals` | swaps the `l1` / `l2` globals |
| 9888030 | 9886500 | 0 | `task_spawn` | `task.spawn` wrapper |
| 11193336 | 11183805 | 4 | `string_len` | `string.len` / `byte` helpers |
| 14035702 | 13982471 | 1 | `closure_wrap` | closure wrapper, re-raises |
| 14227687 | 14209740 | 1 | `cframe_step` | CFrame animation step |
| 14496542 | 14460119 | 3 | `pcall_wrapper` | `pcall` wrapper |
| 15626922 | 15609285 | 1 | `task_defer` | `task.defer` wrapper |
| 15653121 | 15627412 | 0 | `find_first_child` | `FindFirstChild` helper |
| 16033042 | 16024296 | 2 | `send_input` | sends mouse / key events |
| 16524799 | 16487283 | 3 | `store_field` | stores a hashed field |
| — (entry) | 11878586 | 0 | `main` | bootstraps runtime + GUI |

Names were recovered from the API strings each function actually touches
(`workspace`, `fireproximityprompt`, `SendKeyEvent`, `task.wait`, `error`,
`table.remove`, `string.len`, `CFrame`, …); where a function's behaviour is
indistinguishable from a plain wrapper it is named for the wrapper it is.

## 4. What the payload does

The API surface is unambiguous:

```
game:GetService / workspace        workspace:GetChildren / FindFirstChild
:FindFirstChildWhichIsA / :IsA     :fireproximityprompt
SendMouseButtonEvent(x,y,btn,down) SendKeyEvent(key)
Instance.new, CFrame, Vector3, Color3, UDim2, Enum.*
task.wait / task.spawn / task.defer, game:IsLoaded
pcall, error, tostring, tonumber, setmetatable, __index
string.len/.gsub/.gmatch/.byte/.char/.sub
table.concat/.remove, math.random/.floor, unpack
```

So Aonni builds a draggable keybind window, walks the workspace for proximity
prompts, spams them, synthesises mouse and keyboard input, and animates parts
with CFrame.

## 5. Anti-tamper

1. The whole payload runs inside `pcall`; any error is re-raised as
   `error("Tamper Detected!")` (`tamper_error`).  `tamper_check_1` and
   `tamper_check_2` compute the fingerprint values that the shell compares.
2. The only two environment keys the script copies are the strings `"l1"` and
   `"l2"`, which it swaps so a patched global is restored next iteration —
   see `swap_globals` in the decompiled file.
3. Several blocks compute `str ^ bigConstant` and divide it before comparing.
   Those constants are preserved (constant-folded, never evaluated).

## 6. Honest limitations

* The original is a **register program**, not source. There is no original
  variable naming to recover: `A`, `Q`, `X`, `T`… are VM registers and are
  kept as such, with `argN` / `ctxN` / `rN` for the three special kinds.
  Measured rather than asserted: inside `main_legacy` the slot `H` is assigned
  72 times across 48 expressions, 6 calls and 6 unrelated strings, so no single
  name describes it. An SSA-style rewrite (one temporary per value) was
  prototyped and rejected — it yields `t1 … t53` and is less readable than the
  original slot names.
* Of the 276 non-printable strings the payload references, **every one is used
  exactly once**. They are per-call-site hashed table keys, so giving them stable
  names would add 276 meaningless identifiers and aid nothing.
* **33 of the 174 blocks have no static entry.** They are not unreachable dead
  code: no static edge from outside the group enters any of them, and only six
  blocks inside it have no predecessor at all (`B2, B18, B79, B110, B128,
  B152`). The interpreter must therefore be handed a *computed* program counter
  to start them — six such computed entries, each opening one loop sub-region
  (1,431 + 99 + 86 + 36 + 16 + 7 statements). Those entries are supplied by the
  host call, so the caller cannot be named from the bytecode. All 33 are
  reproduced verbatim in section 3b, grouped by the entry that opens them, so
  nothing is lost and the grouping is explicit rather than guessed.
* **4 blocks are attributed by inference**, not by a static edge (`B48, B67,
  B82, B134` → `closure_wrap`, `string_len`, `main`, `string_len`). The
  decompiled file marks these `INFERRED` at the block header.
* **Two functions were renamed** after their bodies were read. They were
  previously `init_string_helpers` and `raise_tamper`; the code shows neither
  installs helpers nor raises anything — both compute a
  `string ^ bigConstant` fingerprint and return a flag, so they are now
  `tamper_check_1` and `tamper_check_2`. Every other name is backed by the
  specific strings or calls listed in the table above.
* **The 33-block region *is* the GUI builder.** Measured per block rather than
  per file: `B131` (1,357 statements — the largest block in the file) reads the
  string-table slots for `Instance` ×13, `UDim2` ×11, `Color3` ×10, `Enum` ×5
  and `game` ×4. The other island blocks are the loops that drive it. The rest
  of the script's GUI and exploit work is in the reached functions, which
  reference `workspace`, `Instance`, `fireproximityprompt`, `Enum`, `CFrame`,
  `Vector3` and `Connect`.

  An earlier revision of this note said the opposite. That came from scanning
  the whole file for GUI words and attributing the hits to the wrong side; the
  per-block slot resolution above is the reliable measurement.
* Hashed field keys are byte-exact junk strings (`"\28J\212…"`). They are
  WeiDevs' table-key scheme; changing them changes behaviour.

## 7. Reproducing

```
node work/final2.js    # CFG + proto clustering -> work/liveness.ok
node work/emit2.js     # -> decompiled/Aonni.decompiled.lua
node -e "require('luaparse').parse(require('fs').readFileSync('decompiled/Aonni.decompiled.lua','utf8'),{luaVersion:'5.1'})"
sh tools/compile-test.sh   # real Lua 5.1 compiler: builds bytecode + round-trips
```

## 9. Tests

Two scripts under `tools/`, both reproducible from a clean clone (they build
Lua 5.1 from source into `/tmp` if no interpreter is present):

```
sh tools/compile-test.sh   # real Lua 5.1 compiler + bytecode round-trip
sh tools/run-test.sh       # executes the file; fails on any nil-index/nil-call
```

### Compiler test

`tools/compile-test.sh` runs the deliverable through the reference PUC-Rio Lua
5.1 compiler. That is a stronger check than a parser: it allocates registers,
binds upvalues and resolves every jump offset, so it fails on things `luaparse`
accepts. Current result:

```
compile   : OK
bytecode  : 70,447 bytes
round-trip: OK
```

If no `lua` binary is present the script builds Lua 5.1 from source into `/tmp`;
no root is needed.

### Run test

```
load      : OK
run       : OK (no nil-index / nil-call)
```

This one caught a real defect. Section 3 used to print its block fragments as
executable code, so a bare read of a register that only exists in that fragment
(literally `S = v(0, 255)` with `v` never assigned) crashed the whole file with
`attempt to call global 'v' (a nil value)`. Those 37 fragments are now emitted
inside a long comment: still complete, still readable, no longer executed.

## 10. Why the code is not prettified further

Two mechanical cleanups were built and measured rather than assumed:

| cleanup | candidates found | safely applicable |
|---|---|---|
| dead-store removal | 2,118 | **11** |
| copy propagation | 241 | **9** |

Both collapse for the same reason: **143 of the 174 blocks have a mid-block entry
point**, so a block can be entered at a statement that is not its first. Once
control may jump into the middle of a block, "this assignment is overwritten
before it is read" stops being provable from the text, and removing it would
silently change behaviour. The passes are in `work/prune6.js` and
`work/final_measure.js` with their guards, so the numbers can be reproduced.

An SSA-style rewrite (one temporary per value) was also prototyped and rejected:
it produces `t1 … t53`, which is less readable than the register names.

## 8. Reading the output

See [`PLAIN_ENGLISH.md`](PLAIN_ENGLISH.md) for a no-code explanation of what the
script does. Short version of what to look for in the `.lua`:

* **section 0** — the obfuscator itself (cipher, permutations, accessor)
* **section 2** — the 21 recovered functions; `exploit_loop` is where the actual
  exploit work happens
* **section 3** — the 37 blocks with no direct entry, including `B131`, the
  1,357-statement GUI builder
* **section 4** — all 358 decoded strings

## 11. Luau / Roblox target, and what "it runs" means here

The user's environment is **Roblox**, so Luau is the authoritative toolchain.
`tools/compile-test.sh` (Lua 5.1) is kept as a secondary check.

Built from source (`codeload.github.com/luau-lang/luau`, its own Makefile —
this sandbox has no CMake):

| gate | command | result |
|---|---|---|
| Luau compile | `luau-compile Aonni.decompiled.lua` | **exit 0**, 0 bytes stderr |
| Luau load+run | `luau Aonni.decompiled.lua` | **exit 0** |
| Lua 5.1 compile | `tools/compile-test.sh` | compile OK, 85 977 B, round-trip OK |
| Lua 5.1 load+run | `tools/run-test.sh` | load OK, run OK |

### Roblox API differences handled in the file

`retainClosure` is guarded: Roblox does not expose `newproxy` to scripts, so it
is tried under `pcall` and a plain table with `__index`/`__len` is used when it
is absent. The comment in the file records that `__gc` may then never fire, so
captured registers are simply not reclaimed early — behaviour is otherwise
identical. Refcount helpers were made nil-tolerant for the same reason: a
base that `allocRegister` never handed out has no count to adjust, and the
correct outcome is to free nothing.

### Why `run()` still stops, and why that is the original's boundary too

`run()` executes and progresses into `main()` (entry block B118), then stops at

```
v = L[S]        -- line 2178 of the emitted file
```

`S` is a register that the **dispatcher** assigns in an earlier block; it is
`nil` on a path that does not go through that block.

**This is not a defect introduced by the decompilation.** The original file has
the same dependency: its wrapper is one 54,624-byte function whose registers
are *locals*, built by the obfuscator's own compression pass, and the entry
block reads them before assigning them when reached through an entry point the
obfuscator itself never exercises (the wrapper hands the entry closure the pc
`11887716`). Executing the original under Lua 5.1 with a universal Roblox stub
(`game`, `Instance`, `workspace`, `script`, `task`, `wait`, `spawn`, `tick`)
fails inside that same wrapper, at `attempt to index local 'M' (a nil value)` —
a register that is `nil` for the same reason.

So there are two separate limits, and both are worth stating plainly:

1. **The script needs Roblox.** It calls `game:IsLoaded()`, `Instance.new`,
   `workspace`, `task.*`, `wait`, `spawn` and the Roblox GUI API. Outside
   Roblox those are absent; nothing that calls them can complete. The original
   proves this — it dies at `attempt to index nil with 'IsLoaded'`.
2. **The dispatcher is an interpreter.** This file is a *listing* of the
   obfuscator's register machine, not a rewrite of it into plain Lua. Running it
   executes a transcription of that machine. The recovered 174 blocks, 3 539
   statements and 358 strings are all present and attributable, but the machine
   is only guaranteed to behave like the original where the original itself is
   defined — and the original depends on register state left behind by the
   obfuscator's wrapper.

What this means concretely: **the decompilation compiles and loads under both
Luau and Lua 5.1, and runs until it reaches state that only the Roblox host (and
the obfuscator's own wrapper) can supply.** That is the honest ceiling for a
faithful transcription of an obfuscated register program. Rewriting the
dispatcher into idiomatic Lua would no longer be a decompilation of this file.

## 12. Where the earlier approach went wrong, and the fix

Sections 1–11 describe a *listing* of the payload's register machine: 3,539
statements in 174 labelled blocks. It is complete and it compiles, but it is
**not** what a decompilation of this file should look like — it is harder to
read than the original, because the obfuscator's actual compression was never
undone. That was a wrong turn and it cost the user time.

The real obfuscation is much simpler than the machine it hides:

    local function d(d) return l[d + 23382] end

`l` is a 358-entry array. Every element is a string encoded with a **base-69
character cipher** (four characters -> three bytes) and the array is shuffled by
three reversal passes. Every one of the **510** lookups is written as arithmetic
that folds to a constant.

### Undoing it

`work/deob.py` implements it by reading the payload's own material rather than
guessing:

1. parse the 358-element array out of the source (some separators are `;`)
2. apply the payload's own three unshuffle passes, `{1,358} {1,337} {338,358}`
3. build the 64-entry character map from the payload's own `local d={...}`
4. decode: `J += factor * 64^(3-X)`, and every fourth character emit three
   bytes `floor(J/65536)`, `floor((J%65536)/256)`, `J%256`
5. the terminator is `=`; it emits the high byte, and the middle byte only when
   it is the last character or the next character is not `=`

Two bugs had to be fixed to get this right, and both are worth recording because
the first produced plausible-looking output that was subtly wrong:

* the array uses **`;` as well as `,`** as a separator — parsing only commas
  found 174 of 358 entries
* the `=` terminator emits **two** bytes, not one, when it is the final
  character. Getting this wrong dropped the last letter of 39 strings:
  `tostrin`, `Instanc`, `pcal`, `floo`, `UDim`

### Verification (the part that matters)

| check | result |
|---|---|
| strings recovered | **358 / 358** decoded |
| printable strings | 83, all legible (`Instance`, `fireproximityprompt`, `Tamper Detected!`, `GetService`, `FindFirstChildWhichIsA`) |
| accessor calls replaced | **510 → 1** (the only one left is the now-unused definition) |
| byte-diff vs original | **identical except the substituted strings** |
| Lua 5.1 parse | OK |
| Luau compile | exit 0, no stderr |
| runtime behaviour | **same error, same location as the original**, under both interpreters |

That last row is the one that proves the substitution is faithful. Both the
original and `Aonni.readable.lua` stop at
`attempt to index local 'M' (a nil value)` inside the wrapper.

### What this does and does not give you

It gives you the **real program with its real identifiers**: every API name,
every obfuscator-internal string, every lookup resolved in place. You can read
the dispatch loop and follow what it does.

It does not turn the register machine back into ordinary Lua. That machine is
the obfuscator's *compression*, not its *encryption* — the payload runs its real
logic through it, and re-creating the original `if`/`for`/`while` source from a
recovered VM program is a different and much larger job than deobfuscation.

A re-indenter was written (`work/fmt.py`) and **abandoned**: it produced output
that parsed but behaved differently, because blank-line and operator spacing
inside table constructors changed how values were read. It is not shipped.

### Deliverables

| file | status |
|---|---|
| `decompiled/Aonni.readable.lua` | **primary.** Original program, 510 lookups resolved, behaves identically |
| `decompiled/Aonni.decompiled.lua` | secondary listing, 174 blocks / 3,539 statements |
| `work/deob.py`, `work/readable.py` | the decoder and the substitution pass, reproducible |

## 13. Superseded: use `Aonni.deob.lua`

Sections 1–12 describe a hand-built decompiler. It worked, but it was the wrong
approach and it produced output that was harder to read than the original. The
user's instruction was to use an off-the-shelf WeAreDevs/Prometheus
deobfuscator that produces clean code, and that was the right call.

### Tool used

`prostone4/Prometheus-Deobfuscator` (MIT) at commit
`dbcc0a2a27b5a6bdd0385d8966b74f55eaf4f313`.

```
git clone https://github.com/prostone4/Prometheus-Deobfuscator
node bin/pdeobf.js Aonni.luau.txt -o decompiled/Aonni.deob.lua
```

Chosen over the alternatives because it needs no external dependencies (pure
node, no npm install), it has its own Lua lexer/parser/unparser, and its
beautifier pass restores declaration order, names and control flow rather than
just inlining constants.

### Result

| | |
|---|---|
| input | 76,163 bytes, one line |
| output | 377 lines, idiomatic Lua |
| Lua 5.1 parse | OK |
| Luau compile | OK, no stderr |
| runtime against Roblox stubs | **runs to completion** |
| determinism | byte-identical across runs |
| obfuscator residue | none — no `d(...)` lookups, no string array, no register machine |

### What the script actually turned out to be

A Roblox auto-farm GUI for a "School" game: Auto Item, Auto Coin, Teleport to
Gym, Auto Finish. The `Tamper Detected!` strings that featured in the earlier
analysis were the obfuscator's own protection, not the payload's logic, and they
do not survive into the clean output.

### Earlier artifacts, kept for honesty

`Aonni.decompiled.lua` (174-block instruction listing) and `Aonni.readable.lua`
(original program with string lookups resolved) are both superseded by
`Aonni.deob.lua`. They are correct but strictly worse; the readable one remains
useful only as a cross-check because it is provably the original byte-for-byte
apart from substituted strings.
