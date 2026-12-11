# TAT-2 Fidelity Coverage (1:1 rebuild tracker)

Source of truth: `$HOME/.local/share/Steam/steamapps/common/Thick As Thieves/`
extracted through `tools/tat-extract` (CUE4Parse, `EGame.GAME_UE5_5`).

Generated from `extracted/filelist.txt` (22,005 entries) and the current `extracted/` tree.
Re-run the census with the commands at the bottom.

## Sprint Wave-3 — bug-hunt P1 remediation + bounded parity lanes (2026-12-08)

Base `00c1e58b`; integration branch `feat/sprint-wave-3`; full per-lane evidence in
`docs/reports/sprint-wave3-20261208.md`.

- **H1-1 (RESOLVED, P1):** `_is_carrying()` ORed `GameState.carried_loot` with the held
  prop, so any pickup blocked dash/dodge for the rest of the heist
  (`thief_character.gd:3933-3939`, gates at `:3952`/`:3985`). Authored large-carry is
  slow-not-blocked (0.6 walk / 0.3 climb). Now gates on `carried_prop` only; penalties
  untouched. `test_carry_gating.gd`: `fails=2` → `fails=0`; suite 141 re-pinned (15 checks).
- **H1-4 (RESOLVED, P1):** grounded crank refunded `+1` grapple and cleared the cooldown on
  any completed hold. Now refunds only while `is_wire_hanging`. `test_w1a_zipwire_crank.gd`
  fail-pre `got 2, want 1` → `fails=0`; `M2_SUMMARY: fails=0`.
- **H4-F1 (RESOLVED, P1):** four consumers coerced `power.require == null` to `true`
  (alarm 181 / noise 136 null-require placements), disabling detection on any outage with
  no authored basis. One policy now: only explicit `require=true` gates; null is ungated.
  `DEVICES_POWER_SUMMARY: fails=9` → `fails=0`; `run_tests` 70.5 re-pinned to the 204
  explicit-true detectors.
- **H2-2 (RESOLVED, P1):** the invented per-shot cyan arc is gone
  (`fire_vfx.binding="unplaced"`; KF053 cyan is the guard baton); the KF051 muzzle flash
  stays. `BATCH3_C1 checks=41 fails=0`.
- **H2-1 (OPEN — data gap, recorded):** guildhall foyer beams `BP_Detector_LightBeam_C_17`
  `/_18` `/_20` author `require=true` with **no** `_powerSource` in extracted
  `Guildhall_Gameplay.json` (working beams serialize one). No source id invented; authored
  semantics keep them dark; pinned in `test_devices_power_defaults.gd`. Needs level-graph
  evidence or a frame-proven fail-open.
- **#254 stairs remainder (OPEN — Refs):** new `probe_stairs_headroom.gd` measures 1.82 m
  capsule clearance and pins **5** QueryOnly bush intrusions over stair runs
  (`violations=5 recorded=5`, `loader_dedicated_queryonly_layer=false`). The real fix is a
  dedicated QueryOnly layer plus a guard/civilian sight-mask audit, outside the lane's
  owned files.
- **#279 slice (PARTIAL — Refs):** mesh + ribbon authored payloads (85/35 renderers) now
  reach `info()`, and mask-acceptable mesh/ribbon textures bind through the same gate as
  sprites (catalogue binds 17 → 20). `NIAGARA_PROBE PASS` at `3695/3695`, 37 systems.
  Shape/trail instancing and light/decal/component remain recorded fallbacks.
- **#91 light voids (RESOLVED — desktop cap raised 160 → 193 by owner decision):** the
  Guildhall authors 914 accepted lights across 189 sixteen-metre bubbles. At the old
  160-light cap only 151 generic fair slots existed, so 35 bubbles had no light of their
  own. The owner chose option (b) from #91: raise the desktop cap. `DESKTOP_MAX_LIGHTS` is
  now **193** (187 non-protected bubbles − 3 already covered by forced gate lights +
  8 forced + 1 rect = 193); hero shadows stay 6, so the extra 32 lights are shadowless.
  Measured live after the raise (`probe_render_t07.gd`):
  `budget_total=193 generic_budget=192`, `authored_records=914`, `instanced=192 (21.0 %)`,
  `rooms 16 m: authored=189 | fair covered=187 (98.9 %)`,
  `void_16m_summary: uncovered=2 spill_covered=2 true_dark=0`,
  `void_16m_anypoint: bubbles=2 any_point_dark=0`, `T07_SUMMARY: fails=0`. The 2 remaining
  "uncovered" bubbles are the protected-only cells whose forced gate lights are never
  evicted, so every authored 16 m bubble is now lit.
  **Performance proof (same binary, A/B with `TAT2_LIGHT_BUDGET`):** `build/qa/perf_probe.sh
  1920x1080` under Xvfb, Guildhall (the only scene where the cap binds) measured
  `fps=12.4 mean_ms=80.90` at 160 lights and `fps=12.4 mean_ms=80.71` at 193 (+32
  shadowless lights) — no measurable cost. The Thieves' Den control loads 13 lights, so the
  cap never binds there and its run-to-run variance (29.2 vs 25.0 FPS) is host noise, not
  the raise. **Thermal caveat (owner-reported 2026-12-08):** this measurement host had a
  clogged fan and a 23 W CPU power cap, i.e. severe thermal throttling, so every absolute
  FPS figure above is a throttled lower bound, not a healthy-host result; the 160↔193
  comparison is still valid because both arms ran throttled on the same binary. The
  original 160-cap rationale ("~37 FPS") was measured under the same throttling, which is
  why the cap was unnecessarily tight; re-measure on a healthy host before using any of
  these numbers to tighten a budget again. No FPS floor exists in
  `tools/gate_ratchet.json` (only the wrapper contract `perf_guard_contract`), so no gate
  floor depends on the throttled figures.
  The void census also records the sampling artifact that made `true_dark=2` look like a
  defect at 160: the probe's single representative point is the first *authored* fixture
  while the planner judges at the first *prioritised* one, and a 16 m bubble is a volume;
  the additive `void_16m_anypoint` line measures the physical claim (no bubble is black at
  any authored fixture point).
- **#276 (probe added — Refs):** `probe_abilities_gap.gd` enumerates extracted GA/gear rows
  and dispositions the four historically invented tools as authored-backed; no removals.
- **#225 (NOT REPRODUCED — no change):** headless repro shows the gem amount and slice
  selection track visibility exactly (0.002 → authored slice 18) and the crank prompt fits
  its box; `CRANK_GEM_VERDICT not-reproduced`. Pixel adjudication still needs the P5 GPU
  capture (**not verified**).
- **H3-2 / H3-8 (RESOLVED, tagged):** both 480 s endgame fallback sites carry
  `PORT_DECISION` with the KF13 > ladder > QG > fallback precedence cite and warn once;
  `test_endgame_precedence.gd` `fails=0 checks=11`. Settings window-mode defaults aligned to
  the save factory default `windowed_fullscreen`.
- **T4-14 (PRE-EXISTING defect, fixed test-side):** the e2e positive control could never
  pass after the #383/#401 objectives gate (contract row deploys with objectives incomplete,
  so no completion row is written) and its hardcoded `+625` ignored the authored per-map
  contract reward. Reproduced identically on unmodified `00c1e58b`. Now completes the live
  objectives and asserts the banked invariant (`money_taken == score + reward`,
  `best_score == 625`). No production change.

### TimelineComponents: consumed vs recorded-only (2026-12-08)

