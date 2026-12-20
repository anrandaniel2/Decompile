'use strict';
// Driver: capture.json (MoonSec VM tree) + folded AST -> tupsutumppu BytecodeDeobfuscator
// -> Lua 5.1 bytecode -> luadec source.
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const TOOL = process.env.MOONSEC_JS_DEOBF || path.join(ROOT, 'tools', 'moonsec-js-deobf');
const WORK = process.env.WORK || path.join(ROOT, 'work');

const N = require(path.join(TOOL, 'src/ast/Nodes.js'));
const { BinaryOperator, UnaryOperator } = require(path.join(TOOL, 'src/ast/Operators.js'));
const { Renamer } = require(path.join(TOOL, 'src/deobf/walkers/renamer.js'));
const { ConstantFolder } = require(path.join(TOOL, 'src/deobf/rewriters/constant-folder.js'));
const { BytecodeDeobfuscator } = require(path.join(TOOL, 'src/deobf/bytecode-deobfuscator.js'));
const { Serializer } = require(path.join(TOOL, 'src/deobf/bytecode/serializer.js'));
const { Context } = require(path.join(TOOL, 'src/deobf/context.js'));
const M = require(path.join(TOOL, 'src/deobf/bytecode/models.js'));
const PP = require(path.join(TOOL, 'src/ast/pretty-printer.js')).PrettyPrinter;

// ---------------------------------------------------------------- 1. AST prep
const identifiedNames = {
    _117: 'wrap_proto', _118: 'proto', _119: 'upv', _120: 'env',
    _121: 'protos', _122: 'pcount', _123: 'insts',
    _124: 'vararg', _125: 'protos', _126: 'pc', _127: 'lupv',
    _33: 'table.insert',
    _130: 'top', _131: 'vararg', _132: 'args', _133: 'pcount',
    _134: 'stk', _135: 'insts', _138: 'inst', _139: 'enum',
    _32: 'setmetatable', _46: 'unpack',
};

console.error('[1] parse + rename + fold');
let root = N.Block.fromString(fs.readFileSync(path.join(WORK, 'folded.lua'), 'utf8'));
new Renamer(identifiedNames).walk(root);
new ConstantFolder().rewrite(root, 'PostOrder');

// ---------------------------------------------------------------- 2. locate dispatch
function findLocalFunction(node, name) {
    if (node instanceof N.LocalFunction && node.name && node.name.value === name) return node;
    for (const child of node.childNodes ? node.childNodes() : []) {
        if (!child) continue;
        const r = findLocalFunction(child, name);
        if (r) return r;
    }
    return null;
}

const wrapProto = findLocalFunction(root, 'wrap_proto');
if (!wrapProto) throw new Error('wrap_proto not found');
const ret = wrapProto.body.statements.find(s => s instanceof N.Return);
const innerFn = ret && ret.values[0];
if (!(innerFn instanceof N.AnonymousFunction)) throw new Error('inner interpreter function not found');
const whileTrue = innerFn.body.statements.find(
    s => s instanceof N.While && s.condition instanceof N.BooleanLiteral && s.condition.value === true);
if (!whileTrue) throw new Error('while-true loop not found');
const dispatchStmts = whileTrue.body.statements;
const startIdx = dispatchStmts.findIndex(
    s => s instanceof N.While && s.condition instanceof N.BinaryExpression
        && s.condition.left instanceof N.Name && s.condition.left.value === 'enum');
if (startIdx < 0) throw new Error('enum dispatch root not found');
console.error('   dispatch root at statement', startIdx, 'of', dispatchStmts.length);

// ---------------------------------------------------------------- 3. while-dispatch -> If-tree
const state = { varName: null, value: undefined };
const trace = { enumSeen: 0, enumBuilt: 0, junkTrue: 0, junkFalse: 0, junkErr: 0 };

