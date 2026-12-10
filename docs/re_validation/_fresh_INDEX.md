# RE Validation — INDEX (fresh round synthesis, HEAD `32fd0e15`)

- **Mode:** read-only UE5.5 validation. No code edited; no make/CI/Godot run. Ghidra: ZERO new full analyses this round (single shared DoorProject reused; 08 file records 0 new invocations, cites prior inv1/inv2 decompilations).
- **Ground truth:** Steam exe sha256 `a774ee8f…5164` (matches caches); `extracted/json` 12,545 files; CXXHeaderDump 1050; usmap present. See `_cache_inventory_fresh.md`.
- **Inputs:** fresh audit `docs/audit_post_rewrite/_fresh_01..09.md` + `_fresh_wave2_*.md` (supersedes prior-round claims at `18d721b8`/`1c8dc3ca` where they conflict); prior `docs/re_validation/` retained as baseline only.
- **Wave-2 status:** COMPLETE (exhaustive) — `_fresh_wave2_01_02.md` (92L; 01 VE 14/14 CONFIRMED, 01-49 resolved, 02 prep-collapse CONFIRMED, 0 REFUTED in VE/UNVER sets), `_fresh_wave2_03_04.md` (121L; 03 VE 22/22, 04 VC 16/16, **2 fabrications caught**: D03-03 timeline-exists + F-04-44 EndDistance-exists @0x02CC), `_fresh_wave2_05_06.md` (129L FINAL; 05 VE 38 CONFIRMED/1 PARTIAL, 06 recounts exact, 1 refuted citation M8[curve][27]→[34]), `_fresh_wave2_07_08.md` (204L; 07 FIXED 6/6 CONFIRMED, 07F-38 closed-by-labelling; 08 TERMINAL 12/12 confirmed-honest, F08-17/30 overstated).

## Headline verdict

**Fresh-round tickets are overwhelmingly CONFIRMED by Wave-2 independent re-derivation (0 REFUTED in VE/UNVER sets except scoped corrections); remaining risk concentrates in (a) two user-reported UI defects now root-caused, (b) one live dash-seat REGRESSION, (c) terminal graph/native residue that available dumps provably cannot decide.** Of 772 fresh domain tickets (86+60+80+58+63+198+65+30 = 640 domain ids incl. D6 test-lane addenda; see totals note), modal verdicts are MISMATCH_CONFIRMED and VERIFIED_EXACT. Invention clusters unchanged: deny radii/dash constants, noise radii, sky exposure math, fallback env, glyph disc (now text-null), SessionSelect absence.

## Domain results (final counts as written in _fresh files)

| Domain | File (lines) | Tickets | Headline verdicts | Key proof routes |
|---|---|---|---|---|
| 01_parsers | `_fresh_01_parsers.md` (215) | 86 | VERIFIED_EXACT 14 · MISMATCH 57 · INVENTED 7 · MISSING 5 · STILL_UNVERIFIED 3 (W2: 01-49 resolved → 2) | Caps pre-write; locks lockdown 478/0 consumers; attestation clean; contracts 36/15 live |
| 02_ui_hud | `_fresh_02_ui_hud.md` (130) | 60 | VERIFIED_EXACT 7 · MISMATCH 38 · INVENTED 6 · MISSING 6 · STILL_UNVERIFIED 3 | **Prep scroll collapse CONFIRMED code-evident** (offset_bottom −708@720p); SessionSelect MISSING; glyphs exact/disc→null |
| 03_den | `_fresh_03_den.md` (137) | 80 rows | VERIFIED_CLEAN 22 · MISMATCH 35 · STILL_UNVERIFIED 6 (+17 REFUTED_PRIOR closures) | **Grow 1.15 vs authored 1.5** (BP_MapNode CDO; timeline exists — W2 correction); gramophone resync; candelabra scoped |
| 04_world_lighting | `_fresh_04_world_lighting.md` (341) | 58 | P0:1 · P1:24 · P2:33 (header verdicts prescribed) | Niagara blend_add P0 (census 376/100/92/5); falloff consumed `:253`; 0.03 calibration TERMINAL-derivation; M_Sky defaults VE/graph TERMINAL |
| 05_player_gadgets | `_fresh_05_player_gadgets.md` (170) | 63+M1–M8 | FIXED 17 · CLEAN 4 · REGRESSION 1 (05-44) · PARTIAL 20 · INVENTED 7 · MISMATCH 6 · MISSING 5 · UNVERIFIED 3 (W2 buckets) | DA/GE exact (0.65, mods); **05-44 dash overwrites smoke seat**; fairy CDO exact, hold/toggle legs; M1 headroom/M2 coyote |
| 06_ai_devices | `_fresh_06_ai_devices.md` (570) | 198 (197 distinct) | P1 16 · P2 91 · P3 91 | DT 8 rows exact; StateTree 21/459/467; starts_on fail-closed; #415 sourceless rechecked; eye 1.0s authored |
| 07_interactables_loot | `_fresh_07_interactables_loot.md` (184) | 65 rows/56 distinct | FIXED_VERIFIED 5 · VERIFIED_EXACT 1 · MISMATCH 28 · MISSING 12 · INVENTED 6 · STILL_UNVERIFIED 4→3 (W2) | Apartment grant absent; incorrect-key dead; pivots paired-not; KF104/extra-spawner/SummonBox fixed |
| 08_native_cpp | `_fresh_08_native_cpp_ghidra.md` (116) | 30 | RESOLVED 14 · PARTIAL 4 · TERMINAL 12 (W2: 12 CONFIRMED/2 OVERSTATED) | Door/FOV ctor decompilations (prior inv1/inv2); ELifetimeCondition map settled from header; RTTI turret route empty (752/.?AV 0 TAT) |

