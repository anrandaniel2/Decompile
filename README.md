# Decompile

Deobfuscation workbench for a protected Luau chunk, plus a reproducible
verification pipeline that proves the result still behaves identically.

The sample in `samples/input.luau` is a 1.1 MB script shipped as a **pasteblox**
key system ("shaman op drtive"). Its protection layer is hand-written and
unnamed: the only name attached to it, "EIDOLON Luau Protection Suite", appears
in a cosmetic banner and belongs to nothing. It is not Prometheus, Luraph,
MoonSec or IronBrew — all four community deobfuscators were run and none of them
recognise it (`docs/COMMUNITY_TOOLS.md`).

## What the protection actually is

| layer | what it does | how it was reversed |
|---|---|---|
| string pool | 666 strings, custom-alphabet base64 (`G…`) and Ascii85 (`(`…), plus a 3-range index shuffle | decoded statically; two alphabets recovered from the tables |
| control flow | `while entry do` dispatcher: a decision tree over `entry`, 338 state assignments | symbolic execution on `entry` intervals |
| padding | dead `profileTelemetry` subsystem, opaque predicates, `x,y=nil,nil` clears | constant folding + dead-store analysis |

There is **no bytecode and no VM**. Every opaque predicate is constant, and the
"protection suite" contributes nothing but size.

## Result

```
input                 1,126,976 bytes      68 lines
out/core_readable.luau  154,451 bytes   2,907 lines

bytes removed          86.3% of the original file
if / elseif                  2,325 -> 262
longest line             1,123,318 -> 1,350 chars
```

The 666 strings still decode to exactly the same values, checked four ways by
`tests/verify_pool.py`, including by running the deobfuscated core and comparing
every string against a trace captured from the original chunk.

## What the pipeline proves

Each pass is a rewrite with an explicit proof obligation, not a heuristic:

| pass | proof |
|---|---|
| `symexec.neutralise_dead` | the branch's path condition, conjoined with every enclosing `entry` interval, has an empty range — **964 branches** removed this way |
| `flatten_dispatch` | the terminals are *disjoint* intervals of `entry`, so they can be evaluated in any order: the 10-deep tree becomes a flat `elseif` chain covering the same partition |
| `simplify.strip_dead_nil_clears` | a cleared name is either overwritten before any read, or never read again and captured by no closure — **1,045** statements |
| `simplify.fold_index_arithmetic` | the expression is pure numeric arithmetic, evaluated exactly — `credit[(1097393-530789)+-566340]` is `credit[264]` |
| `simplify.strip_dead_locals` | the name is never read afterwards and the initialiser invokes nothing at its own level |

Any pass that cannot complete its proof refuses to write. `flattening skipped:`
in the log means the tree was not a clean partition and the step was left alone.

## Quick start

```bash
# 1. build or install the Luau CLI (CI does this from source)
#    https://github.com/luau-lang/luau

# 2. capture ground truth from the protected chunk
python3 tools/run_trace.py samples/input.luau --output out/runtime_trace.txt

# 3. rebuild the readable core from the original chunk (two stages: decode
#    the protection layer, then prove and remove the padding)
python3 tools/deobfuscate.py samples/input.luau -o out/core_deobfuscated.luau
python3 tools/pipeline.py out/core_deobfuscated.luau -o out/core_readable.luau

# 4. verify: 666/666, three ways, plus the dispatch-shape gate
python3 tests/verify_pool.py --luau ./luau
```

Every stage is also usable on its own; `tools/pipeline.py` documents the order.

## What is still obfuscated

Being explicit about the limit is more useful than claiming it is finished:

- the ~70 temporaries in the dispatcher still carry meaningless names
  (`drainingRoot`, `packedCredit`, `dirtyStamp`, …) drawn from a fixed
  vocabulary, so the same name means different things in different cases;
- the 223 cases are selected by numeric `entry` ranges; the *state numbering*
  has not been recovered, so the file reads as "do this, then go to state N"
  rather than as a named procedure;
- the two custom alphabets and the decoder that uses them are left intact,
  because they are the part that must keep working.

What has changed is that the control flow is now flat and the data flow is
readable: a case no longer hides inside ten levels of nested interval tests, and
the statements it contains are one per line at their real nesting depth.

Read [`docs/DEOBFUSCATION_REPORT.md`](docs/DEOBFUSCATION_REPORT.md) for the
string-pool analysis, and [`out/READABILITY.md`](out/READABILITY.md) for the
measured before/after.
