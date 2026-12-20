# Decompile

Deobfuscation of a MoonSec V3 (Luau) protected script, using community-made
tools and a GitHub Actions pipeline.

**Result:** [`deobfuscated.lua`](deobfuscated.lua) — readable Lua 5.1 source
(1 132 lines / 47.6 KB, ~117 functions), produced entirely by the automated
pipeline below, free of undefined identifiers, and compiled end-to-end by
stock `luac`.

## Input

[`input/script.obf.luau`](input/script.obf.luau) — the protected script
("SNOWBANK SCRIPTS v1.3.1", MoonSec V3 string encryption + VM bytecode
dispatch).

## Pipeline (CI)

[`.github/workflows/deobfuscate.yml`](.github/workflows/deobfuscate.yml)
runs end-to-end on every push touching `input/` or `pipeline/` (or manually
via *Run workflow*) and uploads `deobfuscated.lua` as an artifact.

| # | Step | Tool | Script |
|---|------|------|--------|
| 1 | Shim Luau compound assignments → Lua 5.1 | own | `pipeline/shim.py` |
| 2 | Parse, rename locals, decode string literals, constant-fold | [moonsec-js-deobf](https://github.com/luaprojects/moonsec-js-deobf) | `pipeline/fold.js` |
| 3 | Build instrumented capture harness (executes the payload's own deserializer under a Lua VM and serializes its descriptor tree) | [fengari](https://github.com/fengari-lua/fengari) | `pipeline/build_extract.js` + `pipeline/run_extract.js` |
| 4 | Convert the VM dispatch while-tree → decision tree, rebuild Lua 5.1 bytecode (handler fingerprints → opcode mapping) | [moonsec-js-deobf](https://github.com/luaprojects/moonsec-js-deobf) + tupsutumppu-style `BytecodeDeobfuscator`/`Serializer` | `pipeline/driver.js` |
| 5 | Decompile the rebuilt bytecode to source | [luadec](https://github.com/viruscamp/luadec) | CI step |
| 6 | Beautify: reparse, verify an AST round-trip, reprint with minimal parentheses and no decompiler noise comments | own (on moonsec-js-deobf AST) | `pipeline/beautify.js` |
| 7 | Recover/repair decompiler losses (mangled `queue_on_teleport` assignment) and rename obfuscated globals to readable names | own | `pipeline/beautify.js` |
| 8 | Gate: no undefined identifiers + full compile with stock Lua 5.1 `luac` | lua-5.1 (bundled with luadec) | `pipeline/check-undefined.js` + CI step |

The community tools are cloned at pinned commits in CI (they are not
vendored here); `pipeline/moonsec-js-deobf.patch` carries the local changes
this needs: two extra handler-fingerprint entries, a precedence-aware
pretty-printer (minimal parentheses, safe statement separators), and the
round-trip guarantees that `pipeline/beautify.js` asserts on every run.

## Running locally

```sh
# prerequisites: node >= 18, python3, gcc, make, git
git clone https://github.com/luaprojects/moonsec-js-deobf tools/moonsec-js-deobf
git -C tools/moonsec-js-deobf apply ../../pipeline/moonsec-js-deobf.patch   # from repo root
npm --prefix tools/moonsec-js-deobf install
npm --prefix pipeline install

git clone https://github.com/viruscamp/luadec tools/luadec
git -C tools/luadec submodule update --init lua-5.1
sed -i 's|IF (!luaG_checkcode(f), "bad code");|//IF (!luaG_checkcode(f), "bad code");|' tools/luadec/lua-5.1/src/lundump.c
make -C tools/luadec/lua-5.1 generic
make -C tools/luadec/luadec LUAVER=5.1

mkdir -p work
python3 pipeline/shim.py input/script.obf.luau work/script.shimmed.luau
node pipeline/fold.js work/script.shimmed.luau work/folded.lua
node pipeline/build_extract.js work/folded.lua work/extract_full.lua
node pipeline/run_extract.js work/extract_full.lua work/capture.json
node pipeline/driver.js
tools/luadec/luadec/luadec work/deobf.luac > work/deobf.lua
node pipeline/beautify.js work/deobf.lua deobfuscated.lua
node pipeline/check-undefined.js deobfuscated.lua
tools/luadec/lua-5.1/src/luac -o /tmp/check.luac deobfuscated.lua
```

## Output quality

- All 3 876 root VM instructions mapped (0 unknown opcodes); all 4 233
  handler fingerprints resolved.
- Readable global names: `QuaGzRQn` → `decodeString`, `gFukBWyHMOtL` →
  `stringCache`, `__secureeq` → `secureEquals`, and the teleport-queue
  callback recovered as `queueOnTeleport`.
- **Restored the loader-shell watermark:** the payload starts with
  `if _ ~= "discord.gg/gQEH2uZxUk" then return end`, but `_` is assigned
  by the original script's loader shell (first statement of
  `input/script.obf.luau`), not by the payload — without it the script
  returned immediately (no UI, no output). The beautifier re-adds
  `_, Moonsec, Discord = 'discord.gg/gQEH2uZxUk', nil, nil` as the first
  statement, and `check-undefined.js` (which no longer whitelists `_`)
  now fails CI if that assignment ever disappears.
- **Recovered decompiler loss:** luadec mangled the
  `syn/queue_on_teleport/fluxus` fallback chain into junk locals and left
  the captured register undefined; the beautifier rebuilds it from the
  bytecode (`luac -l` verified) as
  `queueOnTeleport = syn and syn.queue_on_teleport or queue_on_teleport or fluxus and fluxus.queue_on_teleport`.
- CI gates: `pipeline/check-undefined.js` fails on any identifier that is
  read but never defined (Roblox/executor environment names are
  whitelisted), and stock `luac` performs a full compile — not just a
  parse — of the final file.
- Beautified from luadec's raw output: decompiler `DECOMPILER ERROR`
  comments and per-function markers removed, member chains cleaned
  (`(game.Players).LocalPlayer` → `game.Players.LocalPlayer`), redundant
  parentheses stripped via a precedence-aware printer.
- The beautifier refuses to emit output unless a parse → print → reparse
  round-trip reproduces the identical AST, and CI re-checks the file with
  stock `luac -p`.
- luadec's register-level style (`l_18_5 = string; l_18_5 = l_18_5.char`)
  is preserved as-is — rewriting it would be decompilation, not
  formatting, and risks changing semantics.
- A leftover protector watermark (`if _ ~= "discord.gg/gQEH2uZxUk" then
  return end`) and the `__secureeq` helper are kept as-is so the output
  stays a faithful decompilation of the rebuilt bytecode.