Totals note: domain ids sum 86+60+80+58+63+198+65+30 = 640 (D6 grew 137→198 with tests-lane addenda F06-175…198; D3 counts rows incl. REFUTED_PRIOR closures). GAP/WEAK/UNMAPPED closure files from prior round remain closed (`_gap_closure.md` 125, `_weak_disposition.md`, `_unmapped_disposition.md`) — not re-ticketed this round.

## Wave-2 adjudications (fresh verifier passes)
- **Fabrications caught (2):** `_fresh_03` D03-03 “no timeline exists” REFUTED (`BP_MapNode.json[39]` Scale TimelineTemplate 0.25s exists; linkage-to-grow PARTIAL, magnitude P1 unchanged); `_fresh_04` “no EndDistance field” REFUTED (`Engine.hpp:14639 @0x02CC` exists; value leg `FogCutoffDistance=20000000.0` real, scatter pin 0.167176).
- **Overstatements (3):** 07F-38 closed-by-labelling (PORT_DECISION exists `loot_inventory.gd:110-114`); F08-17 field-owner misattribution (ATATCharacterBase); F08-30 `0x40000000` immediate absent from cited logs.
- **Resolved this round:** 01-49 alphabetical-fallback dead (0 hits → resolved); F08-14 ELifetimeCondition ordinals settled from `CoreUObject_enums.hpp:132-150`.
- **Refuted citations (1):** M8[curve] element `[27]` → actual `[34]` (substance confirmed).

## STILL_UNVERIFIED residue — terminal records
Per-ticket impossibility proofs in domain files + `_terminal_annex.md` (prior round, still valid): cooked BP/UMG/StateTree graphs stripped (M_Sky dual-route proven); native bodies anchorless (turret ctor RTTI-empty proven this round); runtime/GPU-only legs (no execution by brief); KF frames not viewed per-ticket (viewed sets cited per ticket). No ticket was upgraded without primary evidence.

## Prioritized fix order (from ticket Actions)
1. Dash-seat regression 05-44 (refuse unseated dash) — live REGRESSION.
2. Prep scroll height (row 68: positive offset_bottom + visibility test) + authored titles (69).
3. Guildhall grow bind 1.5 (03-addendum) + ≥1.45× probe pin.
4. Movement M1 headroom crouch + M2 coyote/buffer.
5. Apartment grant path + incorrect-key wiring (07F-02…05, 56…58); co-op broadcast cap + HUD double-bank.
6. SessionSelect consumer build (02-21 producer exists); toast typed helpers.
7. Menu-env single owner; Base-preset curve binding; RectLight shadows.
8. Hearing fail-opens + turret memory-aim (06 P1s); devices producer exit-0 (F06-121).

## Hygiene / constraints evidence
- Writes only under `docs/re_validation/` (`_fresh_*.md`). No code edited; no make/CI/Godot run; Ghidra: 0 new invocations this round (prior inv1/inv2 reused, recorded in 08 appendix).
- Every VERIFIED_EXACT cites exact JSON path+property, CXXHeaderDump line, KF full path, or decompiled address — see domain files. Final sweep: no machine-local absolute paths in fresh files.
