#!/usr/bin/env node
// Fold step: parse the Luau-shimmed source, rename locals, decode string
// literals (MoonSec rolling-key calls + \ddd escapes), fold constants, and
// pretty-print. Uses the community tool moonsec-js-deobf.
//
// Usage: node pipeline/fold.js <shimmed.lua> <out.lua>
'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const TOOL = process.env.MOONSEC_JS_DEOBF || path.join(ROOT, 'tools', 'moonsec-js-deobf');

const { Block, StringLiteral, NumberLiteral } = require(path.join(TOOL, 'src/ast/Nodes.js'));
const { Renamer } = require(path.join(TOOL, 'src/deobf/walkers/renamer.js'));
const { StringCollector } = require(path.join(TOOL, 'src/deobf/walkers/string-collector.js'));
const { decode, decodeEscape } = require(path.join(TOOL, 'src/deobf/utils/string-decoding.js'));
const { ConstantFolder } = require(path.join(TOOL, 'src/deobf/rewriters/constant-folder.js'));
const { AstRewriter } = require(path.join(TOOL, 'src/ast/visitors/AstRewriter.js'));
const { PrettyPrinter } = require(path.join(TOOL, 'src/ast/pretty-printer.js'));

// Lua5.1-safe quoted literal from raw bytes.
function luaQuote(bytes) {
    let out = '"';
    for (const b of bytes) {
        if (b === 0x22) out += '\\"';
        else if (b === 0x5c) out += '\\\\';
        else if (b === 0x0a) out += '\\n';
        else if (b === 0x0d) out += '\\r';
        else if (b < 0x20 || b === 0x7f) out += '\\' + b;
        else out += String.fromCharCode(b);
    }
    return out + '"';
}

function bytesToQuoted(bytes) {
    return luaQuote(Array.from(bytes));
}

// Replace decoded string call sites and \ddd string literals with literals.
class StringDecoder extends AstRewriter {
    constructor() {
        super();
        this.count = 0;
    }

    visitCall(node) {
        const a = node.arguments;
        if (a.length === 2 && a[0] instanceof NumberLiteral && a[1] instanceof StringLiteral) {
            const key = Math.trunc(a[0].value);
            const data = a[1].value.slice(1, -1);
            try {
                const bytes = decode(data, key);
                this.count++;
                return new StringLiteral(bytesToQuoted(bytes));
            } catch (e) {
                /* leave call site untouched */
            }
        }
        return super.visitCall(node);
    }

    visitStringLiteral(node) {
        const v = node.value;
        if (v.startsWith('"\\4\\8')) {
            try {
                const bytes = decodeEscape(v.slice(1, -1));
                this.count++;
                return new StringLiteral(bytesToQuoted(bytes));
            } catch (e) {
                /* keep original */
            }
        }
        return node;
    }
}

function main() {
    const [inPath, outPath] = process.argv.slice(2);
    if (!inPath || !outPath) {
        console.error('usage: fold.js <shimmed.lua> <out.lua>');
        process.exit(2);
    }
    const source = fs.readFileSync(inPath, 'utf8');
    const root = Block.fromString(source);

    new Renamer().walk(root);
    const decoder = new StringDecoder();
    decoder.rewrite(root, 'PreOrder');
    new ConstantFolder().rewrite(root, 'PostOrder');

    let text = PrettyPrinter.asString(root);

    // PrettyPrinter drops inner parentheses on `(-x) ^ y`, which re-parses as
    // `-(x ^ y)` and changes semantics (sign of decoded numbers). Restore them.
    text = text.replace(/\(-(?!-)(\w+) \^/g, '((-$1) ^');

    fs.writeFileSync(outPath, text);
    console.log(`folded ${inPath} -> ${outPath} (${text.length} bytes, ${decoder.count} strings decoded)`);
}

main();
