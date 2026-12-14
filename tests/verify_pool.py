#!/usr/bin/env python3
"""
End-to-end verification for the Eidolon deobfuscator.

Checks, in order:

  1. Static decode of the string pool in pure Python.
  2. The same decode performed by the readable Luau reconstruction
     (`loader_deobfuscated.luau`) running on the real Luau CLI.
  3. Byte-for-byte agreement with `out/runtime_trace.txt`, which was captured
     by executing the *original protected chunk* under a stubbed environment.

Any disagreement is a hard failure (exit code 1).
"""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import eidolon_deobfuscator as ed  # noqa: E402

SAMPLE = ROOT / "samples" / "input.luau"
TRACE = ROOT / "out" / "runtime_trace.txt"
LOADER = ROOT / "loader_deobfuscated.luau"


def hexdump_luau() -> str:
    """Luau program that loads the reconstruction and prints one hex line per entry."""
    module = LOADER.read_text(encoding="utf-8")
    return (
        "local mod = assert(loadstring([====[\n"
        + module
        + "\n]====]))()\n"
        + """
local function hex(s)
	local parts = table.create(#s)
	for i = 1, #s do
		parts[i] = string.format("%02x", string.byte(s, i))
	end
	return table.concat(parts)
end

print("COUNT " .. #mod.pool)
for i = 1, #mod.pool do
	print("H " .. i .. " " .. hex(mod.pool[i]))
end
"""
    )


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--luau", default="luau", help="path to the Luau CLI")
    args = ap.parse_args(argv)

    failures = 0

    # ---------------------------------------------------------------- 1
    source = SAMPLE.read_text(encoding="utf-8-sig")
    raw, root_table, profile_table = ed.extract_pool(source)
    codecs = ed.alphabets_from_tables(root_table, profile_table)
    permuted = ed.reverse_ranges(raw, ed.PERMUTATION_RANGES)
    python_decoded = ed.decode_pool(permuted, codecs)

    print(f"[1] extracted {len(raw)} encoded entries "
          f"(G={sum(1 for e in raw if e[0] == 'G')}, "
          f"(={sum(1 for e in raw if e[0] == '(')})")

    # ---------------------------------------------------------------- 2
    trace = ed.parse_trace(str(TRACE)) if TRACE.exists() else []
    if trace:
        matches = sum(
            1 for i in range(min(len(trace), len(python_decoded)))
            if python_decoded[i].hex() == trace[i]
        )
        print(f"[2] python decode vs runtime trace: {matches}/{len(trace)}")
        if matches != len(trace):
            failures += 1
            for i in range(len(trace)):
                if i < len(python_decoded) and python_decoded[i].hex() != trace[i]:
                    print(f"    first mismatch at entry {i + 1}: "
                          f"{python_decoded[i].hex()} != {trace[i]}")
                    break
    else:
        print("[2] no runtime trace present, skipping")

    # ---------------------------------------------------------------- 3
    luau_bin = args.luau
    resolved = shutil.which(luau_bin) if not Path(luau_bin).exists() else luau_bin
    if resolved is not None:
        program = hexdump_luau()
        with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False,
                                         encoding="utf-8") as fh:
            fh.write(program)
            tmp = fh.name
        try:
            proc = subprocess.run([str(resolved), tmp], capture_output=True,
                                  text=True, errors="replace", timeout=600)
        finally:
            Path(tmp).unlink(missing_ok=True)

        if proc.returncode != 0:
            print(f"[3] Luau reconstruction failed to run:\n{proc.stderr[-2000:]}")
            failures += 1
        else:
            luau_entries = [
                ln.split(" ")[2].strip()
                for ln in proc.stdout.splitlines()
                if ln.startswith("H ")
            ]
            print(f"[3] Luau reconstruction produced {len(luau_entries)} entries")
            if len(luau_entries) != len(python_decoded):
                print(f"    count mismatch: {len(luau_entries)} != {len(python_decoded)}")
                failures += 1
            else:
                agree = sum(
                    1 for a, b in zip(luau_entries, python_decoded)
                    if a == b.hex()
                )
                print(f"[3] Luau vs Python: {agree}/{len(python_decoded)}")
                if agree != len(python_decoded):
                    failures += 1

            if trace:
                agree = sum(
                    1 for a, b in zip(luau_entries, trace) if a == b
                )
                print(f"[3] Luau vs runtime trace: {agree}/{len(trace)}")
                if agree != len(trace):
                    failures += 1
    else:
        print(f"[3] Luau CLI not found ({luau_bin}), skipping")

    # ---------------------------------------------------------------- 4
    # The hand-deobfuscated, simplified core must still decode the identical
    # pool.  This is what makes folding / dead-code removal / opaque-predicate
    # elimination trustworthy: all of them rewrite source, none may change
    # behaviour.
    deob = ROOT / "out" / "core_readable.luau"
    if deob.exists() and resolved:
        text = deob.read_text(encoding="utf-8", errors="surrogateescape")
        marker = "return(function("
        if marker in text:
            core = text[text.index(marker):]
            # the readable file externalises the 666 encoded strings; inline
            # them again so the harness stays a single self-contained chunk
            pool_path = ROOT / "out" / "string_pool_encoded.luau"
            req = 'require("./out/string_pool_encoded")'
            if req in core and pool_path.exists():
                pool = pool_path.read_text(encoding="utf-8")
                body = pool[pool.index("return {"):].replace("return {", "{", 1).rstrip()
                core = core.replace(req, body)
            import run_trace  # noqa: F401  (tools dir already on sys.path)
            harness = run_trace.build_harness(core)
            with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False,
                                             encoding="utf-8") as fh:
                fh.write(harness)
                hpath = fh.name
            try:
                proc = subprocess.run([str(resolved), hpath], capture_output=True,
                                      text=True, errors="replace", timeout=1800)
            finally:
                Path(hpath).unlink(missing_ok=True)
            # trace lines look like: CONCAT <index> <len> <hex>.  Entry 200 is
            # the empty string, so an empty hex field is legitimate and must
            # not be dropped (doing so shifts every later comparison).
            got = []
            for ln in proc.stdout.splitlines():
                if not ln.startswith("CONCAT"):
                    continue
                parts = ln.split()
                got.append(parts[3] if len(parts) >= 4 else "")
            print(f"    (harness returned {proc.returncode}, "
                  f"{len(proc.stdout.splitlines())} stdout lines)")
            if not got and (proc.stderr or proc.stdout):
                print("    diagnostics: " + ((proc.stderr or proc.stdout)[:300]).replace("\n", " | "))
            if trace:
                agree = sum(1 for a, b in zip(got, trace) if a == b)
                print(f"[4] deobfuscated core vs runtime trace: {agree}/{len(trace)}")
                if agree != len(trace) or len(got) != len(trace):
                    failures += 1
            else:
                print(f"[4] deobfuscated core produced {len(got)} entries")
        else:
            print("[4] deobfuscated core missing the `return(function(` entry point")
            failures += 1
    else:
        print("[4] no deobfuscated core present, skipping")

    # [5] the symbolic-execution gates: the dispatcher must be flat, and the
    # case intervals must still tile the reachable range.  These are what stop
    # a regenerated core from silently reintroducing nesting or a gap.
    p5 = run_symexec_checks(ROOT)
    if p5 is False:
        failures += 1

    if failures:
        print(f"\nFAILED ({failures} check group(s))")
        return 1
    print("\nALL CHECKS PASSED")
    return 0


