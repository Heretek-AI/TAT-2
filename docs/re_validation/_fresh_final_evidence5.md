# _fresh_final_evidence5 — Depth-1 Final-Evidence Lead #5 (CUE4Parse-signed M_Sky extraction · StateTree slot closure · KF remainder)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence5.md`.
Scratch only under `/tmp` (`msky_harness/`, `msky_signed/`, `st_slots/`, `tat2_re_tools/ghidra_door/`).
Exactly **ONE** Ghidra headless invocation (Task 2; heap 8G, `-noanalysis -readOnly`, ok=4 fail=1 of 5 planned).
No `make`, no Godot, no gates. No absolute home paths in repo prose (`/tmp` RE-tool paths allowed;
the Steam exe is cited as `TAT/Binaries/Win64/TAT-Win64-Shipping.exe` — read-only ground truth).

---

## TASK 1 — CUE4Parse-signed extraction: TERMINAL-CUE4Parse⁺dxv (extraction RESOLVED byte-exact; semantics TERMINAL)

**Verdict: TERMINAL with RESOLVED extraction.** The brief's framing is corrected on two points
(with live evidence): (1) the archive is **IoStore-v1-refuted** — version word is 2, the reader
path is `FSerializedShaderArchive` (pak storage), not `FIoStoreShaderCodeArchive`; (2) the
library's own `FShaderCodeArchive` v2 code-read is **sequential-order-buggy** — signed extraction
requires seeking by `Offset` (below). After the signed-correct extraction, `dxv` + `dxc -dumpbin`
still refuse every PS payload: `HorizonFalloff` usage (pow vs mul vs lerp) remains undecidable
(**0 ops obtained**). 04-50 stays **TERMINAL-DXIL-tooling**; payload leg strengthened to
CUE4Parse-signed byte-exact + sha256-verified.

### Archive identity (live, brief correction)

- Archive: `ShaderArchive-TAT_Chunk0-PCD3D_SM6-PCD3D_SM6.ushaderbytecode`, 128,269,275 B.
  First bytes: `02 00 00 00 41 03 00 00 …` → version `2` (u32@0), map-hash count `833` (u32@4).
  Per `FShaderCodeArchive.cs:20-25`, version 2 = normal pak storage (IoStore is version 1);
  version 1 on UE5.x would take the `FIoStoreShaderCodeArchive` path. **This archive never
  touches that reader.** `FIoStoreShaderCodeArchive.cs` (hashes → group hashes → entries →
  group entries → indices, group-chunk decompression) is inapplicable here — recorded so no
  future pass re-derives it. The applicable chain is `FShaderCodeArchive` → `FSerializedShaderArchive`
  (`FSerializedShaderArchive.cs:27-41`): ShaderMapHashes → ShaderHashes → ShaderMapEntries →
  ShaderEntries → PreloadEntries → ShaderIndices, then code bytes.
- Reader class instantiated (harness stdout verbatim):
  `SerializedShadersType=CUE4Parse.UE4.Shaders.FSerializedShaderArchive`,
  `ShaderMapHashes=833 ShaderHashes=12922 ShaderMapEntries=833 ShaderEntries=12922 PreloadEntries=9782 ShaderIndices=32760`.

### Harness (minimal C#, `/tmp` only)

- Project: `/tmp/msky_harness/msky_harness.csproj` — initially a direct `CUE4Parse.dll`
  reference (`/tmp/tat2_re_tools/CUE4Parse/CUE4Parse/bin/Release/net10.0/CUE4Parse.dll`);
  first run failed `System.IO.FileNotFoundException: Could not load file or assembly
  'OffiUtils, Version=3.2.0.0'` (RUN_EXIT:134, wall 0:00.21) because the Release bin dir ships
  no dependency DLLs. Fixed by `ProjectReference` to the CUE4Parse project (deps restored,
  build 0 warnings/errors). Runtime: `/usr/bin/dotnet` SDK 10.0.115, `EGame.GAME_UE5_5`.
