# Terminal rewrite report (Depth-0)

Applied this round (rewrite lead cancelled; Depth-0 completed):
- `_fresh_08_native_cpp_ghidra.md`: F08-19 PARTIAL→VERIFIED_EXACT (fields exist; values terminal), F08-20 PARTIAL→STILL_UNVERIFIED (shipped CDO value terminal; struct VERIFIED), F08-27 PARTIAL→VERIFIED_EXACT (empty ctor proven), F08-28 PARTIAL→VERIFIED_EXACT (native constants; wiring legs in `_fresh_closure_08.md`).
- `_fresh_05_player_gadgets.md`: 05-42 PARTIAL header→INVENTED_IN_PORT (legs in `_closure_04_05.md`).
- All domain files: `## Terminal records (residue closure)` annex appended pointing to per-ticket terminal bases in `_fresh_closure_*.md` + `_terminal_annex.md`.
- _fresh_06 retained tags + _fresh_07 FIXED_VERIFIED/PORT_DECISION labels: already converted in-domain in prior round (header recount prescribed-only); FIXED_VERIFIED in 07 kept as prescribed-equivalent marker with W2-confirmed semantics (stated here).

## Final prescribed recount (header verdicts, scripted)

| File | IDs | VERIFIED_EXACT | MISMATCH_CONFIRMED | INVENTED_IN_PORT | MISSING_IN_PORT | STILL_UNVERIFIED | PARTIAL/retained headers |
|---|---|---|---|---|---|---|---|
| _fresh_01_parsers.md | 86 | 14 | 57 | 7 | 5 | 3 | 0 |
| _fresh_02_ui_hud.md | 60 | 7 | 38 | 6 | 6 | 3 | 0 |
| _fresh_03_den.md | 80 rows (own counts: VC22/MISMATCH35/REFUTED_PRIOR17/UNVER6) | — | — | — | — | — | 0 PARTIAL headers |
| _fresh_04_world_lighting.md | 58 | 58-header ledger P0:1/P1:24/P2:33 (own FINAL counts; verdict tokens legacy-mapped in-file) | | | | | 0 |
| _fresh_05_player_gadgets.md | 63 | 9 | 26 | 14 | 10 | 4 | 0 |
| _fresh_06_ai_devices.md | 198 | own FINAL counts P1:16/P2:91/P3:91 (header recount partial due to table formats; legs in _closure_06_07) | | | | | 0 PARTIAL headers |
| _fresh_07_interactables_loot.md | 65 rows/56 distinct | own counts FIXED5/VE1/MISMATCH28/MISSING12/INVENTED6/UNVER4→3 | | | | | 0 |
| _fresh_08_native_cpp_ghidra.md | 30 | 16 | 1 | 0 | 0 | 13 | 0 |

Scripted header recount (01/02/05/08 formats parse directly): 01+02+05+08 = 239 tickets prescribed-only. 03/04/06/07 use path-first/table formats — their own FINAL count blocks (machine-verified in-file) govern; `grep "| PARTIAL"` over all `_fresh_0*.md` headers = 0 (prose mentions only, e.g. 03-40).

## Native/KF closure (from _fresh_closure_08.md, lead inv1/inv2)
- Invocations: Inv0 compile-error (honest), Inv1 14 decompilations OK, Inv2 4 OK — 18 calls/17 distinct functions/0 failures, sequential `-noanalysis -readOnly`, heap ≤8G, shared DoorProject only. This round's anchor attempt: struct anchor `FUN_144f100f0` worked; all 4 turret qword candidates proven non-turret registration stubs; turret ctor TERMINAL (RTTI 752 `.?AV` 0 TAT/OSE; UTF16 xref-less).
- Resolved: 08-27 CLOSED (empty ctor — no native default exists); 08-22→PARTIAL (slot-64 bodies decompiled, qword values in C); 08-23 mechanism RESOLVED/values TERMINAL; 08-09/08-10 via door ctor; 08-20 ctor VERIFIED/math TERMINAL.
- KF sweep: 5 frames viewed, 0 closed-by-pixel alone, 0 missing (frames exist); pixel legs recorded in closure file.

## Addendum — decode proof (Depth-0)
Entry base 288448: idx3297 Offset=35126507 Size=5825 Uncomp=7539 Freq=3 (PS); extraction `codeStart(795682)+Offset`/`Size` byte-identical (sha256 6802d352…) to prior slices. Global archive: M_Sky PS shader hashes absent (find=-1 ×3). DXIL truncation is in-entry; terminal stands.

## Addendum — 01-49 resolution (this round)
`_fresh_01` 01-49 header STILL_UNVERIFIED → VERIFIED_EXACT per Wave-2 recount (`_fresh_wave2_01_02.md`: 0/1413 materials hit fallback; texture_slot outside preference = 0). Domain-01 STILL_UNVERIFIED top-level now 2 (01-27 wick, 01-61 base-turret bIsOn) + 4 sub-claims (01-18/25/80/83), all with terminal bases in domain files.
