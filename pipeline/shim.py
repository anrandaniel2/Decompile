#!/usr/bin/env python3
"""Luau -> Lua 5.1 source shim.

Rewrites Luau compound assignments (`a += b`, `a -= b`, `a *= -1`, ...) into
plain Lua 5.1 assignments (`a = a + (b)`, ...) so stock Lua parsers
(luaparse, ANTLR Lua.g4, luac) can read MoonSec V3 output.

String literals, long brackets and comments are token-masked first so that
`-=` inside prose/junk strings is never touched. Every compound assignment
found in this script's style has a simple primary-expression RHS (identifier,
signed number), but the RHS parser also handles balanced parens and strings.
"""
import re
import sys


def build_mask(data: str) -> bytearray:
    n = len(data)
    mask = bytearray(n)
    i = 0
    while i < n:
        c = data[i]
        if c in "'\"":
            j = i + 1
            while j < n:
                if data[j] == "\\":
                    j += 2
                    continue
                if data[j] == c:
                    j += 1
                    break
                if data[j] == "\n":  # unterminated short string: bail
                    break
                j += 1
            mask[i:j] = b"\x01" * (j - i)
            i = j
            continue
        m = re.match(r"\[(=*)\[", data[i:])
        if m:
            close = "]" + m.group(1) + "]"
            end = data.find(close, i + len(m.group(0)))
            j = (end + len(close)) if end != -1 else n
            mask[i:j] = b"\x01" * (j - i)
            i = j
            continue
        if c == "-" and data.startswith("--", i):
            if data.startswith("--[[", i):
                end = data.find("]]", i + 4)
                j = (end + 2) if end != -1 else n
            else:
                j = data.find("\n", i)
                j = n if j == -1 else j
            mask[i:j] = b"\x01" * (j - i)
            i = j
            continue
        i += 1
    return mask


def parse_primary(data: str, pos: int) -> int:
    """Return end offset of the primary expression starting at/after pos."""
    n = len(data)
    while pos < n and data[pos] in " \t":
        pos += 1
    if pos >= n:
        return pos
    c = data[pos]
    if c in "'\"":  # short string
        j = pos + 1
        while j < n:
            if data[j] == "\\":
                j += 2
                continue
            if data[j] == c:
                return j + 1
            if data[j] == "\n":
                break
            j += 1
        return j
    m = re.match(r"\[(=*)\[", data[pos:])
    if m:  # long string
        close = "]" + m.group(1) + "]"
        end = data.find(close, pos + len(m.group(0)))
        return (end + len(close)) if end != -1 else n
    if c == "(":  # balanced parens
        depth = 0
        j = pos
        sub = build_mask(data[pos:])  # ignore parens inside strings/comments
        while j < n:
            if not sub[j - pos]:
                if data[j] == "(":
                    depth += 1
                elif data[j] == ")":
                    depth -= 1
                    if depth == 0:
                        return j + 1
            j += 1
        return n
    if c == "-" or c == "#":  # unary op: consume operand primary
        return parse_primary(data, pos + 1)
    m = re.match(r"[A-Za-z_]\w*|0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?", data[pos:])
    if m:
        return pos + m.end()
    return pos  # nothing recognised: zero-width (caller keeps text as-is)


COMPOUND = re.compile(r"(?<![\w.:])([A-Za-z_]\w*)\s*(\+|-|\*|/|%|\^)=(?!=)")


def shim(data: str) -> tuple[str, int]:
    mask = build_mask(data)
    hits = [m for m in COMPOUND.finditer(data) if not mask[m.start(2)]]
    out = data
    for m in reversed(hits):  # right-to-left keeps offsets valid
        name, op = m.group(1), m.group(2)
        rhs_start = m.end()
        rhs_end = parse_primary(data, rhs_start)
        rhs = data[rhs_start:rhs_end]
        # a op= b  ==>  a = a op (b)   (LHS is a bare local/global name here)
        replacement = f"{name} = {name} {op} ({rhs})"
        out = out[: m.start()] + replacement + out[rhs_end:]
    return out, len(hits)


def main() -> int:
    if len(sys.argv) != 3:
        print("usage: luau_shim.py <input> <output>", file=sys.stderr)
        return 2
    src, dst = sys.argv[1], sys.argv[2]
    with open(src, encoding="utf-8") as f:
        data = f.read()
    out, count = shim(data)
    with open(dst, "w", encoding="utf-8") as f:
        f.write(out)
    print(f"[shim] rewrote {count} Luau compound assignments -> {dst}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
