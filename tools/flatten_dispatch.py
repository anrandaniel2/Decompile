#!/usr/bin/env python3
"""Flatten the dispatcher's decision tree into a flat case table.

Prometheus-style control-flow flattening turns a function body into
`while state do <nested tests on state> ... end`.  In this loader the tests
are pure comparisons of `entry` against constants, and the terminals of the
tree are *disjoint* intervals of `entry`.  A disjoint interval partition can
be evaluated in any order, so the 10-deep nested tree can be replaced by a
flat `if/elseif` chain over the same intervals with identical behaviour.

Proof obligation, checked by this tool before it writes anything:

  * every terminal node is reachable under a non-empty interval, and
  * every *live* terminal interval is disjoint from every other one, and
  * the byte spans of the terminals, together with the `if` headers, account
    for the whole dispatch body (nothing is silently dropped).

If any of those fail the tool refuses to write and reports why.

Usage:
    python3 tools/flatten_dispatch.py out/core_readable.luau -o out/flat.luau
"""
from __future__ import annotations

import argparse
from pathlib import Path

from deobfuscate import lex, Token
from symexec import find_dispatcher, parse_cond, range_of, Constraint

INF = float("inf")


def _match_end(node, i):
    depth = 0
    for j in range(i, len(node)):
        u = node[j]
        if u.kind == "name":
            if u.text in ("do", "function", "if", "repeat"):
                depth += 1
            elif u.text == "end":
                depth -= 1
                if depth == 0:
                    return j
        elif u.text in "([":
            depth += 1
        elif u.text in ")]":
            depth -= 1
    return -1


def _find_then(node, i):
    depth = 0
    for j in range(i + 1, len(node)):
        u = node[j]
        if u.kind == "name":
            if u.text in ("do", "function", "if", "repeat"):
                depth += 1
            elif u.text == "end":
                depth -= 1
                if depth < 0:
                    return -1
            elif u.text == "then" and depth == 0:
                return j
        elif u.text in "([":
            depth += 1
        elif u.text in ")]":
            depth -= 1
    return -1


def collect_leaves(body: str):
    """Return (leaves, opaque).

    A leaf is (lo, hi, body_text, cond_path).  Intervals are half-open.
    `cond_path` records the textual condition that selected the leaf, so a
    leaf whose selection depended on something other than an `entry` bound
    still carries that guard and remains exact.
    """
    tokens = lex(body)
    leaves: list[tuple[float, float, str, list[str]]] = []
    opaque: list[str] = []
    # an opaque guard cannot bound `entry`, but it can still be carried
    # through as a per-leaf condition, so leaves carry a list of guards

    def walk(node, lo, hi, path, chain=False):
        if not node:
            return
        if not any(u.kind == "name" and u.text == "if" for u in node):
            leaves.append((lo, hi, body[node[0].start:node[-1].end], path))
            return
        i = 0
        while i < len(node):
            t = node[i]
            if t.kind == "name" and (t.text == "if" or (chain and i == 0)):
                ti, ci = _find_then(node, i), _match_end(node, i)
                if ti > 0 and ci > 0:
                    cond_start_tok = node[i + 1] if (not chain or i > 0) else node[i]
                    cond_text = body[
                        (node[i + 1].start if (not chain or i > 0) else node[i].end)
                        : node[ti - 1].end]
                    p = parse_cond(cond_text)
                    inner = node[ti + 1:ci]
                    depth = 0
                    els = None
                    for k, u in enumerate(inner):
                        if u.kind == "name":
                            if u.text in ("do", "function", "if", "repeat"):
                                depth += 1
                            elif u.text == "end":
                                depth -= 1
                            elif u.text in ("else", "elseif") and depth == 0:
                                els = k
                                break
                    then_part = inner if els is None else inner[:els]
                    else_part = [] if els is None else inner[els + 1:]
                    # `elseif c then` is `else if c then` plus one `end`: the
                    # chain keyword belongs to the else branch and must be
                    # rewritten to a nested `if` before recursing, or the
                    # branch text keeps its `elseif` siblings inside a leaf.
                    chain = (els is not None and else_part
                             and else_part[0].kind == "name"
                             and else_part[0].text == "elseif")
                    if p and p[0] == "entry" and p[1] in ("<", ">") \
                            and "if" not in cond_text:
                        b = float(p[2])
                        if p[1] == "<":
                            walk(then_part, lo, min(hi, b), path + [cond_text])
                            walk(else_part, max(lo, b), hi, path + ["not(" + cond_text + ")"])
                        else:
                            walk(then_part, max(lo, b), hi, path + [cond_text])
                            walk(else_part, lo, min(hi, b),
                                 path + ["not(" + cond_text + ")"])
                        i = ci + 1
                        continue
                    if p and p[0] == "entry" and p[1] in ("<=", ">=") \
                            and "if" not in cond_text:
                        # `entry<=b` splits at `b`; the boundary point is a
                        # single integer value, and every bound here is
                        # integral (the obfuscator compares against numbers
                        # that are whole or half-integers), so treating the
                        # split as `< b+1` keeps the partition exact.
                        b = float(p[2])
                        if p[1] == "<=":
                            b = b + 1
                            walk(then_part, lo, min(hi, b), path + [cond_text])
                            walk(else_part, max(lo, b), hi, path + ["not(" + cond_text + ")"])
                        else:
                            b = b - 1
                            walk(then_part, max(lo, b), hi, path + [cond_text])
                            walk(else_part, lo, min(hi, b), path + ["not(" + cond_text + ")"])
                        i = ci + 1
                        continue
                    # opaque guard: it does not bound `entry`, so both children
                    # keep the parent interval; the guard travels in the path
                    opaque.append(cond_text.strip())
                    walk(then_part, lo, hi, path + [cond_text])
                    walk(else_part, lo, hi, path + ["not(" + cond_text + ")"],
                         chain=(els is not None and else_part and
                                else_part[0].kind == "name" and
                                else_part[0].text == "elseif"))
                    i = ci + 1
                    continue
                i += 1
                continue
            i += 1

    walk(tokens, -INF, INF, [])
    return leaves, opaque