- Build/run records: build rc=0 (`Time Elapsed 00:00:01.86` then `00:00:01.40` after seek fix);
  signed run rc=0, wall **0:00.10**, max-rss **161,168 KB**. Harness opens the archive via
  `FStreamArchive` + `new FShaderCodeArchive(ar)` (the library's own reader, UE5_5 versions),
  locates the M_Sky slot by hashing through the library, then reads each wanted entry.

### Sequential-read bug (signed finding; why run 1 ≠ run 2)

`FShaderCodeArchive.cs:38-41` (v2 path):
```csharp
ShaderCode = new byte[shaders.ShaderEntries.Length][];
for (var i = 0; i < shaders.ShaderEntries.Length; i++)
    ShaderCode[i] = Ar.ReadBytes((int) shaders.ShaderEntries[i].Size);
```
Code blocks are physically stored in `Offset` order; sequential index-order reads therefore
return the wrong bytes for almost every entry. Run 1 (`ShaderCode[idx]` verbatim) produced
garbage heads (e.g. 3297 `c7f0228e…`, no `DXBC`/`SFI0` anywhere in the blob). Run 2 seeks the
same library `FArchive` to `codeStart + entry.Offset` (`codeStart=795682`, computed as
`ar.Position − ΣSize` after the library TOC parse) and `ReadBytes(Size)`. Result: **all 8
payloads byte-identical to the prior python slices** (`identical_to_python_slice= True` ×8),
SHA-256 prefixes matching `MANIFEST.txt` exactly (`6802d35278314c15` 3297, `57feb29bcb1fa205`
3299, `1e624939b0f7d04f` 3300, …). The python extraction is thus retroactively CUE4Parse-signed;
the bug is in CUE4Parse's v2 convenience array, not in the archive or prior slices.

### Signed extraction table (verbatim stdout, run 2)

| Entry | Freq | Offset (rel codeStart) | FileOff | Size | Uncomp | First16 hex | sha256[:16] |
|---|---|---|---|---|---|---|---|
| 3296 | 5 CS | 35113057 | 35908739 | 13450 | 16742 | `8C0A0034848834823A0000000C000000` | `d3d65d0879fe1c9e` |
| 3147 | 0 VS | 5102705 | 5898387 | 5997 | 7940 | `8C0A0017678817650E0000000A000000` | `10c2c4a70b8f73cd` |
| 934 | 0 VS | 1491901 | 2287583 | 8016 | 11348 | `8C0A001F4A881F483C0000000E000000` | `58493648a9982fc4` |
| 3297 | 3 PS | 35126507 | 35922189 | 5825 | 7539 | `8C0A0016BB8816B90600000005000000` | `6802d35278314c15` |
| 3298 | 5 CS | 35132332 | 35928014 | 18200 | 24167 | `8C0A0047128847103A0000000F000000` | `b3e6c76c94a2d7e6` |
| 3150 | 0 VS | 5108702 | 5904384 | 5627 | 7340 | `8C0A0015F58815F30E0000000A000000` | `a6e45592f9457a58` |
| 3299 | 3 PS | 35150532 | 35946214 | 5961 | 7663 | `8C0A0017438817410600000005000000` | `57feb29bcb1fa205` |
| 3300 | 3 PS | 35156493 | 35952175 | 6233 | 8211 | `8C0A0018538818510600000005000000` | `1e624939b0f7d04f` |

`hashMatch slot=173 hash=81842FD7F3ADC9203071C2716FF5E0B470A6E479` ·
`mapEntry slot=173 ShaderIndicesOffset=4560 NumShaders=8 FirstPreloadIndex=2075 NumPreloadEntries=4` ·
`mapIndices=3296,3147,934,3297,3298,3150,3299,3300,` · `HARNESS_OK`.
Payloads: `/tmp/msky_signed/entry3296.bin … entry3300.bin` (8 files). PS trio DXBC@+65;
DXIL@+315/+355/+336; BC magic @+332/+375/+356 (prior passes, reconfirmed by structure scan).

### dxv / dxc trials (verbatim; DXC `v1.10.2611` at `/tmp/dxil_tools_pkg/dxc/bin/`)

`dxv` (signed whole blobs 3297/3299/3300): `Validation failed - error code 0x80070016.` rc=1 ×3.
Slices `e*_dxbc.bin` (DXBC→EOF: 5760/5896/6168 B): same `0x80070016` rc=1 ×3.
Slices `e*_bc.bin` (BC→EOF: 5493/5586/5877 B): `error: Invalid bitcode size` +
`Validation failed - error code 0x80004005.` rc=1 ×3.
`dxc -Fc` (source mode): `error: source file is not valid UTF-8` (treats input as HLSL source) ×3.
`dxc -dumpbin -Fc` whole blobs: `error: Invalid bitcode size` / `dxc failed : error code
0x80004005.` rc=1 ×3 (no output file written). `dxc -dumpbin -Fc` DXBC slices:
`dxc failed : Invalid DXIL container.` rc=1 ×3. `dxc -dumpbin -Fc` BC slices:
`error: Invalid bitcode size` rc=1 ×3. `dxv --help`: `OVERVIEW: dxil validator`, options
`-help`, `-o=<filename>` only — no disassembly flag on `dxv`; `dxc --help` disassembly flags:
`-Fc`, `-recompile`, `-dumpbin` (all exercised above).

**Goal outcome:** `HorizonFalloff` usage in PS disassembly: **not obtained** — no route produced
IR (0 `dx.op.*`/`fmul`/`pow` counts). Cause unchanged from `_fresh_final_evidence4.md`
(reconstruction-proven): DXIL BC tail short 426–679 B vs declared P1/P5 + UE-packed signatures.
This pass adds: extraction is now CUE4Parse-signed byte-exact (fresh blobs in `/tmp/msky_signed/`,
*not* the python `/tmp/msky_extract/` slices), so any future `IDxcCompiler3::Disassemble`
library harness or UE `ShaderCodeLibrary` reconstruction spec can consume signed bytes directly.
Do not re-run strip/rebuild/extractor variants.

---

## TASK 2 — StateTree slots: TERMINAL-tick (ONE invocation spent; 5 bodies decompiled, none is tick)

**Verdict: TERMINAL-tick (closed with terminal evidence).** The brief's preference (offline PE
table, no new invocation) was tested first: the offline walk reproduces the slot *addresses*
byte-exact but cannot classify five targets that are real bodies (not thunks/stubs) — the brief's
condition ("ONLY if a slot address … resolves to a non-thunk body") is therefore met, and the
single authorized invocation was spent decompiling exactly those five. Result: **4 decompiled,
1 NO-function; none is a tick/evaluate body.** The listing-script fix is verified (below);
this pass's script avoids the listing API entirely (modelled on the proven evidence3 script).

