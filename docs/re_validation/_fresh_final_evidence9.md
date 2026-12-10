# _fresh_final_evidence9 — Depth-1 Final-Evidence Lead #8 (UE-aware DXBC reader + StateTree secondary-vtable/string-xref closure)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence9.md`.
Scratch only under `/tmp` (`msky9/`, `st_slots6/` reuse). **ZERO** Ghidra invocations spent this pass
(ceiling was max-one; no candidate survived offline non-tick classification — see TASK 2).
No `make`, no Godot, no gates. No absolute home paths in repo prose (`/tmp` RE-tool paths allowed;
Steam exe cited as `TAT/Binaries/Win64/TAT-Win64-Shipping.exe` — read-only ground truth).
DXC/DXV: `v1.10.2611` (`/tmp/dxil_tools_pkg/dxc/bin/`), oracle re-proven on controls this pass
(full control container → `Validation succeeded.` rc=0; correctly-sliced bare `BC` → rc=0).

**Per-ticket verdicts:** TASK 1 **TERMINAL-DXIL** (11 header-layout constructions × 3 blobs = 33
blob runs + 3 controls = 36 dxv runs ≤ 40, 0 accepted; the full-6-chunk span-rebuilt + MD5
emission specified in the brief is F2 — rejected like the rest; root cause remains the
tail-truncated `BC` streams proven in `_fresh_final_evidence8.md` V1). TASK 2 **TERMINAL-tick**
(secondary-vtable occupants `0x1442eb7e0/720/660` fully disassembled offline = compare/dispatch
twins, no loops; a named `::Tick` string xref was located offline and resolves to lazy FName-init
wrappers, not a tick body; slot table re-verified live 85 entries / 35 distinct).

---

## TASK 1 — UE-aware reader: TERMINAL-DXIL (candidate table complete)

### (a) Entry prefix words [0..64] (live hexdump this pass; guesses flagged)

Signed blobs re-verified byte-identical (`sha256` prefixes `6802d35278314c15` 3297,
`57feb29bcb1fa205` 3299, `1e624939b0f7d04f` 3300 — full hashes match
`_fresh_final_evidence5.md`/`_fresh_final_evidence8.md`). `DXBC` occurs exactly once per blob,
at blob+65; byte 64 = `06` in all three.

| Bytes | 3297 | 3299 | 3300 | Field guess (unproven unless noted) |
|---|---|---|---|---|
| `0..3` | `8c 0a 00 16` | `8c 0a 00 17` | `8c 0a 00 18` | Template `8c 0a 00` + per-entry byte `0x16/0x17/0x18` (=22/23/24, monotonic with entry id — index/version nibble?) |
| `4..7` | `bb 88 16 b9` | `43 88 17 41` | `53 88 18 51` | Per-entry packed word; byte 6 repeats the `0x16/17/18` index byte (bit-packed field, not a hash) |
| `8..11` | `06 00 00 00` | same | same | u32 = 6 — matches the 6 FourCC chunks found in the segment (count? proven-consistent, semantics guessed) |
| `12..15` | `05 00 00 00` | same | same | u32 = 5 constant (version? non-DXIL chunk count?) |
| `16..19` | `00 12 73 00` | `00 13 28 00` | `00 13 b7 00` | Per-entry packed size-ish word (u16@16 = `0x1200/0x1300/0x1300`; byte 18 = `0x73/0x28/0xb7`) |
| `20..23` | `00 03 02 02` | same | same | Constant template |
| `24..27` | `ff ff ff ff` | same | same | Constant template (`-1` sentinel?) |
| `28..63` | identical all three (`08 01 00 01 01 03 01 02 05 00 01 03 07 00 01 04 00 03 8a 0f 8b 14 00 0c e5 88 0a c9 00 01 00 02 02 03 04 04`) | — | — | Shared template (signature/binding descriptors?), no per-entry variance |
| `64` | `06` | `06` | `06` | Constant separator byte before `DXBC` |

### (b) Container location + chunk-table consistency (live this pass)

Container = `blob[65:]` (lengths 5760/5896/6168). FourCC scan finds exactly
`SFI0, ISG1, OSG1, PSV0, HASH, DXIL, BC\xc0\xde` — no other standard FourCCs:

| Chunk | 3297 | 3299 | 3300 | Span (FourCC→next FourCC) |
|---|---|---|---|---|
| `SFI0` | @44 | @44 | @44 | 5 (1 body byte `00`) |
| `ISG1` | @49 | @49 | @49 | 85 / 105 / 86 |
| `OSG1` | @134 | @154 | @135 | 21 / 22 / 22 |
| `PSV0` | @155 | @176 | @157 | 73 / 93 / 93 |
| `HASH` | @228 | @269 | @250 | 22 / 21 / 21 (body starts `14 …`) |
| `DXIL` | @250 | @290 | @271 | 5510 / 5606 / 5897 (to EOF); `BC` at +17/+20/+20 |

