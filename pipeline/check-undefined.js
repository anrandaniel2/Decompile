#!/usr/bin/env node
// Static check: find identifiers that are read but never declared local and
// never assigned anywhere in the file (i.e. genuinely undefined globals).
//
// Usage: node pipeline/check-undefined.js <file.lua>
'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const TOOL = process.env.MOONSEC_JS_DEOBF || path.join(ROOT, 'tools', 'moonsec-js-deobf');
const { Block } = require(path.join(TOOL, 'src/ast/Nodes.js'));

function nameOf(n) {
    return n && n.constructor.name === 'Name' ? n.value : null;
}

function addLocal(locals, n) {
    if (n && n.value) locals.add(n.value);
}

// Names provided by the Roblox/executor environment or the Lua standard
// library: read but (correctly) never defined by the script itself.
const ENV_NAMES = new Set([
    // Roblox
    'game', 'workspace', 'Instance', 'Enum', 'Color3', 'ColorSequence', 'UDim2',
    'CFrame', 'Vector2', 'Vector3', 'TweenInfo', 'BrickColor', 'Ray', 'Region3',
    'typeof', 'wait', 'spawn', 'delay', 'tick', 'time', 'Warn', 'warn',
    // Lua stdlib
    'coroutine', 'math', 'string', 'table', 'os', 'io', 'pcall', 'ipairs',
    'pairs', 'next', 'select', 'unpack', 'tonumber', 'tostring', 'type',
    'assert', 'error', 'print', 'setmetatable', 'getmetatable', 'rawget',
    'rawset', 'rawequal', 'require', 'loadstring', 'getfenv', 'setfenv',
    'collectgarbage', 'newproxy', '_G', '_VERSION',
    // executor environment
    'syn', 'fluxus', 'queue_on_teleport', 'krnl', 'getgenv', 'identifyexecutor',
    'protect_to_queue', '_',
]);

function main() {
    const file = process.argv[2];
    const root = Block.fromString(fs.readFileSync(file, 'utf8'));

    const locals = new Set();
    const globals = new Set();
    const reads = new Map();

    // Pass 1: declarations anywhere in the file.
    (function pre(n) {
        if (n === null || n === undefined) return;
        if (Array.isArray(n)) return n.forEach(pre);
        if (typeof n !== 'object' || typeof n.childNodes !== 'function') return;
        const t = n.constructor.name;
        if (t === 'LocalDeclare') n.names.forEach(x => addLocal(locals, x));
        else if (t === 'LocalFunction' && n.name) addLocal(locals, n.name);
        else if (t === 'Function') (n.parameters && n.parameters.names || []).forEach(x => addLocal(locals, x));
        else if (t === 'AnonymousFunction') (n.parameters && n.parameters.names || []).forEach(x => addLocal(locals, x));
        else if (t === 'GenericFor') n.names.forEach(x => addLocal(locals, x));
        else if (t === 'NumericFor') addLocal(locals, n.iteratorName);
        n.childNodes().forEach(pre);
    })(root);

    // Pass 2: global writes (assign to a name that is never a local).
    (function gw(n) {
        if (n === null || n === undefined) return;
        if (Array.isArray(n)) return n.forEach(gw);
        if (typeof n !== 'object' || typeof n.childNodes !== 'function') return;
        if (n.constructor.name === 'Assign') {
            n.variables.forEach(v => {
                const name = nameOf(v);
                if (name && !locals.has(name)) globals.add(name);
            });
        }
        if (n.constructor.name === 'Function' && n.name) {
            const name = nameOf(n.name);
            if (name && !locals.has(name)) globals.add(name);
        }
        n.childNodes().forEach(gw);
    })(root);

    // Pass 3: reads (Name nodes in value positions; method names are not reads).
    (function rd(n) {
        if (n === null || n === undefined) return;
        if (Array.isArray(n)) return n.forEach(rd);
        if (typeof n !== 'object' || typeof n.childNodes !== 'function') return;
        const t = n.constructor.name;
        if (t === 'Name') { reads.set(n.value, (reads.get(n.value) || 0) + 1); return; }
        if (t === 'MemberAccess') { rd(n.table); return; }
        if (t === 'MethodCall') { rd(n.function); (n.arguments || []).forEach(rd); return; }
        if (t === 'LocalDeclare') { n.values.forEach(rd); return; }
        if (t === 'LocalFunction') { rd(n.body); return; }
        if (t === 'Function' || t === 'AnonymousFunction') { rd(n.body); return; }
        if (t === 'GenericFor') { n.expressions.forEach(rd); rd(n.body); return; }
        if (t === 'NumericFor') {
            rd(n.initialValue); rd(n.finalValue); if (n.step) rd(n.step); rd(n.body); return;
        }
        if (t === 'Assign') {
            n.values.forEach(rd);
            n.variables.forEach(v => { if (nameOf(v) === null) rd(v); });
            return;
        }
        n.childNodes().forEach(rd);
    })(root);

    const env = [];
    const missing = [];
    for (const [name, count] of reads) {
        if (locals.has(name) || globals.has(name)) continue;
        if (ENV_NAMES.has(name)) env.push([name, count]);
        else missing.push([name, count]);
    }
    missing.sort((a, b) => b[1] - a[1]);
    env.sort((a, b) => b[1] - a[1]);

    console.error(`[check] locals=${locals.size} global-writes=${globals.size} reads=${reads.size} ` +
        `env=${env.length} undefined=${missing.length}`);
    for (const [name, count] of env) console.log(`env\t${name}\t${count}`);
    for (const [name, count] of missing) console.log(`MISSING\t${name}\t${count}`);
    return missing.length;
}

process.exit(main() === 0 ? 0 : 1);
