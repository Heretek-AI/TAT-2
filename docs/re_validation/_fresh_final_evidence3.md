# _fresh_final_evidence3 — Depth-1 Final-Evidence Lead #3 (M_Sky DXIL terminal · StateTree tick graph · KF residual)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence3.md`.
Scratch only under `/tmp` (`msky_extract/dxil3/`, `tat2_re_tools/ghidra_door/`).
Exactly **ONE** Ghidra headless invocation (Task 2; heap 8G, `-noanalysis -readOnly`, 6 OK + 6 NO-function of 12 planned).
No `make`, no Godot, no gates. No absolute home paths in repo prose (`/tmp` RE-tool paths allowed).
Note on brief path: Task 3 brief names `_fresh_closure_02_03.md`; on disk the landed file is
`docs/re_validation/_closure_02_03.md` (ls-verified; `_fresh_03_den.md:139` cites the `_fresh_` name
but no such file exists). Diff below uses the landed `_closure_02_03.md`.

---

## TASK 1 — M_Sky DXIL terminal record (PS trio 3297/3299/3300): TERMINAL-DXIL-tooling

**Verdict: TERMINAL.** 04-50 leg update: **payload RESOLVED, semantics TERMINAL-DXIL-tooling.**
No disassembly route produced IR on this host. `HorizonFalloff` usage (pow shape, colour multiply)
remains undecidable. This section is the terminal record: exact commands tried, verbatim errors,
payload facts, and the precise missing capability.

### Payload facts (live re-verified this pass; source `docs/re_validation/_fresh_final_evidence.md` Task 1 + `MANIFEST.txt`)

Blobs: `/tmp/msky_extract/msky_entry3297.bin` (5825 B), `msky_entry3299.bin` (5961 B),
`msky_entry3300.bin` (6233 B). SHA-256 prefixes live: `6802d35278314c15`, `57feb29bcb1fa205`,
`1e624939b0f7d04f` (match MANIFEST). Archive slot 173 (JSON idx 423, hash
`81842fd7f3adc9203071c2716ff5e0b470a6e479`), entries via `FShaderMapEntry[173]=(4560,8,2075,4)`.

| Entry | Freq | File offset | Size | Uncomp | DXBC@+ | DXIL@+ | BC magic `42 43 c0 de` @+ | DXIL→BC delta |
|---|---|---|---|---|---|---|---|---|
| 3297 | 3 PS | 35,922,189 | 5,825 | 7,539 | 65 | 315 | 332 | +17 |
| 3299 | 3 PS | 35,946,214 | 5,961 | 7,663 | 65 | 355 | 375 | +20 |
| 3300 | 3 PS | 35,952,175 | 6,233 | 8,211 | 65 | 336 | 356 | +20 |

DXIL chunk headers (live): 3297 `44 58 49 4c 98 17 66 00 00 00 e6 05 00 00 10 80 17` (17 B);
3299 `44 58 49 4c 94 17 00 00 66 00 00 00 e5 05 00 00 06 01 7c 17` (20 B, declared size 6036);
3300 `44 58 49 4c b4 19 00 00 66 00 00 00 6d 06 00 00 06 01 9c 19` (20 B, declared 6580).
Declared sizes overrun file length (3299 end 6399 > 5961; 3300 end 6924 > 6233); BC-to-EOF
5493/5586/5877 B, none multiple of 4. Stage strings: `SV_Target`, `Main`/`MainPS`,
`ViewMaterialScene`; metadata `dx.shaderModel` (+ `dx.controlflow.hints` 3299, `dx.version` 3300).
ASCII+UTF-16LE scans (prior passes, reconfirmed): `HorizonFalloff`/`Horizon`/`Falloff`/`Zenith`/
`Overall` → 0 in all three; `$Globals` → 0 in PS trio. BC heads share genuine bitcode body tail
(`...81 23 91 41 c8 04 49 06 10 32 39...`) under a DXIL-variant header stock LLVM rejects at bit 96.