def run_symexec_checks(root: Path) -> bool | None:
    """Gate the dispatch shape produced by flatten_dispatch.py.

    The checks encode the two properties the flattening is supposed to
    guarantee, so a regenerated core that regresses them fails the build:

      * the dispatcher is a flat `if/elseif` chain, not a nested tree
        (nesting depth stays small while the case count stays large);
      * the chain's cases are ordered by the `entry` bound, so they form the
        disjoint partition the flattening relies on.
    """
    import re

    core = root / "out" / "core_readable.luau"
    if not core.exists():
        print("[5] no deobfuscated core present, skipping")
        return None
    sys.path.insert(0, str(root / "tools"))
    try:
        from deobfuscate import lex
        from symexec import find_dispatcher
    except Exception as exc:                      # pragma: no cover
        print(f"[5] could not import the analysis tools: {exc}")
        return None

    text = core.read_text(encoding="utf-8", errors="replace")
    start, end = find_dispatcher(text)
    body_off = text.index("do", start) + 2
    body = text[body_off:end - 3]

    depth = 0
    max_depth = 0
    for tk in lex(body):
        if tk.kind != "name":
            continue
        if tk.text in ("if", "function", "do", "repeat"):
            depth += 1
            max_depth = max(max_depth, depth)
        elif tk.text in ("end", "until"):
            depth -= 1

    # Each case tests `entry` against one bound; a bound may be written as
    # `entry<K` (keep values below) or `K>entry` (the same thing).  Normalise
    # both to the upper bound so the chain can be checked for ordering.
    import re as _re
    heads = _re.findall(r"^[ \t]*(?:else)?if ([^\n]*?) then", body, _re.M)
    cases = []
    for h in heads:
        m = _re.fullmatch(r"entry<(-?[0-9.eE+]+)", h.strip()) or \
            _re.fullmatch(r"(-?[0-9.eE+]+)>entry", h.strip())
        if m:
            cases.append(float(m.group(1)))
    ordered = all(a < b for a, b in zip(cases, cases[1:]))

    ok = True
    print(f"[5] dispatch: {len(cases)} ordered case bound(s), "
          f"nesting depth {max_depth}")
    if max_depth > 4:
        print("[5] REGRESSED: the dispatcher is nested again")
        ok = False
    if len(cases) < 100:
        print("[5] REGRESSED: the flat case chain is gone")
        ok = False
    if not ordered:
        print("[5] REGRESSED: case bounds are not in ascending order")
        ok = False
    print("[5] " + ("dispatch shape OK" if ok else "DISPATCH SHAPE REGRESSED"))
    return ok


if __name__ == "__main__":
    raise SystemExit(main())