function luaStringBytes(raw) {
    // raw includes quotes/brackets; decode escapes -> byte length
    let body;
    if (raw[0] === '[') {
        // long-bracket string [[...]] / [=[...]=]
        const m = raw.match(/^\[(=*)\[/);
        if (!m) throw new Error('bad long string: ' + raw.slice(0, 30));
        const close = ']' + m[1] + ']';
        body = raw.slice(m[0].length, raw.length - close.length);
        // long strings: no escape processing (single leading newline removal only)
        if (body[0] === '\n') body = body.slice(1);
        return Buffer.byteLength(body, 'utf8');
    }
    body = raw.slice(1, -1);
    let out = '';
    for (let i = 0; i < body.length; i++) {
        const ch = body[i];
        if (ch !== '\\') { out += ch; continue; }
        i++;
        const e = body[i];
        if (e === undefined) break;
        if (e >= '0' && e <= '9') {
            let dec = e;
            while (dec.length < 3 && i + 1 < body.length && body[i + 1] >= '0' && body[i + 1] <= '9') {
                dec += body[++i];
            }
            out += String.fromCharCode(parseInt(dec, 10));
        } else if (e === 'n') out += '\n';
        else if (e === 't') out += '\t';
        else if (e === 'r') out += '\r';
        else if (e === 'a') out += '\x07';
        else if (e === 'b') out += '\b';
        else if (e === 'f') out += '\f';
        else if (e === 'v') out += '\v';
        else if (e === '\n') out += '\n';
        else out += e;
    }
    return Buffer.byteLength(out, 'utf8');
}

function evalNum(expr) {
    if (expr instanceof N.NumberLiteral) return expr.value;
    if (expr instanceof N.StringLiteral) return luaStringBytes(expr.value);
    if (expr instanceof N.UnaryExpression) {
        if (expr.operator === UnaryOperator.Negate) return -evalNum(expr.operand);
        if (expr.operator === UnaryOperator.Length) return evalNum(expr.operand);
        throw new Error('unhandled unary in evalNum: ' + expr.operator);
    }
    if (expr instanceof N.BinaryExpression) {
        const l = evalNum(expr.left), r = evalNum(expr.right);
        switch (expr.operator) {
            case BinaryOperator.Add: return l + r;
            case BinaryOperator.Sub: return l - r;
            case BinaryOperator.Mul: return l * r;
            case BinaryOperator.Div: return l / r;
            case BinaryOperator.Mod: return l % r;
            case BinaryOperator.Pow: return Math.pow(l, r);
        }
        throw new Error('not a numeric expr: ' + expr.operator);
    }
    if (expr instanceof N.Name && expr.value === state.varName) {
        if (state.value === undefined) throw new Error(state.varName + ' used before assignment');
        return state.value;
    }
    throw new Error('evalNum: unhandled ' + expr.constructor.name + (expr instanceof N.Name ? '(' + expr.value + ')' : '') + ' [state=' + state.varName + ']');
}

function evalCond(expr) {
    if (expr instanceof N.BinaryExpression) {
        const op = expr.operator;
        if ([BinaryOperator.Equals, BinaryOperator.NotEquals, BinaryOperator.LessThan,
             BinaryOperator.GreaterThan, BinaryOperator.LessThanOrEquals,
             BinaryOperator.GreaterThanOrEquals].includes(op)) {
            // do not evaluate conditions on enum here
            if (expr.left instanceof N.Name && expr.left.value === 'enum') {
                throw new Error('evalCond called on enum condition');
            }
            const l = evalNum(expr.left), r = evalNum(expr.right);
            switch (op) {
                case BinaryOperator.Equals: return l === r;
                case BinaryOperator.NotEquals: return l !== r;
                case BinaryOperator.LessThan: return l < r;
                case BinaryOperator.GreaterThan: return l > r;
                case BinaryOperator.LessThanOrEquals: return l <= r;
                case BinaryOperator.GreaterThanOrEquals: return l >= r;
            }
        }
        return evalNum(expr) !== 0; // truthiness fallback (shouldn't happen)
    }
    if (expr instanceof N.BooleanLiteral) return expr.value;
    throw new Error('evalCond: unhandled ' + expr.constructor.name);
}

const SWAP_OP = {
    [BinaryOperator.LessThan]: BinaryOperator.GreaterThan,
    [BinaryOperator.GreaterThan]: BinaryOperator.LessThan,
    [BinaryOperator.LessThanOrEquals]: BinaryOperator.GreaterThanOrEquals,
    [BinaryOperator.GreaterThanOrEquals]: BinaryOperator.LessThanOrEquals,
    [BinaryOperator.Equals]: BinaryOperator.Equals,
    [BinaryOperator.NotEquals]: BinaryOperator.NotEquals,
};

function isEnumSide(node) {
    return node instanceof N.Name && node.value === 'enum';
}

function isEnumCond(cond) {
    return cond instanceof N.BinaryExpression
        && (isEnumSide(cond.left) || isEnumSide(cond.right));
}

function coerceEnumCond(cond) {
    // ensure enum is on the left and the other side is a folded NumberLiteral
    if (isEnumSide(cond.right)) {
        const tmp = cond.left;
        cond.left = cond.right;
        cond.right = tmp;
        cond.operator = SWAP_OP[cond.operator];
        if (!cond.operator) throw new Error('cannot swap operator');
    }
    if (!(cond.right instanceof N.NumberLiteral)) {
        const v = evalNum(cond.right);
        cond.right = new N.NumberLiteral(v);
    }
    return cond;
}

function stripTrailingBreak(list) {
    const arr = [...list];
    while (arr.length && (arr[arr.length - 1] instanceof N.Break)) arr.pop();
    return arr;
}

// Convert a statement list; returns array of effective statements.
// On the first enum-comparison while, consumes the remainder as its else chain.
function convertSeq(list) {
    const out = [];
    for (let i = 0; i < list.length; i++) {
        const st = list[i];

        // state assignments: _39 = <expr>
        if (st instanceof N.Assign && st.variables.length === 1
            && st.variables[0] instanceof N.Name && st.variables[0].value === state.varName) {
            state.value = evalNum(st.values[0]);
            continue;
        }

        if (st instanceof N.While) {
            if (isEnumCond(st.condition)) {
                trace.enumSeen++;
                const cond = coerceEnumCond(st.condition);
                const preState = state.value; // else-path sees state as-of before the then-body ran
                const thenList = convertSeq(stripTrailingBreak(st.body.statements));
                state.value = preState;
                const elseList = convertSeq(list.slice(i + 1));
                const clause = new N.If.Clause(cond, new N.Block(thenList));
                const elseBody = new N.Block(elseList);
                out.push(new N.If(clause, [], elseBody));
                trace.enumBuilt++;
                return out; // remainder consumed by else
            }
            // junk/state-machine while: statically evaluate
            let truth;
            try {
                truth = evalCond(st.condition);
            } catch (e) {
                throw new Error('unresolvable while condition: ' + e.message + ' :: ' + require(path.join(TOOL, 'src/ast/pretty-printer.js')).PrettyPrinter.asString(new N.Block([st])));
            }
            if (truth) {
                trace.junkTrue++;
                if (process.env.TRACE) console.error('   junk TRUE: ' + PP.asString(new N.Block([new N.While(st.condition, new N.Block([]))])).slice(0, 120) + '  [state=' + state.value + ']');
                out.push(...convertSeq(stripTrailingBreak(st.body.statements)));
            } else {
                trace.junkFalse++;
                if (process.env.TRACE) console.error('   junk FALSE: ' + PP.asString(new N.Block([new N.While(st.condition, new N.Block([]))])).slice(0, 120) + '  [state=' + state.value + ']');
            }
            continue;
        }

        out.push(st);
    }
    return out;
}

function containsEnumWhile(node) {
    if (node instanceof N.While && isEnumCond(node.condition)) return true;
    for (const c of node.childNodes ? node.childNodes() : []) {
        if (!c) continue;
        if (containsEnumWhile(c)) return true;
    }
    return false;
}

console.error('[2] convert dispatch while-tree -> If-tree');
{
    const cand = dispatchStmts[startIdx - 1];
    if (cand instanceof N.Assign && cand.variables.length === 1 && cand.variables[0] instanceof N.Name) {
        state.varName = cand.variables[0].value;
    } else {
        throw new Error('cannot detect state variable (stmt ' + (startIdx - 1) + ')');
    }
    console.error('   state var:', state.varName);
    state.value = evalNum(dispatchStmts[startIdx - 1].values[0]);
    console.error('   initial state:', state.value);
}
let endIdx = startIdx;
while (endIdx < dispatchStmts.length && containsEnumWhile(dispatchStmts[endIdx])) endIdx++;
console.error('   dispatch region statements', startIdx, '..', endIdx - 1,
    '(total while-true stmts: ' + dispatchStmts.length + ')');
const converted = convertSeq(dispatchStmts.slice(startIdx, endIdx));
const vmTree = converted[0];
if (!(vmTree instanceof N.If)) {
    throw new Error('converted root is not an If: ' + (vmTree && vmTree.constructor.name));
}
console.error('   root If condition:', JSON.stringify(
    { op: vmTree.ifClause.condition.operator, right: vmTree.ifClause.condition.right.value }));
console.error('   trace:', JSON.stringify(trace));

// count terminal leaves for sanity
function countLeaves(node, depth = 0) {
    if (node instanceof N.Block) {
        let n = 0;
        for (const s of node.statements) n += countLeaves(s, depth);
        return n;
    }
    if (!(node instanceof N.If)) return 1;
    return countLeaves(node.ifClause.body, depth + 1) + countLeaves(node.elseBody || new N.Block([]), depth + 1);
}
console.error('   approx leaves:', countLeaves(vmTree));

// ---------------------------------------------------------------- 4. build Function tree from capture
const capture = JSON.parse(fs.readFileSync(path.join(WORK, 'capture.json'), 'utf8'));

function makeConst(v) {
    if (v === null || v === undefined) return new M.NilConstant();
    if (typeof v === 'string') return new M.StringConstant(v);
    if (typeof v === 'number') return new M.NumberConstant(v);
    if (typeof v === 'boolean') return new M.BooleanConstant(v);
    throw new Error('bad const type ' + typeof v);
}

function constKey(c) {
    if (c instanceof M.StringConstant) return 's:' + c.value;
    if (c instanceof M.NumberConstant) return 'n:' + c.value;
    if (c instanceof M.BooleanConstant) return 'b:' + c.value;
    return 'nil';
}

function buildFunction(node) {
    const fn = new M.Function();
    fn.numParams = node['3'] || 0;

    const rawC = node['5'] || {};
    const maxIdx = Object.keys(rawC).reduce((m, k) => Math.max(m, parseInt(k, 10)), 0);
    fn.constants = new Array(maxIdx).fill(null);
    const poolLookup = new Map();
    for (const k of Object.keys(rawC)) {
        const idx = parseInt(k, 10);
        const c = makeConst(rawC[k]);
        fn.constants[idx - 1] = c;
        const ck = constKey(c);
        if (!poolLookup.has(ck)) poolLookup.set(ck, idx - 1);
    }
    let holes = 0;
    for (let i = 0; i < fn.constants.length; i++) {
        if (fn.constants[i] === null) { fn.constants[i] = new M.NilConstant(); holes++; }
    }
    if (holes) console.error('   constant pool nil holes:', holes);
    // rebuild lookup (includes filled nils)
    poolLookup.clear();
    fn.constants.forEach((c, i) => {
        const ck = constKey(c);
        if (!poolLookup.has(ck)) poolLookup.set(ck, i);
    });

    const insKeys = Object.keys(node['1'] || {}).sort((a, b) => parseInt(a) - parseInt(b));
    for (const k of insKeys) {
        const e = node['1'][k];
        const ins = new M.Instruction();
        ins.opNum = e['1'];
        ins.a = e['2'] || 0;
        const mask = e['5'] || 0;
        ins.isKA = (mask & 1) !== 0;
        ins.isKB = (mask & 2) !== 0;
        ins.isKC = (mask & 4) !== 0;

        const resolveK = (val, flag, fname) => {
            if (!flag) {
                if (val === undefined || val === null) return 0;
                if (typeof val !== 'number') throw new Error('non-K operand not number: ' + fname + '=' + JSON.stringify(val));
                return val;
            }
            const ck = constKey(makeConst(val));
            const idx = poolLookup.get(ck);
            if (idx === undefined) throw new Error('K operand not found in pool: ' + ck);
            return idx + 1; // 1-based (transforms do b-- / +255)
        };

        ins.b = resolveK(e['3'], ins.isKB, 'b');
        ins.c = resolveK(e['4'], ins.isKC, 'c');
        ins.pc = fn.instructions.length;
        ins.function = fn;
        fn.instructions.push(ins);
    }

    const chKeys = Object.keys(node['2'] || {}).sort((a, b) => parseInt(a) - parseInt(b));
    for (const k of chKeys) fn.functions.push(buildFunction(node['2'][k]));
    return fn;
}

console.error('[2b] normalize handler trees (table-trick + pc-literalize)');
{
    const { AstRewriter } = require(path.join(TOOL, 'src/ast/visitors/AstRewriter.js'));
    const declExprs = new Map();   // name -> value node (any expression)
    const constCache = new Map();  // name -> number
    const tableDecls = new Map();  // name -> [element names]

    (function collect(node) {
        if (!node || typeof node !== 'object') return;
        if ((node instanceof N.LocalDeclare || node instanceof N.Assign)
            && node.names && node.names.length === 1 && node.values && node.values.length === 1) {
            const nm = node.names[0].value;
            const v = node.values[0];
            if (!declExprs.has(nm)) declExprs.set(nm, v);
            if (v instanceof N.Table
                && v.entries.length >= 2
                && v.entries.every(e => e.key === null && e.value instanceof N.Name)) {
                tableDecls.set(nm, v.entries.map(e => e.value.value));
            }
        }
        for (const c of node.childNodes ? node.childNodes() : []) collect(c);
    })(root);

    function evalConstExpr(expr, seen) {
        if (expr instanceof N.NumberLiteral) return expr.value;
        if (expr instanceof N.StringLiteral) return luaStringBytes(expr.value);
        if (expr instanceof N.UnaryExpression) {
            if (expr.operator === UnaryOperator.Negate) return -evalConstExpr(expr.operand, seen);
            if (expr.operator === UnaryOperator.Length) return evalConstExpr(expr.operand, seen);
            throw new Error('const unary ' + expr.operator);
        }
        if (expr instanceof N.BinaryExpression) {
            const l = evalConstExpr(expr.left, seen), r = evalConstExpr(expr.right, seen);
            switch (expr.operator) {
                case BinaryOperator.Add: return l + r;
                case BinaryOperator.Sub: return l - r;
                case BinaryOperator.Mul: return l * r;
                case BinaryOperator.Div: return l / r;
                case BinaryOperator.Mod: return l % r;
                case BinaryOperator.Pow: return Math.pow(l, r);
            }
            throw new Error('const binary ' + expr.operator);
        }
        if (expr instanceof N.Name) return resolveConst(expr.value, seen);
        throw new Error('const node ' + expr.constructor.name);
    }

    function resolveConst(name, seen) {
        if (constCache.has(name)) return constCache.get(name);
        if (!declExprs.has(name)) throw new Error('no decl for ' + name);
        seen = seen || new Set();
        if (seen.has(name)) throw new Error('const cycle at ' + name);
        seen.add(name);
        const v = evalConstExpr(declExprs.get(name), seen);
        constCache.set(name, v);
        return v;
    }

    function tryResolve(name) {
        try { return resolveConst(name, new Set()); } catch (e) { return null; }
    }

    let nConst = 0, nTable = 0;
    for (const k of declExprs.keys()) { if (tryResolve(k) !== null) nConst++; }
    console.error('   evaluable numeric consts:', nConst, '/', declExprs.size,
        '; table-trick locals:', tableDecls.size, [...tableDecls.keys()].join(','));

    class Normalizer extends AstRewriter {
        visitCall(node) {
            if (node.function instanceof N.Name && node.function.value === 'table.insert') {
                return new N.Call(
                    new N.MemberAccess(new N.Name('table'), new N.Name('insert')),
                    node.arguments);
            }
            return node;
        }
        visitElementAccess(node) {
            if (node.table instanceof N.Name && tableDecls.has(node.table.value)) {
                const elems = tableDecls.get(node.table.value);
                let k = null;
                if (node.key instanceof N.NumberLiteral) k = node.key.value;
                else if (node.key instanceof N.Name) k = tryResolve(node.key.value);
                if (k !== null && Number.isInteger(k) && k >= 1 && k <= elems.length) {
                    nTable++;
                    return new N.Name(elems[k - 1]);
                }
            }
            return node;
        }
        visitAssign(node) {
            if (node.variables.length === 1 && node.variables[0] instanceof N.Name
                && node.variables[0].value === 'pc'
                && node.values.length === 1 && node.values[0] instanceof N.BinaryExpression
                && node.values[0].operator === BinaryOperator.Add) {
                const bin = node.values[0];
                for (const side of ['left', 'right']) {
                    const o = bin[side];
                    if (o instanceof N.Name && o.value !== 'pc') {
                        const v = tryResolve(o.value);
                        if (v !== null) bin[side] = new N.NumberLiteral(v);
                    }
                }
            }
            return node;
        }
    }
    new Normalizer().rewrite(vmTree, 'PostOrder');
    let remain = 0;
    (function scan(n) {
        if (!n || typeof n !== 'object') return;
        if (n instanceof N.ElementAccess && n.table instanceof N.Name && tableDecls.has(n.table.value)) remain++;
        for (const c of n.childNodes ? n.childNodes() : []) scan(c);
    })(vmTree);
    console.error('   normalization done; trick replacements:', nTable, '; remaining trick-like accesses:', remain);
}

console.error('[3] build Function models');
const fn = buildFunction(capture.root);
console.error('   root: instructions', fn.instructions.length, 'constants', fn.constants.length,
    'functions', fn.functions.length, 'params', fn.numParams);
const opNums = new Set(fn.instructions.map(i => i.opNum));
console.error('   distinct opNums (root):', opNums.size);

// ---------------------------------------------------------------- 5. deobfuscate
console.error('[3b] TreeSolver dry-run');
{
    const { TreeSolver } = require(path.join(TOOL, 'src/deobf/utils/tree-solver.js'));
    const solver = new TreeSolver(vmTree, 'enum');
    const solved = solver.solve();
    const keys = Object.keys(solved);
    console.error('   solved entries:', keys.length, 'sample:', keys.slice(0, 20).join(','));
    // structure stats
    let ifCount = 0, maxDepth = 0;
    (function walk(n, d) {
        if (n instanceof N.Block) { for (const s of n.statements) walk(s, d); return; }
        if (!(n instanceof N.If)) return;
        ifCount++; maxDepth = Math.max(maxDepth, d);
        walk(n.ifClause.body, d + 1);
        if (n.elseBody) walk(n.elseBody, d + 1);
    })(vmTree, 1);
    console.error('   If nodes:', ifCount, 'max depth:', maxDepth);
    // first two levels of conditions
    function dump(n, d) {
        if (d > 3) return;
        if (n instanceof N.Block) { for (const s of n.statements) dump(s, d); return; }
        if (!(n instanceof N.If)) return;
        const c = n.ifClause.condition;
        console.error('   '.repeat(d) + 'IF ' + (c.left && c.left.value) + ' ' + c.operator + ' ' + (c.right && c.right.value));
        dump(n.ifClause.body, d + 1);
        if (n.elseBody) { console.error('   '.repeat(d) + 'ELSE'); dump(n.elseBody, d + 1); }
    }
    dump(vmTree, 0);
}

console.error('[3c] handler fingerprint audit');
{
    const { HandlerRewriter } = require(path.join(TOOL, 'src/deobf/rewriters/handler-rewriter.js'));
    const { FingerprintGenerator } = require(path.join(TOOL, 'src/deobf/walkers/fingerprint-generator.js'));
    const { windowedByDiscardedPairs } = require(path.join(TOOL, 'src/deobf/utils/extensions.js'));
    const { isPcIncrement, isInstAssign } = require(path.join(TOOL, 'src/deobf/utils/matching.js'));
    const { StaticOpcodes } = require(path.join(TOOL, 'src/deobf/op-codes.js'));
    const { TreeSolver } = require(path.join(TOOL, 'src/deobf/utils/tree-solver.js'));
    const solved = new TreeSolver(vmTree, 'enum').solve();
    let ok = 0, fail = 0;
    const failDump = [];
    for (const [op, body] of Object.entries(solved)) {
        const windows = windowedByDiscardedPairs(body.statements, (a, b) => isPcIncrement(a) && isInstAssign(b));
        for (const w of windows) {
            const block = new (require(path.join(TOOL, 'src/ast/Nodes.js')).Block)();
            block.statements = [...w];
            const clone = block.clone();
            new HandlerRewriter().rewrite(clone, 'PostOrder', true, true);
            const fp = FingerprintGenerator.generate(clone);
            if (StaticOpcodes.has(fp)) { ok++; } else {
                fail++;
                failDump.push({ op, fp, src: PP.asString(block) });
            }
        }
    }
    console.error('   handlers ok:', ok, 'failed:', fail, 'unique failed fps:', new Set(failDump.map(f => f.fp)).size);
    const seen = new Set();
    for (const f of failDump) {
        if (seen.has(f.fp)) continue;
        seen.add(f.fp);
        console.error('   --- FAIL op=' + f.op + ' fp=' + f.fp.slice(0, 160));
        console.error('   ' + f.src.replace(/\n/g, '\n   ').slice(0, 900));
    }
}

console.error('[4] BytecodeDeobfuscator');
const ctx = new Context();
ctx.vmTree = vmTree;
ctx.identifiedNames = identifiedNames;
const result = new BytecodeDeobfuscator(fn, ctx).deobfuscate();

const unknown = result.instructions.filter(i => i.opCode === M.OpCode.Unknown);
console.error('   unknown-opcode instructions (root):', unknown.length, '/', result.instructions.length);
{
    const byOp = {};
    for (const i of unknown) byOp[i.opNum] = (byOp[i.opNum] || 0) + 1;
    console.error('   unknown by opNum:', JSON.stringify(byOp));
    // context: previous identified instruction
    for (const i of unknown.slice(0, 8)) {
        const prev = result.instructions[i.pc - 1];
        console.error('   pc=' + i.pc + ' opNum=' + i.opNum + ' prev=' + (prev ? prev.opNum + '->' + M.OpCode[prev.opCode] : 'none')
            + ' a=' + i.a + ' b=' + i.b + ' c=' + i.c);
    }
    // which opNums exist in instructions but have no solved handler
    const tsMod = require(path.join(TOOL, 'src/deobf/utils/tree-solver.js'));
    const solvedObj = new tsMod.TreeSolver(vmTree, 'enum').solve();
    const solvedKeys = new Set(Object.keys(solvedObj).map(Number));
    const realOps = new Set(fn.instructions.map(i => i.opNum));
    const missing = [...realOps].filter(o => !solvedKeys.has(o)).sort((a, b) => a - b);
    console.error('   real opNums without solved entry:', JSON.stringify(missing));
    console.error('   solved key range:', Math.min(...solvedKeys), '-', Math.max(...solvedKeys), 'count', solvedKeys.size);
}
// ---------------------------------------------------------------- 6. serialize + luadec
console.error('[5] serialize');
const bytes = new Serializer().serialize(result);
const luacPath = path.join(WORK, 'deobf.luac');
fs.writeFileSync(luacPath, Buffer.from(bytes));
console.error('   wrote', luacPath, bytes.length, 'bytes');

const LUADec = process.env.LUADEC || '';
if (LUADec) {
    console.error('[6] luadec');
        const luadecSrc = execFileSync(LUADec, [luacPath], { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 });
    const outPath = path.join(WORK, 'deobf.lua');
    fs.writeFileSync(outPath, luadecSrc);
    console.error('   wrote', outPath, luadecSrc.length, 'chars');
} else {
    console.error('[6] luadec skipped (set LUADEC=<path> to decompile)');
}
