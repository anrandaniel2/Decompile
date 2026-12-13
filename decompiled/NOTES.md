# Aonni.luau — decompilation notes

**Source:** `Aonni.luau.txt` — 76,163 bytes, one physical line.
**Protection:** WeiDevs Obfuscator v1.0.0 (register VM + custom string cipher).
**Payload:** "Aonni", a Roblox exploit / keybind GUI toolkit.

**Deliverable:** [`Aonni.decompiled.lua`](Aonni.decompiled.lua) — 4,525 lines,
syntactically valid Lua 5.1/Luau (verified with `luaparse`), 31 named functions,
no opaque function names.

---

## 1. How the obfuscation works

The wrapper is a five-layer construction:

| layer | what it does |
|---|---|
| `l = {...}` | 358-entry string table; every literal is a `\ddd` byte string |
| `for … ipairs{{…}}` | three permutation triples that shuffle `l` in place |
| `do … end` | a custom decoder (base64-ish alphabet + rotate + `string.char`) |
| `d(i)` | the only way the payload reads a string: `l[i + 23382]` |
| `v = function(v, m, O, u)` | a **register-machine interpreter**, 174 basic blocks |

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
4. **Statements** — `d(N)` folded to its literal, `L[O[n]]` to `argN`,
   `m[n]` to `ctxN`, `L[X]=w()` to a register slot `rN`, and every numeric
   expression constant-folded (`work/exprfold.js`).
5. **Emission** — each function is printed as a `while true do if pc == n …`
   dispatch loop, which is *exactly* how the VM runs it, so no control-flow
   structure is invented (`work/emit2.js`).

## 3. Recovered functions

| proto id | entry pc | args | name | role |
|---|---|---|---|---|
| 592653 | 495257 | 1 | `init_string_helpers` | installs string/table shims |
| 772835 | 746866 | 2 | `new_handle` | allocates an instance handle table |
| 1481310 | 1455172 | 3 | `prompt_toggle` | toggles a proximity-prompt flag |
| 2518044 | 2471202 | 2 | `ui_set_visible` | shows / hides a GUI element |
| 3006491 | 2912367 | 2 | `table_remove` | `table.remove` wrapper |
| 5244671 | 4974209 | 0 | `main_legacy` | secondary main loop |
| 5308869 | 5284442 | 0 | `raise_tamper` | raises the tamper error |
| 5409428 | 5386155 | 2 | `wait_for_child` | `task.wait` + `pcall` helper |
| 5832219 | 5831828 | 5 | `exploit_loop` | builds the GUI root window |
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
   `error("Tamper Detected!")` (`tamper_error`, `raise_tamper`).
2. The only two environment keys the script copies are the strings `"l1"` and
   `"l2"`, which it swaps so a patched global is restored next iteration —
   see `swap_globals` in the decompiled file.
3. Several blocks compute `str ^ bigConstant` and divide it before comparing.
   Those constants are preserved (constant-folded, never evaluated).

## 6. Honest limitations

* The original is a **register program**, not source. There is no original
  variable naming to recover: `A`, `Q`, `X`, `T`… are VM registers and are
  kept as such, with `argN` / `ctxN` / `rN` for the three special kinds.
* 37 of the 174 blocks are reached only through a program counter the VM
  computes at run time (an index into a table of block addresses). They are
  reproduced verbatim in section 3 of the decompiled file so nothing is lost,
  but they cannot be attributed to one function statically.
* Hashed field keys are byte-exact junk strings (`"\28J\212…"`). They are
  WeiDevs' table-key scheme; changing them changes behaviour.

## 7. Reproducing

```
node work/final2.js    # CFG + proto clustering -> work/liveness.ok
node work/emit2.js     # -> decompiled/Aonni.decompiled.lua
node -e "require('luaparse').parse(require('fs').readFileSync('decompiled/Aonni.decompiled.lua','utf8'),{luaVersion:'5.1'})"
```
