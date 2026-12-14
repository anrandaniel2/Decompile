#!/usr/bin/env python3
"""
Move the 666 encoded pool strings out of the readable core.

The loader keeps its strings in one table constructor next to
`local roster = {...}`.  Left inline it dominates the file: 666 quoted
literals on a handful of lines, all of them base64/base85 noise with no
structure a reader can learn from.  Hoisting them into a sibling module lets
the core read as code:

    local roster = require("./out/string_pool_encoded")

The move is a pure text transform and changes nothing at runtime -- the same
table is built by the required module and returned, so `roster` is identical.
`tests/verify_pool.py` inlines the pool again before running the harness, so
the verification path does not depend on this step.

Usage:
    python3 tools/redocument.py out/core_readable.luau \\
        -o out/core_readable.luau --pool out/string_pool_encoded.luau
"""

from __future__ import annotations

import argparse
import re
from pathlib import Path

# `local roster={...}` followed by the shuffle loop.  The constructor is one
# logical line even when the file has already been wrapped, so match to the
# `for entry,budget in ipairs(` that always follows it.
_ASSIGN = re.compile(r"local roster\s*=\s*\{")
_AFTER = re.compile(r"\}for entry,budget in ipairs\(")

POOL_HEADER = """-- out/string_pool_encoded.luau
-- The loader's 666 encoded strings, one per line, unchanged.
-- tools/redocument.py moves them here so the core reads as code.

return {
"""


def _split_entries(body: str) -> list[str]:
    """Split the constructor body into `"literal"` items, in order.

    The literals contain `;` and `,` both as separators and inside quotes, so
    the split has to respect string escapes rather than use `str.split`.
    """
    items: list[str] = []
    i = 0
    n = len(body)
    while i < n:
        ch = body[i]
        if ch == '"':
            j = i + 1
            while j < n:
                if body[j] == "\\":
                    j += 2
                    continue
                if body[j] == '"':
                    break
                j += 1
            items.append(body[i : j + 1])
            i = j + 1
        else:
            i += 1
    return items


def externalise(source: str, pool_path: str) -> tuple[str, str, int]:
    """Returns (new_core, pool_module_text, n_entries)."""
    m = _ASSIGN.search(source)
    if m is None:
        raise SystemExit("redocument: no `local roster={...}` to externalise")
    brace = m.end() - 1
    after = _AFTER.search(source, m.end())
    if after is None:
        raise SystemExit("redocument: could not find the end of the pool table")

    body = source[brace + 1 : after.start()]
    entries = _split_entries(body)
    if not entries:
        raise SystemExit("redocument: parsed zero pool entries")

    lines = [f"  [{i + 1}] = {lit}," for i, lit in enumerate(entries)]
    pool_text = POOL_HEADER + "\n".join(lines) + "\n}\n"

    replacement = f'local roster = require("{pool_path}")\n'
    core = source[: m.start()] + replacement + source[after.start() + 1 :]
    return core, pool_text, len(entries)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", type=Path)
    ap.add_argument("-o", "--out", type=Path, required=True)
    ap.add_argument("--pool", type=Path, default=Path("out/string_pool_encoded.luau"),
                    help="where to write the pool module")
    ap.add_argument("--module", default="./out/string_pool_encoded",
                    help="the require() spec written into the core; kept fixed so "
                         "the deliverable does not depend on where -o points")
    args = ap.parse_args()

    source = args.source.read_text(encoding="utf-8", errors="replace")
    core, pool_text, n = externalise(source, args.module)

    args.out.write_text(core, encoding="utf-8")
    args.pool.write_text(pool_text, encoding="utf-8")
    print(f"redocument: hoisted {n} pool entries into {args.pool}")
    print(f"redocument: {len(source)} -> {len(core)} bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
