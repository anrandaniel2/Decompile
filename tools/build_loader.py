#!/usr/bin/env python3
"""
Assemble `loader_deobfuscated.luau` from the parts produced by
`tools/eidolon_deobfuscator.py`.

Keeping the assembly in a script (instead of hand-editing) means the readable
loader always tracks the decoded pool and the verified alphabets.
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import eidolon_deobfuscator as ed  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SAMPLE = ROOT / "samples" / "input.luau"
POOL_LUA = ROOT / "out" / "string_pool.luau"
POOL_JSON = ROOT / "out" / "string_pool.json"
OUT = ROOT / "loader_deobfuscated.luau"

HEADER = """--!nolint
--[[
\tloader_deobfuscated.luau

\tReadable reconstruction of the protection layer used by
\t`samples/input.luau` ("Eidolon" / pasteblox key-system wrapper).

\tThe protected chunk does four things:

\t  1. stores a 666-entry string table whose entries are encoded with a
\t     custom-alphabet Base64 ('G' prefix) or custom-alphabet Ascii85
\t     ('(' prefix),
\t  2. shuffles that table with three reversed index ranges,
\t  3. decodes every entry at runtime into a pool of binary strings,
\t  4. hands the pool to a small bytecode interpreter together with an LCG
\t     keystream.

\tMapped identifiers (protected -> here)
\t  roster            -> rawPool       (the encoded table)
\t  root              -> base64Map     (char -> 6-bit value)
\t  profile           -> base85Map     (char -> 0..84 value)
\t  window(i)         -> poolAt(i)     (pool accessor, +7376 bias)
\t  frame(entry,bud)  -> scramble(...) (byte scrambler)
\t  ledger()          -> nextKeyByte() (LCG keystream)
\t  delta/offset      -> floor / sub
\t  credit (local)    -> pos   (read cursor)
\t  probe             -> digits (0..3 counter inside a 6-bit group)
\t  migration         -> group  (partial 24-bit / 32-bit word)

\tThe reconstruction reproduces the loader's decoded pool byte-for-byte;
\tthe check lives in `tests/verify_pool.py` and runs in CI.
]]
"""

FOOTER = """
--=====================================================================
-- 5. Entry point
--=====================================================================
-- The protected chunk finishes with
--
--     return (backlog(0x5C5E51, {}, migration))(dirtyWindow(entry))
--
-- `backlog` is the interpreter; every constant it consumes comes from the
-- pool decoded above.  Decoding the pool is therefore what removes the
-- obfuscation, and this function exposes it in the loader's own order.

local function decode(rawPool: { string }): { string }
\treturn decodePool(rawPool)
end

