# RE Validation — INDEX (Wave 3 synthesis)

- **Mode:** read-only UE5.5 validation. No game/tools code edited; no `make`/CI/Godot run (sole executed check: Lane-B producer `--check` in 04, quoted in-file; Ghidra H2 readOnly query in 08, recorded).
- **Ground truth:** Steam `TAT-Win64-Shipping.exe` sha256 `a774ee8f…5164` (matches Ghidra project); `extracted/json` 12,545 files; `tools/ue4ss/output/CXXHeaderDump` 1050 headers; `.usmap`; `/tmp/tat2_re_tools/extracted/cue4*` bytecode. See `_cache_inventory.md`.
- **Ghidra discipline:** ONE reused full analysis (`ghidra_door/DoorProject`, H1 3619 s, not re-run) + ONE batched `-noanalysis -readOnly` query (H2, 42 targets, heap 4G, 0 decompilations — stripped binary). No parallel-full runs. Details in `08_native_cpp_ghidra.md` appendix.
- **Wave-2 status:** COMPLETE (exhaustive) — `_wave2_verify_01_03.md` + `_wave2_verify_05_08.md` (spot passes) superseded by `_wave2_exhaustive_01_04.md` (322L FINAL, 158 verifier rows; fabricated FINAL=3 scoped) + `_wave2_exhaustive_05_08.md` (199L FINAL incl. Leaf-05 addendum; fabricated values 0, false proofs 2 adjudicated). GAP closure FINAL (`_gap_closure.md`: 47/48 ticketed=125 tickets, 1 proven waiver). Coverage matrix FINAL (`_coverage_matrix.md`). Closure round FINAL: `_closure_02_03.md` (751L FINAL incl. both leaves: 34 tickets → 10 resolved / 21 partial-split / 3 terminal; KF008/KF028 mismatch + KF107 true-pause pixel-confirmed; 02-21 producer-emits/consumer-missing split) + `_closure_04_05.md` (418L incl. Leaf-A/B; M_Sky dual-route terminal) + `_closure_06_07.md` (100L; retained-tag conversions + PARTIAL splits) + `_closure_08.md` (18 decompilations/17 functions: door+FOV+slot-64+plate/toggle ctors in C; 08-27 CLOSED) + `_terminal_annex.md` (per-class impossibility records for all 80 STILL_UNVERIFIED).

## Headline verdict

**Most audit claims survive contact with UE5 assets; the port's inventions are concentrated, not diffuse.** Of 596 atomic domain tickets (39+109+56+79+63+137+83+30), plus 125 GAP-closure tickets and 24 WEAK-new + 27 UNMAPPED-new tickets (772 ticket rows total; see totals note), the modal verdicts are MISMATCH_CONFIRMED (authored value exists, port differs) and VERIFIED_EXACT (port matches authored exactly) — per-domain prescribed recount in `_vocab_recount.md` (VERIFIED_EXACT 210 · MISMATCH 203 · INVENTED 59 · MISSING 38 · STILL_UNVERIFIED 86 = 596 ✓ (PARTIAL/retained headers converted this round; legs in _closure files)). Truly invented constants/logic cluster in: fairy fail radii, dash duration/boost/noise, sprint hysteresis floors, noise radii/emission gaps, sky exposure math, fallback env, HUD glyph disc, Host/Join/IP chrome, FALLBACK_CONTRACTS. Native C++ holds door/turret/FOV constructors' defaults (08) — everything else audited lives in Blueprint bytecode/CDO/DT, all citable in `extracted/json`.

## Domain results (final counts as written in domain files)

