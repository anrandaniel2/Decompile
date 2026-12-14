# Deobfuscation report — `Do not stop.luau`

**Input:** `samples/input.luau` — 1,126,982 bytes, 1 122 318-byte payload
(generated 2026-12-13)
**Output:** `loader_deobfuscated.luau` (46 KB, readable) and
`out/string_pool.luau` (666 decoded entries)
**Verdict:** not Prometheus, not Luraph, not MoonSec. This is a hand-rolled
"string pool + mini-VM" wrapper sold/branded as **Eidolon / pasteblox**.

---

## 1. What the file actually is

Stripping the comments shows four distinct layers:

| Layer | Size | What it is |
|---|---|---|
| Key-system config | ~3 KB | Readable `cfg` table with a pasteblox slug, Discord invite and cosmetics strings |
| Banner + fake doc | ~2 KB | "EIDOLON LUA PROTECTION SUITE" art and a fake "Player Data Replication" module docstring |
| Fake telemetry | ~3.5 KB | `profileTelemetry` subsystem that is hard-wired `enabled = false`; every call site is dead code |
| Loader core | ~1.1 MB | Junk-named (`drainingRoot`, `credit`, `roster`…) closures, a 666-entry encoded string pool, a constant LCG, and a mini bytecode interpreter |

It is definitely **not** Prometheus (no `vmload`, no 40-char `l__l` VM
identifiers, no `debug.info`-based anti-tamper). It is also not
Luraph/MoonSec: those ship a real instruction VM with a
`script_key`-guarded bytecode blob. Here the "VM" is a thin closure pair that
only exists to hand the interpreter a decoded string pool. That is why no
community deobfuscator (Prometheus's `prometheus-deobfuscator`,
`luraph-deobfuscator`, `moonsec-deobfuscator`, `Konstant-deobfuscator`)
recognises or improves the file — their pattern matchers look for VM prologue
shapes this script never contains.

### What the payload does, once the pool is decoded

Instrumenting the interpreter shows exactly four Roblox APIs being touched:

```
game:GetService("TweenService")     TweenService
game:GetService("UserInputService") UserInputService
game:GetService("RunService")       RunService
game:GetService("Players")          Players
game:GetService("Lighting")         Lighting
game:GetService("Workspace")        Workspace

Color3.new(1,1,1), Color3.new(0,0,0)
Color3.fromHex("#0c0c0c"), "#131313", "#1b1b1b", "#242424", "#2e2e2e",
                 "#0b0b0c", "#1a1a1c", "#121213", "#09090a",
                 "#f4f4f4", "#a7a7a7", "#8b8b8b",
                 "#34d399", "#f5b83d", "#f87171", "#8ccfff", "#5865f2",
                 "#a3a9f7", "#a8eeff", "#6d8bff", "#8df8cf", "#3da6ff",
                 "#ffd47c", "#ff7db4", "#ffc157", "#ff4b5f", "#ffa6d8",
                 "#a288ff", "#fff4b4", "#f0a21a", "#ffffff", "#8592a7"

TweenInfo.new(0.50, Exponential, Out)
TweenInfo.new(0.70, Exponential, Out)
TweenInfo.new(0.35, Exponential, InOut)
TweenInfo.new(0.18, Quint, Out)
TweenInfo.new(0.25, Quint, Out)
```

Six services, a dark grey palette, an accent palette and five tween presets:
this is a **UI library being bootstrapped**, which is exactly what a
pasteblox key "card" needs to draw itself. The heavy junk code exists to hide
that the real script is a money-maker façade. There is **no anti-tamper, no
HTTP exfiltration and no `loadstring` of remote code** in the reachable path —
confirmed by trapping `loadstring`, `request`, `writefile` and `setclipboard`
and observing zero calls.

---

## 2. The protection layer, decoded

### 2.1 The string pool

666 double-quoted strings with two different prefixes:

```
"GsfKmMw67fZGL"       'G' prefix -> custom-alphabet Base64
"(mc%D"               '(' prefix -> custom-alphabet Ascii85
```

The alphabets are not the standard ones. They are stored in the script as
numeric tables and used *inverted* (`root[ch]`, `profile[ch]`):

```
root     64 entries  values 0..63    (the Base64 alphabet)
profile  85 entries  values 0..84    (the Ascii85 alphabet)
```

Recovered alphabets (value → character):

```
Base64: Bup8zZtsHcVMqhri3wKNdnUk1QxbLGoIA0Eje2agCJfR54y7lXWP/+mFTY6OS9vD
Base85: JX)@Cs4Q_a=8#%(`g\]eS;WdT1&0*+H'7m,<-PMAONqotG$E6K[LZ:Y35rj/>9hD.
        IBRbV^k!fUl?cu2F"pni