### Commands tried (this pass, verbatim) + errors

Slices written to `/tmp/msky_extract/dxil3/`: `e<n>_whole.bin` (whole blob), `e<n>_dxilslice.bin`
(DXIL tag → EOF), `e<n>_bccut.bin` (BC magic → EOF), for n ∈ {3297, 3299, 3300}. Each fed to
`/usr/bin/llvm-dis-23` (LLVM 23.1.7):

```
/usr/bin/llvm-dis-23 dxil3/e3297_bccut.bin     → llvm-dis-23: error: Invalid bitcode signature  (rc=1)
/usr/bin/llvm-dis-23 dxil3/e3297_dxilslice.bin → (same)  (rc=1)
/usr/bin/llvm-dis-23 dxil3/e3297_whole.bin     → (same)  (rc=1)
/usr/bin/llvm-dis-23 dxil3/e3299_bccut.bin     → (same)  (rc=1)
/usr/bin/llvm-dis-23 dxil3/e3299_dxilslice.bin → (same)  (rc=1)
/usr/bin/llvm-dis-23 dxil3/e3299_whole.bin     → (same)  (rc=1)
/usr/bin/llvm-dis-23 dxil3/e3300_bccut.bin     → (same)  (rc=1)
/usr/bin/llvm-dis-23 dxil3/e3300_dxilslice.bin → (same)  (rc=1)
/usr/bin/llvm-dis-23 dxil3/e3300_whole.bin     → (same)  (rc=1)
```

9/9 `Invalid bitcode signature`, rc=1. Prior-pass padded variants (recorded in
`_fresh_final_evidence2.md`, not re-run): `can't skip to bit 10268721600 from 96` (3297) /
`17452589312` (3299) / `17452589344` (3300); `llvm-bcanalyzer: Invalid encoding`.

Control (this pass, same tool, same magic): `clang -emit-llvm -c ctl.c -o ctl.bc` (rc=0;
magic `42 43 c0 de`, 2796 B) → `/usr/bin/llvm-dis-23 ctl.bc -o ctl.ll` (rc=0, clean `.ll`).
Proves the tool works on genuine LLVM bitcode; the DXIL payloads carry the magic but a
DXIL-variant header/wrapper stock LLVM 23 rejects — not a truncated-file artifact.

Presence checks (this pass): `command -v dxc dxil-dis` → absent (rc=1); `spirv-dis` present,
inapplicable (SPIR-V); `clang -target dxil-pc-shadermodel6.0-pixel` → `fatal error: 'hlsl.h'
file not found` (prior pass); `pip index versions directxshadercompiler` →
`ERROR: No matching distribution found for directxshadercompiler` (re-probed this pass, same).
CUE4Parse shader-disassembly route: 0 hits (prior pass grep of `.cs/.cpp/.h`).

### Precise missing capability

A **DXC-class DXIL reader** (`dxc` / `dxil-dis` / DirectX Shader Compiler subclass) that accepts
UE SM6 DXIL containers with their per-shader pre-headers and declared-size overruns. Stock
LLVM `llvm-dis` (23.1.6 Homebrew / 23.1.7 system) cannot parse the DXIL bitcode variant;
`spirv-dis` handles SPIR-V only; no pip distribution provides a DXIL disassembler. Until a
DXC-class tool is authorized over the 3 BC slices (`e3297/3299/3300` at BC offsets 332/375/356,
bounded by part headers not EOF), IR snippet counts stay 0 and cbuffer field offsets stay
unrecoverable. **04-50: payload RESOLVED (`_fresh_final_evidence.md` Task 1), semantics
TERMINAL-DXIL-tooling.** Do not re-run extractor/`llvm-dis` attempts; next step is DXC only.

---

## TASK 2 — StateTree tick call graph (ONE invocation): TERMINAL-tick (registration-only shape proven)

