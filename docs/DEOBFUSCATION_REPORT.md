# Deobfuscation report

**Input:** `samples/input.luau` — 1,123,318 bytes, written as a single statement
**Deliverable:** `out/core_readable.luau` — 154,451 bytes, 2,907 lines
**String pool:** `out/string_pool_encoded.luau` — 666 entries, one per line
**Verdict:** hand-written, unnamed protection. Not Prometheus, not Luraph, not
MoonSec, not IronBrew.

---

## 1. What the file actually is

Stripping the comments leaves four layers:

| layer | size | what it is |
|---|---|---|
| key-system config | ~3 KB | readable `cfg` table: pasteblox slug, Discord invite, UI copy |
| banner + fake doc | ~2 KB | "EIDOLON LUA PROTECTION SUITE" art and a fake "Player Data Replication" module docstring |
| dead telemetry | ~3.4 KB | `profileTelemetry` subsystem; `enabled = false` and `enable()` is never called |
| loader core | ~1.1 MB | a `while entry do` dispatcher, a 666-entry encoded pool, and the decoder that reads it |

### There is no VM

An earlier version of this report called the loader a "mini bytecode
interpreter". That was wrong, and the distinction matters: a bytecode VM would
need an instruction table, a program counter and a dispatch loop over opcodes.
This file has none of those.

What it has is **control-flow flattening**: a single `while entry do` loop whose
body is a decision tree over the numeric variable `entry`, with 338 assignments
to `entry` selecting the next case. Each terminal is an ordinary block of Luau
statements. Nothing is interpreted; the code that runs *is* the script.

That is also why no community deobfuscator helps. All four were run
(`docs/COMMUNITY_TOOLS.md`); their pattern matchers look for the prologue shapes
of Prometheus/Luraph/MoonSec and this file has none of them.

### What the payload does

Once the pool is decoded the script builds a Roblox UI: 6 services, 32
`Color3.fromHex` calls, 5 `TweenInfo` presets. There is no anti-tamper, no HTTP,
and no bytecode loader.

---

## 2. The string pool

666 entries, two encodings, distinguished by the first character after the
index shuffle is undone.

**Shuffle.** The pool is rotated in three ranges before anything else:

```
(1, 666)  (1, 110)  (111, 666)
```

**Encoding `G…`** — custom-alphabet base64.
`alpha64 = Bup8zZtsHcVMqhri3wKNdnUk1QxbLGoIA0Eje2agCJfR54y7lXWP/+mFTY6OS9vD`
Four 6-bit digits produce three big-endian bytes.

**Encoding `(…`** — custom-alphabet Ascii85.
`` alpha85 = JX)@Cs4Q_a=8#%(`g\]eS;WdT1&0*+H'7m,<-PMAONqotG$E6K[LZ:Y35rj/>9hD.IBRbV^k!fUl?cu2F"pni ``
Five characters produce four big-endian bytes; a trailing pad character `i` is
stripped and the high `rem-1` bytes are emitted.

The two alphabets are recovered from the tables inside the file, not guessed.

---

## 3. The dispatcher

### Shape

`while entry do … end`, 338 assignments to `entry`. Testing `entry` against
constants, with the branches nested, gives a decision tree 10 levels deep.

### What symbolic execution showed

Treating each branch as an interval constraint on `entry`, the path condition to
a branch is the conjunction of its own comparison and every enclosing one. A
conjunction whose bounds cross is unreachable.

- 1,017 branches parsed, **964 provably unreachable**
- after removing those, **223 distinguishable cases** remain
- their intervals are *disjoint* — verified case by case, with zero overlaps
- the gaps between them all lie inside regions already proved unreachable

Disjointness is what licenses the flattening. A disjoint interval partition can
be evaluated in any order, so the 10-deep tree was replaced by a flat chain with
identical behaviour:

```lua
if entry<-2221890 then
  ...
elseif entry<1888174 then
  ...
elseif entry<2082540 then
  ...
```

### The bug this found

The first flattening attempt silently emitted an unreachable case:

```lua
elseif entry<2628076 then
  ...
elseif entry<-3468351 then   -- reached iff 2628076 <= entry < -3468351
  packedProfile=nil          -- that is, never
```

The file still parsed and still produced the right 666 strings, because the case
was dead either way. The cause was that the tree walker split on a depth-0
`else` only, so an `elseif` keyword was treated as ordinary body text and 79
leaves swallowed their `elseif` siblings. `split_elseif()` now rewrites every
`elseif C then` as `else if C then` plus the extra `end` that implies, making
the tree binary before any analysis runs. `tests/verify_pool.py` check [5] now
fails the build if the emitted case bounds are not strictly ascending.

---

## 4. Verification

`tests/verify_pool.py` runs four independent checks plus a shape gate:

| # | check | result |
|---|---|---|
| 1 | extract 666 encoded entries from the original | G=338, (=328 |
| 2 | python decode vs trace captured from the original | 666/666 |
| 3 | Luau reconstruction vs python **and** vs the trace | 666/666 |
| 4 | run `out/core_readable.luau`, compare every string to the trace | 666/666 |
| 5 | dispatch is flat and its case bounds ascend | 223 cases, depth 1 |

The trace is captured by running the *original* protected chunk with the string
`concat` calls instrumented, so check 4 compares the deobfuscated core against
the original's own output rather than against a later reconstruction.

Entry 200 is the empty string; it is counted rather than skipped, which is why
the totals read 666 while a run with no `CONCAT` line for it would read 665.

---

## 5. What is still obfuscated

Being explicit is more useful than overclaiming:

- the ~70 dispatcher temporaries keep meaningless names from a fixed
  vocabulary, so `drainingRoot` means different things in different cases;
- the 223 cases are keyed by numeric `entry` ranges; the state numbering was not
  recovered, so the core reads as "do this, then go to state N";
- the alphabets and the decoder are deliberately untouched — they are the part
  that has to keep working.

The control flow is flat and the data flow is readable. The *meaning* of the
state numbers is not recovered, and this report does not claim otherwise.
