# Fresh audit scope inventory (Depth-0, Wave 0)
2026-12-09T22:27:10-05:00
1c8dc3cad4125025c8db3a3815ed2842c0b7889f
rewrite

## Commits since db3ee7f2
1c8dc3ca fix: apply Depth-1 final-fix #2 adjustments across various scripts for accuracy and clarity
54f1e527 docs: record Waves1-4 commit hash 42e87f59 in FINAL_FIX_SUMMARY
42e87f59 fix(waves1-4): execute RE/audit fixes + parallel gate rewrite
73fceb0f Update wave-2 status in RE validation documentation for accuracy and clarity
c243d8d5 Refine closure documentation and update vocabulary recount
393fbec9 Refactor RE validation vocabulary recount documentation for clarity and accuracy
9f969a1b Add closure documentation for unresolved tickets and terminal annex
648bd15b Add Closure 08 documentation for native C++ / Ghidra residual pass and new opencode configuration
daec71ff Add RE validation documentation for vocabulary normalization recount and weak-findings disposition
0db418cf Refactor code structure for improved readability and maintainability
9661eed9 fix: update verification statuses and finalize domain leaf completions in Wave-2 exhaustive report
b0b4d095 feat: add in-editor status/config dock for Breakpoint MCP
983c06c6 fix(wave5): candle SubUV pipeline, Den alignment, live-playthrough fixes, gate integrity
18d721b8 refactor: remove lockable_door script and related test; extract lockpick logic into LockpickTable
8dffef08 feat: implement bottle throwing mechanic and adjust loot collection tracking
eb4d2b0f Add interactive light fixtures and pickpocket fairy mechanics

## Working tree
?? docs/audit_post_rewrite/_fresh_scope.md
(clean if empty above)

## Diffstat db3ee7f2..HEAD
 267 files changed, 44810 insertions(+), 9502 deletions(-)

## Prior audit docs present (untrusted baseline)
docs/audit_line_by_line/:
01_ue5_parsers_tools.md
02_ui_menus_hud.md
03_den_hub.md
04_levels_lighting_weather.md
05_player_gadgets.md
06_turrets_evileyes_npcs.md
07_interactables_loot.md
08_tests_gates_build.md
appendix_file_inventory.md
appendix_native_door.md
appendix_re_extracts.md
INDEX.md

docs/audit_post_rewrite/:
01_ue5_parsers_tools.md
02_ui_menus_hud.md
03_den_hub.md
04_levels_lighting_weather.md
05_player_gadgets.md
06_turrets_evileyes_npcs.md
07_interactables_loot.md
08_tests_gates_build.md
09_rewrite_diffs_tech_debt.md
_fresh_scope.md
INDEX.md
_scope.md
_wave2_den_world.md
_wave2_depth0_verification.md
_wave2_interact_rewrite.md
_wave2_parsers_gates.md
_wave2_player_ai.md
_wave2_ui.md

docs/re_validation/:
01_parsers.md
02_ui_hud.md
03_den.md
04_world_lighting.md
05_player_gadgets.md
06_ai_devices.md
07_interactables_loot.md
08_native_cpp_ghidra.md
_cache_inventory.md
_closure_02_03.md
_closure_04_05.md
_closure_06_07.md
_closure_08.md
_coverage_matrix.md
_gap_closure.md
INDEX.md
_terminal_annex.md
_tickets.md
_unmapped_disposition.md
_vocab_recount.md
_wave2_exhaustive_01_04.md
_wave2_exhaustive_05_08.md
_wave2_verify_01_03.md
_wave2_verify_05_08.md
_weak_disposition.md

