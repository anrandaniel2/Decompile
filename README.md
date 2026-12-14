# Decompile

Deobfuscation workbench for a protected Luau chunk, plus a reproducible
verification pipeline.

The sample in `samples/input.luau` is a 1.1 MB "protected" script marketed as
**Eidolon / pasteblox**. It is not Prometheus, Luraph or MoonSec — it is a
hand-rolled string-pool + mini-VM wrapper, so the usual community deobfuscators
have nothing to match on. `tools/` reproduces the whole protection layer
statically, and a runtime trace from the original chunk proves the result
byte-for-byte.

## Result

| | |
|---|---|
| Strings decoded | **666 / 666**, verified three ways |
| Encodings reversed | custom-alphabet Base64 (`G…`) and Ascii85 (`(…`) |
| Output | `loader_deobfuscated.luau` — readable, semantically equivalent |
| Script's real behaviour | builds a Roblox UI (6 services, 32 colours, 5 tween presets) |

Read [`docs/DEOBFUSCATION_REPORT.md`](docs/DEOBFUSCATION_REPORT.md) for the full
write-up: the two alphabets, the three-range shuffle, the exact `=`/`==` and
Ascii85 tail rules, and why no off-the-shelf tool applies.

## Quick start

```bash
# 1. build or install the Luau CLI (CI does this from source)
#    https://github.com/luau-lang/luau

# 2. capture ground truth from the protected chunk
python3 tools/run_trace.py samples/input.luau --output out/runtime_trace.txt

# 3. decode the pool statically and verify against the trace
python3 tools/eidolon_deobfuscator.py samples/input.luau \
        --trace out/runtime_trace.txt --outdir out

# 4. rebuild the readable loader
python3 tools/build_loader.py

# 5. three-way check (Python / Luau reconstruction / runtime trace)
python3 tests/verify_pool.py --luau luau
```

Expected output of step 5:

```
[1] extracted 666 encoded entries (G=338, (=328)
[2] python decode vs runtime trace: 666/666
[3] Luau reconstruction produced 666 entries
[3] Luau vs Python: 666/666
[3] Luau vs runtime trace: 666/666

ALL CHECKS PASSED
```

## Layout

```
samples/input.luau              the protected chunk under analysis
tools/eidolon_deobfuscator.py   static string-pool decoder + verification
tools/run_trace.py              runs the original chunk and dumps its decoded pool
tools/build_loader.py           assembles the readable reconstruction
tools/trace_strings.luau        harness template used by run_trace.py
tests/verify_pool.py            three-way verification gate
loader_deobfuscated.luau    deliverable: readable loader
out/string_pool.luau            all 666 decoded entries
out/string_pool.json            machine-readable decode report
out/runtime_trace.txt           ground truth captured from the original
.github/workflows/deobfuscate.yml   CI: build Luau, rerun everything, upload artifacts
```
