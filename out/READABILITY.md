# Readability, measured

All numbers are from `out/core_readable.luau` against the input it is derived
from, and every figure is reproducible with `python3 tools/pipeline.py`.

| | input | core_readable |
|---|---|---|
| bytes | 1,126,976 | **154,451** (-86.3%) |
| lines | 68 | **2,907** |
| mean line length | 16,573 | **53** |
| longest line | 1,123,318 | **1,350** |
| `if` + `elseif` | 2,325 | **262** |
| dispatch nesting | 10 levels | **1** |
| `x,y=nil,nil` clears | 1,050 | **5** |

## What changed structurally

The control flow is the part that mattered. The dispatcher was a decision tree
10 levels deep; because its terminals are disjoint intervals of `entry`, it is
now a flat `elseif` chain with the same behaviour, and 964 branches that could
never be entered are gone.

Statements are one per line at their real nesting depth. The obfuscator emitted
the entire body with no separators, so `credit[99]drainingBudget=stamp[1]` is two
statements; they are now on two lines.

Dead arithmetic is folded: `credit[(1097393-530789)+-566340]` reads
`credit[264]`, and `if entry<(514966+-1283793)+3174973 then` reads
`if entry<2525419 then`.

The 16,875-character `credit` table constructor is wrapped, so the alphabet is
readable as a table instead of one line:

```lua
local root={g=39;n=21;["2"]=37;["6"]=58;h=13;b=27,A=32,G=29,i=15;o=30,N=19,
  X=49,e=36,s=7,Q=25,["1"]=24;u=1;["+"]=53,["5"]=44;y=46,J=41;["7"]=47,...
```

## What is still not readable

- **Names.** The ~70 dispatcher temporaries come from a fixed vocabulary
  (`drainingRoot`, `packedCredit`, `dirtyStamp`, `alignedLease`, …) and are
  reused with different meanings in different cases, so they carry no
  information.
- **State numbers.** The 223 cases are selected by numeric `entry` ranges. The
  mapping from `entry` value to *purpose* was not recovered, so the file reads
  as "do this, then go to state N" rather than as a named procedure.
- **The decoder** is left as written. It is the part that must keep working, and
  it is now legible: a loop over the pool that dispatches on the first character
  and either accumulates 6-bit groups or runs the Ascii85 path.

So: the structure is flat and the statements are legible; the intent behind the
state numbers is not recovered. That limit is real and is not papered over here.
