# _fresh_final_evidence6 — Depth-1 Final-Evidence Lead #6 (StateTree secondary-slot closure)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence6.md`.
Scratch only under `/tmp` (`st_slots6/`, `tat2_re_tools/ghidra_door/`).
Exactly **ONE** Ghidra headless invocation (heap 8G, `-noanalysis -readOnly`, ok=11 fail=1 of 12 planned).
No `make`, no Godot, no gates. No absolute home paths in repo prose (`/tmp` RE-tool paths allowed;
the Steam exe is cited as `TAT/Binaries/Win64/TAT-Win64-Shipping.exe` — read-only ground truth).
Brief corrections recorded: (a) the 85-entry table spans **35 distinct targets**, not 85;
(b) the never-decompiled set is **12** targets (11 decompiled + 1 NO-function), not "secondary-only" —
7 of the 12 sit in the primary root `0x1480ec3c8` (slots 2,3,5,6,8,9,10); excluding them would
leave the tick question open on the primary table. The one invocation spent the full ≤12 budget
on all 12, closing the table. Tick/evaluate body: **not found in any slot — TERMINAL.**

---

## JOB — decompile unclassified secondary-slot bodies: TERMINAL-tick (slot exhaustion proven)

**Verdict: TERMINAL-tick.** All 35 distinct targets across the five roots
`0x1480ec3c8/8e0/920/950/998` (85 entries) are now classified: **20 decompiled bodies**
(this pass 11 + prior passes 9: `144f5f660`, audio-lock ×3, `144639ca0`, guarded-lookup ×2,
setter, sibling dtor), **2 NO-function** (`0x144640ae0` prior pass, `0x14134f290` this pass),
**7 thunk targets** (byte-decoded `sub rcx,N; jmp` adjusters), **4 lea-copy getters**,
**2 engine stubs**. Partition (entries): decompiled 37 · thunks 17 · getters 6 · stubs 21 ·
NO-function 4 · **total 85 ✓** (machine-checked this pass).
**Zero** is a tick/evaluate body. Tick semantics live in engine `StateTreeModule` bodies /
the two guarded-dispatch jumptables (`0x144639cec`, `0x144c43385`/`0x144c4330d`) — beyond this
hop. StateTree stays shadow-only (PORT_DECISION #442). F08-18/F08-25 tick legs:
**TERMINAL-STILL_UNVERIFIED** (strengthened: exhaustion, not sampling).

### Offline PE dump (live this pass; python PE parse, supplementary — NOT the invocation)

Imagebase `0x140000000`; sections `.text` VA `0x140001000` rawptr `0x600`,
`.rdata` VA `0x146fa2000` rawptr `0x6fa1400`. Full 85-entry dump in scratch
`/tmp/st_slots6/pe_walk.txt` (35 distinct targets). Root `0x1480ec3c8` (fileoff `0x80eb7c8`)
entries 0–16 reproduce `_fresh_final_evidence4.md` exactly; secondary root `0x1480ec8e0`
reproduces evidence3/5 exactly; `920/950/998` are shifted views of the same tail
(`920[8..16]=8e0[16],…`, `950[11..16]=998[2..7]`, etc.). Offline `objdump` classification of
the 12 never-decompiled targets (slices in `/tmp/st_slots6/`): 11 open with real prologues,
1 (`0x14134f290`) has a 19-byte head (`mov rcx,[rcx+0x20]; test rcx,rcx; je +7; mov rax,[rcx];
jmp [rax+0x28]`) then `ret`-pad — a real body Ghidra has no function for (see below).

### Single Ghidra invocation (complete record; spent)

- Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence6_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence6_inv1_stdout.log -postScript FinalEvidence6ST.java > logs/finalevidence6_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
- **Exit status: 0.** Wall clock **0:05.03**, maximum resident **754,624 kbytes** (≪ 8G cap).
- Script stdout: `FinalEvidence6ST done -> …/logs/finalevidence6_inv1.txt ok=11 fail=1`;
  summary `decompOk=11 decompFail=1 distinct=11 budget=12` (1 budget slot unspent — no
  unclassified target remains). Log: `logs/finalevidence6_inv1.txt` (895 lines).
  Script: `FinalEvidence6ST.java` — direct-address decompilation only
  (`getFunctionAt`/`getFunctionContaining` + `DecompInterface` 180s timeout); **no listing API
  used** (the evidence4 bare-`listing` compile failure cannot recur). Modelled on the proven
  `FinalEvidence5ST.java` shape.

### Decompiled this pass (11 OK; verbatim; none is tick)

| # | Address (size) | Slots | Shape (this pass) |
|---|---|---|---|
| 0 | `FUN_1435641c0` (159 B) | `8e0[2]` | Array-append: virtual call `(*ptab+0x38)` then grow (`FUN_140f99390`) and store `param_2` at `param_1[10]+idx*8`. Callees `FUN_140f99390`, `thunk_FUN_14125b8d0`. 25+ DATA xrefs (engine-wide vtable reuse). |
| 1 | `FUN_143576370` (216 B) | `8e0[3]` | Lookup: iterates `plVar3=(*ptab+0x30)()` array, returns first element whose `+0x10` sub-object hash-matches `param_2` (`FUN_143478700` guard), else 0. |
| 2 | `FUN_1420dcde0` (74 B) | `8e0[4]` | Predicate wrapper: `return (*(*param_1+0x18))(param_1,&local) != 0`. |
| 3 | `FUN_1420bfa40` (425 B) | `8e0[5]` | Default-subobject create: `FUN_14134dbd0(… L"NewObject with empty name can't be used to create default subobjects…")` warning path, `FUN_141365880` lookup, virtual dispatch `+0x10/+0x18`, `FUN_143478700` hash guard ×2. Callees incl. `FUN_141349a90`, `FUN_14134dbd0`, `FUN_143478700`, `FUN_141365880`. |
| 4 | `FUN_14358d350` (262 B) | `8e0[7]` | Array-remove: finds hash-matching element, `memmove` compacts array at `param_1+0x50`, decrements count `+0x58`, `FUN_140f99de0` cleanup. |
| 5 | `FUN_141352640` (297 B) | `3c8[2]`, `950[14]`, `998[5]` | Object-init + lock-spin: `FUN_141352170` alloc, sets `+0x2c|=0x10`, stores to `+0x20/+0x10/+0x18`, flag-word packing (`+8`), `FUN_14134d610`/`FUN_141377c00`, then `LOCK()` stripe-acquire loop on `lVar3+8`. |
| 6 | `FUN_141073c60` (11 B) | `3c8[3]`, `950[15]`, `998[6]` | Trivial getter: `*param_2 = *(param_1+0x18); return param_2;` (no callees). |
| 7 | `0x14134f290` | `3c8[5]`, `998[8]` | **NO function** (this pass's sole fail; see below). |
| 8 | `FUN_141351830` (609 B) | `3c8[6]`, `998[9]` | Object-teardown: resolves `+0xc` handle via `DAT_1494a2da0` table, walks `+0x20` chain (`FUN_1413770b0`), `FUN_14135dc80` dispatch (7501 B callee), `~uVar3` invalidation, `LOCK()` flag set, `FUN_141354dd0`/`FUN_141343280×3` cleanup. |
| 9 | `FUN_1413574f0` (159 B) | `3c8[8]`, `998[11]` | Copy-out: `FUN_1413565e0` lookup, `FUN_141363c70` copy to `param_2` via `FUN_1411c58c0`, frees via `FUN_140fffa60`. |
| 10 | `FUN_14119a360` (33 B) | `3c8[9]`, `998[12]` | String getter: `FUN_140fa3b10(param_2, L"No_Detailed_Info_Specified"); return param_2;`. |
| 11 | `FUN_14358a3b0` (54 B) | `3c8[10]`, `998[13]` | Guarded forward: `FUN_14135c8f0()`; if `*(param_1+0x98)!=0 && *(char*)(param_1+0x95)!=3` then `FUN_14333a4f0(*(param_1+0x98),param_1)`. 8 UNCONDITIONAL_CALL xrefs (incl. `0x1435d7429`) + DATA. |

### NO-function (1 this pass)

`0x14134f290` (`3c8[5]`/`998[8]`) — `NO function @14134f290` at exact address and
containing-function fallback. Offline bytes (live): `48 8b 49 20 48 85 c9 74 07 48 8b 01
48 ff 60 28` = `mov rcx,[rcx+0x20]; test rcx,rcx; je +7; mov rax,[rcx]; jmp [rax+0x28]`,
then `b0 01 c3` (`mov al,1; ret`) at `+0x13`. A 19-byte null-guarded virtual-dispatch
forward — classified by inspection; not a tick body (no loop, no phase logic, no state).

### Full 85-slot table (35 distinct; classification complete)

Roots: `3c8=0x1480ec3c8`, `8e0=0x1480ec8e0`, `920=0x1480ec920`, `950=0x1480ec950`, `998=0x1480ec998`.
Bracket = all 85 entries (root[slot] lists). Classes: **D**=decompiled (pass), **T**=thunk
(byte-decoded), **G**=getter (byte-decoded), **S**=stub, **N**=NO-function.

| Target | Class | Entries (85) |
|---|---|---|
| `0x144f5f660` (141 B dtor) | D (ev3) | `3c8[0]` |
| `0x144f6cc60` (34 B ctor-reg) | D (ev2/3) | — (not a slot; ctor slot of registration stub) |
| `0x140f814e0` (`c2 00 00` ret) | S | `3c8[1,7,11,12,13,15,16]`, `920[13,14]`, `950[7,8,13]`, `998[4,10,14,15,16]` (17) |
| `0x140f815e0` (`xor eax,eax; ret`) | S | `3c8[4,14]`, `950[16]`, `998[7]` (4) |
| `0x141352640` | D (ev6 #5) | `3c8[2]`, `950[14]`, `998[5]` |
| `0x141073c60` (11 B copy) | D (ev6 #6) | `3c8[3]`, `950[15]`, `998[6]` |
| `0x14134f290` (19 B fwd) | N (ev6) | `3c8[5]`, `998[8]` |
| `0x141351830` | D (ev6 #8) | `3c8[6]`, `998[9]` |
| `0x1413574f0` | D (ev6 #9) | `3c8[8]`, `998[11]` |
| `0x14119a360` | D (ev6 #10) | `3c8[9]`, `998[12]` |
| `0x14358a3b0` | D (ev6 #11) | `3c8[10]`, `998[13]` |
| `0x144f5d824` (`sub rcx,0x28; jmp dtor`) | T (ev4) | `8e0[0]` |
| `0x1412cdf60` (`lea rcx-0x28/0xe0; ret`) | G (ev4/5) | `8e0[1]` |
| `0x1435641c0` | D (ev6 #0) | `8e0[2]` |
| `0x143576370` | D (ev6 #1) | `8e0[3]` |
| `0x1420dcde0` | D (ev6 #2) | `8e0[4]` |
| `0x1420bfa40` | D (ev6 #3) | `8e0[5]` |
| `0x140fc3040` (`lea rcx+0x50; ret`) | G (ev6 offline) | `8e0[6]` |
| `0x14358d350` | D (ev6 #4) | `8e0[7]` |
| `0x144f5d830` (`sub rcx,0xa8; jmp dtor`) | T (ev4) | `8e0[8]`, `920[0]` |
| `0x1442edee0` (adjust → `0x1412cdf60`) | T (ev4) | `8e0[9]`, `920[1]` |
| `0x14463e690` (audio-lock) | D (ev3) | `8e0[10]`, `920[2]` |
| `0x144632e50` (audio-lock) | D (ev3) | `8e0[11]`, `920[3]` |
| `0x144639480` (audio-lock) | D (ev3) | `8e0[12]`, `920[4]` |
| `0x14463e5e0` (8 B predicate) | T/G (ev4) | `8e0[13]`, `920[5]` |
| `0x144f5d80c` (`sub rcx,0x100; jmp dtor`) | T (ev4) | `8e0[14]`, `920[6]`, `950[0]` |
| `0x144c44d0c` (adjust → `0x1412cdf60`) | T (ev4) | `8e0[15]`, `920[7]`, `950[1]` |
| `0x144639ca0` (guarded dispatch) | D (ev3) | `8e0[16]`, `920[8]`, `950[2]` |
| `0x144c43320` (guarded lookup) | D (ev5) | `920[9]`, `950[3]` |
| `0x144c432a0` (guarded lookup) | D (ev5) | `920[10]`, `950[4]` |
| `0x141fa56f0` (`mov al,0x7f; ret`) | G (ev5) | `920[11]`, `950[5]` |
| `0x144640ae0` (guard stub) | N (ev5) | `920[12]`, `950[6]` |
| `0x144f5d818` (`sub rcx,0x108; jmp dtor`) | T (ev4) | `920[15]`, `950[9]`, `998[0]` |
| `0x144c44d18` (adjust → `0x1412cdf60`) | T (ev5) | `920[16]`, `950[10]`, `998[1]` |
| `0x144c43660` (trivial setter) | D (ev5) | `950[11]`, `998[2]` |
| `0x144f5f3d0` (sibling dtor) | D (ev5) | `950[12]`, `998[3]` |

Arithmetic (machine-checked this pass): decompiled-body entries 37 (20 distinct) + thunk
entries 17 (7 distinct) + getter entries 6 (4 distinct) + stub entries 21 (2 distinct) +
NO-function entries 4 (2 distinct) = **85 entries, 35 distinct targets ✓**.

### Adjudication

**TERMINAL-tick.** No tick/evaluate body exists in any of the 85 slots. The 20 decompiled
bodies are: 2 dtors, 1 ctor-registration, 3 audio-lock helpers, 2 guarded lookups, 1 guarded
dispatcher (`0x144639ca0`, jump slot `+0x10` at `0x144639cec`), 1 trivial setter, 1
default-subobject creator, container append/lookup/remove trio, object init/teardown pair,
copy-out, string getter, predicate wrapper, guarded forward — engine container/object-lifecycle
machinery on sub-objects at `+0x38/+0x48/+0x50/+0x58/+0x98`, never a per-frame StateTree
evaluate. The two NO-function targets are a 19-byte virtual forward and a 3-instruction guard
stub. Remaining tick path: the indirect-jump targets inside `0x144639ca0`/`0x144c43320`/
`0x144c432a0` (engine `StateTreeModule` bodies) — a future authorized pass, not this one.

---

## Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| F08-18 | StateTree tick/trace semantics | **TERMINAL-STILL_UNVERIFIED** (unchanged verdict; slot exhaustion now proven across all 85 entries / 35 distinct — 0 tick bodies) |
| F08-25 | tick leg per brief (values ticket) | **TERMINAL-STILL_UNVERIFIED** (unchanged; no tick-relevant evidence) |

**Counts:** RESOLVED this pass: slot classification **35/35 distinct** (11 bodies decompiled
this pass + 1 NO-function classified offline; 9 prior decompiled + 7 thunks + 4 getters +
2 stubs already classified). TERMINAL: F08-18/F08-25 tick legs (unchanged verdict,
exhaustion-strengthened). Net ticket movement: **+0 closed**; the StateTree slot question is
exhaustively answered — do not re-run slot decompilation.

## Invocation record + counts (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** exactly ONE invocation (cmdline above; exit 0; wall 0:05.03; max-rss 754,624 KB;
  `ok=11 fail=1`, budget 12, 1 unspent). Offline PE/objdump used python+objdump only (no Ghidra).
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence6.md` (this file).
  Scratch (`/tmp` only): `st_slots6/{pe_walk.py,pe_walk.txt,slice_*.bin}`,
  `tat2_re_tools/ghidra_door/{scripts/FinalEvidence6ST.java,logs/finalevidence6_*}`.
  Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** JOB **TERMINAL-tick** (tick body not in any slot; 85-slot table complete).
  04-50 DXIL leg: not in this brief — unchanged **TERMINAL-DXIL-tooling** (evidence5).
