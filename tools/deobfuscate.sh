#!/bin/sh
# Regenerate decompiled/Aonni.deob.lua from the obfuscated original.
#
# Uses prostone4/Prometheus-Deobfuscator (MIT). Needs node 16+.
# Pinned commit so output is reproducible.
set -e
REV=dbcc0a2a27b5a6bdd0385d8966b74f55eaf4f313
REPO=https://github.com/prostone4/Prometheus-Deobfuscator
SRC="${1:-Aonni.luau.txt}"
OUT="${2:-decompiled/Aonni.deob.lua}"

work=$(mktemp -d)
git clone -q "$REPO" "$work/pdeob"
(cd "$work/pdeob" && git checkout -q "$REV")
node "$work/pdeob/bin/pdeobf.js" "$SRC" -o "$OUT"
rm -rf "$work"
echo "wrote $OUT"
