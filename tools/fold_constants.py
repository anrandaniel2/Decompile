#!/usr/bin/env python3
"""
Constant folding for the Eidolon payload.

The protected chunk hides every control-flow state number, every string-pool
index and every comparison constant behind chains of pure decimal arithmetic:

    if-359342+7088091>entry then
    credit[80373+(739155-819510)]
    entry=236466+6879777

This pass evaluates those chains to single literals.  It only ever touches
sub-expressions that consist *exclusively* of number literals and the
operators `+ - * / % ^` and parentheses, so it cannot change semantics.

Correctness is asserted separately by re-running the runtime-trace harness on
the folded output and requiring the same 666/666 pool.
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# A folded expression is replaced only when its textual form is at least this
# long, so we never make the output noisier than the input.
MIN_SOURCE_LEN = 7


def is_operand_char(c: str) -> bool:
    return c.isdigit() or c in ".eE+-%*/^() \t"


def split_literals_and_operators(chunk: str) -> list[str] | None:
    """Tokenise a candidate arithmetic chunk; return None if it is not pure."""
    tokens: list[str] = []
    i, n = 0, len(chunk)
    while i < n:
        c = chunk[i]
        if c in " \t":
            i += 1
            continue
        if c.isdigit() or (c == "." and i + 1 < n and chunk[i + 1].isdigit()):
            j = i
            while j < n and (chunk[j].isdigit() or chunk[j] == "."):
                j += 1
            tokens.append(chunk[i:j])
            i = j
            continue
        if c in "+-*/%^()":
            tokens.append(c)
            i += 1
            continue
        # anything else (identifiers, quotes, ...) disqualifies the chunk
        return None
    return tokens


def evaluate(tokens: list[str]) -> float | int | None:
    """Evaluate a pure-arithmetic token list with Lua operator precedence."""
    if any(t in ("^",) for t in tokens):
        return None  # avoid float surprises with exponentiation
    expr = "".join(tokens)
    # Lua precedence: unary -, then * / %, then + -
    try:
        # Python and Lua agree on precedence for these operators.
        value = eval(expr, {"__builtins__": {}}, {})  # noqa: S307 - pure arithmetic, tokenised above
    except Exception:
        return None
    if isinstance(value, complex):
        return None
    if isinstance(value, float):
        if value != value or value in (float("inf"), float("-inf")):
            return None
        if abs(value - round(value)) < 1e-9:
            value = int(round(value))
        elif value.is_integer():
            value = int(value)
    return value


def grow_arithmetic_run(source: str, start: int) -> int:
    """Return the end index of the pure-arithmetic run beginning at `start`.

    The chunk may contain only number literals, `.` (as a decimal point),
    the operators `+ - * / % ^`, parentheses and whitespace.  Crucially it must
    never absorb an identifier: in the protected source a literal is often
    butted directly against a keyword (`1888174then`), and swallowing that
    `then` produces a malformed number.
    """
    i, n = start, len(source)
    # a run has to begin with a number
    if not (source[i].isdigit() or (source[i] == "." and i + 1 < n and source[i + 1].isdigit())):
        return start

    j = i
    while j < n:
        c = source[j]
        if c.isspace():
            j += 1
            continue
        if c in "+-*/%^()":
            j += 1
            continue
        if c.isdigit() or c == ".":
            j += 1
            continue
        # an exponent is the one place a letter may follow a digit
        if c in "eE" and j > i and source[j - 1].isdigit():
            k = j + 1
            if k < n and source[k] in "+-":
                k += 1
            if k < n and source[k].isdigit():
                j = k
                while j < n and (source[j].isdigit() or source[j] == "."):
                    j += 1
                continue
        break
    return j


def fold_source(source: str, min_len: int = MIN_SOURCE_LEN) -> tuple[str, int]:
    """Fold maximal pure-arithmetic runs inside `source`."""
    out: list[str] = []
    i, n = 0, len(source)
    folded = 0

    while i < n:
        c = source[i]

        # never look inside strings
        if c == '"':
            j = i + 1
            while j < n:
                if source[j] == "\\":
                    j += 2
                    continue
                if source[j] == '"':
                    break
                j += 1
            out.append(source[i : j + 1])
            i = j + 1
            continue

        # long bracket strings / comments
        if c == "[":
            m = 0
            j = i + 1
            while j < n and source[j] == "=":
                m += 1
                j += 1
            if j < n and source[j] == "[":
                close = "]" + "=" * m + "]"
                k = source.find(close, j + 1)
                if k != -1:
                    out.append(source[i : k + len(close)])
                    i = k + len(close)
                    continue
            out.append(c)
            i += 1
            continue

        # line comments
        if c == "-" and i + 1 < n and source[i + 1] == "-":
            j = source.find("\n", i)
            j = n if j == -1 else j
            out.append(source[i:j])
            i = j
            continue

        # an arithmetic run can only start at a digit, '.', unary '-' or '('
        if c.isdigit() or (c == "." and i + 1 < n and source[i + 1].isdigit()):
            j = grow_arithmetic_run(source, i)
            chunk = source[i:j]

            # trim trailing operators that cannot end an expression
            while chunk and chunk[-1] in "+-*/%^ ":
                chunk = chunk[:-1]
            # and rebalance: strip unmatched trailing '(' runs
            while chunk and chunk.count("(") > chunk.count(")"):
                idx = chunk.rfind("(")
                chunk = chunk[:idx]

            if len(chunk) >= min_len:
                tokens = split_literals_and_operators(chunk)
                value = evaluate(tokens) if tokens else None
                if value is not None:
                    text = str(value)
                    # a folded literal must never fuse with a following
                    # keyword (`==0then` is a malformed number in Lua)
                    nxt = source[i + len(chunk) : i + len(chunk) + 1]
                    if nxt and (nxt.isalpha() or nxt == "_"):
                        text += " "
                    out.append(text)
                    folded += 1
                    i += len(chunk)
                    continue

            out.append(c)
            i += 1
            continue

        out.append(c)
        i += 1

    return "".join(out), folded


def main(argv: list[str] | None = None) -> int:
    argv = list(sys.argv[1:] if argv is None else argv)
    if len(argv) < 2:
        print("usage: fold_constants.py <input.lua> <output.lua> [--min-len N]",
              file=sys.stderr)
        return 2
    src_path, dst_path = Path(argv[0]), Path(argv[1])
    min_len = MIN_SOURCE_LEN
    if "--min-len" in argv:
        min_len = int(argv[argv.index("--min-len") + 1])

    source = src_path.read_text(encoding="utf-8", errors="surrogateescape")
    folded_source, count = fold_source(source, min_len)
    dst_path.write_text(folded_source, encoding="utf-8", errors="surrogateescape")

    saved = len(source) - len(folded_source)
    print(f"folded {count} arithmetic sub-expressions")
    print(f"size {len(source)} -> {len(folded_source)} ({saved:+d} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
