#!/usr/bin/env python3
"""Iterate symbolic pruning to a fixpoint.

Each round does two things:

  1. `symexec.neutralise_dead` rewrites the condition of every dispatch
     branch whose path condition is contradictory to the literal `false`,
     carrying an explicit proof (empty interval) for each rewrite.
  2. `simplify.simplify` folds the resulting constant `if`s away, which
     exposes the next layer of nesting, and then re-splits statements.

Rounds repeat until the byte size stops shrinking, so pruning can cascade:
removing one dead branch often makes its children's constraints usable.

Usage:
    python3 tools/prune_dead.py out/core_readable.luau -o out/core_pruned.luau

Every rewrite is justified by interval arithmetic on the dispatch variable
alone, so a surviving program must still reproduce the recorded trace.
"""
from __future__ import annotations

import argparse
from pathlib import Path

from simplify import simplify, split_statements
from symexec import neutralise_dead


def prune(text: str, max_rounds: int = 12, verbose: bool = True) -> str:
    prev = len(text)
    for rnd in range(1, max_rounds + 1):
        text, spans = neutralise_dead(text)
        text, removed, _ = simplify(text)
        if verbose:
            print(f"round {rnd}: neutralised {len(spans):3d} unreachable "
                  f"branches, folded {removed:4d} constant ifs, "
                  f"{prev} -> {len(text)} bytes")
        if len(text) >= prev:
            break
        prev = len(text)
    return text


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", type=Path)
    ap.add_argument("-o", "--out", type=Path, required=True)
    ap.add_argument("-n", "--rounds", type=int, default=12)
    args = ap.parse_args(argv)

    text = args.source.read_text(encoding="utf-8", errors="surrogateescape")
    before = len(text)
    out = prune(text, args.rounds)

    # a prune round's simplify() already splits statements, but the last round
    # may have ended early; make the layout idempotent
    out = split_statements(out)
    args.out.write_text(out, encoding="utf-8", errors="surrogateescape")
    print(f"total: {before} -> {len(out)} bytes "
          f"({100 * (before - len(out)) / before:.1f}% removed), "
          f"{out.count(chr(10))} lines")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
