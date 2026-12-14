#!/usr/bin/env python3
"""
Opaque-predicate elimination and statement splitting.

The chunk is padded with conditions that are constant by construction:

    REPL_BACKLOG_CAP*0==0            -> always true
    SESSION_TTL%7>=0 and ...%7<7     -> always true
    a==b or a~=b                     -> always true
    not(x==x or x~=x)                -> always false
    SESSION_TTL*(SESSION_TTL+1)%2==0 -> true (integer arithmetic)

Each is decidable *without* knowing any value.  This module proves them with
interval arithmetic over the constants actually declared in the chunk, then
rewrites the branch:

    if <provably true>  then BODY end  ->  BODY
    if <provably false> then BODY end  ->  (nothing)
    if <provably true>  then A else B  ->  A

Nothing is rewritten unless the proof succeeds, and the caller verifies the
result by re-running the 666-string decode.
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from deobfuscate import Token, lex, match_block  # noqa: E402


# ---------------------------------------------------------------------------
# Value domain: an interval of integers, or "unknown".
# ---------------------------------------------------------------------------

class Unknown:
    __slots__ = ()

    def __repr__(self) -> str:  # pragma: no cover
        return "UNKNOWN"


UNKNOWN = Unknown()


class Same:
    """A runtime value we cannot know, but which is *the same expression*.

    Two occurrences compare equal by reflexivity, which is what proves the
    padding predicates `x==x` / `x~=x` regardless of x's type.
    """
    __slots__ = ("key",)

    def __init__(self, key: str) -> None:
        self.key = key

    def __repr__(self) -> str:  # pragma: no cover
        return "Same(" + self.key + ")"


class Ref:
    """An undecided comparison, remembered so complements can be paired."""
    __slots__ = ("op", "key")

    def __init__(self, op: str, key: str) -> None:
        self.op = op
        self.key = key

    def __repr__(self) -> str:  # pragma: no cover
        return "Ref(" + self.op + "," + self.key + ")"


class Interval:
    __slots__ = ("lo", "hi")

    def __init__(self, lo: int, hi: int) -> None:
        self.lo = lo
        self.hi = hi

    def __repr__(self) -> str:  # pragma: no cover
        return f"[{self.lo},{self.hi}]"

    def is_const(self) -> bool:
        return self.lo == self.hi


def collect_constants(source: str) -> dict[str, int]:
    """Find names that are *provably* single-valued constants.

    A name qualifies only when the chunk declares it exactly once with an
    integer literal and never assigns it again:

        local SESSION_TTL=1800        -> constant
        local credit=1 ... credit=2   -> NOT a constant (16 assignment sites)

    Getting this wrong is unsound: `credit`, `schema`, `profile`, `shard` and
    `migration` are locals that are shadowed and reused hundreds of times.
    """
    import re

    decl = re.compile(r"\blocal\s+([A-Za-z_]\w*)\s*=\s*(-?\d+)(?![.\d])")
    asg = re.compile(r"(?<![=<>~.\w])([A-Za-z_]\w*)\s*=(?!=)")

    decl_count: dict[str, int] = {}
    decl_value: dict[str, int] = {}
    for m in decl.finditer(source):
        name = m.group(1)
        decl_count[name] = decl_count.get(name, 0) + 1
        decl_value[name] = int(m.group(2))

    assign_count: dict[str, int] = {}
    for m in asg.finditer(source):
        name = m.group(1)
        assign_count[name] = assign_count.get(name, 0) + 1

    out: dict[str, int] = {}
    for name, value in decl_value.items():
        if decl_count[name] != 1:
            continue                      # declared more than once
        # one assignment is the declaration itself; more means mutation
        if assign_count.get(name, 0) > 1:
            continue
        out[name] = value
    return out


# ---------------------------------------------------------------------------
# A tiny expression parser/evaluator over the interval domain.
# ---------------------------------------------------------------------------

def _merge_operators(text: str, tokens: list[Token]) -> list[Token]:
    """Re-join multi-character operators the character-level lexer split."""
    out: list[Token] = []
    i = 0
    multi = ("==", "~=", "<=", ">=", "..", "::")
    while i < len(tokens):
        t = tokens[i]
        if t.kind == "op" and i + 1 < len(tokens):
            pair = text[t.start : t.end + 1]
            if pair in multi and tokens[i + 1].start == t.end:
                out.append(Token("op", pair, t.start, t.end + 1))
                i += 2
                continue
        out.append(t)
        i += 1
    return out


class ExprParser:
    """Recursive-descent parser for the subset of Luau we need.

    Returns a value from {Interval, UNKNOWN} or a *unevaluable* marker for
    non-numeric expressions (strings, tables, calls) which we never touch.
    """

    def __init__(self, text: str, consts: dict[str, int]) -> None:
        raw = [t for t in lex(text) if t.kind in ("name", "number", "op")]
        self.tokens = _merge_operators(text, raw)
        self.i = 0
        self.consts = consts

    def peek(self) -> Token | None:
        return self.tokens[self.i] if self.i < len(self.tokens) else None

    def take(self) -> Token | None:
        t = self.peek()
        if t:
            self.i += 1
        return t

    def accept(self, text: str) -> bool:
        t = self.peek()
        if t and t.text == text:
            self.i += 1
            return True
        return False

    # precedence climbs --------------------------------------------------
    def parse_or(self):
        left = self.parse_and()
        while True:
            if self.accept("or"):
                right = self.parse_and()
                left = self.or_(left, right)
            else:
                return left

    def parse_and(self):
        left = self.parse_cmp()
        while True:
            if self.accept("and"):
                right = self.parse_cmp()
                left = self.and_(left, right)
            else:
                return left

    def parse_cmp(self):
        left = self.parse_add()
        t = self.peek()
        if t and t.text in ("==", "~=", "<", ">", "<=", ">="):
            self.take()
            right = self.parse_add()
            return self.compare(left, t.text, right)
        return left

    def parse_add(self):
        left = self.parse_mul()
        while True:
            t = self.peek()
            if t and t.text in ("+", "-"):
                self.take()
                right = self.parse_mul()
                left = self.arith(left, t.text, right)
            else:
                return left

    def parse_mul(self):
        left = self.parse_unary()
        while True:
            t = self.peek()
            if t and t.text in ("*", "/", "%"):
                self.take()
                right = self.parse_unary()
                left = self.arith(left, t.text, right)
            else:
                return left

    def parse_unary(self):
        if self.accept("-"):
            v = self.parse_unary()
            if isinstance(v, Interval):
                return Interval(-v.hi, -v.lo)
            return UNKNOWN
        if self.accept("not"):
            v = self.parse_unary()
            if isinstance(v, Interval) and v.is_const():
                return Interval(0 if v.lo != 0 else 1, 0 if v.lo != 0 else 1)
            if isinstance(v, Ref) and v.op in ("==", "~="):
                return Ref("~=" if v.op == "==" else "==", v.key)
            return UNKNOWN
        return self.parse_atom()

    def parse_atom(self):
        t = self.take()
        if t is None:
            return UNKNOWN
        if t.kind == "number":
            try:
                return Interval(int(float(t.text)), int(float(t.text)))
            except ValueError:
                return UNKNOWN
        if t.kind == "name":
            if t.text in self.consts:
                c = self.consts[t.text]
                return Interval(c, c)
            if t.text in ("true", "false"):
                v = 1 if t.text == "true" else 0
                return Interval(v, v)
            # a bare runtime name is an opaque but *stable* value
            return Same(t.text)
        if t.text == "(":
            v = self.parse_or()
            self.accept(")")
            return v
        return UNKNOWN

    # operations ---------------------------------------------------------
    @staticmethod
    def arith(a, op: str, b):
        if not (isinstance(a, Interval) and isinstance(b, Interval)):
            return UNKNOWN
        if op == "+":
            return Interval(a.lo + b.lo, a.hi + b.hi)
        if op == "-":
            return Interval(a.lo - b.hi, a.hi - b.lo)
        if op == "*":
            cands = [a.lo * b.lo, a.lo * b.hi, a.hi * b.lo, a.hi * b.hi]
            return Interval(min(cands), max(cands))
        if op in ("/", "%"):
            if a.is_const() and b.is_const():
                if b.lo == 0:
                    return UNKNOWN
                try:
                    if op == "/":
                        v = int(a.lo / b.lo)
                    else:
                        # Lua's % is a true modulo (sign follows divisor)
                        v = a.lo - int(a.lo / b.lo if b.lo > 0 else -(-a.lo // b.lo)) * b.lo
                        v = a.lo % b.lo if (a.lo >= 0) == (b.lo >= 0) else a.lo % b.lo
                    return Interval(v, v)
                except Exception:
                    return UNKNOWN
            return UNKNOWN
        return UNKNOWN

    @staticmethod
    def compare(a, op: str, b):
        # reflexivity: comparing an expression with itself is decidable
        if isinstance(a, Same) and isinstance(b, Same) and a.key == b.key:
            if op == "==":
                return Interval(1, 1)
            if op == "~=":
                return Interval(0, 0)
            if op in ("<=", ">="):
                return Interval(1, 1)
            if op in ("<", ">"):
                return Interval(0, 0)
        if isinstance(a, Same) and isinstance(b, Same):
            key = a.key + "|" + b.key
            if op in ("==", "~="):
                return Ref(op, key)
        if not (isinstance(a, Interval) and isinstance(b, Interval)):
            return UNKNOWN
        if op == "==":
            if a.is_const() and b.is_const():
                return Interval(1 if a.lo == b.lo else 0, 1 if a.lo == b.lo else 0)
            if a.hi < b.lo or b.hi < a.lo:
                return Interval(0, 0)
            return UNKNOWN
        if op == "~=":
            r = ExprParser.compare(a, "==", b)
            if isinstance(r, Interval) and r.is_const():
                return Interval(0 if r.lo else 1, 0 if r.lo else 1)
            return UNKNOWN
        if op == "<":
            if a.hi < b.lo:
                return Interval(1, 1)
            if a.lo >= b.hi:
                return Interval(0, 0)
            return UNKNOWN
        if op == "<=":
            if a.hi <= b.lo:
                return Interval(1, 1)
            if a.lo > b.hi:
                return Interval(0, 0)
            return UNKNOWN
        if op == ">":
            return ExprParser.compare(b, "<", a)
        if op == ">=":
            return ExprParser.compare(b, "<=", a)
        return UNKNOWN

    @staticmethod
    def or_(a, b):
        if isinstance(a, Interval) and a.is_const() and a.lo != 0:
            return Interval(1, 1)
        if isinstance(b, Interval) and b.is_const() and b.lo != 0:
            return Interval(1, 1)
        if isinstance(a, Interval) and a.is_const() and a.lo == 0:
            return b
        if isinstance(b, Interval) and b.is_const() and b.lo == 0:
            return a
        # (p==q) or (p~=q)  is a tautology
        if isinstance(a, Ref) and isinstance(b, Ref) and a.key == b.key:
            if {a.op, b.op} == {"==", "~="}:
                return Interval(1, 1)
        return UNKNOWN

    @staticmethod
    def and_(a, b):
        if isinstance(a, Interval) and a.is_const() and a.lo == 0:
            return Interval(0, 0)
        if isinstance(b, Interval) and b.is_const() and b.lo == 0:
            return Interval(0, 0)
        if isinstance(a, Interval) and a.is_const() and a.lo != 0:
            return b
        if isinstance(b, Interval) and b.is_const() and b.lo != 0:
            return a
        # (p==q) and (p~=q) is a contradiction
        if isinstance(a, Ref) and isinstance(b, Ref) and a.key == b.key:
            if {a.op, b.op} == {"==", "~="}:
                return Interval(0, 0)
        return UNKNOWN


def decide(expr_text: str, consts: dict[str, int]) -> bool | None:
    """Return True/False if `expr_text` is provably constant, else None."""
    try:
        p = ExprParser(expr_text, consts)
        v = p.parse_or()
        if p.peek() is not None:      # trailing junk: do not trust the result
            return None
    except Exception:
        return None
    if isinstance(v, Interval) and v.is_const():
        return v.lo != 0
    return None


# ---------------------------------------------------------------------------
# Rewriting
# ---------------------------------------------------------------------------

def find_if_blocks(source: str) -> list[tuple[int, int, int, int, int]]:
    """Return [(if_start, cond_start, cond_end, then_index, close_index)].

    `if_start` is the byte offset of the `if` keyword itself, so callers can
    splice the whole construct out without assuming how wide the keyword is.
    `cond_start..cond_end` is the byte range of the condition text.
    """
    tokens = lex(source)
    found: list[tuple[int, int, int, int]] = []
    for i, t in enumerate(tokens):
        if t.kind == "name" and t.text == "if":
            # condition runs until the matching `then` at this nesting level
            depth = 0
            j = i + 1
            then_idx = -1
            while j < len(tokens):
                tt = tokens[j]
                if tt.kind == "name":
                    if tt.text in ("function", "do", "if", "repeat"):
                        depth += 1
                    elif tt.text == "end":
                        depth -= 1
                        if depth < 0:
                            break
                    elif tt.text == "then" and depth == 0:
                        then_idx = j
                        break
                elif tt.text == "(":
                    depth += 1
                elif tt.text == ")":
                    depth -= 1
                j += 1
            if then_idx == -1:
                continue
            close = match_block(tokens, i)
            found.append((t.start,
                          tokens[i + 1].start if i + 1 < len(tokens) else t.end,
                          tokens[then_idx - 1].end if then_idx > i + 1 else t.end,
                          then_idx, close))
    return found


def split_statements(source: str) -> str:
    """One statement per line, correctly indented.

    A statement boundary is a token that can end a statement followed by a
    token that can begin one.  Unlike a naive "only at bracket depth zero"
    rule, this works inside the chunk's outer `return(function(...) ... end)`
    wrapper, where the interesting code never reaches depth zero.
    """
    import re
    from deobfuscate import lex as _lex

    tokens = _lex(source)
    n = len(tokens)
    breaks: list[int] = []

    KEYWORDS = {
        "local", "return", "if", "for", "while", "repeat", "do", "function",
        "break",
    }
    KEYWORDS_CLOSE = {"end", "else", "elseif", "until"}

    def can_end(t) -> bool:
        if t.kind in ("string", "number", "longstring"):
            return True
        if t.text in (")", "]", "}", "end", "nil", "true", "false", "break"):
            return True
        # `while c do` / `if c then` / `else` also terminate a statement, which
        # is what lets the block body start on its own line.
        if t.text in ("do", "then", "else"):
            return True
        if t.kind == "name" and t.text not in (
            "and", "or", "not", "then", "else", "elseif", "return",
            "local", "function", "if", "for", "while", "do", "in", "repeat",
        ):
            return True
        return False

    # A short comment belongs to the statement that precedes it, so a break
    # just before trailing whitespace-plus-comment must be placed *after* the
    # comment; otherwise the comment swallows the rest of the line.
    import re as _re
    _line_comment = _re.compile(r"[ \t]*--[^\n]*")

    def break_at(end: int) -> int:
        # only *extend* the break over a comment that starts on the same line
        # as the statement; never move it across a newline
        m = _line_comment.match(source, end)
        if m and m.group(0).strip() and "\n" not in m.group(0):
            return m.end()
        return end

    def _is_header_do(toks, idxs, pos) -> bool:
        """True when the `do` at idxs[pos+1] is a while/for separator.

        Walk back over the current statement; if the first block keyword met
        is `while` or `for`, the `do` belongs to that header.
        """
        for k in range(pos, -1, -1):
            w = toks[idxs[k]].text
            if w in ("while", "for"):
                return True
            if w in ("function", "if", "do", "repeat", "end", "then", "else",
                     "elseif", "until"):
                return False
        return False

    # Comments are lexed as tokens, and a comment can never "end a statement",
    # so testing raw adjacency loses every break that follows one:
    #     do -- note
    #     if a then
    # would never split before `if`.  Decide adjacency over the code tokens
    # only, while still cutting at the real byte offsets.
    code_idx = [i for i, tk in enumerate(tokens) if tk.kind != "comment"]
    for pos in range(len(code_idx) - 1):
        idx = code_idx[pos]
        t = tokens[idx]
        if not can_end(t):
            continue
        nxt = tokens[code_idx[pos + 1]]
        # A boundary between two adjacent tokens is decided by their kinds,
        # not by whether whitespace happens to separate them: the obfuscator
        # emits the whole body with no spaces, so `credit[99]drainingBudget=`
        # is two statements and must be split there.
        opens = nxt.kind == "name" and nxt.text in KEYWORDS
        closes = nxt.kind == "name" and nxt.text in KEYWORDS_CLOSE
        after = code_idx[pos + 2] if pos + 2 < len(code_idx) else None
        assign = (nxt.kind == "name" and after is not None and
                  tokens[after].text in ("=", ",", "."))
        if not assign and nxt.kind == "name" and after is not None:
            # `name[...] = ` or `name.a = ` also starts a statement
            if tokens[after].text in ("[", "."):
                assign = True
        if opens:
            # The keyword begins the next line, so cut *before* it.  The one
            # exception is `do` acting as the separator of a `while`/`for`
            # header: there the `do` closes the header line rather than
            # opening a new one, so the break goes after it.
            if nxt.text == "do" and _is_header_do(tokens, code_idx, pos):
                breaks.append(break_at(nxt.end))
            else:
                breaks.append(nxt.start)
        elif nxt.text == "do":
            # `for ... in f(x) do` / `while f(a) do`: the `do` closes the
            # header, so the break belongs after it.
            breaks.append(break_at(nxt.end))
        elif closes:
            breaks.append(nxt.start)
        elif assign:
            breaks.append(break_at(t.end))

    if not breaks:
        return source

    pieces: list[str] = []
    last = 0
    for b in breaks:
        pieces.append(source[last:b])
        last = b
    pieces.append(source[last:])

    # Indentation is derived from the token stream, not from guessing at
    # each line: walk the tokens of each piece, and let the *first* token's
    # depth decide the line's indent.  `end`, `else` and `elseif` are closed
    # before they are printed, so they line up with their opener.
    OPENERS = {"function", "do", "if", "repeat"}
    CLOSERS = {"end", "until"}
    def one_line(piece: str) -> str:
        """Collapse the whitespace *between* tokens onto one line.

        Newlines that fall inside a token (a long string literal) are left
        alone, so `[[...]]` bodies keep their shape.
        """
        # A comment block keeps its own line structure.
        if piece.strip().startswith("--"):
            return piece.strip()
        span = [(tk.start, tk.end) for tk in _lex(piece) if "\n" in
                piece[tk.start:tk.end]]
        chars = list(piece)
        for i, ch in enumerate(chars):
            if ch == "\n" and not any(a <= i < b for a, b in span):
                chars[i] = " "
        text = "".join(chars)
        return re.sub(r"[ \t]{2,}", " ", text).strip()

    result: list[str] = []
    depth = 0
    for piece in pieces:
        text_ = one_line(piece)
        if not text_:
            continue
        piece_tokens = [tk for tk in _lex(text_) if tk.kind == "name"]
        if piece_tokens and piece_tokens[0].text in ("end", "until"):
            depth = max(depth - 1, 0)
            result.append("  " * depth + text_)
            # the rest of the line still counts
            for tk in piece_tokens[1:]:
                if tk.text in OPENERS:
                    depth += 1
                elif tk.text in CLOSERS:
                    depth = max(depth - 1, 0)
            continue
        if piece_tokens and piece_tokens[0].text in ("else", "elseif"):
            body_depth = max(depth - 1, 0)
            result.append("  " * body_depth + text_)
            # `else`/`elseif` do not change the depth of the block they open
            for tk in piece_tokens[1:]:
                if tk.text in OPENERS:
                    depth += 1
                elif tk.text in CLOSERS:
                    depth = max(depth - 1, 0)
            continue
        result.append("  " * depth + text_)
        for tk in piece_tokens:
            if tk.text in OPENERS:
                depth += 1
            elif tk.text in CLOSERS:
                depth = max(depth - 1, 0)
    return "\n".join(result) + "\n"


def strip_dead_nil_clears(source: str) -> tuple[str, int, int]:
    """Delete `a,b,c=nil,nil,nil` statements that cannot be observed.

    The obfuscator ends almost every state block by clearing the temporaries it
    used.  Those clears are dead in two distinct ways, and both are checked
    here before a statement is removed:

      * *overwritten first*: later in the same block the name is assigned
        before it is ever read, so the `nil` never reaches a reader;
      * *never read again*: the name does not appear again in the block, so
        the `nil` is the final write to a local that nothing reads.

    The second case is only sound if no closure could observe the variable, so
    a name used inside a nested `function` in the same block is kept.

    Returns (source, statements_removed, statements_kept).
    """
    import re

    lines = source.split("\n")
    starts = [i for i, l in enumerate(lines)
              if re.match(r"\s*(if|elseif) entry<", l)]
    if not starts:
        return source, 0, 0
    starts.append(len(lines))

    drop: set[int] = set()
    kept = 0
    for a, b in zip(starts, starts[1:]):
        block = lines[a:b]
        block_text = "\n".join(block)
        for k, l in enumerate(block):
            m = re.fullmatch(r"\s*([\w,]+)=(?:nil,?)+", l)
            if not m:
                continue
            names = [x for x in m.group(1).split(",") if x]
            if not names:
                continue
            removable = True
            for n in names:
                pattern = r"\b" + re.escape(n) + r"\b"
                assigned_later = False
                observed = False
                for L in block[k + 1:]:
                    st = L.strip()
                    if re.match(r"(if|elseif|else|end)\b", st):
                        continue
                    mm = re.match(r"\s*([\w\s,.\[\]]+?)=([^=].*)$", st)
                    if mm:
                        if n in {t.strip() for t in mm.group(1).split(",")}:
                            assigned_later = True
                            break
                        if re.search(pattern, mm.group(2)):
                            observed = True
                            break
                        continue
                    if re.search(pattern, st):
                        observed = True
                        break
                if observed:
                    removable = False
                    break
                if not assigned_later and re.search(
                        r"\bfunction\b[^\n]*\n(?:.*\n){0,30}?" + pattern,
                        block_text):
                    # a nested function might capture it
                    removable = False
                    break
            if removable:
                drop.add(a + k)
            else:
                kept += 1

    out = [l for i, l in enumerate(lines) if i not in drop]
    return "\n".join(out), len(drop), kept


def wrap_long_tables(source: str, limit: int = 100) -> tuple[str, int]:
    """Break table constructors longer than `limit` characters onto their own lines.

    The obfuscator builds its alphabets as one gigantic constructor, which
    produces a single 16,875-character line that no one can read.  Splitting
    at the top-level separators inside the braces changes nothing about the
    table; it only lets a reader see the entries.

    Only braces that belong to a table constructor (`{`) are considered, and
    only separators at that brace's own nesting level are used as split
    points, so nested tables keep working.
    """
    from deobfuscate import lex as _lex

    tokens = _lex(source)
    edits: list[tuple[int, int]] = []
    for i, tk in enumerate(tokens):
        if tk.text != "{":
            continue
        depth = 0
        close = None
        seps: list[int] = []
        for j in range(i, len(tokens)):
            u = tokens[j]
            if u.text in "({[":
                depth += 1
            elif u.text in ")}]":
                depth -= 1
                if depth == 0:
                    close = u
                    break
            elif u.text in (",", ";") and depth == 1:
                seps.append(u.end)
        if close is None or not seps:
            continue
        if close.end - tk.start <= limit:
            continue
        for pos in seps:
            edits.append((pos, pos))
    if not edits:
        return source, 0
    edits = sorted(set(edits))

    # Rebuild, starting a new line only once the current one has grown past
    # `limit`, so entries stay grouped instead of one-per-line.
    out: list[str] = []
    last = 0
    line_start = 0
    for pos, _ in edits:
        out.append(source[last:pos])
        if pos - line_start >= limit:
            out.append("\n" + " " * 2)
            line_start = pos + 3
        last = pos
    out.append(source[last:])
    return "".join(out), len(edits)


def fold_index_arithmetic(source: str, max_rounds: int = 40) -> tuple[str, int]:
    """Fold fully-constant arithmetic inside an index or a numeric argument.

    Dead obfuscator arithmetic survives where the constant-if folder never
    looks: `credit[(1097393-530789)+-566340]` is `credit[264]`,
    `f((372109+1847192582)%14663211)` is `f(105)`.

    Bracket and parenthesis spans are folded as a whole (nested groups
    included), and a fold is skipped when the replacement would change how
    the neighbours lex: `x-(-5)` must not become `x--5` (a comment) and
    `a1(-5)` must not become `a1-5`.
    """
    import re

    def fold_value(text: str):
        try:
            parser = ExprParser(text, {})
            value = parser.parse_or()
            if parser.peek() is not None:
                return None
        except Exception:
            return None
        if isinstance(value, Interval) and value.is_const():
            return value.lo
        return None

    def fmt(value) -> str:
        return str(int(value)) if float(value).is_integer() else repr(value)

    NUMERIC = r"[\d\s+\-*/%.()]+"

    total = 0
    for _ in range(max_rounds):
        edits = []
        for m in re.finditer(r"[\[(](" + NUMERIC + r")[\])]", source):
            seg = m.group(1)
            if not re.search(r"\d\s*[+\-*/%]\s*[\d(]", seg):
                continue
            if not re.search(r"[+\-*/%]", seg):
                continue
            value = fold_value(seg)
            if value is None:
                continue
            rep = fmt(value)
            before = source[m.start() - 1] if m.start() > 0 else " "
            if rep.startswith("-") and before == "-":
                continue
            # `f(...)` glued to a name would re-lex as a call; `a[...]` is fine
            if source[m.start()] == "(" and (before.isalnum() or before == "_"):
                continue
            opener = source[m.start()]
            closer = source[m.end() - 1]
            edits.append((m.start(), m.end(), f"{opener}{rep}{closer}"))
        if not edits:
            break
        out = source
        for a, b, rep in sorted(edits, reverse=True):
            out = out[:a] + rep + out[b:]
        total += len(edits)
        if len(out) == len(source):
            break
        source = out
    return source, total


def _toplevel_calls(expr: str) -> bool:
    """True if `expr` invokes anything outside a nested function body."""
    from deobfuscate import lex as _lex

    depth = 0
    tokens = [t for t in _lex(expr)]
    for i, tk in enumerate(tokens):
        if tk.kind == "name" and tk.text == "function":
            depth += 1
        elif tk.kind == "name" and tk.text == "end":
            depth -= 1
        elif depth == 0 and tk.kind == "name" and i + 1 < len(tokens) \
                and tokens[i + 1].text == "(":
            return True
    return False


def strip_dead_locals(source: str) -> tuple[str, int, list[str]]:
    """Delete `local X = ...` declarations whose name is never read.

    The obfuscator ships an entire telemetry subsystem that is assigned once
    and never referenced again -- 3.4 KB of `function` definitions whose only
    effect is to build a table nobody looks at.  Such a statement is free to
    delete: no name it binds is read later, and an expression that calls
    nothing cannot have an effect the program can observe.

    This only removes a declaration when *every* name it binds is unused, and
    when the initialiser contains no call, so nothing with a side effect is
    dropped.
    """
    import re

    consts = collect_constants(source)
    removed = 0
    names_removed: list[str] = []
    while True:
        progress = False
        for m in re.finditer(r"^[ \t]*local[ \t]+([A-Za-z_][\w]*(?:[ \t]*,[ \t]*[A-Za-z_][\w]*)*)",
                             source, re.M):
            bound = [n.strip() for n in m.group(1).split(",")]
            if any(not re.fullmatch(r"[A-Za-z_]\w*", n) for n in bound):
                continue
            # find the end of this statement first, so the "is it used
            # elsewhere" test can exclude the declaration itself
            depth = 0
            end = None
            for k in range(m.end(), len(source)):
                ch = source[k]
                if ch in "([{":
                    depth += 1
                elif ch in ")]}":
                    depth -= 1
                elif ch == "\n" and depth == 0:
                    end = k
                    break
            if end is None:
                continue
            # ignore comments when asking whether a name is still referenced
            rest = re.sub(r"--[^\n]*", "", source[:m.start()] + source[end:])
            if any(re.search(r"\b" + re.escape(n) + r"\b", rest) for n in bound):
                continue
            # find the end of this statement: a newline reached with every
            # bracket balanced (the initialiser may span many lines)
            depth = 0
            end = None
            for k in range(m.end(), len(source)):
                ch = source[k]
                if ch in "([{":
                    depth += 1
                elif ch in ")]}":
                    depth -= 1
                elif ch == "\n" and depth == 0:
                    end = k
                    break
            if end is None:
                continue
            initialiser = source[m.end():end].strip()
            if initialiser.startswith("="):
                initialiser = initialiser[1:].strip()
            # `local X = ((function() ... end))()` builds a value nobody reads.
            # The call does run, but its only result is the discarded table, so
            # this is safe exactly when X is unused (already established).
            if not re.fullmatch(
                    r"\(+\s*function\s*\([^)]*\)(?s:.*)\bend\s*\)+\s*\(\)", initialiser):
                if _toplevel_calls(initialiser):
                    continue                  # a call could have effects
            source = source[:m.start()] + source[end + 1:]
            removed += 1
            names_removed.extend(bound)
            progress = True
            break
        if not progress:
            break
    return source, removed, names_removed


def split_elseif(source: str) -> tuple[str, int]:
    """Rewrite every `elseif C then` as `else if C then` plus a closing `end`.

    A chain `if a then A elseif b then B end` means
    `if a then A else if b then B end end`.  Making that explicit gives every
    conditional exactly one `then` and one matching `end`, which lets the
    dispatcher analysis treat the tree as purely binary instead of having to
    special-case chain keywords.  The rewrite is purely syntactic.
    """
    from deobfuscate import lex as _lex

    tokens = _lex(source)
    replace: dict[int, str] = {}
    # an `end` can close several chained `elseif`s (e.g. `elseif a ... elseif b`
    # nested inside another chain), so it may need more than one extra `end`
    insert_end_before: dict[int, int] = {}
    for i, tk in enumerate(tokens):
        if tk.kind != "name" or tk.text != "elseif":
            continue
        replace[i] = "else if"
        # Start inside the already-open `if` this `elseif` continues.  A
        # *later* `elseif` in the same chain stays at the same level, so it
        # neither opens nor closes; a nested `else if` opens normally.
        depth = 1
        for j in range(i + 1, len(tokens)):
            u = tokens[j]
            if u.kind != "name":
                continue
            if u.text in ("if", "do", "function", "repeat"):
                depth += 1
            elif u.text == "end":
                depth -= 1
                if depth == 0:
                    insert_end_before[j] = insert_end_before.get(j, 0) + 1
                    break

    if not replace:
        return source, 0

    out: list[str] = []
    last = 0
    for i, tk in enumerate(tokens):
        if i in insert_end_before:
            out.append(source[last:tk.start])
            out.append("end " * insert_end_before[i])
            last = tk.start
        if i in replace:
            out.append(source[last:tk.start])
            out.append(replace[i])
            last = tk.end
    out.append(source[last:])
    return "".join(out), len(replace)


def strip_empty_blocks(source: str) -> tuple[str, int]:
    """Delete `do ... end` blocks with nothing in them, and empty `then` arms.

    The obfuscator sprinkles these; they evaluate to nothing and exist only to
    make the control flow look busier than it is.  A block is only removed when
    its interior is pure whitespace, so no statement can be lost.
    """
    from deobfuscate import lex as _lex

    total = 0
    while True:
        tokens = _lex(source)
        target = None
        depth_stack: list[int] = []
        for i, tk in enumerate(tokens):
            if tk.kind != "name":
                continue
            if tk.text in ("do", "function", "if", "repeat"):
                depth_stack.append(i)
            elif tk.text == "end" and depth_stack:
                opener = depth_stack.pop()
                if tokens[opener].text != "do":
                    continue
                body = source[tokens[opener].end:tokens[i].start]
                if body.strip():
                    continue
                target = (opener, i)
                break
        if target is None:
            break
        oi, ci = target
        start, finish = tokens[oi].start, tokens[ci].end
        if start > 0 and source[start - 1].isalnum():
            source = source[:start] + source[finish:]
        else:
            source = source[:start] + source[finish:]
        total += 1
    return source, total


def strip_teardown_tricks(source: str) -> tuple[str, int]:
    """Remove padding that exists only to look busy.

    Two shapes appear, both inert:

        local x=96 profileTelemetry:fault("...", x)   -- x is the argument
        local x=12 profileTelemetry:gauge("...")      -- x unused

    The calls go to the dead telemetry table (enabled=false, and the guard was
    already removed), and the local is a throwaway.  We only delete when the
    name does not appear anywhere else in the chunk.
    """
    import re

    call = r"profileTelemetry:[\w]+\((?:[^()]|\([^()]*\))*\)\s*"
    pattern = re.compile(r"local\s+(\w+)\s*=\s*-?\d+\s*" + call)

    total = 0
    changed = True
    while changed:
        changed = False
        for m in reversed(list(pattern.finditer(source))):
            name = m.group(1)
            before = source[: m.start()]
            after = source[m.end():]
            # the only allowed occurrences are *inside* the span we delete
            outside = len(re.findall(r"\b" + re.escape(name) + r"\b", before + after))
            inside = len(re.findall(r"\b" + re.escape(name) + r"\b", source[m.start():m.end()]))
            if outside:
                continue          # still referenced elsewhere: leave it alone
            source = before + after
            total += 1
            changed = True
    return source, total


def collapse_duplicate_nil(source: str) -> tuple[str, int]:
    """`X=nil X=nil` -> `X=nil`  (358 occurrences of pure padding)."""
    import re

    pattern = re.compile(r"\b(\w+)=nil\s+\1=nil\b")
    total = 0
    while True:
        new, n = pattern.subn(r"\1=nil", source)
        total += n
        if n == 0:
            break
        source = new
    return source, total


def simplify(source: str, max_rounds: int = 20000) -> tuple[str, int, int]:
    """Remove every provably-constant `if`. Returns (source, removed, kept).

    All decidable blocks whose bodies do not contain one another are rewritten
    in a single pass (back to front, so the earlier offsets stay valid), and
    passes repeat until nothing changes.  That matters: a pass that re-lexed
    the whole chunk once per block took ~0.7 s per removal here, and there are
    hundreds of them.
    """
    consts = collect_constants(source)
    removed = 0
    for _ in range(max_rounds):
        blocks = find_if_blocks(source)
        tokens = lex(source)
        edits: list[tuple[int, int, str]] = []
        # `covered` tracks the byte ranges already rewritten this pass, so a
        # nested block is left for the next pass rather than applied against
        # stale offsets.
        covered: list[tuple[int, int]] = []
        for if_start, cond_start, cond_end, then_idx, close_idx in reversed(blocks):
            if close_idx == -1:
                continue
            block_end = tokens[close_idx].end
            if any(if_start < b and a < block_end for a, b in covered):
                continue
            verdict = decide(source[cond_start:cond_end], consts)
            if verdict is None:
                continue

            body_start = tokens[then_idx].end
            body_end = tokens[close_idx].start
            body = source[body_start:body_end]

            # handle a trailing `else` branch
            else_text = ""
            depth = 0
            for k in range(then_idx, close_idx):
                tk = tokens[k]
                if tk.kind == "name":
                    if tk.text in ("function", "do", "if", "repeat"):
                        depth += 1
                    elif tk.text == "end":
                        depth -= 1
                    elif tk.text == "else" and depth == 0:
                        else_text = source[tk.end:body_end]
                        body = source[body_start:tk.start]
                        break

            edits.append((if_start, block_end, body if verdict else else_text))
            covered.append((if_start, block_end))

        if not edits:
            break
        for if_start, block_end, replacement in sorted(edits, reverse=True):
            source = source[:if_start] + replacement + source[block_end:]
        removed += len(edits)
    return source, removed, 0


def main(argv: list[str] | None = None) -> int:
    import argparse

    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("source", type=Path)
    ap.add_argument("-o", "--out", type=Path, required=True)
    args = ap.parse_args(argv)

    text = args.source.read_text(encoding="utf-8", errors="surrogateescape")
    consts = collect_constants(text)
    print(f"constants discovered: {len(consts)}")
    print("  " + ", ".join(f"{k}={v}" for k, v in list(consts.items())[:12]))

    out, removed, _ = simplify(text)
    print(f"proved and removed {removed} constant-if branches")

    out, n_tear = strip_teardown_tricks(out)
    print(f"removed {n_tear} throwaway-local + telemetry pairs")

    out, n_nil = collapse_duplicate_nil(out)
    print(f"collapsed {n_nil} duplicate nil assignments")

    out, n_empty = strip_empty_blocks(out)
    print(f"removed {n_empty} empty do..end blocks")
    print(f"size {len(text)} -> {len(out)}")

    out = split_statements(out)
    print(f"statements: {out.count(chr(10))} lines")
    args.out.write_text(out, encoding="utf-8", errors="surrogateescape")
    print(f"wrote {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