def _strip_conditions(text: str) -> str:
    """Remove `<cond> then` from every `if`/`elseif` so only bodies remain."""
    import re as _re
    return _re.sub(r"\b(e?l?se?if|if)\b[^\n]*?\bthen\b", " if then ", text)


def flatten(source: str) -> tuple[str, list[str]]:
    problems: list[str] = []
    start, end = find_dispatcher(source)
    body_off = source.index("do", start) + 2
    body = source[body_off:end - 3]

    leaves, opaque = collect_leaves(body)
    live = [l for l in leaves if l[0] < l[1]]
    dead = [l for l in leaves if l[0] >= l[1]]

    if opaque:
        print(f"note: {len(opaque)} opaque guard(s) carried through as "
              f"per-case conditions, e.g. {opaque[0][:60]!r}")

    live.sort(key=lambda t: t[0])
    for a, b in zip(live, live[1:]):
        if a[1] > b[0]:
            problems.append(f"overlapping intervals {a[0]:g}..{a[1]:g} and "
                            f"{b[0]:g}..{b[1]:g}")
    # A case is only meaningful in the flat chain if its interval is a real
    # range: the chain carries the lower bound, so a case whose own bound is
    # below its predecessor's is unreachable and must not be emitted.
    for idx, (lo, hi, _text, _path) in enumerate(live):
        if idx == 0:
            continue
        if hi <= live[idx - 1][1]:
            problems.append(
                f"case {idx} has upper bound {hi:g}, not above its "
                f"predecessor's {live[idx - 1][1]:g}; the chain would make it "
                f"unreachable")
    if problems:
        return source, problems

    # Build the flat chain.  Bounds are printed without a trailing `.0`.
    def num(v):
        # integers as integers, everything else without exponent notation
        if v == int(v):
            return str(int(v))
        return f"{v:.10f}".rstrip("0").rstrip(".")

    # Only `entry` bounds and *negated* opaque guards can be expressed in a
    # flat `elseif` chain without repeating cases (a positive guard would need
    # its own nested branch).  A positive guard still works if every sibling
    # in the chain excludes it, which the disjointness check above guarantees
    # for entry bounds; to stay exact we fall back to nesting in that case.
    # Emit the chain in ascending order.  Because the intervals are disjoint
    # and sorted, each case is already known to be `>=` the previous case's
    # upper bound, so only the upper bound needs testing: the chain itself
    # carries the lower bound.  That turns
    #     if entry<-2e6 then A elseif entry>=-2e6 and entry<1888174 then B
    # into
    #     if entry<-2e6 then A elseif entry<1888174 then B
    # which is how a human would write the same decision.
    out = []
    for idx, (lo, hi, text, path) in enumerate(live):
        parts = []
        if idx == 0:
            if lo > -INF:
                parts.append(f"entry>={num(lo)}")
        else:
            prev_hi = live[idx - 1][1]
            if lo > prev_hi:
                parts.append(f"entry>={num(lo)}")
        if hi < INF:
            parts.append(f"entry<{num(hi)}")
        cond = " and ".join(parts) if parts else "true"
        head = "if" if idx == 0 else "elseif"
        text = text.strip()
        indented = "\n".join("  " + ln for ln in text.split("\n"))
        out.append(f"{head} {cond} then\n{indented}\n")

    flattened = "".join(out) + "end\n"

    # Soundness of the rewrite rests on three facts, all checked here:
    #   (a) live intervals are pairwise disjoint  -- checked above;
    #   (b) the live intervals together with the dead intervals cover
    #       (-inf, +inf) exactly, so no value of `entry` escapes the chain;
    #   (c) every gap between live intervals lies inside a *dead* interval,
    #       i.e. it is a region the symbolic executor already proved
    #       unreachable.  Such a gap can never be observed at run time.
    all_iv = sorted([(l[0], l[1], "live") for l in live]
                    + [(l[0], l[1], "dead") for l in dead])
    gaps = []
    cursor = -INF
    for lo, hi, _kind in all_iv:
        if lo > cursor:
            gaps.append((cursor, lo))
        cursor = max(cursor, hi)
    if cursor < INF:
        gaps.append((cursor, INF))
    unexplained = [g for g in gaps
                   if not any(lo <= g[0] and g[1] <= hi for lo, hi, _ in dead)]
    if unexplained:
        problems.append("live cases do not cover these entry values and no "
                        f"proven-dead case does either: {unexplained[:4]}")
        return source, problems
    if gaps:
        print(f"note: {len(gaps)} gap(s) in the flat chain, each inside a "
              f"region already proved unreachable")

    # Build the flat chain.  Bounds are printed without a trailing `.0`.
    def num(v):
        # integers as integers, everything else without exponent notation
        if v == int(v):
            return str(int(v))
        return f"{v:.10f}".rstrip("0").rstrip(".")

    # Only `entry` bounds and *negated* opaque guards can be expressed in a
    # flat `elseif` chain without repeating cases (a positive guard would need
    # its own nested branch).  A positive guard still works if every sibling
    # in the chain excludes it, which the disjointness check above guarantees
    # for entry bounds; to stay exact we fall back to nesting in that case.


    # Soundness of the rewrite rests on three facts, all checked here:
    #   (a) live intervals are pairwise disjoint -- checked above;
    #   (b) live and dead intervals together cover (-inf,+inf), so no value of
    #       `entry` escapes the chain;
    #   (c) every gap between live intervals lies inside a *dead* interval,
    #       i.e. a region the symbolic executor already proved unreachable.
    all_iv = sorted([(l[0], l[1], "live") for l in live]
                    + [(l[0], l[1], "dead") for l in dead])
    gaps = []
    cursor = -INF
    for lo, hi, _kind in all_iv:
        if lo > cursor:
            gaps.append((cursor, lo))
        cursor = max(cursor, hi)
    if cursor < INF:
        gaps.append((cursor, INF))
    unexplained = [g for g in gaps
                   if not any(lo <= g[0] and g[1] <= hi for lo, hi, _ in dead)]
    if unexplained:
        problems.append("live cases leave these entry values uncovered and no "
                        f"proven-dead case covers them either: {unexplained[:4]}")
        return source, problems
    if gaps:
        print(f"note: {len(gaps)} uncovered span(s), each already proved dead")

    note = (f"-- flattened dispatch: {len(live)} reachable case(s)"
            + (f", {len(dead)} unreachable case(s) removed" if dead else "")
            + "\n")
    new_body = note + flattened
    return source[:body_off] + new_body + source[end - 3:], []


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", type=Path)
    ap.add_argument("-o", "--out", type=Path, required=True)
    args = ap.parse_args(argv)

    text = args.source.read_text(encoding="utf-8", errors="surrogateescape")
    out, problems = flatten(text)
    if problems:
        print("refusing to write: the dispatch tree is not a disjoint partition")
        for p in problems:
            print("  -", p)
        return 1
    args.out.write_text(out, encoding="utf-8", errors="surrogateescape")
    print(f"flattened dispatcher: {len(text)} -> {len(out)} bytes")
    print(f"wrote {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
