#!/usr/bin/env node
// Beautify luadec output: reparse with luaparse, verify the AST survives a
// print/reparse round trip, and reprint with normalized parentheses and no
// decompiler noise comments.
//
// Usage: node pipeline/beautify.js <in.lua> <out.lua>
'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const TOOL = process.env.MOONSEC_JS_DEOBF || path.join(ROOT, 'tools', 'moonsec-js-deobf');

const { Block } = require(path.join(TOOL, 'src/ast/Nodes.js'));
const { PrettyPrinter } = require(path.join(TOOL, 'src/ast/pretty-printer.js'));

// Canonical structural dump of an AST, used to prove that printing and
// reparsing did not change the meaning of the tree.
function dump(node) {
    if (node === null || node === undefined) return null;
    if (Array.isArray(node)) return node.map(dump);
    if (typeof node === 'object' && typeof node.childNodes === 'function') {
        const scalars = {};
        for (const k of Object.keys(node)) {
            const v = node[k];
            if (v === null || typeof v === 'string' || typeof v === 'number' || typeof v === 'boolean') {
                scalars[k] = v;
            }
        }
        return {
            t: node.constructor.name,
            s: scalars,
            c: node.childNodes().map(dump),
        };
    }
    return node;
}

// luadec emits `obj:method` in value position (e.g. `f = a:sub, a`), which is
// not valid Lua: the colon form only exists for calls. The surrounding code
// always passes the receiver explicitly as the next argument, so `.method`
// preserves the decompiler's intent.
function fixMethodRefs(src) {
    const re = /([A-Za-z0-9_)\]"']):([A-Za-z_]\w*)/g;
    let out = '';
    let last = 0;
    let m;
    let n = 0;
    while ((m = re.exec(src)) !== null) {
        // only when the name is not followed by an argument list
        const after = src.slice(re.lastIndex, re.lastIndex + 2);
        if (/^\s*\(/.test(after)) continue;
        out += src.slice(last, m.index) + m[1] + '.' + m[2];
        last = re.lastIndex;
        n++;
    }
    out += src.slice(last);
    return [out, n];
}

function main() {
    const [inPath, outPath] = process.argv.slice(2);
    if (!inPath || !outPath) {
        console.error('usage: beautify.js <in.lua> <out.lua>');
        process.exit(2);
    }

    const raw = fs.readFileSync(inPath, 'utf8');
    const [fixed, nFixed] = fixMethodRefs(raw);
    if (nFixed) console.error(`[beautify] rewrote ${nFixed} invalid ':method' value references`);

    const tree = Block.fromString(fixed);
    const before = JSON.stringify(dump(tree));

    let text = PrettyPrinter.asString(tree);

    // Re-verify: print -> parse must reproduce the exact same AST.
    const reparsed = Block.fromString(text);
    const after = JSON.stringify(dump(reparsed));
    if (before !== after) {
        // Locate the first divergence for the error message.
        let i = 0;
        while (i < before.length && i < after.length && before[i] === after[i]) i++;
        console.error('[beautify] round-trip AST mismatch at offset ' + i);
        console.error('  before: ' + before.slice(Math.max(0, i - 80), i + 120));
        console.error('  after:  ' + after.slice(Math.max(0, i - 80), i + 120));
        process.exit(1);
    }
    console.error('[beautify] round-trip verified (' + tree.childNodes().length + ' top-level statements)');

    const header =
        '-- Deobfuscated MoonSec V3 script (SNOWBANK SCRIPTS v1.3.1)\n' +
        '-- Rebuilt from the VM descriptor by the pipeline in pipeline/, then\n' +
        '-- beautified: comments/parentheses normalized, round-trip verified.\n';
    fs.writeFileSync(outPath, header + text);
    console.error(`[beautify] wrote ${outPath} (${header.length + text.length} bytes)`);
}

main();