### Offline PE slot table (live this pass; python PE parse, supplementary — NOT the invocation)

Imagebase `0x140000000`; `.rdata` VA `0x146fa2000` (rawptr `0x6fa1400`). Root `0x1480ec3c8`
entries 0–16 reproduce `_fresh_final_evidence4.md` exactly (`[0]=0x144f5f660` dtor,
`[1..16]` engine stubs + 7 unique non-stub targets). Secondary root `0x1480ec8e0`:
`[0]=0x144f5d824 [1]=0x1412cdf60 [2]=0x1435641c0 [3]=0x143576370 [4]=0x1420dcde0
[5]=0x1420bfa40 [6]=0x140fc3040 [7]=0x14358d350 [8]=0x144f5d830 [9]=0x1442edee0
[10]=0x14463e690 [11]=0x144632e50 [12]=0x144639480 [13]=0x14463e5e0 [14]=0x144f5d80c
[15]=0x144c44d0c [16]=0x144639ca0`. Shifted views `920/950/998` reproduced (tail targets
`0x144c43320/0x144c432a0/0x144c43660/0x144f5f3d0/0x144640ae0/0x144f5d818/0x144c44d18` at
`920[9..16]`, `950[3..12]`, `998[1..3]`). Offline `objdump` classification of the five
never-decompiled bodies (slices in `/tmp/st_slots/`): all five open with real prologues
(`push rbx; sub rsp,0x20` / `mov [rsp+..]`), i.e. **non-thunk bodies** — hence the invocation.
Thunk/stub continuations classified offline and **not** decompiled: `0x144f5d824/830/80c/818`
(`sub rcx,N; jmp 0x144f5f660` dtor-adjusters), `0x144c44d18` twin, `0x1412cdf60`
(`lea rax,[rcx-0x28]; ret` + `lea rax,[rcx-0xe0]; ret` this-adjust getters),
`0x141fa56f0` (`mov al,0x7f; ret`).

### Listing-script fix (verified)

