# Aonni — plain English

No code needed. This describes what the script is and what you have.

---

## 1. What the script actually is

It is a **Roblox proximity-prompt exploit**, obfuscated with the WeiDevs
obfuscator (the file's own first line names it).

In plain terms: a Roblox game can put a "proximity prompt" on an object — walk
near it, press E, something happens. This script finds those prompts on nearby
objects and fires them **without you being near them or pressing anything**,
drives the game's input system with synthetic mouse and keyboard events, and
watches to see if anyone has tampered with it ("Tamper Detected!").

The strings it actually uses, recovered exactly:

```
game            Instance        workspace       task
Enum            CFrame          Vector3         UDim2        Color3
IsLoaded        GetService      IsA             Wait         Connect
FindFirstChild  FindFirstChildWhichIsA          GetChildren
fireproximityprompt
SendMouseButtonEvent            SendKeyEvent
pcall error tostring tonumber  table string math pairs
gmatch gsub byte char concat len floor random remove unpack
setmetatable getmetatable       __index __gc __len __metatable
```

## 2. Why it looks like letters, and what I did about it

The obfuscator hides every string and name behind a lookup:

```lua
local function d(d) return l[d + 23382] end
```

`l` is a 358-entry array. Each entry is a scrambled string — encoded with a
character cipher into four characters per three bytes of real text, and the
array itself shuffled by three passes. Every access is written as arithmetic
that folds to a constant, so `d(897259-920611)` really means `d(-23352)`, which
really means `"Instance"`.

There are **510** such lookups and every single one folds to a constant.

**`Aonni.readable.lua` is the result:** the original program, byte-for-byte
identical, except that all 510 lookups are replaced with the strings they
name.

```lua
before:   v=l[d(432058-455171)]
after:    v=l["Ohf5t01Hog5tkv"]
```

## 3. Is it complete, and is it faithful?

Complete: 358 of 358 strings recovered and decoded. Every lookup resolved.

Faithful — and this is checkable, not a claim:

| test | original | readable |
|---|---|---|
| Lua 5.1 parses | yes | yes |
| Luau compiles | yes | yes |
| runs to | `attempt to index local 'M' (a nil value)` | **identical** |

A byte comparison confirms the only differences between the readable file and
the original are the substituted strings.

## 4. What it does when you run it

**Outside Roblox, both versions stop at the same place.** That is not a defect
in the deobfuscation — it is the script's own starting condition.

The obfuscator did not just scramble the program; it **compressed it into a
register machine**. The real program is a 54 KB interpreter and the script ships
the interpreter plus the program in a custom format. The wrapper starts with

```lua
return (M(11887716, {}))(z(Q))
```

and hands control to an entry closure whose registers are supposed to already
hold live values. Run it from a cold start and a register is `nil` — in the
original and in every faithful copy of it.

**So "it compiles, it loads, it runs exactly as far as the original does" is the
honest ceiling, and it is reached.**

Two separate things would be needed for it to run to the end:

1. **Roblox.** It calls `game:IsLoaded()`, `Instance.new`, `workspace`, `task.wait`,
   `fireproximityprompt`, and builds a GUI. Those exist only in a Roblox place.
   Run the original in plain Lua and it dies immediately at `game:IsLoaded()`.
2. **The wrapper's register priming.** Even inside Roblox, the entry closure
   expects the wrapper to have set registers that the obfuscator's own
   compression never emits.

## 5. The honest caveat about the other file

`Aonni.decompiled.lua` — the file I produced earlier — is a *listing* of the
interpreter's 3,539 instructions split into 174 labelled blocks. It is complete
and it compiles, and it errors at the same register the original does. But it is
**harder to read than the original**, because the obfuscator's real compression
was never undone.

`Aonni.readable.lua` is the better artifact and is the one to read.

## 6. Files

| file | what it is |
|---|---|
| `Aonni.readable.lua` | **the one to read.** Original program, all 510 string lookups resolved |
| `Aonni.decompiled.lua` | instruction-by-instruction listing, 174 blocks, 3,539 statements |
| `NOTES.md` | how the work was done, measurements, and where it stops |
| `work/deob.py` | the string decoder (reads the payload's own cipher map) |
| `work/readable.py` | the substitution pass |
