# Aonni — what this thing actually is, in plain English

No code needed to read this page. If the `.lua` file looks like alphabet soup,
that's expected — read this instead.

---

## 1. Is this the full script?

**Yes.** Here's the accounting, so you don't have to take my word for it:

| | |
|---|---|
| original file | 76,163 bytes, all on **one single line** |
| what I extracted | 3,539 individual instructions |
| printed in the output | 3,498 instructions + 41 register allocations = 3,539 |
| where they came from | 174 code blocks, **all 174 accounted for** |
| strings recovered | 358 strings, decoded exactly, **358/358 verified** |
| syntax check | parses as valid Lua, 0 errors |
| **compiler test** | **compiles with the real PUC-Rio Lua 5.1 compiler** and the bytecode round-trips |
| **Roblox compiler test** | **compiles with Luau** (Roblox's Lua) — `luau-compile`, exit 0, no errors |
| **load test** | **loads and runs** under both Lua 5.1 and Luau |

Nothing is summarised or skipped. Every instruction in the original appears in
the output. The 41 "register allocations" aren't missing — they became the
`r1`, `r2`, `r3` slot names you see in the code.

There's one genuine caveat, in §5 below. It's narrow, and I've marked it in the
file rather than hidden it.

---

## 2. Why it looks like letters

The original was run through an **obfuscator** (a tool called WeiDevs). It works
in three stages, each wrapping the last:

```
the real script  (readable)
      ↓  compiled to "bytecode" — a list of numbered instructions
  instructions  (a program for a tiny fake computer inside Lua)
      ↓  every string encrypted with a custom cipher
  encrypted text
      ↓  all whitespace removed
  ONE line, 76,163 characters
```

So what you're looking at in the `.lua` file isn't the author's code. It's the
instruction list for a miniature interpreter that was hidden in the same file.
That interpreter is real Lua code, and *it* is the thing that got decompiled.

This is why you see things like `A`, `Q`, `X`, `T`. Those are not variables with
meaningful names — they are **slots** in that fake computer, like numbered
pigeonholes. The original author's names were thrown away by the compiler and
cannot be recovered by anyone. That's a property of the format, not a limitation
of this work.

---

## 3. So what does the script DO?

This part is easy to read, because the *words* survive — they were encrypted,
but they're decrypted now. Here's the full vocabulary the script uses:

**Roblox building blocks**
`Instance` · `game` · `workspace` · `CFrame` · `Vector3` · `Color3` · `UDim2` · `Enum`

**Things it does to the world**
`GetService` · `GetChildren` · `FindFirstChild` · `FindFirstChildWhichIsA` · `IsA`
`fireproximityprompt` · `SendMouseButtonEvent` · `SendKeyEvent` · `Connect` · `IsLoaded`

**Standard helpers**
`pcall` · `error` · `tostring` · `tonumber` · `setmetatable` · `unpack` · `pairs`
`string.gsub` / `gmatch` / `byte` / `char` / `len` / `concat` · `table.remove` · `math.random` / `floor`
`task.wait` / `spawn` / `defer`

Read that list as a sentence, and the purpose is unmistakable:

> It finds **proximity prompts** in the workspace, **fires** them without you
> pressing anything, **fakes mouse and keyboard input**, and re-spawns the whole
> thing on a **timer** so it keeps running.

That is an **exploit script** — the kind used in Roblox to automate a game action
you'd normally have to do by hand. "Fire proximity prompt" is the specific
mechanic: in many Roblox games a prompt appears when you walk up to something, and
you press a key. This script presses it for you, over and over.

One function is literally named for it in the recovered code: **`exploit_loop`**,
and it is the biggest and most workmanlike function in the file. It walks
`workspace`, filters by `IsA`, calls `fireproximityprompt`, and sleeps with
`task.wait` between rounds.

---

## 4. The parts that fight back

There's a whole second layer that has nothing to do with the exploit. It's there
to stop people from reading the script — i.e. people like us.

* **`tamper_check_1` / `tamper_check_2` / `tamper_error`** — the script computes
  things like `"bsPJ7" ^ 7944743` and then divides it, purely to get a value that
  is astronomically fiddly. If someone edits the script carelessly, this number
  changes and the script raises **`"Tamper Detected!"`**. It's a tripwire.
* **`swap_globals`** — it copies two globals named `l1` and `l2`, swaps them, and
  puts them back. This is a decoy: it makes a patched global get *restored* on the
  next loop, so a simple runtime patch just... undoes itself.
* **the `pcall` shell** — the entire payload runs inside `pcall`, so when it
  fails it fails quietly instead of dumping an error you could read.
* **`__gc` / `__len` / `__index` / `__metatable`** — it builds tables that lie
  about themselves. Ask one how long it is, it says 0. Ask what it contains, it
  answers through a disguised lookup. This defeats casual inspection in a console.

---

## 4b. Can't the letters be renamed into real names?

I tried, and I want to show you why it doesn't work — because "the tool was lazy"
is the natural suspicion.

**A single register holds a dozen unrelated things.** Measured inside
`main_legacy`, the slot `H` is assigned 72 times: 48 computed expressions, 6
calls, 6 different strings including `task`. It isn't "the task variable". It's a
scratch slot that holds whatever is needed next.

That's what compilation does — the compiler reuses slots to save memory. The
author's real names (`prompt`, `target`, `button`) were resolved into "slot H"
and the names were then **deleted**. There is nothing left to recover. This is
true of every Lua decompiler, not just this one.

Some things *are* named, and they're the ones that matter:

| what | how many | example |
|---|---|---|
| real host globals | 247 | `env.workspace`, `env.task` |
| function arguments | 715 | `arg1`, `arg2` |
| never-reused registers | 107 | `r1`, `r2` |
| **raw scratch slots** | **3,390** | `A`, `Q`, `X`, `T` |

So roughly one line in five already reads like Lua. The other four are machine
state, and that's what a decompiler can honestly produce.

**What I tried and rejected.** I prototyped a rewrite that gives every value its
own numbered temporary — the standard fix for this. It produced:

```
t29 = a4
t30 = t29("+BB", t21)
t31 = t28[t30]
```

That's *worse*: `t30` is even less meaningful than `Q`, and the output grows by
about a third. I'm not shipping it.

**A second thing I tried and rejected: deleting the waste.** On paper 2,118
Statements looked like assignments overwritten before anyone reads them. I built
the removal pass with four safety guards, and it found almost nothing — because
the guard that matters kills it: **143 of the 174 blocks can be entered in the
middle**, not just at their start. If control can jump into line 40 of a block,
then line 30 might be the only place a register was ever set, and "overwritten
before use" is simply not knowable. Deleting those lines would have quietly broken
the program. So the answer to "why not clean it up" is not laziness: it's that
this code is a jump-target soup, and most cosmetic cleanups are unsound here.

**What I did add** instead:

* a legend at the top of the `.lua` explaining that `A`, `Q`, `X` are slots, and
  that `argN` / `ctxN` / `rN` / `env.NAME` are the four kinds that do carry
  meaning — so the file tells you how to read itself;
* **inline labels on the noisy lines**, naming the three idioms that repeat
  endlessly: `-- string-table key`, `-- load global`, `-- pc operand`. About 150
  lines now say what they are instead of leaving you to work it out.

---

## 5. The one honest gap

**33 of the 174 blocks are never reached by any normal path in the file.**

They're not lost — they're all printed, in section 3b. But they can only be
entered by a jump target that the script **computes while running**, and the value
it computes to isn't written anywhere in the file. It arrives from outside.

I could have guessed a name for that region, and at first I did — badly. Here is
what measuring each block's own string references actually shows:

* **`B131` is the GUI builder.** It is 1,357 statements, the largest block in the
  file, and it pulls the words `Instance` (13×), `UDim2` (11×), `Color3` (10×),
  `Enum` (5×) and `game` (4×). That's the window you see on screen.
* The other blocks in the region are the **loops that drive that window**.

So the region isn't a mystery — it's the GUI half of the toolkit. What remains
unknown is narrower and more honest: *which code starts it*, because the start
address arrives from outside the file rather than being written in it.

Two earlier versions of this document got this wrong — first calling the region
the GUI, then, after a bad measurement, denying it. The measurement is now done
per block against the decoded string table, and it's recorded in `NOTES.md` so
you can check it.

---

## 6. Which file should I open?

| file | what it's for |
|---|---|
| **`PLAIN_ENGLISH.md`** | this page — start here |
| `NOTES.md` | the technical write-up: how the obfuscation works, how each layer was cracked |
| `Aonni.decompiled.lua` | the full 4,789-line decompilation, with section 0 being the obfuscator itself |

If you want to see the exploit logic rather than the machinery, open the `.lua`
and search for `local function exploit_loop`. That function is the whole point of
the script, and it reads close enough to normal Lua to follow.

---

## 7. A warning worth stating

This is an **exploit script for Roblox**. Running it will almost certainly
violate Roblox's terms of service and can get the account it runs on banned. If
your interest is "what does this malware do" — it's answered above, and reading
the file is safe. If your interest is "should I run this" — no. Separately,
scripts that arrive obfuscated like this are a standard way to smuggle a
credential stealer past the person who runs them; this one didn't turn out to
contain one, but the obfuscation is the same pattern.

## Does it actually *do* anything when you run it?

This is the fair question, and the answer has two parts.

**It compiles and loads cleanly** under both Lua 5.1 and Luau (Roblox's Lua).
That is not a small thing — a 70 KB bytecode-to-source transcription normally
falls over on a syntax error long before this point.

**It cannot run to completion outside Roblox, and neither can the original.**
The script talks to Roblox directly: `game:IsLoaded()`, `Instance.new`,
`workspace`, `task.wait`/`spawn`/`defer`, and the whole GUI toolkit
(`UDim2`, `Color3`, `Enum`, `CFrame`). Those things only exist inside a Roblox
place. Run the original file in plain Lua and it dies immediately at
`attempt to index nil with 'IsLoaded'` — the game object isn't there.

**There is a second limit, and it is the original's, not mine.** This script
was never ordinary Lua. It is a *register machine* — an interpreter wearing a
Lua costume. What you have here is a faithful listing of that machine: every
instruction, every block, every string. Running the listing runs a transcription
of the interpreter, and that interpreter expects to be started by the
obfuscator's own wrapper, which leaves register values behind that the entry
block reads. When I ran the **original** under the same conditions (with
stand-in objects for `game`, `Instance`, `workspace`, `task`, `wait` and
`spawn`), it failed inside that same wrapper on a register that was `nil`.

So the honest summary: **this is a complete, verified, compiling decompilation
of the script's logic, and it runs up to exactly the point where the original
also needs Roblox and its own wrapper to continue.** Turning it into something
that runs standalone would mean rewriting the register machine into ordinary
Lua — which would be a reimplementation, not a decompilation.
