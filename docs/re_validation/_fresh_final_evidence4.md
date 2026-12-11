# _fresh_final_evidence4 — Depth-1 Final-Evidence Lead #4 (DXBC reconstruction · StateTree slots)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence4.md`.
Scratch only under `/tmp` (`msky_extract/dxil4/`, `tat2_re_tools/ghidra_door/`).
Exactly **ONE** Ghidra headless invocation (Task 2; heap 8G, `-noanalysis -readOnly`; spent on a
script compile failure — see Task 2 record). DXC `v1.10.2611` at `/tmp/dxil_tools_pkg/dxc/bin/`.
No `make`, no Godot, no gates. No absolute home paths in repo prose (`/tmp` RE-tool paths allowed).

---

## TASK 1 — DXBC reconstruction (oracle = dxv): TERMINAL-DXBC-reconstruction

**Verdict: TERMINAL.** 04-50 leg update: **payload RESOLVED (prior pass), semantics TERMINAL**
(reconstruction now attempted exhaustively; `HorizonFalloff` ops still undecidable — 0 obtained).

### UE entry layout (CUE4Parse source, live this pass)

`FSerializedShaderArchive.cs:54-60` — `FShaderCodeEntry { ulong Offset; uint Size;
uint UncompressedSize; byte Frequency }`. `FShaderCodeArchive.cs:36-41` reads `Size` bytes per
entry. Blob files are contiguous archive slices (`fileOff+Size` chains exactly, per
`/tmp/msky_extract/MANIFEST.txt`): 3297 (5825 B, `DXBC@+65`), 3299 (5961 B, Uncomp 7663),
3300 (6233 B, Uncomp 8211). Stored form is UE-stripped: 65 B UE prefix, then `DXBC` magic,
then chunk FourCC+content concatenated **without chunk size fields** (see walk below).

### Standard (FourCC,u32-size) walk — fails at chunk 0 on all three blobs (verbatim)

| Blob | Walk from `SFI0`@109 | Size word @+4 | Next land |
|---|---|---|---|
| 3297 | `SFI0` size=1196640512 (0x47534900) | `00 49 53 47` (="ISG"…) | 1196640629 ≫ EOF 5825 |
| 3299 | `SFI0` size=1196640512 (0x47534900) | `00 49 53 47` | ≫ EOF 5961 |
| 3300 | `SFI0` size=1196640512 (0x47534900) | `00 49 53 47` | ≫ EOF 6233 |

Sequential FourCC positions tile the segment exactly with size fields absent (content lengths
after FourCC, to next FourCC/EOF):

| Blob | SFI0 | ISG1 | OSG1 | PSV0 | HASH | DXIL |
|---|---|---|---|---|---|---|
| 3297 (rel DXBC) | @44, content 1 | @49, 81 | @134, 17 | @155, 69 | @228, 18 | @250, 5506 |
| 3299 | @44, 1 | @49, 101 | @154, 18 | @176, 89 | @269, 17 | @290, 5602 |
| 3300 | @44, 1 | @49, 82 | @135, 18 | @157, 89 | @250, 17 | @271, 5893 |

DXBC header fields at standard splits are garbage on all three (e.g. 3299 u32s from `DXBC`:
`0x43425844, hash…, 0x71cd001, 0x4c003c, 0x1c80000, 0x22400, 0x500, 0x1cb8051c`) — UE replaces
version/totalSize/numChunks+offsets with a packed 24 B table (not decoded this pass; first two
offsets 60/76 appear as u16s at +24/+26).

### DXIL payload anatomy (control-proven this pass)

