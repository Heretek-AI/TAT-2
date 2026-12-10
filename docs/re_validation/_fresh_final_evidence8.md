# _fresh_final_evidence8 — Depth-1 Final-Evidence Lead #7 (signed-container reconstruction oracle + StateTree jumptable closure)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence8.md`.
Scratch only under `/tmp` (`msky8/`, `tat2_re_tools/ghidra_door/`).
Exactly **ONE** Ghidra headless invocation (Task 2; heap 8G, `-noanalysis -readOnly`, ok=9 fail=0 of ≤12 budget).
No `make`, no Godot, no gates. No absolute home paths in repo prose (`/tmp` RE-tool paths allowed;
Steam exe cited as `TAT/Binaries/Win64/TAT-Win64-Shipping.exe` — read-only ground truth).
DXC/DXV: `v1.10.2611` (`/tmp/dxil_tools_pkg/dxc/bin/`), oracle proven on controls this pass
(bare DXC `BC` → `Validation succeeded.` rc=0; full control container → rc=0).

**Per-ticket verdicts:** TASK 1 **TERMINAL-DXIL** (53 bounded oracle runs, 0 accepted; root cause
refined from "UE-reshaped" to **tail-truncated `BC` streams + UE chunk framing** — reconstruction
from blob bytes alone is information-theoretically impossible; candidate table below).
TASK 2 **TERMINAL-tick** (three warn sites byte-decoded offline as vtable-slot indirect jumps;
one-hop AITask vtable read offline maps every slot to an evidence6-classified body; 9
decompilations this pass, none is a tick body).

---

## TASK 1 — Proper signed-container reconstruction (oracle loop): TERMINAL-DXIL

### (a) Exact layout determination (live this pass; brief hypotheses tested)

Signed blobs re-verified byte-identical (`sha256` prefixes `6802d35278314c15` 3297,
`57feb29bcb1fa205` 3299, `1e624939b0f7d04f` 3300 — full hashes match `_fresh_final_evidence5.md`).