`FinalEvidence4ST.java` lines 44/48 in evidence4 were bare `listing` → compile error
(`cannot find symbol variable listing`, 0 slots). Live file this pass already reads
`currentProgram.getListing().getInstructionAt(a)` at lines 44 and 48 (the evidence4 repair),
and the prior stdout confirms the failure mode was exactly that (`running script … skipping …
REPORT SCRIPT ERROR: The class could not be found.`). **Fix verified present; not re-run**
(brief: prefer offline; the repair alone does not justify spending the shot on a listing dump).

### Single Ghidra invocation (complete record; spent)

- Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence5_inv1_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence5_inv1_stdout.log -postScript FinalEvidence5ST.java > logs/finalevidence5_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
- **Exit status: 0.** Wall clock **0:05.59**, maximum resident **725,136 kbytes** (≪ 8G cap).
- Script stdout: `FinalEvidence5ST done -> …/logs/finalevidence5_inv1.txt ok=4 fail=1`;
  summary `decompOk=4 decompFail=1 distinct=4 budget=12` (7 budget slots unspent).
  Script: `FinalEvidence5ST.java` (modelled on `FinalEvidence3ST.java`; decompiles the five
  unspent non-thunk bodies only). Log: `logs/finalevidence5_inv1.txt` (157 lines).

### Decompiled (4 OK; verbatim; none is tick)

1. **`FUN_144c43320`** (111 B, secondary tail): guarded lookup — `param_2==0` returns
   `*(param_1-0x48)`; else index-check via `FUN_14467d9b0()` against `param_2+0x10` table,
   hit returns `*(param_2+0x68)`, miss indirect-jumps `(**(code**)(*(lVar1+0xa8)+0x18))`
   (`WARNING: Could not recover jumptable at 0x144c43385`). Callees `FUN_141376980`,
   `FUN_14467d9b0`. Xrefs-to: 4 DATA (incl. `0x1480ec968`).