## Open issues
458	OPEN	[tracking] Wave-5 residuals: candle SubUV seating, HUD monolith split, CI log-evidence gap		2026-12-09T21:43:32Z
456	OPEN	[P1][audit] Den deco export empty (markers loop vs actors); candelabra/wall-light toggles unwired; lamp toggle leaves fill light on		2026-12-09T15:07:54Z
455	OPEN	[P1][audit] Gates: suite-96 fail-open consumption; 9/10 child launches unbounded; CI ratchet skips log evidence		2026-12-09T15:07:53Z
454	OPEN	[P1][audit] Loadout contract invented: fixed 5-slot array vs authored 1 Primary + 2 Secondary; zero stamina on dodge/dash		2026-12-09T15:07:52Z
453	OPEN	[P1][audit] StateTree shadow-only; _set_state timer clobber; Evil Eye never rotates; ward direct activation missing		2026-12-09T15:07:51Z
452	OPEN	[P1][audit] Client timeout banks locally; stale payout flags; no ally-revive producer		2026-12-09T15:07:44Z
451	OPEN	[P1][audit] Multi-slot containers truncated to slots[0]; display-case lock->smash bypass; cap-as-lock-level		2026-12-09T15:07:43Z
450	OPEN	[P0][audit] Sky rebuilt not ported: 650x radiance lift + veil stack substitutes authored C_Sky_Gradient		2026-12-09T15:07:41Z
449	OPEN	[P0][audit] Fog/ambient dual writers: profile scales overwritten by mission_controller on shipped maps		2026-12-09T15:07:40Z
445	OPEN	[P2] PORT COPY debt: 94 user-visible strings bypass localization entirely		2026-12-09T15:07:17Z
442	OPEN	[P2] AI: no targeting/knowledge/alarm event bus — 16 of 17 StateTrees cannot emit		2026-12-09T15:07:16Z
437	OPEN	[P1] Courtyard invisible walkable slab: landscape tiles at y=27 over entrance stairs (Guildhall)		2026-12-09T15:07:21Z
436	OPEN	[P2] Doors: leaf GLB bind silent on failure; two-sided flag coverage unclear for door leaves		2026-12-08T06:59:14Z
435	OPEN	[P2] Turret heads may double-spawn: loader head + GLB fallback adoption 0.01m pairing		2026-12-08T06:57:26Z
432	OPEN	[P3] H2-8 vine/ward barrier at Basement-Stairs doorway is approximate placement		2026-12-08T06:43:35Z
431	OPEN	[P2] H4-F8 46 Wwise events resolve prop-75 attenuation outside extracted curves -> null		2026-12-08T06:43:34Z
430	OPEN	[P2] H4-F5 24 of 25 tat_tuning sections have no runtime consumer		2026-12-08T06:43:33Z
429	OPEN	[P2] H4-F4 secret_switches producer overcount 12 vs 9 (+3 OSE components under secret rule)		2026-12-08T06:43:32Z
428	OPEN	[P2] H4-F2 base turrets with null starts_on coalesce to invented ON		2026-12-08T06:43:31Z
427	OPEN	[P2] H2-7 stash is one-use port policy vs authored multi-use prompt		2026-12-08T06:43:29Z
426	OPEN	[P2] H2-6/H4-F6 Guildhall weather routed on inferred gloomy (zero authored PresetOverrides)		2026-12-09T15:07:34Z
425	OPEN	[P2] H2-5 goo-valve persistent purple domes/puddle dressing unbuilt		2026-12-08T06:43:24Z
424	OPEN	[P2] H2-4 turret SearchCone reuses detector-card shader despite authored VolumetricScatteringIntensity 0.0		2026-12-08T06:43:23Z
423	OPEN	[P2] H1-10 civilian EQS flee + clue-giving unimplemented; flee is procedural away-vector		2026-12-08T06:43:22Z
422	OPEN	[P2] H1-9 endgame clock hard-codes KF13 > ladder > QG precedence while native precedence is UNPROVEN		2026-12-08T06:43:21Z
421	OPEN	[P2] H1-7 slithersap aim raycast travels 30 m on a sourceless affordance constant		2026-12-08T06:43:20Z
420	OPEN	[P2] H1-6 thief-vision highlight broadcast has no per-category routing		2026-12-08T06:43:18Z
419	OPEN	[P2] H1-5 baton VFX is a 0.55 m full-shaft cyan box; Steam is tip-electrode-only glowing while holstered		2026-12-08T06:43:17Z
415	OPEN	[P1] H2-1 guildhall foyer beams _17/_18/_20 dead: require=true, no power source in extracted data		2026-12-09T15:07:18Z
412	OPEN	[tracking] Body carry/drag mechanic missing in both port and shipped extracts		2026-12-08T02:24:41Z
285	OPEN	[REF4] Reference capture coverage: 18 KF moments unverifiable, newest run is a different mission	area:qa-gates, source:adversarial-audit, needs-remediation, priority:p3	2026-12-06T05:05:51Z
284	OPEN	[REF4] Per-scene lighting deltas vs UE 5.5: foyer/parlor +28.4%, safe room +87.3%, cooler and desaturated	area:rendering-lighting, source:adversarial-audit, needs-remediation, priority:p2	2026-12-06T18:46:31Z
282	OPEN	[REF4] Audio parity: UE menu is silent, loading not muted, countdown/VO cues mistimed or missing	area:audio-wwise, source:adversarial-audit, needs-remediation, priority:p2	2026-12-06T05:05:49Z
279	OPEN	[R3] Niagara: 84/120 systems never placed, renderers collapsed to additive billboards, 89 override incidences ignored	area:rendering-lighting, source:adversarial-audit, needs-remediation, priority:p2	2026-12-09T15:07:32Z
278	OPEN	[R3] ~175 gameplay-bearing TimelineComponents unported (135 goo, 12 vault doors, 10 secret bookcases)	area:level-nav-collision, source:adversarial-audit, needs-remediation, priority:p1	2026-12-09T15:07:31Z
277	OPEN	[R3] 205 of 213 authored montages never play; 317 notifies unused	area:gameplay-ai, source:adversarial-audit, needs-remediation, priority:p2	2026-12-06T18:46:25Z
276	OPEN	[R3] Port 58 missing authored abilities; reconcile 4 invented port tools	area:gameplay-ai, source:adversarial-audit, needs-remediation, priority:p1	2026-12-09T15:07:30Z
264	OPEN	[audit] media payloads: 6 silent plugin events, 3 dead RTPCs, 8 unbound videos, 2,248 unnamed bank events	area:audio-wwise, source:adversarial-audit, needs-remediation, priority:p2	2026-12-06T18:46:30Z
262	OPEN	[audit] unconsumed components: 821 security-lockdown, 1,711 ambient action nodes, 2,679 spawner overrides, 2 door pivots	area:ue5-re-data, source:adversarial-audit, needs-remediation, priority:p2	2026-12-06T18:46:28Z
254	OPEN	[playtest] zipwire mid-air release strands the player; invisible ceiling on Guildhall stairs; map table only animates one map	area:level-nav-collision, needs-remediation, priority:p1, source:playthrough-diff	2026-12-09T15:07:29Z
225	OPEN	[audit] TAT2-AV-UIPIXEL: crank gem nearly dark (lit=0.002) and prompt clipping	area:ui-hud, source:adversarial-audit, needs-remediation, priority:p3	2026-12-09T15:07:33Z
91	OPEN	[visual] black voids guildhall: 35x16m / 356x8m bubbles with zero lights at 160 budget	needs-remediation, source:playthrough-diff	2026-12-06T18:46:33Z
88	OPEN	[watch][P3] SkiaSharp CVE-2026-58641 re-evaluation on next upstream release		2026-11-30T22:47:11Z
87	OPEN	[watch][P3] Godot >4.7.2 migration watch (CVE-2026-110734/35/36)		2026-11-30T22:47:10Z
13	OPEN	[Deferred] Cleanout Heist live reference capture (Staff-mission capture is not the official route)	deferred, live-reference	2026-11-30T02:12:47Z
