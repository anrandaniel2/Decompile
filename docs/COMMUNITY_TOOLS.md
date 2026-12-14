# What the community tools actually did

Four Prometheus deobfuscators were downloaded and executed against
`samples/input.luau`. Results, so nobody has to guess:

| Tool | Outcome |
|---|---|
| `0x251/Prometheus-Deobfuscator` (`pol.py`) | **Ran to completion** after patching five Python-3.11 f-string errors in the tool itself. Produced 1,026,681 bytes. Output is **textually corrupted** — see below. |
| `0x251/Prometheus-DeobfuscatorV2` | Blocked: requires an external `prometheus` parser package (`prometheus.parser`, `prometheus.ast`) that the repo does not vendor. |
| `prostone4/Prometheus-Deobfuscator` (`pdeobf`) | **Ran.** Printed `pdeobf: not prometheus` and exited. |
| `hutaoshusband/Prometheus-WeAre-Devs-Dumper` | Blocked on a hard `_VERSION == "Lua 5.1"` gate. lua.org is unreachable from the build sandbox and Lua 5.1 has no GitHub tag; Lua 5.4 was built and correctly rejected. |

`darklua` (WASM build, v0.19.0 rules) was also exercised:

* `process_code` on the full 1.1 MB chunk → `RuntimeError: memory access out of bounds`
  (WASM heap limit, not a parse error).
* On the 30 KB decoder region it parses fine and returns its 19 rule names.
* `remove_comments` on `pol.py`'s output collapsed the entire 1 MB file to blank
  lines — i.e. darklua could not parse that output either.

## Why `pol.py`'s output is unusable

It is a regex/substring rewriter with no AST, and it mangles every string:

| | original | `pol.py` output |
|---|---|---|
| slug | `p5qbfdqthj` | `pfqbfdqthj` |
| URL | `https://pasteblox.com` | `https: // pasteblox .com` |
| discord | `discord.gg/shaman` | `https: // discord .gg / shaman` |
| table key | `kicker = ...` | `nil = {...}` |
| string | `"That's the link..."` | `"That"string the link...` |
| word | `replication` | `replicatan` |
| word | `session` | `sessan` |

A letter rotation is being applied to string contents. The licence key, the
URL and the Discord invite all come out wrong, so the output cannot be shipped.

`pol.py`'s *structural* read was still informative: it identified the
`entry and <state> or <state>` transitions that the deobfuscator here folds
away in `tools/fold_constants.py`.

## Detector verdict

`pdeobf` says the file is not Prometheus, and the structural evidence agrees:

* no `vmload`, `LPH_NO_VIRTUALIZE`, `script_key`, `__namecall`, `ib2`
* **no bytecode array at all** — zero tables with 200+ numeric entries
* identifiers are semantic camelCase (`drainingRoot`, `packedCredit`), not the
  per-build random names Prometheus emits (verified by running Prometheus'
  own `Cff` step and diffing the shape)
* the word "EIDOLON" appears only inside a `--[==[` long comment

Real Prometheus `Cff` output, for comparison:

```lua
return(function(N,h,k,r,u,W,M,S,x,z,n,K,c,V,J,D,L,X,d,U,E,t,o,a)
J,c,d,K,D,U,a,E,t,o,X,L,V=function(i,N,...)...
```

This file instead begins:

```lua
return(function(...)local SESSION_TTL=1800 local SCHEMA_VERSION=5
local REPL_BACKLOG_CAP=64 local profileTelemetry=(...
```
