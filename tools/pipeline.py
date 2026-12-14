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
                      fold_index_arithmetic, strip_dead_locals)
from symexec import simplify_conditions


def run(text: str) -> str:
    print(f"input: {len(text)} bytes")
    text = prune(text)
    print(f"after pruning: {len(text)} bytes")

    text, n = simplify_conditions(text)
    print(f"after folding {n} arithmetic conditions: {len(text)} bytes")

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
    return text


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", type=Path)
    ap.add_argument("-o", "--out", type=Path, required=True)
    args = ap.parse_args(argv)

    src = args.source.read_text(encoding="utf-8", errors="surrogateescape")
    out = run(src)
    args.out.write_text(out, encoding="utf-8", errors="surrogateescape")
    print(f"\ntotal: {len(src)} -> {len(out)} bytes "
          f"({100 * (len(src) - len(out)) / len(src):.1f}% smaller), "
          f"{out.count(chr(10))} lines")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