DXC-built controls (`ps_6_0`, `ps_6_6` tiny shaders, both `dxv` rc=0) fix the standard DXIL
chunk payload: `[P0][P1]["DXIL"][P3][P4][P5][BC…]` where `P0=(major<<4)|minor` (96=6.0,
102=6.6 — ps_6_6 control reproduces UE's `0x66`), `P1=contentLen/4`, `P5=contentLen-24`,
`P4=16`, `P3`=256 (6.0) / 262 (6.6) (dxv ignores P3: P3=999 still passes). UE payloads keep
`[sizeLike][P0=102][P1][P3lo16][P5lo16][BC]` — the nested `"DXIL"` FourCC, P3/P5 upper halves
and P4 (12 B total) are stripped. Declared vs present (3299): size field/P1 claim content
6036 (P1=1509), P5 claims BC 6012; present content 5598, present BC (`BC\xc0\xde`→EOF) 5586 —
**BC tail short by 426 B** (3300 short 679 B; 3297 short ~523 B). No-STAT 6-chunk containers
pass dxv on controls, so UE's chunk set `{SFI0,ISG1,OSG1,PSV0,HASH,DXIL}` is correct in kind.

### Rebuild attempts (all in `/tmp/msky_extract/dxil4/`; dxv oracle, verbatim)

Method proven on control first: UE-style strip of `ctl.dxbc` (remove size fields, keep contents
verbatim, DXIL payload verbatim) → rebuild Variant A → `Validation succeeded.` rc=0. Payload
reconstruction (`[96][len/4]["DXIL"][256][16][len-24][BC]`) on ctl BC → identical bytes, rc=0.
Sensitivity map on ctl: P0=102 → `error: Program Version is 6.6 but Dxil Module shader model
version is 6.0.`; P1/P5 corrupt → bare `Validation failed.`; BC−8 → `Invalid record`;
nested FourCC corrupt → bare `Validation failed.`; container hash zeroed / HASH chunk corrupt
→ still passes (hashes unverified); DXIL-only → missing-parts detail list.

UE variants (per blob where noted): A verbatim-contents, B skip-DXIL-size-word, C control-style
payload (P1/P5 from UE declared), D P1-recomputed — × {blob hash, zero hash} × {3297,3299,3300}
= 24 runs, **all rc=1, bare `Validation failed.`** Further 3299 variants: E/G/H (P0=96
control-style DXIL; UE signatures verbatim / ctl signatures / ctl OSG1) — bare fail;
J (P0=102, computed P1/P5, BC mult-4-padded, ctl signatures) — `Unused bits in buffer.`;
J2 (BC unpadded, P1=1402) — `Invalid bitcode size`; K (BC zero-padded to declared 6036,
P1=1509/P5=6012) — bare fail. `dxc -Fc` on containers parses input as HLSL source
(`error: unknown type name 'DXBC'`); no disassembly flag exists in `dxc --help` (grep: none).
`llvm-dis-23` on a known-good ctl BC stream: `error: i8 must be 8-bit aligned` rc=1 — stock
LLVM cannot read DXIL streams at all (not a UE truncation artifact).

### Precise missing capability (TERMINAL)

Two independent blockers, either fatal: (1) **DXIL BC tail absent** — declared content/P1/P5
exceed present bytes by 426–679 B per blob; no header reconstruction can supply the missing
bitcode records without fabricating bytes (not done). (2) **UE packed signature chunks** —
ISG1/OSG1/PSV0 contents are UE-minified (e.g. OSG1 18 B vs standard 52 B for the same
`SV_Target`), not standard-format; rebuilding standard signatures matching the module requires
the UE `ShaderCodeLibrary` strip/reconstruction specification. Next step if authorized:
UE runtime reconstruction source (ShaderCodeLibrary) or an `IDxcCompiler3::Disassemble`
library harness over the BC prefix — CLI `dxc` cannot disassemble containers. 04-50 stays
**TERMINAL-DXIL-tooling**; do not re-run strip/rebuild variants.

---

## TASK 2 — StateTree secondary slots: TERMINAL-tick (Ghidra shot spent on compile error; offline PE table obtained)

**Verdict: TERMINAL-tick (unchanged).** Thunk cluster RESOLVED offline (byte-exact, below);
tick/evaluate body still unanchored. Slots decompiled this pass: **0** (brief asked
names/addresses only; Ghidra route produced none — see record).

### Single Ghidra invocation (complete record; spent)

- Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence4_inv1_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence4_inv1_stdout.log -postScript FinalEvidence4ST.java > logs/finalevidence4_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
- **Exit status: 0.** Wall clock **0:04.38**, maximum resident **676,748 kbytes** (≪ 8G cap).
- Script failed to compile, 0 slots dumped: `FinalEvidence4ST.java:44: error: cannot find symbol
  variable listing` (and line 48) → `skipping …/FinalEvidence4ST.java` →
  `REPORT SCRIPT ERROR: FinalEvidence4ST.java : The class could not be found.` Script fixed in
  scratch (`currentProgram.getListing()`; the only two compile errors) at
  `/tmp/tat2_re_tools/ghidra_door/scripts/FinalEvidence4ST.java` for a future authorized pass.
  Per brief this was the ONE invocation; not re-run.

### Offline PE qword dump (python read-only, NOT Ghidra — supplementary)

Steam shipping exe (`TAT/Binaries/Win64/TAT-Win64-Shipping.exe`, imagebase `0x140000000`,
`.rdata` VA `0x1406fa2000`). Primary root `0x1480ec3c8` entries 0–16 (fileoff 135182280):
`[0]=0x144f5f660` (dtor, evidence3), `[1]=0x140f814e0`, `[2]=0x141352640`, `[3]=0x141073c60`,
`[4]=0x140f815e0`, `[5]=0x14134f290`, `[6]=0x141351830`, `[7]=0x140f814e0`,
`[8]=0x1413574f0`, `[9]=0x14119a360`, `[10]=0x14358a3b0`, `[11..13]=0x140f814e0`,
`[14]=0x140f815e0`, `[15..16]=0x140f814e0`. Repeated `0x140f814e0`/`0x140f815e0` are
engine-common stubs; 7 unique non-stub targets (slots 2,3,5,6,8,9,10) have addresses only —
Ghidra names not obtained this pass. Secondary root `0x1480ec8e0` reproduces evidence3's walk
exactly (`[8]=0x144f5d830`, `[9]=0x1442edee0`, `[10]=0x14463e690`, `[13]=0x14463e5e0`,
`[16]=0x144639ca0`, …); roots `920/950/998` are shifted views of the same tail
(`0x144f5d818`, `0x144c44d18`, `0x144c43660`, `0x144f5f3d0` at 920[15]/[16], 950[9..12]).

### Thunk targets (offline disassembly of bytes; targets verified arithmetically)

| Address | Bytes (head) | Decode | Target |
|---|---|---|---|
| `0x144f5d824` | `48 83 e9 28 e9 33 1e 00 00` | `sub rcx,0x28; jmp` | `0x144f5f660` (dtor FUN_144f5f660) |
| `0x144f5d830` | `48 81 e9 a8… e9 24 1e 00 00` | `sub rcx,0xa8; jmp` | `0x144f5f660` |
| `0x144f5d80c` | `48 81 e9 00 01… e9 48 1e 00 00` | `sub rcx,0x100; jmp` | `0x144f5f660` |
| `0x144f5d818` (bonus) | `48 81 e9 08 01… e9 3c 1e 00 00` | `sub rcx,0x108; jmp` | `0x144f5f660` |
| `0x1442edee0` | `48 81 e9 80… e9 74 00 fe fc` (+ twin `sub rcx,0x88`) | adjust+jmp ×2 | `0x1412cdf60` (both) |
| `0x144c44d0c` | `48 81 e9 d8… e9 48 92 68 fc` (+ twin `sub rcx,0xe0`) | adjust+jmp ×2 | `0x1412cdf60` (both) |
| `0x14463e5e0` | `66 83 79 48 00 0f 95 c0 c3` | `cmp word [rcx+0x48],0; setnz al; ret` | — (8 B predicate, not a thunk) |

The `0x144f5d8xx` cluster is compiler this-adjustment thunks into the slot0 destructor
(adjustments 0x28/0xa8/0x100/0x108) — consistent with evidence3's CALL xrefs at
`0x144f5d813/81f/828/837`. `0x1412cdf60` (also secondary root[1]) is the shared adjust target
for the `0x80/0x88` and `0xd8/0xe0` families; its identity needs the corrected-script pass.
No tick/evaluate body appears in any slot above. StateTree stays shadow-only (PORT_DECISION #442).

---

## TASK 3 — Verdict updates + counts

| Ticket | Leg | Verdict this pass |
|---|---|---|
| 04-50 | DXIL semantics (`HorizonFalloff` graph) | **TERMINAL-DXIL-tooling** (payload RESOLVED prior pass; reconstruction attempted exhaustively — BC tail absent + UE packed signatures; 0 ops obtained) |
| F08-18 | StateTree tick/trace semantics | **TERMINAL-STILL_UNVERIFIED** (unchanged; slot/thunk cluster resolved as dtor-adjusters + predicate, tick body still unanchored) |
| F08-25 | tick leg per brief (values ticket) | **TERMINAL-STILL_UNVERIFIED** (unchanged; no tick-relevant evidence; fields-exist leg already resolved-prescribed in `_fresh_08_native_cpp_ghidra.md`) |

**Counts:** RESOLVED this pass: thunk-target identification 6/6 (+1 bonus `0x144f5d818`);
DXIL payload-field semantics + control-proven rebuild method (diagnostic, not a ticket leg).
TERMINAL: 2 ticket legs (04-50 semantics, F08-18/F08-25 tick) + 1 tooling failure
(Ghidra script compile; 0 slots decompiled/named via Ghidra, 85 slot addresses via offline PE).
Net ticket movement: **+0 closed**; 04-50 strengthened (DXC-present-but-incompatible →
reconstruction-proven-blocked with exact missing bytes/spec).

## Invocation record + counts (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** exactly ONE invocation (cmdline above; exit 0; wall 0:04.38; max-rss 676,748 KB;
  script compile failure lines 44/48, 0 slots). Offline PE read used python only (no Ghidra).
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence4.md` (this file).
  Scratch (`/tmp` only): `msky_extract/dxil4/{ctl,ctl2,ctl66}.dxbc, rebuild.py, e3299_*.dxbc,
  e3297/e3300 rebuilt variants`, `tat2_re_tools/ghidra_door/{scripts/FinalEvidence4ST.java
  (fixed, unrun), logs/finalevidence4_*}`. Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** Task 1 **TERMINAL-DXBC-reconstruction** · Task 2 **TERMINAL-tick**
  (thunks RESOLVED offline; Ghidra listing TERMINAL-script-load) · Task 3 above.