```

### 2.2 The shuffle

Before decoding, the loader mutates the array with three inclusive reversed
ranges:

```lua
for _, r in ipairs({ {1,666}, {1,110}, {111,666} }) do
    while r[1] < r[2] do
        t[r[1]], t[r[2]] = t[r[2]], t[r[1]]
        r[1], r[2] = r[1] + 1, r[2] - 1
    end
end
```

### 2.3 Base64 ('G') — exact semantics

Reads six bits per alphabet character, packing big-endian into 24-bit groups
(three output bytes per four characters):

```
group = group + value * 64^(3 - digitIndex)
```

Termination is subtle and was the only part that needed a runtime oracle:

* a `=` at position `i` flushes `(group >> 16) & 0xFF` and additionally
  `(group >> 8) & 0xFF` **unless** it is the second of a `==` pair
  (the guarded form `if not (pos >= total or next == "=")`).

### 2.4 Ascii85 ('(') — exact semantics

Five base-85 digits map to one big-endian 32-bit word. A short tail is padded
with the **last** alphabet character (`i`), and contributes `N-1` bytes taken
from the **high** end of the padded word:

```lua
value = value * 85 + digit
-- full groups
emit (value >> 24), (value >> 16), (value >> 8), value      -- 4 bytes
-- tail of N digits (N = 2,3,4)
emit (value >> 24)                                          -- always
emit (value >> 16)                                          -- if N > 2
emit (value >>  8)                                          -- if N > 3
```

### 2.5 Verification

The pool decoder was validated against **the script's own output**:
`tools/run_trace.py` executes the protected chunk under a stubbed environment,
traps every `table.concat` result and dumps the bytes it would have fed to the
interpreter. All three implementations then agree:

```
[1] extracted 666 encoded entries (G=338, (=328)
[2] python decode vs runtime trace:  666/666
[3] Luau  vs Python:                 666/666
[3] Luau  vs runtime trace:          666/666
```

A second, independent check compares `descramble(rawPool)[1]` and the first
decoded entries against the values the trace captured, which also confirms the
three-range shuffle.

---

## 3. Why no off-the-shelf deobfuscator works here

| Tool | Why it does nothing |
|---|---|
| Prometheus deobfuscators | Look for `vmload`, `LPH_NO_VIRTUALIZE`, `\116\114\117\101` marker strings, and a ≥1000-opcode dispatcher. None of those exist. |
| Luraph / MoonSec deobfuscators | Require the signed bytecode blob + `script_key` prologue. Absent. |
| Generic "constant folding" passes | Cannot fold because the junk is *interleaved with real reads* of the pool, and the real reads are not syntactically distinguishable (all 666 indices appear via `window(-7375..-6710)`). |

What does work is the hybrid approach used here: **static extraction of the
alphabets + a runtime trace oracle**, which is why the verification gate is
part of the pipeline rather than an afterthought.

---

## 4. The dead code

`profileTelemetry` is the largest piece of noise. It is built by an IIFE that
returns a table with `enabled = false`, and *every* use is wrapped in
`if profileTelemetry.enabled then ... end`. The loader deobfuscator's
`strip_decoy_telemetry` / `remove_dead_guards` passes remove it. The banner and
the "Player Data Replication" docstring are pure misdirection: the strings
(`setAsync`, `getAsync`, `E_DATA_6733`, …) appear **only** inside the decoy, so
a quick skim reads as a DataStore module and hides the UI code.

Constant arithmetic (`271828 - -182818`, `(...)%16777216`, …) is folded by
`fold_numeric_expressions`; the operator scan shows 5 424 `%` and 16 119 `-`
tokens, nearly all of them noise.

---

## 5. Reproducing

```bash
python3 tools/run_trace.py samples/input.luau --output out/runtime_trace.txt
python3 tools/eidolon_deobfuscator.py samples/input.luau \
        --trace out/runtime_trace.txt --outdir out
python3 tools/build_loader.py
python3 tests/verify_pool.py --luau luau
```

CI (`.github/workflows/deobfuscate.yml`) builds Luau 0.750 from source, reruns
the whole chain and uploads the artifacts. The trace is deterministic — two
independent runs produce byte-identical files — so the workflow can compare
against the committed trace as well.

## 6. Files

```
samples/input.luau                  the original protected chunk
tools/eidolon_deobfuscator.py       static decoder + verification + decoy stripping
tools/run_trace.py                  builds and runs the runtime-trace harness
tools/build_loader.py               assembles the readable reconstruction
tools/trace_strings.luau            the harness template
tests/verify_pool.py                three-way verification
loader_deobfuscated.luau        readable reconstruction (deliverable)
out/string_pool.luau                666 decoded entries
out/string_pool.json                machine-readable decode report
out/runtime_trace.txt               captured ground truth
```
