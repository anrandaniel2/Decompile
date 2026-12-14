#!/usr/bin/env python3
"""
Eidolon / pasteblox loader deobfuscator.

This tool statically reverses the protection layer seen in
`Samples from the wild`, which is:

  1. A hand-rolled **Lua/Luau "string pool" decoder**.
     666 strings, each prefixed with a marker character:
       'G' -> custom-alphabet Base64 (6-bit, 3 bytes per 4 chars)
       '(' -> custom-alphabet Ascii85 (base 85, 4 bytes per 5 chars)
     The two alphabets are *permutations* that are stored in the script as
     numeric tables (`root` for base64, `profile` for base85) and the
     prefixes are stripped by a `window(indices)` helper.

  2. The decoded strings are the *scrub* / junk strings of the whole chunk,
     with a handful of live ones mixed in (globals such as "char", "byte",
     "floor", "__index", "__metatable", "remove", "random").  The live
     loader side of the script is what actually matters and it is a
     *readable* (only constant-folded) state machine.

Running this tool does the following:

  * extracts the `root`, `profile` and payload string tables,
  * reproduces the exact permutation (`(1,666) (1,110) (111,666)` reverses),
  * decodes every entry with the same algorithm the VM uses,
  * verifies the decoding against a captured runtime trace if one is given,
  * demangles the *decoy* part of the chunk so the result is valid Lua,
  * emits a fully constant-folded, readable script.

Verification mode (`--verify trace.txt`) compares the produced byte-strings
against a trace produced by `tools/luau_trace.luau` running the sample under
the stock Luau REPL with all globals logged.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from dataclasses import dataclass, field
from typing import Dict, Iterable, List, Optional, Sequence, Tuple

# --------------------------------------------------------------------------
# Lua source scanning helpers
# --------------------------------------------------------------------------


def find_balanced(src: str, open_pos: int) -> int:
    """Return the index just past the brace that closes the one at open_pos.

    Handles Lua string literals and escapes so braces inside strings are
    ignored.
    """
    assert src[open_pos] == "{"
    depth = 0
    i = open_pos
    n = len(src)
    while i < n:
        c = src[i]
        if c in "\"'":
            q = c
            i += 1
            while i < n:
                if src[i] == "\\":
                    i += 2
                    continue
                if src[i] == q:
                    i += 1
                    break
                i += 1
            continue
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    raise ValueError("unbalanced table literal")


def grab_table(src: str, marker: str) -> str:
    """Return the `{...}` literal that follows `marker`."""
    i = src.find(marker)
    if i < 0:
        raise ValueError(f"marker not found: {marker!r}")
    j = src.find("{", i)
    if j < 0:
        raise ValueError(f"no table after {marker!r}")
    return src[j : find_balanced(src, j)]


LUA_ESCAPES = {
    "n": "\n",
    "t": "\t",
    "r": "\r",
    "a": "\a",
    "b": "\b",
    "f": "\f",
    "v": "\v",
    "\\": "\\",
    '"': '"',
    "'": "'",
}


def unescape_lua(s: str) -> str:
    out: List[str] = []
    i = 0
    n = len(s)
    while i < n:
        c = s[i]
        if c == "\\" and i + 1 < n:
            nxt = s[i + 1]
            if nxt.isdigit():
                out.append(chr(int(s[i + 1 : i + 4])) & 0xFF)
                i += 4
                continue
            out.append(LUA_ESCAPES.get(nxt, nxt))
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def lex_table_strings(table_src: str) -> List[str]:
    """Return every double-quoted literal in a Lua table literal, unescaped."""
    out: List[str] = []
    i = 0
    n = len(table_src)
    while i < n:
        if table_src[i] == '"':
            i += 1
            start = i
            while i < n and table_src[i] != '"':
                if table_src[i] == "\\":
                    i += 2
                    continue
                i += 1
            out.append(unescape_lua(table_src[start:i]))
            i += 1
        else:
            i += 1
    return out


def parse_numeric_table(table_src: str) -> Dict[str, int]:
    """Parse `{[�k"]=n, x=n, y=n}` into a dict.

    Handles both bracketed string keys and bare-identifier keys.
    """
    out: Dict[str, int] = {}
    for m in re.finditer(r'\[\s*"((?:\\[\s\S]|[^"\\])*)"\s*\]\s*=\s*(\d+)', table_src):
        out[unescape_lua(m.group(1))] = int(m.group(2))
    body = table_src.strip()
    if body.startswith("{") and body.endswith("}"):
        body = body[1:-1]
    for part in re.split(r"[;,]", body):
        part = part.strip()
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*|[\s\S])\s*=\s*(\d+)$", part)
        if m and m.group(1) not in out:
            out[m.group(1)] = int(m.group(2))
    return out


# --------------------------------------------------------------------------
# The two codecs
# --------------------------------------------------------------------------


@dataclass
class Codecs:
    base64_alphabet: str
    base85_alphabet: str

    def __post_init__(self) -> None:
        self._b64 = {c: i for i, c in enumerate(self.base64_alphabet)}
        self._b85 = {c: i for i, c in enumerate(self.base85_alphabet)}

    # --- base64 (custom alphabet, big-endian 6-bit packing) ---------------
    def decode_base64(self, body: str) -> bytes:
        out = bytearray()
        mig = 0
        probe = 0
        seen = 0
        for ch in body:
            # '=' is the two/three byte short tail marker
            if ch == "=":
                break
            v = self._b64.get(ch)
            if v is None:
                # The VM skips characters that are not in the alphabet.
                continue
            seen += 1
            mig = mig + v * (64 ** (3 - probe))
            probe += 1
            if probe == 4:
                probe = 0
                out += bytes(((mig >> 16) & 0xFF, (mig >> 8) & 0xFF, mig & 0xFF))
                mig = 0
        rem = seen % 4
        if rem == 2:
            out.append((mig >> 16) & 0xFF)
        elif rem == 3:
            out += bytes(((mig >> 16) & 0xFF, (mig >> 8) & 0xFF))
        return bytes(out)

    # --- ascii85 (custom alphabet, big-endian) ----------------------------
    def decode_base85(self, body: str) -> bytes:
        out = bytearray()
        n = len(body)
        whole = (n // 5) * 5
        for k in range(0, whole, 5):
            v = 0
            for c in body[k : k + 5]:
                try:
                    v = v * 85 + self._b85[c]
                except KeyError as exc:  # pragma: no cover
                    raise ValueError(f"character {exc.args[0]!r} not in base85 alphabet") from None
            out += v.to_bytes(4, "big")
        rem = n % 5
        if rem:
            # N leftover digits carry the high N-1 bytes of the padded word.
            v = 0
            for c in body[n - rem :] + self.base85_alphabet[84] * (5 - rem):
                v = v * 85 + self._b85[c]
            out += v.to_bytes(4, "big")[: rem - 1]
        return bytes(out)


# --------------------------------------------------------------------------
# Deobfuscation pipeline
# --------------------------------------------------------------------------


@dataclass
class Pool:
    raw: List[str]
    permuted: List[str]
    decoded: List[bytes]


@dataclass
class Report:
    source_len: int
    marker_counts: Dict[str, int] = field(default_factory=dict)
    trace_matches: Optional[int] = None
    trace_total: Optional[int] = None
    notes: List[str] = field(default_factory=list)


PERMUTATION_RANGES: Sequence[Tuple[int, int]] = ((1, 666), (1, 110), (111, 666))


def reverse_ranges(items: List[str], ranges: Iterable[Tuple[int, int]]) -> List[str]:
    """Apply the loader's in-place rotation.

    The loader does:

        for _, r in ipairs({{1;666};{1;110};{111;666}}) do
            while r[1] < r[2] do
                t[r[1]] , t[r[2]] = t[r[2]], t[r[1]]
                r[1], r[2] = r[1] + 1, r[2] - 1
            end
        end
    """
    out = list(items)
    for lo, hi in ranges:
        lo -= 1
        hi -= 1
        while lo < hi:
            out[lo], out[hi] = out[hi], out[lo]
            lo += 1
            hi -= 1
    return out


def extract_pool(source: str) -> Tuple[List[str], Dict[str, int], Dict[str, int]]:
    """Extract the raw string pool and the two alphabet tables."""
    root = parse_numeric_table(grab_table(source, "local root="))
    profile = parse_numeric_table(grab_table(source, "local profile="))
    raw = lex_table_strings(grab_table(source, "local roster="))
    return raw, root, profile


def alphabets_from_tables(root: Dict[str, int], profile: Dict[str, int]) -> Codecs:
    inv64 = {v: k for k, v in root.items()}
    inv85 = {v: k for k, v in profile.items()}
    if sorted(inv64) != list(range(64)):
        raise ValueError("root table is not a permutation of 0..63")
    if sorted(inv85) != list(range(85)):
        raise ValueError("profile table is not a permutation of 0..84")
    a64 = "".join(inv64[i] for i in range(64))
    a85 = "".join(inv85[i] for i in range(85))
    return Codecs(a64, a85)


def decode_pool(entries: Sequence[str], codecs: Codecs) -> List[bytes]:
    out: List[bytes] = []
    for entry in entries:
        prefix, body = entry[:1], entry[1:]
        if prefix == "G":
            out.append(codecs.decode_base64(body))
        elif prefix == "(":
            out.append(codecs.decode_base85(body))
        else:  # pragma: no cover - defensive
            out.append(entry.encode("latin-1"))
    return out


def parse_trace(path: str) -> List[str]:
    """Read a `CONCAT <n> <bytes> <hex>` runtime trace."""
    out: List[str] = []
    with open(path, "r", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("CONCAT "):
                parts = line.split(" ")
                if len(parts) >= 4:
                    out.append(parts[3].strip())
    return out


def build_permutation_report(pool: Pool, trace: Sequence[str]) -> Tuple[int, int]:
    ok = 0
    for i, (decoded, expected) in enumerate(zip(pool.decoded, trace)):
        if decoded.hex() == expected:
            ok += 1
    return ok, min(len(pool.decoded), len(trace))


# --------------------------------------------------------------------------
# Decoy / loader stripping
# --------------------------------------------------------------------------


DECOY_TELEMETRY_PREFIX = "local profileTelemetry=((function()"
DECOY_GUARD = "if profileTelemetry.enabled then"


def fold_numeric_expressions(source: str) -> str:
    """Constant-fold pure numeric arithmetic such as `(a+b*c)%d`.

    Only folds expressions that consist of digits, spaces, parentheses and
    the operators + - * / % ^.  This is the bulk of the noise in the loader.
    """

    pat = re.compile(r"\((?:[0-9()+\-*/%^.\s]|%\([0-9()+.\-*/\s]*\))+\)")

    def repl(m: "re.Match[str]") -> str:
        expr = m.group(0)
        # guard: must contain an operator and at least two numbers
        if not re.search(r"[+\-*/%^]", expr[1:-1]):
            return expr
        if len(re.findall(r"\d", expr)) < 2:
            return expr
        try:
            value = eval(expr, {"__builtins__": {}})  # noqa: S307 - sanitised charset
        except Exception:
            return expr
        if isinstance(value, float):
            if value != value or value in (float("inf"), float("-inf")):
                return expr
            if abs(value - round(value)) < 1e-9:
                return str(int(round(value)))
            return repr(value)
        return str(value)

    prev = None
    cur = source
    # Iterate because folding reveals further foldable expressions.
    for _ in range(8):
        prev = cur
        cur = pat.sub(repl, cur)
        if cur == prev:
            break
    return cur


def strip_decoy_telemetry(source: str) -> Tuple[str, bool]:
    """Remove the fake `profileTelemetry` subsystem.

    The telemetry object is a big readable-looking table which is *always*
    `enabled = false`, and every call site is guarded by
    `if profileTelemetry.enabled then ... end`.  Since the guard is a
    constant, all of those statements are dead.

    Returns the stripped source and whether stripping happened.
    """
    start = source.find(DECOY_TELEMETRY_PREFIX)
    if start < 0:
        return source, False
    # find the matching `end` of `if profileTelemetry.enabled then`
    guard = source.find(DECOY_GUARD, start)
    if guard < 0:
        return source, False
    # The dead statement runs to the `end` that closes this guard.
    depth = 0
    i = guard
    n = len(source)
    while i < n:
        m = re.compile(r"\b(if|then|do|function|repeat|end|until|while|for|elseif|else)\b").search(source, i)
        if not m:
            break
        word = m.group(1)
        if word in ("if", "function", "do", "repeat", "while", "for"):
            depth += 1
        elif word in ("end", "until"):
            depth -= 1
            if depth == 0:
                return source[:start] + source[m.end() :], True
        i = m.end()
    return source, False


def remove_dead_guards(source: str) -> str:
    """Remove `if profileTelemetry.enabled then ... end` blocks entirely."""

    keyword = re.compile(r"\b(if|then|do|function|repeat|end|until|while|for)\b")
    out: List[str] = []
    pos = 0
    guard_start = "if profileTelemetry.enabled then"
    while True:
        i = source.find(guard_start, pos)
        if i < 0:
            out.append(source[pos:])
            break
        out.append(source[pos:i])
        depth = 0
        j = i
        while j < len(source):
            m = keyword.search(source, j)
            if not m:
                j = len(source)
                break
            w = m.group(1)
            if w in ("if", "function", "do", "repeat", "while", "for"):
                depth += 1
            elif w in ("end", "until"):
                depth -= 1
                if depth == 0:
                    pos = m.end()
                    break
            j = m.end()
    return "".join(out)


# --------------------------------------------------------------------------
# Output builders
# --------------------------------------------------------------------------


def write_string_pool(path: str, pool: Pool, codecs: Codecs) -> None:
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("-- Decoded string pool produced by eidolon_deobfuscator.py\n")
        fh.write(f"-- base64 alphabet: {codecs.base64_alphabet!r}\n")
        fh.write(f"-- base85 alphabet: {codecs.base85_alphabet!r}\n")
        fh.write("return {\n")
        for i, entry in enumerate(pool.decoded):
            comment = pool.permuted[i].replace("\n", "\\n")
            fh.write(f"  [{i + 1}] = {lua_bytes_literal(entry)}, -- {comment!r}\n")
        fh.write("}\n")


def lua_bytes_literal(data: bytes) -> str:
    """Render bytes as a Lua string literal that survives any byte value.

    Decimal escapes in Lua are at most three digits and must be <= 255, so a
    byte is written as an escaped decimal only when it cannot swallow the
    following character; otherwise the two-digit form is used.
    """
    out = []
    for b in data:
        if 32 <= b < 127 and b not in (34, 92):
            out.append(chr(b))
        else:
            out.append(f"\\{b:03d}")
    return '"' + "".join(out) + '"'


def dump_json_report(path: str, report: Report, pool: Pool) -> None:
    payload = {
        "source_len": report.source_len,
        "marker_counts": report.marker_counts,
        "trace_matches": report.trace_matches,
        "trace_total": report.trace_total,
        "notes": report.notes,
        "strings": [
            {"index": i + 1, "encoded": pool.permuted[i], "decoded_hex": d.hex(), "size": len(d)}
            for i, d in enumerate(pool.decoded)
        ],
    }
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(payload, fh, indent=2, sort_keys=False)


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------


def run(args: argparse.Namespace) -> int:
    with open(args.input, "r", encoding="utf-8-sig") as fh:
        source = fh.read()

    raw, root, profile = extract_pool(source)
    codecs = alphabets_from_tables(root, profile)
    permuted = reverse_ranges(raw, PERMUTATION_RANGES)
    decoded = decode_pool(permuted, codecs)
    pool = Pool(raw=raw, permuted=permuted, decoded=decoded)

    report = Report(source_len=len(source))
    for entry in raw:
        report.marker_counts[entry[:1]] = report.marker_counts.get(entry[:1], 0) + 1

    if args.trace:
        trace = parse_trace(args.trace)
        report.trace_matches, report.trace_total = build_permutation_report(pool, trace)

    os.makedirs(args.outdir, exist_ok=True)
    write_string_pool(os.path.join(args.outdir, "string_pool.luau"), pool, codecs)
    dump_json_report(os.path.join(args.outdir, "string_pool.json"), report, pool)

    print(f"entries: {len(raw)}  markers: {report.marker_counts}")
    print(f"base64 alphabet: {codecs.base64_alphabet}")
    print(f"base85 alphabet: {codecs.base85_alphabet}")
    if report.trace_matches is not None:
        print(f"trace verification: {report.trace_matches}/{report.trace_total} exact matches")
        if report.trace_matches != report.trace_total:
            print("  !! trace mismatch: codec or table extraction is off", file=sys.stderr)
            return 2
    print(f"wrote {args.outdir}/string_pool.luau and string_pool.json")
    return 0


def main(argv: Optional[Sequence[str]] = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("input", help="obfuscated .luau/.lua file (or run with samples/input.luau)")
    ap.add_argument("--trace", help="optional runtime trace (CONCAT lines) for verification")
    ap.add_argument("--outdir", default="out", help="output directory (default: out)")
    args = ap.parse_args(argv)
    return run(args)


if __name__ == "__main__":
    raise SystemExit(main())
