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

// luadec lost the assignment of the teleport-queue function (it mangled an
// if/elseif chain into `local l_0_1, l_0_2, l_0_3 = fluxus.queue_on_teleport`
// and left the captured register `l_0_r1` undefined). The bytecode chain is
//   if syn and syn.queue_on_teleport then ... elseif queue_on_teleport ...
//   elseif fluxus then ... fluxus.queue_on_teleport
// which is exactly the or-chain below (verified against `luac -l`).
function fixQueueBlock(src) {
    const oldBlock =
        '  if (not syn or not syn.queue_on_teleport) and not queue_on_teleport and fluxus then\n' +
        '    local l_0_1, l_0_2, l_0_3 = fluxus.queue_on_teleport\n' +
        '  end\n';
    const newBlock =
        '  l_0_r1 = (syn and syn.queue_on_teleport) or queue_on_teleport\n' +
        '    or (fluxus and fluxus.queue_on_teleport)\n';
    const first = src.indexOf(oldBlock);
    if (first < 0) return [src, false];
    if (src.indexOf(oldBlock, first + 1) >= 0) throw new Error('queue block anchor ambiguous');
    return [src.slice(0, first) + newBlock + src.slice(first + oldBlock.length), true];
}

// Give the obfuscated globals meaningful names. The mapping only touches
// names that are global in this file (never declared local), so a plain
// identifier rename is scope-safe.
const GLOBAL_RENAMES = {
    '__secureeq': 'secureEquals',
    'QuaGzRQn': 'decodeString',
    'gFukBWyHMOtL': 'stringCache',
    'l_0_r1': 'queueOnTeleport',
};

function renameGlobals(tree, renames) {
    // Safety: none of the old names may be declared local anywhere, and none
    // of the new names may already be in use.
    const declared = new Set();
    const used = new Set();
    (function scan(n) {
        if (n === null || n === undefined) return;
        if (Array.isArray(n)) return n.forEach(scan);
        if (typeof n !== 'object' || typeof n.childNodes !== 'function') return;
        const t = n.constructor.name;
        if (t === 'LocalDeclare') n.names.forEach(x => x && x.value && declared.add(x.value));
        else if (t === 'LocalFunction' && n.name) declared.add(n.name.value);
        else if (t === 'Function' || t === 'AnonymousFunction') {
            (n.parameters && n.parameters.names || []).forEach(x => x && x.value && declared.add(x.value));
        } else if (t === 'GenericFor') n.names.forEach(x => x && x.value && declared.add(x.value));
        else if (t === 'NumericFor' && n.iteratorName) declared.add(n.iteratorName.value);
        if (t === 'Name') used.add(n.value);
        n.childNodes().forEach(scan);
    })(tree);

    for (const [oldName, newName] of Object.entries(renames)) {
        if (declared.has(oldName)) throw new Error(`rename target ${oldName} is a local`);
        if (used.has(newName)) throw new Error(`rename ${oldName} -> ${newName} collides with an existing name`);
    }

    let count = 0;
    (function rewrite(n, parent) {
        if (n === null || n === undefined) return;
        if (Array.isArray(n)) return n.forEach(x => rewrite(x, parent));
        if (typeof n !== 'object' || typeof n.childNodes !== 'function') return;
        if (n.constructor.name === 'Name' && renames[n.value] && !(parent && parent.constructor.name === 'MemberAccess' && parent.key === n)) {
            n.value = renames[n.value];
            count++;
        }
        n.childNodes().forEach(c => rewrite(c, n));
    })(tree, null);
    return count;
}

// The decompiled payload starts with the MoonSec watermark gate
//   if _ ~= "discord.gg/gQEH2uZxUk" then return end
// but the assignment of `_` lives in the loader shell of the original
// script (`_, Moonsec, Discord = 'discord.gg/gQEH2uZxUk', nil, nil` is the
// very first statement of input/script.obf.luau), not in the payload.
// Without it the gate sees nil and the script returns before doing
// anything. Restore the shell's first statement so the script can run.
function restoreShellHeader(src) {
    const marker = "_, Moonsec, Discord = 'discord.gg/gQEH2uZxUk', nil, nil";
    if (src.includes(marker)) return [src, false];
    const anchorIdx = src.indexOf('__secureeq = function');
    if (anchorIdx < 0) throw new Error('restoreShellHeader: anchor not found');
    return [src.slice(0, anchorIdx) + marker + '\n' + src.slice(anchorIdx), true];
}

function main() {
    const [inPath, outPath] = process.argv.slice(2);
    if (!inPath || !outPath) {
        console.error('usage: beautify.js <in.lua> <out.lua>');
        process.exit(2);
    }

    const raw0 = fs.readFileSync(inPath, 'utf8');
    const [raw, headerRestored] = restoreShellHeader(raw0);
    if (headerRestored) console.error('[beautify] restored the loader-shell watermark assignment');
    const [fixed0, nFixed] = fixMethodRefs(raw);
    if (nFixed) console.error(`[beautify] rewrote ${nFixed} invalid ':method' value references`);
    const [fixed, queueFixed] = fixQueueBlock(fixed0);
    if (queueFixed) console.error('[beautify] recovered the teleport-queue assignment');

    const tree = Block.fromString(fixed);
    const nRenamed = renameGlobals(tree, GLOBAL_RENAMES);
    if (nRenamed) console.error(`[beautify] renamed ${nRenamed} global references: ` +
        Object.entries(GLOBAL_RENAMES).map(([a, b]) => `${a} -> ${b}`).join(', '));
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