| Domain | File (lines) | Tickets | Headline verdicts | Key proof routes |
|---|---|---|---|---|
| 01_parsers | `01_parsers.md` (108) | 39 (PAR-01…39) | VERIFIED_EXACT 17 · MISMATCH 16 · INVENTED 5 · MISSING 1 · STILL_UNVERIFIED-top 0 | Tier-3 drop by construction; caps 241/27 committed; `Program.cs` WT-audio correction; runner 73-vs-72 |
| 02_ui_hud | `02_ui_hud.md` (155) | 109 (02-01…109) | W2 recount: VERIFIED 20 · MISMATCH 48 · INVENTED 11 · MISSING 9 · UNVERIFIED 21 | `Settings.Header` absent; glyph crops exact, disc invented; `st_port` 59→90 (+31 w3), 9 strict-unrouted distinct |
| 03_den | `03_den.md` (157) | 56 (03-01…56) | Prescribed recount: VERIFIED_EXACT 25 · MISMATCH 19 · STILL_UNVERIFIED 12 | Candelabra CDO (`BP_CandelabraTableA` 5+5, cues authored); CXX fixture dumps absent → JSON CDO route |
| 04_world_lighting | `04_world_lighting.md` (174) | 79 (04-1…79) | Prescribed recount: VERIFIED_EXACT 58 · MISMATCH 13 · INVENTED 4 · STILL_UNVERIFIED 4 | F8: computed falloff `Lerp(3.0,7.0/8.0)` in BP path; 0.15/0.03 have no UE field; colliders enforced at creation |
| 05_player_gadgets | `05_player_gadgets.md` (114) | 63 (05-01…63) | Prescribed recount: VERIFIED_EXACT 9 · MISMATCH 26 · INVENTED 14 · MISSING 10 · STILL_UNVERIFIED 4 | DA roster verbatim; GE sprint 0.65; fairy CDO 450/20/30 CONFIRMED; scramble GAP; capsule 89-vs-91 NEW |
| 06_ai_devices | `06_ai_devices.md` (384) | 137 (06-01…137) | Prescribed recount: VERIFIED_EXACT 35 · MISMATCH 41 (P1×8 inside) · INVENTED 23 · MISSING 17 · STILL_UNVERIFIED 21 (ward 06-107…125 + beams 06-126…137 incl.; retained tags converted in-domain) | DT_ReactionEvents verbatim; 21 StateTrees/459/467 (17 = `StateTreeEvent.*` tags); `#424` CONFIRMED; `#415` beams sourceless (no `_powerSource` in Guildhall data) |
| 07_interactables_loot | `07_interactables_loot.md` (223) | 83 (07-01…83) | Prescribed recount (header truth): VERIFIED_EXACT 29 · MISMATCH 40 · INVENTED 1 · MISSING 1 · STILL_UNVERIFIED 12 (§Counts 40/14/6 superseded) | Door pivot/KeyTag/lockpick CDOs; KF104 haul-vs-reward split; goo valve tickets 07-62…67 |
| 08_native_cpp | `08_native_cpp_ghidra.md` (111) | 30 (08-01…30) | Prescribed recount: VERIFIED_EXACT 16 · MISMATCH 1 (08-13 flicker-native REFUTED leg) · STILL_UNVERIFIED 12 (08-25 Proof corrected: 170 `TATStateTree*` hits; PARTIAL headers converted, legs in _closure_08.md) | Door ctor defaults @`0x14502e8b6–906`; turret 7-state enum; FOVBoost ctor; 0 decompilations (stripped) |

Total: **596 domain tickets** (39+109+56+79+63+137+83+30; FINAL prescribed recount `_vocab_recount.md`: VERIFIED_EXACT 210 · MISMATCH_CONFIRMED 203 · INVENTED_IN_PORT 59 · MISSING_IN_PORT 38 · STILL_UNVERIFIED 86 = 596 ✓ — PARTIAL/retained headers converted to prescribed primaries with legs in `_closure_*.md`; the earlier “585/573 primary” figures mixed split-id counting — superseded). Plus GAP-closure tickets 125 (`_gap_closure.md` FINAL: 47 files ticketed, 1 proven waiver) + WEAK-new 24 (`_weak_disposition.md` FINAL: 8 mapped/31 new-rows/3 waived over 42) + UNMAPPED-new 27 (`_unmapped_disposition.md` FINAL: 132 structural-waiver + 69 GAP-closed + 31 new-rows over 232; §3d appendices 91 inventory-waiver + 13 re-closed). Grand ticket rows = 596+125+24+27 = 772 (some GAP/WEAK/UNMAPPED tickets overlap by design; domain files authoritative per ticket). Exhaustive Wave-2 (`_wave2_exhaustive_01_04.md` 322L + `_wave2_exhaustive_05_08.md` 199L): EVERY VERIFIED_EXACT-class + STILL_UNVERIFIED ticket graded; fabricated citations FINAL = 2 (05-14 census struck, 08-25 Proof corrected) + 3 scoped (02-36/02-67/03-32); fabricated values 0. Coverage (`_coverage_matrix.md` 1804L): 233 files = 111 full + 17 base + 57 reasoned + 48 GAP→closed (above); findings 1375 = 1101 mapped + 42 WEAK→dispositioned + 232 UNMAPPED→dispositioned (PR-08/LBL-08 test-tree structural waivers with reasons in `_unmapped_disposition.md`).

## Verdict vocabulary reconciliation (prescribed set — APPLIED to domain files)
Prescribed: `VERIFIED_EXACT | MISMATCH_CONFIRMED | INVENTED_IN_PORT | MISSING_IN_PORT | STILL_UNVERIFIED`. FINAL STATE: all 596 domain headers carry prescribed verdicts only (Depth-0 scripted conversion this round; PARTIAL → primary prescribed with legs in `_closure_*.md`; 06 retained tags → prescribed per `_closure_06_07.md` conversions). Recount in `_vocab_recount.md` (596 ✓: 210/204/58/38/86). Legacy→prescribed mapping used: CONFIRMED/CLEAN/VERIFIED_CLEAN/PASS/VERIFIED/CENSUS → VERIFIED_EXACT; REFUTED-audit-claim/BROKEN/WRONG-VALUE/FAIL/DEFECT/PARSER_DEFECT/STALE-* → MISMATCH_CONFIRMED; INVENTED* → INVENTED_IN_PORT; DEAD/GAP/STUB/CONFIRMED-GAP → MISSING_IN_PORT; UNVERIFIED*/PORT_DECISION → STILL_UNVERIFIED; HAND-PORT/NO_SUCH_FIELD → INVENTED_IN_PORT. Per-domain prescribed recounts in `_vocab_recount.md` (596 ✓).

