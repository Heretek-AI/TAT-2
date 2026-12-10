# _fresh_final_evidence2 — Depth-1 Final-Evidence Lead #2 (M_Sky DXIL · StateTree tick · 132 waivers)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
**Scope discipline:** STRICT read-only except sole write `docs/re_validation/_fresh_final_evidence2.md`.
Scratch only under `/tmp` (`msky_extract/`, `dxil_leaf2/`, `dxil_lead2/`, `tat2_re_tools/ghidra_door/`).
Exactly **ONE** Ghidra headless invocation (Task 2; heap 8G, `-noanalysis -readOnly`, 3/12 decompilations).
No `make`, no Godot, no gates. No absolute home paths in repo prose (`/tmp` RE-tool paths allowed).
Leaves: DXIL `ses_da1b5f539ffeYxOiha4EdWS0As` RETURNED · waivers `ses_da1b5f540ffejsYt8rMcDKJWTY` RETURNED.
Lead direct corroboration: DXIL header walk + `llvm-dis` trial + CUE4Parse grep + vtable PE walk (all `/tmp` python).

---

## TASK 1 — M_Sky DXIL disassembly (PS trio 3297/3299/3300): TERMINAL (payload facts)

**Verdict: TERMINAL.** No route produced IR. `HorizonFalloff` usage (pow on t? on colour? multiplied?)
is **undecidable** from this pass. Payload facts below are the terminal record.

### Route (a) — disassembler presence/trials

- `dxc`/`dxil-dis`: **absent**. `spirv-dis`: present, inapplicable (SPIR-V).
- Homebrew LLVM 23.1.6 `llvm-dis`/`llvm-objdump`/`clang` present. Control proof (leaf `ses_da1b5f539ffeYxOiha4EdWS0As`):
  clang-produced tiny `.bc` (same `42 43 c0 de` magic) disassembles cleanly (`rc=0`).
- DXIL slices (BC magic → EOF, various truncations/padding):
  `llvm-dis: error: Invalid bitcode signature` (all 3, unpadded);
  padded: `can't skip to bit 10268721600 from 96` (3297) / `17452589312` (3299) / `17452589344` (3300);
  `llvm-bcanalyzer: Invalid encoding` / `Invalid record at top-level`.
  Lead direct re-run agrees: `llvm-dis exit=1 stderr=llvm-dis: error: Invalid bitcode signature` (all 3).
- `clang -target dxil-pc-shadermodel6.0-pixel` → `fatal error: 'hlsl.h' file not found`.
- **IR snippet counts: 0** — no `.ll`, no `define`/`declare`, no `dx.op.*`/`fmul`/`pow` counts recoverable.

### Route (b) — CUE4Parse utilities: none

`grep -rniE "dxil|disassembl|decompil"` over CUE4Parse `.cs/.cpp/.h`: 34 lines, all Blueprint/Lua/Wwise
(`UClass.cs:105`, `Unluac.cs:44`, `NiNoKuniCsv.cs:178` …). DXIL-only grep: **0 hits**. Natives shader grep: **0**.
`FShaderCodeArchive.cs` only slices bytes (`Ar.ReadBytes(...)`). No shader disassembler to invoke.

### Route (d) — pip: skipped after one probe

`ERROR: No matching distribution found for directxshadercompiler` — no Linux wheel; no install loop attempted.

### Route (c) — structural walk (leaf + lead concordant)

Container anomaly (all 3): textbook DXBC header (`chunkCount@28`, table@32) does **not** parse
(3297: `totalSize_field=4980796 chunkCount=24641536` / `0x1780000` bytes `00 00 78 01`).
Chunks recovered by sequential FourCC scan. `DXBC@=65` (65 B UE pre-header) for all three.

| Entry (size) | SFI0 | ISG1 | OSG1 | PSV0 | HASH | DXIL | BC magic |
|---|---|---|---|---|---|---|---|
| 3297 (5825 B) | 109 | 114 | 199 | 220 | 293 | **315** | **332** |
| 3299 (5961 B) | 109 | 114 | 219 | 241 | 334 | **355** | **375** |
| 3300 (6233 B) | 109 | 114 | 200 | 222 | 315 | **336** | **356** |

