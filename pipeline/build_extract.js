#!/usr/bin/env node
// Build the instrumented capture harness from the folded source.
//
// The harness executes the payload's deserializer (_89) under a Lua VM and
// serializes the resulting VM descriptor tree as JSON instead of launching
// the script. Five content-anchored edits are applied (each asserted to
// match exactly once):
//   1. wrap the chunk so fengari sees a top-level `return`
//   2. keep mask/type fields on captured instructions
//   3. expose the constant readers for debugging
//   4. replace the VM launch with the capture/serialize block
//   5. return the original launch table (unreachable, kept for reference)
//
// Usage: node pipeline/build_extract.js <folded.lua> <out.lua>
'use strict';

const fs = require('fs');
const path = require('path');

function replaceOnce(text, from, to, label) {
    const first = text.indexOf(from);
    if (first < 0) throw new Error(`build_extract: anchor not found: ${label}`);
    if (text.indexOf(from, first + 1) >= 0) throw new Error(`build_extract: anchor ambiguous: ${label}`);
    return text.slice(0, first) + to + text.slice(first + from.length);
}

function main() {
    const [inPath, outPath] = process.argv.slice(2);
    if (!inPath || !outPath) {
        console.error('usage: build_extract.js <folded.lua> <out.lua>');
        process.exit(2);
    }
    let src = fs.readFileSync(inPath, 'utf8');
    const capture = fs.readFileSync(path.join(__dirname, 'capture_block.lua'), 'utf8');

    // 1. top-level return wrapper
    src = replaceOnce(src,
        '_, Moonsec, Discord = \'discord.gg/gQEH2uZxUk\', nil, nil\n;(function()\n',
        '_, Moonsec, Discord = \'discord.gg/gQEH2uZxUk\', nil, nil\nreturn (function()\n',
        'wrapper');

    // 2. capture mask + type alongside the instruction tuple
    src = replaceOnce(src,
        '_90[_110] = _114\n',
        '_90[_110] = { _114[1], _114[2], _114[3], _114[4], _113, _112 }\n',
        'mask/type store');

    // 3. keep the constant-reader table reachable
    src = replaceOnce(src,
        '            return _93\n',
        '            _93[5] = _94\n            return _93\n',
        'pool expose');

    // 4. replace the VM launch with the capture block
    src = replaceOnce(src,
        '        return (_117(_89(), {}, _3()))()\n',
        capture,
        'vm launch');

    // 5. return the original launch table for reference
    src = replaceOnce(src,
        '    _msec({\n',
        '    return _msec({\n',
        'launch return');

    if (!src.endsWith('\n\n')) src += src.endsWith('\n') ? '\n' : '\n\n';
    fs.writeFileSync(outPath, src);
    console.error(`[build_extract] wrote ${outPath} (${src.length} bytes)`);
}

main();