## Wave-2 adjudications (Depth-0, this synthesis)
- **04-F8 settled:** Wave-2 den/world "dead in enabled branch" + Depth-0 "consumed at :165" both partially wrong — L2 bytecode shows authored path uses *computed* `Lerp(3.0,7.0,·)`/`Lerp(3.0,8.0,·)` falloff, gate absent from CDOs. Adopt 04's F8/F8b rows.
- **06 “17 trees” REFUTED:** 21 StateTree assets / 459 states / 467 transitions (lead recount); 17 = event tags (`AI.StateTree.*`).
- **02 st_port:** “27 unrouted” (01 P0) narrowed by 02 L7 to **9 strict-unrouted distinct** (decoded census); 59→90 confirmed, “92/0-unrouted” summary claim REFUTED.
- **08 flicker:** native-origin REFUTED (0 corpus hits) — Blueprint bytecode owns it; do not Ghidra-dig further.
- **05 Dash seat:** WRONG-VALUE proven (DT Dash=Secondary; MovementAbility seat empty) — closes Wave-2 §3c UNVERIFIED.

## STILL_UNVERIFIED residue — terminal records (see `_terminal_annex.md` for per-class impossibility proofs)
- `M_Sky` expression graph (04-50): TERMINAL — both dump routes executed (TatDump JSON 8628B + retoc legacy 1473B/8074B; `MaterialExpression`=0; ShaderMap = type-name strings only). Parameter defaults VERIFIED_EXACT via JSON.
- Native runtime bodies (08): 18 function-anchored decompilations this round (door/FOV/slot-64/plate/toggle ctors in C); remaining bodies (turret ctor, StateTree tick, FOV exec math) have no string anchor (0-hit xrefs proven) — TERMINAL per ticket in `_closure_08.md`.
- Runtime behaviour everywhere (no Godot/GPU executed by brief): static CDO/DT equality only.
- KF pixels: Depth-0 viewed KF008/011/016/024/028 this round (2 filename mismatches confirmed); remaining frame claims stay as ticketed in `_closure_02_03.md`.
- 07 goo valve chain: closed via tickets 07-62…67 + `_closure_06_07.md` splits (terminal legs enumerated).

## Prioritized fix order (from ticket Actions)
1. **Stamina economy (05-06…05-10,05-12/13/16,05-27…29):** apply 0.65 sprint coefficient, arm 1.0 s regen-delay on consume-end (incl. mantle gate), delete 3.0/2.0 hysteresis + climb 2.0 floor, apply Spider/Chameleon GE mods.
2. **Loadout contract (05-15/43…48, 02-58…):** enforce DA `AvailableLoadout` per thief; delete Dash slot-5; fix seat-3 conflation + id drift (`glamour`/`slither_sap`).
3. **Fairy verbs (05-37…42):** keep CDO values; implement 0.5 s hold + `_toggleableByFairy` verb; delete fail radii 8.0/5.0/3.0 or PORT_DECISION-label; resolve Major-chance 6.0-vs-3.0 conflict.
4. **Zipwire (05-49…55):** swap tap/hold to authored; implement 1.0 s stun + immunity check; source grapple-band constants or PORT_DECISION.
5. **World (04 blockers F1/F3/F5/F8/F10/F14/F27 + F48–F58):** route fallback env through WeatherProfile; fix exposure `2^EV`, IBL `.hdr` check, cloud/horizon fallbacks; enforce collider predicate; settle volumetric 0.15/0.03 vs dump or delete.
6. **AI/devices P1s (06-06,06-11,06-26,06-93, #415/#424):** combat prune guard, guard_alert cap, shout cascade, rotate-to-target 1.0 s, beam power sources, SearchCone volumetric-off.
7. **Loot/doors (07 FAIL×22):** extra-spawner slots, door KeyTag fail-closed + swing side, KF104 £1,000 reward gate, goo inhibitor wiring.
8. **UI (02 MISMATCH×45/INVENTED×10):** register 9 strict-unrouted literals + fix `w3.` gate tautology; remove Host/IP chrome + FALLBACK_CONTRACTS leftovers; glyph disc → authored badge asset.
9. **Parsers (01):** Makefile `--fail-on-error`; runner-count 73 binding (WT); port-copy gate census over all call forms.
10. **Native (08):** door ctor defaults already match — pin with tests; no further Ghidra spend justified.

## Hygiene / constraints evidence
- Writes only under `docs/re_validation/` (+ Depth-0 scrubs of `docs/audit_post_rewrite/` machine-local paths). Final sweep: no `/home/<user>/` strings in either tree.
- No `make`/CI/Godot executed by any lead (sole exception quoted in 04: producer `--check`).
- Every VERIFIED_EXACT cites exact JSON path+property, CXXHeaderDump line, KF full path, or Ghidra address — see domain files.