2. **`FUN_144c432a0`** (121 B, twin of #1): same shape, jump slot `+0x20` at `0x144c4330d`,
   hit returns `*(lVar1+0x2f0)`. Callees identical. Xrefs-to: 4 DATA (incl. `0x1480ec970`).
3. **`FUN_144c43660`** (48 B): trivial setter — `FUN_144c3fca0()` result stored to `*param_2`,
   optional `thunk_FUN_14125b8d0` guarded by `DAT_14948fa80`. Not tick (no `param_1` use).
4. **`FUN_144f5f3d0`** (192 B): scalar-deleting-destructor shape — writes vtable roots
   `&PTR_FUN_1480ec9b0` / `&PTR_LAB_1480ece68`, zero field `+0xf8`, conditionally destroys
   sub-objects via `FUN_140fffa60`, calls `FUN_144f62920`/`FUN_143560f50`, honouring
   `param_2&1`/`&4` delete flags (`AK::TempAlloc::DumpTempAllocsToFile(…,0x100)`). Sibling of
   `FUN_144f5f660`; registration/dtor machinery, not tick.

### NO-function (1)

`0x144640ae0` — `NO function @144640ae0` (Ghidra has no body; offline bytes
`48 85 d2 … test rdx,rdx` are a 3-instruction guard + `ret` prologue stub at the exact
address — not a tick body by inspection).

**Residual:** no tick/evaluate body in any of the 22 slot targets across roots
`0x1480ec3c8/8e0/920/950/998` (6 + 4 + 4 + 1 decompiled, 6 thunks byte-decoded, 1 stub).
Tick semantics live in engine `StateTreeModule` bodies / the indirect-jump path inside the
guarded-lookup family (`0x144c43385`/`0x144c4330d` jumptables) — beyond this hop.
StateTree stays shadow-only (PORT_DECISION #442). F08-18/F08-25 tick legs:
**TERMINAL-STILL_UNVERIFIED** (strengthened: slot exhaustion proven, not sampled).
This pass's one Ghidra shot is spent; do not re-run.

---

## TASK 3 — KF remainder: strict diff ∅ (0 frames to view)

**Method:** cited set = frames cited by STILL rows in `docs/re_validation/_fresh_02_ui_hud.md`
(primary verdict `STILL_UNVERIFIED`: 02-14, 02-16, 02-42 + sub-legs 02-48/02-52/02-54/02-57/02-58)
and `docs/re_validation/_fresh_03_den.md` (primary STILL rows: grow-mechanism, desk strength-100,
03-28 start-pick, telescope FOV, telescope exit-trigger, 03-05 DecoMgr). Viewed set =
`_fresh_final_evidence.md` Task 3 (16: KF003, KF006, KF008, KF024, KF026, KF027, KF028, KF030,
KF031, KF032, KF037, KF056, KF070, KF100, KF104, KF107) ∪ `_fresh_final_evidence3.md` Task 3
residual (KF014, KF018, KF033) ∪ `_closure_02_03.md` lead-viewed (KF001, KF002, KF004, KF005,
KF007, KF009, KF010, KF011, KF012, KF016, KF017, KF025, KF029, KF043, KF045, KF053, KF083, KF105)
= **37 frames**.

**Machine diff (live this pass, python over the landed files):**

- Primary-STILL rows cite: 02-42 → `KF083`; 03 grow-mechanism → `KF007, KF010`;
  telescope FOV → `KF017`; telescope exit → `KF017`; 02-14/02-16/desk-03-28/03-05 → none.
  All ∈ viewed set. **Strict diff = ∅.**
- Broad check (every KF cited anywhere in `_fresh_02` ∪ `_fresh_03` = 17 + 17 frames):
  **diff = ∅** as well (all 34 already in the 37-frame viewed union).

**Outcome:** **0 frames viewed this pass; 0 tickets closed by pixels; not-viewed list = ∅** for
every frame any 02/03 ticket cites. Of the 110-frame pack, the remaining 73 frames are cited by
no 02/03 ticket (domains 04–08 territory, out of this brief) and stay unviewed by design.
No filename relabels applied (this file is sole write).

---

## Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| 04-50 | DXIL semantics (`HorizonFalloff` graph) | **TERMINAL-DXIL-tooling** (payload now CUE4Parse-signed byte-exact + sha256; dxv/dumpbin still refuse — BC tail absent + UE-packed signatures; 0 ops) |
| F08-18 | StateTree tick/trace semantics | **TERMINAL-STILL_UNVERIFIED** (slot exhaustion proven: 22 targets classified, 0 tick bodies) |
| F08-25 | tick leg per brief (values ticket) | **TERMINAL-STILL_UNVERIFIED** (unchanged; no tick-relevant evidence) |
| KF (02/03) | pixel remainder | **∅** (strict + broad diffs empty; 0 viewed, 0 closed) |

**Counts:** RESOLVED this pass: CUE4Parse-signed extraction 8/8 byte-exact (+1 reader-bug
characterization: sequential vs offset-ordered reads); StateTree slot classification 22/22
(5 bodies decompiled this pass: 4 OK + 1 NO-function; 6 thunks + 1 stub offline-decoded);
KF diff ∅/∅. TERMINAL: 2 ticket legs (04-50 semantics, F08-18/F08-25 tick). Net ticket
movement: **+0 closed**; both legs strengthened with exhaustion proofs (signed bytes;
slot table complete).

## Invocation + extraction records (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **C# harness:** build rc=0 twice (deps-restore after OffiUtils FileNotFoundException rc=134
  wall 0:00.21 — recorded, fixed via ProjectReference); signed run rc=0, wall 0:00.10,
  max-rss 161,168 KB; stdout verbatim in Task 1 (slot 173, codeStart 795682, HARNESS_OK).
- **dxv/dxc:** DXC v1.10.2611; all PS trials rc=1 (0x80070016 container / 0x80004005 bitcode /
  Invalid DXIL container) — verbatim in Task 1; 0 disassembly output files produced.
- **Ghidra:** exactly ONE invocation (cmdline above; exit 0; wall 0:05.59; max-rss 725,136 KB;
  `ok=4 fail=1`, budget 12). Tasks 1/3 used zero Ghidra (dotnet/dxc/python/objdump only).
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence5.md` (this file).
  Scratch (`/tmp` only): `msky_harness/{Program.cs,msky_harness.csproj,bin/,run*_*.log}`,
  `msky_signed/{entry*.bin,dxv/e*_*.bin}`, `st_slots/slot_*.bin`,
  `tat2_re_tools/ghidra_door/{scripts/FinalEvidence5ST.java,logs/finalevidence5_*}`.
  Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** Task 1 **TERMINAL-CUE4Parse⁺dxv** (extraction RESOLVED; semantics
  TERMINAL) · Task 2 **TERMINAL-tick** (listing fix verified; 4 decompiled + 1 NO-function,
  0 tick bodies) · Task 3 strict/broad diff **∅** (0 viewed, 0 closed).