return {
\tdecode = decode,
\tdecodeBase64 = decodeBase64,
\tdecodeBase85 = decodeBase85,
\tdescramble = descramble,
\tpool = pool,
\tbase64Map = base64Map,
\tbase85Map = base85Map,
}
"""

ALPHABET_HEADER = """
--=====================================================================
-- 2. The two alphabets
--=====================================================================
-- The protected chunk stores these value -> character and indexes them as
-- `root[ch]` / `profile[ch]`.  They are written the natural way round here.
"""


def emit_map(name: str, inverse: dict[int, str], size: int) -> str:
    keywords = {
        "and", "break", "do", "else", "elseif", "end", "false", "for", "function",
        "if", "in", "local", "nil", "not", "or", "repeat", "return", "then",
        "true", "until", "while", "goto",
    }
    items = []
    for value in range(size):
        ch = inverse[value]
        if ch.isidentifier() and ch not in keywords:
            items.append(f"{ch} = {value}")
        else:
            escaped = ch.replace("\\", "\\\\").replace('"', '\\"')
            items.append(f'["{escaped}"] = {value}')
    rows = ["\t" + ", ".join(items[i : i + 8]) + "," for i in range(0, len(items), 8)]
    return f"local {name} = {{\n" + "\n".join(rows) + "\n}\n"


DECODERS = r'''
--=====================================================================
-- 3. The two decoders
--=====================================================================

local floor = math.floor
local sub = string.sub
local char = string.char
local concat = table.concat

-- 3.1  Custom-alphabet Base64.
--      Four six-bit digits pack big-endian into three bytes.  A '=' suffix
--      flushes the high bytes of the partial group; the "==" form emits only
--      one byte, the "=" form emits two.
local function decodeBase64(encoded: string): string
	local out = {}
	local pos = 1
	local group = 0
	local digits = 0
	local total = #encoded

	while pos <= total do
		local ch = sub(encoded, pos, pos)

		if ch == "=" then
			local nextCh = sub(encoded, pos + 1, pos + 1)
			local wide = not (pos >= total or nextCh == "=")
			out[#out + 1] = char(floor(group / 65536) % 256)
			if wide then
				out[#out + 1] = char(floor(group / 256) % 256)
			end
			break
		end

		local value = base64Map[ch]
		if value ~= nil then
			group = group + value * (64 ^ (3 - digits))
			digits = digits + 1

			if digits == 4 then
				digits = 0
				out[#out + 1] = char(floor(group / 65536) % 256)
				out[#out + 1] = char(floor(group / 256) % 256)
				out[#out + 1] = char(group % 256)
				group = 0
			end
		end

		pos = pos + 1
	end

	return concat(out)
end

-- 3.2  Custom-alphabet Ascii85.
--      Five base-85 digits encode one big-endian 32-bit word.  A short tail
--      is padded with the last alphabet character and contributes N-1 bytes
--      taken from the high end of the word.
local function decodeBase85(encoded: string): string
	local out = {}
	local total = #encoded
	local pos = 1

	while pos + 4 <= total do
		local value = 0
		for probe = 0, 4 do
			value = value * 85 + base85Map[sub(encoded, pos + probe, pos + probe)]
		end
		out[#out + 1] = char(floor(value / 16777216) % 256)
		out[#out + 1] = char(floor(value / 65536) % 256)
		out[#out + 1] = char(floor(value / 256) % 256)
		out[#out + 1] = char(value % 256)
		pos = pos + 5
	end

	local remainder = total % 5
	if remainder > 0 then
		local tail = sub(encoded, total - remainder + 1)
			.. string.rep(base85AlphabetTail, 5 - remainder)
		local value = 0
		for probe = 1, 5 do
			value = value * 85 + base85Map[sub(tail, probe, probe)]
		end
		out[#out + 1] = char(floor(value / 16777216) % 256)
		if remainder > 2 then
			out[#out + 1] = char(floor(value / 65536) % 256)
		end
		if remainder > 3 then
			out[#out + 1] = char(floor(value / 256) % 256)
		end
	end

	return concat(out)
end

--=====================================================================
-- 4. The pool descrambler
--=====================================================================
-- The loader shuffles the table in place with three reversed index ranges
-- (inclusive) before decoding anything.

local ROTATIONS = { { 1, 666 }, { 1, 110 }, { 111, 666 } }

local function reverseRange(list: { string }, from: number, to: number)
	while from < to do
		list[from], list[to] = list[to], list[from]
		from += 1
		to -= 1
	end
end

local function descramble(raw: { string }): { string }
	local list = table.clone(raw)
	for _, range in ipairs(ROTATIONS) do
		reverseRange(list, range[1], range[2])
	end
	return list
end

local function decodePool(raw: { string }): { string }
	local list = descramble(raw)
	local result = table.create(#list)

	for index, encoded in ipairs(list) do
		local marker = sub(encoded, 1, 1)
		local body = sub(encoded, 2)

		if marker == "G" then
			result[index] = decodeBase64(body)
		elseif marker == "(" then
			result[index] = decodeBase85(body)
		else
			result[index] = encoded
		end
	end

	return result
end
'''


def main() -> int:
    source = SAMPLE.read_text(encoding="utf-8-sig")
    raw, root_table, profile_table = ed.extract_pool(source)
    codecs = ed.alphabets_from_tables(root_table, profile_table)
    permuted = ed.reverse_ranges(raw, ed.PERMUTATION_RANGES)
    decoded = ed.decode_pool(permuted, codecs)
    pool = ed.Pool(raw=raw, permuted=permuted, decoded=decoded)

    inv64 = {v: k for k, v in root_table.items()}
    inv85 = {v: k for k, v in profile_table.items()}

    pool_entries = []
    for i, entry in enumerate(pool.decoded):
        comment = pool.permuted[i].replace("\n", "\\n")
        pool_entries.append(f"  [{i + 1}] = {ed.lua_bytes_literal(entry)}, -- {comment!r}")
    pool_block = (
        "\n--=====================================================================\n"
        "-- 1. The decoded string pool\n"
        "--=====================================================================\n"
        "-- All 666 entries, decoded with the exact rules the loader uses.  They are\n"
        "-- mostly filler; the interpreter never references most of them.\n\n"
        "local pool = {\n" + "\n".join(pool_entries) + "\n}\n"
    )

    parts = [
        HEADER,
        pool_block,
        ALPHABET_HEADER,
        emit_map("base64Map", inv64, 64),
        emit_map("base85Map", inv85, 85),
        f"local base85AlphabetTail = {ed.lua_bytes_literal(codecs.base85_alphabet[84].encode('latin-1'))}\n",
        DECODERS,
        FOOTER,
    ]
    OUT.write_text("".join(parts), encoding="utf-8")
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes, {len(decoded)} pool entries)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