**Verdict: TERMINAL-tick.** The ctor slot and root slot0 are both registration/dtor machinery,
not a tick/evaluate body. The 17-slot secondary table resolves (where Ghidra has functions) to
audio-lock helpers on an unrelated `+0x38/+0x48` sub-object, plus a 6-entry thunk cluster with
no function bodies. Tick semantics live in engine `StateTreeModule` bodies / the indirect-jump
path inside `FUN_144639ca0`'s sibling slots — beyond this hop. StateTree stays shadow-only
(PORT_DECISION #442).

### Single Ghidra invocation (complete record)

- Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence3_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence3_inv1_stdout.log -postScript FinalEvidence3ST.java > logs/finalevidence3_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
- **Exit status: 0.** Wall clock **0:04.79**, maximum resident **722,048 kbytes** (≪ 8G cap).
- Script stdout: `FinalEvidence3ST done -> …/logs/finalevidence3_inv1.txt ok=6 fail=6`;
  log summary `decompOk=6 decompFail=6 distinct=6 budget=12` (6 NO-function targets counted
  as fail; 7 secondary slots left unplanned-record-only, see below).
- Script: `FinalEvidence3ST.java` — decompiles in order ctor → root slot0 → first 10 secondary
  slots (12 planned), reporting callees + xrefs-to per target. Log: `logs/finalevidence3_inv1.txt` (268 lines).

### Decompiled (6 OK; verbatim addresses)

1. **`FUN_144f6cc60`** (ctor slot, 34 B) — reconfirmed registration helper:
   ```c
   uVar1 = FUN_144f51e40();
   FUN_14122b850(uVar1,&PTR_s__OnPawnChanged_1480edef8,1);
   ```
   Callees: `FUN_14122b850` (439 B array insert, prior pass), `FUN_144f51e40` (174 B registration
   stub, prior pass). Xrefs-to: DATA `0x149b186e4`, ANALYSIS `0x144f51e62`. No vtable, no defaults.
2. **`FUN_144f5f660`** (root slot0 of `0x1480ec3c8`, 141 B) — **scalar-deleting destructor shape**, not tick:
   ```c
   *param_1 = &PTR_FUN_1480ec3c8;
   param_1[5] = &PTR_LAB_1480ec8e0;
   param_1[0x15] = &PTR_LAB_1480ec920;
   param_1[0x20] = &PTR_LAB_1480ec950;
   param_1[0x21] = &PTR_LAB_1480ec998;
   FUN_144c41d60();
   if ((param_2 & 1) != 0) { … AK::TempAlloc::DumpTempAllocsToFile((Type)param_1,(wchar_t *)0x180); }
   ```
   Writes all five vtable roots (`0x1480ec3c8/8e0/920/950/998`) + calls `FUN_144c41d60` (68 B base
   dtor). `0x180` = class size from registration stub. Xrefs-to: DATA `0x149b1722c`, DATA
   `0x1480ec3c8` (itself, slot0), CALLs `0x144f5d813/81f/828/837` (thunk cluster below).
3. **`FUN_14463e690`** (secondary[3] `+0x50`, 159 B): audio-lock helper — reads `*(short*)(p+0x48)`,
   `FUN_1446197f0(p+0x38)`, then virtual call `*( *(p-0xa8) + 0x4e0 )` with `"Locking Resource with source %s"`.
4. **`FUN_144632e50`** (secondary[4] `+0x58`, 101 B): same shape, `FUN_1446078d0(p+0x38)`, vcall `+0x4e8`, literal `"unlocked"`.
5. **`FUN_144639480`** (secondary[5] `+0x60`, 89 B): same shape, `FUN_14460c1d0(p+0x38)`, vcall `+0x4e8`, literal `"unlocked: forced"`.
6. **`FUN_144639ca0`** (secondary[9] `+0x80`, 94 B): guarded indirect dispatch — checks
   `FUN_14467d9b0()` index vs `param_2+0x10` table, then `(**(code**)(*plVar2 + 0x10))(plVar2,param_2)`
   where `plVar2 = *(param_2+0x68) + 0x350` (Ghidra: "WARNING: Could not recover jumptable at
   `0x144639cec`"); else `FUN_141376980(param_2+0x58)`. 25+ DATA xrefs (engine-wide vtable reuse).

### NO-function targets (6; thunk cluster, Ghidra has no body — recorded verbatim)

`0x144f5d824` (secondary[0] `+0x0`), `0x144f5d830` (secondary[1] `+0x40`), `0x1442edee0`
(secondary[2] `+0x48`), `0x14463e5e0` (secondary[6] `+0x68`), `0x144f5d80c` (secondary[7] `+0x70`),
`0x144c44d0c` (secondary[8] `+0x78`) — all `NO function` at exact address and containing-function
fallback. The `0x144f5d8xx` cluster (824/830/80c/818) sits adjacent to the CALL xrefs into
`FUN_144f5f660` (`0x144f5d813/81f/828/837`) — consistent with compiler-generated thunks into the
dtor, not tick bodies; proving that needs a disassembly pass, which the decompile budget cannot buy.

### Vtable-root xrefs (record-only) + unspent slots

Roots `0x1480ec3c8/8e0/920/950/998` ← only the two writers `FUN_144f5f660` and base-getter
`FUN_144f5b6e0` (ANALYSIS refs at `0x144f5f66a…/0x144f5b6f9…` respectively). Unspent secondary
slots (record-only, budget held): `0x144c43320`, `0x144c432a0`, `0x144640ae0`, `0x144f5d818`
(thunk cluster), `0x144c44d18`, `0x144c43660`, `0x144f5f3d0`.

### Residual (TERMINAL)

No tick/evaluate body identified in 6 decompiled bodies; registration-only shape proven for
ctor + root slot0. Next named targets for a *future authorized* pass (not this one):
disassembly of the `0x144f5d8xx` thunk cluster, `FUN_144c41910` (base-init, prior pass),
and the `0x144639cec` indirect-jump target. This pass's one Ghidra shot is spent; do not re-run.

---

## TASK 3 — KF remaining: strict open-cited diff empty; 3 residual frames viewed this pass

**Method:** cited set = frames cited by still-open (PARTIAL-SPLIT / TERMINAL) tickets in
`docs/re_validation/_closure_02_03.md` (19 frames: KF001, KF004, KF005, KF007, KF010, KF011,
KF016, KF017, KF024, KF029, KF030, KF037, KF043, KF045, KF053, KF056, KF083, KF100, KF107)
plus SUB legs (KF002/KF003). Viewed set = `_fresh_final_evidence.md` Task 3 (16: KF003, KF006,
KF008, KF024, KF026, KF027, KF028, KF030, KF031, KF032, KF037, KF056, KF070, KF100, KF104, KF107)
∪ `_closure_02_03.md` lead-viewed (KF001, KF002, KF004, KF005, KF007, KF009, KF010, KF011, KF012,
KF016, KF017, KF025, KF029, KF043, KF045, KF053, KF083, KF105).
**Strict diff (open-cited − viewed) = ∅.** No still-open 02/03 ticket cites an unviewed frame;
0 tickets closed by pixels.

Residual sweep: frames cited *anywhere* in `_fresh_02_ui_hud.md` / `_fresh_03_den.md` but in
neither viewed set = **KF014, KF018, KF033** (all exist on disk). Viewed this pass via read tool;
pixel verdicts:

| Frame (full path: `docs/reference/clip_20261203_steam_full/clean/<name>`) | Pixel verdict (this pass) | Ticket(s) |
|---|---|---|
| `KF014_01m20s_ledger_black_market_master.jpg` (141,682 B) | Black Market screen, `YOUR TOTAL ASSETS: £26,275`; detail card `✓PURCHASED Constables' Guildhall` (gate art) selected/highlighted in GUILD PERKS; TOOLS col Zipwire/Smoke Bomb ✓, Pickpocket/Insult Fairy + Slither Sap locked; GUILD PERKS Novice ✓, Thief + Master Thief locked, Elway Manor ✓, The Spider ✓, The Chameleon locked; SPIDER/CHAMELEON COSMETICS cols locked rows. Filename `…_master` misleading (Master Thief row is locked, not selected). | 02 ledger corroboration (no open pixel leg); `03_den.md:143` KF014 note CONFIRMED |
| `KF018_02m00s_den_armoire_loadout.jpg` (95,342 B) | Open wooden armoire interior (mirror centre, shelves/keys/tools), prompt `X CUSTOMIZE LOADOUT` centre-low, player card `Johnny Cipher` + level 4 top-right, compass `SW` top-centre. | 03-26 (`den_wardrobe_area.gd:8`) CONFIRMED — `CUSTOMIZE LOADOUT` prompt pixel-exact as cited in `03_den.md:92` |
| `KF033_03m40s_briefing_warburg_effigy.jpg` (64,693 B) | Paper note over blurred alley: "Esteemed Colleague — Steal the magical artifact known as the Warburg Effigy… 120 minutes… door will only last for 20 minutes once summoned — We'll be in touch." `A CONTINUE` prompt bottom-centre. | Briefing leg corroborated (verbatim text matches `03_den.md:147` note); no open ticket rides on it |

**Outcome:** 3/3 residual frames viewed; 0 tickets closed by pixels; no filename relabels applied
(this file is sole write). Not-viewed list: **none** for the strict open-cited set (diff ∅ above);
of the full 110-frame pack, frames never cited by any 02/03 ticket remain unviewed by design
(they belong to domains 04–08 tickets, out of this brief).

---

## Invocation record + counts (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** exactly ONE invocation this pass (cmdline above; exit 0; wall 0:04.79;
  max-rss 722,048 KB; `ok=6 fail=6`, budget 12). Tasks 1/3 used zero Ghidra (python/llvm-dis/read only).
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence3.md` (this file).
  Scratch (`/tmp` only): `msky_extract/dxil3/{e3297,e3299,e3300}_{whole,dxilslice,bccut}.bin,ctl.*}`,
  `tat2_re_tools/ghidra_door/{scripts/FinalEvidence3ST.java,logs/finalevidence3_*}`.
  Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** Task 1 **TERMINAL-DXIL-tooling** (04-50 payload RESOLVED / semantics
  TERMINAL; missing = DXC-class DXIL reader) · Task 2 **TERMINAL-tick** (ctor + root slot0 =
  registration/dtor shape; 4 secondary = audio-lock helpers; 6 thunk NO-function; tick body
  unanchored) · Task 3 strict diff ∅, 3/3 residual viewed, 0 closed by pixels.
- **Net counts:** RESOLVED +0 (payload leg already resolved prior pass) · TERMINAL 2 legs
  (DXIL semantics, StateTree tick body) · KF viewed this pass: 3 · tickets closed by pixels: 0.

## Addendum — DXC obtained, disassembly still blocked (Depth-0)
- Installed official Microsoft DXC `v1.10.2611` Linux tarball to /tmp/dxil_tools_pkg/dxc (dxc/dxv present, verified `--help`).
- Trials: `dxv` on whole blob / DXBC-slice / BC-magic slice → `Validation failed - error code 0x80070016` or `Invalid bitcode size` (0x80004005); `dxc -Fc` → treats input as source. UE per-shader blobs use UE code-library framing (65B header, non-standard DXBC totalSize/numChunks fields, chunk size fields implausible as standard DXBC) — DXV signed-container validation cannot accept them without header reconstruction beyond available tooling.
- Verdict unchanged: 04-50 graph semantics TERMINAL-DXIL-tooling (now DXC-present-but-incompatible, stronger evidence than absent-tool).