DXIL headers: 3297 `44 58 49 4c 98 17 66 00 00 00 e6 05 00 00 10 80 17` (17 B, anomalous);
3299 `44 58 49 4c 94 17 00 00 66 00 00 00 e5 05 00 00 06 01 7c 17` (20 B, size 6036);
3300 `44 58 49 4c b4 19 00 00 66 00 00 00 6d 06 00 00 06 01 9c 19` (20 B, size 6580).
Declared sizes overrun file length (3299: end 6399 > 5961; 3300: 6924 > 6233).
BC-to-EOF lengths 5493/5586/5877 — none multiple of 4.

BC head (64 B, shared tail with clang control `...81 23 91 41 c8 04 49 06 10 32 39...`):
3297 `4243c0de210cdd050b82201381239141c80449...` · 3299 `4243c0de210c00dc050b8220130781239141c80449...` ·
3300 `4243c0de210c0064060b82201381239141c80449...` — genuine bitcode body under DXIL-variant header stock LLVM 23 rejects at bit 96.

Strings (meaningful only):
- 3297: `TEXCOORD10_centroid1`, `PRIMITIVE_ID`, `SV_PositionIsFrontFace`, `SV_Target`, `Main`;
  metadata `dx.shaderModel`, `ViewMaterialScene`.
- 3299: `SV_Position`, `VELOCTY_PREV_POS`, `SV_Target`, `MainPS`;
  metadata `dx.controlflow.hints`, `dx.shaderModel`, `ViewMaterialScene`.
- 3300: `SV_PositionIsFrontFace`, `SV_Target`, `MainPS`; metadata `dx.version`, `ViewMaterialScene`.

Explicit scans (ASCII + UTF-16LE, all 3 blobs): `HorizonFalloff`/`Horizon Falloff`/`Horizon`/`Falloff`/
`Zenith`/`Overall`/`NoisePower` → **0 each**. `$Globals` → **0 in PS trio** (leaf scan).
Per-parameter names absent by construction (prior lead, `_fresh_final_evidence.md` Task 1) — reconfirmed.

Raw float scan (whole blob, f32+f64; caveat: LLVM immediates are VBR-encoded, 0 raw hits ≠ absence in IR):

| Candidate | 3297 | 3299 | 3300 |
|---|---|---|---|
| 3.0 / 0.8484375 / 0.848437 / 0.85 / 1.0 / 0.5 / 650.0 / 2.0 | 0 | 0 | 0 |
| 0.0 | 4 (@13,4723,4724,4739) | 3 (@13,4904,4905) | 4 (@13,5047,5048,5063) |

Lead direct scan agrees (all candidates count=0).

**Functions present (string-level only):** `Main` (3297) / `MainPS` (3299, 3300); metadata groups
`dx.shaderModel`, `dx.controlflow.hints`, `dx.version`, `ViewMaterialScene`.
**Cbuffer field count/offsets: NOT recoverable** by routes (a)–(d). No `Material`/`View`/`Scene`
declarations beyond `ViewMaterialScene` string; `$Globals` absent in trio.
**Next step (new authorization):** DXC-class DXIL disassembler over the 3 BC slices, bounded by part
headers not EOF (declared-size overrun + non-multiple-of-4 anomalies above must be handled).

---

## TASK 2 — StateTree tick call graph: TERMINAL (registration chain resolved; tick body unanchored)

**Verdict: TERMINAL-tick.** The ctor slot solves to a *registration helper*, not an object ctor.
Vtable roots are now addressed (offline PE walk); tick semantics remain in engine bodies beyond this hop.

### Single Ghidra invocation (verbatim record)

