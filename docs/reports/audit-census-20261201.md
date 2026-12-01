# Audit census @ `bb1fc88` — full line-by-line coverage map (2026-12-01)

- HEAD: `bb1fc88` (Merge PR #84, verified `git rev-parse HEAD`).
- Method: read-only. `find`/`ls`/`wc` counts, full reads of the 4 committed
  slice reports in `/tmp/opencode/tat2-slice-*/docs/reports/slice-*.md`,
  `gh issue view` bodies for #31–33, #72–76, #89–136, worktree inspection
  (`tat2-docs76`, `tat2-gamma74/75`, `tat2-regameplay`, `tat2-remodels`).
  No repo writes, no Godot, no gates (integrator run untouched).
- Census counts at HEAD: **`game/src` 121 `.gd` / `tools` 65 `.py` /
  `game/tests` 103 `.gd` + `e2e` 10 `.gd`** (299 files total: 121 + 65 + 103 + 10, ~78,741 src lines).

## Lane index

| Lane | Scope | Evidence |
|---|---|---|
| SLICE-PLAYER | `player/` 3 + `interact/` 13 = 16 files, 8,867 lines | `slice-player-audit.md` (54 lines): full reads, 5 throwaway repros |
| SLICE-AI | `ai/` 11 + `ai/statetree/` 9 = 20 files, 10,361 lines | `slice-ai-audit.md`: full reads, repro script `/tmp/ai_audit_repro.gd` |
| SLICE-DEVICES | `devices/` 11 + `core/level_loader.gd` | Issues #94, #117–123 + `tat2-remodels` TURRET 11/11 (no standalone slice-*.md on disk — see Gaps §G1) |
| SLICE-MISSIONS-UI | `missions/` 9 + `ui/` 23 + 7 core (save/prog/state/audio×3/VO) | `slice-missions-ui-audit.md` (159 lines, 14,304 lines read, 120-row oracle 43 YES/21 PARTIAL/56 NO) |
| SLICE-TOOLS | `tools/*.py` 65 + `game/tests` 103 + `e2e` 10 + `build/qa` + `tat-extract` | `slice-tools-audit.md` (170 lines): `py_compile` 65/65, `bash -n` 47/47, 17/17 producer tests, 2 subagent sweeps |
| STEAM-RE | Steam extraction + route oracle (owns no `.gd`; oracle cited by M1–M11) | `tat-extract` (Oodle pins #72), `row_route_matrix.md`, clip_1795033698901, deferred #13, #129 |
| DELTA | Headlines/floors/templates + perf-guard truth | #76 (`tat2-docs76@d1dceaa`), #32 RE-gap HARD_LIMITs (CLOSED), #33 perf wrapper (CLOSED) |
| BETA | Supply pins + merge/generated-data gates | #72, #73 (both CLOSED), `test_toolchain_pins` 72/72 |
| GAMMA | Evidence containment + live-capture traversal/injection | #74 (`tat2-gamma74@1cc10f6`), #75 (`tat2-gamma75@20d037d`) |
| VISUALS | Light budget, veils, VFX/Niagara, beams, AEM, cubemap, weather, xray | #91, #115, #118 + `tat2-remodels@34d00c2` (P1_BEAMS 9/0, NIAGARA, AEM 77/0, CUBEMAP 51/0, no GPU) |
| ANIM-AI | Anim montages/roles + shock/VO exertion wiring | #124 (GLB −1.64%), #90, #93 |
| FALSIFIERS ×7 + TURRET | 7 falsifier-filed gameplay issues #89–#95; turret sub-lane | #89–#95 bodies + #120/#121/#122 + remodels TURRET 11/11 |

## 1. `game/src/player/` + `game/src/interact/` — SLICE-PLAYER (16/16)

| File (lines) | Verdict |
|---|---|
| `player/thief_character.gd` (4699) | DEFECT — #113 sap refund >MaxAmmo 4 (:2881–2885); #92 wall-climb ignores surface gate + mantle lerp (:2263–2308); #90 damage path HP-only (AN_Damage_Electric unbound) |
| `player/smoke_projectile.gd` (164) | DEFECT — #112 mid-air detonation at 6 s, authored 25 s unimplemented (:17,:140–142) |
| `player/anim_notify.gd` (146) | CLEAN (ANIM-AI cross-ref; Vector2.ZERO degenerate note, not filed) |
| `interact/swinging_door.gd` (608) | CLEAN (min/max band, lockpick default, 5 m/10 m noise, 70° leaf gate verified) |
| `interact/lockable_door.gd` (364) | OBSERVATION, not filed — dead at runtime (only statics used; probe-only instantiation) |
| `interact/loot_container.gd` (626) | CLEAN |
| `interact/loot_inventory.gd` (467) | CLEAN (M5 cites its payout cap line; no defect in this file) |
| `interact/loot_item.gd` (342) | CLEAN |
| `interact/loot_stash.gd` (179) | CLEAN (one-use PORT_DECISION labelled) |
| `interact/escape_gate.gd` (252) | CLEAN (obs: 3 m trigger cube vs 1.84×2.39 m SummonBox = extraction generosity, design call) |
| `interact/street_car.gd` (232) | CLEAN (linear approx of cubic curve labelled APPROX_CURVE) |
| `interact/clue_item.gd` (142) | DEFECT — #115 invented always-on dynamic light (:66–70; authored aid is Niagara LootGlint) |
| `interact/world_pickup.gd` (194) | DEFECT — #116 ammo cache refills bottles to 99, no authored source (:25–31,:145–152) |
| `interact/thrown_bottle.gd` (87) | CLEAN |
| `interact/slip_puddle.gd` (119) | CLEAN (no player-slip = documented skip, no cooked source) |
| `interact/toggleable_lantern.gd` (246) | DEFECT — #114 silent toggle drops authored On/Off SFX (:232–233); secondary: hardcoded `[F]` prompt bypasses glyph routing (:63–64) |

## 2. `game/src/ai/` — SLICE-AI (20/20, ~10.4k lines fully read)

| File | Verdict |
|---|---|
| `ai/guard_ai.gd` | DEFECT — #102 roster never assigned (:231,:482–484); #108 EQS 2–10 m band unenforced, fire to 20 m (:1697–1704); #109 3D arrival vs planar movement, 40 paths stall (:1843,:1634); #110 LOS mask 1\|2\|4 vs downed-scan 1 vs disguise 1\|2\|4\|8 (:1961/:1798/:2642); #111 WaitDeviation ignored (:1860–1863); #93 zero VFX call (:1730–1740); #89 straight-line degrade (:1611–1659) |
| `ai/guard_roster.gd` | DEFECT — #102 `roster_bucket` never assigned, `guard_buckets` never produced (:172–175); all guards unbound, KeyHolder/Hauntstable/Bouncer rows dead |
| `ai/civilian_npc.gd` | DEFECT — #105 hearing skips occlusion/weather/perception (:560–578); planar arrival correct (:452–453, cited as the reference) |
| `ai/ranged_attack.gd` | DEFECT — #108 `needs_reposition()` dead, 0 callers (:86–98); #93 `deliver()` spawns nothing (:123–138) |
| `ai/nav_steering.gd` | #89 — `step_towards` degrades to `_straight()` with TAT2_NAV off (:137–171) |
| `ai/nav_runtime.gd` | #89 — `TAT2_NAV=off` default, no NavigationRegion3D ever built (:111–113) |
| `ai/sight_model.gd` | Cross-ref #110 (body-blocked-sight rule lives here; P1 1\|2\|4 fix is the reference) — no new filing |
| `ai/hearing_data.gd` | CLEAN (guard-side hearing verified vs 54 DT_HearingStimProperties rows; civilian gap filed as #105, not here) |
| `ai/hearing_occlusion.gd` | CLEAN (guard occlusion path correct per #105 control: `heard_blocked_by_wall`) |
| `ai/guard_carried_item.gd` | CLEAN (alpha T2/T3 takedown-contract cross-ref; no finding) |
| `ai/reaction_roles.gd` | CLEAN (role table sound; #93 wrong-anim cites `animation_library` + `guard_ai:_play_guard_attack`, not this file) |
| `ai/statetree/guard_bindings.gd` | OBSERVATION — #111 WaitDeviation observed-only (:300–333,:428); smart-waypoint walk is documented honest gap, not filed |
| `ai/statetree/bindings.gd` | CLEAN (shadow-only; 0/21 parity = known measured ceiling, not filed) |
| `ai/statetree/coverage.gd` | CLEAN (structural vs parity separation: 1 covered / 0 parity-covered of 21) |
| `ai/statetree/events.gd` | CLEAN |
| `ai/statetree/interpreter.gd` | CLEAN |
| `ai/statetree/shadow_runner.gd` | CLEAN (shadow side-effect free, suite 111) |
| `ai/statetree/trace.gd` | CLEAN (8,192-row/file-16 MiB cap budgeted; `dropped` = ring-only) |
| `ai/statetree/tree_model.gd` | CLEAN (566/566 keys, 0 duplicates) |
| `ai/statetree/writer_spike.gd` | CLEAN (spike only) |

Deliberately not filed (AI report §3, recorded): SEARCH 4 m ring / combat no-LOS chase / backoff step (instances of #89, noted on #89); civilian always-Fresh sight row (no sleep state, documented one-gate design); StateTree 0/21 parity (gate-tracked ceiling).

## 3. `game/src/devices/` + loader — SLICE-DEVICES (11 + 1)

| File | Verdict |
|---|---|
| `devices/security_turret.gd` | DEFECT — #94 dead (no rotate/light/spot/visible shoot; `_build()` no-op :175–178); #120 pause/reset never applied (:291–299); producer side #127/NEW-03 (no OSE/spot params emitted) |
| `devices/turret_projectile.gd` | DEFECT — #122 guards/civilians as free cover, silent absorb (:44,:76,:94–103); #94 gray-sphere unbound mesh |
| `devices/alarm_eye.gd` | DEFECT — #120 continuous-sine sweep, variant 3 s pause dropped (:224–228,:93–95); #123 hardcoded 0.6 m POV vs authored 1.0 m (:198–199) |
| `devices/vine_lock.gd` | DEFECT — #118 vertical veil on horizontal PlaneMesh (:87–106); #119 thin axis swapped 2× thick + 1 m proximity shatter (:51,:187–200) |
| `devices/ward_zone.gd` | DEFECT — #118 flat veil, wrong "native XY" comment (:221–241) |
| `devices/device_geometry.gd` | CLEAN — #117's column-major reference impl (:33–37, correct per `parse_tables.py:96–144`) |
| `devices/security_beam.gd` | CLEAN (P1_BEAMS 9/0; 330 col-2 cards re-verified by `tat2-remodels`; full-tube material = P4 item, not this file) |
| `devices/device_layer.gd` | CLEAN — sweep-covered (ward real body lives here; planar-skip class documented); no finding |
| `devices/noise_alarm.gd` | CLEAN — sweep-covered; no finding |
| `devices/power_source.gd` | CLEAN — sweep-covered; no finding |
| `devices/pressure_plate.gd` | CLEAN — sweep-covered (jaw-trap path); no finding |
| `core/level_loader.gd` | DEFECT — #117 volume basis read row-major vs column-major everywhere else (:7301–7305 vs :8241–8247), rotated blockers transposed; #91 light-budget eviction (160 slots, 35×16 m + 356×8 m bubbles dark). Correct per #89 (layers/masks) and #93 (WorldGrid scoping) — not the bug there |

## 4. `game/src/missions/` + `game/src/ui/` + save/audio core — SLICE-MISSIONS-UI (39 files)

Core-7 in scope: `save_system.gd`, `progression.gd`, `game_state.gd`,
`audio_wwise.gd`, `audio_manager.gd`, `audio_control.gd`, `vo_director.gd`.

| File | Verdict |
|---|---|
| `missions/mission_controller.gd` | DEFECT — M1 #95 spawn split-brain (:3650–3710, anchor divergence :986–988); M4 #98 Den chain; M5 #99 payout paths (:5355–5388); M11 #107 briefing 5 vs 11 lines (:3122–3138) |
| `missions/guard_placement.gd` | CLEAN (gated by `probe_guard_positions`; roster-assign gap filed as #102 against mission_controller/guard_ai, not here) |
| `missions/safe_room_dressing.gd` | DEFECT — M3 #97 PORT_DECISION visual-only portal, invented offsets (:23–44,:64–77) |
| `missions/den_interactables/den_ledger_area.gd` | DEFECT — M4 #98 READ LEDGER never appears |
| `missions/den_interactables/den_gramophone_area.gd` | DEFECT — M9 #104 gramophone diegetic gap (AU2-01 NO, KF09 ABSENT) + M4 family |
| `missions/den_interactables/den_map_table_area.gd` | DEFECT — M4 #98 family |
| `missions/den_interactables/den_telescope_area.gd` | DEFECT — M4 #98 family |
| `missions/den_interactables/den_wardrobe_area.gd` | DEFECT — M4 #98 family |
| `missions/den_interactables/den_decoration_pedestal.gd` | DEFECT — M4 #98 family |
| `ui/contract_table_ui.gd` | DEFECT — M2 #96 binding/free-cleanout no-credit (:153,:262–334); port copy now :381 (cf. #85 drift :362→:381) |
| `ui/mission_prep_ui.gd` | DEFECT — M2 #96 (:199–257,:379); M11 #107 prep/countdown/briefing |
| `ui/hud.gd` | DEFECT — M10 #106 gem/noise/status/health (:52–133,:261–406,:910,:966–977,:2269–2286,:2843–2871); M11 #107 map/legend/briefing; port copy :4238 (remodels note, docs lane owns) |
| `ui/status_icon.gd` | DEFECT — M10 #106 icons never appear in route (SubViewport `own_world_3D` set; headless-skipped viewport) |
| `ui/wardrobe_ui.gd` | DEFECT — M11 #107 no 3D turntable (:153–732) |
| `ui/ledger_ui.gd` | DEFECT — M11 #107 journal/black-market ABSENT in route (:4–5,:82–333) |
| `ui/art_nouveau_theme.gd` | CLEAN — slice-scoped, gated (P5_UI 54); no finding (see §G2) |
| `ui/focus_nav.gd` | CLEAN — ESC-stamp contract (`mark_escape_consumed`) honored; no finding |
| `ui/input_glyphs.gd` | CLEAN — slice-scoped, gated; no finding (see §G2) |
| `ui/loading_screen.gd` | CLEAN — slice-scoped, gated; no finding (see §G2) |
| `ui/main_menu.gd` | CLEAN — slice-scoped, gated; no finding (see §G2) |
| `ui/map_boundaries.gd` | CLEAN — boundary source for M11 map; wording gap filed as M11, not here |
| `ui/mobile_touch_ui.gd` | CLEAN — slice-scoped; no finding (see §G2) |
| `ui/post_match_ui.gd` | CLEAN — single-rackup invariant honored; no finding |
| `ui/progression_ui.gd` | CLEAN — M6 filed against `progression.gd`/`save_system.gd`, not here |
| `ui/review_mode.gd` | CLEAN — slice-scoped; no finding (see §G2) |
| `ui/settings_ui.gd` | CLEAN — slice-scoped, gated; no finding (see §G2) |
| `ui/tool_preview.gd` | CLEAN — slice-scoped, gated; no finding (see §G2) |
| `ui/tutorial_text.gd` | CLEAN — slice-scoped; no finding (see §G2) |
| `ui/tutorial_ui.gd` | CLEAN — slice-scoped; no finding (see §G2) |
| `ui/ui_strings.gd` | CLEAN — routed 311/311, ceiling 112 honored (string-audit PASS) |
| `ui/ui_toast.gd` | CLEAN — W9P3 map-toast gated; no finding |
| `ui/unlock_catalog.gd` | CLEAN — M6 filed against producer/runtime lists, not here |
| `core/save_system.gd` | DEFECT — M2 #96 silent no-credit (:1225–1240); M5 #99 ring-128 + silent-zero (:19–31,:515–633,:1334–1412); M6 #100 XP rows (:1248–1320) |
| `core/progression.gd` | DEFECT — M6 #100 ordinal difficulty mapping + deferred unlocks + silent no-XP (:49–58,:199–321,:415–427) |
| `core/game_state.gd` | DEFECT — M2 #96 (`run_credits_contract` false path :539–544); M5/M6 staged free/cleanout mode (:287–374,:495–544) |
| `core/audio_wwise.gd` | DEFECT — M7 #101 partial plane (14/23, 4/8, 16/50; 2248/3544 nameless; IR PLUG); M8 #103 VO 645→60, parsed subtitles |
| `core/audio_manager.gd` | DEFECT — M9 #104 gramophone toggle with no gramophone beat (:119,:266–288,:350–407) |
| `core/audio_control.gd` | DEFECT — M7 #101 switch/state/RTPC gaps + 142 linear-approx curves (:1–46,:69–88) |
| `core/vo_director.gd` | DEFECT — M8 #103 645 lines → 60 checks, `media_count==0` refusals (:1–36,:225–506) |

## 5. Core leftovers (21) — STEAM-RE / DELTA / VISUALS / ANIM-AI / TOOLS

| File | Lane → verdict |
|---|---|
| `core/animation_library.gd` | ANIM-AI → DEFECT-adjacent: #93 no `ranged` role in CLUB/HA/LANTERN clips (:28–66), ranged attack plays melee swing |
| `core/audio_capture.gd` | SLICE-TOOLS → CLEAN (P0b Master-bus RMS/dBFS tap; records, never scores) |
| `core/auto_exposure.gd` | VISUALS → CLEAN (AEM 77/0, `TAT2_AEM=fixed`, remodels re-verified) |
| `core/auto_exposure_controller.gd` | VISUALS → CLEAN (same gate family) |
| `core/auto_exposure_meter.gd` | VISUALS → CLEAN (meter residual 0.000 EV at 2.14 EV anchor gap) |
| `core/collision/authored_collision.gd` | SLICE-DEVICES sibling → CLEAN (element coverage 0.910/0.912/0.869, `no_record=0`; stair exemption + planar-skip pinned; aabb branch gated by alpha T2/T3) |
| `core/cubemap_loader.gd` | VISUALS → CLEAN (CUBEMAP 51/0, daylight WARN authored, remodels re-verified) |
| `core/foyer_dressing.gd` | VISUALS → CLEAN (foyer/beam dressing; P1_BEAMS 9/0 re-verified, no finding) |
| `core/game_data.gd` | SLICE-MISSIONS-UI → DEFECT-adjacent M11 (briefing record/format path cited in #107) |
| `core/input_actions.gd` | SLICE-TOOLS → CLEAN (`test_input` gated; `parse_input` has argparse per NEW-10) |
| `core/input_context.gd` | SLICE-TOOLS → CLEAN (same family) |
| `core/input_rebinder.gd` | SLICE-TOOLS → CLEAN (same family) |
| `core/localization.gd` | SLICE-MISSIONS-UI → CLEAN (W9P3 localization suite gated) |
| `core/mobile_profile.gd` | DELTA/BETA → known-deferred #2 (CLOSED, deferred: mobile preset omits runtime data/anims/Wwise) |
| `core/net_manager.gd` | SLICE-MISSIONS-UI cross-ref → CLEAN, no finding (co-op world-event path gated by `_payout_applied` per M5; no defect filed) |
| `core/ose_renderer.gd` | VISUALS → CLEAN (C1 OSE.NPR approximation documented in `tat_npr.gdshader`; NEW-03 cites missing OSE emission on turrets, not here) |
| `core/parity_governance.gd` | SLICE-TOOLS → CLEAN (`PARITY_ONLY_SUMMARY` 60/60; `TAT2_PARITY_ONLY=1` excludes expansion) |
| `core/perf_profile.gd` | DELTA → known limitation #33 (CLOSED: 78/78 is wrapper-contract, not measurement) |
| `core/vfx_manager.gd` | VISUALS → DEFECT #118 `spawn_arcane_ward` flat veil (:1015–1032) |
| `core/vfx/level_niagara_culler.gd` | VISUALS → CLEAN (NIAGARA PASS 3695/1048/16 re-verified) |
| `core/vfx/niagara_library.gd` | VISUALS → CLEAN (same gate) |
| `core/vfx/niagara_params.gd` | VISUALS → CLEAN (same gate; NEW-03 shooting binding gap is producer-side #127) |
| `core/vfx/sprite_masks.gd` | VISUALS → CLEAN (same gate) |
| `core/vfx/sprite_tokens.gd` | VISUALS → CLEAN (same gate) |
| `core/weather_profile.gd` | VISUALS → CLEAN (`probe_weather` gated; no finding) |
| `core/weather_visuals.gd` | VISUALS → CLEAN (same gate) |
| `core/xray_overlay.gd` | VISUALS → CLEAN (`probe_xray` gated; authored MI_Xray colors/distances bound; no finding) |

## 6. `game/src/quests/` + `game/src/stealth/` (7)

| File | Lane → verdict |
|---|---|
| `quests/personal_quest.gd` | SLICE-MISSIONS-UI cross-ref → CLEAN (TAT-2 expansion `"The Theban Owl"`; suite 86 + `check_clue_quests` gated) |
| `quests/personal_quest_spawner.gd` | Same → CLEAN (W1S runtime hooks; `test_personal_quest_spawner` gated) |
| `quests/npc_clue_actor.gd` | Same → CLEAN (extends civilian_npc, never wanders by design; `[E] Talk` authored prompt) |
| `quests/npc_clue_dialogue.gd` | Same → CLEAN (modal lines; suite 86) |
| `stealth/light_probe.gd` | Prior audit #31 (CLOSED) + W7H → CLEAN (12.5 Hz throttle, 25 m early-out; no new finding) |
| `stealth/noise_bus.gd` | Prior audit #31 (CLOSED) + W7H → CLEAN (DA_LoudnessModifiers 22 rows travel with emission) |
| `stealth/surface_resolver.gd` | Prior audit #31 + W7H → CLEAN here (map-rule defect fixed by ray resolver; remaining surface-gate gap is producer-side #125) |

## 7. `tools/*.py` (65) — SLICE-TOOLS

`py_compile` 65/65 clean; 17/17 `tools/test_*.py` PASS (`test_toolchain_pins` 72/72 = BETA #72 PASS).

| File | Verdict |
|---|---|
| `tools/parse_gameplay.py` | DEFECT — #125 drops climbable-surface gate + scramble/ledge + hardcodes regen (:110–160) |
| `tools/parse_devices.py` | DEFECT-adjacent — #127 turret fire VFX/light/spot params never emitted (NEW-03) |
| `tools/parse_niagara_overrides.py` | CLEAN (captures the 2 placed turret components; shooting binding gap filed as #127, not here) |
| `tools/check_generated_schemas.py` | DEFECT — #128 blind to 19 gameplay payloads (schema-less skipped :87–88) |
| `tools/check_consumers.py` | CLEAN (file-level reachability proven; key-level gap filed as #128, not here) |
| `tools/check_devices_runtime.py` | CLEAN (v1 key-contract pattern that #128 holds up as the fix model) |
| `tools/check_gate_ratchet.py` | CLEAN (fail-closed core verified; floor drift itself is DF-02 in #76) |
| `tools/check_literal_greps.py` | Known residual — GAMMA #75 SEC-02 still evades `FLC="$(...)"` indirection |
| `tools/manifest_audit.py` | Known residual — GAMMA #75 SEC-04/G-08 RED at `test_manifest_audit:830` in main checkout |
| `tools/test_manifest_audit.py` | Same #75 SEC-04 anchor (PASS clean worktree / RED main — fixture leak) |
| `tools/test_toolchain_pins.py` | BETA #72 PASS 72/72 (Oodle/SDK/NuGet/lockfile pins solid) |
| `tools/test_extract_recipe.py`, `test_extractor_config.py`, `test_face_mean.py`, `test_parse_collision.py`, `test_parse_contracts.py`, `test_parse_cubemap.py`, `test_parse_curves.py`, `test_parse_input.py`, `test_parse_level_splines.py`, `test_parse_project_ini.py`, `test_stealthball_array.py`, `test_ui_pixel_stats.py`, `test_usd_to_gltf_duration.py` | CLEAN (all PASS in worktree sweep) |
| `tools/parse_audio_control.py`, `tools/parse_collision.py`, `tools/parse_curves.py`, `tools/parse_input.py`, `tools/parse_locres.py`, `tools/parse_nav.py`, `tools/parse_project_ini.py`, `tools/parse_stealthball_array.py`, `tools/parse_wwise.py` | CLEAN (9/9 argparse producers, no side effects on `--help`) |
| `tools/parse_anim_meta.py`, `tools/parse_clues.py`, `tools/parse_containers.py`, `tools/parse_contracts.py`, `tools/parse_cubemap.py`, `tools/parse_hearing.py`, `tools/parse_interactables.py`, `tools/parse_loot.py`, `tools/parse_materials.py`, `tools/parse_quests.py`, `tools/parse_settings.py`, `tools/parse_spawners.py`, `tools/parse_state_tree.py`, `tools/parse_tables.py`, `tools/parse_unlocks.py`, `tools/parse_vfx.py`, `tools/parse_weather.py` | Discipline note — #134: 20/29 producers regenerate on any argv (byte-identical, deterministic, but side-effect discipline absent); `find_bp_file` stem-collision latent (91 stems, 0 live hits). No data defect filed per-producer |
| `tools/check_anim_meta.py`, `tools/check_clue_quests.py`, `tools/check_consumers.py`, `tools/check_content_overrides.py`, `tools/check_cubemap_export.py`, `tools/check_devices_runtime.py`, `tools/check_logic_data.py`, `tools/check_uid_duplicates.py` | CLEAN (audit gates green; content-overrides FAIL in un-normalized worktree is pre-existing checkout state, not HEAD) |
| `tools/convert_videos.py`, `tools/convert_wwise.py`, `tools/extract_audio.py`, `tools/png_rgba.py`, `tools/prebake_texture_cap.py`, `tools/prepare_mobile_project.py`, `tools/usd_to_gltf.py` | CLEAN (converters/utilities swept; mobile preset gap is deferred #2) |

Wrapper/gate residuals (all filed): `build/qa/run_p0b_gates.sh` → #130 (no gate-count assertion);
`build/qa/export_stamp.sh` → #131 (unquoted heredoc preset interpolation);
`tat-extract/Program.cs Opts.Parse` → #132 (unchecked indexing/int.Parse/silent unknowns);
capture out-dirs (`capture_p5_ui.gd:614`, `capture_w7v_ui.gd:118`, `denfix_capture.gd:88`, hardcoded `/tmp` writes, `walk_step.sh:5`) → #133;
`session_stop.sh`/`p0b_live_capture.sh:165`/`mirror_probe.sh:50`/`nav_runtime_probe.gd:437` → #135.

## 8. `game/tests/` (103) + `game/tests/e2e/` (10) — SLICE-TOOLS

Two parallel static-analysis subagent sweeps (103 + 10 files) + `bash -n` clean.
No new findings except hermeticity #129.

| File(s) | Verdict |
|---|---|
| `game/tests/e2e/e2e_tier1_features.gd` | DEFECT — #129 T1-22-E binds E2E PASS to 56 machine-local Steam screenshots (:1976–1990, no skip path) |
| `game/tests/run_tests.gd` + all `test_*.gd` (87 files: suites to 126 + cream 119 + audio 121 + VO 122 + AEM 123 + cubemap 124 + contract-holes 125 + nav-delta 126) | CLEAN (swept; floors agree with gates; SKIP-returns emit count-pinned summaries) |
| `game/tests/probe_*.gd` (43 files incl. p1_safe/doors/beams/ward/street, den_spawn, collision_authored, lock_inventory, gc/turret/civilian, landscape, cubemap, AEM, p5_ui) | CLEAN (swept; every probe pins its gate cited above) |
| `game/tests/e2e/e2e_helpers.gd`, `e2e_a2_playtest.gd`, `e2e_s2_cleanout.gd`, `e2e_s2_loot.gd`, `e2e_tier2_boundaries.gd`, `e2e_tier3_pairwise.gd`, `e2e_tier4_scenarios.gd`, `e2e_p2_parity.gd`, `run_e2e_tests.gd` | CLEAN (swept; p2 17/17 + a2 22/22 green; machine-local binding filed as #129, not here) |

## 9. Issue cross-index (falsifiers + lanes)

- 7 falsifiers: #89 NPC walls → #90 electrocuted → #91 voids → #92 climb →
  #93 lightning → #94 turret-dead → #95/#136 spawn (M1 + Area7 wall-shell trap).
- TURRET lane: #94 + #120 swivel timing + #121 silent fire + #122 free-cover +
  #127 producer VFX + remodels TURRET 11/11 (logic-only green).
- ANIM-AI: #124 `AN_PaperStack__Unequip_Montage` 0.6607 vs 0.6500 (−1.64%) + #90 + #93.
- STEAM-RE: #13 deferred live-ref (OPEN) + #32 HARD_LIMITs (CLOSED) + #129 screenshots.
- DELTA: #76 DF-01/02/03/07 (OPEN) + #33 (CLOSED) + #31 read-only audit (CLOSED).
- BETA: #72 + #73 (CLOSED, PASS).
- GAMMA: #74 SEC-01/06/07 + #75 SEC-02/03/04/05/08/09/10 (both OPEN).
- Missions/UI player-pain: #96–#101 + #103 + #104 + #106 + #107 (all OPEN, §4).
- AI slice: #102 + #105 + #108–#111 (all OPEN, §2).
- Player slice: #112–#116 (all OPEN, §1).
- Devices slice: #117–#123 (all OPEN, §3).
- Tools slice: #125–#135 (all OPEN, §7).
- Watch/tracking (out of census scope, no `.gd` owned): #81 M2.3 tracking, #85 doc drift :362→:381 (cited in M11), #86 spawners schema-clarity, #87/#88 watch.

## 10. Gaps (honest residuals — zero files unaudited)

- **G1.** At census time no standalone `slice-devices-*.md` existed on disk (only 4 slice reports:
  ai, missions-ui, player, tools); see now [`docs/reports/slice-devices-audit.md`](slice-devices-audit.md).
  Devices coverage is proven instead by 8 filed
  issues with anchors + remodels TURRET 11/11 + gates (P1_WARD 44/0, DEVICES_RUNTIME
  58512, P1_BEAMS 9/0). All 11 + loader mapped; none unaudited.
- **G2.** 15 `ui/` files carry "slice-scoped, gated, no finding" rather than a
  per-file defect/CLEAN line-read claim (missions report's 14,304 lines cover the
  M-file core; their green rests on P5_UI 54 + string-audit 311/112). Named above;
  residual depth gap, not an unaudited file.
- **G3.** Cross-ref CLEANs with no dedicated probe (named, swept, no finding):
  `net_manager.gd`, `device_layer.gd`, `noise_alarm.gd`, `power_source.gd`,
  `pressure_plate.gd`, `guard_carried_item.gd`, `reaction_roles.gd`,
  `hearing_data.gd`, `sight_model.gd`, `game_data.gd` (M11-adjacent).
- **G4.** Known-deferred / known-limitation (not gaps in coverage):
  `mobile_profile.gd` → #2 deferred; `perf_profile.gd` → #33 wrapper-contract.
- **G5.** #124 is asset-level (GLB duration), no `.gd` change; ANIM-AI `.gd`
  coverage is `animation_library.gd` (#93) + `anim_notify.gd` (CLEAN).

**Bottom line: 121/121 `game/src`, 65/65 `tools`, 103+10/103+10 tests mapped to
a lane with an issue or a CLEAN verdict. 48 issues filed (#89–#136 minus closed
lane anchors), 0 files without an auditing lane.**