Consistency verdict: the table is consistent as a **FourCC scan** (every offset lands on a
FourCC) but **not** as a standard DXBC walk — records carry no size field, offsets are
unaligned (49, 134, …), and `SFI0`'s 5-byte span cannot be a standard record. Header words at
container `+20/+24/+28/+32` (`0x071c5401…`, `0x004c003c`, `0x01780000…`, `0x0001f400…`) are
bit-packed UE fields, refuted as standard fields in `_fresh_final_evidence8.md` (H20).

### (c) Standard emission (the brief's specified construction = F2 below)

Reader emits: standard header `[DXBC][hash16][1][totalSize=segmentLen][numChunks][offsets…]`
with offsets rewritten relative to the new container; every chunk record rewritten as
`[FourCC][u32 size=FourCC-span−8][body]` preserving blob bodies verbatim by span; hash =
MD5(container with hash field zeroed). Control anatomy re-verified live this pass (local DXC
1.10 compile): `[DXBC][hash][1][total][7][60,76,180,240,428,1716,1744]`, chunks
`SFI0(8) ISG1(96) OSG1(52) PSV0(180) STAT(1280) HASH(20) DXIL(1308)`; DXIL payload =
`[0x60][0x147]['DXIL'][0x100][0x10][BCsize]` then `BC\xc0\xde…` (BCsize 1284 this control);
`STAT` embeds a second DXIL copy (blobs have no `STAT`). Two control facts new this pass:
(i) the DXC-stored hash ≠ MD5(hash-zeroed container) on both controls tried (stored
`4faa006c…` vs computed `5156ac8c…` this pass) — DXC's hash input differs from the textbook
recipe, but (ii) **dxv does not verify the hash at all**: control with hash field zeroed →
`Validation succeeded.` rc=0 (K3 below). Hash choice is therefore oracle-irrelevant; the
brief's MD5 emission was still used where stated.

### (d) Bounded oracle loop (36 dxv runs ≤ 40; timeout 30 s each; verbatim errors)

Controls: `K1` full control container → `Validation succeeded.` rc=0 · `K2` bare `BC` sliced
from the main DXIL chunk (1776; not the STAT copy) → `Validation succeeded.` rc=0 ·
`K3` control with zeroed hash → `Validation succeeded.` rc=0.

| # | Construction (×3 entries each) | dxv result (verbatim, all 3 entries) |
|---|---|---|
| F1 | Full-6 span-rebuilt, blob DXIL payload verbatim, `SFI0` size=1 (verbatim 1B body), MD5 | `Validation failed.` |
| F2 | **Brief-specified emission:** full-6 span-rebuilt, blob DXIL verbatim, `SFI0` size=8 zero-padded, MD5 | `Validation failed.` |
| F3 | Full-6, control-24B DXIL header (`BCsize`=present) + blob `BC`, `SFI0` pad8, MD5 | `Invalid bitcode size` |
| F4 | F2 + `BC` word@+4 patched to control `0xc21` | `Validation failed.` |
| F5 | F2 with hash = blob container `cont[4:20]` | `Validation failed.` |
| F6 | F2 with hash = 0 | `Validation failed.` |
| F7 | F2 + 4-align padding between chunk records, MD5 | `Validation failed - error code 0x80070016.` |
| F8 | Minimal 1-chunk DXIL-only container, blob DXIL payload verbatim, MD5 | `Validation failed.` |
| F9 | Header-only rewrite (table inserted, header words patched, chunk sizefields left blob-verbatim), MD5 | `Validation failed - error code 0x80070016.` |
| F10 | F3 with `SFI0` size=1, MD5 | `Invalid bitcode size` |
| F11 | Full-6, control DXIL header + spliced `BC` (control 24B `BC` header + blob suffix from `81 23 91`), MD5 | `Invalid bitcode size` (3297); `Malformed block` (3299/3300) |

Error-class reading: constructions keeping the blob DXIL payload (`F1/F2/F4/F5/F6/F8`) fail at
the DXIL-chunk layer (`Validation failed.`); constructions replacing the payload header
(`F3/F10/F11`) reach the bitcode layer and fail there (`Invalid bitcode size` /
`Malformed block`) — the same split as `_fresh_final_evidence7.md` C3-vs-C4, now reproduced
inside full-6 span-rebuilt containers. Hash variants (`F2/F5/F6`) are indistinguishable,
matching control K3. Per the `_fresh_final_evidence8.md` discriminator (V1: truncating a
*valid* control `BC` tail by 430 B + zero-pad reproduces `0x80004005` exactly, while
size-field lies give distinct errors), no header-layout hypothesis can restore records that
are absent from the entry bytes; the declared-vs-present DXIL shortfalls (+530/+430/+683 B)
stand. Header-layout space is now exhausted including the brief's exact emission.

