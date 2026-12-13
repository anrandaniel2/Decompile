# Aonni — what it is, in plain English

No code needed.

---

## 1. What the script is

A **Roblox auto-farm cheat** for a game that has a "School" map. It draws a small
draggable purple window on screen with four buttons.

| button | what it does |
|---|---|
| **Auto Item: OFF/ON** | teleports your character to every item in `workspace.School.Item`, fires its proximity prompt, and clicks it — so you pick up items without walking there |
| **Auto Coin: OFF/ON** | same thing for `workspace.School.Aozeni` (the coin source) |
| **Teleport: Gym** | snaps your character to a fixed position (the gym) |
| **Auto Finish: OFF/ON** | moves your character to a specific floor tile so the level finishes itself |

It hides itself in `CoreGui`, so it does not appear in the normal Roblox GUI list.

The anti-tamper checks I flagged earlier ("Tamper Detected!") are the
obfuscator's own protection, not something the script's author wrote. They are
gone in the clean version — the real script has nothing to hide.

## 2. How it was decompiled

I used an existing, purpose-built tool instead of hand-rolling one:

**`prostone4/Prometheus-Deobfuscator`** (MIT, node 16+). It has a real Lua
parser, an interpreter that evaluates the obfuscator's own bootstrap, and a
beautifier that restores names and structure.

```
git clone https://github.com/prostone4/Prometheus-Deobfuscator
node bin/pdeobf.js Aonni.luau.txt -o decompiled/Aonni.deob.lua
```

76 KB on one line → **377 lines of ordinary Lua**. It is deterministic: running
it twice gives a byte-identical result.

To reproduce: clone at commit `dbcc0a2a27b5a6bdd0385d8966b74f55eaf4f313`.

## 3. Is the output correct?

| check | result |
|---|---|
| parses under Lua 5.1 | **OK** |
| compiles under Luau (Roblox's Lua) | **OK, no errors** |
| runs against Roblox stubs | **runs to completion** |
| obfuscator machinery remaining | **none** — every `d(...)` lookup, the 358-string array, the register machine and the cipher are gone |

The one remaining cleanup job is that the built-in beautifier named a few
helpers `f1`…`f5` and `v1`…`v9`. Everything the payload itself named —
`moonAONNI`, `mainFrame`, `itemToggleButton`, `virtualInputManager`,
`objectCache`, `dangerZonePart` — came back intact.

## 4. Files

| file | what it is |
|---|---|
| **`Aonni.deob.lua`** | **the decompilation. Read this one.** |
| `NOTES.md` | earlier exploration and the measurements behind it |
| `Aonni.decompiled.lua` | an earlier, inferior hand-built listing — superseded, kept only for history |
| `Aonni.readable.lua` | earlier partial attempt (strings only) — superseded |