`tools/parse_tables.py` emits 85 authored Blueprint timelines / 96 float tracks /
261 keys (`gameplay/timelines.json`, #439). Consumers now read their authored
length instead of a hard-coded number:

| Consumer | Authored record | Value |
|---|---|---|
| `goo_pipe.gd` crank | `BP_GooPipe_C` `CrankTimeline` | 1.0 s |
| `vault_door.gd` slide | `BP_VaultDoor_SlidingDouble_C` `Timeline` | 8.0 s |
| `ladder_truck.gd` extension | `BP_LadderTruckA_C` `LadderExtensionTimeline` | 5.0 s (LengthMode: length 0, span in key times) |

**Recorded-only — the authored timeline exists but the port has no consumer to
drive**, so these stay unported rather than approximated:

- `BP_BookcaseB_C` / `BP_Manor_Bookcase_Cabinet_C` — 0.5 s `XRotation` door swing
  (bookcases are handled by `loot_container.gd` state, not an animated timeline).
- `BP_Manor_SecretBookcaseDoor_C` — 2.0 s `DoorRotationAlpha`; its bust switch
  `BP_Manor_SecretBookcaseDoor_AttachedSwitch_C` — 3.0 s `BustRotationAlpha`.
- `BP_SlidingGateDoubleBase_C` — 5.0 s `GatePositionAlpha` (no gate script exists).
- `BP_SwingingDoor_C` — 0.75 s shake (no door-shake path).
- `BP_DoorWard_Ward_C` — 0.5 s wiggle (no ward-wiggle path).

Each is a small wiring job once a consumer exists; none of the values are
invented, they are simply not yet driven.

## Wave 5 review-thread fixes — civilian cooldown, progression NaN guard, parse_settings authored_by_tier, stash device prompts, escape-name seam (2026-12-07)

Branch `audit/wave2-integration-20261207` (this checkout); targeted checks only, no `make check-fast`/full gates per orchestration (long-form gates run pre-PR only). All fixes are parser-truth-preserving: extracted values flow verbatim, no new invented mechanisms.

- **Civilian cooldown/scan separation (RESOLVED, review thread):** `_physics_process` reset `escalation` to `Fresh` whenever `_calm_cooldown` expired, even mid-FLEE/DOWNED (`game/src/ai/civilian_npc.gd:501-503` pre-fix). Now WANDER-only (`mode == Mode.WANDER`); FLEE/COWER/DOWNED never arm the cooldown so a stale expiry cannot clobber a newer escalation. Separately, `_scan_for_thief` no longer early-returns on `_calm_cooldown > 0.0` — cooldown decay and scan eligibility are decoupled, scans use the elevated row while the cooldown ticks. New suite `game/tests/test_review_c1_civilian_cooldown.gd` (3 checks): stale cooldown keeps FLEE=Vigilant, keeps DOWNED=Drowsy, calm WANDER still resets Fresh. Verbatim: `REVIEW_C1_CIVILIAN_COOLDOWN SUMMARY: fails=0 checks=3`.
- **Progression loot-multiplier NaN guard (RESOLVED, review thread):** `difficulty_loot_multiplier` returned any stored numeric pair value (`game/src/core/progression.gd:284` pre-fix); a NaN/Inf in generated JSON would propagate through XP awards. Now requires `is_finite(float(pair[1]))`, matching `_number()`'s own finiteness pattern (`:162`); non-finite values fall through to the documented 3.0 fallback. No behavior change on live data. Suite `test_w9_progression.gd`: `W9_PROGRESSION SUMMARY: fails=0`.
- **parse_settings slot_cost_port derivation (RESOLVED, review thread):** minor/major were hardcoded `{"minor": 1, "major": 3, "quest": 1}` (`tools/parse_settings.py:402` pre-fix) while `slots_ini["authored_by_tier"]` (ini `[TATLootSettings] DefaultLootSlotSize` indexed by `ETATLootType`, live `[(0, 1), (1, 1), (2, 3)]`) sat unused one screen above. Now `minor`/`major` read from `authored_by_tier`; quest keeps explicit port cost 1 (no ETATLootType member). Output byte-identical: `parse_settings: CHECK PASS (1 file(s) identical)`, `slot_cost_port: {'minor': 1, 'major': 3, 'quest': 1}`.
- **Stash confirm device-aware prompts + result-screen cancel (RESOLVED, review thread):** `show_stash_confirm` hardcoded `[X] Deposit / [B] Cancel` (`game/src/ui/hud.gd:1470` pre-fix) while `_input` accepts KBM F/ENTER/KP_ENTER + ESC. Now `_stash_confirm_deposit_text()`/`_cancel_text()` route pad through `InputGlyphs.prompt` and KBM through `[F]`/`[ESC]` literals (single source of truth for panel + `_input`), refreshed on `device_changed` via `_refresh_stash_confirm_text()`. `show_result` now `_resolve_stash_confirm(false)` before banking so a pending callback can never fire post-payout or overlay the result. `test_wave2_lane_e.gd` D3 assertion updated to the device-aware contract (was asserting hardcoded `[X]`/`[B]` on KBM — itself the bug). Verbatim: `WAVE2_LANE_E PASS checks=33 fails=0` (pre-fix lane run: `fails=13` across D3/D8/D10/toast prompts; post-fix `fails=0`, all 33 green). Touch-only users: `mobile_touch_ui.gd` dispatches through input actions (`interact`/`pause`), which the confirm handlers already consume — no separate touch path needed; verified by code read, not a touch-device run (not verified on hardware).
- **Escape-name active-gate seam (PARTIAL, review thread; routing unresolved):** `_endgame_escape_name()` was per-map static with no route awareness. New `mission_controller.active_escape_gate_name()` returns the first active (summoned, unexpired, uncollapsed) gate's `ST_EscapeNames` key — basement gates included — with `""` pre-summon fallback to the authored per-map row (R20: live route now resolves through `st_upper` like the fallback). LIMIT recorded: the seam returns a fixed per-map English name (`GH.secondfloor` / `OM.Secondfloor.Stairwell`) without reading the gate's route, and the HUD prefers the live value over the table lookup — route data and authored per-gate text remain unused. Suite `test_wave2_lane_c.gd`: `WAVE2_LANE_C SUMMARY: fails=0 checks=20`.
- **Verified-against-live, no change:** S2-07 stash/HUD-confirm (headless bypass is by design — `_deposit_stash` `:640-641` keeps the direct path when no HUD seam exists; confirm coverage lives in lane_e D3 + S2-07 value assertions); stash-reach revalidation (no use consumed until confirm — correctly scoped out); lock-0 clamp (already `clampi(...,0,...)` in both `loot_container.gd:200` and `swinging_door.gd:140`; thread asked for pre-change proof testing, out of scope); co-op credit / mission-XP (`_finish_run` already passes `objectives_complete` through, `record_contract_complete` owns the gate; display-only `post_match_ui.gd` edit would be wrong).

Verification (targeted only, serialized, `pgrep -a -i godot` empty before each):
`scripts checked: 338, broken: 0`; `REVIEW_C1_CIVILIAN_COOLDOWN SUMMARY: fails=0 checks=3`; `WAVE2_LANE_E PASS checks=33 fails=0`; `WAVE2_LANE_B_SUMMARY: fails=0 checks=21`; `W9_PROGRESSION SUMMARY: fails=0`; `W10A2_CIV_SUMMARY: fails=0 passed=23 total=23`; `WAVE2_LANE_C_SUMMARY: fails=0 checks=20`; `WAVE3_CURVES_INTERP_SUMMARY: fails=0 checks=9`; `parse_settings: CHECK PASS (1 file(s) identical)`.
- **Lane A reintegrated without reflow (2026-12-07):** Den BACK glyph fix re-applied as single-line edits after the shared-checkout bulk reflow broke string attribution (395->377 routed). Post-fix: `WAVE2_FIX_A_SUMMARY: fails=0 checks=26`, compile `339/0`, audit `399 total / 397 routed / 292 authored` (attribution intact).
- **E2E reds root-caused to stale assertions, not regressions (2026-12-07):** full-gate `e2e` stopped at 3 fails / 308 / 311. (1) `T2-13-C` expected full-Max revive (300); authored contract is `REVIVE_MAX_FRACTION 0.3 x HealthMax` (`thief_character.gd:1116,1121`, `GE_SetPlayerAttributesAfterRecoverFromDowned`) — updated to `0.3 x max_health` (90 on the 300-Max rig). (2) `S2-07` drove `stash.interact(null)` on the live mission where the HUD opens `show_stash_confirm` and waits; the e2e now confirms via `mission_hud._resolve_stash_confirm(true)` before asserting (unit-level D3 covers the panel itself). (3) `S2-20` expected `victory` on a cleanout resolve with no objectives; the shipped D2 axis (`mission_controller.gd:331-334`, `contract_info` same split in `_on_coop_run_resolved`) is `escaped` for incomplete objectives — updated, banking/idempotency/no-credit assertions unchanged. Post-fix e2e tier: `SUMMARY: fails=0 passed=311 total=311`.
- **Lane D reintegrated without reflow (2026-12-07):** clue-reader `InputContext` modal (`clue_reader_ui.gd`: `CLUE_READER_MODAL_ID` + LETTER-shaped disabled set, push on open / pop on close + `_exit_tree`; the `thief_character.gd:995-997` comment admitting no modal binding is now resolved). Map overlay Lane D string claims verified already-routed at HEAD (17 `st_text/st_upper` routings, vault/container/door/stash/toast per the lane's D2 evidence) — no map file change needed, reflow dropped. `WAVE2_LANE_D_SUMMARY: fails=0 checks=36`, `BATCH3_C2_MAP_CLUES_LOCKPICK PASS checks=62 fails=0`, `W4_UI_SUMMARY: fails=0 checks=47`, compile `343/0`, audit `399/397/292`.
- **Lane B reintegrated without reflow (2026-12-07):** guard `_smoke_blocks` mission-group failover (`guard_ai.gd`, probes/external spawners with `level_ctrl == null` now resolve via the `mission` group like turret/civilian gates); sap radii split into one const per authored CDO field (Puddle Radius 200 cm vs InhibitableActorSearchRadius 150 cm); KO durations evidenced (GuardKnockoutDuration 300/180/90, civilian 60/Drowsy); astral invisibility labeled PORT_DECISION on all four gates. Body-carry investigated MISSING in both port and shipped data (no `BodyCarry`/`Carry_Body` ability in `AbilitySet_Player_Base.json` or `Gameplay/Tools/`; only `GA_CarryTargetThrow` + large-carry penalties) — GOALS G2 body-carry claim needs a producer/contract decision, recorded not fixed. `WAVE2_FIX_B_SUMMARY: fails=0 checks=22` (pre-fix lane run: `fails=9` across smoke/sap/KO/astral; post-fix `fails=0`), `WAVE2_LANE_B_SUMMARY: fails=0 checks=21`, compile `342/0`, audit `399/397/292`.
- **Lane C reintegrated without reflow (2026-12-07):** `level_loader.gd` reverted outright (1,072+/239-, zero functional lines — pure whitespace). D7 power-gating (`turret` + `ward_zone` require-null/false semantics, verified live: 478/478 turrets `require=false` with 223 sourced; 143 wards `require=null`), D13/SF-07 turret honesty, beam/goo/ward/weather prose re-applied as compact comments. `WAVE2_FIX_C_SUMMARY: fails=0 checks=22`, compile `340/0`, audit unchanged at `399/397/292`.

Not verified: `make check-fast`, `make gate-ratchet`, `build/qa/run_final_gates.sh`, E2E tiers, `runtime_smoke`, GPU captures, `make run` (no human watcher), touch hardware.

## Wave 4 parser lane — GA/GE census, Niagara ParameterData decode, AnimNotify map, UMG classification (2026-12-07)

Branch `feat/wave4-parser` (private-data worktree `TAT-2-wt/wave4-parser`); suite `tools/test_wave4_parser_census.py` (29 checks) + `tools/test_wave4_producers.py` (181 checks). No generic ability/effect parser or UMG layout engine was built; no ability payloads were invented.

- **GA/GE census (DEFERRED with exact counts):** live extracted census is **181 `GA_*.json` + 180 `GE_*.json`** (361 dumps). The ledger-only census in `tools/parser_ignored_params.json` (`unparsed_ue_systems`) already listed all 181 GA files; this lane adds the missing sibling **`gameplay_effects` with all 180 GE files** (sorted, live-equal, pinned by both suites), with the per-constant `parse_gameplay.py` exceptions named in its reason (GE_Stamina_Regen, GE_Disguise_Cooldown/Active, GE_Melee_RangedAttack_Cooldown/Shock, GE_GrantPlayerDowned_Duration, GE_PostReviveCooldown, plus GE_HealthPickup via parse_spawners). Both systems stay `carried`: a dedicated ability-system producer with runtime consumers is still required.
- **Niagara ParameterData (DECODED for plain types):** `ExposedParameters.SortedParameterOffsets` (byte offset/name/type) + `ParameterData` (little-endian byte list) is plainly structured. `tools/parse_vfx.py` now decodes NiagaraFloat/NiagaraInt32/NiagaraBool/Vector2f/Vector3f/NiagaraPosition/Vector4f/LinearColor defaults onto `exposed_parameters[].default` (269 of 287 offset entries across 120 systems), leaving the 18 reference/data-interface entries (Object/MaterialInterface/Texture/StaticMesh/NiagaraDataInterface*) at `default: null, default_decoded: false`. Anchors pinned in the suite: NS_SmokeBomb ParticleScale=1.0, NS_AntiStealth_TripwireEffect BeamBrightness=40.0/BeamEnd=[600,0,0], NS_LootStash Closing=true. Niagara compiled graphs/VM bytecode remain untranslated (loop duration still null for all 120 systems).
- **AnimNotify consumption map (documented + pinned):** `anims_meta.json` carries 3,594 notifies = 1,860 classified into 17 named classes + 1,734 empty-class (name-only). Runtime consumption (`game/src/player/anim_notify.gd` + callers): only `AnimNotifyState_CombatHitbox` (95) is polled (`windows_for`/`arm`/`hit_time` defaults, via `guard_ai.gd`/`thief_character.gd`). `FOOTSTEP_CLASSES` (`AnimNotify_Footstep_Previewable_C` 1,313 + `AnimNotify_Footstep` 8) is declared in anim_notify.gd but referenced by no other game/src file — declared, not consumed. The other 14 named classes (444 notifies: AkPlayerEvent 205, ForceControllerRotation 83, TransitionToLocomotion_C 45, CombatAnimationEnd 18, CombatMontage 17, WorldInteractCamera_C 16, GameplayEvent_C 14, CombatAnimationStart 12, CombatAutoAim 11, ToolAnimationEvent_C 11, MotionWarping 5, ToolAnimationEvent state 3, PlayMontageNotify 3, FOVBoost_C 1) are unconsumed by the runtime. No payloads were invented; payload fields already in anims_meta are untouched.
- **UMG classification (REFERENCE-ONLY):** 225 extracted `BPUI_*.json` == 225 generated `ui/layouts/*.json` (`tat2.umg/1`). No game/src file loads a `ui/layouts` path; `tools/consumer_allowlist.json` classifies `ui/layouts/**` as `blocked_on_team` (owner `ui`) and `tools/check_consumers.py` passes on that basis (its stem-literal heuristic counts 4 layouts as runtime-read — BPUI_GamepadButton/BPUI_MainMenu/BPUI_ToastWidget/BPUI_MapToolDisplay widget *names* in hand-written UI — which is why the blocked count reads 221, not 225). Building a UMG layout consumer remains the ui lane's work.

Verification (targeted only; no `make check-fast`/full gates): `tools/test_wave4_parser_census.py` → `PASS: 29 checks`; `tools/test_wave4_producers.py` → `PASS: 181 checks`; `tools/parse_vfx.py` regenerated in-worktree (`Parsed 120 Niagara systems`, census `{'decoded': 269, 'undecodable': 18, 'total': 287}`; `--check` → `parse_vfx: CHECK PASS`). **Normalize needed: YES for `tools/parse_vfx.py` on the main checkout** (producer output `game/data/generated/vfx/systems.json` is gitignored; audit-baseline stamp refresh is the integrator's step — not run here).

## Wave 3 parser lane — curve interp, loot slot enum, StringTable census, coverage (2026-12-07)

- **`eval_curve` InterpMode (RESOLVED):** `GameData._eval_keys` now honours authored UE RichCurve modes — per-key `RCIM_Constant` hold (standalone curves), **row-level** `ERichCurveInterpMode::RCIM_*` inheritance (CurveTables; previously lerped, e.g. `CT_AIStats.GuardKnockoutDuration` read 240 at x=1.5 instead of the held 300), `RCIM_Linear` lerp, and `RCIM_Cubic` Hermite over authored `LeaveTangent`/`ArriveTangent` (zero-tangent ⇒ UE smoothstep, matching `light_probe.gd`'s own call site). Tangents/modes were already emitted by `parse_curves.py` (no producer output change; docstring corrected). No-mode keys keep the legacy lerp. Pre-fix `test_wave3_curves_interp.gd` measured `fails=4 checks=9`; post-fix `fails=0 checks=9`.
- **Loot `slot_cost` major=3 (CONFIRMED AUTHORED):** `ETATLootType` order resolved from `tools/ue4ss/output/CXXHeaderDump/TAT_enums.hpp:600-605`: `None=0, MinorLoot=1, MajorLoot=2, MAX=3`. `DefaultGame.ini [TATLootSettings] DefaultLootSlotSize[0..2]=1/1/3` therefore authors minor=1, **major=3**; the DT `SlotSizeOverride=1` rows are the unused override (`UseSlotSizeOverride=false` everywhere). `parse_settings.py` now maps the ini array by that order (fail-closed on length mismatch), emits `authored_by_tier`, and drops the false `port_decisions.major_slot_cost` label. Quest has no enum member (`DT_LootInfo_Quest` rows are MinorLoot×15/MajorLoot×30 types); port quest-tier cost 1 is retained and labelled as such.
- **StringTables 57 vs 54 (CENSUS ARTIFACT, no gap):** extracted carries 57 `StringTable` exports; 54 live under `tables/StringTables/`, and the other 3 are emitted by `parse_tables.py` at package-relative paths — `Gameplay/Clues/ClueSets/St_Clues_TextReplacement.json` (9 entries), `Gameplay/Loot/Data/ST_LootInfo.json` (58), `Maps/OldManor/QuestGraphs/ST_Missions_OldManor_Clues.json` (86). Generated-by-type count is 57/57; counting only the `StringTables/` directory undercounts. Pinned in `tools/test_wave3_parser.py`.
- **Parser-coverage census extension (parse_curves DONE; tables/gameplay/vfx DEFERRED with reason):** `parse_curves.py` now emits `parser_coverage/parse_curves.json` (the #287 pattern): exactly 4 unemitted fields measured (`AdjustBrightness`/`AdjustSaturation`/`AdjustVibrance` on `C_Sky_Gradient`, `bIsEventCurve` on 3 nested BP defaults), all Tier-1 reviewed in `parser_ignored_params.json`; key/channel fields are fully copied. `parse_tables.py` (4,895 lines, 75 functions, ~15 derived emitters), `parse_gameplay.py` (23 readers over dozens of BP/DT sources) and `parse_vfx.py` (recursive Niagara struct walk) have no single consumed-field allowlist to diff against — a faithful census needs per-emitter consumed sets, a dedicated audit per producer, not a byproduct loop. Deferred to a follow-up census wave; not claimed as covered.

## Wave4-visual — StateTree seam, Niagara renderer kinds, GI/exposure/IBL (2026-12-07)

Targeted headless runs only on `feat/wave4-visual` (base `b2610847`); no `make`
full gates and no GPU capture in this lane. No default was flipped in any of the
three areas.

- **StateTree — writer spike audited against the hand FSM; no emitter wired, no
  promotion.** Census re-measured by `test_w9p4_statetree.gd`
  (`W9P4_STATETREE_SUMMARY: fails=0 checks=214`):
  `authored=17 emitted=1 unemitted=16 enter=3 transition=89 total=92`.
  The one live emitter remains `StateTreeEvent.StimChange` from
  `guard_ai._hear()` (labelled PORT INFERENCE in `statetree/events.gd`).
  `test_w9p4_shadow.gd` (`fails=0 checks=65`) re-proves shadow is inert
  (`off_sig == shadow_sig`, `dev_off_shadow=0.000000000`) and that the writer
  spike diverges (`dev_patrol=0.255`, `writer_moves=221 writer_advances=2
  writer_holds=18 writer_step_max=0.0213`).
  Writer-vs-FSM blockers (measured in `writer_spike.gd` vs `guard_ai.gd`
  `_move_ai`/`_patrol_service_waypoint`): (a) straight-line steering, no
  `NavSteering.step_towards` fail-closed behaviour at closed doors/walls;
  (b) no authored `WaitSeconds` dwell and no authored facing yaw;
  (c) non-NEUTRAL alertness holds position — the writer replaces `_move_ai`
  wholesale (`guard_ai.gd:1669`), so SUSPICIOUS/ALERTED/SEARCH/COMBAT movement
  is lost, not delegated; (d) hardcoded `9.8` gravity instead of the guard's
  own; (e) only `ST_Patrol` `Move To Point`/`Move To Broken Point` drive
  movement, and no smart-object/EQS/VO/alarm path exists.
  Unemitted tags and the exact blocker per group (gate counts from
  `guard_behavior.json`; producer evidence from `build/qa/w9/p4-re-statetree.md`
  §4.3–4.4 and the raw `extracted/json/AI/StateTrees/**` dump):
  `TargetChange` ×48 — producer is the native targeting component (not in the
  dump; "almost certainly" only), and the port has no targeting-group/knowledge
  subsystem, so mapping "spotted" → `TargetChange` would be a new inference;
  `GameplayTagChange` ×10 — a controller tag listener exists in the dump, but
  no per-gate tag value is serialised and port FSM states are not gameplay tags;
  `ReactionRoleChange` ×4 (2 enter + 2 transition) — payload struct
  `TATAITargetingEvent_ReactionRoleChanged` is proven, but the port's
  `ReactionRoles` has no such payload/extraction task; `DistractionEvent` ×2 —
  payload proven, but `STT Distraction Smart Objects`/EQS distraction consumer
  absent; `ConversationEvent` ×2 + `ConversationEvent.Response` ×1 — send
  sites `ST_Guard[70]`/`[77]` are proven, yet `TargetNPC` is null in the
  template (bound from the conversation event) and the port has neither a
  conversation system nor a cross-NPC runner registry (`civilian_npc.gd` has
  no shadow runner at all); `ShareTarget` ×1 — send site
  `ST_Subtree_Flee[14]` proven, `TargetNPC`/`TargetToShare` likewise bound and
  unimplemented; `SharePartnerLost` ×1, `Civilian.Flee` ×1, `ClueChange` ×1 —
  civilian trees with no civilian runner; lockdown tags ×5
  (`LockdownEvent`, `AbandonLockdown`, `LockdownHoldPosition`,
  `LockdownNewAlarmGuard` ×2, `LockdownGuardLeaving`) — no lockdown/alarm-guard
  registry in the port; `ReactionEventEnd` ×1 — no standby-reaction registry.
  Promotion therefore stays blocked on, in order: a targeting/knowledge/event
  bus, writer nav+dwell+yaw parity, and non-NEUTRAL delegation. Defaults
  unchanged: `TAT2_STATETREE=off`, `patrol` fails closed without
  `TAT2_STATETREE_WRITER=on`.
- **A9/A10 knowledge + targeting (2026-12-11, swarm audit at `fe6d81a8`+dirty):**
  **A9 Fixer claimant — BLOCKER (registry half only).** `ReactionRoles.claim_fixer`
  (`reaction_roles.gd:305`) has zero guard callers; `swinging_door.announce_saw_incorrect_object`
  (`swinging_door.gd:1249`) itself has zero callers outside tests, and `set_broken`
  (`swinging_door.gd:232`) likewise. Authored chain is fully dump-proven:
  `extracted/json/AI/Data/DT_ReactionEvents.json` row `SawIncorrectObject`
  (Fixer max 1, grace 0.0, target `/Script/TAT.TATSwingingDoor`) →
  `ST_Guard` `Patrolling →(TargetChange + MainTargetingGroupMatches
  AI.Targeting.Actor.IncorrectOrBroken + ShouldReactToIncorrectObjects)
  React to Incorrect or Broken Object` → `Extract Target From Targeting Group`
  → VO/LookAt/Delay → `Set Individual Knowledge AI.Knowledge.Observed`
  (Broken) or `IndividualKnowledge.IncorrectObjectRecentlySpotted` (15 s) →
  `STT Use Smart Object` (`SmartObjects.Type.ResolveIncorrectState`) →
  `IndividualKnowledge.IncorrectObject.CantReach`; consideration
  `DA_TargetingConsideration_IncorrectOrBrokenActor.json` gates on
  `Status.Broken|ResolveIncorrectState` + visible + NOT knowledge-known.
  **Missing, so no claimant is writable without inventing semantics:** (1) the
  native targeting component that emits `TargetChange`/populates targeting
  groups is not in the dump (`FIDELITY_GAPS` TargetChange ×48 note above);
  (2) the port door carries no authored correct-state model — no expected
  open/closed state and no `ResolveIncorrectState` smart-object slot in
  `configure`/records, and `is_broken` has no producer; (3) `TATKnowledgeComponent`
  (`extracted/json/AI/Components/BP_TOWKnowledgeComponent.json`, native
  `/Script/TAT.TATKnowledgeComponent`) exposes only BP call names in the dumps
  (`RememberExplicitTargetToShare`/`ShareRememberedTarget`/`HasTargetToShare`
  via `extracted/json/AI/StateTrees/Tasks/Knowledge/STT_*.json` +
  `STC_HasKnowlewdgeToShare.json`) — no memory lifetimes, partner radius, or
  share semantics. Closer: group #89 (guard_ai claimant) with #442 (event bus);
  do not wire sight→Fixer on invented correct-state definitions.
  **A10 targeting considerations — producer FIX landed, consumer BLOCKER.**
  `tools/parse_state_tree.py:build_leaf` now emits `targeting_tag`,
  `target_type`, and the verbatim `Considerations:[{enabled,input_name,
  response_curve,evaluation_condition}]` (36 over the 9 DAs) that the dump
  authors (`extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_*.json`);
  regression `tools/test_parse_producer_re.py::test_r17_targeting_leaf_carries_consideration_wiring`
  (red pre-fix: `targeting_tag is None`; green post-fix, suite 9 passed) and
  `tools/check_logic_data.py` pins tag+wiring+total=36. Still zero consumers in
  `game/src/` and the native per-input scoring equation is unrecovered
  (`docs/loop/cycle4_correctness/r2_receipt_targeting.md` R-17: MinDistance
  binary-only, evaluators UNRESOLVED) — wiring a consumer now would invent the
  weighting; it stays shadow-only under #442 with the data now carried.
  **StateTree shadow inertness re-verified live:** `guard_bindings.gd:194-195`
  `mutates()=false`, `bindings.gd:105` same, `shadow_runner.gd:104-105`
  `enabled()` is shadow-only and `:155-160` patrol refuses+returns null;
  `guard_ai.gd:585` attaches the runner read-only, `:1895-1900` ticks it after
  the hand FSM `_move_ai` (sole movement authority, #442). No writer path runs.

- **Niagara renderer kinds — census plumbing fixed (CODE); per-kind deferral
  unchanged and now measurable.** `niagara_library.gd` dropped the producer's
  `renderer_kinds` when building its runtime record, so the loader's
  `niagara_fallback_<kind>` census (`level_loader.gd` `_spawn_level_niagara`)
  silently stayed at zero for every kind. The field is now carried verbatim
  (`tools/parse_vfx.py:316` emits sorted distinct renderer types).
  Regression added to `test_r1_niagara_status.gd`: pre-fix
  `R1_NIAGARA FAIL checks=29 fails=1` (all 37 placed systems dropped the
  field), post-fix `R1_NIAGARA PASS checks=29 fails=0`;
  `probe_niagara.gd` still `NIAGARA_PROBE PASS`.
  Placed census (37 systems, 3,695 placements; one count per placement per
  distinct kind, as the loader counts): `sprite` 3,439 placements / 31 systems
  (full: authored sprite when mask-acceptable, else procedural falloff);
  `mesh` 789 / 14 (**authored mesh instanced through the level MultiMesh path**:
  748 placements / 11 systems resolve to real geometry, 3 systems counted as
  `niagara_mesh_missing` billboards; surface keeps the system tint material by
  PORT_DECISION because the authored material graph is not reproducible);
  `ribbon` 521 / 7 (single tinted quad: the dump carries only material +
  `uv_distribution`, no point/trajectory data, so a trail cannot be authored;
  several use the unresolvable `/Niagara/DefaultAssets/DefaultRIbbonMaterial`);
  `light` 156 / 4 (honoured as one budgeted OmniLight3D per system);
  `component` 15 / 1 (`NiagaraComponentRendererProperties` carries no child
  actor/material in the dump, so there is nothing to spawn); `decal` 0 placed
  (2 catalogue systems).
  `NS_WardZone_Shards` (80 placements) has `renderer_kinds=[]` and zero
  catalogue renderers, so it censuses nothing and keeps the tint/size fallback.
  No authored-sprite fallback improvement was made for mesh/ribbon: their
  `sprite_texture` is the material's normal/albedo pick, not a billboard
  sprite — e.g. placed mesh-only `NS_Moth` (30) carries `T_Moths_N.png`
  (`texture_slot=normal`) and `NS_Chimney_Plane` (6) carries
  `T_ChimneyPipesA_D.png` (`albedo`); binding either as a quad would be
  invented imagery. Catalogue totals (120 systems by kind): sprite 98,
  mesh 41, ribbon 21, light 16, decal 2, component 1.
- **GI / exposure / IBL — annotations verified, defaults NOT flipped;
  capture-proof checklist recorded.** GI (`weather_profile.gd` `gi_mode()`):
  default `ssil`, `TAT2_GI=off|ssil|sdfgi` opt-in; `sdfgi` is annotated
  unmeasured on the 60 FPS desktop gate and the authored
  `LumenDiffuseColorBoost` is not emitted by the producer yet; SSAO default ON,
  `TAT2_AO=off` is a diagnostic A/B switch only. Exposure
  (`auto_exposure.gd`): default `fixed`, `TAT2_AEM=fixed|model|meter`; the
  meter attaches only under `meter` and is NAN headless — verified by
  `probe_auto_exposure.gd` (`AEM_PROBE: fails=0 passed=77`). IBL
  (`cubemap_loader.gd`): default `off`, `TAT2_IBL=ambient` measured energy
  `0.001540` vs the `0.16` flat substitute (darkens interiors by design) —
  verified by `probe_cubemap.gd` (`CUBEMAP_PROBE: fails=0 passed=51`).
  Serialized capture proof still required before any flip (one Xvfb/GPU job at
  a time, `pgrep -a -i godot` empty first, never wrap `run_final_gates.sh` in
  an outer flock):
  1. Baseline capture at a fixed pose with all levers unset; record mean/p50/
     p95/%dark against the same-pose Steam reference frame.
  2. One lever at a time at the identical pose/light/time (warm-up frames
     discarded): `TAT2_GI=sdfgi`, `TAT2_GI=off`, `TAT2_AO=off`,
     `TAT2_IBL=ambient`, `TAT2_AEM=model`, then `TAT2_AEM=meter` allowing the
     ~20 s adaptation and logging the `TAT-2 AEM meter:` residual lines.
  3. Per capture record image stats plus frame-time cost (`sdfgi` and the
     meter must pass the desktop perf gate, not just look better).
  4. Flip a default only if a lever beats baseline on pre-registered criteria
     and passes perf; otherwise keep the default. Quote verbatim logs.
  5. After any flip, rerun `probe_cubemap.gd`, `probe_auto_exposure.gd`,
     `probe_render_t07.gd` and the script-compile check.
  Status: **not verified by GPU capture in this lane** (no GPU captures by
  dispatch); annotations and headless probes only.

## Steam Full-Mission Reference Findings (`clip_20261203_steam_full`, 2026-12-03)

Ground-truth ingest of the `37:35.75` official Steam `Vault Heist` (`Steal Warburg Effigy`, build `1.5.148559`) playthrough in `docs/reference/clip_20261203_steam_full/` (`110` keyframes `KF001`–`KF110`, `40` contiguous segments `S01`–`S40`). Key port discrepancies verified against `game/src/` (full detail in `docs/reference/clip_20261203_steam_full/PORT_FINDINGS.md`):

- **SF-01 (CRITICAL) — Knockout / Respawn vs. Instant Failure — RESOLVED (branch `feat/steam-parity-333`, suite 151 `STEAM_PARITY_333_SUMMARY: fails=0`, 40 checks):** Steam truth is a 5 s `Time Until Respawn: 0:04..0:00` → `[X] [HOLD] RESPAWN` at the safe room (blocked with `An enemy exists within the safe room, wait for them to disperse`), a compass skull counter, and physical loot drops (`<Player> dropped the <Item>!` + `Quest objective is no longer complete.`) for recovery. Port now: `_on_player_downed_started` arms the window and `_tick_respawn_delay` opens it at 5 s of bleed-out remaining (`downed` at zero is only the safety net; the 10 s authored `GE_GrantPlayerDowned_Duration` is untouched); `GameState.record_knockout` / `drop_carried_loot_for_knockout` own the counter + bag clear + quest revert (Cleanout tracker follows the reduced haul; revert toast only on a real re-open); `hud` routes the Steam timer (`ST_HUD.RespawnTimer`), hold prompt (`InputGlyphs.prompt("interact", ...)` + `ST_HUD.Interact.HoldAction` + `Respawn`), disperse line (`sources.json`), `☠`/`☠ xN` skull, suppresses the stale `0:00` readout while the window is open, and queues KO lines on the authored toast stack (`show_stacked_toast`); disperse scan skips `KNOCKED_OUT` guards via `get_alert_state()`; respawn pose is the post-`_snap_player_to_ground` standable pose (re-snapped on teleport); dropped large-carry keeps `is_large_carry`. Green guard silhouette VFX (KF069) remains open (invented-shader risk, no authored material proven). `e2e_s2_cleanout` and `test_t02_state_lifecycle` now drive `_finish_run("capture")` directly (same banking assertions) since KO is no longer a capture path.
- **SF-02 (HIGH) — Key Inventory & Vault Door:** Official Steam build tracks distinct named keys (`Guildhall Key`, `Vault Key`), shows `Already Have Key` on repeat pickpocket, gates vault doors with `Requires Vault Key to Unlock`, and toasts `You opened the vault!`. Port (`game/src/interact/lockable_door.gd:24-27`) excludes `CanBeLockpicked == false` key-only doors (`BP_VaultDoor_Sliding_C`) because *"the port ships no key inventory"*.
- **SF-03 (MEDIUM) — Stash Deposit Toast:** Official Steam build toasts `<delta> worth of loot added to the stash (now <total>)` and pays out under `ILL-GOTTEN GAINS → Stashed Cash`. Port (`game/src/ui/ui_toast.gd:74-76`, `game/src/ui/hud.gd:1118-1120`) toasts `"You stashed the {MajorLootName}!"` per major item only.
- **SF-04 (HIGH) — Warburg Effigy & `2ND FLOOR EXIT`:** Taking the Effigy adds `£2,500` carried loot, toasts `Quest objective is complete! (for now)`, starts `2ND FLOOR EXIT 19:57` (`20 min`), and awards `+ £1,000` mission bonus at extract.
- **SF-05 (MEDIUM) — Sequential Post-Match Flow:** Official Steam build transitions `2ND FLOOR EXIT` portal → black spectate screen → `LOADING...` → `MISSION SUCCESS!` haul screen → `XP BREAKDOWN` (`Level 4`, `94/500 → 244/500`) → Den return. Port (`game/src/ui/hud.gd:2502-2516`, `game/src/ui/post_match_ui.gd:200-286`) uses an inline `PostMatchPanel` with an optional `XP BREAKDOWN` modal.
- **SF-06 / SF-10 (MEDIUM–HIGH) — Carry/Drop (`[LT] DROP`) & Goo Pipes (`[X] TURN VALVE`):** `game/src/player/thief_character.gd:3520-3524` (`_is_carrying()`) has no physical prop carry/drop (`[LT] DROP`, `KF091`), and `game/src/devices/device_layer.gd:35-38` leaves `"goo_pipe"` as a deferred data-only marker (`KF110`, `#278`).

## Bughunt Final (M12) — Full 72-Gate Sign-Off (`2a626c2b`, 2026-12-07)

- **Merged bughunt scope:** prep typos allowlist (#399), M06 #368–#372 (#400), M05 #373/#374/#381–#383 (#401), M07 #375–#378/#386 (#402), M11 #391 (#403), M04 #361–#365 (#404), M08 #379/#380/#387–#390 + #254 map-table (#405), M09 #357/#384/#385/#98 (#406), M10 #355/#356/#239/#313 (#408). Suites 194–200 registered. All bughunt issues closed except the #254 stairs remainder below.
- **Full 72-gate serial verification (`2a626c2b`, measured code head):** first run stopped at `e2e_errscan` — merged-HEAD e2e log measured 24 ERROR lines (lambda 13 + inside-tree 10 + RID leak 1), below the tamper minimum 31, because the material-null class measured 0 after the M09 #385 guards. Reviewed re-pin (no regex widened, no ceiling raised): e2e material allowlist line deleted, e2e ceiling `33 -> 26`, tamper min `31 -> 24` in lockstep across `e2e_errscan.sh`, `errscan_minima.json`, `gate_ratchet.json`, and the H-H29b pin. Rerun: every gate `exit=0` except the in-run `gate_ratchet` (exit 1 by design until poststamp); `E2E_ERRSCAN PASS e2e=25/26 e2e_a2=0/2 run_tests=5/8 new=0`; `compile` `332 / 0`; `run_tests` `417` PASS / `0` FAIL; `m2` `22` PASS; `e2e` `311 / 311`; `audit` `12664/12703` PASS; `gate_manifest` `tracked=194 reachable=156 retired=38 orphans=0`; `string_audit` `routed=389 authored=285 invented=104`. Poststamp + strict ratchet check PASS. Full report: `docs/reports/bughunt-final-20261207.md`. `make run` not verified (no human watcher).
- **Ratchet re-baseline:** `compile.checked 323 -> 332`, `run_tests.passes 408 -> 417`, `gate_manifest 185/147 -> 194/156`, `literal_greps.sh_files 60 -> 62`, `string_audit.routed/authored 387/282 -> 389/285` (single-line prompt calls restored in the M07 UI files after #409 review; invented ceiling retained 112, live 104), errscan pins per above. `measured_on=2a626c2b`.
- **OPEN — #254 stairs ceiling (recorded, not fixed):** sweep found only authored `SM_sf2_bush_03` QueryOnly box elements (owners 154/155 over `SM_StairsCity6x2m` owners 141/143, clearances 1.53–1.99 m vs 1.82 m capsule) above the Guildhall stairs. Root cause: loader keeps QueryOnly shapes on layer 1 (documented RE-A1 B5 risk) and the player collision mask (1|4|16) collides with them; not coalescing (stair exemption exists) and not producer data (HidingSpot profile, Pawn=ECR_Ignore). Proper fix needs a dedicated QueryOnly layer in the loader plus sight-mask updates (guard/civilian rays) — a mask-wide audit outside the bughunt owned sets. #254 zipwire and map-table sub-items are fixed; the issue stays open for this remainder.

## Final Remediation Batch D — Full 72-Gate Sign-Off (`84d35ccb`, 2026-12-06)

- **Resolved (`docs/final-remediation-batch-d`):**
  - `goo_pipe.gd` & `vault_door.gd`: bound authored `mesh_materials.json` PBR materials via `LevelLoader._get_mesh_and_shape`, clearing `A2-WHITE`.
  - `e2e_s2_cleanout.gd`: `S2-19` updated per `AGENTS.md` Rule 3 to accept blank cells on absent Matchmaking/Co-op rows matching UE 5.5 / Steam `KF105` ground truth.
  - `probe_turret_tracking.gd`: `SPOTTED_COLOR` aligned with `security_turret.gd` orange/amber beam colour (`#337`); `probe_den_ui` aligned at `DEN_UI PASS checks=11 fails=0` across runner, ratchet checker, and `tools/gate_ratchet.json`.
  - `run_final_gates.sh`: `_gate_body` stages logs to `${log}.running` and atomically moves after `_safe_output_file`.
  - `e2e_errscan`: lockstep reduction (`run_tests` ceiling `580 -> 10`, tamper min `482 -> 5`, `LARGE_LOG_MIN_LINES["run_tests"]` `3000 -> 1800`) documenting Wave 0 `INF-C01` (`ce6c7d50`) eliminating all `570` font `ERROR:` lines.
- **Full 72-gate serial verification (`84d35ccb`):** `FINAL_GATES PASS head=84d35ccb1b679a0dde3f8b4f184c1b585ad88212 gates=72` (`72 / 72` `exit=0`; `compile` `323 / 0`; `run_tests` `408` PASS / `0` FAIL; `m2` `22` PASS / `0` FAIL; `e2e` `311 / 311`; `e2e_a2` `22 / 22`; `e2e_p2` `17 / 17`, `unexpected_fail=0`; `e2e_errscan` `e2e=32/33 e2e_a2=1/2 run_tests=10/10 new=0`; `audit` `12664/12703`, `AUDIT PASS`; `texture_cap` `offenders: 0`; `string_audit` `routed=387 authored=282 invented=105`; `gate_ratchet` `GATE_RATCHET: PASS`). Full report: `docs/reports/wave6-final-remediation-20261205.md`. `make run` not verified (no human watcher).

## Final Remediation Batch C — Audit LOW (`H-L01`–`H-L10`) & Wave 5 Carried (2026-12-06)

- **Resolved (`feat/final-remediation-batch-c`):**
  - `H-L06`, `H-L08`, `H-L09`: `loot_inventory.gd`, `loot_stash.gd`, `power_source.gd`, and `npc_clue_actor.gd` now route all interact prompts through `InputGlyphs.prompt("interact", ...)` on single source lines; legacy `[E]` expectations in `test_personal_quest_settle.gd`, `test_spider_runtime.gd`, `test_batch3_c2_map_clues_lockpick.gd`, and `test_w7s_loot_inventory.gd` updated to `InputGlyphs.prompt("interact", ...)`.
  - `H-L01`–`H-L05`, `H-L07`, `H-L10`: `civilian_npc._on_noise_record` suppresses noise when `player` has `astral_active`; `hud.gd` removes unreferenced `lockpick_bar` stub; verified `thief_character._enter_downed()` resets and `ladder_truck.gd.uid`; retained `game_state.gd`/`vfx_manager.gd`/shader symbols still consumed by tests/QA probes.
  - Wave 5 carried: `ward_zone.gd` symmetric `activate`/`deactivate`/`set_active` + `power.require` wiring; `security_turret.gd` `SearchCone` visibility, global aim basis, power/cull/death gating; suites `189`–`191` registered in `game/tests/run_tests.gd`.
- **Gate:** `p3_string_audit.py` (`COVERAGE routed/total=1.0000`), `make check-fast` (`scripts checked: 323, broken: 0`, `SUMMARY: fails=0`, `AUDIT PASS`), `make test-producers`, `make gate-ratchet` (`GATE_RATCHET: PASS`).

## Final Remediation Batch B — Review Follow-ups `#341`, `#343`, `#348` (2026-12-06)

- **Resolved (`feat/final-remediation-batch-b`):**
  - `#341`: `thief_character._update_thief_vision` clears guard silhouettes before category restore on disable; `_physics_process` & `can_act()` share `_is_gameplay_modal_open()` including `hud.is_clue_reader_open()`; `test_audio_parity_282_264.gd` awaits `_test_loading_silence`; `test_m2_player.gd` requires `settle_elapsed >= 0.2` and `settle_stable >= 3` with explicit convergence failure.
  - `#343`: `level_loader.load_sublevels_async` re-checks `_async_parent_alive` around every `await` and marks `aborted = true` / `valid = false`; `mission_controller.start_contract` skips setup on aborted/invalid results; `_spawn_dropped_loot` casts from `0.8 m` waist height to avoid low ceiling slabs; `guard_ai._service_combat` verifies live `ReactionRoles` Chaser claim before keeping `COMBAT_ROLE_CHASER`; `thief_character._enter_downed` clears hold state and calls `_end_astral()`.
  - `#348`: `hearing_occlusion.closed_door_at` checks `SwingingDoor` actual leaf collision state (`_leaf_disabled` + `should_disable_leaf`) rather than target `is_open`; `thief_character.apply_stagger` clears `dash_timer`/`dodge_timer`; `test_followup_341.gd`, `test_followup_343.gd`, `test_followup_348.gd` registered as suites `186`–`188`.
- **Gate:** `p3_string_audit.py` (`COVERAGE routed/total=1.0000`), `make check-fast` (`scripts checked: 320, broken: 0`, `SUMMARY: fails=0`, `AUDIT PASS`), `make test-producers`, `make gate-ratchet` (`GATE_RATCHET: PASS`).

## Wave 0 finite audit loop — inflight findings resolved (2026-12-04)

Wave 0 of `docs/PROMPT_OPENCODE_TEAMWORK_AUDIT_LOOP.md` repaired the
`feat/parity-batch-all` inflight union described in
`docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md`. Evidence
and the exact gate output are in `docs/reports/wave0-20261204.md`; the gates
were measured once on the integration branch (`5cdf216a`) with
`make check-fast && make test-producers && make gate-ratchet`
(`scripts checked: 295, broken: 0`, `SUMMARY: fails=0`, `AUDIT PASS`,
`GATE_RATCHET: PASS`).

| Audit id | Status | Commit / evidence |
|---|---|---|
| `INF-C02` (duplicate `var _timing`, 31 broken scripts) | RESOLVED (union) | `5d142036` union; compile `295/0` |
| `INF-C01` (suite 65 / 70.6 / 88 / 156 / 164, fd-null flood, producer pin, audit stamp drift) | RESOLVED | `60b19119` (88/164), `54f508fc` (156/fd), `3fefcf8b` (producer pin), `5cdf216a` (65/70.6/w60_hud/INF-M08); full run `fails=0`, fd-null `0` |
| `INF-H01` key tags `Item.Key.Buildings.*` | RESOLVED | `3fefcf8b`; `B1_KEYS_VAULT_GOO_SUMMARY: fails=0 checks=101` |
| `INF-H02` live-extraction spectate sequencing | RESOLVED | `54f508fc`; b2 `B2.47a/B2.52a` |
| `INF-H03` post-match level-up bar / focus | RESOLVED | `54f508fc`; b2 `B2.62a/B2.69a/b` |
| `INF-H04` xray belt-key / guard silhouette callers | RESOLVED | `60b19119` (silhouette), `ae6ba2c4` (belt key) |
| `INF-H05` `trigger_damage_flash` | RESOLVED | `60b19119` (player), `ae6ba2c4` (guard call kept guarded) |
| `INF-H06` turret/guard cone orientation | RESOLVED | `ae6ba2c4`; `BATCH3_C1 checks=40 fails=0` |
| `INF-H07` hold-take / `INVENTORY FULL` | RESOLVED | `60b19119` |
| `INF-H08` unknown-vault markers + scroll | RESOLVED | `60b19119` (overlay), `54f508fc` (HUD call site) |
| `INF-H09` KBM lockpick `[SPACE]`/`[ESC]` | RESOLVED | `54f508fc` |
| `INF-H10` hold-to-steal vs `[RMB] DROP` | RESOLVED | `60b19119`; `C3_CARRY_PING_UI PASS checks=74 fails=0` |
| `INF-H11` worktree compile / standalone tests | RESOLVED (union) | compile `295/0`; child suites run standalone |
| `INF-H12` generated-data symlinks | RESOLVED (run setup) | worktrees symlink `game/data/generated` |
| `INF-M01` dead `lockable_door` key API | RESOLVED | `3fefcf8b` (file restored to `70742f39`) |
| `INF-M02` vault-door signal / double-leaf / spin tick | RESOLVED | `3fefcf8b` |
| `INF-M03` invented magic-door toast | RESOLVED | `3fefcf8b`; string budget `103 → 102` |
| `INF-M04` SceneTree-owned tweens / dead lamp colour | RESOLVED | `ae6ba2c4` |
| `INF-M05` clue reader input gate | RESOLVED | `60b19119` |
| `INF-M06` Den glyph rebuild + boot settings | RESOLVED | `54f508fc` (`fps_limit` headless-verified) |
| `INF-M07` loader-hardening freed-parent coverage | RESOLVED | `3fefcf8b`; `LOADER_HARDENING_258 checks=14 fails=0` |
| `INF-M08` bare child-suite markers | RESOLVED | `5cdf216a`; suites `154..160`/`162..165` require `PASS`+`fails=0` |
| `INF-M09` `gate_manifest.py` orphans | RESOLVED | `GATE_MANIFEST: tracked=160 reachable=121 retired=39 orphans=0` |
| `INF-L03` carried-prop floor snap | RESOLVED | `60b19119` |
| `INF-L04` generated-data regeneration | RESOLVED | `5cdf216a`; `make normalize` + stamped baseline |
| `INF-I01` home-path literal in handoff prose | RESOLVED | `3fefcf8b` |
| `INF-L01` (`goo_pipe._clear_blobs` unused arg), `INF-L02` (`ui_toast` unused duration) | OPEN (not Wave 0) | — |

**Not verified in Wave 0:** the full 72-gate `build/qa/run_final_gates.sh`, all
E2E tiers, `runtime_smoke.sh`, GPU visual captures and `make linux-build` were
not run; they must be re-measured before a milestone claim.

## Wave 1 finite audit loop — HEAD CRITICAL findings resolved (2026-12-04)

Wave 1 of `docs/PROMPT_OPENCODE_TEAMWORK_AUDIT_LOOP.md` closed the `HEAD`
CRITICAL findings `H-C01`–`H-C06` plus `H-M21`/`H-H19`/`H-H20`/`H-L05`
(`docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md` §3.1/§3.2).
Four repair branches were merged and the integration commit `ef2a9873`
registered the five new suites (`166`–`170`) and ran one serialized gate
(`scripts checked: 302, broken: 0`, `SUMMARY: fails=0`, `AUDIT PASS`,
`GATE_RATCHET: PASS`; full output in `docs/reports/wave1-20261204.md`).

| Audit id | Status | Commit / evidence |
|---|---|---|
| `H-C01` `_parity_only` initialized after parse | RESOLVED | `105f10e2`; `_init_parity_flags()` runs at the entry of both `load_sublevels`/`load_sublevels_async` before the first parse and again in `_new_build_ctx`; suite `168` `LOADER_WAVE1_SUMMARY: fails=0 checks=24` |
| `H-C01` issue #341 item 4 async parent re-check | RESOLVED | `105f10e2`; `_async_parent_alive` re-checked after all four `await` points (parse/lights/terrain/draw) with test-visible `_async_abort_stage`; suite `168` covers mid-await parent free + valid-parent control |
| `H-C02` movable vault/goo static-batched with collision | RESOLVED by `#340`, now regression-pinned | fixed in code by `ce6c7d50` (`hidden_in_game`/`no_collide`/per-instance); `game/tests/test_batch2_b1_vault_goo_keys.gd` pins 294 real movable instances (Guildhall 192, OldManor 102), each hidden/no-collide/per-instance with authored TRS retained; suite `152` `B1_KEYS_VAULT_GOO_SUMMARY: fails=0 checks=123` |
| `H-C03` guard `ROLE_CHASER` dead outside 1.0 m | RESOLVED | `2abc8e35`; `guard_ai` keeps asking while already chaser or `dist <= 2.0 m` band minimum, so an existing claim survives past 1.01 m and a guard at 1.01–2.0 m can be granted chaser; suite `167` `GUARD_CHASER_SUMMARY: fails=0 checks=13` (pre-fix `fails=4`), 91i/97 ranged curve green |
| `H-C04` deferred device families | RESOLVED (junction/acoustic runtime; magnetic_lock/bookcase recorded producer scope) | `105f10e2`; new data-only `junction.gd` (11 Guildhall nodes, `params: {}`), `acoustic_portal.gd` (12 FTUE + 2 Den loaded; 285 whole-game) and component-only `magnetic_lock.gd` handler registered by `device_layer`; `deferred_families()` empty; suite `169` `DEFERRED_DEVICES_WAVE1_SUMMARY: fails=0 checks=39`; suite `70.9` now asserts empty deferred + `family_count("junction") == 11`. Producer census: `magnetic_lock` `component_only: true` (12 whole-game components on vault doors, 0 device records), secret bookcase 0 device records (3 switch + 1 passage + 1 PLA passage actors, actor-only) — no producer change, no device invented |
| `H-C05` #333 respawn HUD leak/KO/toast eviction | RESOLVED | `90264b58`; `hud.show_result()` clears the respawn prompt and `mission_controller._finish_run()` clears pending/hold/delay on every path; HUD seeds `knockout_count` and disconnects `carried_loot_changed`/`vault_opened`; skull gets an explicit `FontVariation`/`SystemFont` fallback and a 96x22 box; `UIToast` keeps a bounded queue behind `MAX_VISIBLE=4` and promotes on retire; suite `151` `STEAM_PARITY_333_SUMMARY: fails=0 checks=59` |
| `H-C06` `test_m2_player` M2.3 without `--fixed-fps 10` | RESOLVED | `5e679278`; M2.3 advances the FP `AnimationPlayer` 0.2 s and requires `settle_elapsed >= 0.2 s` on stable frames with a 2.0 s wall-clock cap (issue #341 item 5); `--fixed-fps 10` removed from `build/qa/run_final_gates.sh`; 15/15 uncapped green, suite `166` `M2_SUMMARY: fails=0` |
| `H-M21` frozen `Time Until Respawn: 0:04` | RESOLVED | `90264b58`; `set_downed_display()` hides above 5 s and shows `0:04..0:00` at/below 5 s, `_enter_respawn_loop()` voices the gloat; KF053–KF055 cited in suite `151`; suite `170` checks timer countdown |
| `H-H19` mid-air `+0.5 m` dropped loot | RESOLVED | `73b338f0`; `_spawn_dropped_loot()` shrinks each grid slot until wall-clear rays pass (with `hit_from_inside`), deterministic 0.3–1.5 m ring fallback, then `_ground_spawn_node()`; suite `170` `RESPAWN_WAVE1_SUMMARY: fails=0 checks=15` including wall-adjacent KO |
| `H-H20` wall-blind 8 m respawn-block sphere | RESOLVED | `90264b58`; `is_respawn_blocked()` adds a same-floor gate and guard→spawn LOS ray on layer 1 with guard/player RIDs excluded; suite `170` |
| `H-L05` downed-state hygiene | RESOLVED | `90264b58`; `_enter_downed()` calls `end_stagger()` and clears `_interact_hold_sec`/`astral_active`; `revive()` full HP is an explicit `PORT_DECISION` (`REVIVE_RESTORES_FULL_HEALTH`) citing the unextracted `GE_SetPlayerAttributesAfterRecoverFromDowned`; suite `170` |
| Issue #341 item 6 prompt ID alignment | RESOLVED | `ef2a9873`; `docs/PROMPT_OPENCODE_TEAMWORK_AUDIT_LOOP.md` Wave 1 lanes now name `H-C01`+`H-C02`+`H-C04`+item 4, `H-C03`, `H-C05`+`H-M21`+`H-H19`+`H-H20`+`H-L05`, and `H-C06` |

**Not verified in Wave 1:** the full 72-gate `build/qa/run_final_gates.sh`, all
E2E tiers, `runtime_smoke.sh`, GPU visual captures and
`make linux-build`/`linux-stamp-verify` were not run; they must be re-measured
before a milestone claim. No producer output changed (no `make normalize`).

## Wave 2 finite audit loop — HEAD HIGH core/rendering/shaders/audio resolved (2026-12-04)

Wave 2 of `docs/PROMPT_OPENCODE_TEAMWORK_AUDIT_LOOP.md` closed the `HEAD` HIGH
findings `H-H01`–`H-H09` plus `H-H21`
(`docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md` §3.2).
Three repair branches (`w2-loader-render` `46bb6fda`, `w2-shaders-vfx`
`d78b30b4` + `ca10861c`, `w2-audio-save` `e6891b98`) were merged; integration
commit `36e6548e` registered the five new suites (`171`–`175`) and ran one
serialized gate (`scripts checked: 307, broken: 0`, `SUMMARY: fails=0`,
`AUDIT PASS`, `GATE_RATCHET: PASS`; full output in
`docs/reports/wave2-20261204.md`).

| Audit id | Status | Commit / evidence |
|---|---|---|
| `H-H01` Niagara Basis row-major | RESOLVED | `46bb6fda`; `_spawn_level_niagara` rebuilds the placement basis through `_record_basis` (column-major) before `basis.scaled`; rotated placements rebuild the authored basis in `probe_niagara_wave2.gd` (`NIAGARA_WAVE2 PASS checks=13 fails=0`); suite `172` |
| `H-H02` event-gated Niagara skipped / sprite masks | RESOLVED (loader + VFX); opaque-atlas remainder is Wave 4 producer scope | `46bb6fda` (loader retains all 3,695 placements, culler initial state from authored `bAutoActivate`, calls `set_system_active` for the 21 inactive systems) + `d78b30b4`/`ca10861c` (culler self-registers through `VfxManager`, chunk added while off is hidden); live `NIAGARA_ACTIVATION retained=3695 active_instances=1048 event_gated_instances=2647 inactive_systems=21`; `sprite_masks.gd` exposes `acceptable_paths()`/`rejection()`, `SPRITE_MASKS acceptable=6 measured=29`. The 23/29 opaque-atlas textures stay a producer/Wave 4 defect (opacity slot never preferred); band not widened. Suites `171`/`172`/`173` |
| `H-H03` async merge failure ignored | RESOLVED | `46bb6fda`; sync failure handling extracted to `_record_merge_failure` and the async `load_sublevels_async` loop calls it on `merged_instances < 0` (unwinds `merge_nodes`/`merge_cells`, clears `_merge_skip_visual`, records `merged_node_failed`). A live async failure is not reproducible (`_prepare_merge_plan` only enqueues built ArrayMeshes); the tests drive the exact async branch. Suite `171` |
| `H-H04` safe-room links per sublevel | RESOLVED | `46bb6fda`; `_parse_sublevel_file` accumulates a load-global `safe_room_links` bucket and `_resolve_safe_room_links` resolves room/start pairs after all files parse (sync after parse, async before `_finalize`). Suite `171` |
| `H-H05` wall-blind light selection | RESOLVED | `46bb6fda` (rounds 2/3); `_wall_query_for(parent)` is a real layer-1 `intersect_ray` segment query, and `_plan_lights` runs in both live paths only after `_build_volumes` + draw items so authored collision exists at plan time. Guildhall coordinate bounds are applied only for `map_hint == "guildhall"`; `DESKTOP_MAX_LIGHTS` stays `160`. Live fixtures: blind `[[0,2,0],[20,2,0]]` vs live sync/async `[[20,2,0],[40,2,0]]` (occluded bubble enters). Suite `171` |
| `H-H06` NPR reverse-Z depth / FOV resize | RESOLVED | `d78b30b4` + `ca10861c`; `linear_depth(vec2, mat4)` reconstructs view-space metres from `INV_PROJECTION_MATRIX` (round-trip `0.05 -> 0.05 m`, `35 -> 35.0005 m`), `ose_renderer` re-runs `_resize()` on camera FOV change (`OSE_FOV h_90=0.243`, expected `0.243`); the round-2 fix passes the matrix from `fragment()` so the shader compiles (child-process stderr scan, negative-controlled). Suite `173` 64 checks |
| `H-H07` shared footprint material / godray return | RESOLVED | `d78b30b4`; every footprint decal owns its `material_override` (per-instance alpha tween), the shared `_footprint_quad` keeps one immutable fallback material; `spawn_window_godray()` returns a parented `Node3D` anchor on the zero-length path (`null` parent still returns an explicit null). Suite `173` |
| `H-H08` audio `_is_indoor` type / preferred surfaces | RESOLVED | `2e35a7f0` + `e6891b98`; `_scene_surface()` preserves authored `Carpet`/`Glass`/`Metal` (map rule kept for generic stone/wood/wet), `_is_indoor()` reads each exception's RID explicitly. The audit's runtime-crash claim is retracted: the exact pre-fix `append_array` construct is clean on Godot 4.7.2 (`EXACT_OLD size=2 all_rid=true`), so the source change is type-safety/clarity. Suite `175` `AUDIO_SAVE_WAVE2_SUMMARY: fails=0 passed=24` |
| `H-H09` save XP / corrupt write | RESOLVED | `2e35a7f0` + `e6891b98`; `record_contract_complete()` includes major/minor loot XP and credits No Contract runs per Steam `KF104`–`KF105` (`100 getaway + 20 mission + 12 major + 18 minor = 150`, `BREAKDOWN.md:220`), writes no completion row for No Contract and pays the one-time FTUE bonus only on a real row; `write_save()` fails closed while `_load_failed` is live. Suite `175`; E2E `S2-12`/`S2-16`/`T4-13` assert credited No Contract XP with no contract row |
| `H-H21` xray shader / categories / silhouettes | RESOLVED | `d78b30b4`; `tat_xray.gdshader` drops `: source_color` from linear HDR colours, flips the view normal for `!FRONT_FACING` under `cull_disabled`; `xray_overlay.gd` swaps overlays on a category change while `_xray_on` and keeps the pre-xray overlay for disable plus the safe-room emerald / Vistara crimson belt-key paths (`KF069`/`KF080`/`KF090`). Suite `174` `XRAY_WAVE2 PASS checks=29` |

**Not verified in Wave 2:** the full 72-gate `build/qa/run_final_gates.sh`, all
E2E tiers, `runtime_smoke.sh`, GPU visual captures and
`make linux-build`/`linux-stamp-verify` were not run; they must be re-measured
before a milestone claim. No producer output changed (no `make normalize`).
The H-H02 23/29 opaque-atlas sprite remainder is Wave 4 producer scope.

## Wave 3 finite audit loop — HEAD HIGH player/AI/stealth/missions resolved (2026-12-04)

Wave 3 of `docs/PROMPT_OPENCODE_TEAMWORK_AUDIT_LOOP.md` closed the `HEAD` HIGH
findings `H-H10`, `H-H11` and `H-H13`, and live-verified/pinned the
already-fixed `H-H12`/`H-H19`/`H-H20` plus the mission side of `H-H22`
(`docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md` §3.2; the
audit text is stale — see the live-state notes). Three repair branches
(`w3-player` `da41342b`, `w3-ai` `85ed0638`, `w3-missions` `1dfb3730`) were
merged; integration commit `dfc35ac` registered the three new suites (`176`–`178`)
and ran one serialized gate at `dfc35ac`, whose verbatim output is:

```
scripts checked: 310, broken: 0
PASS: 176 Wave3 missions H-H22 mission side: linked start sets the HUD safe-room flag, override clears it, unlinked start stays false
PASS: 177 Wave3 player H-H10/H-H13: dash/dodge keep 8/10 m/s over physics frames with collision/stagger intact, spot cone + global-basis directional occlusion
PASS: 178 Wave3 AI H-H11: hearing ray continues past open portals, authored half-diagonal broad phase, closed-door leaf AABB
SUMMARY: fails=0
AUDIT PASS — Disk-backed content coverage: 12664/12703 (99.7%), unexpected 0
UI_STRINGS total=381 routed=381 authored=279 routed_authored=279 invented=102
GATE_MANIFEST: tracked=172 reachable=134 retired=38 orphans=0
GATE_RATCHET: PASS
```

The full output is in `docs/reports/wave3-20261204.md`; the ratchet moved
compile `307 -> 310`, run_tests `392 -> 395`, gate_manifest `169/131 ->
172/134` (`measured_on=dfc35ac`).

| Audit id | Status | Commit / evidence |
|---|---|---|
| `H-H10` dash/dodge velocity zeroed every frame | RESOLVED | `da41342b`; `_physics_process` now zeroes horizontal velocity only for `staggered`/`stagger_active` and skips the steer lerp (without zeroing) while `dash_active`/`dodge_active`, so the authored dash `8 m/s` and dodge `10 m/s` impulses persist across physics frames; gravity, `move_and_slide()`, step-up/mantle and collision response are untouched. Suite `177` `PLAYER_WAVE3_SUMMARY: fails=0 checks=15` (dash/dodge keep speed over 3 frames, dash decays after 0.2 s, dash into a wall stops without tunnelling, stagger still zeroes) |
| `H-H11` hearing portal path / broad phase / door radius | RESOLVED | `85ed0638`; `path()` continues the ray past each open portal (`PORTAL_ADVANCE_M = 0.05 m`, `MAX_PORTAL_PASSES = 8`) so a wall behind the doorway blocks with `through_portal=true`; `_point_in_row()` replaces the `PORTAL_BROAD_PHASE_M = 3.0` origin reject with the authored box half-diagonal sphere (live `PORTAL_STATS rows=285 halfdiag_gt_3m=46 fulldiag_gt_3m=209 max_halfdiag_m=8.4691 max_fulldiag_m=16.9382`; the audit's 209/285 and ~16.94 m figures are the full diagonal, 46/285 is the half-diagonal metric); `closed_door_at()` adds the closed door's authored leaf-mesh world AABB (0.1 m margin) alongside the 1.6 m pivot gate. Suite `178` `HEARING_WAVE3 PASS checks=16 fails=0` |
| `H-H13` spotlight/directional occlusion | RESOLVED | `da41342b`; `sample_visibility()` cone-tests a `SpotLight3D` (`to_sample` vs the global forward `-global_transform.basis.z`, rejecting when `dot < cos(deg_to_rad(spot_angle))`; `spot_angle` treated as the half-angle), and `_directional_occluded()` uses `light.global_basis` instead of the local `light.basis`. Suite `177` (inside cone lit; behind/outside stay at the 0.08 ambient floor; rotated-parent directional occludes on its global axis, not the identical local one) |
| `H-H12` pickpocket/KO stolen keys | RESOLVED by Wave 0, re-pinned in Wave 3 | `guard_ai.is_duplicate_carried_key()` uses `GameState.has_stolen_key()`/`has_matching_key()`; suite `152` `B1_KEYS_VAULT_GOO_SUMMARY: fails=0 checks=123` on this head (standing/KO duplicate prompts read `ALREADY HAVE KEY`, duplicate steal returns `{}`, `stolen_keys` unchanged). The normal `[F] PICK POCKET`/`[F] LOOT %s` prompt remains a KBM literal (`game/src/ai/guard_ai.gd:2873-2874`, `game/src/ai/guard_carried_item.gd:12`) and is tracked with the Wave 4 input-glyph work (`H-H24`) — not silently claimed as fully resolved |
| `H-H19` mid-air dropped loot | RESOLVED by Wave 1, re-verified in Wave 3 | `73b338f0`; suite `170` `RESPAWN_WAVE1_SUMMARY: fails=0 checks=15` on this head, including `PASS: H-H19 wall-adjacent KO keeps every drop outside the wall solid and on the floor (max x=2.40, face=2.80)` |
| `H-H20` wall-blind respawn block | RESOLVED by Wave 1, re-verified in Wave 3 | `90264b58`; suite `170` `RESPAWN_WAVE1_SUMMARY: fails=0 checks=15` on this head, including `PASS: H-H20 a guard behind a wall does not block [HOLD] RESPAWN` and `PASS: H-H20 a guard on the floor above does not block` |
| `H-H22` safe-room flag / marker | Mission side VERIFIED; HUD marker deferred to Wave 4 UI | `mission_controller.gd:3931-3932` calls `hud.set_safe_room_linked(not override and chosen_transform.safe_room_linked)`; a linked start is selected and sets the flag true, an unlinked start stays false, an override pose clears it. Suite `176` `MISSIONS_WAVE3_SUMMARY: fails=0 checks=7`. `hud.gd:1082-1090` still creates `safe_room_marker` with no `position`/anchors (zero-position if enabled) — that placement remains Wave 4 UI and is not half-enabled here |

**Not verified in Wave 3:** the full 72-gate `build/qa/run_final_gates.sh`, all
E2E tiers, `runtime_smoke.sh`, GPU visual captures and
`make linux-build`/`linux-stamp-verify` were not run; they must be re-measured
before a milestone claim. No producer output changed (no `make normalize`). The
`H-H12` normal-prompt KBM glyph and the `H-H22` HUD marker are Wave 4 scope.

## Wave 4 interact/UI/producer/test-integrity loop — HEAD HIGH findings resolved (2026-12-05)

Wave 4 of `docs/PROMPT_OPENCODE_TEAMWORK_AUDIT_LOOP.md` closed the remaining
`HEAD` HIGH findings `H-H14`–`H-H18`, `H-H22`–`H-H30` (with the `H-H28` census
carried, see below) plus the `#346`/`#348` edges. Four repair branches
(`w4-interact-devices` `45d0519d`, `w4-ui` `4e8ab0aa`, `w4-producers`
`10326d62`, `w4-tests-integrity` `6221bf8`) were merged; integration commit
`18d1af4` registered the three new suites (`179`–`181`), adopted the authored
`H-H25` consumer values, reconciled the `H-H27`/`H-H28` audit pins, refreshed
the audit baseline for the six-producer normalize, and ran one serialized gate
at `18d1af4`, whose verbatim output is:

```
scripts checked: 313, broken: 0
PASS: 179 Wave4 interact/devices H-H14/H-H16/H-H17/H-H18/H-H24 prompt caps + #348 dash-cancel: container key gate (dormant on live data), InputGlyphs prompts, cyan bolt emission, pin contract
PASS: 180 Wave4 UI H-H15/H-H22/H-H23/#346/H-H24: clue re-read + toast token, safe-room anchor (298,8), No Contract XP rows, guard prompt glyphs, hud weakref deferred root cause
PASS: 181 Wave4 test integrity H-H29/H-H30 + #348 hearing/spotlight/missions edges: honest SKIP accounting, scanner allowlist pins, 8-pass portal loop, cache signatures, floor-clamped spawns
SUMMARY: fails=0
AUDIT PASS
Disk-backed content coverage: 12664/12703 (99.7%), resolved by exported-name rename 3, allowlisted missing 39, unexpected 0
UI_STRINGS total=388 routed=388 authored=283 routed_authored=283 invented=105
GATE_MANIFEST: tracked=175 reachable=137 retired=38 orphans=0
GATE_RATCHET: PASS
```

(`make audit` went green after the prescribed stamp refresh; the full output is
in `docs/reports/wave4-20261204.md`; the ratchet moved compile `310 -> 313`,
run_tests `395 -> 398`, gate_manifest `172/134 -> 175/137`,
`measured_on=18d1af4`.)

| Audit id | Status | Commit / evidence |
|---|---|---|
| `H-H14` container key gate | RESOLVED (dormant on live data) | `45d0519d`; `loot_container.gd` mirrors the `swinging_door` key-only shape through `GameState.has_matching_key()` with the authored `KeyRequired`/`KeyUnlock` rows. 273 live markers scanned: 0 carry a `key_tag` (4 unpickable+key markers are all doors), so the branch is tested but dormant — no key invented, no producer change. Suite `179` `W4_INTERACT_DEVICES_SUMMARY: fails=0 checks=55` |
| `H-H15` clue re-read / toast timer | RESOLVED | `4e8ab0aa`; a collected clue re-opens the parchment reader and re-toasts (no fact re-grant, no second `clue_collected` emit, no noise); the uncancelled 5.5 s timer is a token counter with an `is_inside_tree` re-check. Suite `180` `W4_UI_SUMMARY: fails=0 checks=45` |
| `H-H16` prompt parity (physical carry landed) | RESOLVED | `45d0519d` (Wave 3 carry path pinned: carry-first, no charge grant, DROP returns the prop live); the four hardcoded `[E]` prompts are now `InputGlyphs.prompt("interact", …)` (`[F]` KBM, `[X]` pad; no authored Take-Bottle row exists, verbs unchanged port copy). Suite `179` |
| `H-H17` in-flight bolt (beam/alarm landed) | RESOLVED | `45d0519d`; the bolt keeps the authored FireArrow shaft mesh and layers the authored cyan electric emission (`0.28/0.90/1.0` x 3.0) on both the fallback material and a loader-live per-instance upgrade (shared authored materials never mutated). Suite `179` |
| `H-H18` pin | PINNED (no device change) | `45d0519d`; frame/pad meshes, crimson idle, 0.45 m trigger, press depress + hot colour, timed restore. Suite `179` |
| `H-H22` safe-room marker | RESOLVED | `4e8ab0aa`; marker is `PRESET_CENTER_TOP` at (298, 8), compass-adjacent; visibility contract kept. Suite `180` |
| `H-H23` verified + `#346` fixed | RESOLVED | `4e8ab0aa`; red 2ND FLOOR EXIT timer, stash toast, XP tween/rows verified landed; `_xp_rows()` renders earned rows with the No Contract label when `_last_award()` has `no_contract=true` + `reason="credited"` + `awarded>0` (cleanout keeps zero rows; PR #349 additionally gates on `_won` — a loss keeps zero rows even with a saved credited award). Suite `180` |
| `H-H24` icon_name / prompt parity (map/wheel/settings landed) | RESOLVED | `45d0519d` + `4e8ab0aa`; `icon_name()` kept (pinned by `test_input.gd` and `test_batch3_c3_carry_ping_ui.gd`, wired by `icon_texture()`); lockable/swinging-door, container, pickup and thief prompts plus guard `[F] PICK POCKET`/`[F] LOOT` strings are `InputGlyphs` action-keyed (KBM byte-identical except the frame door `[E]`→`[F]`, which follows the declared re-keying in `test_input.gd:297`). Map/AUTO/clock/???/tumblers/ping ALERT/settings fields verified against KF026/KF037–KF040. Suites `179`/`180` |
| `H-H25`–`H-H27` producer values/rows | RESOLVED | `10326d62`; heal `0.33 x HealthMax`, throw `23.0 m/s`, noise `15.0 m` read from the authored UE rows (fail-closed asserts); `run_tests.gd` block 48 pins them and the game consumers adopt them (`thrown_bottle` `23.0/15.0`, health pack `0.33 x max` clamped — integration `18d1af4`, the only block-48 pin). OldManor `LootTheRoom` added to `LOOT_GOAL_QUESTS`/`SIDE_MISSIONS` (`[4000,6000,8000]` ladder, `[4500,1800,1500]` side row), all 3 OldManor missions `briefing_present=true`. `tools/test_wave4_producers.py` `PASS: 63 checks`; block 48 and block 65 pin the new shapes |
| `H-H28` device/noise census | SLICED: vault/noise values authored, census CARRIED | `10326d62`; vault `slide_seconds` derived from `TimelineLength` (8.0, fail-closed), `MaxLockLevel 4` from the vault merged CDO, noise alarm keeps numeric `trigger_seconds 0.5` (census-as-metric keys dropped). Carried with explicit reasons in `tools/parser_ignored_params.json` (`unparsed_ue_systems` ledger): 147 unreviewed device params, GA 181 files, AnimMontage 213 files, TimelineTemplate 67 files, 1122 materials, lockdown/ambient partial. Full H-H28 parity is NOT claimed |
| `H-H29`/`H-H30` test integrity | RESOLVED (M2 private calls carried) | `6221bf8`; `$ALLOW` actually read in the smoke scanner, fd-null counted not blanket-allowed, T1-22-E SKIP earns no pass, geometry probe emits `SKIP`+exit 1 without `--load-map` (PR #349: `run_final_gates.sh` / `run_p0a_gates.sh` / `run_p0b_gates.sh` now invoke the probe with `--load-map`), M2 header pins no `--fixed-fps`. Suite `181` `TESTS_INTEGRITY_WAVE4_SUMMARY: fails=0 checks=30`. The M2 20+ remaining private calls need public API on another lane's files (see `questions.md`) — carried, nothing weakened |
| `#348` hearing/spotlight/missions edges | FIXED (door-state carried) | `6221bf8`; portal loop off-by-one fixed (exactly 8 passes, exhaustion counted, wall-excluded advance, no past-`to` queries), light cache keyed on a light-transform signature, spawn assertions floor-clamped to y in [-0.5, 0.5]. The opening-door acoustic state (`swinging_door` `closed_door_at` trusts `is_open`) is verified as carried — `swinging_door.gd` belongs to the interact lane and was NOT touched here. Suite `181` |
| Allowlist delta | RECONCILED (not full parity) | `4e8ab0aa` fixed the `hud.gd` deferred-call root cause (WeakRef); integration measured 0 occurrences and removed the 58-count line, lowering only the run_tests ceiling `638 -> 580` (minima unchanged, no regex widened). Remaining allowlisted classes are pinned, not claimed fixed |

**Not verified in Wave 4:** the full 72-gate `build/qa/run_final_gates.sh` (the geometry-probe no-map path now honestly emits `SKIP`; PR #349 made the final/P0 runners invoke it with `--load-map`), all E2E tiers, `runtime_smoke.sh`, GPU visual captures and `make linux-build`/`linux-stamp-verify` were not run; they must be re-measured before a milestone claim. No `TEST_READY.md`. The `H-H28` carried census, the `#348` door-state acoustic, and the M2 private-call remainder are Wave 5 scope.

## Wave 5 HEAD MEDIUM loop — `H-M01`–`H-M28` resolved (2026-12-05)

Wave 5 of `docs/PROMPT_OPENCODE_TEAMWORK_AUDIT_LOOP.md` closed every OPEN HEAD
MEDIUM sub-claim from `docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md`
§3.3 (the 11 already-fixed/closed sub-claims got proof-of-fixed replies, not
re-fixes). Five repair branches (`w5-shaders-core` `2f11c0f4`,
`w5-systems-audio-input` `4ab89ca8`, `w5-player-ai` `9d45590f`,
`w5-interact-missions-ui` `e69b10ae`, `w5-data-producers-qahy` `f8af1963`)
were merged; integration commit `d7fdfda` corrected the one gate-exposed stale
pin (suite `156` gramophone `MUSIC` expectation vs the authored bare verbs)
and ran one serialized gate at `d7fdfda`, whose verbatim output is:

```
scripts checked: 317, broken: 0
PASS: 182 Wave5 shaders/core H-M01..H-M05 + H-M20 source half: linear color hints, escape alpha, puddle branch, vine mask/dwell, shard MID seam, lens repeat, beam pins
PASS: 183 Wave5 systems/audio/input H-M06-open/H-M07/H-M08/H-M09-open/H-M10/H-M11: monitor/blur/FOV carries, horn tree, mix/census, AEM/IBL defaults, modal defer + lockpick tags, progression readers
PASS: 184 Wave5 player/AI MEDIUMs H-M12..H-M16: dash slot-5 binding/reticle/viewmodel, climb-down/senses wiring + fall_immunity, live player_tools.json census, witness-cap prune, marker/VFX contract
PASS: 185 Wave5 interact/missions/UI H-M17-M24: container loot_tag, stash re-prompt, carry provenance, highlight policy, gramophone verb, crank refresh + wrap, respawn window
SUMMARY: fails=0
C3_CARRY_PING_UI PASS checks=74 fails=0
GATE_MANIFEST: tracked=179 reachable=141 retired=38 orphans=0
UI_STRINGS total=387 routed=387 authored=282 routed_authored=282 invented=105
GATE_RATCHET: PASS
```

(`make audit` is green on every content/consumer/schema/string/provenance leg
except the two producer-hash stamp lines for the intentionally changed `M26`
producers — outputs prove `--check` identical; the refresh completed on the
main checkout, `bc7c6d0e` + merge `2d6a26aa`
(`reviewer:audit-20261205-wave5`), which this branch predates; full detail in
`docs/reports/wave5-20261205.md` §8. The ratchet
moved compile `313 -> 317`, run_tests `398 -> 402`, gate_manifest
`175/137 -> 179/141`, `measured_on=d7fdfda`.)

| Audit id | Status | Commit / evidence |
|---|---|---|
| `H-M01` linear hints + escape α² | RESOLVED | `2f11c0f4`; `source_color` off 8 uniforms (hex proofs), single-α escape. Suite `182` 63/63 |
| `H-M02` puddle branch | RESOLVED (+ zero-weight half proven) | `2f11c0f4`; total-scaled tint, brick fallback only at `total<=0.001`; zero-weight keeps authored wet tint (no fix) |
| `H-M03` vine mask/dwell | RESOLVED | `2f11c0f4`; `T_DoorWard_Mask` binding + dwell proof (`KF072`/`KF076`) |
| `H-M04` ward tint/seam | RESOLVED (+ per-instance half proven) | `2f11c0f4`; `WardColor` kept as `idle_tint` + MID-seam activation fix |
| `H-M05` lens repeat | RESOLVED | `2f11c0f4`; `repeat_disable` on `screen_tex` |
| `H-M06` settings apply | RESOLVED (open) + PROOF (landed) | `4ab89ca8`; monitor/blur/FOV mapping; `window_mode` apply proven live. Suite `183` 44/44 |
| `H-M07` horn timer | RESOLVED | `4ab89ca8`; captured `tree` reused after await (`audio_manager.gd:2752-2763`) |
| `H-M08` buses | RESOLVED | `4ab89ca8`; 3→5 content buses, loading silence mutes all five |
| `H-M09` leak/defaults | PROOF + PIN | `owns_compositor` guard live; `TAT2_AEM=fixed`/`TAT2_IBL=off` are intended defaults |
| `H-M10` modal/lockpick | RESOLVED (`M10a`) + CARRY (`M10b`) | `4ab89ca8`; `pop_modal` deferred past iteration. `M10b` contradicts authored `GA_Lockpick` — carried for ruling |
| `H-M11` progression | PROOF-OF-FIXED | readers live `progression.gd:429-439` (no re-fix) |
| `H-M12` dash slot-5 | RESOLVED | `9d45590f`; `tool_5` from `IA_Ability07`, `DASH` reticle + viewmodel. Probe `184` 66/66 |
| `H-M13` callers/immunity | RESOLVED | `9d45590f`; climb-down/senses wired, `fall_immunity` honored |
| `H-M14` ability census | RESOLVED | `9d45590f`; live census 7/7; 11 ported + 47 carried + 4 reconciled |
| `H-M15` witness cap | RESOLVED | `9d45590f`; downed bodies exempt from `prune()` |
| `H-M16` markers/VFX | PIN + CARRY | hip spotlight + baton landed parts proven; brown-eye + B3–B10 carried |
| `H-M17` spectate | PROOF-OF-FIXED | gate landed (INF-H02); solo/headless never spectate |
| `H-M18` LOCK/hold-take | RESOLVED (open) + PROOF (landed) | `e69b10ae`; `loot_tag` stamp + stash re-prompt; setter + `LOCK` proven landed. Suite `185` 46/46 |
| `H-M19` carry provenance | RESOLVED | `e69b10ae`; `carry()` keeps fact ids/params/source + quest + actor class |
| `H-M20` beams | PINNED + CARRY | `MI_LightBeam_SM` row pinned; street-searchlight cone carried (no headless capture) |
| `H-M21` respawn | PROOF (closed Wave 1) | suites `151`/`170` green (no re-fix) |
| `H-M22` magic-door toast | PROOF (closed Wave 0) | 0 hits (no re-fix) |
| `H-M23` prompts | RESOLVED | `e69b10ae` + `d7fdfda`; bare `TURN ON/OFF` (BP_Phonograph + KF09); stale suite-`156` pin corrected |
| `H-M24` crank/widths | RESOLVED (rows) + CARRY (gem) | device-swap refresh + wrapping rows; gem brightness carried (no re-capture) |
| `H-M25` spider pins | RESOLVED | `f8af1963`; expansion label + corrected yaw notes. QA suite 263/263 |
| `H-M26` producers | RESOLVED | `f8af1963`; mutation deleted, capsule/lose-sight derived from authored dumps |
| `H-M27` scan pins | PINNED + PROOF | `f8af1963`; escape_gate + den coverage, dead code removed, ceiling provenance |
| `H-M28` QA hygiene | RESOLVED | `f8af1963`; 9 flatpak→`tools/godot`, triage census pinned |

**Not verified in Wave 5:** the full 72-gate `build/qa/run_final_gates.sh`, all
E2E tiers, `runtime_smoke.sh`, GPU visual captures and
`make linux-build`/`linux-stamp-verify` were not run; they must be re-measured
before a milestone claim. No `TEST_READY.md`. Carried: `ward_zone.gd`
activation wiring, turret searchlight cone, crank-gem re-capture, `H-H28`
census remainder, `#348` door-state acoustic, M2 private-call remainder, `M10b`
authored-mapping ruling, and the audit stamp refresh (reviewer attestation).

## Wave 4 review (R5 full per-item review + M2 public test API) — 2026-12-05

Follow-up review run `audit-20261204-wave4-review` (user-selected after the
VICTORY REJECTED audit): full R5 per-item review of all 147 device params and
all 1,122 material params plus the GA-181 / AnimMontage-213-vs-317 / Timeline-67
/ puddle systems, and removal of all 48 remaining private-member accesses in
`test_m2_player.gd` via a minimal public test API. Three lane branches
(`w4r-producers` `f96873f1`, `w4r-player-api` `f84adc12`/`cfed10f7`,
`w4r-m2-tests` `8c96b868`) merged into
`teamwork/audit-20261204-wave4-review-w4r-integrate-and-gate` (base
`teamwork/base-audit-20261204-wave4-review` = `fcaad41b`); root `summary.md`
coordination notes dropped (untracked, never committed). One serialized gate,
`pgrep -a -i godot` empty, no outer lock:

```
scripts checked: 313, broken: 0
SUMMARY: fails=0                         # run_tests.gd: 398 PASS lines, 0 FAIL, exit 0
M2_SUMMARY: fails=0                       # test_m2_player.gd standalone: 21 PASS, 0 FAIL, exit 0
PASS: 173 checks                          # tools/test_wave4_producers.py (R5 pins)
AUDIT FAILED: 1 failure(s)
FAIL: baseline: producer tools/parse_devices.py changed since the baseline (sha256 0013f6dfe960 -> 1dfea34f30b9); regenerate with `python3 tools/parse_devices.py` (or make normalize) then run --refresh-stamps
GATE_MANIFEST: tracked=175 reachable=137 retired=38 orphans=0
GATE_RATCHET: PASS
```

`make test-producers` exits 0 (the 4 `FAIL:` lines in the log are deliberate
negative-case output inside `test_key_contracts.py` — each is followed by a
`PASS` asserting the gate rejects the mutation). Floors only re-confirmed
(compile `313/0`, run_tests `398`, M2 `21`, orphans `0` — no floor moved, no
allowlist touched, no test weakened). The single audit failure is the
expected producer-stamp drift: `tools/parse_devices.py` changed under the
merged R5 lane, so the Sentinel must run `python3 tools/parse_devices.py`
(or `make normalize`) plus `--refresh-stamps` on the real main checkout —
**normalize needed: YES, producer list = [`tools/parse_devices.py`]**. No
`make normalize` ran in this symlinked worktree.

| Audit id | Status | Commit / evidence |
|---|---|---|
| `H-H28` device/material census | R5-REVIEWED per item (normalize pending) | `f96873f1`; all 147 device params + all 1,122 material params carry per-item Tier 1 `[R5:…]` resolutions in `tools/parser_ignored_params.json` (unreviewed baselines zero; H-H28 censuses frozen for audit); 9 of 10 H-H28 "not applied" material notes proven stale (params ARE emitted, e.g. UV Tiling in 100 materials) and corrected with emission evidence — only AO Low is a true drop; 16 zero-data editor/infra params added to `IGNORED_DEVICE_PARAMS` in `tools/parse_devices.py`; GA names (181) + Timeline names (67) enumerated; AnimMontage delta fully categorized (66 referencing BPs + 38 mapping/notify/asset files); `AllowPlayInteriorWeatherAudio` evidence corrected — trues are on window CDOs (6 Civic/Manor window BPs + `BP_OSESimpleWindow`), not vault doors |
| M2 private-call remainder | RESOLVED via public test API | `f84adc12` adds 22 thin wrappers/getters on `thief_character.gd` + 4 on `smoke_projectile.gd` (each forwards to exactly one private, no logic change, 154 insertions 0 deletions); `8c96b868` migrates all 52 call sites — 0 remaining private-member accesses; standalone run `M2_SUMMARY: fails=0`, `21 PASS`, exit `0` |
| `#348` door-state acoustic | still CARRIED | `swinging_door.gd` untouched by every review lane; verified as carried, not fixed |

**Not verified in the Wave 4 review:** the full 72-gate
`build/qa/run_final_gates.sh`, all E2E tiers, `runtime_smoke.sh`, GPU visual
captures and `make linux-build`/`linux-stamp-verify` were not run. No
`TEST_READY.md` was created (no E2E green).

## #254 stair headroom pinch — recorded, UE truth pending (2026-12-03)

Video-anchored (12-01 playtest `2026-12-01 23-15-32.mp4`, courtyard 03:55 ->
below-terrace grapple attempt 04:05 -> blocked dark frame 04:15): the player
cannot ascend the Guildhall courtyard -> terrace stairs. The head-zone sweep
(`game/tests/probe_collision_ceiling.gd` `_run_video_sweep`, video 03:55-04:15
bracket) names one intruder: `SM_Civic_WindowCNoDeco_Wall_Ext_6x8` placed at
`(19.0, 28.0, -15.0)` (identity basis), elements 3/4 (base course, world
y 27.99-28.85) jutting 7 cm past the run start (z -13.83 vs -13.9) and elements
7/8 (piers, y 28.8-34.0). Clearance over the first step is 28.14 - 26.51 =
1.64 m < 1.82 m body: the port headroom gate refuses, which matches the
"invisible ceiling" report. Stair meshes themselves are clean (18-path census,
no coalescing; entrance keeps 5/5 elements) and the transform is
consumer-correct (6 m span x 13-19, 8 m rise y 28-36 both check out), so this
is recorded geometry, not a parser defect. UE parity at this spot is unverified
(Steam clips never climb here; full-mission wave 2 to adjudicate): if the
official build walks it, the port headroom rule is stricter than UE and the
fix is rule-side; if not, the route is zipwire/ladder and this entry closes
the loop. Probe pins the recorded set (mesh + els 3/4/7/8); any NEW intruder
fails the gate.

## Integration final — 2026-12-02 (72-gate baseline)

The 2026-12-02 integration branch closes the final-gate work at `39ac9a8`: **72/72 gates exit 0** in one
serial `build/qa/run_final_gates.sh` run (logs in `docs/reports/logs/final/`), compile **265/0**,
run_tests **358** `fails=0`, M2 **12/0**, E2E **311/311**, gate manifest **136**/97/39/0, audit
**12664/12703**, errscan `new=0`, and the ratchet re-stamped `measured_on=39ac9a8`.

Four gate defects were fixed at the source, not suppressed: the runner asserted `EXPECTED_GATES=67` while
declaring 72 (now 72); `_play_knockout_gloat` called `get_tree()` on a detached controller (now guarded);
`git`-visible `P0B_PREFIX=''` was masked by `${VAR:-default}` in `p0b_live_capture.sh` (now refused with
exit 2); and the audio/VO markers had drifted from 135/60 to the measured 167/64. The `.ctex` "missing
textures" were an incomplete import cache caused by a self-referential `game/assets/ue/ue` symlink, not
missing source assets; removing it and running the documented `--import` restored the three textures
without changing an allowlist. The documented `Thieves' Den` port copy is at `_map_display_name`,
`contract_table_ui.gd:384` (`hud.gd:4238` twin).

**Still open after this wave:** #276 (abilities batch 1 in PR #295; 53 remain), #277, #278, #279, #282,
#283, #284, #285, #258, #262, #264, #254, #248/#91, #98, #81 (M2 clock policy), and the human-only
#13/#87/#88.

## Wave 2026-12-02 — Wave 1 remediation, playtest fixes, three audit waves

Merged at `099f559` (17 PRs). Full ledger: [`docs/reports/wave-20261202-playthrough-audit.md`](reports/wave-20261202-playthrough-audit.md);
audit method and corrections: [`docs/reports/audit-wave2-20261202.md`](reports/audit-wave2-20261202.md).

**Closed this wave (code + measured):** turret head/smoke (#253), zipwire release detach and the permanent
tool-swing death after a crank (#254 partial), Den prompt/gramophone/candle/telescope (#255), door leaves (#256),
safe-house HUD icon (#257), 9 dropped device params + `MRO` ORM alias (#261), GLB authored-slot→surface map
(#260), plugin-media/dead-RTPC/video triggers (#263), one `reset_run` per deploy + entry-path coherence (#259),
parser coverage accounting (#287), ESC focus stamp on six screens (#281), authored 1.0 m zipwire arrival (#280),
nav door links registered on mission boot (#274), and the mantle clip resolution probe (#286 — the role table,
the 18 `AN_Mantle_*` GLBs and `anims_manifest.json` are all correct and the clip plays headless; the original
"no animation" symptom needs a fresh playtest to confirm or re-open).

**Gate finds this wave (both were stale/incorrect, not gameplay defects):**
- **A2-WHITE had 3 unexplained near-white meshes.** The slot map wrote `-1` ("no_glb_primitive") for four
  surfaces whose GLB primitive *does* carry a material — the second occurrence of a repeated authored material
  cannot match by full path because the sidecar records a different path variant. The loader honours `-1` as
  "dropped", so those surfaces kept the glTF-default white. `parse_materials` now falls back to the same index
  when the emitted slot is non-empty (recorded as `positional_material_fallbacks`), which rebinds exactly four
  surfaces and leaves `mesh_materials.json` byte-identical. **A2-WHITE `unexplained=0`.**
- **Six E2E zipwire cases still pressed RMB.** #247 moved the crank to the authored `AbilityActionPrimaryHold`
  (LMB-hold); the E2E was last green before that PR. The cases were rewritten to the authored mapping (PR #293),
  including T1-10-H, whose old "release pauses, re-press resumes" assertion described the removed RMB behaviour
  and is now an explicit detach assertion.

**New gaps recorded (not yet implemented):**
- **205 of 213 authored montages never play**, 317 notifies unused (#277).
- **~175 gameplay-bearing `TimelineComponent` records unported** (#278): 135 goo pipes, 12 vault doors,
  10 secret bookcases, 57 secret thin-wall stash pairs, 4 gates, 2 ladders, 4 portals, 14 vents.
- **58 authored abilities have no port implementation**; 4 port tools have no authored ability (#276). A 10-batch
  plan is posted on the issue; no batch is implemented.
- **Niagara**: 84/120 systems never placed, renderers collapsed to additive billboards, 46/49 override keys ignored (#279).
- **`CT_WireCrank.CrankDuration` is evaluated at authored level 0** (6.0 s). Levels 1–2 (5.0 / 4.0 s) are
  unreachable until upgrade-rank tracking exists — labelled `PORT_DECISION`, not a wire-up (#280).
- **Dead generated keys**: `turret.fire_vfx`, `detection.json`, `clues.npc_spawners` (#263/#264 family).
- **UE 5.5 reference deltas**: menu BGM where the shipped game is silent, loading not muted, mistimed countdown/VO,
  unmapped scripted VO (#282); Vistara prompt/feedback (#283 — PORT_DECISION+HARD_LIMIT, see issue #283); per-scene lighting foyer +28.4 %, parlor +28.4 %,
  street +25.4 %, safe room +87.3 %, cooler/desaturated (#284); 18 of 30 keyframes unverifiable for capture-coverage
  reasons, not code (#285).

**Correction ledger (claims withdrawn after re-measure):** the geometry audit's `SM_FacadeLrgA_Mid` "lost surface"
claim (3 authored = 3 GLB primitives, withdrawn) and the 3,365-placement figure (real drops: 118 total / 81 genuine
unique-material losses); `#236`'s guard cap closed as measured — no authored per-difficulty count exists.

## Docs/ratchet refresh — 2026-12-01 (headlines only, no new gate run)

Tip `dd1f193` (PR #147 merge). No Godot run: gate evidence is unchanged from
`bb1fc88` (serial **64/64**, `FINAL_GATES PASS gates=64`,
`docs/reports/logs/final/`). This wave regenerates the headline sections from
`final-run.log` / `compile.log` (244/0) / `gate_manifest.log`
(**115** tracked / **76** reachable / 39 retired / 0 orphans) /
`gate_ratchet.json` and lands the floor raises the Wave-20261201 report left
open: manifest tracked **113→115** (reachable **76** pinned as an explicit
minimum) and `p0b_capture.poses` **7→9** per #144 (both at/above the committed
9-pose dry-run manifest; `dry_run` floor already 9). Closes **#76** (DF-01/02/03/07),
**#85** (port-copy `:362→:381` with the `hud.gd:4238` twin) and **#144**.
(#86 `spawners.json sources` guard stays with open PR #149 — no duplicate here.)
`official_observation_diffs==[]` is now pinned by the owning probe
`audit/delta-fidelity/analyze_counts.py`.

## Wave 2026-12-01 — integrator landing

HEAD `bb1fc88` (Merge PR #84; merged to `main` as `dd1f193` via PR #147 with
scrubbed machine paths, gate evidence unchanged). One serial **64-gate** run
`FINAL_GATES PASS gates=64` (`/tmp/opencode/final_gates_b1fc88.log`, `EXIT:0`,
evidence `docs/reports/logs/final/`); `make audit` `AUDIT PASS` (12664/12703,
baseline matches); `make gate-ratchet` `GATE_RATCHET: PASS` (`measured_on=a0030f6`).
Report: [`docs/reports/wave-20261201.md`](reports/wave-20261201.md);
census: [`docs/reports/audit-census-20261201.md`](reports/audit-census-20261201.md);
P0 restore: [`docs/reports/p0-levels-restore.md`](reports/p0-levels-restore.md);
GPU adjud: [`docs/reports/logs/gpu-adjud-20261201/ADJUDICATION.md`](reports/logs/gpu-adjud-20261201/ADJUDICATION.md).
No wrapper/producer/gate code changed; gamma lanes left unmerged (see wave report).

- **Gates:** compile **244/0**, run_tests **336** `fails=0`, M2 **12/0**,
  E2E **311/311** (A2 22/22, P2 17/17 `expected_fail=0`), manifest
  **115/76/39/0**, capture dry-run/manifest **poses=9**, self-test 23/23,
  KF27 reference-only **9/9**, route self-test 62/62, audit 12664/12703,
  texture 1567/796/1/0, strings 311/199/112, perf-guard 78/78,
  export-preset-guard 9/0, S12 matrix 8/0. Floors raised by the docs/ratchet
  follow-up (#76/#144): manifest tracked 113→115 (reachable 76 pinned),
  `p0b_capture.poses` 7→9; the exact pre/post diff is in this wave's PR.
- **GPU (serial Xvfb, 107 levels present):** KF27 pinned **5/9**
  (emitter absent, band/registration terms fail); C_55-clear wide **8/9**
  (only `glow_falloff` fails; authored fake-glow width, no shader change);
  exposure medians **23.28 / 39.74 / 39.01** (gate ~16 pts darker);
  landscape discard↔raw RMSE **0.0914** (was 1.0077), off↔raw **0.0623**;
  P5 **28/28** `GEM_PAYLOAD layers=21`. No live-ref 120-row scoring; `route_claim=none`.
- **Defects filed #89–146 (all OPEN as filed; #144 closes in this wave — see the refresh note above; acceptance = the check that closes the issue):**
  #89 NPC wall penetration; #90 electrocuted anim unbound; #91 light-budget voids;
  #92 climb-through-walls; #93 long-range lightning VFX; #94 dead turrets;
  #95 M2 spawn split-brain; #96 contract binding silent no-credit; #97 safe-room PORT_DECISION;
  #98 Den station chain; #99 payout ring/silent-zero; #100 XP mapping/unlocks;
  #101 Wwise partial (14/23, 4/8, 16/50); #102 roster bucket never assigned;
  #103 VO 645→60; #104 gramophone diegetic gap; #105 civilian hearing bypass;
  #106 HUD gem/noise/status/health; #107 wardrobe/ledger/map/prep/countdown/briefing;
  #108 EQS band unenforced; #109 3D-vs-planar arrival; #110 LOS mask split;
  #111 WaitDeviation ignored; #112 smoke 6 s mid-air; #113 sap refund >MaxAmmo 4;
  #114 lantern silent; #115 clue invented light; #116 ammo-cache bottles→99;
  #117 blocker basis transposed; #118 flat veils; #119 vine volume mismatch;
  #120 swivel pause/reset; #121 silent turrets; #122 projectiles free-cover;
  #123 alarm POV 0.6 vs 1.0 m; #124 PaperStack GLB −1.64%; #125 parse_gameplay drops;
  #126 shock GE unparsed; #127 turret VFX unbound; #128 schema blind to 19 payloads;
  #129 T1-22-E screenshots; #130 gate-count assertion; #131 heredoc interpolation;
  #132 Opts.Parse; #133 out-dir escape; #134 `--help` regenerates; #135 wrapper hardening;
  #136 M2 spawn in wall shell; #137 toast 2/23 (Taken+Deposited wired, rest unbound); #138 JawTrap stim/geometry;
  #139 Fixer role; #140 game_data overclaims; #141 sight fallbacks; #142 belt-prop proxy;
  #143 gutted-log ratchet pin; #144 `p0b_capture.poses` 7→9 stale; #145 vine line mask;
  #146 ward veil invented color.
- **Known follow-ups:** crash-safe `extract_levels()` fix NOT applied (P0 report §32–49);
  gamma-74/75 cherry-picks unmerged pending their own serial runs;
  120-row live-ref + P5 visual score still pending.

## Phase 3 final — 2026-11-28 (prior)

Fifteen of sixteen tasks verified; `played-route` is a documented blocked
partial. Final gate evidence: `docs/reports/phase3-final-gates-20261128.md`
(59/59 at `5337828`, code head `900f8eb`, `measured_on=900f8eb`). GPU:
`docs/reports/phase3-gpu-20261128.md`. Route:
`docs/reports/phase3-played-route-instruments.md`.

- **Gate integrity:** 59 gates, every runner gate bound, 40 orphans classified
  (39 retired + 4 registered), errscan marker/footer/min totals, ratchet
  fail-closed on missing/zero/duplicate keys. Floors raised (compile 234,
  run_tests 329, E2E 310, nav 97, cubemap 51, GC 55, manifest 112/73, audio 135,
  VO 60, den_window 44, route NPC 4, errscan run_tests 495); none lowered.
- **KF27:** `foyer_beam_wide` frames the authored card at **18.0/40.0** and
  scores **5/9**; the pinned `foyer_beam` is **5/9**. The four failures are
  beam material (band **38.80 %**, **six** bands, glow falloff, core saturation
  p95 88), not framing. Reference-only remains **9/9**.
- **Landscape:** `gap_view` has a subject (~1 % of frame); RMSE
  discard↔raw **1.0077** (19,489 px), off↔raw **0.0769** (1,360), so the A/B is
  measurable. The mask itself is unchanged (`vis > 0.5` discard).
- **AEM:** meter reaches an exact fixed point at scene EV100 **−0.864**
  (target=adapted −4.864, exposure 0.2617, residual **0.000 EV**), but the
  fixed path (1.150) is **2.14 EV** brighter; default stays `fixed`, the meter
  is not promoted.
- **IBL:** HDR faces are real (all three cubes `.hdr`, `transfer=linear`,
  non-zero energy); ambient energy **0.001540** vs the 0.16 flat substitute and
  darkens the scene, so default stays `off`.
- **UI:** authored `#636EEC` renders `#636eec` (delta 0); prompt contrast
  **3.03–4.32** is recorded as a UI2-03 DELTA, floor 4.5 unchanged.
- **StateTree:** census **92** (3 enter + 89 transition), default `off`,
  `patrol` fail-closed; writer spike deviates 0.255 m (off/shadow 0.000);
  1/17 authored events emitted. No cutover.
- **Nav:** v2 census **78/2** (Guildhall), **60/4** (Old Manor), **4/0** (FTUE);
  raw pairs emitted; per-actor door audit; prison blocked both ways when closed;
  `NAV_DELTA` 22/0. Default `off`.
- **Audio:** rain converter 10→1 with warning; VO **307/645** mapped (338
  tabulated); the 3 music keys and 24 unnamed buses are **not recoverable** from
  the cook; `FS_Layers` double-ban refuted (five remain PORT_DECISION).
- **GC / Destructibles:** `GC_ChestTrunkALid` extracted; **93 fallback
  confirmed** (intact lid only, no fracture mesh; 0 other diffs). Hold-F stays a
  labelled PORT_DECISION.
- **Cleanout:** first-class mode; `Mission.Guildhall.LootTheRoom`, `free_play=false`,
  **3300 s mission_row**, safe-room spawn; banks once without Contract 2 credit
  or reward; S2-13..22 (E2E 310/310).
- **Played route (blocked, not relabelled):** 11/27 beats captured (6 driven +
  5 partial), 45/120 rows, `route_claim=none`; blockers S12 spawn floor 23.1585
  vs dressing 25.0, S13 local area only 5.81 m, S06 reach 1.9348 vs 1.75 m,
  S19/S20/S22/S23 NPCs 85.4–150.7 m. The driver/scorer/telescope are in place;
  the remaining work is Phase 3C content. **Superseded by the Phase 3C
  correction below and [`docs/reports/phase3-played-route.md`](reports/phase3-played-route.md):
  13/27 beats (6 driven + 7 driven_partial), 64/120 rows; only S12 stays
  blocked** (S06 capsule-centre `driven_partial`, S13 `driven_partial`
  45.58 m net, S22/S23 reachable via authored Lounge `C_20` ~1.6 m).

### Phase 3C route correction — 2026-11-28

The blocked classification above is superseded by
[`docs/reports/phase3c-triage-20261128.md`](reports/phase3c-triage-20261128.md):
only **S12** is a content/spawn-selection defect. **S06** was the port's own 3D
feet→Area3D reach metric (the ledger is authored open *on* the desk) plus a
straight driver line through the authored office chair; the capsule-centre fix
and a chair-aware approach make it `driven_partial`. **S13** was mostly the
driver's eight-6 m-probe budget plus a follow leg cancelled by its own −0.9147 m
climb abort; `moved_m` (net) and `best_probe_m` (budget) are now separate, and
the authored catwalk/stair chain reaches the street (45.58 m net, door **opened**
by real `[F]`) as `driven_partial` at 18.9 m from the saloon candidate / 84.7 m
from the KF16 truck candidate (identity open). The **NPC** result is a spawn-anchored
30 m probe plus the 4-guard `PORT_DECISION` selection: the authored Lounge
constable `C_20` covers S22/S23 (1.6 m); S19/S20 record no spawned guard at the
portico/terrace. No NPC is moved and the 4/6/8 count is unchanged. S12
(safe-room spawn/selection) stays open to the `s12-spawn` lane and no floor is
invented at 25.0. Evidence:
[`docs/reports/logs/p0b-route-driver/phase3c_route/`](reports/logs/p0b-route-driver/phase3c_route/).

## Phase 1/2 integration — 2026-11-27 (headless gates, no GPU score)

Seven lanes merged (six by cherry-pick, mirrors by fast-forward at `07ecb56`)
and the P4.1 producers were regenerated. The port now has the authored
landscape visibility rule + A/B switch, the authored 2 cm beam core and KF27
cue, GC bookcase/cabinet leaves and authored containers, the authored navmesh
runtime behind `TAT2_NAV` (80 Guildhall links, door state rule), W11 VO/music
keys/FS_Layers, the P4.1 AEM model/IBL cubemap chain, and the U-4 21-slice
authored Light Gem.

- **Light Gem payload is real now.** The real extractor initially wrote
  `slice_00png` (missing dot); the HUD could not import it and P5 stayed
  `PORT_APPROX`. `Exporter.cs` now adds the dot, the 21 slices import, and the
  probe reports `GEM_PAYLOAD present=true: layers=21 table=21
  kind=directional`. The native index selection remains `derived-approx`
  (`mapping_kind=directional`).
- **Beams** are an authored-parameter match (15/15 terms, 330 cards,
  `max_axis_err_deg=0.000006` — the 330-card total; Old Manor alone reads
  `0.000005`), the KF27 contract is one band 40.0–40.5 % and emitter
  17.8 %/40.0 %, and the reference calibration is 9/9 (`--reference-only`). The
  first **port-side** `foyer_beam` capture scored **5/9** — one band at
  **50.00 %**, emitter **(0,0)** absent, glow offset `(+78.04,+79.46)`, cream
  **1.30 %** — see `docs/reports/gpu-phase12-20261127.md`. That frame is end-on
  (eye 4.44 m from the card, 17° off-axis), so it is a framing result, not a
  material verdict.
- **Landscape** `vis > 0.5` discard is pinned by `probe_landscape_mask` 7/0
  (three diagnostic modes, 50/50 mask, Guildhall component 12 safe-room gap).
  The raw-mask pixel A/B is still the integrator's GPU step.
- **Navmesh runtime** is authored (Guildhall 2958 tiles / 14,930 polys; Old
  Manor 1469 / 9275; FTUE 1558 / 5587; `max_poly_verts=6`,
  `decompress_fail=0`). `nav_runtime_probe` is 70/0; `TAT2_NAV` defaults **off**
  and the FSM still drives. N-P3 default-on and trajectory deltas remain.
- **Audio** control is **135/0** (was 123) with `music=2 music_keys=6/9`; 14/23
  switches, 4/8 states, 16/50 RTPCs and 142 curves. VO director **60/0** (was
  53) with **307/645 lines mapped, 338 unwired** and counted by owning-system
  gap. State-property rows and the full Wwise effects/mix are still deferred;
  the 3 unnamed music keys and 24 unnamed buses are **not recoverable from the
  cook** (0/91 `AudioBus` named, no `AkTrigger`) — not pending extraction. The
  `blood_moon` rain 10.0 now uses the one documented
  `rain_intensity_01()` converter (see
  [`phase3-audio-20261127.md`](reports/phase3-audio-20261127.md)).
- **P4.1 exposure/IBL** AEM 77/0 and cubemap 37/0 with no PENDING data block.
  `CUBEMAP_ORIENT` records a daylight `+Y < -Y` luminance WARN (0.0680 vs
  0.0712). GPU-measured: the IBL ambient path carries energy **0.00005** and
  darkens interiors by design (default stays `off`). The AEM adaptation loop is
  at its fixed point (`adapted == target == -4.863`), BUT the meter path is
  **NOT CALIBRATED**: the metered scene EV100 **-0.863** is 2.14 stops brighter
  than the **-3.0** anchor assumed by the fixed path
  (`1.150 / 0.2615 = 4.40`), and no ≥25 s settle measurement has been made
  (gate luma 23.49 → 8.82). Default stays `fixed`; the `model`/`meter` path is
  not promoted.
- **Mirrors** are the negative-determinant split (`07ecb56`); the measured draw
  census is **3,297 = 3,119 MultiMesh + 178 standalone**, with **464** splits and
  **103** baked variants (**31,097,388 B**). The GPU readback is **measured
  PASS** (`MIRROR_PROBE RESULT control_ok=true … pass=1`, log
  `docs/reports/logs/p4-mirrors/p4mirrors_final.log`); it is a culling /
  compensation probe, not a lighting capture.
- **49-gate set**: compile 228/0, `run_tests` 327/0, audio 123, VO 53, AEM 77,
  cubemap 37, P5 54, beams 9, landscape 7, nav 70, GC 52, locks 162 (152+10),
  capture 7 poses / self-test 23 / KF27 9/9 (`--reference-only`; the first port
  `foyer_beam` is 5/9), audit 12660/12703, texture cap
  1567/796/1/0. VO 53 / AEM 77 / cubemap 37 are **carried forward** from their
  standalone logs, not printed by this runner (see `REWRITE_SUMMARY.md`
  §Verification evidence).
  Evidence:
  [`reports/integration-20261127.md`](reports/integration-20261127.md).

## Phase 0a — truth / save / gate hygiene — 2026-11-27 (prior; superseded by Phase 1/2 above where they differ)

Phase 0a is a **no-GPU** truth pass: restore the owner save, make the stated
gate/docs numbers match the committed evidence, put the scorecard provenance in
git, and add the staged-route self-test to the final gate set. It makes **no new
visual claim** and does not re-score a row.

- **Save baseline restored.** `/tmp/opencode/tat2-ref-prefix` is **774 files**;
  `SaveGames/` holds the owner save explicitly copied from
  `SaveGames.pre-p0b-20261126-230522/.` — `TAT_ETS.sav` md5
  **`976f8730eac989bab1c6c792343b7c00`**. The archive is untouched. Do not use
  `stage` + `tail -1` to select it; use the archive path.
- **Valid Cleanout live reference — pending, not "none".** The 2026-11-27
  capture is the **Staff of Edinburgh Item Collection Heist** (120 minutes,
  outdoor canal-side spawn), not the official Cleanout (55 minutes, brick safe
  room): 10 beats present / 12 partial / 2 wrong / 3 absent, 0 poses present /
  3 partial, 55/120 rows with a supportable subject. It is useful Den/Guildhall
  look/UI evidence; it is **not** a valid Cleanout reference. Deferred as
  issue **#13**.
- **Beam claim qualified; P4.5 implements the core, re-measure pending.** The
  authored beam geometry/material match is real (330 cards,
  `max_axis_err_deg=0.000006`), but the route2 staged `upper_foyer` frame
  measures peak row **49.07 %**, excess **131.15**, and **12**
  cream-unexplained 16×9 cells (8 on the beam row), against KF27 **40.19 %**
  and **0.12 %** cream outside the band. The clean route2-clean capture
  (`912a481`, Phase 0b) reproduces the S24 three-frame set with
  `beam_visible=true`; the numbers above are from the earlier route2 frame and
  are not re-scored here. P4.5 added the authored **2 cm fake-glow core**
  (`Fake Glow Thickness` + `Fake Glow Center Power`, consumed from
  `materials.json`), exposed the wide side lobe / sphere-mask trio /
  `EdgeFadePower` as authored uniforms but deliberately leaves them inert (no
  serialized sphere centre and no noise mask; the side lobe would restore the
  1 m cream slab), and added the `foyer_beam` KF27 cue. The corrected KF27
  contract is **one band 40.0–40.5 %**, emitter **17.8 %/40.0 %**
  (`build/qa/kf27_beam_reference.json`), but the GPU re-measure at that pose is
  the integrator's and has **not** been run in this lane. "Thin line, no cream
  bars" is a different-pose result and is **not** a current foyer claim.
- **Light Gem — authored array extracted; mapping derived, not yet measured on
  the real payload.** U-4 adds the `UTexture2DArray` extractor branch
  (`T_stealthball_Array`, 21 × 256² PF_DXT5 → `slice_00..20.png` + manifest),
  `tools/parse_stealthball_array.py` (measured cap fraction/centroid/angle per
  slice, `mapping.kind` = `directional` or `area_ramp`) and the HUD
  `Texture2DArray` bind + slice selection. The payload is absent from *this*
  tree until the integrator runs the extractor and producer, so the rendered
  gem stays `PORT_APPROX` here; `gem_path()` reports `authored_array` only when
  all 21 slices actually bind. The native `TATUnifiedStealthWidget` index
  selection is not in the dump, so the selection is labelled `derived-approx`;
  the first real run must print `STEALTHBALL_ARRAY mapping_kind=…` and the
  probe `GEM_PAYLOAD present=true …` before any visual claim. Headless P5 still
  does not score its pixels.
- **Mirrors — P4.2 split implemented, headless-measured; GPU readback measured PASS.**
  The carried 3,312 is real for the Guildhall contract-2 base set (3,312
  authored negative-determinant mesh records). After the loader's pre-draw
  filters (271 records in the 64,956-record mission load: `duplicate=130`,
  `name_skipped=30`, `wardbox=41`, `moonshape=70`) the draw census is
  **3,297 = 3,119 MultiMesh + 178 standalone** (the six-lane integration's GC
  bookcase glass is per-instance, so 10 negative panes moved from MultiMesh to
  standalone); the old "3,215 in MultiMeshes" is **not** reproduced — it
  counted path-level multi-placements, not post-32 m-cell batch membership.
  The 15-record gap to 3,312 is **not attributed** per filter; the per-filter
  negative split is not measured. Negative instances now get their own batch:
  **103** baked local-X mesh variants (**31,097,388 B** uncompressed estimate)
  and **312** instances on the cloned `CULL_FRONT` fast path; `unbaked=0`.
  `MIRROR_RECON` reconciles `multimesh + single == bases` on every load, and
  the split apportions `source_counts` so `PERF_CENSUS.source_sublevels` stays
  at the **64,660** baseline (`make test` pins it). Standalone
  `MeshInstance3D` mirrors keep Godot's native compensation by default;
  `TAT2_MIRROR_SINGLE=baked` is the measured fallback (223 variants /
  61,972,836 B). The synthetic GPU probe now **PASSes** on the integrated tree
  (`control_ok=true`, `pass=1`; `native_mm=not_compensated`,
  `native_single=compensated`, baked/cull/single all red); the log is committed
  at `docs/reports/logs/p4-mirrors/p4mirrors_fix.log`. That is a culling probe,
  not a lighting/shadows visual capture. Report:
  [`p4-mirrors-20261127.md`](reports/p4-mirrors-20261127.md).
- **Landscape — data assertion PASS; pixel A/B pending (P4.4).** The shipped
  `vis > 0.5` discard stays (not flipped). `probe_landscape_mask` (7 checks)
  pins the three-mode diagnostic `TAT2_LANDSCAPE_MASK=discard|raw|off`, the
  50/50 synthetic mask, and the safe-room gap: Guildhall landscape component
  **12** (`Weightmap_20`) covers `(126.0,-10.43)` and `(114.5,-3.2)` and carries
  **no** `LandscapeVisibilityLayerInfo`, so the resolved mask is **0.0 < 0.5**
  and the gap is visible; control component 0 (`Weightmap_6`) has real 1.0
  holes (58/64 sampled), so the rule is not vacuous. The GPU raw-mask A/B is
  still the integrator's; no pixel claim is made here.
- **Provenance.** `row_route_matrix.md` and `ADJUDICATIONS.md` moved from the
  git-ignored `build/qa/review_20261124/` to
  `docs/reference/clip_1795033698901/`; the scorecard/rescore/live-ref/plan
  references were updated. The 2026-11-24 recording and its 281 frames remain
  outside git (capture media is not committed).
- **Official V6-03 erratum.** The scorecard's **official** cell now records the
  measured emitter **17.8 %/40.0 %**, **one** band at **40.0–40.5 %**, and the
  cyan node **above the doors**; the old 56 %/two-beam/ceiling-diamond text was
  a transcription error. The **port-side** cell and the 120 tally are untouched
  (Phase 3).
- **Tally note.** The 2026-11-24 tally (**48 scored / 56 N/A / 16
  UNVERIFIED**) predates W10; V4-07/V6-03 were re-scored in W9-P1. No row token
  changed in Phase 0a. **Erratum pointer (Phase 3):** the tally is stale for six
  rows built in P1 and G5-02 is recorded **MISSING** where the route never fell;
  see `docs/reports/phase3-plan-20261127.md` §1.4. The tally is not re-scored
  here — it changes only with owner sign-off.

**Phase 0b (2026-11-27):** the **45-gate** set was re-measured at `912a481`
(45/45 exit 0, every count unchanged) and the clean route2 capture
(`status=captured`, `git.dirty=false`, 13/14/0, 17 frames, 18 PNGs) is the new
route provenance. Evidence: [`reports/final-20261127-phase0b.md`](reports/final-20261127-phase0b.md),
[`reports/logs/p0b-route/route2-clean/`](reports/logs/p0b-route/route2-clean/).
The 44-gate logs were measured at `5135f53`, committed on `main` at `3d62f6b`,
and the Phase 0b run replaced the logs in place at `912a481` (pre-Phase-0b
copies remain recoverable at `912a481` and `3d62f6b`).

## W10 FINAL — 2026-11-27 (supersedes the P1/W10-P2 sections where they differ)

Merged wave: **P2-ST StateTree B2.1**, **P2-NAV Detour spike**, **P3 Wwise
control plane**, **P5 UI**, **W10-P2 data**, and the **Den restore**. Measured at
`5135f53` in one serial `build/qa/run_final_gates.sh` run — **44 gates, all exit
0**, logs in [`reports/logs/final/`](reports/logs/final/), report
[`reports/final-20261127.md`](reports/final-20261127.md). `compile` **217/0**;
`run_tests` **324/0** (suites **119** cream and **121** audio registered); M2
**12/0**; E2E **300/300** (T1=117 T2=110 T3=25 T4=14 S2=12 A2=22); p2 **14/14**
with `expected_fail=0 expected_delta=0 fixed=0 unexpected_fail=0`; parity-only
**60/60**; cream **GREEN** (`passes=5`); audio **71**; P5 UI **44**; Den spawn
**9**; P1 probes **86/47/7/44/31**; audit **12,660/12,703**, 0 unexpected;
string audit **311/311/199/199/112**; perf guard **78/78**.

- **Collision truth correction.** The probe now gates authored **element**
  coverage: `COL_MAPS PASS maps=3 min_coverage=0.869 dropped=0 planar_skipped=2
  coverage_ppm=868852` (Guildhall 866/952 = 0.910, Old Manor 641/703 = 0.912,
  FTUE 477/549 = 0.869; runtime `no_record=0`). The old `coverage=0.989` /
  `976321` counted invented render-trimesh fallbacks; the probe still prints it
  as `coverage=` for continuity but `element_coverage=` is the gate. Not a
  regression: the element count is invariant across the definition change.
- **Texture cap target-set move.** `capped 797 → 796` with the accepted
  `texture_refs 1523 → 1522` drop (the wrong male-top default is no longer a
  bind); targets 1568 → 1567, `offenders=0`, one alpha-critical kept.
- **Cream / p2 are closed.** Suite 119 is green and fails on any invented-white
  regression; both pants checks are hard, so p2 has no expected failure. The
  checker enforces `expected_fail/expected_delta/fixed` as exact zeros.
- **P2-ST B2.1 — shadow only.** Payload-v2 node parameters are read by node
  identity (566/566 keys, 676 bindings). Coverage: `fully_covered_trees=1`
  (`ST_Subtree_IntruderNoLongerSuspicious`, now NAMED vacuous: 4 states, 2 of 3
  tasks are PORT GAPs), `fully_parity_covered_trees=0 of 21`; task 326/139/56,
  condition 233/35/20. `TAT2_STATETREE` remains `off` and a test asserts the
  default; `patrol` now **fails closed** (`attach()==null`, `push_error`) without
  the experimental `TAT2_STATETREE_WRITER=on` writer spike. One authored event
  (`StateTreeEvent.StimChange`) is emitted live from the hearing path; 16 of 17
  remain unemitted. The FSM still drives — **no cutover**. Report:
  `docs/reports/statetree-3b1-20261127.md`.
- **P2-NAV — authored consumer landed behind `TAT2_NAV` (off).** The cooked
  Guildhall navmesh is extractable (2,958 tiles / 14,930 polys / 221 raw
  off-mesh records / 240-45-45 cm) and `tools/parse_nav.py` now emits the
  compact runtime asset. The 221 records are 123 exact unordered pairs and
  **80 logical links** (census v2: **78 bidirectional + 2 one-way**; the legacy
  v1 canonical-only count read 35 bidirectional + 45 one-way) after the
  parallel-copy merge; Old
  Manor is 216 -> 113 -> 64 and FTUE 11 -> 8 -> 4. `nav_runtime.gd` builds one
  `NavigationRegion3D` per map (`TAT2_NAV=off|on`, default off), waits for the
  map commit before guards spawn, adds the 80 `NavigationLink3D`s and the
  state-gated door links (leaf midpoint + normal, enabled >70 degrees, skip
  snap >2.5 m). The headless probe proves the 3-waypoint doorless doorway
  (4.15 m), the prison east->west link-on/off path, and the off/missing-asset
  negative controls. Still open: default-on (N-P3), full-gate trajectory
  deltas, and the one authored drop link (`NavLink_71`) whose endpoints are
  ~6 m off the mesh. The closed prison doorway's partial path was the
  unconsumed authored link, not a tile defect.

- **P3 audio control plane — partial (post-3B.3).** `audio_control.json` carries
  14/23 switch groups, 4/8 state groups, 16/50 RTPCs and 142 curves; footstep
  surface/gait, interior/exterior, modal state, `FS_Layers` and the detection
  RTPC→music gain/pitch are wired, and the sound→**sound** VO beats whose
  systems exist are wired (guard damage/attack: 39 lines). State property rows,
  music switch decision trees and named-RTPC low-pass are deferred with reasons.
  The 3 unnamed music keys / 24 unnamed buses are **not recoverable from the
  cook** (0/91 `AudioBus` named, no `AkTrigger`); the 5 unproduced `FS_Layers`
  values are a `PORT_DECISION` with the double-ban rationale refuted. Not a full
  mix/music/VO port. #101 raises the modelled slice without touching the cook:
  all 9 id-only switch groups (via `unnamed_values`) and 3 of 4 id-only state
  groups (via authored override states) are settable by id with totals 23/8/50
  pinned (the 4th has no authored values or states and stays fail-closed),
  `Character_isLocal` = 1.0 is recorded at control load, the authored
  music-playing flag tracks real music playback, and `Player_Downed` tracks the
  real downed flag (restored on revive/spawn). Switches with no consumer path
  stay unwired on purpose (`select_media` only serves footsteps); the 3
  unresolved music keys stay id-only.
- **REF4 audio #282 — port side fixed in `audio_manager.gd`, one caller replay
  left open.** The menu score no longer follows the player into missions
  (`play_bed_scene` stops the MainMenu_C-scoped `title` kind; missions ship
  `mission_music.enabled=false`), loading is true digital zero (all five
  content buses muted, in-flight countdown/sustained loops stopped, every
  one-shot entry point refused while silent), and the silence engages from the
  loading overlay's visibility because `begin_loading_silence()` had no
  production caller. Still open (caller-owned, not a mix defect):
  `mission_controller.gd:1053-1056` replays the 6 S09 prep ticks and the FTUE
  `fairy_intro` line at every non-Den map load, over the loading dismissal —
  those two calls belong to the prep lobby only. Owner: audio/gameplay.
- **P5 UI — headless-verified, not visually scored.** Light Gem lit-cap +
  direction plus the U-4 authored 21-slice array bind/selection (payload absent
  in this tree; the synthetic 21-layer bind and the derived mapping are pinned
  by the probe), card/compass,
  loadout hotbar, pause blur/dim with the HUD hidden, the 11-line KF13 briefing,
  `CRANK [LMB]`, and authored map names. The one new invented literal is the
  documented `Thieves' Den` map-name port copy (`_display_name_for`, currently
  `contract_table_ui.gd:381`; `hud.gd:4238` order-gated twin; string-audit
  ceiling 112). The capture harness (`build/qa/capture_p5_ui.gd`, 12 screens ×
  720/1080 + a pause backdrop) and `build/qa/ui_pixel_stats.py` exist, but the
  GPU capture and the visual score remain the integrator's step.
- **Den restored.** The narrowed developer-mesh skip brings back the authored
  shell/floor; `DEN_SPAWN PASS checks=9` pins `source=authored`,
  `pos=(5.669,40.117,270.686)`, 2,434 meshes, 3,017 collision shapes and the
  authored start-marker/floor ray.
- **Still pending:** a **valid Cleanout live reference** (the 2026-11-27
  capture is the Staff mission, issue **#13**) + the 120-row baseline, any GPU
  capture (UI pixels, beam falloff, exposure), StateTree cutover, audio
  state/music layers, navmesh runtime consumer, `Destructibles/` + GC census,
  perf matrix.

## W10-P2 data wave — 2026-11-27 (superseded by W10 FINAL above where they differ)

One lane on `w10/data-wave` (base `8a3ad62`) regenerated the private data copy and
fixed three measured data defects. Report with all lines:
[`reports/w10p2-20261126.md`](reports/w10p2-20261126.md); logs:
[`reports/logs/w10p2/`](reports/logs/w10p2/).

- **Invented white emission — closed.** `_apply_ue_emissive()` now requires an
  authored `EmissiveColor` or an emissive map; a strength-only material gets no
  emission and is counted in `tat_invented_white`
  (`_invented_white_count`, `invented_white_count()`, and the
  `invented_white_count`/`invented_white_materials` result keys). The cream proof
  is registered as suite **119** (`CREAM_PROOF: GREEN passes=5`), so `run_tests`
  is **323**. A synthetic authored-colour control proves the fix does not
  suppress real emission. The cream bars in the three captures remain the
  `SM_LightBeam` cards; that is a separate beam-material item (P4).
- **Civilian pants albedo — closed.** `parse_materials.py` treats
  `BaseColorOpacity` / `BaseColorOpacity Map` as the authored base colour (alpha =
  opacity mask) and keeps `Source Color Texture` only as a fallback. Measured:
  19 albedo bindings corrected (all civilian clothing, glasses/hats, the skyline
  `MI_HorizonA`, `MI_StoneWallA`), 75 bogus opacity binds removed (those maps were
  base colour, not alpha, so `BLEND_Masked` surfaces were at risk of holes). p2 is
  `expected_fail=0 expected_delta=0 fixed=0 unexpected_fail=0` (14/14), and
  `test_w10a2_civilian.gd` asserts body slot 0 = `T_CivFemale_Common_01_Pants_D`
  (23 checks). `texture_refs` in the audit drops by exactly one
  (`T_Civ_M_01_Top_D.png`, the wrong male-top default) — expected, see the report.
- **Collision classification — corrected, coverage re-based.** `mesh_collision.json`
  gains the additive `no_simple_collision` map (334 BodySetups with no `AggGeom`:
  293 `complex_as_simple`, 41 `no_collision`) and no longer treats a package with
  no BodySetup record as authored complex collision. The probe now gates on
  authored **element** coverage: Guildhall **0.910**, OldManor **0.912**, FTUE
  **0.869**, `COL_MAPS PASS min_coverage=0.869 coverage_ppm=868852 dropped=0`.
  The old 0.989/0.976321 was inflated by counting render-trimesh fallbacks as
  authored. Turret/no-collide paths stay authored `no_collision`.
- **`GC_ChestTrunkALid` — measured, deliberately not "fixed".** The collection is
  not in the shared extracted tree; a private filtered dump shows its
  `AutoInstanceMeshes` is the **intact** lid (`SM_ChestTrunkALid`, 51 instances),
  so using it as the broken overlay would be a regression. The labelled
  `SM_ChestTrunkALid_Broken` fallback stays (`fallback_broken=93`) and a producer
  guard refuses an intact auto-instance mesh. Landing
  `extracted/json/Destructibles/**` + `normalize` is the integrator step; the
  expected post-dump census is stated but **not yet measured** in-tree.


## P1 status — 2026-11-26 (newest; supersedes the P0b section below where they differ)

The P1 route-content wave restored the S12–S26 subjects in five lanes (safe room,
blue doors, beams/foyer, ward/alarm, street) and measured them at
`78884fe` (`3998761` merged tip + one integration fix) in one serial run of
`build/qa/run_p0b_gates.sh`: **40 gates** plus the cream expected failure, logs
in [`reports/logs/p1/full/`](reports/logs/p1/full/), report
[`reports/p1-integration-20261126.md`](reports/p1-integration-20261126.md).
`compile` is **213/0**, `run_tests` **322**, E2E **300/300**, p2
`expected_fail=1 expected_delta=0`, and the five lane probes are
**86 / 47 / 7 / 44 / 31** checks. **P1 is not Parity Complete**: it makes the
route subjects present and scoreable; the visual score still needs a port
capture, and the live reference/120-row baseline remain unscored (no GPU run in
P1).

- **Safe room (S12/KF14) — present.** `SafeRoomPortalOutline` (authored
  `BP_EscapePoint` emerald `#7EFF9B` / violet `#C651FF`, `SummonBox` size, violet
  `Door_Light`), the `BP_ToggleableLanternA` port (`5.0` / `#FFC277` / 80° /
  4.5 m spot, glass emission 6.0, `[F] TURN ON`/`[F] TURN OFF`), and the
  `"SPIDER"` `SM_PosterWantedA` flyer (UV cell proven) are anchored to authored
  landmarks. The shimmer/particle components remain `APPROX_SHADER` (HL-1).
  V6-01, G1-05, V1-04 scoreable.
- **Blue double doors (S21/KF24) — present.** The four authored
  `BP_Manor_Porch_Door_8x8_C` pivots spawn; the leaf binds **two** authored slots
  in GLB order (`MI_TrimMetalA_brass` diamond mullions + twin pulls,
  `MI_ManorTrim` slab). There is no authored “blue paint” or glass material —
  those reads are lighting. The HUD secondary row is a real keycap +
  `[F] [HOLD] LOCK`, flipping to `[F] CLOSE`; `[HOLD] LOCK` re-locks inside the
  authored `MinLockLevel 2 / MaxLockLevel 3` band (floor used for an unlocked
  door, `PORT_DECISION`). V3-03, UI2-05 scoreable; PG-2’s lockpick art is
  **HARD_LIMIT** (dial exists with authored arc parameters; the UMG widget tree
  is absent from the dump) and its node-name mapping is `PORT_DECISION`.
- **Beams / foyer (S24/KF27) — authored-parameter match.** `tat_beam.gdshader`
  now carries the authored `MI_LightBeam_SM` model: 1.5 cm centre line at
  opacity 0.5, 6 % fake glow (8.5 cm), 25 m fade, HDR `(5.0, 4.3813, 3.5156)`
  × 3.0, additive/unlit/two-sided; the P0a column-2 axis/length fix is
  untouched (330 cards, `max_axis_err_deg=0.000006`, `clamped=0`). The foyer
  vitrine/armchair/plaque/floor-plate dressing is built; the exact shipped cyan
  ceiling node is **HARD_LIMIT** (the POI record is `hidden_in_game: true`;
  the visible KF27 node is a BP/Niagara overlay) and the port uses a labelled
  `PORT_APPROX` lozenge at the authored light position. V6-03, V4-07 scoreable.
- **Ward / lockdown / alarm (S25–S26/KF28–29) — restored.** The flat violet
  pane is gone: `ward_zone.gd` adopts the authored `SM_BlockerWard_*` shards
  (233/233 paired on Guildhall, 6 m nearest-ward cap, 7-shard foyer cluster),
  `vine_lock.gd` reproduces the authored `BP_OneWayBarrier` green door ward
  (2.6 × 3.4 m plane, `0.16 × 2.56 × 3.36 m` BlockerBox, tint
  `(0.1334, 1.0, 0.0)`), and a beam trip seals both and raises the jaw-trap
  status icon. Contact-dwell shatter → ward/vine collapse + crimson alarm
  spotlight (authored cone 15° / range 15.32772 m; colour/energy `APPROX_LIGHT`)
  + `guard_alerted` sting. The crimson spot **sweeps the authored
  `_swivelAngle = 30` envelope** (±15°, `_swivelPauseSeconds = 5` at this
  variant root, trapezoid opening on a `+amp` dwell per #120), so a still frame
  can legitimately show it 15° off vertical; `probe_p1_ward` pins the register
  forward, the 15° half-angle, the envelope, and the aim relative to the live
  offset. The Kismet shatter trigger is a `PORT_DECISION`
  (HL-3). V6-04, G5-03, G5-04, V1-07, UI5-06 scoreable.
- **Street / car / gate / MACLEOD (S13–S20/KF15–16/18/23) — present.** The
  authored `BP_Automobile_Truck_A_Alarm_C_3` carries `[F] INTERACT`, the
  authored `Play_Obj_Vehicle_Car_Horn_OneOff`, the 10 s alarm with the 2 s
  headlight flash (50 lm, `CurveFloat_2` keys 0/1/0), and the authored
  `AI.Stim.Hearing.CarAlarm` row (50 m). `SM_SignMacleod` emits the authored
  `M_Crystal_Glow` tint at the 4.0 loader cap (authored 5.0). Crates, ladder,
  weeds, wall light, gate sign (4 surfaces), 2 griffins and the transformer
  plate are authored and pinned; the wet path uses the existing
  `ground_wetness=1.0` + Puddle bindings. V4-05, V4-06, V1-05, V3-01, G1-04,
  AU5-01 scoreable; V4-04 is **PARTIAL**.
- **HARD_LIMITs recorded, not faked.** `BARRON'S DEMOLITION` banner (0 name
  hits in the extraction; the only banners are the blue `KILCAIRN`
  `T_BannerSet_D` set), KF15 fallen-drum placement (assets exist, no placement
  within 12 m of the alley), the exact cyan KF27 node, and the circular-lockpick
  widget art. Beam pixel falloff and the ward/vine shader graphs are
  `PORT_APPROX`; the indirect lantern bounce is HL-7.
- **Integration fix.** The first run at the merged tip `3998761` failed
  `A2-WHITE` (1 unexplained near-white node: `SafeRoomPortalOutline` carried
  only a `material_override`, which the audit’s surface sampler read as
  glTF-default white). `78884fe` binds the same shader on the QuadMesh surface
  and keeps the override; the red proof is committed under
  `reports/logs/p1/pre-fix/`. No test was weakened.

## P0b status — 2026-11-26 (prior; the P1 section above supersedes where they differ)

The parity instruments and the honest acceptance baseline, measured on `dfa8c7e`
in one serial run by `build/qa/run_p0b_gates.sh` (35 gates + the cream expected
failure). Evidence: [`reports/p0b-20261126.md`](reports/p0b-20261126.md) and
[`reports/logs/p0b/full/`](reports/logs/p0b/full/). **P0b is not Parity Complete**; it
builds the instruments and records what is still wrong.

- **Parity-only governance — `PARITY_RESTORATION` vs `TAT2_EXPANSION`.** Every
  rule in `game/data/expansion/content_overrides.json` now carries a
  `parity_class` (11 rules, all `parity_restoration`) and the producer/checker
  fails closed on an unclassified rule. `TAT2_PARITY_ONLY=1` (default off)
  excludes every registered expansion record/node (prep skyline, personal
  Spider quest, co-op transport, briefing overrides, candle-fire nodes) and
  applies only restoration rules; off changes nothing. `test_parity_only.gd`
  proves both directions and that no shipped marker/guard/GC/loot record is
  dropped: **60/60**, 11 classified rules, 0 unclassified. This is the build the
  120-row scorecard must use.
- **Acceptance harness — tier `a2`.** One real Contract 02 Novice load now runs
  in the full E2E suite (and standalone): boot identity, guard marker/distance/
  floor/bucket, the Lounge `C_20` guard in the tracked bbox, 3 civilians with 9
  bound surfaces and `default_white=0`, a scene-wide near-white audit with 0
  unexplained, the Lounge shell rays, the 1,145-part turret census and the GC
  runtime census (`layers=174`, `leaves=80`, `visible_broken=0`, `missing=0`).
  E2E is **300/300** (T1=117 T2=110 T3=25 T4=14 S2=12 A2=22); `run_tests` is
  **322** (suites 117/118/120).
- **Parity tier `p2` — pants is the only expected failure; beam promoted.**
  12/12 with `expected_fail=1` and `expected_delta=0`: the civilian **pants
  albedo** remains a producer defect (`parse_materials` puts the authored
  `T_CivFemale_Common_01_Pants_D.png` in the `opacity` slot and
  `T_Civ_M_01_Top_D.png` in albedo). P1-BEAMS (`372bf74`) replaced the
  full-tube beam with the authored centre-line material, so the beam is no
  longer a DELTA. The gate is `unexpected_fail=0`; the data wave promotes
  `fixed` when the pants producer is repaired. **Superseded by W10-P2 above:
  fixed, p2 is 14/14 with `expected_fail=0`.**
- **Cream — beam cards confirmed; invented-white fix still RED.** The visible
  cream bars in the 2026-11-26 capture are the `SM_LightBeam` cards (axis
  fixed, full-tube material), not the moon planes. `test_w10a2_cream.gd` remains
  a standalone RED proof (not suite 119): `_apply_ue_emissive()` still invents
  white for an `EmissiveStrength`-only material and the loader has no
  `tat_invented_white` counter. The authored moon cards are safe (122/122
  `hidden_in_game`); the invented-white path is a separate data-wave fix.
  **Superseded by W10-P2 above: suite 119 is green; the remaining cream bars are
  the beam cards (P4 beam material).**
- **Capture instruments — port capture run, live reference pending.** Six fixed
  poses (`gate`, `upper_foyer`, `yaw180`, `foyer_beam`, `lounge`, `lounge_beam`,
  `beam_close`) at the shipped 54.54° vertical lens, 1920×1080, 60 settle + 5
  median frames, a Master-bus `AudioEffectCapture` tap with a headless
  `dummy_audio_driver` fallback, a tracked manifest (HEAD/seed/lens/pose), and
  the ROI script (luma/percentiles, beam rows, 16×9 cream map, KF27 criteria).
  The dry-run manifest validates (`poses=7`), the self-test is **23/23**, and the
  KF27 reference frame scores **9/9** (reference-only; the first port-side
  `foyer_beam` capture scored 5/9, see `docs/reports/gpu-phase12-20261127.md`).
  The first port run is
  `docs/reports/logs/p0b/20261126T210338Z_5301fc661750_bon/` (1920×1080, 93 s,
  audio 85.3 s at RMS −36.50/peak −15.12 dBFS; gate 23.2/10, upper_foyer
  45.8/29, yaw180 39.0/31, Lounge 28.6/23, lounge_beam 24.4/23, beam_close
  20.8/19); it confirmed the visible cream bars were the `SM_LightBeam` cards.
  After the P1 beam material and HUD-world fixes, the corrected run is
  `docs/reports/logs/p0b/20261127T015115Z_fafb78f122d5_bon/` (1920×1080, 98 s,
  audio 92.8 s at RMS −36.38/peak −15.69, 0 dropped; gate 23.85, upper_foyer
  40.88, yaw180 39.47, Lounge 28.37, lounge_beam 24.52, beam_close 21.02).
  That run showed the authored thin beam line at its poses; the later route2
  staged `upper_foyer` frame still measures **12** cream-unexplained cells with
  the beam at **49.07 %** vs KF27 **40.19 % / 0.12 %** (Phase 0a qualification;
  see `p0b-route-rescore.md`). The P1 foyer
  dressing is present. The P1-W HUD status-icon SubViewport had shared the gameplay
  `World3D` (its `DirectionalLight3D` lit the level); `own_world_3d = true` in
  `status_icon.gd` fixed it. The live reference and 120-row baseline remain
  **PENDING** owner steps; PNGs are ignored, manifests/logs tracked.
- **Live reference — prepared, not launched.** The appid 3341000 prefix is
  copied and verified at `/tmp/opencode/tat2-ref-prefix`; the blockers (Steam
  auto-update `AutoUpdateBehavior=0`, 2.2–2.5 GiB free VRAM, Wayland capture
  path, Steam Cloud overwrite risk) and the exact offline launch/capture steps
  are in [`reports/p0b-live-capture.md`](reports/p0b-live-capture.md). No Steam,
  Proton or game process was started by the prep lane.

## P1 Lane T — street / car / gate / MACLEOD (2026-11-26)

P1 route-content lane T. Evidence: [`reports/p1-street-20261126.md`](reports/p1-street-20261126.md)
and the tracked probe log under `reports/logs/p1-street/`.

- **KF16 car interact — restored.** `game/src/interact/street_car.gd` adds the
  authored `[F] INTERACT` on `BP_Automobile_Truck_A_Alarm_C_3` at
  `(19.0, 18.5304, 66.3382)`, plays the authored
  `Play_Obj_Vehicle_Car_Horn_OneOff` and drives the authored 10 s alarm flash
  (2 s loop, keys 0@0 / 1@0.2–1.0 / 0@1.1, 50 lm) on the two KF16 headlight
  spots. The authored `AI.Stim.Hearing.CarAlarm` row is emitted (50 m, Heavy,
  Long). Lens emission is dark at rest and pulses to the authored 2.0 during
  the alarm; the existing 2.0 override remains the fallback.
- **KF23 `MACLEOD` — emissive restored.** `SM_SignMacleod` binds the authored
  `M_Crystal_Glow` tint `(1.0, 0.361, 0.078)`; the post-load override enables
  that emission at the loader's existing 4.0 ceiling (authored `Emissive
  Amount 2 = 5.0`). Placement `(116.6284, 53.2895, 22.6352)` is the authored
  PeripheryA record. `APPROX_SHADER` remains for the final exposure check.
- **Already authored and measured:** 19 crates within 10 m of the KF15 alley,
  the two truck ladders, the weeds and the authored bulkhead wall fixture; the
  `SM_Guildhall_Sign` 4-surface arch, two `SM_StatueGriffonA`, and the white
  10-bolt `MI_ElectricalTransformer` / `T_ElectricalTransformer_D.png` plate;
  the gloomy `ground_wetness=1.0` + Guildhall landscape `Puddle` layers on the
  existing `tat_landscape.gdshader` path (no new shader).
- **HARD_LIMIT — `BARRON'S DEMOLITION` banner.** No `barron`/`demolition`
  name exists in the extracted JSON/assets or the nine relevant Guildhall
  level JSONs. The only banner assets are `SM_BannerB` /
  `SM_BannerWall_IronBeam` with `T_BannerSet_D.png` (the blue `KILCAIRN`
  heraldic banner), not the KF15 brick-wall banner. Not invented.
- **HARD_LIMIT (placement) — KF15 fallen steel drums.** The authored
  `SM_Metal_BarrelA/B/C` assets exist and are placed elsewhere in PeripheryA,
  but there is no barrel/cask placement within 12 m of the KF15 alley.

## P0a status — 2026-11-26 (supersedes the sections below where they differ)

Parity restorations plus the evidence repair, measured on `84912ee` in one serial
run by `build/qa/run_p0a_gates.sh` (28 gates). Evidence:
[`reports/p0a-20261126.md`](reports/p0a-20261126.md) and
[`reports/logs/p0a/`](reports/logs/p0a/).

- **Guard selection — `PARITY_APPROX`.** `tools/parse_tables.py` now carries the
  authored `VariationSpawner.SpawnBucket` and `Layers` into every generated guard
  marker (`Guildhall_Gameplay`: 116 markers, 116 with bucket, 113 with layers, 0
  unresolved). `guard_placement.gd` selects one guard per authored `spawn_layer`
  first, then fills from the remaining eligible guard-bucket markers in authored
  order (10–120 m from the anchor; `Hauntstable`, civilians and SmartObject posts
  excluded). Guildhall Contract 2 `--order=2` selects `Guard_3` at the authored
  Lounge marker `C_20` (`DA_SpawnBucket_StandardGuards_Bouncers`, four
  `Security_GroundFloor_Lounge_*` layers); all `4/4` selected guards have a guard
  bucket and none is Hauntstable. Old Manor `--order=3` (labelled Novice) also
  selects `4/4` guard buckets (`PrivateSecurity*`). The 4/6/8 difficulty count
  remains a labelled **`PORT_DECISION`**; a live Contract 02 capture is still
  needed to confirm counts/positions. Gates: `probe_guard_positions` Guildhall +
  Old Manor, `test_w10a2_guard_placement` (35 checks).
- **Security beams — `PARITY_RESTORATION` (geometry).** `beam_card_transform()`
  applies the merged record/device **column 2** as the authored beam axis (the
  SM_LightBeam component's `RelativeRotation.Yaw=90` makes the 0.102 m mesh long
  axis run along the actor's local +Z) and the authored `BeamLength`/scale there;
  the old column-0 scaling made all 330 cards 90° cross-beam bars. All 330 cards
  (134 Guildhall + 196 Old Manor) pair 1:1 with their detector record;
  `max_axis_err_deg=0.000006`, `max_len_err=0.0406 %`, `clamped=0`; Old Manor's
  authored maximum `236.9539` (24.169 m) is applied verbatim (the removed 200
  ceiling would clip 5/196; the old 40 m clamp would clip 322/330). The beam
  **material is now an authored-parameter match**: 1.5 cm centre line, opacity
  0.5, 6% fake glow, 25 m fade, tint `(5.0, 4.381, 3.516)` × 3.0,
  additive/unlit/two-sided. The earlier "thin line and no cream bars" read is
  **qualified** by route2's `upper_foyer` numbers (peak 49.07 %, 12
  cream-unexplained cells vs KF27 40.19 % / 0.12 %); P4.5 must re-measure at
  the KF27 pose. The exact UE graph remains `APPROX_SHADER`; the p2 beam
  delta was promoted (`expected_delta=0`).
- **Destructibles / GC — `PORT_DECISION`.** The authored destruction payload is
  336 hidden GeometryCollection components on 264 actors; a real `Guildhall_Loot`
  load builds **95** hidden broken layers (48 chest + 31 display case + 16
  bookcase) and 79 visible intact leaves, and a break swaps leaf → broken with
  exactly two overlays visible (`visible_broken=2 of 95`, the rest still hidden).
  The deliberate held-secondary smash (same stacked hold doors use) is the only
  break path; ordinary tap keeps the lockpick path. That smash is a temporary
  **`PORT_DECISION`** — the authored damage path is required before Parity
  Complete. Gates: `probe_gc_destruction` (55 checks) + `test_gc_break_trigger`
  (21 checks). The `Destructibles/` dump is now extracted (Phase 3B.4,
  2026-11-28): `GC_ChestTrunkALid` auto-instances only its intact lid
  (`SM_ChestTrunkALid` x51) with no separate fracture mesh, so the labelled
  `SM_ChestTrunkALid_Broken` fallback (`fallback_broken=93`) is confirmed, not a
  prediction — see [`reports/gc-confirm-20261128.md`](reports/gc-confirm-20261128.md).
- **Turrets and civilian (measured here; landed between W10-A and P0a).** 229
  turret actors now emit **1,145 visible parts, 0 hidden** (`TURRET_PROBE PASS`);
  the civilian body/head is dressed and sight casts from the head
  (`W10A2_CIV_SUMMARY: fails=0 passed=22`). These replace the W10-A handoff's
  "all 229 turrets invisible" / "untextured, blind civilian" entries.
- **HUD toasts — 2/23 wired (`PARITY_RESTORATION` for Deposited, rest unbound
  `PORT_DECISION`).** The HUD now wires `Loot.Taken` (NewRow_12,
  `ST_Toasts.MajorLootTaken`) and `Loot.Deposited` (NewRow_0,
  `ST_Toasts.DepositedMajorLoot_Local`, authored `S_Glyph_Stash` icon decoded
  on disk). The HUD diffs its carried snapshot on every `carried_loot_changed`
  shrink: a shrink with a grown stash is a deposit and toasts each removed
  major; a shrink with a flat/fallen stash is a run reset and stays silent, as
  do minor-only deposits (minors have no authored row). The remaining 21
  `DT_ToastConfig` rows (Dropped/Broken/Pickpocketed, knockouts, Escape,
  SafeRooms.Claim, DeadDrop x3, Quest x4, Respawn x2, VaultOpened,
  Clue.Shared, social x2, pickpocket-failure) have no gameplay trigger on the
  current route and stay unwired — no invented toasts. Gates:
  `test_w9p3_map_toast` C4.37–C4.40.
- **Landscape — no new pixel claim.** The landscape docs remain
  authoritative: 210/210 components across OldManor/Startscreen/Guildhall have
  real heightmaps + weightmaps and the two-weightmap/five-slot blend
  (`reports/landscape-weightmaps.md`, `reports/visual-polish.md`, A5 below).
  P0a is headless: landscape splines/grass are still unparsed and the
  visibility-convention reference sample was open at this point
  (`docs/reports/landscape-weightmaps.md`, `docs/reports/visual-polish.md`);
  do not treat this wave as landscape
  verification. P4.4 later added the safe-room gap data assertion (component 12
  / `Weightmap_20` has no visibility layer, so mask 0.0 < 0.5 and the gap is
  visible) and the `TAT2_LANDSCAPE_MASK` A/B switch; the raw-mask pixel A/B is
  still pending, and `vis > 0.5` is not flipped.

## W10-A status — 2026-11-25 (supersedes the sections below where they differ)

Correctness-and-evidence wave: nine reported defects, each with a red proof and a green
gate, plus the probe/ratchet hardening that keeps the claims re-derivable. Evidence:
`build/qa/w10/a-report.md`, `docs/reports/w10-gate-ratchet.md`, and the committed logs in
`docs/reports/logs/w10/`.

**Closed by W10-A**

- **Screens:** `PostMatchUI.continue_requested` has a consumer (the screen closes, the HUD
  restores focus); main-menu focus is restored after Settings/Tutorial (`closed` →
  `FocusNav.install` + `restore()`); ESC on the post-match/progression screens no longer
  opens the pause menu behind them (shared `FocusNav` frame stamp, the lockpick protocol);
  timeout/door-collapse render `TIME EXPIRED` / `MAGIC DOOR COLLAPSED` instead of "Caught"
  (HUD *and* PostMatchUI, authored rows unchanged for capture/escape); the HUD owns at
  most one rack-up `CanvasLayer` (replace, never stack). Suite **112** (39 checks).
- **Runtime:** the StateTree NDJSON trace has a hard file budget (8192 rows / 16 MiB) with
  a reported `file_dropped` count — the ring contract is unchanged; `runtime-smoke` now
  fails on `ERROR:`/`push_error`, accepts exit **124 only**, checks `mission_ready`, keeps
  its log, and has a documented teardown allowlist plus a 29-check self-test. Suite **113**.
- **Collision:** a coplanar authored **convex** element emits no collider
  (`planar_convex_skipped`, named by `COL_PLANAR`): the 160 `SM_SlowWardZone_Quad`
  billboards (82 Guildhall + 78 OldManor) and 2 `FXSHAPES_1_*` quads (the third coplanar
  convex element is the ward quad itself). The box `2 cm` clamp stays, and is now
  *measured*: it fires on 27 box elements across 18 placed meshes (295 placed instances
  once the 20 `/Engine/BasicShapes/Plane` instances are excluded, 235 of them glass) — real
  thin solids, not effects billboards. Stair meshes are exempt from the 16-hull reduce cap, so the
  OldManor tower flight (36 hulls) is per-element and walkable. Suites **115/116**.
- **Locks:** `CanBeLockpicked` now resolves through a named authored default
  (`AUTHORED_CAN_BE_LOCKPICKED_DEFAULT = true`) instead of an `else` accident; the
  exclusion label is `unpickable` (26 of 33 explicit-false actors carry no `KeyTag`).
  Suite **114** + `build/qa/w10/check_lock_cdo.py`.

**Defect 8 — NOT REPRODUCED (documented, not "fixed")**

`StaticMeshActor_528` (the Guildhall prison door) is **pickable as authored**. The dump is
a delta serialisation, so an absent `CanBeLockpicked` means "inherit", and the resolved
value is `true`: a door on the *same* native class (`BP_Res_Int_Doorway_C`, FTUE spawn
area) writes `CanBeLockpicked: false` explicitly, which a delta dump would have discarded
if the inherited value were already `false`; 33 placed actors author `false` and not one
authors `true`. The actor is also the only key-tagged POI actor with no `KeyItemInfo`, so
"key-only" would leave it unopenable. Evidence: `build/qa/w10/re-1-locks.md`; gate:
`check_lock_cdo.py` (31 classes, exactly one resolves `false` — unplaced — 33/33 placed
`false` explicit).

**Open, found by W10-A (recorded, not hidden)**

- **Prison-door lock level:** the authored `MaxLockLevel` resolves to **4** (inherited from
  `BP_SwingingDoor_C`), but `tools/parse_tables.py` emits instance deltas only, so the
  record has no cap and the port locks at **1**. A fix is a producer chain resolution +
  regeneration (integrator) and a deliberate difficulty change (LV4 pick on the cell door).
- **Collision coverage is per map, not universal:** 233 of the 1,667 distinct placed mesh
  paths repo-wide still have no `mesh_collision.json` record (mostly `/Game/Test/` graybox,
  `/Engine/`, third-party cobwebs); they keep the heuristic collider. The extended probe
  measures Guildhall, OldManor and FTUE separately — see the W10-A report.
  **W10-P2 corrects the numbers:** of the 334 packages with a BodySetup and no `AggGeom`,
  293 fall back to the render trimesh (authored complex-as-simple) and 41 are authored
  `NoCollision`; only `/Game/Test/` packages keep the heuristic. The per-map gate is now
  authored **element** coverage (`0.910 / 0.912 / 0.869`), not the fallback-inflated
  `authored_hull / placed` ratio (`0.989 / 0.993 / 0.976`). See the W10-P2 section above.

## W9 status — 2026-11-25 (supersedes the sections below where they differ)

Four phases, 34 commits, every phase audited by an agent that did not write the code.
Measured detail: [`reports/w9-remediation-20261125.md`](reports/w9-remediation-20261125.md).

**Closed by W9**

- **Collision is authored data — not "every mesh".** Guildhall-15: **937/947 collidable
  paths (98.9 %)**, `dropped=0`, 30,901 shapes, and **+2,878 instances** the old 0.45 m AABB
  gate discarded. The 10 remainder are `/Game/Test/` graybox paths with no dump (heuristic);
  14 payload meshes are `complex_as_simple` (the render trimesh *is* the authored answer),
  and 233 of 1,667 distinct placed paths repo-wide have no record. Three producer bugs
  fixed on the way (full-vs-half extent, capsule axis, convex bake scale). W10-A measured
  all three load sets separately: **Guildhall 937/947 (0.989), OldManor 687/692 (0.993),
  FTUE 535/548 (0.976)**, `dropped=0` on each.
- **Progression is authored.** Level cap 25 with XP preserved, authored award, endgame
  precedence KF13 → 1200/600/300 → QG → 480, FTUE 5,000 migrated once, 48 market gates.
- **Locks are authored only.** 162 runtime locks applied (152 de-duplicated container
  placements + 10 door pivot nodes; 363 is the raw record join and 8 window actors are
  excluded by class); zero invented levels; the LV4 `ESC` no longer escapes into the pause menu.
- **UI reads the authored tables.** String routing 26 → 306; authored-mappable 195/195;
  post-match, progression and tutorial screens exist; pad focus walks 10 screens / 58
  controls; the TAB map consumes all 13 `TATWorldMapBoundary` actors.
- **Prep composition matches KF11** in pixels: mean 37.1 vs 37.2, black floor 18.8 % vs
  22.9 %, skyline visible (RMSE 9.1 %) via a **cull rule**, not a camera move.
- **A runtime-error gate exists.** `make runtime-smoke` boots a real mission and fails on
  any `SCRIPT ERROR`; a footstep-occlusion type error had spammed every step while E2E
  reported 278/278.

**Open after W9 (recorded, not hidden)**

- **Interior brightness**: upper foyer p50 **29 / 1.1 %**, `yaw180` **31 / 2.5 %**, against
  13–15 / 9–24. Fill removal recovered 5 of ~19 points; the remainder is authored-light
  level plus highlights (p95 182 vs 34). The next attempt must be the **temporal**
  `AEM_Basic` adaptation (0.2 f-stops/s, ~20 s), validated against the gate pose too — a
  spatial or scene-wide grade was tried and **failed its pre-registered criteria**.
- **StateTree ceiling:** 18/77 task and 6/36 condition classes mapped; **0 of 21 trees
  fully evaluable** because the payload drops node parameters. Runs in shadow
  (`TAT2_STATETREE=off|shadow`); the FSM still drives. `patrol` fails closed
  without the experimental writer flag (3B.1). Contract:
  `build/qa/w9/p4-t01-contract.md`.
- **IBL** remains an approximation until the SkyLight cubemap export exists
  (`available=false, sky_contribution=0.0` in the live log).
- **Lockpick** ships a labelled stand-in (41 assets, 0 animations).
- **VFX sprites:** 6 soft-mask textures bind; 34 of 39 placed materials keep the procedural
  falloff; the ceiling without new shader modes is 15/39.
- The 600×600 `KillZ` floor is **PORT INVENTED** (no authored KillZ).
- Suite-45 stairs flake observed once; a clean rerun is recorded in the P4 report.

## R8 remediation status — 2026-11-25

The tables below predate the R8 wave and are **not** authoritative for the areas it
touched. Twelve remediation teams audited and then fixed the port against the shipped
build; the measured detail is in
[`docs/reports/r8-remediation-20261125.md`](reports/r8-remediation-20261125.md), the
audit that motivated it in [`docs/reports/re-audit-20261124.md`](reports/re-audit-20261124.md),
and the recorded-run evidence in
[`docs/reference/clip_1795033698901/COMPARISON_PORT_20261124.md`](../reference/clip_1795033698901/COMPARISON_PORT_20261124.md).

**Closed by R8** (each with a red proof and a regression test):

- Guildhall lighting: 976 authored lights were reduced to 159 by a global energy rank;
  now 154 of 189 room bubbles are covered (was 95) and 63 of 64 gameplay interiors are lit
  (was 31). Exposure applies to the preset maps actually use, with the authored EV curve.
- Mission-prep stage: the authored `CameraActor_0` is restored (13 → 387 mesh pivots inside
  the authored 10° cone) and the skyline is re-authored to ≤0.54 frame widths.
- Materials: 110,396 binds carried tints in the wrong colour space (447 materials) — now
  zero; 776 instances bound the wrong slot by name — now zero; `M_sf2_birch_bark` and
  `M_BlockerWard` bind their own art.
- Collision: the authored `AggGeom` is extracted (8,601 elements) and is the collision
  source instead of render-AABB heuristics.
- Animation: clips were `(N−1)/N` of their authored length; damage fired at swing frame 0;
  the takedown played on the wrong rig — all three fixed and proved.
- AI: the blackjack is winnable (detection 61.25 → 0.00 at the same 0.45 s hold), the sight
  model is the authored one, ranged combat exists, and hearing occlusion uses 285 portals.
- Input: the authored IMC table drives 39 InputMap blocks; right-stick look, rebinding and
  rebind-aware prompt glyphs work.
- State: corrupt saves are quarantined instead of overwritten, the payout outbox has real
  callers, and co-op resolves host-authoritatively. Payout idempotency is a
  bounded applied-match ledger (F-ALPHA-01, cap 128, oldest evicted first):
  immediate and historical (A→B→A) replays are rejected as duplicates and a
  corrupt ledger rebuilds from the trusted `last_match` anchor — at the cost
  that a corrupted ledger only anchors the latest id and evicted ids can
  re-bank, both documented bounds, not regressions.
- Audio: the Wwise control plane is produced and consumed (130 buses, per-event attenuation,
  occlusion, music, 645 VO lines, emitted from 90 emitters).
- VFX: activation flags are honoured (3,695 retained → 1,048 authored-active, 2,647 event-gated placed
  and switched off through the culler), 810 placements carry
  decoded parameters, sprites sample for 5 systems, and culling exists.
- Geometry: splines loft, LevelInstance coverage is 190/190, the authored streaming graph is
  consumed, and 307 misplaced origin markers are fixed.

**Still open after R8** (deliberate, documented, or blocked):

- Candle **lights** remain 0/135 by design (sconce glows; a slot costs a room its practical).
- The authored SkyLight **cubemap export** is not produced yet (T01 contract), so IBL is a
  documented approximation. *(Historical — superseded by the P4.1 cubemap chain in
  Phase 1/2 above: 3 cubemaps / 18 faces are produced and measured.)*
- Lockpick has 41 assets and **0 animations**; the dial minigame has no hand animation.
  *(Historical R8 note — the port ships a labelled stand-in; the authored
  circular-lockpick widget art remains a P1 `HARD_LIMIT`, not a new regression.)*
- VFX sprite resolution is wrong-token for most systems (6 of 29 textures pass the soft-mask
  gate); the authored "footstep" texture is a crate decal used as a thief-vision mask.
- Texture streaming/eviction is deferred; the roughness bake is ~54 % of the Guildhall
  scene build.
- The authored `FrustumPitch −22°` caps a guard's view at +0.75° elevation — faithful, but
  it changes stealth and needs a playtest (`--sight-frustum=off` isolates it).
- The prep composition and the new interior lighting still need one capture to confirm the
  pixels, not just the numbers.
- M2.3 tool-in-camera check measures host frame pacing, not game correctness
  (Wave-1, owner: integrator; tracked in #81): the 1P suite awaits exactly one
  headless frame after equip, but equip starts a 0.2 s crossfade
  (`FP_ANIM_BLEND`), so an uncapped idle host measures a ~1 %-blended pose
  (z=-0.045 vs the -0.05 bound; zw/sb/disg all correct) while
  `--fixed-fps 10` measures z=-0.094 and the suite passes 12/0. The gate pins
  `--fixed-fps 10` on the M2 line as a repeatability setting, not a fix.
  Open decision: make the test await the settled pose, or keep the pinned
  clock as policy — the game code needs no change (no wave touches the
  player/camera/anim/tool path).

## Summary

| Area | In install | Extracted / parsed | Status |
|---|---|---|---|
| Packages (`.uasset` + `.umap`) | 13,162 (12,547 TAT) | 12,541 JSON dumps; 12,439/12,547 TAT packages = 99.1 % | **done** |
| Static/skeletal meshes | 1,852 `SM_` + 156 `SK_` | 2,065 GLB (`2,047` GLB-ordered + `18` sidecar `mesh_materials.json`) | **done (`6783c2d`)** |
| Textures | 2,211 `T_` packages | 2,529 PNG; all 3,817 material texture refs exist; 1,059 exceed 1024 px (**796 capped** of a 1,567 target set, 1 alpha-critical decal kept full-res by design, **0 offenders**) | **done, with a documented 1024 px cap and a stale-cap gate** |
| Levels | 107 `.umap` | 107 `.tatlevel.json` (`159,941` orthonormal bases, `OverrideMaterials`, `bVisible:false`/`SplineEditorMesh` filtered, `1,293` emissive CPD shapes) | **done (`7458198`, `24cac7e`, `d0f895a`)** |
| DataTables / CurveTables / StringTables | 58 `DT_` / 79 `ST_` / curves | 144 normalized tables | **done** |
| **Animations** | **879 `AN_`** | **995 GLB clips** + **3,594 authored notifies** / 235 montage sections; 14 blend-space graphs unsupported | **export done; ~90 clip names wired, notifies data-only** |
| **Weather / atmosphere** | 16 presets + `TATWeatherManager` in 103 levels | **applied** (`tools/parse_weather.py` -> `game/data/generated/weather/`, `weather_profile.gd`, mission wiring, suite 17); W5C: Guildhall resolves to the authored `gloomy` preset from level dressing, fog calibrated for 20–120 m, horizon haze floor | **done (7aa34db, W5C `34c2893`)** |
| **Niagara VFX** | 120 `NS_` systems + 3,695 placements | 3,303 unique records; **3,695 retained / 37 systems / 1,048 authored-active** (2,647 event-gated placed, culler initial state from authored `bAutoActivate`); one additive billboard per placement (not authored rates). Live-vs-blind: `NIAGARA_PROBE files=107 authored=3695 active=3695 skipped=0 systems=37`, `NIAGARA_ACTIVATION retained=3695 active_instances=1048 event_gated_instances=2647 inactive_systems=21`; the pre-fix blind count was 3,308 active / 36 systems. 23/29 sprite atlases stay opaque-atlas producer scope (Wave 4) | **catalogue + placement stand-in; VM rates blocked** |
| **Materials** | 1,247 `MI_` + 386 `M_` + 167 `MF_` + 289 material layers | 1,629 resolved (`1,379` albedo, `149` opacity); **307 albedos are heuristic fallback guesses**, 250 have none | **done for parameters; graphs unrecoverable** |
| **Decals** | 675 records (17 files) | 347 spawned / 112 skipped in 3 maps; 216 in other maps are not accounted for | **partial** |
| **Rect / sky lights** | 31 rect placements, 1 sky light, 1 atmosphere | 1 active rect light wired (26 authored off), sky/atmosphere applied | **wired (9b1a22a)** |
| **Light intensity / range** | 682 Guildhall lights, authored intensity `0.01–2500` (median `15`) | linear `1/15` scale (median -> `1.0`, floor `0.01`, ceiling `4.0`); radius 1:1 in metres (200 m guard); attenuation `1.0`; budget ranking uses the same scale | **done (cd3590a; `docs/reports/lighting-intensity.md`)** |
| **Post-process / fog** | 2 `PostProcessVolume`, 1 `ExponentialHeightFog` | fog + Godot-mappable post-process applied; Lumen-only fields logged as unmappable | **wired (9b1a22a)** |
| **Landscape** | 128 `LandscapeComponent`, 128 heightfield collisions, splines, Nanite components | heightmaps + collision + two-weightmap layer blend (`tat_landscape.gdshader`); 210 components across 3 maps (OldManor 128, Startscreen 64, Guildhall 18) now all have real heightmaps/weightmaps, including OldManor_P's 128 (155 PNGs: 101 heightmaps + 54 weightmaps) | **done (fadefa5, 2a8f3d5, 24abf18; `docs/reports/landscape-weightmaps.md`, `docs/reports/visual-polish.md`)** |
| **Packed Level Actors** | 39 `BPP_PL_*` classes, 3,210 instanced components, 30,127 instances | all instances expanded with real `PerInstanceSMData`; Guildhall PeripheryA 3,587 -> 12,594 meshes, collidable; **138 LevelInstances / 32,166 meshes** merged at authored transforms | **done (packed-level-instances)** |
| **Audio** | 5,018 Wwise media chunks + 1,296 event assets | **5,018/5,018 decoded to Ogg** (39,222.2 s, 581,494,198 bytes); 5,862/5,868 event media entries resolved; all 9 gameplay tags wired to verified event/media pairs (`docs/reports/audio-wwise.md`); W10-P3 adds the switch/state/RTPC control plane (14/23 switch groups, 4/8 states, 16/50 RTPCs, 142 curves) — event/selection first slice, state rows/music trees deferred | **extraction done (2ec9138); control plane partial (W10-P3)** |
| **Tools** | MagicSlime 4 charges / 2 m puddle / 30 s / 10 s slip; smoke 1 ch / 5x5x4 m / 25 s; pickpocket 25 m/9°/0.5 s/4.5 m/s | **implemented** (`50252b5`); projectile flight and player-slip are documented simplifications | **done** |
| **Combat/health** | fall 6.5→23.25 m curve, 10 s downed, 5 s revive, 15/s guard regen | **implemented** (`16edb4e`) with curve-verified damage and a downed countdown | **done** |
| **Blueprints (logic)** | 979 `BP_` + 225 `BPUI_` | 963 `BP_` + 225 `BPUI_` dumped; 18 `BP_` missing (Test/ClothSimulation); movement/detection/tools/contracts wired | **graphs not translatable; selective transpiler only** |
| **Spawners** | 689 markers + 546 loot markers + 254 containers | all spawned: real meshes/pickups/civilians (7172096), real loot actors (1c5225f), openable containers (`5bc2d83`) | **done** |
| **Devices** | 4,118 / 21 families | 2,095 loaded-map records, 6,005 trigger edges, 1,475 power edges; **7 families run** (beams, plates, noise alarms, power, turrets, cameras, wards) | **partial** |
| **Patrols** | 210 paths / 673 waypoints | 120 Guildhall / 350 points merged; guards use authored waits/yaw/PingPong | **done** |
| **Clues / quests** | 96 fact rows / 18 QGs | 90 reachable / 6 dead (Spider `03:Reminder` withheld, `04:Renegade` excluded; the producer-dead `01:Intro` is granted at runtime); authored readable clues, quest items, journal, Set/LootTheRoom objectives; **Spider 01→04 personal chain live** (note → electrotype → Owl → courier → informant, 7 facts, 90/90 real-map probe) | **done (`eb55bc1`); residuals in the 2026-11-24 integration entry** |
| **Player identity** | `PlayerState.GetPlayerName` | explicit handle, else authored `The Spider` / `The Chameleon`; no capture Steam persona | **done (W0a)** |
| **Localization** | 8 locales | 8 `.translation` registered; 2,946 source→key entries; every visible UI expression routed through `UIStrings` (311/311, 199 authored), **not** `Loc.t()` call sites — `Loc.t(` occurs once, in the `localization.gd` docstring | **partial (112 labelled port-copy rows)** |
| Skeletal meshes / skins | 156 `SK_` | 156 GLB | guards play 10 real retargeted clips (a29a06f); player uses real 1P arms (9ef3bdc) |
| Player model | `Mesh1P_UpperBody/LowerBody`, `Mesh3P_Body/Head` = ThiefNisha meshes | real ThiefNisha 3P body/head + 1P upper-body arms with Walk/Sprint/Crouch 1P clips | **done (9ef3bdc)** |

## What is already 1:1 (or close)

- **Geometry**: every shipped mesh is a real GLB exported from the install. Guildhall 63,210 runtime instances / Old Manor 19,503 / Thieves' Den 286, with 32 m chunks, real material slots and landscape heightmaps. Packed Level Actors expand their real `PerInstanceSMData` (30,127 instances across 39 `BPP_*` classes), 138 LevelInstance sublevels merge at authored transforms, and Guildhall's packed-city `PeripheryA` is collidable.
- **Materials (albedo/normal/ORM)**: `materials.json` maps 1,272 UE material instances to real textures; glass, wallpaper, wood, brick and stone overrides were derived from those assets.
- **Tuning data**: 141 DataTables/CurveTables/StringTables drive contracts, difficulty, tools, stamina, AI and progression.
- **Lighting positions/colours/intensity**: 3,479 extracted lights (96 loaded per map, brightest 4 shadowed); authored intensity maps linearly (`1/15`, median -> energy `1.0`) and radius is 1:1 in metres. Report: `docs/reports/lighting-intensity.md`; the stealth probe normalizes local lights to the authored median (energy 1.0 -> weight 0.90; suites 36/36b, 2026-11-18).
- **Level layout**: 77 normalized `.tatlevel.json` files feed the loader (meshes, landscapes, lights, markers).

## Gaps and the plan

### A1 — Weather / atmosphere (done)
`TATWorldSettings` → `TATWeatherManager.PresetOverrides` → `BP_WeatherPreset_*`.
Presets carry moon brightness/colour/size, sun brightness, cloud colour/opacity,
`ExponentialHeightFog` density/falloff/inscattering, `SkyLight` intensity/colour/cubemap,
`SkyAtmosphere`, post-process colour grading, rain/wind flag and intensity.
Implemented: `tools/parse_weather.py` → `game/data/generated/weather/*.json`;
applied to Godot `Environment`, moon `DirectionalLight3D`, fog and glow.
The sky/moon follow-up is `docs/reports/sky-moon.md`.

### A2 — Animations (export done; runtime wiring in progress)
`anims` exports 0/1,002 because `AnimationExporter` only supports ActorX/UEFormat/USD.
Implemented: USD export, headless Blender GLB conversion, ACL natives and a manifest
(995 clips, `docs/reports/anims-pipeline-implementation.md`); 14 blend-space graphs
remain unsupported. Runtime `AnimationPlayer` wiring continues.

### A3 — Material fidelity (done, ec9f700)
`MI_`/`M_` JSON contains scalar/vector/texture parameters, blend mode, two-sided,
opacity mask and emissive values. Implemented: `tools/parse_materials.py` resolves
1,552 materials with real scalar/vector/static-switch/blend/two-sided/phys
material values and keeps per-material overrides. Report:
`docs/reports/materials-implementation.md`.

### Hard limit — cooked material graphs
Cooked UE `Material` exports contain **no expression graph and no texture references** (verified: `M_Decal_Puddle` has only BlendMode/flag properties). Textures that live in a material graph are not recoverable from the install; only exposed `TextureParameterValues` on MaterialInstances resolve. Consequence: 667 level decals and some Niagara sprite materials have no trustworthy texture. The runtime must validate material->texture stem matches and skip the rest rather than bind generic fallbacks. A true 1:1 look for those assets would require recreating graphs from reference, which is not in the cooked data.

### A4 — Niagara VFX (catalogue done, runtime constrained)
120 systems catalogued (`tools/parse_vfx.py`, 26f9838): 29 sprite-only, 70 mesh/ribbon, 21 graph-heavy; 139 of 148 renderer materials resolve, but 91 of the 139 carry no texture and only 129 of 456 renderer entries have a real texture. Loop duration is null for all systems; spawn rate, lifetime, velocity and colour curves are computed inside **Niagara VM bytecode**, not stored as values. A 1:1 particle conversion would require decompiling the Niagara VM; the runtime therefore must not invent rates. Level placements (3,692) are extracted so effects can be anchored/activated once a specific system is hand-matched or its bytecode is analysed.

### A4b — Niagara VFX (original)
120 systems dumped (curves/LUTs included). A faithful Niagara graph translation is a
separate project; first extract emitter material, spawn/lifetime/colour parameters, then
drive GPUParticles3D from those values. No fabricated effects.

### A5 — Level component fidelity
The level JSONs contain the missing actors; components from Blueprint actors are
`SimpleConstructionScript` stubs whose templates live in the `BP_*` class JSON.
Resolved for the shipped level content (`e17beae`, `9b1a22a`): `rect_lights`,
`sky_lights`, `decals`, `niagara`, `postprocess` and `volumes` are emitted;
landscape spline/grass data remains unparsed.

**Packed Level Actors are now expanded** (`docs/reports/packed-level-instances.md`):
level stubs with a `Template` ref and no `PerInstanceSMData` resolve the BPP
class template's mesh + instance transforms, so the city blocks no longer
collapse at actor roots. Guildhall `PeripheryA` is collidable (25,074 shapes,
222 bodies) and its 4 `LevelInstance` actors merge the car-underpass /
apartment / storefront sublevels at authored transforms (138 LevelInstances /
32,166 meshes across all maps). Landscape layer weightmaps are also blended by
`tat_landscape.gdshader` (GroundA/GrassA/CobbleA/CobbleB/RockTileA +
Visibility, plus Puddle normal/opacity and GroundWet darkening). Guildhall
discards authored holes (`discard_holes=1`); the safe-room gap is on
`Weightmap_20`, which carries no `LandscapeVisibilityLayerInfo`, so the resolved
mask is 0.0 and the authored surface fills the gap (P4.4 data assertion:
`game/tests/probe_landscape_mask.gd`, 7 checks). The second weightmap and fifth
colour slot shipped (`fadefa5`, `2a8f3d5`;
`docs/reports/landscape-weightmaps.md`): 210/210 components emit `weightmaps`,
15 have two, 8/18 Guildhall components use `weightmap_1`; the two captured
viewpoints showed no measurable pixel delta (within run-to-run jitter). OldManor_P extracted 2026-11-18 (155 files, suite 38; `docs/reports/visual-polish.md`); remaining A5 work is landscape splines/grass runtime.

### A6 — Gameplay constants (done, f567d23 + 3e0817f)
BP defaults carry the real movement and perception values: player 360/180 cm/s walk/crouch, +90 sprint increment, 550 jump, 91 cm capsule half height, 79.625 cm eye offset; guard 250 cm/s, 25 m sight, 30 m lose-sight, 40° half-FOV, 25 m hearing; `DA_AIStatesToSpeed_Guard` 1.5/1.7 m/s; `DA_DetectionSettings` 0.4 s/m (0.2 alerted) with crouch multiplier. Parsed into `game/data/generated/gameplay/` and wired into the player/guard.

Authored follow-up values (`docs/reports/gameplay-constants.md`): disguise integrity drains `1.0/s` on the timer, `+40.0/s` while sprinting and `+5.0/s` within 1 m of a guard, with `40.0` lost per damage event (`DT_DisguiseV3IntegrityReduction`); XP uses `CT_XPToLevel` (500/1000/2500 per level band) instead of a flat 500; detection decays at `100 / DecayTimeSeconds` (Neutral 1 s, Suspicious 5 s, Alerted/Combat 10 s) behind the authored 6 s in-level and 4 s unseen gates; `Status.Sprinting` x8 ramp; light/speed/height curves. The Godot-only `SEARCH` state decays unconditionally at the 7 s fallback and detection is clamped on downward transitions. Retained: difficulty scaling, `SEARCH` speed, 15/45/100 state thresholds, 3.5 m close-range bypass.

### A9 — Sky and rain (done, dba6988)
- **Real moon panorama**: `game/assets/ue/Raw/Art/Environment/City/Architecture/BeautifulCorner/Materials/T_Moon_D.png` is a 4096x2048 equirectangular lunar panorama (the weather sky material `M_Moon`/`MI_Moon_Base` uses it). `tat_sky.gdshader` now projects it onto the visible hemisphere. `tools/parse_weather.py` walks the Blueprint `Super`/`Template` chain, so `midnight_clear` inherits `moon.visible`, `moon.size`, `moon.emissive` and the HDR sky colours. The disc diameter comes from `SM_Moon` geometry (`2*asin(R*size/D)`): `8.2718°` for `midnight_clear` (`SphereRadius 10771.60558231864 cm` at `1469413 cm`). `sky.overall_color` (`0.001`) multiplies the gradient once, `Environment.fog_sky_affect = 0` keeps the sky visible through fog, and the disc uses the authored emissive tint `[0.5137, 0.5216, 1.0]`. Suite 22 asserts these. Commits: `9f337cf`, `cfd9771`, `48e67c6`, `7ea5d59`, `156999e`, `7e240bb`, `dba6988`; report `docs/reports/sky-moon.md`.
- **Moon planes**: 100 `1m_Plane_Reverse` instances use `MI_MoonshapeEmissive`, which is unlit with `IsMoonshape` but has no texture in the cooked graph; 25 duplicate planes are hidden in Old Manor where the panorama covers them.
- **Rain**: weather presets expose real `enable_rain`/`rain_intensity` and the Niagara asset name (`NS_Rain_WeatherSystem`), but spawn rate/speed live in Niagara VM bytecode. The Godot rain layer is driven by the real flag/intensity with labelled approximate particle parameters; no fake asset claim.

### A8 — Doors and containers
- **Doors done** (`caec0d4`, extended `doors-attachparent`): 281 pivots → 281 doors / 373 leaves / 0 unresolved. The first wave resolved 170 doors / 262 leaves through attached leaf stubs; the follow-up wave resolves the remaining 111 doorway-BP pivots through the pivot component's own template `StaticMesh` (the pivot is a `StaticMeshComponent` subclass), with identity leaf transforms and GLB existence checks. Static meshes stay at 55,452 (no duplicates). Runtime `[F] OPEN/CLOSE` 90°/0.4 s with per-leaf layer-1 collision. Desktop/headless probe: Old Manor 120 doors / 176 rendered leaves, `rot 0.0→1.571`, suite `fails=0`. Evidence: `docs/reports/doors-attachparent.md`, `/tmp/opencode/doors_test.log`.
- **Doors (old note)**: 281 pivots resolve through their parent Blueprint actor (e.g. `BP_Storefront_Facade_1200a_C` instance `StaticMeshActor_10`) to SCS leaf nodes whose `ParentComponentOrVariableName` is `Pivot`/`SecondPivot` (`SM_Urban_Ext_FrontDoorA_Glass`); the pivot carries the real relative transform (`(-500,-70,10)`, yaw -90). Static batches currently contain door leaves (26 `sm_urban_ext_frontdoora_glass`, 60 `sm_urban_ext_door_closed_4x6`, 3 `sm_doorcityexta`), so the door wave (A21) excludes the resolved leaves from `meshes` and spawns them as rotatable pivot nodes with collision.
- **Containers**: 89 `BP_ChestTrunk_MajorLoot`, 68 `BP_DisplayCaseA_MajorLoot`, 57 secret wall stashes, 20 storefront display cases. Each has real meshes (`SM_ChestTrunk`, lid, filler) and a `TATContainerSpawnerComponent` with `SpawnBucket` (major/minor). These are actor markers with real transforms and can be spawned with loot-on-open using A16's loot actor data.
- **Guard patrols**: not recoverable — `BP_AIPatrolPath` has no spline points in the cooked actor; 249 path actors give positions only. *(Historical — superseded by the Summary table: authored waits/yaw/PingPong drive 120 Guildhall paths / 350 merged points.)*

### A7 — Audio
Wwise media are RIFF with codec tag `0xFFFF` (Wwise Vorbis); FFmpeg alone reports "no decoder found", but vgmstream r2168 decodes them. The `1,296` `AkAudioEvent` dumps carry `EventCookedData.EventLanguageMap[].Value.Media[]` with `MediaId`, `DebugName` and `PackagedFile.Hash`.
**Mapping recovered** (`docs/reports/audio-wwise.md`): `tools/extract_audio.py` walks the cooked ubulk with a strict unpadded chunk walk (`5,050` media chunks = `5,018` RIFF + `32` PLUG), and `tools/convert_wwise.py` joins the k-th non-plugin `IsWemFile` entry to the k-th RIFF chunk, validated against `4,160` `SoundSfxVoice` `InMemoryMediaSize` values (`4,155` exact = `99.88%`). All `5,018` clips decode to Ogg under `game/assets/ue/audio/wwise/`; `5,862` of `5,868` event media entries resolve, and all nine gameplay tags are wired to a verified event dump + resolved clip. The `6` unresolved entries are convolution-reverb IRs in PLUG chunks; `51` WEMs are `bStreaming: true` but their chunks are present and decode.

**Control plane (W10-P3, `docs/reports/w10-p3-audio.md`).** The bank's
switch/state/RTPC graph is now produced (`tools/parse_audio_control.py` ->
`audio_control.json`, `tat2.audio_control/1`) and consumed by
`game/src/core/audio_control.gd`: **14** named switch groups / **84** values,
**4** named state groups / **10** values, **16** named RTPCs with **142**
authored curves, **185** switch containers and **180** named events with control
data. Wired: footstep surface (`FS_Material`) + gait (`Character_Movement_Mode`)
selection, interior/exterior (`Weather_isExterior`), pause modal
(`Modal_State`) and the detection-level RTPC's authored music gain/pitch.
**Deferred:** state *property* application (authored per-node rows are emitted but
not applied), music switch containers (their `DecisionTree` keys are unbound),
`FS_Layers`/`Character_Select`/`Enemy_Identity` (no caller yet), and named-RTPC
low-pass (none of the 16 named RTPCs carries an LPF curve; the two authored LPF
curves are on id-only RTPCs). 70 `(group, value)` package references and 34 RTPC
ids have no asset dump and stay `name: null`; the brief's "5 state groups" is
not in the extraction (4 named + 4 bank-only ids).

### A7 — Blueprint gameplay logic
981 `BP_` packages exist. DataTables/CurveTables already drive most tuning; BP graphs
(visual scripting) are not machine-translated. Further gains: dump all `BP_` JSON,
extract component defaults (AI perception, interactables, doors), and port state logic
from those defaults rather than guessing.

## Reproduce the census

```bash
# package inventory
awk -F'\t' '{print $1}' extracted/filelist.txt | grep -E '\.(uasset|umap)$' | wc -l
# JSON dump coverage per class
find extracted/json -name '*.json' | wc -l
# assets
find extracted/assets -name '*.glb' | wc -l
find extracted/assets -name '*.png' | wc -l
# animations (currently 0)
find extracted/assets -name '*.ueanim' -o -name '*.anim.glb' | wc -l
# weather
find extracted/json/Art/Environment/Weather -name '*.json' | wc -l
# niagara
find extracted/json -name 'NS_*.json' | wc -l
```

## Update log

- 2026-11-16: census created; Niagara systems (120) dumped; animation export failure isolated (`Gltf2` unsupported); audio codec limitation confirmed.
- 2026-11-16: loot containers shipped (`5bc2d83`): 234 containers spawn trigger-only Areas at real marker transforms; opening spawns one real loot actor from the mapped bucket; Guildhall 103/103, no duplicated meshes, tests green. Audio extracted (`4742103`): vgmstream r2168 decodes all 3,425 Wwise chunks to Ogg with a library manifest; `AkAudioEvent` event IDs/DebugNames preserved but no chunk↔media map was found at the time (verified 0 MediaId matches, no `.wem`/`.bnk`), so no guessed tag wiring. Spawners shipped (`7172096`): all 689 markers spawn real throwable/ammo/health/civilian content (SM_BottleWineA/B, SM_Toolbox, SM_HealthPackA, SK_CivMale/Female), pickup interactions, bottle distraction throw, civilian wander + MM_Unarmed clips. Contract flow shipped (`1b8db68`): real `SublevelsToLoad` per contract, difficulty match timers (7200/2700/1800, Den 5400/3600/2700, FTUE unlimited), HUD countdown and timeout failure. Loot actors mapped: each BP has a `LootRowHandle` + real mesh (e.g. `SM_PurseA`, `SM_FabergeEggA`) for the next wave. Tool mechanics (`50252b5`) and combat/health (`16edb4e`) shipped with real values; contract-driven sublevels + match timer shipped (`1b8db68`). Character animation shipped: guards retarget 95/97 bones with rest-delta + unit correction and 10 state clips (`a29a06f`); player uses the real ThiefNisha 3P body and 1P arms with Walk/Sprint/Crouch clips (`9ef3bdc`). Level runtime shipped (`9b1a22a`): 347 decals, 138 blocking-volume colliders, 1 active rect light, sky/fog/post-process; niagara placements counted for the VFX wave. Animations shipped (`acd368a`): 995 USD->GLB clips with ACL natives, exact durations, Godot 354-track load check; 14 blend spaces documented. Level components shipped (`e17beae`): 667 decals, 3,692 Niagara placements (0 unresolved), 31 rect lights, 288 volumes, 52 splines, 1 sky/fog/atmosphere; material-graph limit documented. A1 weather shipped (`7aa34db`): 16 presets parsed, map mapping with provenance, fog 0.4 -> 0.004, moon energy/rotation, sky-light ambient, post-process saturation/bloom; suite 17 asserts real preset values. A3 materials shipped (`ec9f700`): 1,552 materials with real roughness/metallic/emissive/static-switch/render flags. A2 animations and A5 level components running.

- 2026-11-16: packed Level Actor instances shipped (`docs/reports/packed-level-instances.md`): level stubs now resolve BPP template `PerInstanceSMData` (39 classes, 3,210 components, 30,127 instances); Guildhall PeripheryA 3,587 -> 10,590 meshes and is collidable; runtime 51,305 meshes / 23,125 shapes; safe-room spawn has 630 meshes within 25 m. Guildhall landscape uses the real `T_RoadBricksA_D/N` street surface named by `MI_Landscape.TextureStreamingData`; `make test` fails=0, `make audit` 99.4%.

- 2026-11-16: landscape layer blend shipped (`tat_landscape.gdshader`): parser emits `WeightmapTextures` + `WeightmapLayerAllocations`; shader blends GroundA/GrassA/CobbleA/CobbleB/RockTileA by channel and discards `LandscapeVisibilityLayerInfo` holes; `Puddle`/`GroundWet` remain skipped. Visual: `/tmp/opencode/qa_weightmap_walk.png`; `make test` fails=0, audit 99.4%.

- 2026-11-16: LevelInstance sublevels shipped: 138 instances / 32,166 meshes merged with `LevelInstanceComponent` transforms; Guildhall PeripheryA 12,594 meshes; car-underpass LevelInstance has 697 meshes near its authored transform; Guildhall runtime 63,210 meshes / 25,074 shapes. Tests suite 20; `make test` fails=0.

- 2026-11-16: Puddle/GroundWet landscape layers: `Puddle` uses the real `T_Decal_Puddle_1_Normal/Opacity` textures plus the authored weightmap channel with a labelled dark-water tint; `GroundWet` darkens albedo and lowers roughness. Shader compiles/renders (`/tmp/opencode/qa_puddle_spawn.png`); `make test` fails=0.

- 2026-11-16: Guildhall visibility-hole fallback: no floor-like mesh within 6 m of the safe-room gap (only foundation walls at y=12); vertical ray hits an overhang at y=25. `discard_holes=0` for Guildhall landscape components so the authored surface fills the gap; suite 21 asserts it. `make test` fails=0.

- 2026-11-16: spawn-area light priority: `_prioritize_lights` puts lights within 25 m of player spawns ahead of the global brightest-96 budget. Guildhall loads the authored safe-room wall `SpotLight3D` at `(126.2948, 27.1426, -2.28)` (energy 4.20 under the old clamp; `cd3590a` now gives `0.333` at the authored `9.0 m` range); suite 10 asserts the light is loaded. `make test` fails=0.

- 2026-11-17: Guildhall safe-room overhang closed (`badf7d5`, `docs/reports/lighting-overhang.md`): the black rectangle was not a visibility hole and not a black mesh — `_dict_to_transform()` clamped `LandscapeComponent` scale `[100,100,100]` to `40.0` (`0.4x`), shrinking `63 m` terrain tiles to `25.2 m` and leaving a `37.8 m` void gap under the alley; `tools/parse_tables.py` now resolves Blueprint `Template` chain transforms/properties for lights so `BP_WallLightB_C_5` aims into the safe room, and `_build_light()` keeps the authored `88` degree outer cone. `make test` fails=0, `make audit` 99.4%.

- 2026-11-17: Wwise audio recovered (`1b78590`, `2ec9138`, `637da18`, `docs/reports/audio-wwise.md`): the unpadded ubulk walk extracts all `5,050` media chunks (`5,018` RIFF + `32` PLUG); an order join validated at `4,155/4,160` `InMemoryMediaSize` matches (`99.88%`) resolves `5,862/5,868` event media entries; `5,018` clips decode and all nine gameplay tags are wired to verified event/media pairs. `make test` fails=0, `make audit` 99.4%.

- 2026-11-17: Overhang wave recorded with a resume point (`f831e17`, `docs/reports/lighting-overhang.md`); the `badf7d5` code fix is logged above.

- 2026-11-17: Sky/moon wave shipped (`9f337cf`, `cfd9771`, `48e67c6`, `7ea5d59`, `156999e`, `7e240bb`, `dba6988`; `docs/reports/sky-moon.md`): preset inheritance + HDR colours, UE rotator -> Godot basis, map resolved before environment, `SM_Moon` geometry gives `8.2718°` for `midnight_clear`, hemisphere panorama projection, `sky.overall_color` (`0.001`) multiplies the gradient, `fog_sky_affect = 0`, authored emissive moon tint; suite 22. `make test` fails=0, `make audit` 99.4%.

- 2026-11-17: Lighting intensity/range wave shipped (`cd3590a`; `docs/reports/lighting-intensity.md`): authored intensity now maps linearly (`1/15`, median -> energy `1.0`, floor `0.01`, ceiling `4.0`) instead of the two-branch clamp that pinned 468/682 Guildhall lights (68.6%); radius is 1:1 in metres (200 m defensive ceiling), attenuation `1.0`, and `_light_score` uses the same mapping. Spawned-set energy is ~41% lower and ranges ~57% shorter; light-probe stealth weights are a parked follow-up. `make test` fails=0, `make audit` 99.4%.

- 2026-11-17: Landscape second weightmap + fifth colour slot shipped (`fadefa5`, `2a8f3d5`; `docs/reports/landscape-weightmaps.md`): all 210 components emit `weightmaps`, 15 have two, Guildhall 8/18; loader binds `weightmap_1`, five colour slots and dedicated visibility/puddle/groundwet indices; shader `weight_at()` returns zero for unknown indices. No measurable pixel delta at the two captured viewpoints (within run-to-run jitter); `OldManor_P`/`BeautifulCorner_Startscreen_P` heightmaps/weightmaps still missing at that time (`OldManor_P` since extracted 2026-11-18 by `24abf18`; `BeautifulCorner_Startscreen_P` extracted 2026-11-17 by `8f07b7d`, 20 PNGs). `make test` fails=0, `make audit` 99.4%.

- 2026-11-17: Gameplay defaults follow-up shipped (`f567d23`, `3e0817f`; `docs/reports/gameplay-constants.md`): disguise integrity rows (`1.0/s` + `40/s` sprint + `5/s` within 1 m, `40` on damage), XP curve `CT_XPToLevel` (500/1000/2500), authored detection decay (`100/20/10/10` per s behind 6 s/4 s gates), `Status.Sprinting` x8 ramp, and the light/speed/height curves; `SEARCH` decays unconditionally at the 7 s fallback and detection is clamped on downward transitions. `make test` fails=0, `make audit` 99.4%.

- 2026-11-18: Visual-fidelity wave (Phases 1–3) shipped (`7458198`..`2da2ebe` + Phase 3 QA/docs; `docs/reports/visual-fidelity.md`):
  - **Phase 1**: `ue_rotator_to_mat3` m12 shear fix + Gram-Schmidt orthonormalization (`7458198`, `146,563` bases); startscreen landscape + `WindowPanels` PNGs (`8f07b7d`, `754bbb6`, `2,261` PNGs, `1,571` materials / `1,367` albedo, 0 map/eye/glass leaks); Overlay/Multiply + `BlackUnlitMaterial` (`7737ed1`); GLB primitive-order `mesh_materials.json` (`6783c2d`, `2,027+18`, `27/27 MATCH`); per-surface `OverrideMaterials` + MID Parent + `BPP_*` overrides + `bVisible:false`/`SplineEditorMesh` filtering (`24cac7e`, 73 clean levels); emissive `CustomPrimitiveData` MultiMesh + `tat_emissive_cpd.gdshader` (`d0f895a`, `1,293` shapes); `tat_glass.gdshader` with authored albedo + opacity map (`123` opacity bindings, `_load_tex` unimported PNG fallback, flat-blue fallback removed, opaque glass preserved; `32d6a52`). Suites 27–33 + red-proofs verified.
  - **Phase 2**: Thieves' Den exit door (`BP_ThievesDenExitDoorInteractable_C` wired into swinging-door path reusing `SM_DoorInaccessibleA`, 0 static duplicates), Den lighting (`7.7 -> 1.90 <= 2.0` hand fills, dark ambient `0.12`, 1 interior `ReflectionProbe`, real `SM_FabergeEggA`/`SM_StatueOwlA`/`SM_HugeJewel` GLBs), footprint decal (`T_Decal_Footstep.png` alpha mask, `emission_enabled=false`), map table (`+0.75` removed, `M_MapBuilding_*` tokens bound; `0361577`); Startscreen `CineCameraActor_0` (`(-12.7196, 0.4566, 14.6089)`, pitch `+13.8°`, vFOV `48.03°`, loader added to tree), Settings teal theme + 6 grouped cards (`ST_Settings.json`) + persisted values wired into `SaveSystem`/`ThiefCharacter`, Mission Prep real location art + `ObjectiveDisplayImage` icons + all 11 `CDT_Missions` rows (`2da2ebe`). Suites 34–35 verified.
  - **Phase 3**: Live Vulkan Forward+ test & visual QA on RTX 4070 (`build/qa/make_test_vulkan_vf.log`, 9 captures in `build/qa/vf_*.png`, `SHADER ERROR = 0`, `SCRIPT ERROR = 0`, `SUMMARY: fails=0` across 35 suites, `make audit` `99.4%`). Compared against 30 official captures in `$HOME/Pictures/Screenshots/` (2 scenes without official reference — Old Manor and Den exit door close-up — skipped comparison and documented). Fixed 720p Mission Prep anchor clipping and `SK_ThiefNisha__Head.glb` +1.45 m offset caught during live capture.

- 2026-11-18: Light-probe stealth retune (`277baba`; `docs/reports/lighting-intensity.md`): probe restores the authored median to weight 0.90 at energy 1.0 (pre-retune 0.35) via `energy * 0.9` clamped to `[0.15, 0.90]`; sub-median rebalance (authored 5 -> 0.30, authored 2.5 -> 0.15 floor); the old 19.9/20.0 dip is removed; suites 36/36b, `make test` fails=0, `make audit` 99.4%.

- 2026-11-18: Visual-polish wave (`3448f82`, `63ea64c`, `1912d04`, `24abf18`; `docs/reports/visual-polish.md`): map tokens `0.08 -> 0.24` (suite 34d), unshaded HDR neon pass (suite 37; retained capture thin tubes `(255,183,101)`/`(255,157,84)`, before red blobs `(254,78,77)`/`(254,57,67)` measured at the time in the discarded run with no artifact retained; earlier `StandardMaterial3D`-emission approach discarded before commit), Mission Prep ThiefNisha PBR (suite 35c), OldManor_P 155 landscape PNGs (suite 38). `make test` 38 suites `fails=0`, `make audit` 99.4% (`29,939` files written); live Vulkan Forward+ captures (`capture_vf.sh`, `capture_mp_only.sh`) `SHADER ERROR = 0`, `SCRIPT ERROR = 0`.

### Visual verification log (desktop, live GPU)

- **Weather blackout** (`cba4cf2`): `Environment.adjustment_brightness` was written as `gain−1` (−0.2) but is a multiplier (default 1.0). Fixed to the gain (0.8 den / 1.1 dense fog) with a suite-17 regression test. Evidence: black `/tmp/opencode/tat_den.png` → working `/tmp/opencode/tat_den_fixed.png`.
- **Spawn yaw** (`90486ef`): authored PlayerStart basis is now applied; Guildhall `rot_y=-175°`, forward dot 1.0. Evidence: `/tmp/opencode/tat_guildhall_yaw.png` (safe-room overlook + moon).
- **Old Manor spawn** (`b06cf8b`): 6 authored starts float outside the playable space; floor-grounded fallback picks `major_loot pos=(17.53,23.49,58.39)`. Evidence: `/tmp/opencode/tat_om_fixed.png`; a follow-up raycast showed the point sits under a low roof (headroom wave A23).
- **Doors** (`caec0d4`): 281 pivots → 170 doors / 262 leaves / 111 unresolved; static meshes −246; probe `rot 0.0→1.570796`; suite green. Evidence: `/tmp/opencode/make_test_final.log`.
- **HUD hotbar** (`e2a61aa`): opaque `T_Ability_Background/Border` mask textures covered the icons; now StyleBox slots + real icons. Evidence: `/tmp/opencode/tat_hotbar.png` shows `[1] Sap / [2] Smoke / [3] Fairy / [G] Ability` (counts 4/1/999/4).
- **Sky/rain** (`a801e79`): real gradient/moon shader from weather presets, 25 moonshape planes hidden in Old Manor, weather rain layer. Guildhall shows the moon and authored sky (`/tmp/opencode/tat_guildhall_yaw.png`).
- **Title + forward clearance** (`0729e90`): missing string-table titles render as `Contract N — <quest item>` (contract 3 = `Contract 3 — Mary Elway's Papers`); fallback spawns require floor + 2.2 m headroom + 1.5 m forward clearance. Verified: Old Manor `source=major_loot`, `headroom_clear=true forward_clear=true`, on floor, `fails=0`. Evidence: `/tmp/opencode/final_title_spawn_test.log`.
- **Open visual items**: Old Manor fallback headroom verified (`05f8657`: same marker, 2.2 m column clear); a forward ray still hits the porch 10–13 m ahead, so A24 adds forward-clearance scoring. The 111 doorway-BP pivots are resolved through their own template `StaticMesh` (`docs/reports/doors-attachparent.md`); Guildhall periphery building fragments (authored periphery geometry), `Contract.Main3` HUD title fallback, and the blank-free hotbar are confirmed.
- **Visual-fidelity wave live Vulkan QA (2026-11-18)**: Verified on `NVIDIA GeForce RTX 4070 Laptop GPU` (`Vulkan 1.4.357 - Forward+`, `SHADER ERROR = 0`, `SCRIPT ERROR = 0`, 35 suites `fails=0`). Captures in `build/qa/vf_*.png` (`vf_startscreen.png`, `vf_settings.png`, `vf_mission_prep.png`, `vf_thieves_den.png`, `vf_thieves_den_map_table.png`, `vf_thieves_den_exit_door.png`, `vf_guildhall.png`, `vf_guildhall_street.png`, `vf_old_manor.png`). The three follow-ups are now resolved by the polish wave (preview PBR, token scale `0.08 -> 0.24`, neon bloom via `tat_hdr_emissive.gdshader`); residual: Startscreen ambient/exposure difference and neon core slightly more saturated than UE's pale gold. See `docs/reports/visual-polish.md`.
- **Visual-polish wave (2026-11-18)**: `3448f82` (map tokens `0.08 -> 0.24`, suite 34d), `63ea64c` (unshaded HDR neon pass `tat_hdr_emissive.gdshader`, suite 37; retained capture thin tubes `(255,183,101)`/`(255,157,84)`, before red blobs `(254,78,77)`/`(254,57,67)` measured at the time in the discarded run with no artifact retained; earlier `StandardMaterial3D`-emission approach discarded before commit), `1912d04` (Mission Prep ThiefNisha PBR, suite 35c), `24abf18` (OldManor_P 155 landscape PNGs, suite 38). `make test` 38 suites `SUMMARY: fails=0`, zero `SCRIPT ERROR`; `make audit` `12,630/12,704 (99.4%)`, `29,939` files written. Live Vulkan Forward+ (`bash build/qa/capture_vf.sh`, `bash build/qa/capture_mp_only.sh`, `SHADER ERROR = 0`, `SCRIPT ERROR = 0`): `vf_mission_prep.png` (authored blue top/dark trousers/skin/hair), `vf_old_manor.png` (landscape builds, `runtime build=1`, renders cleanly; terrain walk/collision not verified), `vf_map_tokens_024.png` (0.24 tokens). Full report: `docs/reports/visual-polish.md`.
- **Fidelity-mechanics wave (2026-11-18)**: RD-hardening `deabbbd` (glass/icon samplers linear-only) + `432f1bf` (tiny-texture mip guard, suite 39) + `fe31e58` (preview viewports update-when-visible) + E2E harness `d9bc629` (arc-bound alias vars24/tracks48, settle/lambda, suites 40/41/42; tier-1 `19 -> 17` fails, `SCRIPT 1 -> 0`). Live RTX 4070 Vulkan Forward+: VF 6 PNGs (`startscreens/settings/mission_prep/guildhall/guildhall_street/old_manor`) `EXIT=0`, `SHADER ERROR = 0`, `SCRIPT ERROR = 0`; MP `EXIT=0` 0/0; E2E 21 shots `parity 14/7` (`shader0 script0 missing0`), 7 content fails (map look-at card, wardrobe clipped controls, lobby FOV-20 x2, zipwire equip, guard pips/arcs, circular lockpick). RD cascade gone: zero `texture_create`/`update_sizes`/`uniform_set` in all three logs. `make test` 42 suites `SUMMARY: fails=0`; `make audit` `12,630/12,704 (99.4%)`, `29,939` files. Full report: `docs/reports/fidelity-mechanics-wave.md`.

- **Full-port Phase 4 (2026-11-18)** — headless-green, live blocked (`9f4ef7c` Den 2-level glow cap, `6ab91a3` zipwire crank clip, `2799c8e` stairs snap `0.3`/angle `50`, `bcb3e0a` tiny-resource mip strip with accounting, `dd2ecb2` triage tier-1 `17 -> 2`, `b58c69e` open-leaf disable past 70° + Den window gap `0.95 m`; suites 39b/43/44/45/46, `make test` `SUMMARY: fails=0`, zero `SCRIPT ERROR`). Live still blocked: Den RD cascade (reported `strip 0=591 / 1=17 / 2=569`), parity `14/21`, tier-1 `T1-03-E`/`T1-18-E`, crank headless-only, screenshot teardown breaks, no 60 FPS profile. TEMP `--env-strip=0-8` hook uncommitted in `game/src/missions/mission_controller.gd` (debug only — revert before commit). Next: user-GPU strip 0/8 counts, FPS profile (§5.2 shape), parity recapture, crank/stairs/doors live confirm. Details: `docs/reports/fidelity-mechanics-wave.md` §6.

- **Residual close-out wave (2026-11-23)** — `d3cf9ca`, `c1e5abd`, `e72d781`, `206c965`, `4f41c60`, `2aab8c6`, `6f9238d`, `c13ceba`:
  - **Standing disguise**: `ABPL_Disguise` uses `AN_ThiefCotter_Disguise_StandIdle` (not the Nisha `AN_Disguise_*_1P` set, which belongs to `ABPL_AntiStealth`). Added the `disguise_idle` role and a stationary branch; T3-20 asserts both exact clips. Retarget: 311 tracks, 1.983 s, 70/70 `_1p` bones covered.
  - **Startscreen title/layout**: the logo is a 2048² texture with content `2012x1269`; the old `TextureRect` fitted it to 170×170 (visible 166×106). Now an `AtlasTexture` at 317×200, right block shifted 54 px left, menu font 22→18 / separation 5 / spacer 53. Measured 1280×720: title `874-1190 x 193-392` (target 874-1191 x 193-393), menu rows within 5 px, pitch 35 vs 33.3.
  - **Storefront gold decals**: the authored UE tint is linear `(1.0,0.327,0.106)`; Godot treats `albedo_color` as sRGB, so the decals rendered red. Exact-path `linear_to_srgb()` fix plus short-range warm fills and a deep interior fill. Measured decal ROI mean 0.293 (UE 0.299), gold coverage 37.8% (29.1%), pale-trim ROI unchanged. Residual: gold-mask G/R 0.388 vs UE 0.555 (the reference scrollwork is self-lit; a texture-masked emissive was tested and blew the whole window, so it was reverted).
  - **Guildhall sky**: `midnight_clear` authors a 400 m sky sphere inside height fog; `fog_sky_affect=0.0` removed it. Restored for the exact preset (`0.85`), background 2.0, stars ×0.12, and an indigo haze floor `(0.12,0.13,0.15)` because the authored fog inscattering is self-lit and was *dimmer* than the sky. Measured KF17/KF18 sky p50 0.167 (targets 0.10-0.25), 18 star components (<=25). Residual: cool blue-grey vs the UE warm grey.
  - **Den KF10 metric**: full-frame p95 63.3 vs UE 78 is a framing/state artifact (port east window vs UE's highlighted Guildhall token + broad parchment). The capture now selects and logs `guildhall`; active token emission 0.85→1.4 raises the token ROI p95 80.4→88.3 with zero clip; full-frame p95 is report-only. Residual: paper midtones (core p50 30.5 vs UE 52.6) are Lumen/GI, not grade.
  - **KF16/KF17 re-shoot**: derived KF17 roof pose works (roof hang, cable, skyline, viewmodel; sky at target). The derived KF16 street pose at `(13,18.2,75.8)` fails: the gate ground renders as a flat untextured grey plane and the car/sign are not visible (the periphery sublevel has no landscape/interior there). KF16 composition remains open; the gate state (authored open), car beams (no LightComponents) and clocktower (no mesh) are content gaps.
  - **QA**: worktrees cleaned (11 merged removed, harness files preserved); E2E 260/260, `run_tests` 0, M2 0, compile 58/0.

- **Residual follow-up wave (2026-11-23, second pass)** — `46f5157`, `e038108`, `61a4f0c`, `a66220f`, `665246a`, `adcb86f`:
  - **KF16 lighting/framing**: moved `GuildhallFenceLampFill` to the street side `(10,27,46)`, zeroed the head yaw in the capture aim, and added two shadowless car headlight spots at the authored lens centres plus a per-instance `MI_Glass_Automobile` emission override. The capture now shows the gate arch, street and two warm headlights. The sign lettering still does not read: the gold `MI_TrimMetalSurfaceA_Brass` surface is present but the remaining authored gate spots are still dropped by the position-only light dedupe and the 160-light budget. Documented, not forced.
  - **KF16 mission state**: the UE reference is a free-play `Cleanout Heist` (`Contract Inactive`, `Mission.Guildhall.LootTheRoom`, 4,000 loot at Novice). No port contract carries a loot-value objective; the capture stays on contract 4 and the HUD string difference (`Secrets to Uncover / Steal the Ritual Scroll` vs `Steal 4,000 in loot value`) is documented.
  - **KF17 skyline**: one authored `SM_DistantTowerA` instance at `(10,20,-120)` scale 2.6 (material `/Game/Art/Environment/Skybox/Buildings/ML/MI_DistantBuidingA`) now provides the clocktower silhouette; decorative, no collision, no lights.
  - **Warm sky**: the shader veil is uploaded as a `Vector3` (a `Color` vec3 is sRGB-decoded and had left the sky blue). Final linear `(0.052,0.040,0.028)`, amount 1.0, `fog_sky_affect 0.80`, stars x0.10. Measured KF18 sky p50 0.242 (UE 0.235-0.26), right-sky mean (0.252,0.241,0.238), 22 star components; Den/lobby haze remains 0.
  - **Gold decal**: exact-material `tat_storefront_decal.gdshader` with a dark-gold diffuse background and luma-gated emission; `Rougness` typo fixed. Measured decal ROI mean 0.353 (UE 0.319), G/R 0.472 (UE 0.555), pale-trim and whole-image guards pass. Residual: the magenta neon/SSIL-lit interior raises coverage and lowers the hue; forcing G/R further would need the SSIL wash removed or new interior art.
  - **Den GI proxy**: `DenMapTableBounce` (Den-only downward warm spot, energy 2.0, range 3.3, 45 deg) lifts the KF10 table-core p50 to 38.6 (target 38-42) with hotspot p95 81.9, token 88.7, KF02 9.6, KF06 8.2, zero clip. UE's 52.6 remains a real Lumen-GI gap (50-strength emissive shade + diffuse boost).
  - **QA**: compile 58/0, run_tests 0, M2 0, door walk, viewmodel truth, Niagara, E2E 260/260.

- **KF16 / road / decal / gate follow-up (2026-11-23, third pass)** — `28baa54`, `728f272`, `fcad2f6`:
  - **Road grey fixed**: `tat_landscape.gdshader` used flat `fallback_color` when all layer weights were zero; the Guildhall gate approach is a puddle-only zero-weight strip. The shader now falls back to `layer_tex_0`, and Guildhall binds `T_RoadBricksA_D` as `fallback_tex` so the approach reads as cobbles. Textures were never missing (all 18 landscapes and 140 street meshes had non-null albedo).
  - **KF16 gate lights**: added a 10 m hero allowlist in `_add_lights` that forces the six sign-side Guildhall lights into the 160 budget (two 20.0 uplights, two 4.1 omnis, two 20.0 Gameplay lights), with a deterministic sort tie-break and six distant 25.0 evictions. Verified `total=160 forced=6` over two runs.
  - **KF16 sign lettering still does not read**: the forced lights are live and the sign surface exists, but the brightened capture shows only the iron arch/back — the gold `MI_TrimMetalSurfaceA_Brass` letter face appears oriented away/under from the street. This is an orientation/content gap, not a lighting gap; a targeted spot would not help. Documented rather than faked.
  - **Decal masked discard**: the decal now cuts its black background (`ALPHA=smoothstep(0.03,0.20,luma)`, scissor 0.5) and emits gold only on the scrollwork, matching the authored `BLEND_Masked`. A dim brown backing plane behind the decals and a startscreen glow of 1.2/0.18/3.0 keep the revealed interior from blowing out. Measured ROI mean 0.281, gold coverage 29.4%, G/R 0.507, pale-trim 0.142.
  - **Gate**: capture-only closed leaves (hide the open front MultiMesh, spawn two non-colliding closed leaves at `C ± 5 m`); gameplay keeps the open gate. HUD `Contract Inactive` / `Cleanout Heist` / 4,000 loot remains documented; no free-play state was added.
  - **Den VoxelGI**: attempted a Den-only VoxelGI bake (subdiv 256, interior, two bounces, bake-time shade emission 50, 3.6 s bake). At propagation 1.0 core reached 44.4 but KF02/KF06/KF09 rose to 15.1/15.8/37.1; at propagation 0.6 all guards passed but core fell to 41.7. The two-capture tradeoff is structural, so the change was reverted; the 38.6 bounce proxy remains.
  - **Colinear warning**: `DenMapTableBounce.look_at` now uses a non-colinear up vector.

- **World/free-play wave (2026-11-23, fourth pass)** — `bf19d78`, `e5e31f7`, `c7735e5`, `3d010f7`, `f5b90ff`, `6fb3475`:
  - **Startscreen floor fixed**: the heightfield winding was clockwise-from-above, so `cull_back` hid the terrain top and the "floor" was sky/fog. Reversed both triangles and dropped the manual normal negation; `generate_normals` now yields up-facing normals. Startscreen ground ROI SD 0.030 -> 0.062 with visible cobbles/puddles. The startscreen `GroundA` layer is remapped to `T_RoadBricksA_D`.
  - **Guildhall road fixed**: the zero-weight fallback sampler now repeats (`repeat_enable`), binds `T_RoadBricksA_N`, and uses damp roughness/specular. Two unregistered gate-mouth fills and retargeted car beams light the approach. The KF16 capture now shows a textured wet road instead of a flat blue-grey plane.
  - **KF16 sign**: runtime surface split of `SM_Guildhall_Sign` s0 (268 letter-band triangles, gold material, `CULL_DISABLED`) plus the original s1/s2; arch/crest silhouette unchanged. The lettering is still not legible at the 27 m capture distance - the geometry is gold and front-facing, but the light/contrast at that range remains a residual.
  - **Den paper**: removed the 2.0 `DenMapTableBounce`; added `DenShadeFill` (0.60, in `den_hand_fills`, sum 1.90) and a Den-only parchment emission (`albedo * 0.20`, warm tint). Measured KF10 core p50 43.5, hotspot 83.4, token 88.6, KF02 10.3, KF06 8.2, KF09 30.5, zero clip. The 38.6 ceiling is lifted without room spill.
  - **Free-play / Contract Inactive**: order-2-hosted mode, mission `Mission.Guildhall.LootTheRoom`, 4000/6000/8000 goals, `Steal {Amount} in loot value`, 3300 s, HUD `Mission: Steal 4,000 in loot value[0/4,000]` and `£ 0`, no contract-completion write; `--qa-free-play`/`--qa-mission`. New E2E T4-13; suite 261/261.
  - **Probe shutdown**: attempted `visible=false` + `free()` before exit; the 7-texture RID warning still appears at finalization, so the `TAT2_NO_DEN_PROBE` switch remains the clean-exit path.
  - **QA**: compile 58/0, run_tests 0, M2 0, door/VM/Niagara, E2E 261/261.

- **Review remediation wave (2026-11-23, fifth pass)** — `3ed80c0`, `4b9fa03`, `0e89d2c`, `e7fcb7d`; evidence and residuals in [`docs/reports/review-remediation-wave.md`](reports/review-remediation-wave.md):
  - **Security beams**: `MI_LightBeam_SM` now uses `tat_beam.gdshader` (warm additive, alpha 0.55, energy 1.7) instead of an opaque white lit material; generic additive/textured-unlit mapping added. The 134 Guildhall beams no longer render as solid white bars.
  - **Two-sided flags**: the parser reads `BasePropertyOverrides.TwoSided`; 24 materials gained the flag (gates, fences, brass doors, vault panels, sign). Gates/fences no longer vanish from one side.
  - **Paint-stroke albedo**: the parser prefers the child MI's companion `_D` over the parent master; 15 materials recovered, including `MI_BrickNewClean_XYZ` (gate frame) and `MI_FloorTileA_AlignXYZ`.
  - **Mirrored doors**: negative-determinant leaves get per-surface `CULL_DISABLED` duplicates (36 POI + 4 vault pivots).
  - **WorldGrid doors**: fully-grid `SM_OldManor_Gate_FrontDoor` / `SM_OldManor_Gallery_Door_Glass` get referenced metal/glass substitutions; partial-grid door surfaces copy the main door material.
  - **Blocking volumes**: tagged `blocking_volume`; mantle/wall-climb/zipwire reject them. New T1-10-J covers tall/low blockers, 4 m/5 m mantles, real walls and no soft-lock. Invisible designer ledges are no longer climbable.
  - **FOV**: schema-v2 migration rewrites only the legacy saved `fov:75` to 54.54; the KF16 capture pins 54.54. Gate/street framing now matches the authored lens.
  - **Loot grounding**: 253 Guildhall loot items and 3 civilians now sit 0.03 m above the floor ray (0 floating, 0 sunk); the blanket +0.5 m offset is gone.
  - **Ornate gate fill**: unregistered warm omni at `(80,20,18)`.
  - **Sign letters**: per-instance s1 emission `(1.0,0.62,0.20)` energy 0.10. The letters are gold and front-facing at 54.54; at the 27 m capture they remain low-contrast in the frame, so legibility is still a residual.
  - **Free-play**: autostart `_bind_menu_env` no longer throws; `_on_extracted` skips currency in free play; a real Den map-table entry (`FREE PLAY: GUILDHALL CLEANOUT [G]`) reaches the Contract Inactive prep card. Captures show `CONSTABLES' GUILDHALL / Contract Inactive / Cleanout Heist / 55 minutes` and HUD `Mission: Steal 4,000 in loot value[0/4,000]`, `£ 0`. The prep body text clips at the card edge (minor UI polish).
  - **Den**: KF10 core p50 remains 43.5 with the new material flags; KF02 10.3, KF06 8.2, KF09 30.5, zero clip.
  - **QA**: compile 58/0, run_tests 0, M2 0, door/VM/Niagara, E2E **262/262** (T1-10-J added; T2-04-C accepts the intentional beam shader). The 7-texture probe leak still warns at exit; `TAT2_NO_DEN_PROBE=1` remains the clean gate.
  - **Documented residuals**: Guildhall POI graybox floors/floating furniture, white glass/emissive plates, mirrored `PICK LOCK` reflection, sign legibility at 27 m.

- 2026-11-24: **Gameplay truth wave** (`886eff1`..`3202283`): fail-closed audit
  (18 producers, tracked baseline, 14 negative-control groups); guard sight
  restored; schema-based save merge + restore-safe suite 49; composed mirrored
  door determinant; non-vacuous free-play test + normal-mode control; FOV flag
  only on a real slider change; authored patrols (120 Guildhall paths / 350
  points), surface loudness (22 rows), interaction LOS, civilian capsule;
  authored devices (2,095 loaded, 6,005 edges; beams/plates/noise/power/turrets/
  cameras/wards); authored clues/quests (96/90/6, Contract 2's 7 facts and 6
  clues, Guildhall gems on 3 Office spawners, LootTheRoom 4000/6000/8000);
  995/995 animation metadata with 3,594 notifies; UI countdown/identity/portal/
  rain and 8-locale `Loc.t()`; co-op pose + host-validated door events.
  Gates: compile 69/0, 58 suites fails=0, M2 fails=0, E2E 264/264, probes PASS,
  audit PASS. Current Guildhall steady state ~39 FPS @1080p/high (p10 36, p90 41).
  Residuals: device breakables/goo/vault/windows/portals, co-op loot/AI
  authority, 60 FPS, Den GI, partial UI `tr()`.

- 2026-11-24: **Identity / key-name / texture-cap correction (W0a)**:
  - **Player identity**: the HUD/ledger card no longer ships the capture
    machine's Steam persona. `GameState.player_name` defaults to blank;
    `player_display_name()` returns an explicit handle or the authored title
    (`The Spider` / `The Chameleon`). `SaveSystem.set_player_name()` is the API
    (no Settings field, owned by W0b); a one-shot `player_name_migrated` flag
    rewrites only the exact legacy persona and preserves any other name.
  - **Key names**: `STOLEN_KEY_NAMES` is `Guildhall Key` / `Elway Manor Key` /
    `Vault Key`; the mission key pool maps Guildhall → `key_guildhall`,
    Old Manor → `key_manor`, vault rows → `key_vault`. The previous
    `Manor Key`/`Locked Room Key`/`Secret Chest Key`/`Small Chest Key` labels
    were the Den wardrobe mesh/icon names.
  - **Texture cap**: the two 2048 px `T_SafeBlackFaction_*_D.png` sidecars had
    reverted to `process/size_limit=0` + no mips; `make desktop-texture-cap`
    restored 1024 + mips. `tools/prebake_texture_cap.py --check` /
    `make texture-cap-check` is a prerequisite of `make audit` and treats
    `size_limit=0` as over-cap; the alpha-critical 4096 px storefront decal
    stays uncapped. Suite 82 covers the sidecars and the exception.
  - **NPC clue status (superseded by the Spider integration)**: the Spider
    personal chain is live; see the 2026-11-24 integration entry below and
    [`reports/spider-chain-integration.md`](reports/spider-chain-integration.md).
    The old note ("two orphaned lines, NPC quest planned W2") described the
    pre-runtime state and is no longer the live status. The producer census still
    reports 6 dead fact rows; `03:Reminder` is withheld and `04:Renegade`
    excluded by design, while `01:Intro` is granted as the chain's first journal
    line.
  - Gates: compile 69/0, 59 suites fails=0, M2 fails=0, E2E 264/264, probes
    PASS, `make audit` PASS (with the new cap check).

- 2026-11-24: **W0b measurement truth** (this wave): `settings.graphics_quality`
  (low/medium/high, default high) is now persisted, validated and exposed as a
  desktop Settings control; `--perf-*` CLI overrides set
  `WeatherProfile.set_quality_level`, viewport scale/mode and light/shadow caps
  before the mission builds and log one `PERF_CONFIG` line; `mission_controller`
  emits `mission_ready(map_id, stats)` after the load/spawn pass; the fixed
  six-pose Guildhall matrix (`game/tests/perf/`, `build/qa/run_perf_matrix.sh`)
  records wall frame time, `TIME_PROCESS`/`TIME_PHYSICS_PROCESS`, render
  CPU/GPU, draw calls, objects, primitives, VRAM, lights/devices/chunks and
  fails closed on truncation. Validation (release export, host Wayland,
  1920×1080, pose `spawn_overlook`, 300 frames): p50 **20.40 ms**, GPU
  **19.67 ms**, 9,738 draw calls; 1280×720 p50 **21.18 ms** (geometry-bound
  pose; run-to-run/world-state variance is larger than the resolution delta,
  so this is not a ladder result). Low/medium/high now log `WeatherQuality`
  levels 0/1/2 (previously all 2). Xvfb measured 66.55 ms for the same 1080p
  pose, so the wrapper defaults to the host compositor. Not a ladder
  conclusion: one exterior pose only; the full six-pose matrix remains for the
  integrator. 60 FPS is still not achieved and no FPS improvement is claimed.
  Details: `docs/reports/perf-measurement-w0b.md`.

- **W1p structural perf prototype (2026-11-24, worker branch)** — off by default,
  no FPS claim; evidence: [`docs/reports/w1p-structural-perf-prototype.md`](reports/w1p-structural-perf-prototype.md).
  Every loader draw item now carries `source_sublevel`/`source_counts`;
  `PERF_CENSUS` measures Guildhall 5,782 mesh nodes / 64,547 instances / 10,642
  surface draws / 171 lights (7 shadow-casting) / 768 occluders / 24,311
  collision shapes, PeripheryA 3,104 nodes / 5,945 surface draws. Env levers
  (`TAT2_PERIPH_RANGE=100|120|150`, `TAT2_SHADOW_HEROES`, `TAT2_LIGHT_BUDGET`,
  `TAT2_MERGE_CELLS=plain`) are QA-only; defaults stay 6/160 and no range/merge.
  Headless merge probe: 639 plain candidates -> 47 cell nodes, 1,370 -> 722
  surfaces, draws 10,642 -> 9,994 (-6.1 %), collision/occluders unchanged.
  **Not GPU-verified**: visuals, popping and frame time still need the honest
  harness / integrator capture.

- 2026-11-24: **World review pipeline — snapshot, not gameplay truth**:
  - `tools/bake_review_map.gd` + `game/addons/tat2_review/` build one tagged
    binary `LevelLoader` scene per `.tatlevel.json` (plus instancing
    `world.scn`/`review.tscn` and a manifest), and `review_mode.tscn` provides a
    no-mission free camera through the same loader. Verified on `thieves_den`
    (285 mesh instances, 4.08 s, 26.9 MiB across 3 sublevel scenes) and
    `mission_lobby` (66.3 MB, 4.21 s); see
    [`reports/review-map-baker.md`](reports/review-map-baker.md).
  - **Measured**: the full Guildhall bake is 18.76 s / 371 MB across 18 scenes
    (16 sublevels), 33,356 tagged nodes, 312 `beam_lines`, 481 emissive plates;
    the master loads headless in 9.1 s / 3.4 GB RSS. The review scenes are
    static snapshots: no player, AI, doors, loot, devices, missions, weather or
    streaming, so they cannot validate gameplay or lighting parity.
  - **Residual**: per-sublevel loads each receive the loader's 160-light
    budget in the editor master, so it shows 562 lights and 1,479 occluders
    versus the shipped 160/768; the Lighting toggle hides them. The full
    editor master failed Vulkan device creation on the 8 GB laptop GPU, and a
    visible 87 MB per-sublevel scene was still loading after 2.5 min, so the
    editor path is unverified on this machine. The in-game review
    (`make review`) and six-bookmark captures (`make review-capture`) are
    verified; `--hide=Beams` confirms the long lines are the 312 beam-tagged
    meshes (vault crop RMSE 3.2 % vs 0 % in beam-free views).

- 2026-11-24: **Spider personal chain integrated (01 → 04, `7aa2a67`..`eb55bc1`)**;
  full detail and probe output in
  [`reports/spider-chain-integration.md`](reports/spider-chain-integration.md).
  - **Chain live**: first Guildhall deploy → Library letter → Den/next deploy
    electrotype → Vault Owl → Lounge courier → Old Manor Courtyard informant;
    `stage=complete`, 7 persistent facts, exact shipped 03/04 lines and
    follow-ups, `[E] Talk`, `[E] Take Theban Owl`. No `03:Reminder`,
    `04:Renegade` or `ObjectiveComplete_*`; no loot/currency/contract/objective
    mutation; Chameleon no-op. Save schema `personal_quest_schema:1`, per thief.
  - **Placements**: letter pin `y=28.0021` on the table (`28.0000`), Owl pin
    `36.4655` on the authored `SM_Manor_BookcasePedestal` top (`~36.4645`;
    1.0 mm offset), courier `[floor]` at `27.0019` with authored yaw **90°**,
    informant `[floor]` at `10.1096` with authored yaw **0°**. No pin was moved
    and no TAT-2 shelf was added. The probe stands the player on the walk floor
    inside the authored 1.75 m interaction range, so no radius is invented.
  - **Verification actually run** on `eb55bc1`: full compile **96/0**;
    `run_tests.gd -- --spider-only` **fails=0** (suites 87 + 88); pure placement
    test **26/26**; subset real-map probe **90/90** with `stage=complete`;
    `probe_leak` **PASS**; `make audit` **PASS**. Thermal peaks: compile 92 °C,
    `--spider-only` 90 °C, probe 90 °C (hard kill 95 °C).
  - **Deferred, not claimed**: full `make test` (all 59 suites),
    `test_m2_player`, E2E 264/264, the real six-pose perf matrix and a full
    editor open on the 8 GB laptop. The host idles near 82 °C.
  - **Perf guard (W4P, `eb55bc1`)**: `--start-temp` 78 / `--max-temp` 95,
    independent 1 s sampler, guarded pre-warm, `VmHWM` 8 GiB cap and a 12 GiB / 0
    swap cgroup; `test_perf_guard.sh` **42/42**. No real matrix run.
  - **codebase-memory** (`9f8f36a`, `877d6ad`): 4 GiB max / 3 GiB high / swap 0,
    `CBM_MEM_BUDGET_MB=3072`, `index_max_files=20000`,
    `index_max_source_mb=512`, marketplace patched, `.cbmignore` +
    `tools/check_cbmignore.sh` **26/26**.
  - **Residuals**: no authored pointer to the 04 informant (the chain can idle
    at `delivered`; Old Manor is contract-only), no VO/nameplate, the letter
    sinks 2.84 mm into the table (accepted), run vs persistent fact semantics
    (personal persisted, contract run-only) and co-op is local-only for this
    chain.

- 2026-11-24: **W5 integrated — movement, loader/render, weather, audio/HUD,
  data producers, sonar P0** (`e6daa96`..`94a75e3`; six branches cut from
  `950f7ca`). Full detail, conflicts and every measured gate in
  [`reports/w5-integration.md`](reports/w5-integration.md).
  - **Traversal (W5A)**: UE-authored `WalkableFloorAngle` 60° (was 50°),
    `MaxStepHeight` 45 cm (was 30 cm), 1.82 m capsule (half-height 0.91, was
    1.78/0.89), step probe 0.20 m forward from the capsule **surface** before
    `move_and_slide`, a mantle gate in `(0.45, 0.50]` without a jump press, and
    an interaction-LOS standoff (`0.6 m`) for the Den wardrobe. The civic flight
    is walkable for the first time (0.25 m risers / 0.33 m treads = 37.1°).
  - **Loader/render (W5B)**: roof meshes use convex shapes (733 boxes → 399
    boxes + 334 convex, 13 unique meshes), roof occluders (398 candidates) are
    no longer emitted, masked materials bind their authored opacity map
    (`MI_HorizonA` no longer a black wall), `DiffuseMaskTint` gated on
    `DiffuseColorMask?` so `MI_PosterWanted` keeps its sepia albedo.
  - **Weather/backdrop (W5C)**: Guildhall = authored `gloomy` (rain 1.0,
    wetness 1.0, fog 0.16; `wet_ground=5, haze_volumes=27, cloud_masks=4,
    moon_actors=8`), `FOG_DENSITY_SCALE` calibrated for 20–120 m, an outdoor
    horizon-haze floor (0.55 @ lum 0.129, Den 0) instead of a black horizon, one
    moonlit cloud tint, and the Den vista staged on the authored **west** window
    (`(-6.06, 43.05, 271.4)`, yaw 148°) instead of the south-wall hatch.
  - **Audio/HUD (W5D)**: 120 ms `cue|position` dedupe, one handle per sustained
    loop (`alarm_loop`/`smoke_cloud`/`lightbeam_hum`) with a stop path, single
    bed on scene re-entry, spherical Light Gem mask, compass reduced to the
    authored centre-line strip and one heading.
  - **Data producers (W5E)**: `unlocks.json` (68 entries), `hearing.json` +
    `perception.json` (54 stimuli / 22 surfaces / 285 portals), and
    `guard_behavior.json` (21 StateTrees / 459 states / 467 transitions) are
    produced, pinned and audited. Guards' runtime use of the tree remains
    **partial** — the producer is data, not behaviour (see the W5E report's
    "not implemented" table).
  - **Verification actually run** on `94a75e3`, serial: compile **101/0**
    (96 + 5 new tests), `run_tests` **fails=0** (261 PASS), `test_m2_player`
    **fails=0**, door walk / viewmodel truth / Niagara **PASS**
    (3695/3308/387/36), `probe_leak` clean (`TAT2_NO_DEN_PROBE=1`), E2E
    **264/264**, `make texture-cap-check` **OK** (773/1/0), `make audit`
    **PASS** (coverage 12657/12703, 0 unexpected) after `make normalize`
    (idempotent) + `audit-refresh-stamps`.
  - **Baseline re-stamp**: four content changes accepted — `gen:weather` (W5C),
    `gen:gameplay` 17→21 files (W5E), plus `devices_runtime.json` and `gen:vfx`,
    which are **pre-existing checkout drift** (no W5 commit touches those
    producers or their inputs); both reproduce deterministically and pass their
    content gates. Stamps only for W5F's `extract_audio.py` / `Program.cs` /
    `prebake_texture_cap.py` / `fetch_vgmstream.sh`.
  - **Deferred, not claimed**: the perf matrix, GI, Vulkan captures, `make run`
    visual pass and a full editor open. Thermal gate was waived by the user;
    still no parallel Godot. Not pushed.
  - **Residuals**: step/floor feel is headless-verified only (0.45 m ledges and
    45–60° slopes are now walkable, which changes routes); the 1.82 m capsule
    needs 4 cm more headroom; `INTERACT_LOS_STANDOFF_M` is global; the Den
    white-clip exact-material caps are still deferred (need captures); the
    guard StateTree data is not yet driving `guard_ai.gd`.

- 2026-11-24: **W6M movement truth** (`fix(player): blocker-safe step-up,
  traversal coverage and capsule contract`; report
  [`reports/w6m-movement-truth.md`](reports/w6m-movement-truth.md)):
  - `_try_step_up()` now refuses a `blocking_volume` on both the blocked sweep
    and the floor probe (a 0.40 m designer blocker used to be a legal tread), and
    evaluates headroom at the **landing** rather than the origin (2.25 m soffit
    over a 0.45 m step refuses; 2.35 m commits). The walkable-normal ramp guard
    only applies when the body is not actually walled, which fixes mid-flight
    stalls caused by the capsule bottom catching the next tread's top (Old Manor
    tower stalled at 2.39 m, POI 3x850 at 5.74 m).
  - Added a post-move `_try_step_down()` (UE `FindFloor` shape) so a walked
    descent re-seats onto the tread under the axis; the destination capsule pose
    must be free, otherwise the rear of the capsule would be pushed into the
    step behind (measured 0.248 m solver bounce).
  - `body_height_m()` / `BODY_HEIGHT_STANDING` now report the built 1.82 m
    capsule (W5A rebuilt the body but left 1.78 m). `device_geometry.gd`'s
    fallback constant and the W3 beam **mock** fixture remain 1.78 m — follow-up
    owner: devices.
  - `try_auto_mantle()` gains a 0.3 m wall sample so a 0.50 m ledge can mantle
    with the authored jump press (`mantle_050`); it previously had no probe
    below a 0.50 m top.
  - **Issue #286 PORT_DECISION (3-4 m band).** Authored `MaxHeight = 400 cm`
    (BP_Player_Base._mantleSettings) but the port only ships clip bands up to
    300 cm (`mantle_300`, AN_Mantle_300CM, 2.583 s). A ledge in (2.75, 4.0] m
    therefore reuses `mantle_300` for both the clip selection and
    `_mantle_move_sec`; no `climb_to_mantle` bind. Authored 400 cm cited; a
    dedicated 350/400 cm clip bind is deferred until a real authored clip is
    identified (none exists in the 18-clip mantle set). Silent `_fp_play_action`
    miss now pushes a warning with the role name.
  - **Residual — stair descent is re-seated, not glued.** Godot snaps before
    `move_and_slide`. On shipped 0.33 m treads with the 0.32 m capsule the
    descent still takes short one-riser falls (civic rotated run: 33 airborne
    frames over 100 frames, ends grounded). Deep-tread 0.60 m fixtures settle to
    a max 11-frame interval. Not a soft-lock; recorded rather than hidden.
  - **Deferred (W6L)**: roof `EndA`/`EndB` classifier and roof-hull tests. No
    roof-dependent route assertion is claimed here.
  - Verified in the worktree: compile **102/0**, `run_tests` **fails=0**
    (261 PASS, suite 45 updated to the 1.82 m fixtures + blocker control),
    `test_stair_walk` **fails=0** (7 shipped routes incl. rotated/non-uniform and
    a descent), new `test_traversal_routes` **fails=0**, `test_m2_player`
    **fails=0**. E2E to be re-run by the integrating parent.

- 2026-11-24: **W6 integration — six waves merged** (`91ce8db` W6L loader,
  `d2a6d6c` W6M movement, `77a5c1a` W6G AI, `dc58f60` W6U1 UI, `9884082` W6U2
  ledger/wardrobe, `e8052ef` W6T tooling; integration fixes `96fae4f`; report
  [`reports/w6-integration.md`](reports/w6-integration.md)). All six applied
  with **no file conflicts**; `run_tests.gd` auto-merged four times with every
  hunk kept (33b, 45, 26/55b, 60c/8).
  - **Loader/materials (W6L)**: authored metallic/roughness/emissive ranges are
    mapped (218 materials bake a real roughness range, 0 keep the midpoint;
    two-tone emissive tint with family ceilings), pitched roofs use convex hulls
    and the roof classifier/occluders/searchlights are authored. W5B roof
    census now **733 instances / 46 meshes, 426 convex / 19 + 307 box / 27**
    (was 334/399), roof occluders **0**.
  - **Movement (W6M)**: blocker-safe step-up (a `blocking_volume` is never a
    tread), landing-headroom check, post-move `_try_step_down()`, `1.82 m`
    `body_height_m()`, 0.3 m wall sample for the 0.50 m mantle.
  - **AI (W6G)**: all 54 authored hearing stims are wired (`HearingData`:
    MaxRange × surface × weather, `heard_by`/query gating, Short/Long
    investigation, 285 portals read-only); hearing raises alertness only and
    **never writes the 0..100 meter**; the port-only `vis_mult` light
    multiplier is gone — light gates acquisition **range** only. 5 authored
    range anomalies are clamped and logged once.
  - **UI (W6U1/W6U2)**: authored briefings (3), 1200 s prep override, prep stage
    and Den poster light; the Black Market and Wardrobe are driven by the
    68-row authored unlock catalog with stable `save_id`s, a one-time legacy id
    migration (tools `fairy`/`slithersap`, short cosmetic ids), no placeholder
    prices, and KF03/KF04 three-column wardrobe panels.
  - **Tooling (W6T)**: graybox P0 + 3rd-floor re-materialisation moved into
    `game/data/expansion/content_overrides.json` (11 rules, **508 matched / 133
    re-materialised**, 6/6 coverage regions clean, `add_cap` validated but
    disabled), applied by `parse_tables` before each `.tatlevel.json`; Sonar CI
    workflow + GDScript gate ratchet (`gate_ratchet.json`).
  - Five merged-tree defects fixed (none weakened, none skipped):
    `level_loader.get_meta(…, null)` engine-error spam → `has_meta()`;
    `run_tests` 60c now pins the starter profile instead of trusting a live,
    migrated save; E2E `T3-25` asserts the documented "reaches SUSPICIOUS"
    contract (the old exact `state == 1` depended on the removed light
    multiplier); `test_content_overrides.gd`'s `dict.get(k) or []` returned a
    bool and made the whole static test vacuous (2 → **447** assertions);
    `parse_state_tree.py` said the 54 hearing rows were unwired.
  - Verified on `96fae4f`, serial: compile **110/0**, `run_tests` **fails=0**
    (263 PASS), M2 **fails=0** (11), door walk / viewmodel / Niagara **PASS**,
    `probe_leak` clean, E2E **264/264**, standalone W6 suites all fails=0
    (W5B materials 71, roof 51, searchlight 16, hearing 39, light-once 7,
    briefing 37, catalog 61, stair/traversal/content-overrides static 447),
    `make audit` **PASS** (coverage 12657/12703, 0 unexpected), texture cap
    **773/1/0**.
  - **Residuals**: stair **descent is re-seated, not glued** (short one-riser
    falls on 0.33 m treads; deep-tread fixtures settle); the 1.82 m capsule
    needs ~4 cm more headroom in tight fits; `device_geometry.gd` and the W3
    beam mock still assume 1.78 m (owner: devices); W6T graybox materials are
    authored but not capture-verified and `add_cap` is disabled; the W6L
    roughness bake costs **~3.85 s / ~98 MiB per Guildhall load** (sanctioned
    fallback `roughness=high` not taken); guard StateTree data still does not
    drive `guard_ai.gd`.
  - **Not run**: perf matrix, Vulkan captures, `make run` visual pass, full
    editor open, Sonar scan. Not pushed.
- **W7G — export provenance, roughness cache, core bake, Sonar plan**
  (`74a43b8` + wave, 2026-11-24):
  - `make linux-build` writes `build/tat2-linux-x86_64.stamp.json` (HEAD short +
    full, UTC time, Godot version, dirty flag, binary/PCK SHA-256 + bytes). The
    perf wrapper verifies it and **fails closed** on a missing, stale
    (`stamp HEAD != HEAD`) or hash-mismatched stamp, logs
    `PERF_PROVENANCE`/`PERF_PCK`, marks a dirty build or an unverified
    `PERF_BINARY` non-publishable, and `--publishable-only` refuses those runs.
    Measured PCK: 2,574,092,822 B / `642fb055…`; binary 73,519,416 B /
    `d9f79ab8…`; the worktree is dirty by design (private data symlinked), so
    `publishable=0`.
  - `MemoryMax` is derived from RAM at 75 % (2 GiB floor, override
    `PERF_SCOPE_MEMORY_MAX`); RSS sanity is now 1024..262144 MB, ≤ total RAM and
    ≤ the scope. `--rss-check=<MB>` proves the decision without a launch.
    `test_perf_guard.sh` is **78/78**.
  - `scenes/review/**` is excluded from the QA export. **Trap:** Godot's
    `ConfigFile` does not accept `#` comments; an explanatory comment above
    `exclude_filter` silently merged into the key and unset the exclusion with
    no error. Comment removed; `has_section_key("preset.0","exclude_filter")` is
    true; the second export has 0 `res://scenes/review/` lines and only +1.44 MB
    PCK vs the pre-bake export.
  - Roughness keeps **full authored resolution**. The L8 bake is now cached
    process-wide by ORM+range and released when the last live loader leaves; the
    first Guildhall load measured **86 bakes / 73,924,608 px / 4,089 ms /
    98,566,111 B / 46 cache hits**. A two-loader probe confirms sharing, a
    distinct range and teardown re-bake. `probe_leak` is clean (0 leaks) with the
    cache active. `TAT2_ROUGH_BAKE=off` is a documented fallback only.
  - Core bake at this HEAD: `guildhall_core.scn` **203,393,969 B = 194.0 MiB**,
    **52.6 MiB (24.2 %) under** the 256 MiB guard; headless load `VmHWM`
    **782 MB** (`/proc`), `load_ms=387`.
  - Visible editor open: process `VmHWM` **3,934 MB** (within ≤5.6 GB), but
    `nvidia-smi memory.used` is **device-wide**, so the 6,931 MB peak **cannot
    be evaluated against the ≤2.5 GB process threshold** — not a pass. GPU
    82.38 °C / CPU 97 °C recorded (thermal waived); the harness terminated the
    session, so a per-process VRAM measurement and a normal close remain open.
  - Sonar Path A config repaired: `.github` in `sonar.sources`, actions pinned
    by SHA, gate = new-code Reliability A + Security A + duplication ≤3 %;
    `qualitygate.wait` with 600 s timeout. **No scan run**; the gate stays
    unbound until autoscan-off, `SONAR_TOKEN`, "TAT-2 New Code" and
    Previous-version are set manually.
  - Ratchet floors (**base measurements, not merged-tree numbers**):
    compile 110/0, `run_tests` 263/0, M2 11/0, E2E 264/264, coverage_den 12703,
    `measured_on: 74a43b8`. `check_gate_ratchet.py` derives every expectation
    from `gate_ratchet.json` and verifies committed logs under
    `docs/reports/logs/`; missing/stale logs fail with the command to re-run.
    S2/W7E/W7H will measure higher at integration, which raises the floors with
    fresh logs.
  - **Not measurable here:** `make audit` — W7S's uncommitted loot producers
    changed 4 `gen:gameplay` files plus a directory hash; integration
    regenerates and re-stamps at the merged HEAD. Audit floors unchanged.
  - **Not run:** perf matrix (explicitly), Vulkan capture (no rendering change),
    Sonar scan.

- 2026-11-24: **W7H — surface-resolved hearing, swing-door creak, indoor weather
  scope, stair descent** (report
  [`reports/w7h-hearing-descent.md`](reports/w7h-hearing-descent.md)).
  - **Surface resolver** (`src/stealth/surface_resolver.gd`): the old map rule
    (`contract 1 = wood`, everything else `stone`) is gone. A down-ray resolves
    the authored collider per shape (`CollisionShape3D` `ue_mesh` from
    `_add_collider`, explicit `surface_type`/`ue_surface`/`surface` overrides,
    `override_materials`, mesh/material name rules) onto one of the 22 authored
    `DA_LoudnessModifiers` rows, and the same decision feeds the AudioManager
    pool token. Unknown/empty -> stone (authored 1.5), never a crash and never a
    silent 1.0. Matched on the file name first, so UE folder words
    ("/Game/Art/Environment/...") cannot decide a surface.
  - **Hearing matrix**: 22 surfaces x 3 gaits x 3 weather rows = **198 cases**
    assert `radius = min(stim x surface, 25 m x weather)` exactly, heard at the
    radius and silent 0.01 m past it. Silent faces 0.0 (carpet, foliage, ivy,
    grass, dirt), hard 1.5 (15 rows), medium 1.0 (lattice, tile); 3D distance
    with no floor occlusion; astral and knocked-out negative controls.
  - **SEARCH timer refresh**: a repeated stimulus now refreshes the authored
    fan-out window (4 s short / 8 s long) instead of letting the search expire
    mid-investigation. `lockpick` (Picked 3 m) and `lockpick_jammed` (Jammed
    10 m) are split so a jam is the loud outcome.
  - **Swinging doors** emit exactly one authored `OpeningCreak` (5 m) per open
    and per close, with the lock path no longer double-firing (the unlock emits
    only when it does not start a swing).
  - **Indoor weather scope**: `WeatherProfile.is_indoors_at()` (ceiling probe)
    and `sound_carry_multiplier_at()` decide the authored indoors/outdoors side
    per listener, so Old Manor interiors use 1.0 (exterior 0.9) and Jaspering
    interiors 1.0 (exterior 0.8); the Den stays indoor everywhere.
  - **Descent D1 + D5**: the step-down ray casts 0.40 m but accepts only a floor
    <= 0.30 m below the origin; air->floor transitions at or below 0.30 m no
    longer play `jump_land` or the airborne viewmodel (T1-T6: 1 interval,
    0 landing events, grounded; the 0.45 m control stays one real fall).
  - **Residual — walked descents are still not glued**: with D2 default-off a
    0.18-0.30 m walk-off takes 4-12 airborne frames (D1 sees the tread, but the
    destination capsule still grazes the riser behind). The measured D2 opt-in
    (0.06 m destination-query shrink, guarded by `STEP_UP_GUARD_SEC`) reaches
    1-2 air frames with a **0.001 m** shove-back and a full 3-riser stair ascent,
    and stays behind `STEP_DOWN_QUERY_SHRINK_M = 0.0` by decision.
  - **Roof routes are now asserted** (W6L had deferred them): the shipped 45.2°
    hip walks up 3.37 m with no step-up or mantle, the 67.6° module is refused,
    EndA/EndB eave bands sit 3.40 m below the AABB top the old box floated and a
    dropped body falls off the shell, the hip's four faces fall 2.70 m below the
    ridge, and the non-uniform POI instance (scale 0.8 on the slope axis)
    measures 51.1° vs the expected 51.5° and stays walkable.

- **Visual acceptance wave W7V (2026-11-24)** — KF11 skyline, Chameleon Cotter
  wardrobe, live Black Market tool preview, acceptance captures.
  - **KF11 prep (TAT-2 expansion, not shipped art)**: the authored lobby
    sublevels carry no usable skyline in the framed sector, so
    `game/data/expansion/prep_skyline.json` is **new TAT-2 expansion content**
    (`expansion: true`, `source` names the expansion) placing shipped Skybox
    assets: `SM_DistantBuildingC`, `SM_DistantTowerA/B`,
    `SM_SkyboxSmokestacksA`, `SM_Skybox_UrbanTowerB` with their authored
    materials (`M_DistantBuildingC`, `ML/MI_DistantBuidingA`,
    `M_DistantTowerB`, `ML/MI_SkyboxSmokestacks`, `M_DarkGrey`). It is
    decorative (no collision/shadows), excluded from the lobby fog/ambient
    passes and graded as a backlit silhouette. The stage keeps FOV 20
    `KEEP_WIDTH`, roll −14.78°, `midnight_clear_mission_lobby`, the moon at
    screen (0.76, 0.09), and the thief at screen x 0.77 via a 1.26 m dummy
    offset (a camera yaw into the authored city block hid the moon).
  - **Wardrobe**: defaults now resolve to `Head.BowlerA` / `Body.Default` /
    `CallingCard.Default` (not the alphabetic `AltA` Tarantula row); the
    Chameleon renders the authored ThiefCotter body and all 18 Head-row Cotter
    meshes (TopHatA.MonocleA uses the shipped combined `..._TopHatA_MonocleA_BeardA`
    mesh), with `AN_ThiefCotter_WardrobeIdle`. KF03 three-column layout and no
    APPLY unchanged.
  - **Ledger/Black Market**: shared `ToolPreviewStage` drives the Wardrobe tool
    card and a new live `LedgerToolPreview` SubViewport for tool rows; non-tool
    rows keep the authored reward icon. Ledger modal is centred at 1280×720 and
    1920×1080. Catalog rows/prices/gates untouched.
  - **Captures** (1920×1080, serialized Vulkan, sidecars with pose/FOV/preset/
    save/profile/ROIs): `prep_before`/`prep_after`, `prep_720`, `briefing`,
    `den_poster`, `den_west_window` (C1), `ledger_kf07`/`kf08`,
    `wardrobe_kf03`/`kf04`/`chameleon`. No pre-W6L PNG is cited as current.
  - **Deferred**: monochrome slot-icon shader; blurred Ledger/Wardrobe panel
    background; briefing `T_Paper01` tone/creases and the `SPACE` keycap (HUD
    pass; `hud.gd` untouched); C8 Guildhall haze/wet ground and C9 horizon vs
    zenith captures (Guildhall mission staging, not owned here).
  - **Gates**: compile 112/0, W7V 49/0, W6U1 0, W6U2 0, `run_tests` 0,
    E2E 264/264. `make audit` exit 2 on the W7S producer drift +
    missing `vgmstream`; not fixed, not re-stamped.

- 2026-11-26: **P5 UI first slice (W10 lane)** — Light Gem exposure/direction,
  HUD identity/hotbar, pause backdrop, briefing layout, prep prompts and map
  names. Files: `game/src/ui/hud.gd`, `mission_prep_ui.gd`,
  `contract_table_ui.gd`, `game/tests/probe_p5_ui.gd`.
  - **UI3-05 Light Gem**: the uniform blue-violet sphere is replaced by a lit-cap
    model. `lit_amount` sets the cap's projected area (0 = KF17's point
    highlight, 0.5 = KF16's half sphere, 1 = KF24/KF25's full cream sphere) and
    the player's strongest-light direction (`light_sector_dir`, already
    published by `thief_character`) places it in the gem's canvas frame. The
    sphere colours are **sampled from the reference frames** (KF17 concealed
    crown 10,9,53; KF16 exposed 217,200,161; KF25 237,222,195); the frame uses
    the authored `BPUI_UniversalStealthBall.Image_177` violet tint
    (0.082283, 0.109462, 0.686685) in every exposure state. **HARD_LIMIT**: the
    authored `T_stealthball_Array` 21-slice payload (21 = `SizeZ` /
    `NumTexturesInArray`) is not in the extract, so the directional sphere is a
    **PORT_APPROX**; the 21-slice count is recorded as `GEM_AUTHORED_SLICES`.
  - **UI3-01 card/compass**: the card continues to bind the explicit save handle
    or the authored thief title (never the capture machine's Steam persona),
    with the save level. The compass rule is now the measured wide thin line
    with one centre tick and the heading above it (KF02/KF14), not a 100 px
    solid segment.
  - **UI3-02 loot/hotbar**: one visible loot line, the KF14 inline objective
    (`Steal 4,000 in loot value[0/4,000]`, no `❧` sub-line), and the hotbar now
    follows the save loadout: the default slots 1/2/4 are drawn, empty slot 3 is
    omitted (slot 4 keeps keycap `4`), and no ammo/count text is drawn. The
    preserved four-label `∞` contract remains in `slot_count_lbls[3]`.
    Normal contracts keep the footage tracker shape (`Mission: <title>
    [done/total] (MM:SS)` + `✓`/`❧` sub-lines, verified headless for Contract
    2); the loot line shows the goal (`(£) n / £ goal`) whenever
    `loot_goal > 0`. A `[0/4,000]`-style loot-value counter has no authored
    source for set/single-kind contracts (authored loot goals exist only on the
    `*.LootTheRoom` side-mission rows), so none is rendered there.
  - **UI3-05 gem**: the fallback shader now has one amount uniform
    (`lit_amount`); the dead `visibility` twin is removed, so amount and cap
    position cannot disagree under two names. No behaviour change: the authored
    21-slice array path, `GEM_AUTHORED_SLICES = 21` and all P5 gem checks are
    unchanged.
  - **UI5-06 status icons**: both KF28 kinds are registered above the gem
    (jaw-trap left, unconscious-head right, shown simultaneously as in
    footage). The jaw-trap keeps its authored-mesh viewport + near-white ring;
    the unconscious icon is ring + procedural head glyph (orange KF28 arc, no
    authored 2D art recovered — `PORT_DECISION`) with no mesh viewport.
    `set_status_icon` still returns false for unknown kinds. The foyer
    beam/shatter already raise `jaw_trap`; the `unconscious` trigger has no
    authored event in the extraction, so it awaits the S25/S26 mission trigger
    (missions lane) — the HUD rendering half is pinned by probe_p1_ward.
  - **UI1-02 pause**: the KF30 backdrop is a 13-tap screen-texture blur (same
    shader as the briefing) plus the 0.86 dim; the live HUD (including the
    bottom-left MAP/PING hint bar) is hidden while paused, so the bottom-left
    build/difficulty/seed footer no longer overprints a keybind legend.
  - **UI4-04 briefing**: the authored ST_Missions letter is pinned to the KF13
    copy and the HUD wraps it to the 11 reference lines; the shaped block is
    220 px in a 366 px text box (no overflow). The own-salutation path keeps the
    title hidden and the right scrollbar visible.
  - **UI4-03 prep / UI2-04 crank / UI3-06 map names**: prep no longer repeats
    READY/BACK in a hint line (the hidden label is kept for the T05 text
    contract); the centre ring prompt reads `CRANK [LMB]`; the prep mission
    selector and contract list show authored titles/map names (Constables'
    Guildhall / Elway Manor / Thieves' Den), never `Mission.…` or raw map ids.
    The den map-table card now renders the shipped KF10/S03 row order — label,
    value, keycap last (`Difficulty: Novice H`, `Prepare for Mission F`) —
    using the same authored `ST_ThievesDen.CityMap` rows, so no new
    string-audit rows.
  - **UI3-06 string audit**: the standalone hub map label `Thieves' Den` has no
    authored standalone map-name row. The nearest authored rows are actions or
    prose (`Quit to Thieves Den`, `Return to Thief's Den`, `Learn About the
    Thieves' Den`, `Welcome tae your Thief's Den…`) and `ST_ThievesDen.CityMap`
    only authors Guildhall/OldManor. The reference copy is kept and labelled
    `PORT COPY (no authored standalone map-name row; the hub is Thieves' Den)`
    at `contract_table_ui.gd:381` (`_display_name_for`; `hud.gd:4238` order-gated
    twin); the string-audit invented ceiling moves
    111 -> 112 (`Makefile`, `tools/gate_ratchet.json`, `AGENTS.md`). A sorted
    multiset diff of the audit TSV against `--rev 8a3ad62` shows this is the
    only new invented literal (307/307/196/196/111 -> 311/311/199/199/112).
  - **Not measured**: no GPU capture in this lane, so the rendered gem, blur and
    line weights are **not visually scored**; the headless probe measures the
    widget tree, shader parameters, text and geometry only. The live-reference
    120-row score remains pending.

- 2026-11-27: **Phase 2 UI lane (U-1/U-2/U-4)** — authored
  `T_stealthball_Array` extraction + bind, the twelve-screen capture harness and
  the pixel-metrics tool. Files: `tools/tat-extract/Exporter.cs`,
  `tools/parse_stealthball_array.py`, `tools/png_rgba.py`,
  `game/src/ui/hud.gd`, `game/tests/probe_p5_ui.gd`,
  `build/qa/capture_p5_ui.gd`, `build/qa/ui_pixel_stats.py` (+ unit tests),
  `Makefile`, `tools/manifest_audit.py`.
  - **U-4 extractor**: an allowlisted `UTexture2DArray` branch
    (`T_stealthball_Array`) decodes 21 slices through
    `TextureDecoder.DecodeTextureArray` and writes `slice_00..20.png` +
    `manifest.json` beside the array art; the manifest records 256×256,
    `PF_DXT5`, `PackedData=21`, the source mip (1,376,256 bulk bytes) and a
    sha256 per PNG. Other arrays are counted (`textures-array-unlisted`), never
    silently dropped.
  - **U-4 producer**: `tools/parse_stealthball_array.py` measures the alpha disc,
    the lit cap (p10 + 0.5·(p99.9 − p10) luma), its fraction/centroid/angle and
    a front-hemisphere direction per slice, then derives `mapping.kind`
    (`area_ramp` when the cap angles span < 15°, else `directional`). It is a
    registered `NORMALIZERS`/`PRODUCERS` entry (output
    `game/data/generated/ui/stealthball_array.json`); absent/incomplete payloads
    are explicit statuses, never a partial map.
  - **U-4 runtime**: the HUD binds the 21 PNGs as a real `Texture2DArray`
    (`sampler2DArray` + `slice_index`), places it in the same 84 px rect as the
    authored frame (both `ImageSize` 144) and selects a slice from the measured
    table. `gem_path()` reports `authored_array` only when all 21 slices bind;
    otherwise the labelled `PORT_APPROX` shader stays. The native index
    selection is not in the dump, so the selection is `derived-approx`; the
    0.35 angle weight is recorded as `mapping.selection.source=port_decision`.
    Two approximations are documented in `hud.gd`: `filter_linear` without mips
    (the authored array has a single mip, so mips would add data the payload
    lacks) and plain canvas alpha instead of the authored
    `BLEND_TranslucentGreyTransmittance`. Luma is Rec. 709 in the producer and
    pixel scorer, not ITU-R 601.
  - **U-1/U-2 instruments**: `build/qa/capture_p5_ui.gd` captures startscreen,
    Den HUD, wardrobe, ledger (+ market), contract table, prep, briefing, safe
    room, crank, doors, key, pause and the pause backdrop at 1280×720 and
    1920×1080 with state sidecars; `build/qa/ui_pixel_stats.py` measures gem
    lit-area/centroid/angle and ring, compass rule/heading, prompt contrast and
    clipping, pause dim/blur (relative edge energy), briefing line fit and text
    invariants (stdlib decoder + ffmpeg fast path, unit-tested).
  - **Not measured**: no GPU capture and no extractor run in the lane, so the
    rendered gem and every pixel score remain **unverified**; the C# branch was
    checked against the CUE4Parse 1.2.2.202611 metadata and the extractor builds
    cleanly with .NET 10.0.404 (verifier run, 0 errors). `make audit` in the lane fails only on the
    new producer output/infrastructure hashes; the integrator regenerates and
    re-stamps. String audit is unchanged at 311/311/199/199/112 (no new
    invented literals).

## Extraction-ceiling HARD_LIMITs (#32) — 2026-11-29

Consolidated from the #32 read-only RE sweep (Steam appid 3341000, buildid
`25076818`, UE5.5; `pakchunk0-Windows.ucas` 2.6 GB; `extracted/filelist.txt`
22,005 rows = 16,791 TAT + 5,214 Engine; no game launch, no extraction run).
This record is appended at the end so the line numbers cited by
`docs/REFERENCE_BASELINE.md`, `docs/reference/clip_1795033698901/BREAKDOWN.md`
and issue #32 keep resolving. These four items are recorded once here so later
waves stop re-investigating them. **None is pending extraction work**: each is
unrecoverable from the cook or absent from it, and each stays labelled
`HARD_LIMIT` / `PORT_APPROX` until a producer change lands with measured
evidence. No invented values.

| # | HARD_LIMIT | What is absent | Evidence (file:line) |
|---|---|---|---|
| 1 | **Music segments — 3 unnamed keys** | `music=2`, `music_keys=6/9`. The three unresolved keys (`1363461318`, `2658483646`, `4218600605`) have no authored value name; the MusicSwitch decision-tree keys are unbound; there is no `AkTrigger` dump, so the stinger trigger (`547253114`) stays id-only and its segment duration is read from the bank `MusicSegment`. | `tools/parse_audio_control.py:924-925` (no `AkTrigger` dump; trigger id-only), `:1433-1434` (producer warning); `docs/reports/phase3-audio-20261127.md:90-108` (not recoverable); `docs/reports/w11-audio-verification.md:155-160` (`music=2 music_keys=6/9`); this file `:310-318`. |
| 2 | **Bus names — 24 unnamed buses** | 98 state-property rows sit on 24 `AudioBus` nodes; the cook has 91 `AudioBus` objects, **0 named** (the 16 "named" objects are `VERB_*` aux reverb buses, none carrying a state row). State rows reference the buses by id only, so per-node state overrides cannot be reproduced on a named global bus. | `docs/reports/phase3-audio-20261127.md:110-121`; this file `:45,114-120`; gate `AUDIO_CONTROL_SUMMARY: fails=0 checks=135` (`docs/reports/logs/final/test_audio_control.log:190`). |
| 3 | **Emitter joins — Niagara-side parameters** | The Wwise bank-side join is **resolved and validated**, not pending: the k-th non-plugin `IsWemFile` entry equals the k-th RIFF chunk, checked against 4,160 `SoundSfxVoice.InMemoryMediaSize` values (4,155 exact = 99.88%); 5,862/5,868 media entries resolve; the 6 unresolved entries are convolution-reverb IRs in PLUG chunks; 51 `bStreaming` WEMs decode from present chunks. The remaining emitter gap is Niagara-side: emitter material plus spawn/lifetime/colour parameters live in Niagara VM bytecode and cooked material graphs, which need a first-extract project. | `docs/reports/audio-wwise.md:38-93` (order join, 5,862/5,868, 6 IRs), `:122-125` (51 `bStreaming`, residual caveats); this file `:867` (cooked material graphs), `:869-870` (Niagara VM rates). **Do not re-litigate the Wwise order join.** |
| 4 | **Lockpick UMG** | The dial exists with authored arc parameters, but the UMG widget tree (animations, light values) is absent from the extraction, so the circular-lockpick widget art stays a P1 `HARD_LIMIT` / `PORT_APPROX`. This is not a regression. | `docs/FIDELITY_GAPS.md:413-416` (PG-2 note); `game/src/ui/wardrobe_ui.gd:853-854` (standing HARD_LIMIT 5.2 note, no UMG/light values in cooked JSON). |

Exporter scope for reference: the 15-root allow-list is
`tools/tat-extract/Exporter.cs:156` (Gameplay/AI/Missions/Character/Core/
StringTables/Maps/UI/Audio/Art/ThirdParty/Developers/WwiseAudio/
MaterialLibrary/Destructibles); anything outside is a visible
`[tables-filtered]` line (`:159-163`), not a silent hole.

Related 2026-11-29 records: [`reports/route-npc-s19s20-20261129.md`](reports/route-npc-s19s20-20261129.md)
(#27), [`reports/breakables-reconciliation-20261129.md`](reports/breakables-reconciliation-20261129.md)
(#3), [`reports/audit-31-close-20261129.md`](reports/audit-31-close-20261129.md)
(#31), [`reports/canary-44-record-20261129.md`](reports/canary-44-record-20261129.md)
(#44).


## W12 issue burn-down (2026-11-29)

The W12 wave closed 28 of 30 open issues and re-measured the gate set on an idle
host: `FINAL_GATES PASS head=1c13823 gates=63`, `GATE_RATCHET: PASS`
(`measured_on=a0030f6`). Report:
[`reports/w12-issue-burndown-20261129.md`](reports/w12-issue-burndown-20261129.md).

Residuals:
- **#13 Cleanout live reference** is still owner-only; the Staff-mission capture
  is not the official route, and `route_claim=none` remains.
- **Performance matrix** is not run. `perf_guard_contract` proves the wrapper
  refuses when hot; it does not prove sustained FPS, per-process VRAM or thermal
  pass. The host was CPU-saturated/thermally bound during several attempts; the
  final measurement above was made idle.
- **KF27**: the side-on C_55-clear pose is landed (8/9); `glow_falloff` remains
  the authored fake-glow width (material/exposure), `core_neutral` is an
  authored-graph producer item, and the scorer's two emitter terms are
  projections of the pose constant rather than independent measurements.
- **Scene variants**: the seeded override mechanism is landed, but Contract 02
  selects 104 variants with zero overrides (the 70 override-bearing records are
  on Templates/Buildings the loader does not spawn). Quest/Windows/Lights have
  no actor-side index; MajorLoot applies to the 3 spawn markers, not loot
  containers. No content was invented to close this. The variant records'
  `_sceneTraits` (37 files: QuestOnly/Open/On/Difficulty.MasterThief) and
  `_simpleFlags` (39 files: Lights/Vault/Guards/Civilian/Quest/NoMajorLoot/...)
  are now parsed (`traits`/`flags` in `scene_variants.json`) and consumed
  (trait-gated selection, flags as ground-truth presence after overrides;
  `docs/reports/parsing-scene-variant-traits-flags-20261203.md`). The
  Templates/Scenes and Buildings interiors themselves are still not spawned.
- **Spawner component overrides (#262, follow-up to #287)**: the 243
  component-level `TATSpawnerComponent._sceneRequirement` links
  (RequireVariant shape) and the `SpawnType`/`SpawnChancePercent` axes are now
  parsed verbatim onto marker/actor/spawn_element records (237 actors,
  purely additive; 3 double-component quest chest/safe actors counted
  ambiguous, never silently picked). The runtime gates `require_variant`
  after overrides/flags against the selected variant set (unscoped links —
  the 83 OldManor guards on the Templates Example-VaultA default — spawn
  historically and are counted). Shipped-run deltas are measured and small:
  -1 Guildhall guard on non-MasterThief runs (SecondFloorC posting), quest
  civilian/vault-door/major-loot spawners suppressed in quest-less free play;
  quest runs unchanged. `spawn_type`/`spawn_chance` travel ungated (gating
  Disabled now would empty Contract 02's major loot — needs its own lane);
  escape-point gating is deferred (position-only array, no suppression hook).
  Evidence: `docs/reports/parsing-spawner-require-variant-20261203.md`.
  Godot compile + `probe_spawner_require_variant` must pass in CI (lane ran
  red-first producer tests + gdparse/gdlint/gdformat only; the serial
  72-gate baseline held the Godot lock).
- **Supply-chain**: the Oodle runtime report and the full mobile copy were not
  executed (code/documented only). Mobile remains deferred.
- The tracked p0b self-test log retains the engine's absolute GDScript
  backtrace path (the same Low hygiene class as the 247 existing tracked logs);
  the capture manifest itself has zero `/home/` paths.

## Alpha T2/T3 — 2026-11-30

Two lanes (t2-beam `200821d`+`30d2005`, t3-runtime `d5c0d7b`) merged at
`d750d13`; one serial **63-gate** run `FINAL_GATES PASS gates=63` at the
merged head, `make audit` + `make gate-ratchet` PASS. Report:
[`reports/alpha-t2t3-20261130.md`](reports/alpha-t2t3-20261130.md).
Floors raised (E2E 310→**311**, run_tests 334→**335** PASS lines, compile
stays **244**/0); `measured_on` stays `a0030f6` (no re-baseline, only raises).

- **R1 (#70) exact beam predicate:** the beam gate now compares the exact
  full `BEAM_MI_PATH` for `MI_LightBeam_SM` instead of a substring, so
  authored-path variants can no longer false-positive. T2-04-C keeps its
  suffix-negative: the suffix-audit path still returns `StandardMaterial3D`
  while the exact MI keeps the beam shader
  (`PASS: [T2-04-C-suffix]`, e2e `SUMMARY: fails=0 passed=311 total=311`).
- **R2 (#70) producer axis +X→+Z:** the devices producer emitted the beam
  axis on +X while the runtime reads authored column 2 / +Z; the producer
  now emits +Z aligned to the runtime, with the col0→col2 comment corrected.
  `devices_runtime.json` was regenerated and the checker is green
  (`DEVICES_RUNTIME PASS: 58512 checks, 0 failures`, in `audit.log`).
  Known transient during the lane: generated JSON still read +X until the
  regen landed — resolved by the regen itself, no code workaround.
- **R3 (#71) takedown contract:** the 2.4 m takedown reach is an intentional
  combat exception (`BLACKJACK_REACH_M = 2.4` vs shared `INTERACT_RANGE =
  1.75`), pinned by the Phase C boundary matrix (1.74/1.76/2.39/2.41;
  `probe_blackjack_race.log` Phase C). Handoff trap 6 amended so a future
  reunification to 1.75 requires re-measuring the 2.2 m live hold.
- **R4 (#71) roof/collision prose:** the roof A/B + collision write-up now
  separates policy-replay (what the authored data says) from integration
  control (what the loader enforces) — no loader behaviour changed.
- **R5 (#71) missing-DB + run-id barriers:** private-copy proof that a
  missing devices DB fails closed, and that same-second restarts stay
  distinct via the per-process `loot_run_id` token (map-seconds-serial-token;
  the token part landed in Wave-1, the remainder proved here).
- **R6 gates:** 64/64 at merged head `e4cb482` (logs committed in-tree,
  incl. the aabb SKIP control); floors raised to E2E **311**, run_tests **336**,
  compile **244**/0;
  E2E tiers A2 22/22 and P2 17/17 unchanged; `measured_on` stays `a0030f6`.

## #91 Guildhall light-budget voids — HARD_LIMIT (pigeonhole-bound)

**Status: asset-bound HARD_LIMIT, not a regression.** The 160-light desktop
budget (`MobileProfile.DESKTOP_MAX_LIGHTS=160`,
`game/src/core/mobile_profile.gd:14`) cannot give every authored Guildhall
room bubble a light: the 16 m allocation grid holds **189** bubbles but the
generic budget is **159** slots (160 − 1 live RectLight), of which **8** are
forced protected lights, leaving **151** fair slots for **187**
non-protected bubbles. Even a perfect 1-per-bubble fill covers at most
151 + 3 protected cells = **154**, leaving **35** bubbles with zero lights by
construction. Raising the cap is a perf decision (Guildhall already ~37 FPS
at 1080p/high per `docs/reports/w1p-structural-perf-prototype.md`; loader
comment `game/src/core/level_loader.gd:414-416`), never a silent change.

**Measured (headless, no GPU — issue #91 at `bb1fc88`, committed logs agree):**
`tools/godot --headless --path game --script res://tests/probe_render_t07.gd`
reports `authored_records=914 instanced=159 (17.4%)`,
`rooms 16 m: authored=189 fair covered=154 (81.5%) pre-T07 covered=95`,
`rooms 8 m: authored=511 fair covered=155 (30.3%)`,
`POI building: authored=273 fair=44`, `kept: shadows=6 forced=8`,
`p10/p50/p90=15.00/30.00/300.00`, `kept radius>=6m=105`.
Committed-log cross-check:
`TAT-2 light allocation: map=guildhall authored=914 kept=159 budget=159
forced=8 rooms=151/187 cell_m=16.0` and
`TAT-2 gate lights: total=160 (generic=159 rect=1) budget=159 forced=8
hero_shadows=6` (`docs/reports/logs/final/e2e.log`, `measured_on=a0030f6`).

**Per-sublevel fair share (authored → kept; rooms covered):**
`Building_Guildhall_POI` 179→23, `POI_3rdFloor` 94→23,
`Vault_CeremonialChambers` 25→2, `Guildhall_Gameplay` 498→64,
`Guildhall_PeripheryA` 62→23, `Guildhall_LightingNoGameplay` 43→19,
`Guildhall_Geometry` 7→4, `Guildhall_SkyboxGeo` 7→1
(python replica of the loader rule at `dd1f193`; the Godot probe prints the
authoritative per-sublevel table on every run).

**What the player actually sees (video-grounded, 2026-12-02):**
`2026-12-01 23-15-32.mp4` ("Mission: Into the Lion's Den", Guildhall street,
frames `f_0195`/`f_0210`/`f_0225` in `/tmp/opencode/tat2-void-video/frames/`)
shows the void as an all-encompassing dark cloud with gaps, exhibited
primarily at `f_0210` (03:29): dense white-grey blobby masses fill the street
with building/lamp silhouettes punching through between them. Its diffuse form
appears nearby as a uniform brown wash looking up a facade (`f_0195`, 03:14,
crank scene) and a desaturated grey wash at shopfronts (`f_0225`, 03:44,
McDonough's glass). That signature
is volumetric fog rendering too dense/opaque (UltraVolumetrics spline volumes
+ height fog), not unlit light-bubbles: the T07 bubble table is a headless
allocation metric, while the visible cloud is a fog-density/material item.
#309's redistribution (true_dark 19->2) narrows the dark set but cannot thin
the cloud; the remaining work is a fog-volume density/opacity pass against
this footage, scored visually, never by moving the light budget.

**Spill check (python replica, estimator only — the Godot probe now prints
the authoritative `void_16m` table):** of the 35 uncovered 16 m bubbles, 16
have their representative authored position inside a kept light's authored
radius (neighbour spill, not dark); 19 remain outside every kept radius
(median excess +1.0 m, max 299.6 m skybox outlier). The 19 true-dark voids
are the HARD_LIMIT set.

**Why this stays a HARD_LIMIT (all deliberate, none a regression):**
- No global energy rank: the pre-T07 cut evicted 94/189 bubbles
  (`level_loader.gd:419-425`); reintroducing it is forbidden.
- Candle lights stay 0/135 by design (0.35–1.5 m sconce glows; a slot costs
  a room its practical). Candle geometry is emissive.
- `TAT2_IBL=off` and AEM `fixed` 1.15 stay per #26 (IBL ambient 0.001540 vs
  flat 0.16 darkens interiors by design; meter residual 0.000 EV at a 2.14 EV
  scene-anchor gap).
- Protected set unchanged: 6 KF16 gate lights + contract-2 safe-room spot +
  Area6 anchor + 6 hero shadows.
- Authored lens FOV 54.54, INTERACT 1.75 + BLACKJACK 2.4, and the
  `MI_LightBeam` additive exception stand.

**Probe (strengthened, never weakened):** `game/tests/probe_render_t07.gd`
now prints the `void_16m` table (cell, owning sublevel, nearest kept
distance/radius/excess, SPILL/DARK), the `void_16m_summary` and
`void_8m_summary` lines, and pins three #91 assertions: the fair allocation
is optimal (`plan covered == min(cells, keep_target)` — every slot covers a
distinct bubble), the void set is non-empty, and the void table agrees with
the coverage count. Removing this HARD_LIMIT must update this probe and this
section together.

**Remediation (owner decision, fail-closed):** (a) keep this HARD_LIMIT with
the per-sublevel table above; (b) raise the desktop cap only with measured
FPS/VRAM proof (never silently); (c) author a fill (bounce/IBL/second-round
rule change) with a producer + probe change. `route_claim=none`; no GPU
capture in this lane (pixel re-score unverified).

NOTE (PR #309): bubble (0,0,0) (Guildhall_Vault_CeremonialChambers) moved
direct->spill (nearest kept light 16.1 m, radius 24.0 m, excess -7.9 m);
true_dark 19->2; revisit if a slot frees.

## Wave2 Adversarial Audit (2026-12-07, integration `audit/wave2-integration-20261207`)

Fixed and integrated (targeted pre/post suites green; full gates run once pre-PR):
- D1/D6 authored revive 0.3xMax + zero climb stamina burn (`937d9910`).
- D15/D4 civilian sight escalation rows + guard 3-bar alert fan (`ee0387e8`).
- D2/D11/D16 escaped-unsuccessful axis, KO compass POIs, difficulty loot multiplier (`9bebf6af`).
- D3/D8/D9/D10 stash confirm panel, lockpick L0/one-press, clue verbatim preference, pound-free stash toast (`e819f98e`); suites 202-204 scheduled, stale B2/C2 expectations updated to shipped-verbatim values with Rule-3 proof.

Explicitly deferred (parser/visual HIGH findings; do not claim parity):
- Parser: generic GA/GE parser absent (105 abilities hand-copied per-constant); Niagara graphs untranslated (ParameterData names only); AnimNotify payloads name-only (1,734) and BlendSpace/AnimBP unparsed; UMG layouts parsed-not-consumed (225 widgets, 0 runtime consumers); StateTree shadow-only (1/17 emitters live); materials 1,132 params passed through unused; collision convex index_data excluded; eval_curve always-lerp ignoring InterpMode; parser_coverage census only 2/30 producers; StringTables 57 census vs 54 generated unexplained.
- Visual: authored Xbox glyph sheet unused (procedural badges, #338); toast panel reconstruction; endgame gold door banner PORT COPY; 14 untextured exact-white tints; exposure AEM opt-in vs fixed 1.15 default; IBL off default; GI bubble budget substitute (#91 HARD_LIMIT stands); volumetric cone port-authored vs KF074 gradient; smoke warm-rim tint; Niagara billboard collapse (#279); fog port scales; lockpick stand-in hands.
These require producer/runtime work beyond this audit-fix PR and must not be described as shipped parity until implemented with probes.

## Wave3 Visual (2026-12-07, lane `feat/wave3-visual`)

Closed in-lane (targeted suites fail-pre -> post; see commit):
- Xbox pad glyphs now crop the authored sheet regions
  (`S_Controller_Xbox_*` BakedSourceUV into `T_Icon_Controls_XBox`, 12 distinct
  sprites / 14 DT rows) via `InputGlyphs.XBOX_SPRITE_REGIONS`; procedural
  badges remain only as the missing-sheet fallback (PORT_DECISION #338 label
  retained at the definition in `input_glyphs.gd`).
- Endgame door banner: invented PORT COPY removed; banner now shows only the
  routed authored escape name (`ST_EscapeNames` via `_endgame_escape_name`)
  plus the MM:SS countdown. No authored banner row exists (ST_Toasts carries
  only MatchEnd_5m..2m threshold toasts).
- Smoke `warm_rim` neutralized to strength 0 at the neutral body tint
  (KF042 opaque grey-white plume; authored materials are MSM_Unlit);
  alpha ceiling 0.95 unchanged.

Explicitly deferred (do not flip blindly):
- Exposure/IBL defaults unchanged (`TAT2_AEM=fixed` 1.15, `TAT2_IBL=off`).
  AEM model/meter and IBL ambient enablement need serialized GPU capture
  proof of adapted exposure / IBL ambient in the relevant maps; annotated
  DEFERRED at `auto_exposure.mode()` and `cubemap_loader.mode()`. Full-gate
  and GPU-capture verification were not run in this lane.