**(c) HorizonFalloff disassembly: NOT OBTAINED.** No candidate was dxv-accepted, so no
`dxc -dumpbin` disassembly exists; 0 `dx.op.*` ops extracted; no pow/exp2/log2/lerp evidence
quotable.

**TASK 1 verdict: TERMINAL-DXIL** (unchanged ticket). 04-50 DXIL leg remains
**TERMINAL-DXIL-tooling**. Do not re-run wrapping/header sweeps (evidence7 C0–C12 +
evidence8 N/R/V + evidence9 F/K exhaust standard-container, splice, pad, span-rebuild and
hash-variant space against a control-proven oracle). Remaining recovery paths (outside this
brief): UE5.5 cook-side packing/signing spec in the exe, or preload-entry tail recovery.

---

## TASK 2 — StateTree concrete targets: TERMINAL-tick (secondary vtable + `::Tick` xref closed offline)

### Slot table re-verified live (free; python PE walk this pass)

Roots `0x1480ec3c8/8e0/920/950/998` × 17 slots: **TOTAL entries=85 distinct targets=35**
(reproduced live by `pe_walk.py`; identical partition to `_fresh_final_evidence6.md`:
decompiled-body entries 37 + thunk entries 17 + getter entries 6 + stub entries 21 +
NO-function entries 4 = 85 ✓). Brief correction recorded: the distinct non-decompiled set is
**15** (7 thunks + 4 getters + 2 stubs + 2 NO-function), not 22; the completed 85-entry table
in `_fresh_final_evidence6.md` is unchanged and re-verified, so no identity is left open there.
Identities of the non-decompiled classes were already resolved in evidence4/5/6 (thunk
adjusters → dtor `0x144f5f660` / getter `0x1412cdf60`; stubs `0x140f814e0`/`0x140f815e0`;
NO-function forwards `0x14134f290` (19B, `jmp [rax+0x28]`) and `0x144640ae0` guard stub) and
are confirmed by the live byte prefixes this pass (`c20000…`, `32c0c3…`, `488d41d8c3…`,
`488b4920…ff6028`, `4885d20f85c7ce0300c3`).

### Secondary AITask vtable occupants (evidence8 residual — resolved offline this pass)

One-hop vtable `&PTR_LAB_147d3bf08` (installed by registrar `FUN_144681f90`, evidence8),
read offline + fully disassembled (`objdump`, slices in `/tmp/msky9/sec_*.bin`):

| Slot | Occupant | Offline classification (complete byte disassembly) | Tick? |
|---|---|---|---|
| `+0x10` | `0x1442eb7e0` (41 B body) | Pointer-compare predicate: `rax=[rcx+0x38]` vs `rdx`, `sete al`, fallback compare vs `rcx−0x28`, tail-`jmp 0x141376980` (handle resolver, classified ev7/8). No loop. | No |
| `+0x18` | `0x1442eb720` (137 B) | Same compare head, then resolver `0x141376980` and tail `jmp *0x18(%rax)` — dispatch twin of `FUN_144c43320` (evidence8). No loop. | No |
| `+0x20` | `0x1442eb660` (137 B) | Twin with tail `jmp *0x20(%rax)` — dispatch twin of `FUN_144c432a0`. No loop. | No |

(One supporting call inside the twins, `0x141378950`, is a lock/guard check in the same
resolver family; neither twin has a backedge, delta-time use, or state advance.) Primary
vtable `&PTR_FUN_147d3bbe8` slots `+0x10/+0x18/+0x20` remain as mapped in evidence8
(`0x141352640` init, `0x141073c60` getter, `0x140f815e0` stub — all evidence6-classified).

### Named `::Tick` string xref (new this pass; offline `strings` + RIP-relative `lea` scan)

UTF-16 strings scan of `TAT/Binaries/Win64/TAT-Win64-Shipping.exe` finds
`FTATStateTreeTaskWaitForAIResourceUnlocked::Tick` (VA `0x1480ede90`) and `::EnterState`
(VA `0x1480ede20`); ASCII scan finds neither. A regex scan of `.text` for
`lea reg,[rip+disp32]` targeting those VAs finds exactly one xref each:
`0x144f4ba90` (EnterState) and `0x144f4bb50` (Tick). Offline disassembly (slices in
`/tmp/msky9/st_*.bin`, `--adjust-vma=0x144f4b9f8`) shows both sites sit at entry+0x90 of two
adjacent ~120 B functions (`0x144f4ba00`, `0x144f4bac0`) with the identical lazy-init shape:
TLS guard (`cmp [0x1496806a8/6c0],-1`), then
`lea rdx,[0x1480ede20/90]` + `lea rcx,[guard]` + `call 0x140fa3b10` (FName-from-wide-string;
same callee evidence6 recorded for the `L"No_Detailed_Info_Specified"` getter), then a single
`*0x28(%rdx)` dispatch mapped by `cmov` to return 0/1/2. These are lazy FName/descriptor
init wrappers around the task methods — neither contains a per-frame loop, delta-time poll,
or resource-state advance; tick semantics, if any, sit behind the `*0x28` vtable call at
runtime. A third xref (`FTATStateTreeTaskApplyGameplayEffect::EnterState` string →
`lea` at `0x144f553c7`) sits inside that class's ~840 B `EnterState` body — an enter-phase
body, not a tick candidate, recorded for identity completeness only.

