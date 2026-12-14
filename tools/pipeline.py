#!/usr/bin/env python3
"""Run the whole deobfuscation pipeline in order.

Stages, each of which is also usable on its own:

  1. `prune_dead`   -- symbolic execution proves dispatch branches unreachable
                       and folds them away (interval arithmetic on `entry`).
  2. `symexec --simplify-conditions`
                    -- fold arithmetic conditions to the plain bound they equal.
  3. `flatten_dispatch`
                    -- replace the nested decision tree by a flat `elseif`
                       chain over the disjoint `entry` intervals it tests.
  4. `prune_dead` again, to pick up anything the flattening exposed.

The guard against silently changing behaviour is `tests/verify_pool.py`,
which runs the result and compares it with the recorded runtime trace.

Usage:
    python3 tools/pipeline.py out/core_readable.luau -o out/core_final.luau
"""
from __future__ import annotations

import argparse
import tempfile
from pathlib import Path

from flatten_dispatch import flatten
from prune_dead import prune
from simplify import (split_statements, strip_empty_blocks,
                      strip_dead_nil_clears, wrap_long_tables,
                      fold_index_arithmetic, strip_dead_locals, split_elseif)
from symexec import simplify_conditions


HEADER = """-- ===========================================================================
-- DEOBFUSCATED CORE  --  shaman op drtive (pasteblox key system)
--
-- Regenerate with:  python3 tools/pipeline.py <input> -o out/core_readable.luau
--
-- The original payload was one 1.1 MB statement. It carried a hand-written,
-- unnamed protection scheme: control-flow flattening over a `while entry`
-- dispatcher, a 666-string encrypted pool, and a dead telemetry subsystem.
-- It is not Prometheus or any published obfuscator.
--
-- What the pipeline proved and removed, in the order it runs:
--
--   * 964 dispatch branches whose path condition on `entry` was empty
--     (interval arithmetic), leaving the 223 distinguishable cases;
--   * the dispatcher's nesting: its terminals are a *disjoint* partition of
--     `entry`, so the 10-deep decision tree is now a flat `if/elseif` chain
--     with identical behaviour;
--   * 1,045 `x,y=nil,nil` temporaries that are never read afterwards;
--   * 183 constant index/argument expressions, e.g. credit[(1097393-530789)
--     +-566340] -> credit[264];
--   * the dead `profileTelemetry` subsystem, whose `enabled` flag starts
--     false and whose `enable()` is never called.
--
-- What was NOT touched: the string pool (./string_pool_encoded.luau, 666
-- entries), the two custom alphabets, and the decoder that uses them. Those
-- decode to the same 666 strings the original produced, which is what
-- tests/verify_pool.py checks.
--
-- Still obfuscated: the 70 temporaries in the dispatcher carry meaningless
-- names (drainingRoot, packedCredit, ...), and the 223 cases are keyed by
-- numeric `entry` ranges rather than by meaning. The control flow is flat and
-- the data flow is readable, but the state numbering is not recovered.
-- ===========================================================================

"""


def strip_old_header(text: str) -> str:
    """Drop a previously generated banner so re-runs do not stack them.

    The banner is everything up to and including the closing `-- ====` rule,
    but only when it is a comment block at the very top of the file.
    """
    if not text.startswith("-- ="):
        return text
    lines = text.split("\n")
    end = None
    for i, line in enumerate(lines):
        if i == 0:
            continue
        if line.startswith("-- =") and set(line[3:].strip()) == {"="}:
            end = i
            break
        if not line.startswith("--") and line.strip():
            return text
    if end is None:
        return text
    return "\n".join(lines[end + 1:]).lstrip("\n")


def run(text: str, args_pool_module: str = "./out/string_pool_encoded"):
    print(f"input: {len(text)} bytes")
    text = prune(text)
    print(f"after pruning: {len(text)} bytes")

    text, n = simplify_conditions(text)
    print(f"after folding {n} arithmetic conditions: {len(text)} bytes")

    # make every conditional binary (`else if` + extra `end`) so the tree
    # walker never has to special-case chain keywords
    text, n_chain = split_elseif(text)
    print(f"rewrote {n_chain} elseif chain(s) as nested else-if")
    text, problems = flatten(text)
    if problems:
        print("flattening skipped:")
        for p in problems:
            print("  -", p)
    else:
        print(f"after flattening: {len(text)} bytes")

    text = prune(text)
    text, n = strip_empty_blocks(text)
    print(f"removed {n} empty do..end blocks")

    # the nil-clear pass needs one statement per line to reason about blocks
    text = split_statements(text)
    text, dropped, kept = strip_dead_nil_clears(text)
    print(f"removed {dropped} unobservable nil-clears ({kept} kept as live)")
    text = split_statements(text)
    text, n = fold_index_arithmetic(text)
    print(f"folded {n} constant index/argument expressions")
    text, n = wrap_long_tables(text)
    print(f"wrapped {n} long table constructors")

    text, n, names = strip_dead_locals(text)
    print(f"removed {n} dead local(s): {', '.join(names) if names else '-'}")

    # Last: hoist the 666 encoded literals into a sibling module so the core
    # reads as code.  This is a pure text move -- the same table is built and
    # returned, so `roster` is unchanged at runtime.
    from redocument import externalise
    text, pool_text, n_pool = externalise(text, args_pool_module)
    print(f"hoisted {n_pool} pool entries to {args_pool_module}")
    return text, pool_text


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", type=Path)
    ap.add_argument("-o", "--out", type=Path, required=True)
    ap.add_argument("--pool", type=Path, default=Path("out/string_pool_encoded.luau"),
                    help="where the hoisted string-pool module is written")
    ap.add_argument("--pool-module", default="./out/string_pool_encoded",
                    help="require() spec written into the core (fixed on purpose)")
    args = ap.parse_args(argv)

    src = args.source.read_text(encoding="utf-8", errors="surrogateescape")
    out, pool_text = run(src, args.pool_module)
    out = HEADER + strip_old_header(out)
    args.out.write_text(out, encoding="utf-8", errors="surrogateescape")
    if pool_text is not None:
        args.pool.write_text(pool_text, encoding="utf-8")
    # report real byte counts: the chunk contains a few non-ASCII characters
    # (· and İ, from the script's own UI copy) so len(str) under-reports
    n_in = len(src.encode("utf-8", "surrogateescape"))
    n_out = args.out.stat().st_size
    print(f"\ntotal: {n_in} -> {n_out} bytes "
          f"({100 * (n_in - n_out) / n_in:.1f}% smaller), "
          f"{out.count(chr(10))} lines")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
