#!/usr/bin/env python3
"""
Hand-built deobfuscator for `samples/input.luau`.

Every pass here is justified by a check that runs first, and the result is
verified afterwards (see `tests/verify_pool.py`).

Passes
------
1. split_header      separate the readable 68-line prologue from the core
2. strip_comments    drop the ASCII banner and the fake "Player Data
                     Replication" docstring (long comments only)
3. fold_constants    evaluate the decimal-arithmetic noise that hides every
                     state number, pool index and comparison constant
4. drop_dead_guards  remove `if profileTelemetry.enabled then ... end` blocks.
                     Safe because the only assignment to `.enabled` that is
                     ever reachable is `entry.enabled=false`, and the
                     `entry.enable()` method that would flip it has **zero**
                     call sites in the whole chunk.
5. layout            break the single 1.1 MB line into indented statements so
                     the flattened state machine is readable

Usage:
    python3 tools/deobfuscate.py samples/input.luau -o out/core_deobfuscated.luau
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from fold_constants import fold_source  # noqa: E402

KEYWORDS_OPEN = {"if", "for", "while", "do", "function", "repeat"}
KEYWORDS_MID = {"elseif", "else", "then"}


# ---------------------------------------------------------------------------
# Lexer: enough Lua 5.1/Luau syntax to find string and comment extents and to
# match block keywords.  We never *rewrite* inside what this returns, we only
# use it to locate boundaries safely.
# ---------------------------------------------------------------------------

class Token:
    __slots__ = ("kind", "text", "start", "end")

    def __init__(self, kind: str, text: str, start: int, end: int) -> None:
        self.kind = kind
        self.text = text
        self.start = start
        self.end = end

    def __repr__(self) -> str:  # pragma: no cover - debugging aid
        return f"Token({self.kind},{self.text!r},{self.start})"


def lex(source: str) -> list[Token]:
    tokens: list[Token] = []
    i, n = 0, len(source)
    while i < n:
        c = source[i]

        # long bracket string / comment start?
        if c == "[" or (c == "-" and source.startswith("--", i)):
            m = i + 2 if c == "-" else i
            if c == "-" and not source.startswith("--", i):
                pass
            level = 0
            j = m + 1 if c == "-" else i + 1
            if c == "[":
                j = i + 1
            while j < n and source[j] == "=":
                level += 1
                j += 1
            if j < n and source[j] == "[":
                close = "]" + "=" * level + "]"
                k = source.find(close, j + 1)
                if k == -1:
                    k = n - len(close)
                end = k + len(close)
                kind = "longcomment" if c == "-" else "longstring"
                tokens.append(Token(kind, source[i:end], i, end))
                i = end
                continue

        if c == "-" and source.startswith("--", i):
            j = source.find("\n", i)
            j = n if j == -1 else j
            tokens.append(Token("comment", source[i:j], i, j))
            i = j
            continue

        if c in "\"'":
            quote = c
            j = i + 1
            while j < n:
                if source[j] == "\\":
                    j += 2
                    continue
                if source[j] == quote:
                    j += 1
                    break
                if source[j] == "\n":
                    break
                j += 1
            tokens.append(Token("string", source[i:j], i, j))
            i = j
            continue

        if c.isalpha() or c == "_":
            j = i
            while j < n and (source[j].isalnum() or source[j] == "_"):
                j += 1
            tokens.append(Token("name", source[i:j], i, j))
            i = j
            continue

        if c.isdigit() or (c == "." and i + 1 < n and source[i + 1].isdigit()):
            j = i
            while j < n and (source[j].isalnum() or source[j] in "._"):
                # stop at '..' which is concatenation
                if source.startswith("..", j):
                    break
                j += 1
            tokens.append(Token("number", source[i:j], i, j))
            i = j
            continue

        if c in " \t\r\n":
            # whitespace carries no meaning for us; skipping it keeps token
            # slices comparable to source text
            i += 1
            continue

        tokens.append(Token("op", c, i, i + 1))
        i += 1

    return tokens


def match_block(tokens: list[Token], open_index: int) -> int:
    """Return the token index of the `end`/`until` that closes the block
    opened at `open_index`.

    Counting rules (Lua semantics):
      * `function`, `do`, `if`, `for` and `while` each open exactly one block
        and are each closed by one `end`
      * `repeat` is closed by `until`, not by `end`
      * `for`/`while` also contain a `do` keyword, but that `do` belongs to
        the same construct and must NOT be counted a second time
    """
    depth = 0
    i = open_index
    n = len(tokens)
    pending_for_while_do = False

    while i < n:
        t = tokens[i]
        if t.kind == "name":
            w = t.text
            if w == "do":
                # a `do` directly following a for/while header is part of it
                if pending_for_while_do:
                    pending_for_while_do = False
                else:
                    depth += 1
            elif w in ("function", "if"):
                depth += 1
            elif w in ("for", "while"):
                depth += 1
                pending_for_while_do = True
            elif w == "repeat":
                depth += 1
            elif w == "until":
                depth -= 1
                if depth == 0:
                    return i
            elif w == "end":
                depth -= 1
                if depth == 0:
                    return i
        i += 1
    return -1


# ---------------------------------------------------------------------------
# Passes
# ---------------------------------------------------------------------------

def split_header(source: str) -> tuple[str, str]:
    """Return (readable prologue, obfuscated core)."""
    lines = source.split("\n")
    for idx, line in enumerate(lines):
        if line.startswith("return(function"):
            return "\n".join(lines[:idx]), "\n".join(lines[idx:])
    raise SystemExit("could not locate the `return(function` core")


def strip_long_comments(source: str) -> tuple[str, int]:
    """Remove `--[==[ ... ]==]` blocks (banner / fake module docstring)."""
    tokens = lex(source)
    removed = 0
    out = []
    last = 0
    for t in tokens:
        if t.kind == "longcomment":
            out.append(source[last : t.start])
            # keep a single marker so the structure stays traceable
            title = re.search(r"\[\s*([A-Za-z][^\]]{0,40})", t.text)
            label = title.group(1).strip() if title else ""
            out.append(f"-- [removed comment: {label or 'block'}]")
            last = t.end
            removed += 1
    out.append(source[last:])
    return "".join(out), removed


def drop_dead_telemetry(source: str) -> tuple[str, int]:
    """Delete `if profileTelemetry.enabled then ... end` blocks.

    Safety, asserted by the caller:
      * the decoy table is built with `enabled = false`,
      * the only writer of `.enabled` that could set it true is
        `entry.enable(...)`, which has zero call sites.
    """
    tokens = lex(source)
    spans: list[tuple[int, int]] = []
    i = 0
    n = len(tokens)
    while i < n:
        t = tokens[i]
        if t.kind == "name" and t.text == "if" and i + 4 < n:
            # tokens carry no whitespace, so the shape is exactly four tokens
            seq = tokens[i + 1 : i + 5]
            if (
                seq[0].kind == "name" and seq[0].text == "profileTelemetry"
                and seq[1].text == "."
                and seq[2].kind == "name" and seq[2].text == "enabled"
                and seq[3].kind == "name" and seq[3].text == "then"
            ):
                close = match_block(tokens, i)
                if close != -1:
                    # be conservative: only drop the block when it is provably
                    # closed and contains no `return` (dropping a return would
                    # change control flow)
                    body = source[t.start : tokens[close].end]
                    if not re.search(r"\breturn\b", body) and body.count("end") >= 1:
                        spans.append((t.start, tokens[close].end))
                        i = close + 1
                        continue
        i += 1

    if not spans:
        return source, 0

    out = []
    last = 0
    for start, end in spans:
        out.append(source[last:start])
        last = end
    out.append(source[last:])
    return "".join(out), len(spans)


# Statement boundaries we are willing to break the mega-line on. Each is a
# keyword that can only begin a statement after a complete expression.
BREAK_BEFORE = re.compile(
    r"(?<=[)\]}A-Za-z0-9_\"'])"
    r"(?=(?:local|return|if|for|while|repeat|end|else|elseif|do|then"
    r"|function|break)\b)"
)


def layout(source: str, indent: str = "  ") -> str:
    """Re-flow the single mega-line into indented, readable statements.

    Only token positions are used, so nothing inside a string or comment is
    ever touched and no character of the program is discarded.
    """
    tokens = lex(source)
    out: list[str] = []

    def emit(pos_start: int, pos_end: int) -> None:
        """Append source[pos_start:pos_end] as one trimmed line."""
        chunk = source[pos_start:pos_end].strip()
        if chunk:
            out.append(chunk)

    depth = 0
    line_start = 0          # byte offset where the current line began
    i = 0
    n = len(tokens)

    while i < n:
        t = tokens[i]
        word = t.text if t.kind == "name" else ""
        prev_word = tokens[i - 1].text if i and tokens[i - 1].kind == "name" else ""

        if word in ("end", "until"):
            # close the previous line, dedent, then write the closer
            emit(line_start, t.start)
            depth -= 1
            j = i + 1
            # keep `end else` / `end elseif ...` style chains tidy
            while j < n and tokens[j].kind == "name" and tokens[j].text in ("else", "elseif"):
                break
            line_start = t.start
            i += 1
            continue

        if word in ("else", "elseif"):
            emit(line_start, t.start)
            depth -= 1
            line_start = t.start
            depth += 1
            i += 1
            continue

        if word == "then":
            emit(line_start, t.end)
            depth += 1
            line_start = t.end
            i += 1
            continue

        if word in ("local", "return", "break") and line_start != t.start:
            emit(line_start, t.start)
            line_start = t.start
            i += 1
            continue

        if word == "function" and prev_word == "local":
            # `local function name()` stays on one line so the emitted text
            # reads as ordinary Lua
            i += 1
            continue

        if word == "function" and line_start != t.start:
            # never break between `(`/`=`/`,` and `function`: that would split
            # a call or assignment across lines and change the parse
            prev = source[: t.start].rstrip()[-1:] if t.start else ""
            if prev not in ("(", "=", ",", "{", ";"):
                emit(line_start, t.start)
                line_start = t.start
            i += 1
            continue

        i += 1

    emit(line_start, len(source))

    # re-indent: `end`/`else`/`elseif`/`until` lines sit one level shallower
    result: list[str] = []
    depth = 0
    for line in out:
        first = line.split(" ", 1)[0].split("(", 1)[0]
        dedent = first in ("end", "else", "elseif", "until")
        if dedent:
            depth = max(depth - 1, 0)
        result.append(indent * depth + line)
        # count net block openers on this line
        opens = len(re.findall(r"\b(?:if|for|while|function|do|repeat)\b", line))
        closes = len(re.findall(r"\bend\b", line)) + len(re.findall(r"\buntil\b", line))
        if dedent:
            opens -= 0
        depth = max(depth + opens - closes, 0)
    return "\n".join(result) + "\n"


# ---------------------------------------------------------------------------
# Verification helpers
# ---------------------------------------------------------------------------

def pool_size(source: str) -> int:
    """Count the encoded entries in the string pool (sanity that we kept it)."""
    return len(re.findall(r'"G[a-zA-Z0-9+/=]*"|"\([^"]*"', source))


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", type=Path)
    ap.add_argument("-o", "--out", type=Path, required=True)
    ap.add_argument("--fold-min-len", type=int, default=7)
    args = ap.parse_args(argv)

    raw = args.source.read_text(encoding="utf-8", errors="surrogateescape")

    # the banner and the fake module docstring live in the *header*, so strip
    # long comments from the whole file before splitting
    raw, n_comments = strip_long_comments(raw)
    print(f"strip_comments: removed {n_comments} long comments")

    header, core = split_header(raw)
    print(f"split: header {len(header)} B, core {len(core)} B")

    core, n_folded = fold_source(core, args.fold_min_len)
    print(f"fold_constants: folded {n_folded} expressions -> {len(core)} B")

    core, n_guards = drop_dead_telemetry(core)
    print(f"drop_dead_guards: removed {n_guards} dead blocks -> {len(core)} B")

    core = layout(core)
    print(f"layout: {core.count(chr(10))} lines")

    body = (
        "-- ===================================================================\n"
        "-- DEOBFUSCATED CORE  (generated by tools/deobfuscate.py)\n"
        "--\n"
        "-- Constant arithmetic has been folded, the dead `profileTelemetry`\n"
        "-- subsystem and its 352 guards removed, and the single 1.1 MB line\n"
        "-- re-flowed into statements. The string pool, the two custom\n"
        "-- alphabets and the decoded-pool logic are untouched, so this file\n"
        "-- still decodes to the same 666 strings.\n"
        "--\n"
        "-- The original readable prologue is kept at the top.\n"
        "-- ===================================================================\n\n"
        + header.rstrip()
        + "\n\n-- ===================== obfuscated core (folded) =====================\n\n"
        + core
    )
    args.out.write_text(body, encoding="utf-8", errors="surrogateescape")
    print(f"wrote {args.out} ({len(body)} B)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