**Ghidra decision (recorded): ZERO invocations spent.** Ceiling was max-one; the brief permits
decompilation only of genuinely-new tick candidates not already classified non-tick. Every
candidate this pass — 3 secondary-vtable occupants, 2 `::Tick`/`::EnterState` wrapper
functions, 1 EnterState body — was classified non-tick by complete offline byte disassembly,
so the spend condition never triggered. (Cmdline/wall/exit: none — no invocation exists to
quote; prior passes' records stand in evidence6/7/8.)

**TASK 2 verdict: TERMINAL-tick.** Tick **not FOUND**: no tick/evaluate body exists in any of
the 85 slots, in either AITask vtable, or behind the named `::Tick` string xref (which
resolves to lazy-init wrappers). Tick semantics remain behind runtime instance vtables in
engine `StateTreeModule` bodies — not statically enumerable. StateTree stays shadow-only
(PORT_DECISION #442); **F08-18/F08-25 tick legs remain TERMINAL-STILL_UNVERIFIED** (unchanged
verdict, now with secondary-vtable + string-xref closure). Do not re-run slot decompilation,
jumptable recovery, or secondary-vtable walks on these sites.

---

## Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| 04-50 | DXIL / HorizonFalloff | **TERMINAL-DXIL-tooling** (unchanged; 33 blob oracle runs across 11 header-layout constructions incl. brief-specified span-rebuild+MD5 emission, 0 accepted, 0 ops) |
| F08-18 | StateTree tick/trace semantics | **TERMINAL-STILL_UNVERIFIED** (unchanged; secondary vtable + `::Tick` string xref resolved offline to compare/dispatch twins and lazy-init wrappers) |
| F08-25 | tick leg per brief (values ticket) | **TERMINAL-STILL_UNVERIFIED** (unchanged) |

**Counts:** RESOLVED this pass: 0 tickets closed. Evidence produced: TASK 1 — 65B prefix
field table (live), FourCC-span consistency verdict, control hash-irrelevance proof (K3),
11 constructions × 3 blobs candidate table with verbatim errors; TASK 2 — live 85/35 slot
re-verification, 3 secondary-vtable occupants fully classified offline, `::Tick`/`::EnterState`
string xrefs located and classified offline, brief's "22" corrected to 15 distinct
non-decompiled. Net ticket movement: **+0 closed**; both legs exhaustion-closed from their
remaining named angles (header-layout reconstruction; secondary-vtable/string-xref tick hunt).

## Invocation + extraction records (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **dxv/dxc:** DXC/DXV v1.10.2611; **36 dxv runs total** this pass (K1/K2/K3 controls + F1–F11
  ×3 entries; all `timeout 30`, python subprocess; budget 40). Control compile: trivial PS
  (`sin` body) → 3060 B container, 7 chunks, bare `BC` 1284 B. Candidate files:
  `/tmp/msky9/cand/e{3297,3299,3300}_F*.bin`; results `/tmp/msky9/oracle9_results.txt`.
- **Ghidra:** **0 invocations** (max-one ceiling; spend condition not triggered — all
  candidates classified non-tick offline). Offline PE/python/objdump/strings used for prefix
  dump, slot re-verification, vtable reads, secondary-vtable disassembly, and string-xref scan.
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence9.md` (this file).
  Scratch (`/tmp` only): `msky9/{ctrl/{ctrl.hlsl,ctrl.dxbc,ctrl_bare.bc,ctrl_bare2.bc,
  ctrl_hash0.dxbc}, cand/*, oracle9_results.txt, sec_1442eb*.bin, st_*_xref.bin}`,
  `st_slots6/pe_walk.py` (reused read-only). Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** TASK 1 **TERMINAL-DXIL** (candidate table complete; no dxv acceptance,
  no HorizonFalloff disassembly). TASK 2 **TERMINAL-tick** (completed slot table above; zero
  tick bodies in slots, secondary vtable, or `::Tick` xref wrappers; zero Ghidra spent).
