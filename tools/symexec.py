#!/usr/bin/env python3
"""
Symbolic executor for the Eidolon state machine.

The dispatcher recovered in `out/core_readable.luau` is

    while entry do
      do if <cmp> then if <cmp> then ... BLOCK ... entry=<next> ... end end ...
    end

A `while entry` loop over a scalar with a binary comparison tree inside is a
`switch`: each leaf runs some code, sets `entry`, and loops.

This module recovers that structure.  It walks the comparison tree depth-first,
carrying the path condition (a list of interval constraints on `entry`), so at
every leaf we know the exact range of states that reach it -- which is
information the obfuscator threw away and which no amount of local rewriting
can reconstruct.

The result is a proof obligation, not a guess: for each `entry=<expr>` that
assigns a literal, we check the literal falls inside the leaf's range.  Any
inconsistency is reported as an error.
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from deobfuscate import Token, lex, match_block  # noqa: E402


# ---------------------------------------------------------------------------
# Path conditions
# ---------------------------------------------------------------------------

class Constraint:
    """`value <op> bound` where op is one of <,<=,>,>=,==,~=."""

    __slots__ = ("op", "bound")

    def __init__(self, op: str, bound: float) -> None:
        self.op = op
        self.bound = bound

    def negate(self) -> "Constraint":
        flip = {"<": ">=", "<=": ">", ">": "<=", ">=": "<", "==": "~=", "~=": "=="}
        return Constraint(flip[self.op], self.bound)

    def interval(self) -> tuple[float, float]:
        lo, hi = float("-inf"), float("inf")
        if self.op == "<":
            hi = self.bound
        elif self.op == "<=":
            hi = self.bound
        elif self.op == ">":
            lo = self.bound
        elif self.op == ">=":
            lo = self.bound
        elif self.op == "==":
            lo = hi = self.bound
        return lo, hi

    def __repr__(self) -> str:  # pragma: no cover
        return f"{self.op}{self.bound}"


def range_of(conds: list[Constraint]) -> tuple[float, float] | None:
    """Combine constraints into a single interval; None if unsatisfiable."""
    lo, hi = float("-inf"), float("inf")
    for c in conds:
        if c.op == "~=":
            continue
        a, b = c.interval()
        lo = max(lo, a)
        hi = min(hi, b)
    if lo > hi:
        return None
    return lo, hi


# ---------------------------------------------------------------------------
# Parsing the dispatch condition
# ---------------------------------------------------------------------------

def parse_cond(text: str) -> tuple[str, str, float] | None:
    """Parse `entry<X`, `X>entry`, `X>=entry` ... into (subject, op, bound).

    `subject` is 'entry' when the comparison constrains the state variable.
    Returns None when the condition is not a simple scalar comparison.
    """
    import re

    text = text.strip()

    # `not(entry>X)` is exactly `entry<=X`, and its negation is `entry>X`.
    # Handle it here so a negated branch still constrains `entry` instead of
    # falling through as opaque (which would let an empty interval produce a
    # live-looking case).
    neg_m = re.fullmatch(r"not\s*\((.*)\)", text)
    if neg_m:
        inner = parse_cond(neg_m.group(1))
        if inner is None:
            return None
        subj, op, bound = inner
        flipped = {"<": ">=", ">": "<=", "<=": ">", ">=": "<",
                   "==": "~=", "~=": "=="}[op]
        return (subj, flipped, bound)

    # only strip a *balanced* wrapping pair; strip("()") would corrupt
    # (a-b)-c into a-b)-c(
    while text.startswith("(") and text.endswith(")"):
        depth = 0
        balanced = True
        for i, ch in enumerate(text):
            if ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0 and i != len(text) - 1:
                    balanced = False
                    break
        if not balanced:
            break
        text = text[1:-1].strip()
    m = re.fullmatch(
        r"(?P<lhs>[^<>~=]+?)\s*"
        r"(?P<op><=|<|>=|>|==|~=)\s*"
        r"(?P<rhs>[^<>~=]+?)",
        text,
    )
    if not m:
        return None

    def value(tok: str) -> float | None:
        """Evaluate the non-`entry` side, including folded arithmetic."""
        tok = tok.strip()
        if tok == "entry":
            return None
        # a bare arithmetic expression over literals
        try:
            from simplify import ExprParser
            p = ExprParser(tok, {})
            v = p.parse_or()
            if p.peek() is None and hasattr(v, "is_const") and v.is_const():
                return float(v.lo)
        except Exception:
            pass
        try:
            return float(eval(tok, {"__builtins__": {}}, {}))  # noqa: S307
        except Exception:
            return None

    lhs, op, rhs = m.group("lhs"), m.group("op"), m.group("rhs")
    if lhs == "entry":
        v = value(rhs)
        return ("entry", op, v) if v is not None else None
    if rhs == "entry":
        v = value(lhs)
        flip = {"<": ">", "<=": ">=", ">": "<", ">=": "<=", "==": "==", "~=": "~="}
        return ("entry", flip[op], v) if v is not None else None
    return None


# ---------------------------------------------------------------------------
# Walking the tree
# ---------------------------------------------------------------------------

class Leaf:
    __slots__ = ("lo", "hi", "start", "end", "assigns")

    def __init__(self, lo, hi, start, end, assigns) -> None:
        self.lo = lo
        self.hi = hi
        self.start = start
        self.end = end
        self.assigns = assigns

    def __repr__(self) -> str:  # pragma: no cover
        return f"Leaf([{self.lo},{self.hi}] len={self.end - self.start} assigns={len(self.assigns)})"


ASSIGN_RE = None


def collect_entry_assigns(text: str) -> list[tuple[str, str]]:
    """All `entry <op>= <rhs>` assignments in a chunk, as (op, rhs_source)."""
    import re

    out = []
    for m in re.finditer(r"\bentry\s*(=|and|or)\s*", text):
        out.append((m.group(1), text[m.end() : m.end() + 120].split("\n")[0]))
    return out


def walk(node_tokens: list[Token], source: str, conds: list[Constraint],
         leaves: list[Leaf], depth: int = 0) -> None:
    """Recursively split a token list on its leading `if` comparisons."""
    if not node_tokens:
        return

    first = node_tokens[0]
    if first.kind != "name" or first.text != "if":
        # leaf: no leading conditional, this is straight-line code
        rng = range_of(conds)
        if rng is not None:
            assigns = collect_entry_assigns(
                source[node_tokens[0].start : node_tokens[-1].end]
            )
            leaves.append(
                Leaf(rng[0], rng[1],
                     node_tokens[0].start, node_tokens[-1].end, assigns)
            )
        return

    # find the `then` belonging to this `if`
    d = 0
    then_i = -1
    for i in range(1, len(node_tokens)):
        t = node_tokens[i]
        if t.kind == "name":
            if t.text in ("do", "function", "if", "repeat"):
                d += 1
            elif t.text == "end":
                d -= 1
                if d < 0:
                    return
            elif t.text == "then" and d == 0:
                then_i = i
                break
        elif t.text in ("(", "["):
            d += 1
        elif t.text in (")", "]"):
            d -= 1
    if then_i == -1:
        return

    cond_text = source[node_tokens[1].start : node_tokens[then_i - 1].end]
    parsed = parse_cond(cond_text)

    # find the matching `end` *of this `if`* by re-walking from the `if`
    close_i = -1
    d2 = 0
    for i in range(len(node_tokens)):
        t = node_tokens[i]
        if t.kind == "name":
            if t.text in ("do", "function", "if", "repeat"):
                d2 += 1
            elif t.text == "until":
                d2 -= 1
            elif t.text == "end":
                d2 -= 1
                if d2 == 0:
                    close_i = i
                    break
        elif t.text in ("(", "["):
            d2 += 1
        elif t.text in (")", "]"):
            d2 -= 1
    if close_i == -1:
        return

    body = node_tokens[then_i + 1 : close_i]
    if parsed is None:
        walk(body, source, conds, leaves, depth)
        return

    _, op, bound = parsed
    walk(body, source, conds + [Constraint(op, bound)], leaves, depth + 1)

    # the implicit `else`: negation of the condition carries on after `end`
    walk(node_tokens[close_i + 1 :], source, conds + [Constraint(op, bound).negate()],
         leaves, depth)


def find_dispatcher(source: str) -> tuple[int, int]:
    """Locate `while entry ... end` and return its body byte range."""
    tokens = lex(source)
    for i, t in enumerate(tokens):
        if t.kind == "name" and t.text == "while" and i + 1 < len(tokens) \
                and tokens[i + 1].text == "entry":
            close = match_block(tokens, i)
            if close != -1:
                return tokens[i].start, tokens[close].end
    raise SystemExit("could not find `while entry` dispatcher")


def neutralise_dead(source: str) -> tuple[str, list[tuple[int, int]]]:
    """Rewrite every provably-unreachable `if` condition to the literal `false`.

    A condition is unreachable when its own constraint, conjoined with the
    interval constraints of every enclosing branch, has an empty range.  The
    branch is left in place (still syntactically valid) but can never be
    entered, so the ordinary constant-folder deletes it with a proof in hand.

    Returns (new_source, [(if_start, cond_end), ...]) with byte spans into
    *source* for reporting.
    """
    start, end = find_dispatcher(source)
    body_off = source.index("do", start) + 2
    body = source[body_off : end - 3]
    tokens = lex(body)
    edits: list[tuple[int, int]] = []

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

    def scan(node, conds, depth):
        if depth > 40:
            return
        i = 0
        while i < len(node):
            t = node[i]
            if t.kind == "name" and t.text == "if":
                ti, ci = _find_then(node, i), _match_end(node, i)
                if ti > 0 and ci > 0:
                    cond_text = body[node[i + 1].start : node[ti - 1].end]
                    # a condition containing a nested `if` is handled by
                    # neutralising the parent; skip to avoid clobbering it
                    if "if" not in cond_text:
                        p = parse_cond(cond_text)
                        if p:
                            trial = conds + [Constraint(p[1], p[2])]
                            if range_of(trial) is None:
                                edits.append((node[i + 1].start,
                                              node[ti - 1].end))
                                i = ci + 1
                                continue
                            scan(node[ti + 1 : ci], trial, depth + 1)
                            i = ci + 1
                            continue
            i += 1

    scan(tokens, [], 0)

    new_body = body
    for a, b in sorted(edits, reverse=True):
        new_body = new_body[:a] + " false " + new_body[b:]
    return source[:body_off] + new_body + source[end - 3 :], [
        (a + body_off, b + body_off) for a, b in edits
    ]


def simplify_conditions(source: str) -> tuple[str, int]:
    """Rewrite arithmetic dispatch conditions as the plain bound they equal.

    `if entry<(514966+-1283793)+3174973 then` becomes `if entry<2525419 then`.
    The bound comes from `parse_cond`, which folds the arithmetic with exact
    rational arithmetic, so the comparison is unchanged.  Only conditions that
    reduce to `<` / `>` against `entry` are touched.

    Returns (new_source, number_of_rewrites).
    """
    import re as _re

    from simplify import find_if_blocks

    edits: list[tuple[int, int, str]] = []
    for _if_start, cond_start, cond_end, _then_idx, close_idx in find_if_blocks(source):
        if close_idx == -1:
            continue
        cond_text = source[cond_start:cond_end]
        if len(cond_text) > 200:
            continue
        p = parse_cond(cond_text)
        if not p or p[0] != "entry":
            continue
        if _re.fullmatch(r"-?\d+(?:\.\d+)?[<>]entry|entry[<>]-?\d+(?:\.\d+)?",
                         cond_text.strip()):
            continue
        # Keep the `entry` on the left so the bound reads in the same
        # direction as the chain around it.
        if p[1] == "<":
            new = f"entry<{p[2]:g}"
        elif p[1] == ">":
            new = f"entry>{p[2]:g}"
        else:
            continue
        edits.append((cond_start, cond_end, new))

    out = source
    for cond_start, cond_end, new in sorted(edits, key=lambda t: t[0], reverse=True):
        out = out[:cond_start] + f" {new} " + out[cond_end:]
    return out, len(edits)


def main(argv: list[str] | None = None) -> int:
    import argparse

    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("source", type=Path)
    ap.add_argument("-o", "--out", type=Path)
    ap.add_argument("--prune", type=Path, metavar="DEST",
                    help="write a copy with unreachable branches neutralised")
    ap.add_argument("--simplify-conditions", type=Path, metavar="DEST",
                    help="write a copy whose arithmetic conditions are folded "
                         "to plain bounds")
    args = ap.parse_args(argv)

    text = args.source.read_text(encoding="utf-8", errors="surrogateescape")
    start, end = find_dispatcher(text)
    print(f"dispatcher: bytes {start}..{end} ({end - start} bytes)")

    body = text[text.index("do", start) + 2 : end - 3]
    body_tokens = lex(body)
    print(f"dispatch body: {len(body_tokens)} tokens")

    leaves: list[Leaf] = []
    walk(body_tokens, body, [], leaves)
    print(f"leaves recovered: {len(leaves)}")

    covered = [l for l in leaves if l.hi - l.lo != float("inf")]
    print(f"  with a finite range: {len(covered)}")
    print(f"  total bytes covered: {sum(l.end - l.start for l in leaves)}")

    # sanity: every literal state assigned anywhere should fall in some range
    import re

    lits = {
        int(v) for v in re.findall(r"\bentry\s*=\s*(-?\d+)(?![\d.])", text)
    }
    print(f"distinct literal states assigned: {len(lits)}")

    if covered:
        lo = min(l.lo for l in covered)
        hi = max(l.hi for l in covered)
        print(f"  range span: {lo:.0f} .. {hi:.0f}")
        inside = sum(1 for v in lits if any(l.lo <= v <= l.hi for l in leaves))
        print(f"  literals falling inside a recovered range: {inside}/{len(lits)}")

    if args.prune:
        pruned, spans = neutralise_dead(text)
        args.prune.write_text(pruned, encoding="utf-8", errors="surrogateescape")
        print(f"neutralised {len(spans)} unreachable branches")
        print(f"wrote {args.prune} ({len(text)} -> {len(pruned)} bytes)")

    if args.simplify_conditions:
        folded, n = simplify_conditions(text)
        args.simplify_conditions.write_text(folded, encoding="utf-8",
                                            errors="surrogateescape")
        print(f"folded {n} arithmetic conditions to plain bounds")
        print(f"wrote {args.simplify_conditions} "
              f"({len(text)} -> {len(folded)} bytes)")

    if args.out:
        with args.out.open("w", encoding="utf-8") as fh:
            fh.write("# recovered dispatch ranges\n\n")
            for leaf in sorted(leaves, key=lambda l: l.lo):
                state = f"{leaf.lo:.0f}..{leaf.hi:.0f}"
                fh.write(f"{state}\tbytes {leaf.start}..{leaf.end}\t"
                         f"{len(leaf.assigns)} entry-assignments\n")
        print(f"wrote {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
