# Decompile

Deobfuscation of a MoonSec V3 (Luau) protected script, using community-made
tools and a GitHub Actions pipeline.

**Result:** [`deobfuscated.lua`](deobfuscated.lua) — readable Lua 5.1 source
(≈60 KB, ~117 functions), produced entirely by the automated pipeline below.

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
| 3 | Build instrumented capture harness (executes the payload's own deserializer under a Lua VM and serializes its descriptor tree) | [fengari](https://github.com/fengari-lua/fengari) | `pipeline/extract.patch` + `pipeline/run_extract.js` |
| 4 | Convert the VM dispatch while-tree → decision tree, rebuild Lua 5.1 bytecode (handler fingerprints → opcode mapping) | [moonsec-js-deobf](https://github.com/luaprojects/moonsec-js-deobf) + [tupsutumppu](https://github.com/dex4er/tupsutumppu)-style `BytecodeDeobfuscator`/`Serializer` | `pipeline/driver.js` |
| 5 | Decompile the rebuilt bytecode to source | [luadec](https://github.com/viruscamp/luadec) | CI step |

The community tools are cloned at pinned commits in CI (they are not
vendored here); `pipeline/moonsec-opcodes.patch` carries the two extra
handler-fingerprint entries this variant needs.

## Running locally

```sh
# prerequisites: node >= 18, python3, gcc, make, git
git clone https://github.com/luaprojects/moonsec-js-deobf tools/moonsec-js-deobf
git -C tools/moonsec-js-deobf apply ../../pipeline/moonsec-opcodes.patch   # from repo root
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
cp work/folded.lua work/extract_full.lua
patch -o work/extract_full.lua work/folded.lua pipeline/extract.patch
node pipeline/run_extract.js work/extract_full.lua work/capture.json
node pipeline/driver.js
tools/luadec/luadec/luadec work/deobf.luac > deobfuscated.lua
```

## Output quality

- All 3 876 root VM instructions mapped (0 unknown opcodes); all 4 233
  handler fingerprints resolved.
- Readable control flow and API calls (`game.Players.LocalPlayer`,
  `Instance.new`, `:Connect(...)` etc.).
- luadec still emits some `DECOMPILER ERROR` comments (register-tracking
  limitations of the decompiler itself); surrounding code is intact.
- A leftover protector watermark (`if _ ~= "discord.gg/gQEH2uZxUk" then
  return end`) and the `__secureeq` helper are kept as-is so the output
  stays a faithful decompilation of the rebuilt bytecode.