- Command (run from `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/finalevidence2_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/finalevidence2_inv1_stdout.log -postScript FinalEvidence2ST.java`
- **Exit status: 0.** Wall clock **0:04.89**, maximum resident **723,064 kbytes** (≪ 8G cap).
- Script stdout: `FinalEvidence2ST done -> …/logs/finalevidence2_inv1.txt ok=3 fail=0`;
  log summary `decompOk=3 decompFail=0 distinct=3 budget=12` (9 slots unspent — no further
  in-bound candidate exists without a second hop, which the brief forbids spending here).

### Decompiled (3/12)

1. **`FUN_144f6cc60`** (34 B, ctor slot from registration stub `FUN_144f51e40`):
   ```c
   uVar1 = FUN_144f51e40();
   FUN_14122b850(uVar1,&PTR_s__OnPawnChanged_1480edef8,1);
   ```
   Registers `_OnPawnChanged` name on the class object. Stores no vtable, no defaults.
   First-bytes control: `48 83 ec 28 e8 d751feff 41b801000000 488d1582121803...` (file off `0x4f6c260`).
2. **`FUN_14122b850`** (439 B, one-hop callee #2): generic 16-byte-element array insert
   (grow/check via fields `+0x1f8/+0x1fc/+0x1f0`) — no tick logic. Callee #1 `FUN_144f51e40`
   is the known registration stub (prior pass; skipped, not re-spent).
3. **`FUN_144f5b6e0`** (108 B, base getter — the actual object-init path): calls
   `FUN_144c41910(puVar1,param_1)` (86 B base-init, **not decompiled** — second hop, out of bound;
   raw head `40 53 48 83 ec 20 48 8b d9 e8 e2010000...`, file off `0x4c40f10`), then writes:
   `*puVar1 = &PTR_FUN_1480ec3c8` · `puVar1[5] = &PTR_LAB_1480ec8e0` · `puVar1[0x15] = &PTR_LAB_1480ec920` ·
   `puVar1[0x20] = &PTR_LAB_1480ec950` · `puVar1[0x21] = &PTR_LAB_1480ec998` ·
   byte `+0x2f = 1`, byte `+0x2b = 0` (`undefined8*` indexing: `[5]=+0x28`, `[0x15]=+0xa8`, `[0x20]=+0x100`, `[0x21]=+0x108`).

Xrefs (record-only): ctor ← `0x149b186e4` DATA + `0x144f51e62` ANALYSIS;
base-getter ← `0x149b16ca4` DATA + `0x144f51ea7/eae` ANALYSIS; name/descriptor unchanged from prior pass.

### Offline vtable walk (python PE parse, no second Ghidra run; `capstone` absent — noted, no pip attempted post-spend)

- Root table `0x1480ec3c8` (file off `0x80eb7c8`): slot0 `0x144f5f660` is the **only** TAT-range
  (`0x144…`) slot in first 48; remainder are engine stubs (`0x140f814e0`/`0x140f815e0`, `0x141…`, `0x143…`).
  Slot0 raw head: `48 89 5c 24 08 57 48 83 ec 20 48 8d 05 57cd1803...` (file off `0x4f5ec60`) — **not decompiled**.
- Secondary table `0x1480ec8e0` (file off `0x80ebce0`, stored at instance `+0x28`): 17 TAT-range
  slots in first 48 — `+0x0 0x144f5d824`, `+0x40 0x144f5d830`, `+0x48 0x1442edee0`, `+0x50 0x14463e690`,
  `+0x58 0x144632e50`, `+0x60 0x144639480`, `+0x68 0x14463e5e0`, `+0x70 0x144f5d80c`, `+0x78 0x144c44d0c`,
  `+0x80 0x144639ca0`, `+0x88 0x144c43320`, `+0x90 0x144c432a0`, `+0xa0 0x144640ae0`, `+0xb8 0x144f5d818`,
  `+0xc0 0x144c44d18`, `+0xc8 0x144c43660`, `+0xd0 0x144f5f3d0`. Tables at `0x1480ec920/950/998`
  are shifted re-entries of the same region (deltas from root `+0x558/+0x588/+0x5d0`).
- RTTI COL probe **failed honestly**: `vtable[-1]` values `0x144f6be10`/`0x144c42400` parse to garbage
  COL fields (signature `0x195840fd28548` …); TD name not recovered by this route. Recorded, not pursued.

### Residual (TERMINAL)

Tick/trace semantics (`EStateTreeUpdatePhase::TickStateTree` body, task `EnterState` bodies) remain
unanchored — they live behind `FUN_144f5f660` (root slot0), the 17 secondary-table TAT slots, and
engine `StateTreeModule` bodies. **Next named targets for a future authorized pass:**
`FUN_144c41910` (base-init), `FUN_144f5f660` (root slot0), secondary-table slots above.
StateTree stays shadow-only (PORT_DECISION #442). This pass's one Ghidra shot is spent; do not re-run.

---

## TASK 3 — 132 structural waivers → terminal proofs (leaf `ses_da1b5f540ffejsYt8rMcDKJWTY`, lead-verified counts)

**Verdict: RESOLVED-as-terminal 132/132.** Every waiver row now carries either a quoted zero-hit
search record (TEST/GATE) or live git lines (DOC/DIFF/SHRAPNEL/process). Zero rows left bare.

### Domains + positive control (live)

`extracted/json/` (12,545 `*.json`, 708M) · `game/data/generated/` (91M) · KF clean pack exists.
Control: `rg --no-ignore -I -c -e 'BP_TATAcousticPortal' extracted/json/Audio/Audio_BPs/BP_TATAcousticPortal.json` → `50`;
tree-wide lines `4073`, files `8` — search domain proven live.

### Cluster search records (TEST/GATE: `rg --no-ignore -I -e "<stem>" extracted/json | wc -l`)

- **TEST-A** (14 stems: `test_review_baker probe_den_spawn probe_den_ui probe_p1_beams t08_material_checks
  test_hearing_ranges probe_statetree_shadow e2e_p2_parity test_t10_gameplay probe_w1c_void
  probe_lock_inventory probe_auto_exposure probe_t08_red test_shaders_wave2`): all `0`.
  Generated-domain spot: 4 stems `0`. Plus `run_tests:0`.
- **TEST-B** (9 stems: `test_wave3_parser test_parse_tables_lockdown_ambient_262 test_census test_parse_umg
  test_parse_materials test_check_consumers test_parse_collision test_parse_input test_manifest`): all `0`
  (3 domains spot-checked).
- **TEST-C/GATE-C**: `probe_den_ui:0 test_den_station_chain:0 w9_perf_ab:0`.
- **TEST-D** (15 stems: `test_hearing_ranges test_w7h_surface_hearing test_light_once test_w9p4_shadow
  test_w7s_loot_save test_t02_state_lifecycle test_w7s_loot_inventory test_t10_gameplay test_w9p2_locks
  test_interact_devices_wave4 probe_p1_doors test_steam_parity_333 test_batch2_b2_endgame_postmatch
  test_followup_341 test_respawn_wave1`): all `0`.
- **GATE-A** (22 stems incl. `capture_landscape run_final_gates retired_tests gate_manifest export_stamp
  measure_fps run_perf_matrix … code-quality dead-code check_export_presets`): all `0`, sole exception
  `sonar:1` = `extracted/json/Core/BP_TATPlayerController.json:1707 "_sonarPingSize": 1000.0`
  (unrelated UE property; generated domain `sonar:0`) — false positive assessed, proof stands.
- Generic-stem control: bare `t08:42` substring noise (`ClueFact.Contacts.Contract08…`) —
  confirms full-stem searches above were required and are valid.

### Git records (DOC/DIFF/SHRAPNEL/process, quoted trimmed)

```
git log --oneline -3 18d721b8
18d721b8 refactor: remove lockable_door script and related test; extract lockpick logic into LockpickTable
8dffef08 feat: implement bottle throwing mechanic and adjust loot collection tracking
eb4d2b0f Add interactive light fixtures and pickpocket fairy mechanics
18d721b8 … 20 files changed, 103 insertions(+), 3320 deletions(-)
8dffef08 … 3 files changed, 66 insertions(+), 5 deletions(-)
eb4d2b0f … 69 files changed, 4468 insertions(+), 1633 deletions(-)
db3ee7f2 … 143 files changed, 18966 insertions(+), 1706 deletions(-)
parent chain: 18d721b8←8dffef08←eb4d2b0f←db3ee7f2←00c1e58b; merge-base --is-ancestor ×3 → YES
git show 8dffef08:game/src/interact/loot_item.gd | grep prop_scale_kept_large → :12 var decl, :278 increment
git ls-tree --name-only 18d721b8 build/qa/ | grep run_p0[ab]_gates → (none; deleted in 18d721b8)
git ls-files docs → FIDELITY_GAPS.md + REWRITE_SUMMARY.md tracked at HEAD; REWRITE_SUMMARY absent at 18d721b8 (fatal cat-file)
git ls-tree 18d721b8 game/addons/breakpoint_mcp/ → 0 files; HEAD ls-files → 14 (added b0b4d095 2026-12-09)
probe_wick2/probe_wick_geom/probe_wick_measure → never added (diff-filter=A empty), absent on disk
probe_candle_capture.gd/probe_shift_tap_hold.gd → exist+tracked under game/tests/ at HEAD (audit-time untracked roots gone)
matrix line 1471: PR-02:37 bare `11`, empty Paths — no stem exists to search
git status --short (HEAD) → 37 lines, different set from audit-time dirty snapshot (row is time-local)
```

### Per-row proof table (every row ID explicit)

| Cluster record | Row IDs | n |
|---|---|---:|
| TEST-A | PR-08:20,21,132,133,190,191,192,194,195,197,199,201,202,205,207,208; LBL-08:13,15,16,25,27,439,440,441,442,443,444,445,446,447,448,449,450,451 | 34 |
| DOC-A | PR-08:124,128,130,131,134,135,136,137,138 | 9 |
| GATE-A | PR-08:22,200,250,306,307,311,312,313,314,315,316,317,320,323,324,325,405,406,407,408,409,410; LBL-08:29,31,34,35,36,37 | 28 |
| TEST-B | PR-01:81,211; LBL-01:158,159,160,161 | 6 |
| DOC-B | PR-01:131,221,239 | 3 |
| PROC-C bare | PR-02:37 | 1 |
| GIT-C topology | PR-03:20 | 1 |
| GIT-C dirty-tree | PR-04:77 | 1 |
| TEST-C | LBL-03:77,78,79 | 3 |
| GATE-C | LBL-04:547,548 | 2 |
| TEST-D | PR-06:218,256,260,262,264,266; PR-09:243,302,323,506; LBL-07:192,193,194,195,196,200,201,202,203,204,205,206,207 | 23 |
| DIFF-D | PR-09:77,79,80,81,226,229,327,328 | 8 |
| SHRAPNEL-D | PR-09:97,99,101,102,104,227,228 | 7 |
| DOCS-D | PR-07:235; PR-09:232,235,303,426,510 | 6 |

Arithmetic: A 34+9+28=71 · B 6+3=9 · C 1+1+1+3+2=8 · D 23+8+7+6=44 ·
**71+9+8+44 = 132 ✓** (type cross-check: TEST 66 · GATE 30 · DOC 18 · DIFF 8 · SHRAPNEL 7 · bare/process 3 = 132 ✓).

Honest caveats (leaf): (a) TEST-D/generated + full GATE-A/generated sweeps were subset-checked,
primary proof is `extracted/json`; (b) SHRAPNEL rows are audit-time WT state — at HEAD
`breakpoint_mcp/` is tracked and candle/shift probes tracked under `game/tests/`; waiver stands
as historical provenance, not current WT state; (c) `gh` not needed — git evidence sufficed.

---

## Invocation record + counts (complete)

- **HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **Ghidra:** exactly ONE invocation this pass (cmdline above; exit 0; wall 0:04.89;
  max-rss 723,064 KB; `ok=3 fail=0`, budget 12). Tasks 1/3 used zero Ghidra (python/rg/git only).
- **Writes:** sole tracked-file write `docs/re_validation/_fresh_final_evidence2.md` (this file).
  Scratch (`/tmp` only): `msky_extract/`, `dxil_leaf2/`, `dxil_lead2/`,
  `tat2_re_tools/ghidra_door/{scripts/FinalEvidence2ST.java,logs/finalevidence2_*}`.
  Zero `make`/Godot/gate runs; zero game-code edits.
- **Per-task verdicts:** Task 1 **TERMINAL-DXIL** (payload facts only; HorizonFalloff semantics
  undecidable; next step = DXC-class disassembler) · Task 2 **TERMINAL-tick** (ctor chain RESOLVED:
  registration helper + base-getter vtable roots `0x1480ec3c8/8e0/920/950/998` addressed; tick body
  unanchored behind `FUN_144f5f660` + 17 secondary slots) · Task 3 **RESOLVED-as-terminal 132/132**
  (66 TEST · 30 GATE · 18 DOC · 8 DIFF · 7 SHRAPNEL · 3 bare/process proofs).
- **Net counts:** RESOLVED 132 waiver proofs + 1 ctor-chain anchor · TERMINAL 2 legs
  (DXIL semantics, StateTree tick body) · tickets closed by pixels: 0 (no pixel task this pass).
