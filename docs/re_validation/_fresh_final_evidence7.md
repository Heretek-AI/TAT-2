# _fresh_final_evidence7 — Depth-1 Final-Evidence Lead #6 (signed DXIL reader + StateTree jump resolution)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence7.md`.
Scratch only under `/tmp` (`msky7/`, `tat2_re_tools/ghidra_door/`).
Exactly **ONE** Ghidra headless invocation (heap 8G, `-noanalysis -readOnly`). No `make`, no Godot, no gates.
No absolute home paths in repo prose (`/tmp` RE-tool paths allowed; Steam exe cited as
`TAT/Binaries/Win64/TAT-Win64-Shipping.exe` — read-only ground truth).

**Per-ticket verdicts:** TASK 1 **TERMINAL-DXIL** (UE-reshaped container; no dxv-acceptable
reconstruction found in bounded search — candidate table below). TASK 2 **TERMINAL-tick**
(the three "jumptables" are vtable-slot indirect calls; no static target table exists to
resolve; the one-hop callees are the `AITask` class accessor + handle resolver, neither a
tick body). Tick semantics remain engine `StateTreeModule` bodies reached only through
instance vtables — StateTree stays shadow-only (PORT_DECISION #442).

---

## TASK 1 — UE-aware signed DXIL reader: TERMINAL-DXIL (candidate table complete)

### (a) Entry layout derived from archive source + 65B prefix dump

`FShaderCodeArchive` (v2 / pak path): after the `FSerializedShaderArchive` descriptor block,
`ShaderCode[i] = Ar.ReadBytes(ShaderEntries[i].Size)` sequentially (`FShaderCodeArchive.cs:34-41`).
`FShaderCodeEntry` (packed, `FSerializedShaderArchive.cs:54-60`): `Offset u64, Size u32,
UncompressedSize u32, Frequency u8` (17 B). The three blobs are already-extracted
`ShaderCode[i]` payloads, so the descriptor is not re-read here; the 65B prefix is the
per-entry in-blob header UE prepends before the DXBC container.

65B prefix (live hexdump this pass; shared template + per-entry fields at blob `0..7` and
`16..19`; blob `8..15` = `06 00 00 00 05 00 00 00`, `20..23` = `00 03 02 02`, `24..27` = `ff ff ff ff`,
`28..63` identical across all three):

| Blob | Size | bytes 0..7 | bytes 16..19 | Pre-DXBC verdict |
|---|---|---|---|---|
| `entry3297.bin` | 5825 | `8c 0a 00 16 bb 88 16 b9` | `00 12 73 00` | Template A |
| `entry3299.bin` | 5961 | `8c 0a 00 17 43 88 17 41` | `00 13 28 00` | Template A |
| `entry3300.bin` | 6233 | `8c 0a 00 18 53 88 18 51` | `00 13 b7 00` | Template A |

Byte 64 = `06`; `DXBC` at blob offset 65 is the only occurrence in each blob (verified
`find` scan). Container-relative chunk FourCCs (live this pass):
`SFI0@44` (+0 there is a single `00` byte, then `ISG1@49`; `OSG1`, `PSV0`, `HASH`, `DXIL`
follow) — i.e. the UE container's chunk records are **not** standard
`[FourCC][u32 size][data]` records: `SFI0` is followed by 1 byte, and every subsequent
`[+4]` u32 size field is garbage as a standard size (e.g. entry3297 `HASH` sizefield
`0x7f23be24`, `DXIL` sizefield `0x00661798`). The brief's "overlapping FourCC strings =
header data, not chunk starts" is therefore **confirmed**: UE5.5 reshapes the container
header/chunk framing before the DXIL payload; only the `BC\xc0\xde` bitcode stream inside
the `DXIL` chunk is byte-identical to a standard DXC-produced stream's tail.

Container header fields (container-relative, blob+65): `+4..19` = 16B hash (per-entry),
`+20` = bit-packed (`0x071c5401 / 0x071cd001 / 0x071ef401` — NOT the standard unknown=1),
`+24` = `0x004c003c` (both u16 halves `60,76` constant across entries = control offsets
[0],[1] coincidence or UE template constants), `+28` = `0x01780000 / 0x01c80000 / 0x01980000`
(bit-packed, high byte `01`), `+32` = `0x0001f400 / 0x00022400 / 0x00023400`,
`+36` = `0x480 / 0x500 / 0x504` (small, monotonic with blob size).

### Control baseline (live this pass; validates the oracle + the standard layout)

Compiled locally with DXC v1.10 (`/tmp/dxil_tools_pkg/dxc/bin/dxc`, `1.10(5607-b6a4228f)`):
trivial PS, TEXCOORD PS, and a larger PS. All three `dxv` **"Validation succeeded"**.
Standard container (confirmed on all three controls): `FourCC(4) Hash(16) Unknown@20=1
TotalSize@24=fileLength NumChunks@28 Offsets[]@32…`; DXIL chunk payload header (24 B,
identical shape on all controls): `[u32 0x60][u32 BCsize/4+6]['DXIL'][u32 0x100][u32 0x10]
[u32 BCsize]` then `BC\xc0\xde…`, chunk size = 24+BCsize (tail pad 0). DXIL chunk is the
**last** chunk; the chunk before it is `HASH` (size 20). `dxc -dumpbin` disassembles a
valid container (input signature `SV_Position`, output `SV_Target`, hash printed);
`dxc -Fc <file>` with a `-T ps_6_0 -E main` target instead parses the container as HLSL
source and errors — disassembly of a container requires `-dumpbin`, not `-Fc`.

### (b) Bounded candidate search (dxv as oracle; every candidate tried on all 3 blobs)

Prior-pass `.signed.dxbc` files dissected first (live): `DXBC + 16B hash` (different hash
bytes than the blob — a re-hash), then `u32@20 = fileLength (5533/5626/5917)`, `u32@24 = 1`,
`u32@28 = 32`, `DXIL@32`, sizefield = `fileLength-40`, `BC@40`. I.e. the prior attempt
wrote the three header u32s **permuted** (`[len][1][32]` instead of standard `[1][len][cnt=1]`
with offset table) and wrapped the bare `BC` payload with **no** 24 B DXIL-chunk header.
Confirmed: prior `.signed.dxbc` `BC` payload is byte-identical to the blob's `BC…end`
(`equal=True`, 0 diffs, all three entries) — so the payload extraction was correct; only
the wrapping was wrong. All candidates below reuse the blob's own hash (`cont[4:20]`)
unless stated. Verbatim errors quoted; every row is `rc=1` except the control.

| # | Candidate (per entry ×3) | dxv result (verbatim, all 3 entries) |
|---|---|---|
| C0 | Prior `.signed.dxbc` as-is | `Validation failed - error code 0x80070016.` |
| C1 | Blob slice `[65:]` as-is | `Validation failed - error code 0x80070016.` |
| C2 | Raw `.bin` whole file | `Validation failed - error code 0x80070016.` |
| C3 | Bare `BC…end` payload | `Validation failed - error code 0x80004005.` / `error: Invalid bitcode size` |
| C4 | Standard outer header `[1][total][1][off=32]` + `DXIL` chunk wrapping bare BC | `Validation failed - error code 0x80070016.` |
| C5 | C4 + control 24 B DXIL header (ctrl fields verbatim, BCsize patched) | `Validation failed - error code 0x80070016.` |
| C6 | C4 + 24 B header with `B = BCsize/4+6` (control-derived) | `Validation failed - error code 0x80070016.` |
| C7 | C6 + pad DXIL chunk to multiple of 4 | `Validation failed - error code 0x80070016.` |
| C8 | C4 with UE gap bytes preserved before BC (gap 9 B / 12 B / 12 B per entry) | `Validation failed - error code 0x80070016.` |
| C9 | Blob's own `DXIL…end` chunk verbatim inside standard outer header | `Validation failed - error code 0x80070016.` |
| C10 | 24 B header with `B=0`, and with `B=BCsize` | `Validation failed - error code 0x80070016.` (both) |
| C11 | Bare BC with wrapper size `u32@+4` patched to `len` and to `len-8` → `llvm-dis-23` | `error: Invalid bitcode signature` (both patches, all entries) |
| C12 | `llvm-dis-23` on C4/C5/C8/C9 candidates | `error: Invalid bitcode signature` (all) |

Key structural findings that explain the uniform `0x80070016` (E_INVALIDARG-class,
malformed-container) rejection:

1. **The blob `BC` wrapper size field is itself UE-reshaped.** Control `BC` streams have
   `u32@+4 = 0xc21` (sane small value). Blob streams: entry3297 `0x05dd0c21`,
   entry3299 `0x0dc000c21`, entry3300 `0x064000c21` — low bits constant `0xc21`, high bytes
   vary per entry. The size is bit-packed together with other fields, exactly like the
   container header at `+20/+28`. Patching it to the plain length (C11) does not restore
   `llvm-dis-23` acceptance (`Invalid bitcode signature` is a *signature* failure, i.e.
   the validator never gets past the bitcode magic/wrapper check — the reshaping is in
   the wrapper header, not merely the size value).
2. **UE DXIL-chunk subheaders are non-standard and entry-dependent.** Bytes between the
   `DXIL` FourCC(+sizefield) and `BC`: entry3297 9 B `0000e6050000108017` (BC at payload+9,
   odd alignment — the `DXIL` chunk record itself is not 4-aligned), entry3299 12 B
   `66000000e505000006017c17`, entry3300 12 B `660000006d06000006019c19`. No arrangement
   of these bytes into the control 24 B header (C5–C10) is accepted. Note `0x66` (=102)
   appears in both the sizefield-adjacent u16 and the gap of 3299/3300 — consistent with
   packed fields, not a size.
3. The remaining pre-`DXIL` chunks (`SFI0/ISG1/OSG1/PSV0/HASH`) follow UE framing
   (`SFI0` + 1 B), so even a byte-repaired outer header (C9) is rejected: dxv parses the
   *whole* container chunk table, and a 1-chunk outer header around a UE-framed chunk
   body still fails the DXIL-chunk internal validation.

**(c) HorizonFalloff disassembly: NOT OBTAINED.** No candidate was dxv-accepted, so no
`dxc -dumpbin` disassembly exists for these three PS blobs this pass, and no
`pow/lerp/mul`-on-cbuffer-field HorizonFalloff evidence can be quoted. The `SV_Position`
input / `SV_Target` + `TEXCOORD10_centroid1`, `PRIMITIVE_ID`, `SV_PositionIsFrontFace`
signature strings visible in the `ISG1/OSG1` bytes confirm these are pixel shaders whose
signature chunks agree with a PS receiving front-face/primitive-id — but signature
strings are not HorizonFalloff usage evidence and are not claimed as such.

**TASK 1 verdict: TERMINAL-DXIL.** The signed-DXIL payloads are UE5.5-reshaped at three
independent layers (65 B entry prefix, bit-packed container header, bit-packed `BC`
wrapper + non-aligned DXIL subheader). Recovering the original DXC header values requires
the UE5.5 `FShaderCodeLibrary`/`FRHIShaderLibrary` cook-side packing spec (or the runtime
signing path in the exe) — outside this pass's bounded oracle search. Do not re-run
truncation/length sweeps: C0–C12 exhaust the standard-container reconstruction space
against dxv (C3's `0x80004005 Invalid bitcode size` vs C4+ `0x80070016` split proves the
failure moves from bitcode-size to container-shape as wrapping improves, i.e. the payload
is intact but the *canonical* header bytes are not derivable from the blob alone by
length patching). 04-50 DXIL leg remains **TERMINAL-DXIL-tooling** (unchanged).

---

## TASK 2 — StateTree indirect jumps: TERMINAL-tick (no jumptable exists; slot/call table below)

### Single Ghidra invocation (complete record; spent)

- Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence7_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence7_inv1_stdout.log -postScript FinalEvidence7ST.java > logs/finalevidence7_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
- **Exit status: 0.** Wall clock **0:05.13**, maximum resident **715,468 kbytes** (≪ 8G cap).
- Script stdout: `FinalEvidence7ST done -> …/logs/finalevidence7_inv1.txt ok=5 fail=0`
  (253 lines; budget 12, 7 unspent — no further decompilable target exists one hop out,
  see below). Script: `FinalEvidence7ST.java` — direct-address decompilation only
  (`getFunctionAt`/`getFunctionContaining` + `DecompInterface` 180 s timeout); **no listing
  API used**. Modelled on the proven `FinalEvidence6ST.java` shape.
- **This is the pass's only Ghidra invocation** (Task 1 used dxv/dxc/llvm-dis-23 only;
  slot walks in evidence3/5/6 were prior passes', not repeated here).

### What the three warnings actually are (live decompilation this pass, verbatim-identical to ev3/ev5)

All three "Could not recover jumptable" sites are **vtable-slot indirect calls through an
instance pointer**, not switch jumptables over a constant table. There are no kept-data
target addresses to read: `xref-to-warnsite (none)` and `xref-from-warnsite (none)` at all
three sites (live this pass). The call target is whatever function pointer the object's
vtable holds in that slot at runtime.

| Dispatcher | Warn site | Indirect call (verbatim shape) | Object expression |
|---|---|---|---|
| `FUN_144639ca0` (94 B) | `0x144639cec` | `(**(code **)(*plVar2 + 0x10))(plVar2,param_2)` | `plVar2 = *(param_2+0x68) + 0x350` |
| `FUN_144c43320` (111 B) | `0x144c43385` | `(**(code **)(*(lVar1+0xa8) + 0x18))((lVar1+0xa8),param_2)` | `lVar1 = FUN_141376980(param_2+0x58)` |
| `FUN_144c432a0` (121 B) | `0x144c4330d` | `(**(code **)(*(lVar1+0xa8) + 0x20))((lVar1+0xa8),param_2)` | `lVar1 = FUN_141376980(param_2+0x58)` |

Guard (all three, identical): `FUN_14467d9b0()` returns context `lVar1`; dispatch proceeds
only if `*(lVar1+0x38) <= *(int*)(*(param_2+0x10)+0x38)` **and** the indexed table entry
equals `lVar1+0x30` (i.e. the instance's class matches the `AITask` descriptor). Fallback
paths return `*(param_2+0x68)`, `*(lVar1+0x2f0)`, or 0 — plain field reads, no tick.

### One-hop callees decompiled this pass (neither is a tick body)

| # | Function (size) | Body (this pass) | Tick? |
|---|---|---|---|
| 3 | `FUN_14467d9b0` (174 B) | Lazy class-descriptor accessor: if `DAT_14965ac80==0`, registers `L"/Script/AIModule"`, `L"AITask"` via `FUN_1412243b0(…, 0x70, 8, 0x10000005, …, FUN_144681f90, …, FUN_1442e9b90, FUN_141199490)`, returns `DAT_14965ac80`. The guard context is the **AITask class descriptor**, not a StateTree instance. | No |
| 4 | `FUN_141376980` (80 B) | Handle resolver: validates the packed handle at `param_1` against `DAT_1494a2da0` table (index `uVar2>>0x10`, stride `0x18`, serial check `*(puVar1+2)==param_1[1]`, flag mask `0x10200000`), returns `*puVar1` object or 0. Used engine-wide (25+ call sites, truncated). | No |

### Slot/call table (the brief's requested deliverable, corrected)

There is no jumptable slot table to dump. The complete static truth is:

- `0x144639cec`: **not a jumptable**. Instruction is the slot-`+0x10` indirect call above;
  target = runtime vtable of `*(param_2+0x68)+0x350`. Zero static targets.
- `0x144c43385`: slot-`+0x18` indirect call on resolved object `+0xa8`. Zero static targets.
- `0x144c4330d`: slot-`+0x20` indirect call on resolved object `+0xa8`. Zero static targets.
- The vtable *homes* of the three dispatchers themselves (where the dispatchers sit as
  slot occupants) were enumerated in evidence6's 85-slot table (35 distinct targets, all
  classified, zero tick bodies) and are unchanged; this pass adds the callees above and
  the `xref-to` enumerations (`144639ca0`: 25+ DATA xrefs truncated; `144c43320`:
  `149add368, 147fb80c8, 147fb7ae0, 1480ec968`; `144c432a0`: `149add35c, 147fb80d0,
  147fb7ae8, 1480ec970`) — all reproduced live this pass.

**TASK 2 verdict: TERMINAL-tick.** Tick/evaluate bodies, if reachable from these
dispatchers at all, sit behind instance vtables (`+0x10/+0x18/+0x20` on `AITask`-guarded
objects) and are not statically enumerable from the exe's kept data — there is no table
to read. Combined with evidence6's exhaustive 85-slot classification (0 tick bodies),
the StateTree tick question is closed from the static side: **F08-18 / F08-25 tick legs
remain TERMINAL-STILL_UNVERIFIED** (unchanged verdict). Further progress would require
runtime vtable tracing (live instrumentation), not another decompile pass. Do not re-run
slot decompilation or jumptable recovery on these three sites.

---

## Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| 04-50 | DXIL / HorizonFalloff | **TERMINAL-DXIL-tooling** (unchanged; C0–C12 bounded search exhausted, no dxv-accepted container, no disassembly) |
| F08-18 | StateTree tick/trace semantics | **TERMINAL-STILL_UNVERIFIED** (unchanged; jump sites proven to be vtable-slot calls with zero static targets) |
| F08-25 | tick leg per brief (values ticket) | **TERMINAL-STILL_UNVERIFIED** (unchanged) |

**Counts:** RESOLVED this pass: 0 tickets closed. Evidence produced: TASK 1 — 13 candidate
classes × 3 blobs = 39 dxv/llvm runs (all reject, 3 distinct verbatim errors quoted) +
3 control containers validated (`Validation succeeded`) proving the oracle; TASK 2 — 5/5
decompilations (3 dispatchers re-confirmed + 2 one-hop callees first decompilation in this
series: `FUN_14467d9b0`, `FUN_141376980`), 3 warn sites proven table-free. Net ticket
movement: **+0 closed**; both legs are now exhaustion-closed statically — do not re-dispatch
DXIL wrapping sweeps or StateTree slot/jumptable decompilation.

## Invocation record + counts (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** exactly ONE invocation (cmdline above; exit 0; wall 0:05.13; max-rss 715,468 KB;
  `ok=5 fail=0`, budget 12, 7 unspent). Task 1 tooling: DXC/dxv v1.10 + `llvm-dis-23`
  (control compile ×3, candidate runs ×~39, all bounded `timeout 30–60`).
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence7.md` (this file).
  Scratch (`/tmp` only): `msky7/{ctrl*.{hlsl,dxbc},big.{hlsl,dxbc},cand/e{3297,3299,3300}_*}`,
  `tat2_re_tools/ghidra_door/{scripts/FinalEvidence7ST.java,logs/finalevidence7_*}`.
  Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** TASK 1 **TERMINAL-DXIL** (candidate table C0–C12; no dxv acceptance,
  no HorizonFalloff disassembly). TASK 2 **TERMINAL-tick** (slot/call table above; zero static
  targets at all three warn sites).
