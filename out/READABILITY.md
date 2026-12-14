# How readable is this, really?

Measured on the artifact in this directory, not on intention.

| | original | core_readable |
|---|---|---|
| bytes | 1,123,318 | 939,881 |
| lines | 69 | 12,300 |
| mean line length | 16,333 | **76** |
| `if` statements | 2,061 | 1,062 |
| distinct identifiers | 1,131 | 440 |
| inline junk strings | 666 | 0 (externalised) |

## Done and proven

| Pass | Count | Evidence |
|---|---|---|
| long comments removed | 2 | banner + fake docstring |
| constant chains folded | 9,621 | `if-359342+7088091` -> `if-7447433` |
| dead `profileTelemetry` guards | 352 | `entry.enable()` has 0 call sites |
| provable constant `if`s | **576** | interval arithmetic + reflexivity |
| duplicate `X=nil X=nil` pairs | 363 | pure padding |
| encoded pool externalised | 666 | -> `string_pool_encoded.luau` |

Every one is gated by `tests/verify_pool.py`, which requires the rewritten
chunk to still decode **666/666** against `out/runtime_trace.txt`, captured by
running the *original* file.

## Not done, and why

1,062 `if` statements remain. They are the flattened state machine:

    elseif entry<-2820209.5 then
      packedCredit=nil
      entry=(-152652+893472340)%7644532

Turning those into structured control flow means recovering, for each state,
which branch is actually taken. That is **dataflow analysis**, not rewriting.
Guessing would produce something that looks tidier and is silently wrong, and
the 666/666 gate would not catch it (the dispatch still runs; only the
*meaning* would drift).

2. The largest line is still 16,875 characters: `local credit={ ... }`, a
   single 5,534-token table constructor with no internal statement boundary.
   Splitting it is cosmetic, so it was left alone.

## What would finish the job

A symbolic executor: start from each `entry=<state>` and follow the arithmetic
comparisons, recording the reachable transitions. Prometheus' own `Cff` step
does this at obfuscation time (it knows the CFG); recovering it requires the
inverse, which is a real program-analysis project rather than a text rewrite.