**Hypothesis H20 (FSHAHash-20 → fields at +24/+28) REFUTED.** Under `magic(4)+hash20(4..23)`:
unknown@+24 = `0x004c003c` (4980796), total@+28 = `0x01780000/0x01c80000/0x01980000`
(24.6M/29.9M/26.7M vs container lengths 5760/5896/6168), num@+32 = `0x1f400/0x22400/0x23400`
(128000/140288/144384). Under standard hash16 (`total@+24, num@+28`) equally garbage.
The `DXBC` string at blob+65 is **not a container header start** — it is UE header data
(`magic`+16B hash+bit-packed fields; `+24` u16 pair `(60,76)` coincidentally equals the control
container's first two chunk offsets). No self-consistent chunk walk exists from `DXBC`.

**Chunk framing (new, live):** UE chunk records carry **no u32 size field** — payload runs
FourCC→next-FourCC. Spans (container-relative): `SFI0@44` (+1B body `00`), `ISG1@49`,
`OSG1@134/154/135`, `PSV0@155/176/157`, `HASH@228/269/250`, `DXIL@250/290/271`.
`HASH` body starts `14 00 …` (evidence7's sizefield `0x14` is payload byte 0).
`DXIL` size-at-`+4` u32 is UE-packed: low16 = `6040/6036/6580`; its payload word
(`DXIL+12` for 3299/3300: `0x5e5/0x66d`; `DXIL+10` u16 `0x5e6` for 3297) equals `low16/4`
exactly (1510/1509/1645) — a word count, like the control payload's `B = BCsize/4+6`.

**Control anatomy (proven oracle, live this pass):** standard container = header
`[DXBC][hash16][1][total][7][offs…]`; chunks `SFI0(8) ISG1(52) OSG1(52) PSV0(140) STAT(1200)
HASH(20) DXIL(1240)`; DXIL payload `[0x60][BCsize/4+6][DXIL][0x100][0x10][BCsize]` then
`BC\xc0\xde…`; chunk size = 24+BCsize. **Key new oracle facts evidence7 missed:**
(a) `dxv` accepts a **bare `BC` stream** (`Validation succeeded.`, rc=0) and
`dxc -dumpbin` disassembles it; (b) `llvm-dis-23` rejects even the control bare BC
(`error: i8 must be 8-bit aligned`) — evidence7's C11/C12 llvm-dis rows were a dead oracle;
(c) control `STAT` chunk embeds a second DXIL copy (payload starts `[0x60][B][DXIL]…BC…`);
blobs contain **no `STAT`** (`find` = −1).

**`BC` wrapper comparison:** control `BC` words `[0xc21][0x123/0x12d][0x20820b][0x2][0x13]`
then bitstream `07 81 23 91…`; blobs share the suffix `81 23 91 41 c8 04 49…` byte-identical
but shifted (−14/−13/−12 B) with packed junk in the header words
(`0x05dd0c21/0xdc000c21/0x64000c21`, `+8` = `0x1320820b/0x20820b05/0x20820b06`).
Crucially, control BC ends with an end-block zero trailer (`…504080000000000`);
**all three blob BC streams end mid-record with no trailer** (`…605101c`, `…7261c`, `…64429`).

### (b) Bounded oracle loop (53 runs ≤ 60; python subprocess, timeout-guarded)

All constructions reuse blob segments verbatim unless stated. Every row rc=1 except controls.
Verbatim first-line errors quoted.

Controls (oracle proof): `V0` ctrl bare BC → `Validation succeeded.` rc=0 ·
`ctrl.dxbc` full → rc=0 · `ctrl_dxilchunk.bin` (chunk slice alone) → `0x80070016` (expected).

| # | Candidate (×3 entries unless noted) | dxv result (verbatim) |
|---|---|---|
| N1 | Bare `BC…EOF` as-is | `Validation failed - error code 0x80004005.` |
| N2 | Ctrl 24B wrapper header + blob suffix-from-`81 23 91` | `0x80004005` |
| N3 | Ctrl 12B wrapper + blob suffix | `0x80004005` |
| N4 | Blob BC, word@+4 patched to `0xc21` | `0x80004005` |
| N5 | Bare BC zero-padded by declared shortfall (530/430/683 B) | `0x80004005` (3297/3300); `Validation failed - unknown error.` (3299) |
| N6 | Minimal container: ctrl 24B DXIL payload header (`BCsize=present`) + blob BC, hash 0 | `Invalid bitcode size` |
| N7 | Minimal container, blob DXIL payload verbatim | `Validation failed.` |
| N8 | N6 with spliced BC (N2) | `Invalid bitcode size` (3297); `Malformed block` (3299/3300) |
| N9 | Full canonical rebuild (blob chunks by FourCC spans + ctrl-hdr DXIL), hash 0 | `Invalid bitcode size` |
| N10 | N9 with blob `cont[4:20]` hash | `Invalid bitcode size` |
| N11 | N6 with MD5-recomputed hash | `Invalid bitcode size` |
| N12 | Spliced BC (N2) zero-padded to declared | `0x80004005` |
| R3 | Bare BC truncated to multiple of 4 | `0x80004005`; 3299 `unknown error` |
| R6 | Blob BC word@+8 patched to ctrl `0x123` | `0x80004005` |
| R1 | Container, `BCsize=declared`, BC zero-padded | `Invalid bitcode size` (3297); `Unused bits in buffer.` (3299); `0x80004005` (3300) |
| V1 | **Control** BC truncated 430 B tail + zero-pad (discriminator) | `0x80004005` — **reproduces blob failure class exactly** |
| V2 | Control BC truncated 430 B (no pad) | `0x80004005` |
| V3 | Control BC truncated 100 B + zero-pad | `error: Module bitcode is invalid.` |
| V4 | Blob 3299 BC + ctrl tail 64 B appended | `0x80004005` |
| V5 | Control container, `BCsize`+430 lie + zero-pad | `Invalid bitcode size` (size-field mismatch class) |
| V6 | Control container, chunk pad 430, `BCsize` correct | `error: Missing part 'Program Input Signature' required by module.` |
| V7 | e3299 container, `B`-field from declared words | `Validation failed.` |

**Discriminator conclusion (the pass's substantive TASK-1 result):** V1–V3 prove that removing
430 B (or even 100 B) from a *valid* BC tail reproduces the blob failure classes
(`0x80004005` / module-invalid), while V5/V6 prove size-field lies produce *distinct* errors
(`Invalid bitcode size` / missing-part). The blob `DXIL` chunk declares 430–683 B more than the
entry holds (6040 vs 5510; 6036 vs 5606; 6580 vs 5897) and the BC streams lack the end-block
trailer — **the `BC` tails are truncated in the archive entries themselves**, not merely
UE-wrapped. Zero-padding/splicing cannot synthesize the missing bitstream records
(N2/N5/N12/R1/V4 all fail). Systematic across all 7 DXIL-bearing signed entries
(declared−present: 3297 +530, 3299 +430, 3300 +683, 3150 +534, 3296 +2198, 3298 +4820,
3147 garbage-packed) — a producer-side property, not slice error (extractions are
CUE4Parse-signed per evidence5).

### (c) HorizonFalloff disassembly: NOT OBTAINED

No candidate was dxv-accepted, so no `dxc -dumpbin` disassembly exists for these PS blobs;
0 `dx.op.*` ops extracted; no pow/exp2/log2/lerp/clamp-on-cbuffer evidence quotable.
**TASK 1 verdict: TERMINAL-DXIL** (unchanged ticket; root cause refined). 04-50 DXIL leg
remains **TERMINAL-DXIL-tooling**. Remaining recovery paths (outside this brief): UE5.5
`FShaderCodeLibrary` cook spec / runtime signing path in the exe, or preload-entry
(`ShaderPreloadEntries=9782`) tail recovery — do not re-run wrapping sweeps (N1–N12/R/V
exhaust the standard-container + splice + pad space against a control-proven oracle).

---

## TASK 2 — StateTree jumptable: TERMINAL-tick (vtable-slot proof + one-hop AITask map)

### Offline PE walk (free, live this pass; python PE parse + raw bytes)

Imagebase `0x140000000`; `.text` VA `0x140001000` raw `0x600`; `.rdata` VA `0x146fa2000`
raw `0x6fa1400`. All three "Could not recover jumptable" sites byte-decode as
**vtable-slot indirect jumps**, not switch tables over kept data:

- `0x144639cec` (in `FUN_144639ca0`): `…48 ff 60 10` = `jmp [rax+0x10]` after
  `mov rcx,[rcx+0x68]; lea rcx,[rcx+0x350]; mov rax,[rcx]` — indirect call through
  instance vtable slot `+0x10`. Zero static targets.
- `0x144c43385` (in `FUN_144c43320`): `48 ff 60 18` = `jmp [rax+0x18]` on `*(lVar1+0xa8)`.
- `0x144c4330d` (in `FUN_144c432a0`): `48 ff 60 20` = `jmp [rax+0x20]` on `*(lVar1+0xa8)`.

**One-hop static resolution (offline, new this pass):** the AITask class registrar
(`FUN_14467d9b0`, decompiled below) installs vtable `&PTR_FUN_147d3bbe8` on AITask
instances (`FUN_144681f90`: `*puVar1 = &PTR_FUN_147d3bbe8`). Reading that vtable offline
maps the dispatch slots to bodies already classified in evidence6's 85-slot table:

| Vtable slot | `PTR_FUN_147d3bbe8` occupant | Evidence6 class |
|---|---|---|
| `+0x10` (dispatch via `144639ca0`) | `0x141352640` | D (ev6 #5, object-init+lock-spin) |
| `+0x18` (dispatch via `144c43320`) | `0x141073c60` | D (ev6 #6, 11B trivial getter) |
| `+0x20` (dispatch via `144c432a0`) | `0x140f815e0` (`xor eax,eax; ret`) | S (engine stub) |

Secondary vtable `&PTR_LAB_147d3bf08` (installed at `puVar1[5]` by the same registrar):
`+0x10=0x1442eb7e0`, `+0x18=0x1442eb720`, `+0x20=0x1442eb660` — unclassified small bodies
in the `1442e…` cluster (GameplayTask family; not decompiled this pass — see budget note).
Every primary-slot target is an already-classified non-tick body. **No tick body FOUND.**

### Single Ghidra invocation (complete record; spent)

- Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence8_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence8_inv1_stdout.log -postScript FinalEvidence8ST.java > logs/finalevidence8_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
- **Exit status: 0.** Wall clock **0:05.00**, maximum resident **798,336 kbytes** (≪ 8G cap).
- Script stdout: `FinalEvidence8ST done -> …/logs/finalevidence8_inv1.txt ok=9 fail=0`
  (495 lines; budget 12, 3 unspent — no further decompilable tick candidate one hop out).
  Script: `FinalEvidence8ST.java` — direct-address decompilation only
  (`getFunctionAt`/`getFunctionContaining` + `DecompInterface` 180 s timeout); **no listing
  API used**. All three warn sites: `xref-to-warnsite (none)`, `xref-from-warnsite (none)`
  (live confirmation of the offline table-free decode).

### Decompiled this pass (9 OK; verbatim shapes; none is tick)

| # | Function (size) | Shape | Tick? |
|---|---|---|---|
| 0 | `FUN_144639ca0` (94 B) | Guarded dispatch: if AITask-guard passes, `(**(code**)(*plVar2+0x10))(plVar2,param_2)` with `plVar2=*(param_2+0x68)+0x350`; warn @`144639cec`. Fallback `FUN_141376980(param_2+0x58)`. 25+ DATA xrefs. | No |
| 1 | `FUN_144c43320` (111 B) | Guarded lookup: hit returns `*(param_2+0x68)`; miss indirect `(**(code**)(*(lVar1+0xa8)+0x18))(…)`; warn @`144c43385`. Xrefs `149add368,147fb80c8,147fb7ae0,1480ec968`. | No |
| 2 | `FUN_144c432a0` (121 B) | Twin: hit returns `*(lVar1+0x2f0)`; miss indirect slot `+0x20`; warn @`144c4330d`. Xrefs `149add35c,147fb80d0,147fb7ae8,1480ec970`. | No |
| 3 | `FUN_14467d9b0` (174 B) | Lazy AITask descriptor accessor: registers `L"/Script/AIModule"`, `L"AITask"` via `FUN_1412243b0(…,0x70,8,0x10000005,…,FUN_144681f90,…,FUN_1442e9b90,FUN_141199490)`. | No |
| 4 | `FUN_141376980` (80 B) | Handle resolver vs `DAT_1494a2da0` table (stride `0x18`, serial, mask `0x10200000`). 25+ CALL xrefs. | No |
| 5 | `FUN_144681f90` (64 B) | AITask registrar callback: installs `&PTR_FUN_147d3bbe8` + `&PTR_LAB_147d3bf08`, zeroes `+0xd`. Callees `FUN_1442ea0b0`. | No |
| 6 | `FUN_1442e9b90` (167 B) | GameplayTask descriptor accessor (`L"/Script/GameplayTasks"`, `L"GameplayTask"`, size `0x68`). | No |
| 7 | `FUN_141199490` (167 B) | `UObject` descriptor accessor (`L"/Script/CoreUObject"`, `L"Object"`, size `0x28`). | No |
| 8 | `FUN_1412243b0` (666 B) | Generic class-descriptor registrar (alloc `0x200`/8, vtable `&PTR_FUN_147042ba8`, SRW locks) — its own tail warns `Could not recover jumptable at 0x141224647` (`(*UNRECOVERED_JUMPTABLE)()`), same vtable-indirect pattern; 7 callees, none tick-shaped. | No |

**TASK 2 verdict: TERMINAL-tick.** The three warn sites are vtable-slot indirect jumps with
zero static targets; the one-hop AITask vtable (`PTR_FUN_147d3bbe8`) resolves slots
`+0x10/+0x18/+0x20` to evidence6-classified non-tick bodies (`141352640` init,
`141073c60` getter, `140f815e0` stub). Tick/evaluate semantics, if any, live behind
runtime instance vtables in engine `StateTreeModule` bodies — not statically enumerable.
StateTree stays shadow-only (PORT_DECISION #442); **F08-18/F08-25 tick legs remain
TERMINAL-STILL_UNVERIFIED** (unchanged verdict, now with vtable-level closure).
Residual (recorded, not pursued): secondary-vtable occupants `0x1442eb7e0/720/660` —
adjacent GameplayTask-cluster bodies; decompiling them requires a future authorized pass.
Do not re-run slot/jumptable decompilation on these sites.

---

## Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| 04-50 | DXIL / HorizonFalloff | **TERMINAL-DXIL-tooling** (unchanged; 53-run bounded oracle exhausted; root cause refined to tail-truncated BC + UE framing; 0 ops) |
| F08-18 | StateTree tick/trace semantics | **TERMINAL-STILL_UNVERIFIED** (unchanged; warn sites proven vtable-slots, one-hop vtable mapped to classified non-tick bodies) |
| F08-25 | tick leg per brief (values ticket) | **TERMINAL-STILL_UNVERIFIED** (unchanged) |

**Counts:** RESOLVED this pass: 0 tickets closed. Evidence produced: TASK 1 — layout
refutation (H20 dead), UE chunk-framing + word-count sizefield decode, control-oracle
corrections (bare-BC acceptance; llvm-dis dead oracle), 53 bounded runs (36 N-series +
9 R-series + 8 V-series incl. 3 controls), truncation discriminator (V1 reproduces blob
failure class on valid control bytes); TASK 2 — offline PE byte-decode of all 3 warn sites,
offline AITask vtable read (3 slots → classified bodies), 9/9 decompilations (3 dispatchers
+ 2 getters + 3 registrars + generic registrar), 3 warn sites re-confirmed xref-free.
Net ticket movement: **+0 closed**; both legs exhaustion-closed from their remaining angles.

## Invocation + extraction records (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **dxv/dxc:** DXC v1.10.2611; 53 runs total (all `timeout 30`, python subprocess);
  0 debug/release disassembly outputs for blobs; control dump
  `/tmp/msky8/ctrl_bare_dump.txt` (SV_Position→SV_Target trivial PS, oracle sanity only).
  Candidate files: `/tmp/msky8/cand/e{3297,3299,3300}_*.bin`, `V*.bin`.
- **Ghidra:** exactly ONE invocation (cmdline above; exit 0; wall 0:05.00; max-rss 798,336 KB;
  `ok=9 fail=0`, budget 12, 3 unspent). Offline PE/python used for layout + vtable reads (no Ghidra).
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence8.md` (this file).
  Scratch (`/tmp` only): `msky8/{oracle.py,oracle_log.txt,oracle_results.txt,ctrl_bare.bc,
  ctrl_dxilchunk.bin,cand/*}`, `tat2_re_tools/ghidra_door/{scripts/FinalEvidence8ST.java,
  logs/finalevidence8_*}`. Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** TASK 1 **TERMINAL-DXIL** (candidate table complete; no dxv acceptance,
  no HorizonFalloff disassembly). TASK 2 **TERMINAL-tick** (slot/call table above; zero static
  jumptable targets at all three warn sites; one-hop vtable fully classified).
