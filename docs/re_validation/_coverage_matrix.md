# RE-validation coverage matrix (machine-checked)

Depth-1 coverage-matrix builder. Read-only: no `make`, Godot, gate, or production edit was run. Sole write target: this file. All paths repo-relative.

## Method (rerunnable)

```bash
# production census + ticket parse + finding map (python3, deterministic; see commands quoted in §5)
python3 - <<'PY'   # globs game/src/**/*.gd + tools/*.py + tools/tat-extract/*.cs; parses RE ticket-start lines
                  # ^\s*(-\s*)?`?(PAR-|\d\d-)\d+`?\s*(\||—|-) over docs/re_validation/0[1-8]*.md;
                  # file cited iff full repo path OR basename occurs in a ticket block (heading/--- terminates block)
                  # finding row = table row under a `| Location…` header, or paragraph row `path | TAG | P0..P3` (PR-01/PR-06 style)
                  # row mapped iff a ticket scores >=3: exact `auditfile:line` cite (10) / `(audit …Fxx)` cite (8) / shared cited path (3) / shared `CONST` (2 each, cap 6); score 1-2 = WEAK, 0 = UNMAPPED
PY
```

Definitions: **CITED-full** = ticket block contains the full repo-relative path. **CITED-base** = basename only (short cite, e.g. `hud.gd:…` inside a ticket whose lead path is full). **ABSENT+REASON** = no ticket cites the file, but a one-line reason names the owning ticket(s)/lane — counted accounted-for, listed in §1 with the reason. **GAP** = absent with no owning ticket (substantive behaviour/constants with no RE try) — collected in §4. **WEAK finding** = only basename/constant overlap (score 1–2), collected in §3b. **UNMAPPED finding** = score 0, collected in §3c.

Known parser limits, disclosed up front: (a) RE-08 tickets cite native symbols/addresses, not file paths, so 08-coverage of `swinging_door.gd`/`security_turret.gd`/`thief_character.gd`/`shadow_runner.gd` etc. registers only where the ticket prose names the `.gd` (it usually does). (b) Finding-row mapping is location+constant overlap, not semantic equivalence: a MAPPED row shares a cited path or constant with the ticket; it does not prove the ticket adjudicates that exact finding (spot-checks in §3 notes say where this bites). (c) LBL follow-up passes append rows without dedupe (LBL-04 INDEX says 103 rows; live parse finds 174 field rows incl. verified-correct `— (verified)` rows and completion/residue passes) — totals here count live rows, not INDEX prose. PR INDEX counts cross-check exactly for table files (PR-02 93, PR-03 42, PR-04 59 rows — see §5).

**Totals: files 233 = CITED-full 111 + CITED-base 17 + ABSENT-reason 57 + GAP 48; findings 1375 = MAPPED 1101 + WEAK 42 + UNMAPPED 232.** (Details §5.) Tickets parsed: 584 (PAR 39 + 02:109 + 03:56 + 04:79 + 05:63 + 06:125 + 07:83 + 08:30 = 584, matching `docs/re_validation/INDEX.md` domain counts.)

## 1. Production-file coverage (233 files)

Verdict column: `CITED` (≥1 ticket; `full`/`base` shows the match kind), `ABSENT+REASON` (reason names owning ticket/lane), `GAP` (see §4). Ticket lists are capped at 8 ids with `+N` overflow; full lists are reproducible by the §5 commands.

| # | File | Verdict | RE tickets citing it | Reason (absent only) |
|---:|---|---|---|---|
| 1 | `game/src/ai/civilian_npc.gd` | CITED (full) | 06-90,06-91 |  |
| 2 | `game/src/ai/guard_ai.gd` | CITED (full) | 06-08,06-10,06-11,06-14,06-24,06-25,06-26,06-28 +13 |  |
| 3 | `game/src/ai/guard_carried_item.gd` | ABSENT+REASON | — | 28L pickpocket proxy; behaviour owned by RE 05 fairy/pickpocket tickets (05-37..05-39) via guard_ai seam |
| 4 | `game/src/ai/guard_roster.gd` | CITED (full) | 06-41 |  |
| 5 | `game/src/ai/hearing_data.gd` | CITED (full) | 05-61,06-15,06-44,06-61,06-62 |  |
| 6 | `game/src/ai/hearing_occlusion.gd` | CITED (full) | 06-53,06-54,06-55,06-56 |  |
| 7 | `game/src/ai/nav_runtime.gd` | CITED (full) | 06-92,07-08 |  |
| 8 | `game/src/ai/nav_steering.gd` | CITED (base) | 06-92 |  |
| 9 | `game/src/ai/ranged_attack.gd` | CITED (full) | 06-34,06-35,06-36,06-37 |  |
| 10 | `game/src/ai/reaction_roles.gd` | CITED (full) | 06-01,06-02,06-03,06-04,06-05,06-06,06-07,06-08 +7 |  |
| 11 | `game/src/ai/sight_model.gd` | CITED (full) | 06-23 |  |
| 12 | `game/src/ai/statetree/bindings.gd` | CITED (base) | 06-76 |  |
| 13 | `game/src/ai/statetree/coverage.gd` | CITED (full) | 06-78 |  |
| 14 | `game/src/ai/statetree/events.gd` | CITED (full) | 06-79 |  |
| 15 | `game/src/ai/statetree/guard_bindings.gd` | CITED (base) | 06-76 |  |
| 16 | `game/src/ai/statetree/interpreter.gd` | GAP | — | 1136L interpreter with PR-06 findings (L194,196,198); RE 06-75..06-80 cite shadow_runner/coverage, never interpreter |
| 17 | `game/src/ai/statetree/shadow_runner.gd` | CITED (full) | 06-75,06-76,06-77,06-80 |  |
| 18 | `game/src/ai/statetree/trace.gd` | GAP | — | 217L trace (PR-06:210, LBL-06:162); no RE ticket |
| 19 | `game/src/ai/statetree/tree_model.gd` | GAP | — | 969L tree model (PR-06:198,200,216); RE 06-78 cites coverage.gd only — model semantics unvalidated |
| 20 | `game/src/ai/statetree/writer_spike.gd` | CITED (base) | 06-77 |  |
| 21 | `game/src/core/animation_library.gd` | GAP | — | 1207L GuardAnimationLibrary (LBL-05:55-56 findings); RE 05 covers thief/fairy anims, never this library |
| 22 | `game/src/core/audio_capture.gd` | GAP | — | 411L capture tap has 0 code refs (grep stem=0) and only LBL-04:417 citation; no RE ticket — dead/QA instrument unvalidated |
| 23 | `game/src/core/audio_control.gd` | GAP | — | 1114L Wwise control plane (LBL-04:418-419 findings); RE 01-22 covers producer synth deletion only, consumer unvalidated |
| 24 | `game/src/core/audio_manager.gd` | CITED (base) | 03-46,05-63,06-113 |  |
| 25 | `game/src/core/audio_wwise.gd` | CITED (full) | PAR-31 |  |
| 26 | `game/src/core/auto_exposure.gd` | CITED (base) | 04-55 |  |
| 27 | `game/src/core/auto_exposure_controller.gd` | GAP | — | 169L meter-mode adapter (LBL-04:438 OK-verified, no RE ticket); 04-55 covers WP exposure only |
| 28 | `game/src/core/auto_exposure_meter.gd` | GAP | — | 264L GPU meter (LBL-04:439); headless-unverifiable, no RE ticket |
| 29 | `game/src/core/collision/authored_collision.gd` | GAP | — | 835L AggGeom shapes (LBL-04:104-105, PR-04 F38-F44 via loader); RE 04 collider tickets cite level_loader, never this file |
| 30 | `game/src/core/cubemap_loader.gd` | CITED (base) | 04-57 |  |
| 31 | `game/src/core/foyer_dressing.gd` | GAP | — | 310L dressing repair (invented placements/material_override, LBL-04:100-101) has no RE ticket |
| 32 | `game/src/core/game_data.gd` | CITED (full) | 06-57 |  |
| 33 | `game/src/core/game_state.gd` | CITED (full) | 03-41,03-42,07-13,07-21,07-41,07-42 |  |
| 34 | `game/src/core/input_actions.gd` | GAP | — | 1147L Enhanced-Input table (LBL-05:172); RE 02 glyph tickets cite sheet, never this builder |
| 35 | `game/src/core/input_context.gd` | GAP | — | 379L InputContext autoload; no RE ticket (input claims ride glyph/settings tickets) |
| 36 | `game/src/core/input_rebinder.gd` | ABSENT+REASON | — | rebind+save glue; RE 02 input/glyph tickets (02-01.., glyph lanes) own input-binding claims; no audit finding names file |
| 37 | `game/src/core/level_loader.gd` | CITED (full) | 03-02,03-28,04-28,04-38,04-39,04-40,04-41,04-42 +13 |  |
| 38 | `game/src/core/localization.gd` | CITED (full) | 02-70,02-105 |  |
| 39 | `game/src/core/mobile_profile.gd` | CITED (full) | 04-29 |  |
| 40 | `game/src/core/net_manager.gd` | CITED (full) | 02-13,02-17 |  |
| 41 | `game/src/core/ose_renderer.gd` | ABSENT+REASON | — | screen-space NPR renderer; RE 04 shader tickets (04-67..04-76 Niagara/shader stack) own shader claims; no audit finding names file |
| 42 | `game/src/core/parity_governance.gd` | ABSENT+REASON | — | parity-only record gate; RE 07-65.. and LBL-07 personal_quest row own EXPANSION gating; appendix inventory inventories file |
| 43 | `game/src/core/perf_profile.gd` | ABSENT+REASON | — | QA perf-profile parser; RE/PR-08 gate tickets own perf-gate claims (04-29 mobile/performance seam) |
| 44 | `game/src/core/progression.gd` | CITED (full) | 02-10 |  |
| 45 | `game/src/core/save_system.gd` | CITED (full) | 07-43 |  |
| 46 | `game/src/core/vfx/level_niagara_culler.gd` | CITED (full) | 04-77 |  |
| 47 | `game/src/core/vfx/niagara_library.gd` | CITED (full) | 04-69,04-78 |  |
| 48 | `game/src/core/vfx/niagara_params.gd` | CITED (full) | 04-72 |  |
| 49 | `game/src/core/vfx/sprite_masks.gd` | CITED (full) | 04-73 |  |
| 50 | `game/src/core/vfx/sprite_tokens.gd` | CITED (full) | PAR-17,04-67 |  |
| 51 | `game/src/core/vfx_manager.gd` | CITED (base) | 05-62 |  |
| 52 | `game/src/core/vo_director.gd` | GAP | — | 510L VO director (LBL-04:543 roster); no RE ticket |
| 53 | `game/src/core/weather_profile.gd` | CITED (full) | 04-12,04-14,04-15,04-16,04-17,04-26,04-27,04-52 +6 |  |
| 54 | `game/src/core/weather_visuals.gd` | CITED (full) | PAR-10,04-4,04-7,04-9,04-10,04-11 |  |
| 55 | `game/src/core/xray_overlay.gd` | ABSENT+REASON | — | OSEXray overlay; RE 04/06 shader+vision tickets own overlay claims; no audit finding names file |
| 56 | `game/src/devices/acoustic_portal.gd` | ABSENT+REASON | — | data-only BP_TATAcousticPortal_C; RE 06 device_layer/power tickets (06-73,06-105,06-116..06-118) own device runtime |
| 57 | `game/src/devices/alarm_eye.gd` | CITED (full) | 06-31,06-43,06-81,06-82,06-83,06-93,06-95,06-96 +9 |  |
| 58 | `game/src/devices/device_geometry.gd` | ABSENT+REASON | — | shared geometry helper; RE 06 turret/ward geometry tickets (06-17..06-19,06-124) own geometry claims |
| 59 | `game/src/devices/device_layer.gd` | CITED (full) | 06-73,06-105,06-118 |  |
| 60 | `game/src/devices/goo_pipe.gd` | CITED (full) | 07-62,07-63,07-64,07-65,07-66,07-67 |  |
| 61 | `game/src/devices/junction.gd` | ABSENT+REASON | — | data-only BP_PowerJunction_C; RE 06 power-gating tickets (06-87,06-117) own power semantics |
| 62 | `game/src/devices/magnetic_lock.gd` | ABSENT+REASON | — | data-only BP_MagneticLockComponent_C; RE 06/07 lock & device tickets own semantics (no ticket cites file by name) |
| 63 | `game/src/devices/noise_alarm.gd` | ABSENT+REASON | — | data-only trap action; RE 06 hearing/alarm tickets (06-16,06-43,06-102) own alarm semantics |
| 64 | `game/src/devices/power_source.gd` | ABSENT+REASON | — | wall supply/switch; RE 06-87/06-117 power tickets + 07-65 goo power_source dead-field ticket own semantics |
| 65 | `game/src/devices/pressure_plate.gd` | CITED (base) | 08-29 |  |
| 66 | `game/src/devices/security_beam.gd` | CITED (full) | 06-87,06-88,06-89 |  |
| 67 | `game/src/devices/security_turret.gd` | CITED (full) | PAR-14,06-17,06-18,06-19,06-20,06-21,06-63,06-64 +9 |  |
| 68 | `game/src/devices/turret_projectile.gd` | CITED (full) | 06-70 |  |
| 69 | `game/src/devices/vault_door.gd` | CITED (base) | PAR-23 |  |
| 70 | `game/src/devices/vine_lock.gd` | GAP | — | 288L one-way barrier via vfx_manager/mission_controller; no RE ticket (ward tickets cover ward_zone only) |
| 71 | `game/src/devices/ward_zone.gd` | CITED (full) | 06-84,06-85,06-86,06-107,06-108,06-109,06-110,06-111 +11 |  |
| 72 | `game/src/interact/clue_item.gd` | CITED (full) | 07-77 |  |
| 73 | `game/src/interact/escape_gate.gd` | CITED (full) | 07-45,07-46,07-47,07-49,07-50 |  |
| 74 | `game/src/interact/ladder_truck.gd` | CITED (full) | 07-79 |  |
| 75 | `game/src/interact/lockpick_table.gd` | CITED (full) | 07-23,07-24,07-25 |  |
| 76 | `game/src/interact/loot_container.gd` | CITED (full) | 02-59,06-46,07-20,07-26,07-27,07-28,07-29,07-34 +3 |  |
| 77 | `game/src/interact/loot_inventory.gd` | CITED (full) | 07-30,07-31,07-32,07-33,07-37,07-38,07-39,07-40 +1 |  |
| 78 | `game/src/interact/loot_item.gd` | GAP | — | 395L collectible/quest item (_fit_prop_scale LBL-07:36, PR09 rows unmapped); RE 07 owns containers/inventory but never this file |
| 79 | `game/src/interact/loot_stash.gd` | CITED (full) | 07-78 |  |
| 80 | `game/src/interact/slip_puddle.gd` | CITED (full) | 07-52,07-53,07-54,07-55,07-56,07-57,07-58,07-59 +4 |  |
| 81 | `game/src/interact/street_car.gd` | CITED (full) | 07-81,07-82,07-83 |  |
| 82 | `game/src/interact/swinging_door.gd` | CITED (full) | 02-59,07-01,07-02,07-03,07-04,07-05,07-06,07-07 +11 |  |
| 83 | `game/src/interact/thrown_bottle.gd` | CITED (full) | 05-28,05-29,05-30,05-61,06-44,07-76 |  |
| 84 | `game/src/interact/toggleable_lantern.gd` | CITED (full) | 07-80 |  |
| 85 | `game/src/interact/world_pickup.gd` | CITED (full) | 07-73,07-74,07-75 |  |
| 86 | `game/src/missions/den_interactables/den_candelabra_area.gd` | CITED (full) | 03-08,03-09,03-10,03-11,03-12 |  |
| 87 | `game/src/missions/den_interactables/den_decoration_pedestal.gd` | CITED (full) | 03-03,03-04,03-05,03-06,03-07 |  |
| 88 | `game/src/missions/den_interactables/den_desk_lamp_area.gd` | CITED (full) | 03-15,03-16,03-48,03-49,03-50,03-51 |  |
| 89 | `game/src/missions/den_interactables/den_gramophone_area.gd` | CITED (full) | 03-13 |  |
| 90 | `game/src/missions/den_interactables/den_ledger_area.gd` | ABSENT+REASON | — | 13L glue: prompts to LedgerUI; Den RE 03-21/03-22 (mission_controller ledger path) owns behaviour |
| 91 | `game/src/missions/den_interactables/den_map_table_area.gd` | CITED (full) | 03-18,03-19 |  |
| 92 | `game/src/missions/den_interactables/den_telescope_area.gd` | CITED (full) | 03-23,03-24,03-25 |  |
| 93 | `game/src/missions/den_interactables/den_wall_light_area.gd` | CITED (full) | 03-17,03-43,03-44,03-45,03-46,03-47,03-52,03-53 |  |
| 94 | `game/src/missions/den_interactables/den_wardrobe_area.gd` | CITED (full) | 03-26 |  |
| 95 | `game/src/missions/guard_placement.gd` | GAP | — | pure placement rules consumed by mission_controller; no ticket cites file — placement rules unvalidated |
| 96 | `game/src/missions/mission_controller.gd` | CITED (full) | 03-20,03-36,03-37,03-39,03-40,03-21,03-22,03-27 +19 |  |
| 97 | `game/src/missions/safe_room_dressing.gd` | CITED (full) | 07-46 |  |
| 98 | `game/src/missions/thieves_den_hub.gd` | CITED (full) | 03-01,03-14 |  |
| 99 | `game/src/player/anim_notify.gd` | CITED (base) | 05-62 |  |
| 100 | `game/src/player/pickpocket_fairy.gd` | CITED (full) | 05-37,05-38,05-41,05-42,06-49 |  |
| 101 | `game/src/player/slithersap_projectile.gd` | CITED (full) | 05-58,07-68,07-69 |  |
| 102 | `game/src/player/smoke_projectile.gd` | CITED (base) | 05-26,05-27 |  |
| 103 | `game/src/player/thief_character.gd` | CITED (full) | 02-59,05-01,05-02,05-03,05-04,05-05,05-06,05-07 +44 |  |
| 104 | `game/src/quests/npc_clue_actor.gd` | GAP | — | Spider-chain actor (LBL-07:79 roster only); expansion-only, no RE ticket |
| 105 | `game/src/quests/npc_clue_dialogue.gd` | GAP | — | Spider modal dialogue; expansion-only, no RE ticket |
| 106 | `game/src/quests/personal_quest.gd` | GAP | — | 416L Spider chain (LBL-07:65 UNVERIFIED_PORT_DECISION, expansion); no RE ticket |
| 107 | `game/src/quests/personal_quest_spawner.gd` | GAP | — | 486L spawner; expansion-only, no RE ticket |
| 108 | `game/src/stealth/light_probe.gd` | CITED (full) | 06-23,07-61 |  |
| 109 | `game/src/stealth/noise_bus.gd` | CITED (full) | 06-10,06-16,06-42,06-50,06-51 |  |
| 110 | `game/src/stealth/surface_resolver.gd` | CITED (full) | 06-57,06-58,06-59 |  |
| 111 | `game/src/ui/art_nouveau_theme.gd` | CITED (full) | 02-25,02-40 |  |
| 112 | `game/src/ui/clue_reader_ui.gd` | GAP | — | 308L parchment reader (PR-02:83, LBL-02:70 findings); no RE ticket — UI gap |
| 113 | `game/src/ui/contract_table_ui.gd` | CITED (full) | 02-11,02-12,02-13,02-14,02-15,02-16,02-18,02-19 +2 |  |
| 114 | `game/src/ui/focus_nav.gd` | GAP | — | 267L gamepad focus nav (LBL-02:57, PR-02 rows); no RE ticket — UI gap |
| 115 | `game/src/ui/hud.gd` | CITED (full) | 02-47,02-48,02-57,02-58,02-60,02-61,02-68,02-69 +11 |  |
| 116 | `game/src/ui/input_glyphs.gd` | CITED (full) | 02-41,02-42,02-43,02-44,02-45,02-46,02-47,02-48 +3 |  |
| 117 | `game/src/ui/ledger_ui.gd` | CITED (full) | 02-01,02-02,02-03,02-04,02-05,02-06,02-07,02-09 |  |
| 118 | `game/src/ui/loading_screen.gd` | CITED (full) | 02-23,02-24,02-25,02-26,02-27,02-28 |  |
| 119 | `game/src/ui/main_menu.gd` | CITED (full) | 02-28,02-29,02-30,02-31,02-32,02-33,02-34,02-35 +4 |  |
| 120 | `game/src/ui/map_boundaries.gd` | GAP | — | 221L boundary reader (LBL-02:281); no RE ticket — UI gap |
| 121 | `game/src/ui/map_clues_overlay.gd` | CITED (base) | 02-94,02-99,02-100 |  |
| 122 | `game/src/ui/mission_prep_ui.gd` | CITED (full) | 02-55,02-56,04-34 |  |
| 123 | `game/src/ui/mobile_touch_ui.gd` | CITED (full) | 02-57,02-63,02-64,02-65,02-66,02-93 |  |
| 124 | `game/src/ui/ping_radial_ui.gd` | CITED (base) | 02-99 |  |
| 125 | `game/src/ui/post_match_ui.gd` | GAP | — | 1026L rack-up/XP screen with PR-02:20/76/77 + LBL-02:273-275,500-501 findings; RE 02 never cites file — largest UI gap |
| 126 | `game/src/ui/progression_ui.gd` | CITED (full) | 02-54 |  |
| 127 | `game/src/ui/review_mode.gd` | GAP | — | 496L free-camera review (PR-02:86, LBL-02:53,284); no RE ticket (04-35 reviews env only via addons builder) |
| 128 | `game/src/ui/settings_ui.gd` | CITED (full) | 02-37,02-38,02-39,02-40 |  |
| 129 | `game/src/ui/status_icon.gd` | GAP | — | 207L HUD status icons (PR-02:86 companion); no RE ticket |
| 130 | `game/src/ui/tool_preview.gd` | CITED (base) | 04-34,05-62 |  |
| 131 | `game/src/ui/tutorial_text.gd` | GAP | — | 188L FTUE text renderer (LBL-02:283 companion); no RE ticket |
| 132 | `game/src/ui/tutorial_ui.gd` | GAP | — | 512L FTUE/browser (LBL-02:283); RE 02-29 covers main_menu tutorial button only — screen itself unvalidated |
| 133 | `game/src/ui/ui_strings.gd` | CITED (full) | PAR-24,02-37,02-69,02-102,02-105 |  |
| 134 | `game/src/ui/ui_toast.gd` | CITED (full) | 02-77,02-78,02-79,02-80,02-81,02-82,02-85,02-86 +3 |  |
| 135 | `game/src/ui/umg_layout_builder.gd` | CITED (full) | 02-95 |  |
| 136 | `game/src/ui/unlock_catalog.gd` | GAP | — | 328L Black Market catalog (PR-02:73-74, LBL-02:37,63,280); no RE ticket — UI gap |
| 137 | `game/src/ui/wardrobe_ui.gd` | CITED (full) | 02-52,02-53 |  |
| 138 | `tools/build_port_copy_table.py` | CITED (full) | PAR-23,PAR-24,02-97,02-106,02-107 |  |
| 139 | `tools/check_anim_meta.py` | GAP | — | 391L gate; LBL-01:172; RE 01 PAR-34..36 sample gates generically, never this body |
| 140 | `tools/check_census.py` | CITED (full) | PAR-35 |  |
| 141 | `tools/check_clue_quests.py` | GAP | — | 672L gate; LBL-01:169; no RE ticket |
| 142 | `tools/check_consumers.py` | GAP | — | 502L gate; PR-01:199 + LBL-01:66,165; no RE ticket |
| 143 | `tools/check_content_overrides.py` | GAP | — | 446L gate; LBL-01:170; no RE ticket |
| 144 | `tools/check_cubemap_export.py` | ABSENT+REASON | — | 120L cubemap-export check; RE 04-57 (cubemap_loader/parse_cubemap seam) owns cubemap claims — check body itself unsampled, see GAP note |
| 145 | `tools/check_devices_runtime.py` | CITED (base) | PAR-27 |  |
| 146 | `tools/check_gate_ratchet.py` | CITED (full) | PAR-34 |  |
| 147 | `tools/check_generated_schemas.py` | GAP | — | 211L schema gate; LBL-01:164; no RE ticket |
| 148 | `tools/check_literal_greps.py` | GAP | — | 436L literal-grep gate; LBL-01:166; no RE ticket |
| 149 | `tools/check_logic_data.py` | CITED (full) | PAR-35 |  |
| 150 | `tools/check_parser_coverage.py` | GAP | — | 203L coverage gate; LBL-01:54,163; no RE ticket |
| 151 | `tools/check_uid_duplicates.py` | CITED (full) | PAR-36 |  |
| 152 | `tools/convert_videos.py` | ABSENT+REASON | — | 127L video converter (toolchain); RE 01 PAR-37..39 remaining-producers lane samples toolchain class, file uncited by name |
| 153 | `tools/convert_wwise.py` | CITED (full) | PAR-22 |  |
| 154 | `tools/extract_audio.py` | CITED (full) | PAR-22 |  |
| 155 | `tools/manifest_audit.py` | CITED (full) | PAR-15,PAR-26,PAR-27,PAR-28,PAR-33 |  |
| 156 | `tools/parse_anim_meta.py` | GAP | — | 476L producer; LBL-01:51 + check_anim_meta pairing; no RE ticket |
| 157 | `tools/parse_audio_control.py` | CITED (full) | PAR-38 |  |
| 158 | `tools/parse_clues.py` | CITED (full) | PAR-39 |  |
| 159 | `tools/parse_collision.py` | GAP | — | 908L producer; LBL-01:48; RE 04 collider tickets cite consumer loader, never producer |
| 160 | `tools/parse_containers.py` | CITED (full) | 07-29 |  |
| 161 | `tools/parse_contracts.py` | CITED (full) | 02-08 |  |
| 162 | `tools/parse_cubemap.py` | CITED (base) | 04-57 |  |
| 163 | `tools/parse_curves.py` | CITED (full) | PAR-38 |  |
| 164 | `tools/parse_devices.py` | CITED (full) | PAR-14,PAR-15,PAR-38,06-63,06-64,06-70,06-94,06-105 +1 |  |
| 165 | `tools/parse_gameplay.py` | CITED (full) | PAR-30,PAR-39,05-36 |  |
| 166 | `tools/parse_hearing.py` | CITED (full) | PAR-38,06-61 |  |
| 167 | `tools/parse_input.py` | GAP | — | 823L producer; RE 02 glyph/input tickets cite GDScript sheet only |
| 168 | `tools/parse_interactables.py` | CITED (full) | 07-48 |  |
| 169 | `tools/parse_locres.py` | CITED (full) | 02-07,02-69,02-104 |  |
| 170 | `tools/parse_loot.py` | GAP | — | 488L producer; PR-07:234 finding; RE 07 loot tickets cite containers/inventory + parse_settings, never parse_loot |
| 171 | `tools/parse_materials.py` | CITED (full) | PAR-05,PAR-06,PAR-07,PAR-08,PAR-09 |  |
| 172 | `tools/parse_nav.py` | GAP | — | 734L producer; LBL-01:47; RE 06-92 nav ticket cites nav_runtime/nav_steering, never producer |
| 173 | `tools/parse_niagara_overrides.py` | GAP | — | 335L overrides producer; RE 04-72 cites generated overrides JSON, never producer |
| 174 | `tools/parse_project_ini.py` | CITED (full) | PAR-32 |  |
| 175 | `tools/parse_quests.py` | GAP | — | 1742L producer; LBL-01:40 finding; RE 01 never cites (quests outside PAR-30..33 gameplay lane sample) |
| 176 | `tools/parse_settings.py` | CITED (full) | 07-33,07-38,07-78 |  |
| 177 | `tools/parse_spawners.py` | GAP | — | 538L producer; LBL-01:42; no RE ticket |
| 178 | `tools/parse_state_tree.py` | GAP | — | 1587L producer; LBL-01:62; RE 08-25 StateTree runtime UNVERIFIED but producer itself uncited |
| 179 | `tools/parse_stealthball_array.py` | GAP | — | 426L producer; LBL-01:49; appendix stealth-ball formula settled native-side (08-adjacent), producer uncited |
| 180 | `tools/parse_tables.py` | CITED (full) | PAR-01,PAR-02,PAR-03,PAR-04,PAR-37,04-59,04-60,07-03 +2 |  |
| 181 | `tools/parse_umg.py` | CITED (full) | PAR-38,02-07,02-21,02-50,02-92,02-95,02-104 |  |
| 182 | `tools/parse_unlocks.py` | GAP | — | 754L producer feeding unlock_catalog.gd (itself GAP); no RE ticket |
| 183 | `tools/parse_vfx.py` | CITED (full) | PAR-16,PAR-17,04-69,04-70,04-75 |  |
| 184 | `tools/parse_weather.py` | CITED (full) | PAR-10,PAR-11,PAR-12,PAR-13,04-5,04-15,04-16,04-18 +2 |  |
| 185 | `tools/parse_wwise.py` | CITED (full) | PAR-31 |  |
| 186 | `tools/png_rgba.py` | ABSENT+REASON | — | 190L PNG helper consumed by parse_stealthball_array; pure utility, no authored constants — glue |
| 187 | `tools/prebake_texture_cap.py` | ABSENT+REASON | — | 865L texture-cap prebake (build glue); RE 01 toolchain lane + PR-08 texture-cap rows own gate claims, file uncited |
| 188 | `tools/prepare_mobile_project.py` | ABSENT+REASON | — | 436L mobile-project prep (build glue); RE 04-29 mobile-profile ticket owns mobile claims, file uncited |
| 189 | `tools/producer_cli.py` | CITED (full) | PAR-33 |  |
| 190 | `tools/test_anim_consumer_pins.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 191 | `tools/test_bughunt_m11_ini_progression.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 192 | `tools/test_build_port_copy_table.py` | CITED (full) | PAR-25,02-108 |  |
| 193 | `tools/test_census.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 194 | `tools/test_check_consumers.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 195 | `tools/test_check_consumers_umg.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 196 | `tools/test_check_literal_greps.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 197 | `tools/test_cubemap_export_check.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 198 | `tools/test_extract_recipe.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 199 | `tools/test_extractor_cli.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 200 | `tools/test_extractor_config.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 201 | `tools/test_face_mean.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 202 | `tools/test_hygiene.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 203 | `tools/test_key_contracts.py` | CITED (full) | PAR-29 |  |
| 204 | `tools/test_ladder_truck.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 205 | `tools/test_manifest_audit.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 206 | `tools/test_parse_collision.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 207 | `tools/test_parse_contracts.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 208 | `tools/test_parse_cubemap.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 209 | `tools/test_parse_curves.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 210 | `tools/test_parse_devices.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 211 | `tools/test_parse_devices_coverage.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 212 | `tools/test_parse_gameplay.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 213 | `tools/test_parse_input.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 214 | `tools/test_parse_level_splines.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 215 | `tools/test_parse_materials.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 216 | `tools/test_parse_materials_coverage.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 217 | `tools/test_parse_project_ini.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 218 | `tools/test_parse_scene_variants.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 219 | `tools/test_parse_tables_lockdown_ambient_262.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 220 | `tools/test_parse_tables_require_variant.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 221 | `tools/test_parse_umg.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 222 | `tools/test_producer_cli.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 223 | `tools/test_stealthball_array.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 224 | `tools/test_toolchain_pins.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 225 | `tools/test_ui_pixel_stats.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 226 | `tools/test_usd_to_gltf_duration.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 227 | `tools/test_wave3_parser.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 228 | `tools/test_wave4_parser_census.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 229 | `tools/test_wave4_producers.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 230 | `tools/test_wave5_data_qa.py` | ABSENT+REASON | — | unit-test glue: product producer/consumer owned by cited PAR/04/05/06/07 tickets; test body itself unsampled by RE lanes |
| 231 | `tools/usd_to_gltf.py` | GAP | — | 539L USD->glTF converter; PR-01:173 + LBL-01:57 findings; no RE ticket |
| 232 | `tools/tat-extract/Exporter.cs` | CITED (full) | PAR-18,PAR-19,PAR-21 |  |
| 233 | `tools/tat-extract/Program.cs` | CITED (full) | PAR-18,PAR-20,PAR-21 |  |

### 1b. File totals by class

| Class | Files | CITED-full | CITED-base | ABSENT+REASON | GAP |
|---|---:|---:|---:|---:|---:|
| `game/src/**/*.gd` | 137 | 80 | 15 | 13 | 29 |
| `tools/*.py` | 94 | 29 | 2 | 44 | 19 |
| `tools/tat-extract/*.cs` | 2 | 2 | 0 | 0 | 0 |
| **Total** | **233** | **111** | **17** | **57** | **48** |

Reading note: `tools/test_*.py` (41 files) are ABSENT+REASON as a class — RE lanes sampled products/consumers, not test bodies (RE-01 PAR-34..36 samples gate runners; PR-08/LBL-08 own test-tree findings, and RE has no domain-09 test-validation lane). Two `tools/*.py` non-test files carry explicit REASONs via owning tickets (`check_cubemap_export.py` via 04-57 seam; `convert_videos.py`/`png_rgba.py`/`prebake_texture_cap.py`/`prepare_mobile_project.py` as toolchain/build glue). Every other ABSENT tools file is a GAP in §4.

## 2. Finding totals (1,375 rows)

| Set | Rows | MAPPED | WEAK | UNMAPPED |
|---|---:|---:|---:|---:|
| PR-01 | 94 | 85 | 0 | 9 |
| PR-02 | 93 | 83 | 2 | 8 |
| PR-03 | 42 | 40 | 1 | 1 |
| PR-04 | 59 | 58 | 0 | 1 |
| PR-05 | 50 | 47 | 2 | 1 |
| PR-06 | 148 | 126 | 7 | 15 |
| PR-07 | 81 | 76 | 1 | 4 |
| PR-08 | 72 | 23 | 2 | 47 |
| PR-09 | 92 | 61 | 6 | 25 |
| PR-IDX | 3 | 2 | 0 | 1 |
| LBL-01 | 73 | 49 | 0 | 24 |
| LBL-02 | 127 | 109 | 5 | 13 |
| LBL-03 | 35 | 32 | 0 | 3 |
| LBL-04 | 174 | 134 | 8 | 32 |
| LBL-05 | 65 | 60 | 2 | 3 |
| LBL-06 | 49 | 45 | 1 | 3 |
| LBL-07 | 80 | 58 | 4 | 18 |
| LBL-08 | 38 | 13 | 1 | 24 |
| LBL-IDX | 0 | 0 | 0 | 0 |
| **Total** | **1375** | **1101** | **42** | **232** |

Appendices (accounted separately, not in the 1,375): `appendix_file_inventory.md` file-verdict rows, `appendix_native_door.md` field rows, `appendix_re_extracts.md` blocker rows — see §3d. LBL-IDX contributes 0 finding rows (it is a synthesis/index with root-cause prose and fix-order lists, no `| Location` finding tables). PR-IDX contributes its 3-row Confirmed-P0 table (P0-A/B/C).

## 3. Finding → RE-ticket map

Each row: audit set + line, finding id/location excerpt, RE ticket ids (top overlap hits first). Only MAPPED rows are listed here (§3a); WEAK (§3b) and UNMAPPED (§3c) are the residual lists. IDs are taken from the row's first cell where present, else the leading path.

### 3a. MAPPED findings

| Set:line | Finding | RE tickets |
|---|---|---|
| PR-01:17 | `tools/tat-extract/Program.cs:92` | PAR-18,PAR-19,PAR-20,PAR-21 |
| PR-01:19 | `tools/tat-extract/Exporter.cs:51-54` | PAR-18,PAR-19,PAR-21 |
| PR-01:21 | `tools/tat-extract/Exporter.cs:275-278,407-410` | PAR-18,PAR-19,PAR-21 |
| PR-01:23 | `tools/tat-extract/Program.cs:155` (+ `Makefile:78-95`) | PAR-18,PAR-20,PAR-21,04-50 |
| PR-01:25 | `tools/tat-extract/Exporter.cs:1663-1671` | PAR-18,PAR-19,PAR-21,PAR-35 |
| PR-01:27 | `tools/tat-extract/Program.cs:16,100,379` | PAR-18,PAR-20,PAR-21,04-50 |
| PR-01:29 | `tools/tat-extract/Program.cs:160,174-182` | PAR-18,PAR-20,PAR-21,04-50 |
| PR-01:31 | `tools/tat-extract/Program.cs:128` | PAR-18,PAR-20,PAR-21,04-50 |
| PR-01:33 | `tools/tat-extract/Exporter.cs:1380,1195` | PAR-18,PAR-19,PAR-21 |
| PR-01:35 | `tools/tat-extract/Exporter.cs:796-799` | PAR-18,PAR-19,PAR-21 |
| PR-01:37 | `tools/tat-extract/Exporter.cs:654,703` (+ `87-91`) | PAR-18,PAR-19,PAR-21 |
| PR-01:39 | `tools/tat-extract/Program.cs:80` vs `92-96` | PAR-18,PAR-20,PAR-21,04-50 |
| PR-01:41 | `tools/tat-extract/Exporter.cs:1520` | PAR-18,PAR-19,PAR-21 |
| PR-01:43 | `tools/tat-extract/Program.cs:394` | PAR-18,PAR-20,PAR-21,04-50 |
| PR-01:45 | `tools/tat-extract/Exporter.cs:1447-1448` | PAR-18,PAR-19,PAR-21 |
| PR-01:51 | `tools/parse_tables.py:34-45,5222-5240` (HEAD `:30-43,5083-5100`) | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:53 | `tools/parse_tables.py:2291-2296,2317-2328` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:55 | `tools/parse_tables.py:243-246,189,248` (HEAD `:176-181,122`) | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:57 | `tools/parse_tables.py:265,4609` (HEAD `:198,4470`) | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:59 | `tools/parse_tables.py:4947` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:61 | `tools/parse_tables.py:269-313` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:63 | `tools/parse_tables.py:4884,319-345` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:65 | `tools/parse_tables.py:1631-1656,2528,3522-3527` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:67 | `tools/parse_tables.py:58-111` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:69 | `tools/parse_tables.py:4254-4325` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:71 | `tools/parse_tables.py:72-75,82-90` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:73 | `tools/parse_tables.py:4293-4324` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:75 | `tools/parse_tables.py:2839-2843,2687` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:77 | `tools/parse_tables.py:4089-4114` (HEAD `:4022-4047`) | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:79 | `tools/manifest_audit.py:1016-1050` | PAR-15,PAR-27,PAR-14,PAR-26 |
| PR-01:83 | `tools/parse_tables.py:55,64-66,110` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:85 | `tools/parse_tables.py:5219-5240,1850-1852` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:97 | `tools/parse_materials.py:1955-1966` | PAR-05,PAR-06,PAR-07,PAR-08 |
| PR-01:99 | `tools/parse_materials.py:1698,1866,1889` | PAR-05,PAR-06,PAR-07,PAR-08 |
| PR-01:101 | `tools/parse_materials.py:1957-1959` | PAR-05,PAR-06,PAR-07,PAR-08 |
| PR-01:103 | `tools/parse_materials.py:1186-1193` + `:557-605` | PAR-07,PAR-05,PAR-06,PAR-08 |
| PR-01:105 | `tools/parse_materials.py:1410-1422,1478-1481` | PAR-05,PAR-06,PAR-07,PAR-08 |
| PR-01:107 | `tools/parse_vfx.py:68` | PAR-16,PAR-17,04-67,04-69 |
| PR-01:109 | `tools/build_port_copy_table.py:118-135` | PAR-23,PAR-24,02-11,02-12 |
| PR-01:111 | `tools/build_port_copy_table.py:158-172` (`main`) | PAR-23,PAR-24,02-97,02-106 |
| PR-01:113 | `tools/build_port_copy_table.py:44-45` | PAR-23,PAR-24,02-97,02-106 |
| PR-01:115 | `tools/test_build_port_copy_table.py` (untracked, whole file) | PAR-25,02-108 |
| PR-01:117 | `tools/parse_weather.py:177-217` | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-01:119 | `tools/parse_weather.py:625-642,680-710` | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-01:121 | `tools/parse_weather.py:391-399` | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-01:123 | `tools/parse_weather.py:489-494` | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-01:125 | `tools/extract_audio.py:29-39,335-345` | PAR-22 |
| PR-01:127 | `tools/parse_vfx.py:187-208` | PAR-16,PAR-17,04-69,04-70 |
| PR-01:129 | `tools/parse_materials.py:154,220-330` (GLB helper) | PAR-05,PAR-06,PAR-07,PAR-08 |
| PR-01:143 | `tools/manifest_audit.py:1014-1055` | PAR-15,PAR-27,PAR-14,PAR-26 |
| PR-01:145 | `tools/manifest_audit.py:178-204,1719-1734` | PAR-26,PAR-15,PAR-27,PAR-28 |
| PR-01:147 | `docs/REWRITE_SUMMARY.md:29` | PAR-29,04-37,04-44 |
| PR-01:149 | `game/src/devices/security_turret.gd:272-283` | PAR-14,PAR-15,PAR-38,06-17 |
| PR-01:151 | `tools/parse_devices.py:1145,1172,1309,1584` | PAR-14,PAR-15,PAR-38,06-63 |
| PR-01:153 | `tools/parse_wwise.py:441-476,520-527,1341-1344` + `game/src/core/audi | PAR-31,PAR-38 |
| PR-01:155 | `tools/parse_project_ini.py:1030-1041` (+ live `project_settings.json` | PAR-32,02-10 |
| PR-01:157 | `tools/parse_devices.py:580-581,1955-1956,905-906,2118-2119,2145-2146` | PAR-14,PAR-15,PAR-38,06-63 |
| PR-01:159 | `tools/parse_audio_control.py:320-327` | PAR-38 |
| PR-01:161 | `tools/parse_hearing.py:443-444` | PAR-38,06-61,06-55 |
| PR-01:163 | `tools/parse_curves.py:139-144,302-304` | PAR-38 |
| PR-01:165 | `tools/parse_umg.py:479-481` | PAR-31,PAR-33,PAR-38,02-07 |
| PR-01:167 | `tools/parse_project_ini.py:159-164,898` | PAR-32 |
| PR-01:169 | `tools/parse_clues.py:248-253,786-794` | PAR-39 |
| PR-01:171 | `tools/parse_gameplay.py:88,562,571,895` | PAR-30,PAR-39,05-36 |
| PR-01:175 | `tools/producer_cli.py:1-94` | PAR-33 |
| PR-01:183 | `build/qa/run_final_gates.sh:280-312,343-1148` | PAR-34,PAR-36 |
| PR-01:185 | `tools/check_gate_ratchet.py:952,1037-1076` + `build/qa/run_final_gate | PAR-34,PAR-36 |
| PR-01:187 | `tools/gate_ratchet.json:84,115-120,269,321` | PAR-29,04-37,04-44 |
| PR-01:189 | `tools/audit_baseline.attestation.jsonl:21` + `tools/audit_baseline.js | PAR-15,PAR-26,PAR-27,PAR-28 |
| PR-01:191 | `tools/test_key_contracts.py:70,87` | PAR-29 |
| PR-01:193 | `tools/manifest_audit.py:185-205,1716-1728` | PAR-26,PAR-15,PAR-27,PAR-28 |
| PR-01:195 | `tools/check_gate_ratchet.py:1463-1464,1485,1648-1655` | PAR-34 |
| PR-01:197 | `tools/check_census.py:36-41,43-73,79-92` | PAR-35,PAR-21 |
| PR-01:201 | `tools/check_logic_data.py:502-515` | PAR-35 |
| PR-01:207 | `tools/check_uid_duplicates.py:1411-1479` | PAR-36 |
| PR-01:209 | `tools/check_cbmignore.sh:12-26` | PAR-36 |
| PR-01:223 | `tools/generated_key_contracts.json:49,154` (HEAD) | PAR-29 |
| PR-01:225 | `tools/audit_baseline.json` (HEAD stamps) + `tools/manifest_audit.py:1 | PAR-26,PAR-15,PAR-27,PAR-28 |
| PR-01:227 | `tools/manifest_audit.py:1005-1013` (HEAD `_check_devices`) | PAR-15,PAR-26,PAR-27,PAR-28 |
| PR-01:229 | `tools/test_manifest_audit.py:245-254` + named domain-01 suites | PAR-25,02-108 |
| PR-01:231 | `tools/parse_tables.py:58-108,4254-4330` (WORKTREE only) | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-01:233 | `tools/parse_materials.py:1413-1423,1478` + `tools/parse_vfx.py:68` (W | PAR-05,PAR-06,PAR-07,PAR-08 |
| PR-01:235 | `tools/build_port_copy_table.py:82-145` (WORKTREE) + `tools/test_build | PAR-23,PAR-24,PAR-25,02-97 |
| PR-01:237 | `tools/audit_baseline.attestation.jsonl:22-23` (WORKTREE) | PAR-28 |
| PR-01:241 | `tools/parser_ignored_params.json:28,48,3139` | 05-12,05-13 |
| PR-02:27 | 1 | PAR-13,PAR-26,PAR-28,02-19 |
| PR-02:28 | 2 | PAR-18,PAR-26,PAR-28,02-53 |
| PR-02:29 | 3 | PAR-15,PAR-27,02-10,02-18 |
| PR-02:30 | 4 | PAR-27,PAR-28,PAR-33,02-10 |
| PR-02:31 | 5 | PAR-26,02-28,03-14,05-34 |
| PR-02:32 | 6 | 02-98,PAR-15,02-101,02-103 |
| PR-02:33 | 7 | 02-74,PAR-28,02-28,02-94 |
| PR-02:34 | 8 | 02-10,PAR-17,PAR-26,02-18 |
| PR-02:35 | 9 | PAR-27,PAR-28,02-10,02-18 |
| PR-02:36 | 10 | 02-101,02-103,02-91,02-100 |
| PR-02:38 | 12 | 03-14,07-01,02-41,02-42 |
| PR-02:39 | 13 | 02-47,02-48,02-57,02-58 |
| PR-02:40 | 14 | PAR-27,PAR-33,03-16,02-47 |
| PR-02:41 | 15 | 06-87,02-47,02-48,02-57 |
| PR-02:42 | 16 | PAR-15,03-23,02-47,02-48 |
| PR-02:43 | 17 | 02-19,PAR-28,02-11,02-12 |
| PR-02:44 | 18 | PAR-26,02-11,02-12,02-13 |
| PR-02:45 | 19 | 02-28,PAR-28,02-29,02-30 |
| PR-02:47 | 21 | PAR-28,02-28 |
| PR-02:48 | 22 | 02-54 |
| PR-02:51 | 24 | 08-20,02-37,02-38,02-39 |
| PR-02:52 | 25 | 08-26,02-37,02-38,02-39 |
| PR-02:53 | 26 | 02-37,02-38,02-39,02-40 |
| PR-02:54 | 27 | 02-37,02-38,02-39,02-40 |
| PR-02:55 | 28 | 02-37,02-38,02-39,02-40 |
| PR-02:56 | 29 | 02-23,02-24,02-25,02-26 |
| PR-02:57 | 30 | 03-22,02-23,02-24,02-25 |
| PR-02:58 | 31 | PAR-26,02-23,02-24,02-25 |
| PR-02:59 | 32 | 04-68,02-37,02-38,02-39 |
| PR-02:60 | 33 | 02-28,02-29,02-30,02-31 |
| PR-02:61 | 34 | PAR-27,PAR-33,02-10,02-28 |
| PR-02:62 | 35 | 03-14,07-01,02-28,02-29 |
| PR-02:63 | 36 | 02-101,02-103,05-34,02-28 |
| PR-02:64 | 37 | 02-28,02-29,02-30,02-31 |
| PR-02:65 | 38 | 07-01,02-28,02-29,02-30 |
| PR-02:66 | 39 | PAR-27,02-25,02-28,02-29 |
| PR-02:67 | 40 | 02-23,02-24,02-25,02-26 |
| PR-02:68 | 41 | 02-47,02-48,02-57,02-58 |
| PR-02:69 | 42 | 02-47,02-48,02-57,02-58 |
| PR-02:70 | 43 | 02-19,02-47,02-48,02-57 |
| PR-02:71 | 44 | PAR-28,02-47,02-48,02-57 |
| PR-02:72 | 45 | 02-28,02-47,02-48,02-57 |
| PR-02:73 | 46 | 02-47,02-48,02-57,02-58 |
| PR-02:74 | 47 | 02-47,02-48,02-57,02-58 |
| PR-02:75 | 48 | 02-47,02-48,02-57,02-58 |
| PR-02:76 | 49 | 02-47,02-48,02-57,02-58 |
| PR-02:77 | 50 | 05-34,02-47,02-48,02-57 |
| PR-02:78 | 51 | 06-87,02-47,02-48,02-57 |
| PR-02:79 | 52 | 02-41,02-42,02-43,02-44 |
| PR-02:80 | 53 | PAR-15,PAR-27,02-10 |
| PR-02:81 | 54 | 02-10,02-25,02-40 |
| PR-02:82 | 55 | 02-25,02-40 |
| PR-02:83 | 56 | 02-98,02-95,02-21 |
| PR-02:84 | 57 | 02-94,PAR-24,02-37,02-69 |
| PR-02:85 | 58 | 02-52,02-53,02-59,05-01 |
| PR-02:86 | 59 | 02-10,02-52,02-53,02-107 |
| PR-02:87 | 60 | 02-52,02-53,02-107,04-34 |
| PR-02:88 | 61 | 02-52,02-53,02-107,04-34 |
| PR-02:89 | 62 | PAR-26,02-52,02-53,02-107 |
| PR-02:90 | 63 | 05-34,02-52,02-53,02-107 |
| PR-02:91 | 64 | 02-28,02-52,02-53,02-107 |
| PR-02:92 | 65 | 02-55,02-56,04-34,02-99 |
| PR-02:93 | 66 | 02-56,02-55,04-34,02-99 |
| PR-02:94 | 67 | 02-28,02-55,02-56,04-34 |
| PR-02:96 | 68 | 02-11,02-12,02-13,02-14 |
| PR-02:97 | 69 | 02-11,02-12,02-13,02-14 |
| PR-02:98 | 70 | 02-11,02-12,02-13,02-14 |
| PR-02:99 | 71 | 02-11,02-12,02-13,02-14 |
| PR-02:100 | 72 | PAR-28,06-65,02-11,02-12 |
| PR-02:103 | 75 | 02-01,02-02,02-03,02-04 |
| PR-02:106 | 78 | 02-54,06-57,06-50 |
| PR-02:107 | 79 | 02-01,02-02,02-03,02-04 |
| PR-02:109 | 81 | 02-94,02-57,02-63,02-64 |
| PR-02:110 | 82 | 02-91,02-81,02-87,02-77 |
| PR-02:112 | 84 | 02-28,02-29,02-30,02-31 |
| PR-02:113 | 85 | PAR-26 |
| PR-02:115 | 87 | 03-20,03-36,03-37,03-39 |
| PR-02:117 | 88 | 02-47,02-48,02-57,02-58 |
| PR-02:118 | 89 | 02-47,02-48,02-57,02-58 |
| PR-02:119 | 90 | 02-47,02-48,02-57,02-58 |
| PR-02:120 | 91 | 02-47,02-48,02-57,02-58 |
| PR-02:121 | 92 | PAR-18,02-47,02-48,02-57 |
| PR-02:122 | 93 | 02-47,02-48,02-57,02-58 |
| PR-03:13 | F-01 | 03-13,03-46,05-63,06-113 |
| PR-03:15 | F-03 | 03-08,03-09,03-10,03-11 |
| PR-03:16 | F-04 | 03-08,03-09,03-10,03-11 |
| PR-03:17 | F-05 | 03-01,03-02,03-14,03-28 |
| PR-03:18 | F-06 | 03-22,03-20,03-36,03-37 |
| PR-03:19 | F-07 | 03-20,03-36,03-37,03-39 |
| PR-03:21 | F-09 | 03-03,03-04,03-05,03-06 |
| PR-03:22 | F-10 | 03-03,03-04,03-05,03-06 |
| PR-03:23 | F-11 | 03-20,03-36,03-37,03-39 |
| PR-03:24 | F-12 | 03-18,03-19 |
| PR-03:25 | F-13 | 03-01,03-14,03-20,03-36 |
| PR-03:26 | F-14 | 03-16,03-15,03-20,03-36 |
| PR-03:44 | L1-F03 | 03-03,03-04,03-05,03-06 |
| PR-03:45 | L1-F04 | 03-08,03-09,03-10,03-11 |
| PR-03:46 | L1-F05 | 03-08,03-09,03-10,03-11 |
| PR-03:47 | L1-F07 | 03-13,03-46,05-63,06-113 |
| PR-03:48 | L1-F08 | 03-01,03-03,03-04,03-05 |
| PR-03:49 | L1-F09 | 03-03,03-04,03-05,03-06 |
| PR-03:50 | L1-F10 | 03-03,03-04,03-05,03-06 |
| PR-03:51 | L1-F11 | 03-03,03-04,03-05,03-06 |
| PR-03:52 | L1-F12 | 03-01,03-14,03-02,03-04 |
| PR-03:53 | L1-F13 | 03-01,03-08,03-09,03-10 |
| PR-03:54 | L1-F14 | 03-15,03-16,03-17,03-43 |
| PR-03:55 | L1-F15 | 03-15,03-16,03-48,03-49 |
| PR-03:56 | L1-F16 | 07-80,03-12,03-51 |
| PR-03:57 | L1-F17 | 02-59,03-01,03-14,05-01 |
| PR-03:58 | L1-F18 | 03-18,03-19,03-23,03-24 |
| PR-03:59 | L1-F19 | 03-17,03-43,03-44,03-45 |
| PR-03:60 | L1-F20 | 03-01,03-14,03-20,03-36 |
| PR-03:61 | L1-F21 | 03-15,03-16,03-48,03-49 |
| PR-03:73 | L2-F01 | 02-11,02-12,02-13,02-14 |
| PR-03:74 | L2-F02 | 03-20,03-36,03-37,03-39 |
| PR-03:75 | L2-F03 | 03-20,03-36,03-37,03-39 |
| PR-03:76 | L2-F04 | 03-20,03-36,03-37,03-39 |
| PR-03:77 | L2-F05 | 03-20,03-36,03-37,03-39 |
| PR-03:78 | L2-F06 | 03-20,03-36,03-37,03-39 |
| PR-03:79 | L2-F07 | 03-20,03-36,03-37,03-39 |
| PR-03:80 | L2-F08 | 03-20,03-36,03-37,03-39 |
| PR-03:81 | L2-F09 | 02-47,02-48,02-57,02-58 |
| PR-03:82 | L2-F10 | 03-20,03-36,03-37,03-39 |
| PR-04:62 | F1 | 04-12,04-14,04-15,04-16 |
| PR-04:63 | F2 | PAR-10,04-1,04-2,04-3 |
| PR-04:64 | F3 | 04-32,04-33,03-20,03-36 |
| PR-04:65 | F4 | 04-32,04-33,03-20,03-36 |
| PR-04:66 | F5 | 03-20,03-36,03-37,03-39 |
| PR-04:67 | F6 | 04-30,04-31,02-28,02-29 |
| PR-04:68 | F7 | 02-52,02-53,02-55,02-56 |
| PR-04:69 | F8 | PAR-10,04-1,04-2,04-3 |
| PR-04:70 | F8b | 04-6,04-1,04-2,04-3 |
| PR-04:71 | F9 | 04-6,04-1,04-2,04-3 |
| PR-04:72 | F10 | 03-02,03-20,03-36,03-37 |
| PR-04:73 | F11 | 03-20,03-36,03-37,03-39 |
| PR-04:74 | F12 | 03-14,04-59,04-60,04-63 |
| PR-04:75 | F13 | 04-59,04-60,04-63,04-64 |
| PR-04:76 | F14 | 04-12,04-17,04-55,04-58 |
| PR-04:78 | F16 | PAR-10,04-4,04-7,04-9 |
| PR-04:79 | F17 | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-04:80 | F18 | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-04:81 | F19 | PAR-10,04-1,04-2,04-3 |
| PR-04:82 | F20 | 04-1,04-2,04-3,04-6 |
| PR-04:83 | F21 | PAR-10,02-55,02-56,04-4 |
| PR-04:84 | F22 | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-04:85 | F23 | 03-02,03-28,04-28,04-38 |
| PR-04:86 | F24 | 03-02,03-28,04-12,04-14 |
| PR-04:87 | F25 | PAR-29,PAR-34,04-37,04-44 |
| PR-04:88 | F26 | 03-02,03-28,04-28,04-38 |
| PR-04:89 | F27 | 03-02,03-28,04-28,04-38 |
| PR-04:90 | F28 | 03-02,03-28,04-28,04-38 |
| PR-04:91 | F29 | 03-02,03-28,04-28,04-38 |
| PR-04:92 | F30 | 03-02,03-28,04-28,04-38 |
| PR-04:93 | F31 | 04-59,04-60,04-63,04-64 |
| PR-04:94 | F32 | 03-02,03-28,04-28,04-38 |
| PR-04:95 | F33 | 04-59,04-60,04-63,04-64 |
| PR-04:96 | F34 | 04-59,04-60,04-63,04-64 |
| PR-04:97 | F35 | 04-59,04-60,04-63,04-64 |
| PR-04:98 | F36 | 03-02,03-28,04-28,04-38 |
| PR-04:99 | F37 | 03-02,03-28,04-28,04-38 |
| PR-04:100 | F38 | 03-02,03-28,04-28,04-38 |
| PR-04:101 | F39 | 03-02,03-28,04-28,04-38 |
| PR-04:102 | F40 | 04-59,04-60,04-63,04-64 |
| PR-04:103 | F41 | 03-02,03-28,04-28,04-38 |
| PR-04:104 | F42 | 04-59,04-60,04-63,04-64 |
| PR-04:105 | F43 | 03-02,03-28,04-28,04-38 |
| PR-04:106 | F44 | PAR-16,PAR-17,03-02,03-28 |
| PR-04:107 | F45 | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-04:108 | F46 | 04-12,04-17,04-55,04-58 |
| PR-04:109 | F47 | 04-78,04-59,04-60,04-63 |
| PR-04:111 | F48 | 04-12,04-14,04-15,04-16 |
| PR-04:112 | F49 | 04-12,04-17,04-55,04-58 |
| PR-04:113 | F50 | 04-12,04-17,04-55,04-58 |
| PR-04:114 | F51 | 04-12,04-14,04-15,04-16 |
| PR-04:115 | F52 | 04-12,04-14,04-15,04-16 |
| PR-04:116 | F53 | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-04:117 | F54 | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-04:118 | F55 | PAR-10,04-4,04-7,04-9 |
| PR-04:119 | F56 | PAR-10,04-4,04-7,04-9 |
| PR-04:120 | F57 | 04-30,02-28,02-29,02-30 |
| PR-04:121 | F58 | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-05:12 | 05-01 | 05-37,05-38,05-41,05-42 |
| PR-05:13 | 05-02 | 02-59,05-01,05-02,05-03 |
| PR-05:14 | 05-03 | 02-13,02-17,02-47,02-48 |
| PR-05:15 | 05-04 | 06-08,06-10,06-11,06-14 |
| PR-05:16 | 05-05 | 02-59,05-01,05-02,05-03 |
| PR-05:17 | 05-06 | 02-59,05-01,05-02,05-03 |
| PR-05:18 | 05-07 | 02-59,05-01,05-02,05-03 |
| PR-05:19 | 05-08 | 02-59,05-01,05-02,05-03 |
| PR-05:20 | 05-09 | 02-59,05-01,05-02,05-03 |
| PR-05:21 | 05-10 | 02-59,05-01,05-02,05-03 |
| PR-05:22 | 05-11 | 05-37,05-38,05-41,05-42 |
| PR-05:23 | 05-12 | 05-58,07-68,07-69,05-23 |
| PR-05:24 | 05-13 | 02-59,05-01,05-02,05-03 |
| PR-05:25 | 05-14 | 02-59,05-01,05-02,05-03 |
| PR-05:26 | 05-15 | 02-59,05-01,05-02,05-03 |
| PR-05:41 | 05-R01 | 02-59,05-01,05-02,05-03 |
| PR-05:42 | 05-R02 | 05-37,05-38,05-41,05-42 |
| PR-05:43 | 05-R03 | 02-59,05-01,05-02,05-03 |
| PR-05:44 | 05-R04 | 02-59,05-01,05-02,05-03 |
| PR-05:45 | 05-R05 | 02-59,05-01,05-02,05-03 |
| PR-05:46 | 05-R06 | 02-59,05-01,05-02,05-03 |
| PR-05:47 | 05-R07 | 05-28,05-29,05-30,05-61 |
| PR-05:48 | 05-R08 | 02-59,05-01,05-02,05-03 |
| PR-05:49 | 05-R09 | 05-24,05-58,07-68,07-69 |
| PR-05:50 | 05-R10 | 02-59,05-01,05-02,05-03 |
| PR-05:51 | 05-R11 | 05-37,05-38,05-41,05-42 |
| PR-05:65 | 05-R13 | 02-52,02-53,02-59,05-01 |
| PR-05:66 | 05-R14 | 02-59,05-01,05-02,05-03 |
| PR-05:67 | 05-R15 | 02-59,05-01,05-02,05-03 |
| PR-05:68 | 05-R16 | 02-47,02-48,02-57,02-58 |
| PR-05:69 | 05-R17 | 02-59,05-01,05-02,05-03 |
| PR-05:70 | 05-R18 | 02-52,02-53,02-107,04-34 |
| PR-05:76 | 05-R27 | 02-59,05-01,05-02,05-03 |
| PR-05:77 | 05-R28 | 02-59,05-01,05-02,05-03 |
| PR-05:78 | 05-R29 | 02-59,05-01,05-02,05-03 |
| PR-05:79 | 05-R30 | 02-59,05-01,05-02,05-03 |
| PR-05:80 | 05-R31 | 02-59,05-01,05-02,05-03 |
| PR-05:81 | 05-R32 | 02-59,05-01,05-02,05-03 |
| PR-05:82 | 05-R33 | 02-59,05-01,05-02,05-03 |
| PR-05:83 | 05-R34 | 02-59,05-01,05-02,05-03 |
| PR-05:89 | 05-R19 | 02-59,05-01,05-02,05-03 |
| PR-05:90 | 05-R20 | 02-59,05-01,05-02,05-03 |
| PR-05:91 | 05-R21 | 02-59,05-01,05-02,05-03 |
| PR-05:92 | 05-R22 | 02-59,05-01,05-02,05-03 |
| PR-05:93 | 05-R23 | 02-59,05-01,05-02,05-03 |
| PR-05:94 | 05-R24 | 05-34,02-59,05-01,05-02 |
| PR-05:95 | 05-R25 | 02-59,05-01,05-02,05-03 |
| PR-06:31 | `game/src/devices/security_turret.gd:275,283 | PAR-14,PAR-15,PAR-38,06-17 |
| PR-06:33 | `game/src/devices/security_turret.gd:608-618 (prior-audit lines; re-ve | PAR-14,06-17,06-18,06-19 |
| PR-06:35 | `game/src/devices/security_turret.gd (no `astral` reference in file) | PAR-14,06-08,06-10,06-11 |
| PR-06:37 | `game/src/devices/security_turret.gd:1031-1043 | PAR-14,06-17,06-18,06-19 |
| PR-06:39 | `game/src/devices/security_turret.gd:336-416 (prior lines) | PAR-14,06-17,06-18,06-19 |
| PR-06:41 | `game/src/devices/security_turret.gd:832-851,957-965 (prior lines) | PAR-14,06-17,06-18,06-19 |
| PR-06:43 | `game/src/devices/security_turret.gd:216,648 (prior lines) | PAR-14,06-17,06-18,06-19 |
| PR-06:45 | `game/src/devices/alarm_eye.gd:261-278 | 06-31,06-43,06-81,06-82 |
| PR-06:47 | `game/src/devices/alarm_eye.gd:314-334 (prior lines) | 06-31,06-43,06-81,06-82 |
| PR-06:49 | `game/src/devices/alarm_eye.gd:224 (rotation present) vs CDO `_timeToF | 06-31,06-43,06-81,06-82 |
| PR-06:51 | `game/src/devices/security_beam.gd:102-109 | 06-87,06-88,06-89 |
| PR-06:53 | `game/src/devices/device_layer.gd:36,253-258 | 06-73,06-105,06-118,06-98 |
| PR-06:55 | `game/src/ai/guard_ai.gd:2462-2474 | 06-08,06-10,06-11,06-14 |
| PR-06:57 | `game/src/ai/guard_ai.gd:167-193 (prior lines) | 06-08,06-10,06-11,06-14 |
| PR-06:59 | `game/src/ai/civilian_npc.gd:94-96,623 | 06-90,06-91,05-56,05-63 |
| PR-06:61 | `game/src/ai/guard_roster.gd:21,121,187-191 | 06-41 |
| PR-06:63 | `game/src/ai/nav_runtime.gd:2,109-113 | 06-92,07-08,07-07,08-10 |
| PR-06:65 | `game/src/ai/hearing_data.gd:410-425 (prior lines) | 05-61,06-15,06-44,06-61 |
| PR-06:67 | `game/src/ai/reaction_roles.gd:93-98 (prior lines) | 06-01,06-02,06-03,06-04 |
| PR-06:69 | `game/src/stealth/light_probe.gd:198,211 (prior lines) | 06-23,07-61 |
| PR-06:71 | `game/src/ai/sight_model.gd:110-115 (prior lines) | 06-23 |
| PR-06:73 | `game/src/devices/ward_zone.gd:478-489 (prior lines) | 06-84,06-85,06-86,06-107 |
| PR-06:75 | `game/src/devices/security_turret.gd:952 (prior lines) | PAR-14,06-17,06-18,06-19 |
| PR-06:77 | `game/src/devices/security_turret.gd:997-1005 (prior lines) | PAR-14,06-17,06-18,06-19 |
| PR-06:79 | `game/src/devices/alarm_eye.gd:391-397,213,421-426 (prior lines) | 06-31,06-43,06-81,06-82 |
| PR-06:81 | `game/src/devices/security_beam.gd:135-143,286-308 (prior lines) | 06-87,06-88,06-89 |
| PR-06:87 | `game/src/ai/statetree/guard_bindings.gd:40; events.gd:65 (prior lines | 06-79,06-76 |
| PR-06:89 | `game/src/ai/hearing_occlusion.gd:33-43,540-557 (prior lines) | 06-53,06-54,06-55,06-56 |
| PR-06:104 | `game/src/ai/guard_ai.gd:2462-2472 | 06-08,06-10,06-11,06-14 |
| PR-06:106 | `game/src/ai/reaction_roles.gd:221-224,137-141 | 06-01,06-02,06-03,06-04 |
| PR-06:108 | `game/src/ai/guard_ai.gd:2141,2149-2160 + reaction_roles.gd:214-220 +  | 03-20,03-36,03-37,03-39 |
| PR-06:110 | `game/src/ai/guard_ai.gd:357-358,2052-2053 + ranged_attack.gd:118-119 | 06-08,06-10,06-11,06-14 |
| PR-06:112 | `game/src/ai/guard_ai.gd:1730-1732,1924,2482 | 06-08,06-10,06-11,06-14 |
| PR-06:114 | `game/src/ai/guard_ai.gd:1993-2001,2007 | 06-08,06-10,06-11,06-14 |
| PR-06:116 | `game/src/ai/guard_ai.gd:600-617 vs :557-576 | 06-08,06-10,06-11,06-14 |
| PR-06:118 | `game/src/ai/guard_ai.gd:207-213,1792,1699-1712,1864-1872 | 06-08,06-10,06-11,06-14 |
| PR-06:120 | `game/src/ai/guard_ai.gd:495,505,635-637 | 06-08,06-10,06-11,06-14 |
| PR-06:122 | `game/src/ai/guard_ai.gd:1145-1149 | 06-08,06-10,06-11,06-14 |
| PR-06:124 | `game/src/ai/guard_ai.gd:2267-2279 | 06-08,06-10,06-11,06-14 |
| PR-06:126 | `game/src/ai/guard_ai.gd:2105,2113-2117 | 06-08,06-10,06-11,06-14 |
| PR-06:128 | `game/src/ai/guard_ai.gd:2802-2828,3054-3109 | 06-08,06-10,06-11,06-14 |
| PR-06:130 | `game/src/ai/guard_ai.gd:306,699 + civilian_npc.gd:158,244 | 05-61,06-08,06-10,06-11 |
| PR-06:132 | `game/src/ai/guard_ai.gd:648-650 + hearing_data.gd:468-472 | 05-61,06-08,06-10,06-11 |
| PR-06:134 | `game/src/ai/guard_ai.gd:2388-2402 | 06-08,06-10,06-11,06-14 |
| PR-06:136 | `game/src/ai/guard_ai.gd:1814-1819 + statetree/writer_spike.gd:163,170 | 06-08,06-10,06-11,06-14 |
| PR-06:138 | `game/src/ai/civilian_npc.gd:90-97,600-617,683-696 | 06-90,06-91,05-56,05-63 |
| PR-06:140 | `game/src/ai/civilian_npc.gd:518-521,573-580,61-67,747-759 | 06-90,06-91,05-56,05-63 |
| PR-06:142 | `game/src/ai/civilian_npc.gd:785-797 | 06-90,06-91,05-56,05-63 |
| PR-06:144 | `game/src/ai/hearing_data.gd:407-425 | 05-61,06-15,06-44,06-61 |
| PR-06:146 | `game/src/ai/hearing_data.gd:396-404 + guard_ai.gd:293 + civilian_npc. | 05-61,06-08,06-10,06-11 |
| PR-06:148 | `game/src/ai/hearing_data.gd:548-567 | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-06:150 | `game/src/ai/hearing_data.gd:53 | 05-61,06-15,06-44,06-61 |
| PR-06:152 | `game/src/ai/hearing_occlusion.gd:113-117,444-451 | 06-53,06-54,06-55,06-56 |
| PR-06:154 | `game/src/ai/hearing_occlusion.gd:35-43,540-557,495-509 | 06-53,06-54,06-55,06-56 |
| PR-06:156 | `game/src/ai/sight_model.gd:13-28,122-144 | 06-23 |
| PR-06:158 | `game/src/ai/sight_model.gd:88-99,74-78 | 06-23 |
| PR-06:160 | `game/src/ai/sight_model.gd:110-115 | 06-23 |
| PR-06:162 | `game/src/ai/reaction_roles.gd:93-99,104-127 | 06-01,06-02,06-03,06-04 |
| PR-06:164 | `game/src/ai/reaction_roles.gd:179-202 + guard_ai.gd (no caller) | 02-59,06-01,06-02,06-03 |
| PR-06:166 | `game/src/ai/ranged_attack.gd:55-56,93-107 + guard_ai.gd:1965-1984,205 | 06-08,06-10,06-11,06-14 |
| PR-06:168 | `game/src/ai/ranged_attack.gd:132-156 | 06-34,06-35,06-36,06-37 |
| PR-06:170 | `game/src/ai/ranged_attack.gd:59-62,161-169 + guard_ai.gd:2059-2064 | 06-08,06-10,06-11,06-14 |
| PR-06:172 | `game/src/ai/guard_ai.gd:936-957,112-117 | 06-08,06-10,06-11,06-14 |
| PR-06:174 | `game/src/ai/nav_steering.gd:34-36,149-153 | 06-92,07-08,07-07,08-10 |
| PR-06:178 | `game/src/ai/nav_runtime.gd:111-113 + nav_steering.gd:13-21 | 06-92,07-08,07-07,08-10 |
| PR-06:180 | `game/src/ai/nav_runtime.gd:116-221 | 06-92,07-08,07-07,08-10 |
| PR-06:182 | `game/src/ai/nav_runtime.gd:225-248 | 06-92,07-08,07-07,08-10 |
| PR-06:184 | `game/src/ai/nav_runtime.gd:514-539,799-804 | 06-92,07-08,07-07,08-10 |
| PR-06:186 | `game/src/ai/nav_runtime.gd:56-58,282-292 | 06-92,07-08,07-07,08-10 |
| PR-06:188 | `game/src/ai/guard_roster.gd:10-22,143-224 | 03-20,03-36,03-37,03-39 |
| PR-06:190 | `game/src/ai/statetree/events.gd:16-27,48-66 + guard_bindings.gd:40-45 | 06-08,06-10,06-11,06-14 |
| PR-06:192 | `game/src/ai/statetree/shadow_runner.gd:4-18,48,84-113 + guard_ai.gd:5 | 06-08,06-10,06-11,06-14 |
| PR-06:206 | `game/src/ai/statetree/guard_bindings.gd:352,563-568 vs guard_ai.gd:21 | 06-08,06-10,06-11,06-14 |
| PR-06:208 | `game/src/ai/statetree/coverage.gd:249-262,325-347 + guard_bindings.gd | 06-78,06-76,06-79 |
| PR-06:212 | `game/src/ai/statetree/trace.gd:64-70 + shadow_runner.gd:173 | 06-75,06-76,06-77,06-80 |
| PR-06:214 | `game/src/ai/statetree/bindings.gd:384-388 + shadow_runner.gd:293-327 | 06-75,06-76,06-77,06-80 |
| PR-06:224 | `game/src/stealth/light_probe.gd:36-46,181-182 | 03-02,03-28,04-28,04-38 |
| PR-06:226 | `game/src/stealth/light_probe.gd:158-163 | 06-23,07-61 |
| PR-06:228 | `game/src/stealth/surface_resolver.gd:25-27,99,211-213 | 06-57,06-58,06-59 |
| PR-06:230 | `game/src/stealth/surface_resolver.gd:35-58,113-137 | 06-57,06-58,06-59 |
| PR-06:232 | `game/src/stealth/surface_resolver.gd:291-321 | 03-02,03-28,04-28,04-38 |
| PR-06:234 | `game/src/stealth/noise_bus.gd:35-44,70-71 | 06-10,06-16,06-42,06-50 |
| PR-06:236 | `game/src/stealth/noise_bus.gd:46-51,76-86 | 06-10,06-16,06-42,06-50 |
| PR-06:238 | `game/src/stealth/noise_bus.gd:121-126 + game/src/ui/hud.gd:6085 | 02-47,02-48,02-57,02-58 |
| PR-06:240 | `game/src/interact/loot_container.gd:382 | 02-59,05-61,06-15,06-44 |
| PR-06:242 | `game/src/interact/thrown_bottle.gd:10-16 vs game/src/ai/hearing_data. | 05-28,05-29,05-30,05-61 |
| PR-06:244 | `game/src/stealth/noise_bus.gd:27-33 + game-wide grep | 02-47,02-48,02-57,02-58 |
| PR-06:246 | `tools/parse_devices.py:229-231,410-418,521-533,659-688,1950-1965,2635 | PAR-14,PAR-15,PAR-38,06-63 |
| PR-06:248 | `tools/parse_devices.py:1615-1635 (noise default) | PAR-14,PAR-15,PAR-38,06-63 |
| PR-06:250 | `tools/parse_devices.py:878-905,1918-1922 | PAR-14,PAR-15,PAR-38,06-61 |
| PR-06:252 | `tools/parse_devices.py:1145,1172,1309,2484-2490 | PAR-14,PAR-15,PAR-38,06-17 |
| PR-06:254 | `tools/parse_hearing.py:85-89,248-252,139-197 + hearing_data.gd:170-18 | PAR-38,05-61,06-15,06-44 |
| PR-06:270 | `game/src/ai/hearing_data.gd:131-136 vs surface_resolver.gd:63-71 | 05-61,06-15,06-44,06-57 |
| PR-06:280 | `game/src/devices/security_turret.gd:625-634 | PAR-14,06-17,06-18,06-19 |
| PR-06:282 | `game/src/devices/security_turret.gd:1031-1043 | PAR-14,06-17,06-18,06-19 |
| PR-06:284 | `game/src/devices/security_turret.gd (grep: CapsuleShape/NavCollision/ | PAR-14,06-17,06-18,06-19 |
| PR-06:286 | `game/src/devices/security_turret.gd:404-414,419-430,892 + tat_beam.gd | PAR-14,06-17,06-18,06-19 |
| PR-06:288 | `game/src/devices/device_layer.gd:522-575 | 06-73,06-105,06-118,06-98 |
| PR-06:290 | `game/src/devices/security_turret.gd (grep: astral = 0 hits) | PAR-14,06-08,06-10,06-11 |
| PR-06:292 | `game/src/devices/security_turret.gd:832-851,957-965 (prior lines, gre | PAR-14,06-17,06-18,06-19 |
| PR-06:294 | `game/src/devices/alarm_eye.gd:261-278 | 06-31,06-43,06-81,06-82 |
| PR-06:296 | `game/src/devices/alarm_eye.gd:240-243,333 | 06-31,06-43,06-81,06-82 |
| PR-06:298 | `game/src/devices/alarm_eye.gd:224,227-232 | 06-31,06-43,06-81,06-82 |
| PR-06:300 | `game/src/devices/security_beam.gd:27,135-143 | 06-87,06-88,06-89 |
| PR-06:302 | `game/src/devices/security_beam.gd:102-109 | 06-87,06-88,06-89 |
| PR-06:308 | `game/src/devices/turret_projectile.gd (grep Whizby = 0 hits) | 06-70 |
| PR-06:312 | `game/src/devices/ward_zone.gd:521-524 | 06-84,06-85,06-86,06-107 |
| PR-06:314 | `game/src/devices/device_layer.gd:36,208-258 | 06-73,06-105,06-118,06-98 |
| PR-06:318 | `game/src/devices/vine_lock.gd:41,64,195-232 + goo_pipe.gd:41,220-260  | 07-62,07-63,07-64,07-65 |
| PR-06:328 | `game/src/devices/security_turret.gd:272-283 | PAR-14,PAR-15,PAR-38,06-17 |
| PR-06:330 | `game/src/devices/security_turret.gd:272-275 | PAR-14,PAR-15,PAR-38,06-17 |
| PR-06:332 | `game/src/devices/security_turret.gd:1-26,924-959 | PAR-14,06-17,06-18,06-19 |
| PR-06:334 | `game/src/devices/security_turret.gd:523-552,586-642 | PAR-14,06-17,06-18,06-19 |
| PR-06:336 | `game/src/devices/turret_projectile.gd:313-327 | 06-70 |
| PR-06:338 | `game/src/devices/security_turret.gd:519-520,976-1024 | PAR-14,06-17,06-18,06-19 |
| PR-06:340 | `game/src/devices/security_turret.gd:229,667 | PAR-14,06-17,06-18,06-19 |
| PR-06:342 | `game/src/devices/security_turret.gd:245-268 | PAR-14,06-17,06-18,06-19 |
| PR-06:344 | `game/src/devices/alarm_eye.gd:80-154 | PAR-14,PAR-15,PAR-38,06-31 |
| PR-06:348 | `game/src/devices/ward_zone.gd:111-115,421-438 | 06-84,06-85,06-86,06-107 |
| PR-06:350 | `game/src/devices/ward_zone.gd:391-497 | 06-84,06-85,06-86,06-107 |
| PR-06:352 | `game/src/devices/security_beam.gd:132-143 | 06-87,06-88,06-89 |
| PR-06:354 | `game/src/devices/alarm_eye.gd:460-473 | 06-31,06-43,06-81,06-82 |
| PR-06:356 | `game/src/devices/turret_projectile.gd:272-285 | 06-70 |
| PR-06:358 | `game/src/devices/device_layer.gd:252-300,522-575 | 06-73,06-105,06-118,06-98 |
| PR-06:360 | `game/src/devices/security_turret.gd:996-1024 | PAR-14,06-17,06-18,06-19 |
| PR-06:362 | `game/src/devices/security_turret.gd:566-574 | PAR-14,06-17,06-18,06-19 |
| PR-07:17 | `game/src/interact/swinging_door.gd:25`, `game/src/interact/loot_conta | 02-59,03-20,03-36,03-37 |
| PR-07:18 | `game/src/core/save_system.gd:1704-1725` (`bank_payout`) + `game/src/i | 07-30,07-31,07-32,07-33 |
| PR-07:19 | `game/src/interact/loot_inventory.gd:107-114` (`kept_ratio`) + `tools/ | 07-30,07-31,07-32,07-33 |
| PR-07:20 | `game/src/devices/goo_pipe.gd:382` → `game/src/interact/slip_puddle.gd | 07-52,07-53,07-54,07-55 |
| PR-07:21 | `game/src/interact/swinging_door.gd:215-219` (HEAD `configure`, unpick | 02-59,06-46,07-01,07-02 |
| PR-07:22 | `game/src/interact/loot_container.gd:308-326` + `game/src/interact/swi | 02-59,06-46,07-01,07-02 |
| PR-07:23 | `game/src/interact/loot_container.gd:475-484` (`get_interact_secondary | 02-59,06-46,07-20,07-26 |
| PR-07:24 | `game/src/interact/slip_puddle.gd:174-177` (documented skip) + `:138-1 | 07-52,07-53,07-54,07-55 |
| PR-07:25 | `game/src/interact/escape_gate.gd:261-267` (spectate roster) + `:284-3 | 07-45,07-46,07-47,07-49 |
| PR-07:26 | `game/tests/test_low_glyphs_c1.gd:35-58`, `game/tests/e2e/e2e_tier1_fe | 02-59,04-36,07-01,07-02 |
| PR-07:117 | `game/src/interact/loot_container.gd:720-728,786-820` (`_spawn_extra_i | 02-59,06-46,07-20,07-26 |
| PR-07:118 | `game/src/interact/loot_inventory.gd:304-322` (`carry()` at ~307) + `g | 03-20,03-36,03-37,03-39 |
| PR-07:119 | `game/src/interact/loot_container.gd:826-837` (`_ground_container_loot | 02-59,03-20,03-36,03-37 |
| PR-07:120 | `game/src/interact/loot_container.gd:325-326` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-07:121 | `game/src/interact/loot_container.gd:314-319,458-461,628-632` | 02-59,06-46,07-20,07-26 |
| PR-07:122 | `game/src/interact/loot_container.gd:474-485,500-527` | 02-59,06-46,07-20,07-26 |
| PR-07:123 | `game/src/interact/loot_container.gd:670-692` (`_deposit_stash` `:689- | 02-59,06-46,07-20,07-26 |
| PR-07:124 | `game/src/missions/mission_controller.gd:5881-5890` (`_authored_spawn_ | 03-20,03-36,03-37,03-39 |
| PR-07:125 | `game/src/interact/clue_item.gd:10-11,94-115` | 07-77,06-48 |
| PR-07:126 | `game/src/interact/loot_container.gd:10-13` | 02-59,06-46,07-20,07-26 |
| PR-07:127 | `game/src/interact/loot_item.gd:79-88` (`spawn_pool` `value > 1`) vs ` | 07-48 |
| PR-07:128 | `game/src/interact/world_pickup.gd:31-39,168-176` | 02-59,05-01,05-02,05-03 |
| PR-07:151 | `game/src/interact/loot_inventory.gd:476-477` | 07-30,07-31,07-32,07-33 |
| PR-07:152 | `game/src/ui/hud.gd:6592-6611` + `game/src/missions/mission_controller | 02-47,02-48,02-57,02-58 |
| PR-07:153 | `game/tests/test_t02_state_lifecycle.gd:460-497` | 03-20,03-36,03-37,03-39 |
| PR-07:154 | `game/src/missions/mission_controller.gd:6874-6875` | 03-20,03-36,03-37,03-39 |
| PR-07:155 | `game/src/missions/mission_controller.gd:1125-1132` | 03-20,03-36,03-37,03-39 |
| PR-07:156 | `game/src/ui/hud.gd:3414-3418` | 02-47,02-48,02-57,02-58 |
| PR-07:157 | `game/src/missions/mission_controller.gd:6714-6715` + `game/src/intera | 03-20,03-36,03-37,03-39 |
| PR-07:158 | `game/src/core/game_state.gd:1121-1124` (+`:116-119`,`:506-509`) | 03-41,03-42,07-13,07-21 |
| PR-07:159 | `game/src/missions/mission_controller.gd:336-362` | 03-20,03-36,03-37,03-39 |
| PR-07:160 | `game/src/missions/mission_controller.gd:392,6783` + `game/src/core/sa | 03-20,03-36,03-37,03-39 |
| PR-07:161 | `game/src/interact/loot_inventory.gd:450,460,466-470` | 07-30,07-31,07-32,07-33 |
| PR-07:189 | `game/src/interact/swinging_door.gd:25` + `game/src/missions/mission_c | 02-59,03-20,03-36,03-37 |
| PR-07:191 | `game/src/interact/swinging_door.gd:39,565-572` | 02-59,07-01,07-02,07-03 |
| PR-07:192 | `game/src/interact/swinging_door.gd:220-235,474-501,626-673` + `tools/ | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-07:193 | `tools/parse_tables.py:2542-2543` → `game/src/missions/mission_control | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-07:194 | `game/src/interact/swinging_door.gd` (whole file) | 02-59,07-01,07-02,07-03 |
| PR-07:195 | `game/src/interact/swinging_door.gd` (whole file) | 02-59,07-01,07-02,07-03 |
| PR-07:196 | `game/src/interact/swinging_door.gd:236-263,285-294` + `game/src/missi | 02-59,03-20,03-36,03-37 |
| PR-07:197 | `game/src/interact/swinging_door.gd:222-225` | 02-59,07-01,07-02,07-03 |
| PR-07:198 | `game/src/interact/swinging_door.gd:474-477,494-501` | 02-59,07-01,07-02,07-03 |
| PR-07:199 | `game/src/interact/swinging_door.gd:654-672` + `game/src/ui/hud.gd:413 | 02-47,02-48,02-57,02-58 |
| PR-07:200 | `game/src/missions/mission_controller.gd:6019-6022` | 03-20,03-36,03-37,03-39 |
| PR-07:201 | `game/src/interact/swinging_door.gd:253-263,565-572` | 02-59,07-01,07-02,07-03 |
| PR-07:202 | `game/src/interact/swinging_door.gd:649,659,668` | 02-59,07-01,07-02,07-03 |
| PR-07:203 | `game/src/interact/swinging_door.gd:43,360-387` + `game/src/ai/nav_run | 02-59,06-92,07-01,07-02 |
| PR-07:204 | `game/src/interact/swinging_door.gd:73-75,684-702` | 02-59,07-01,07-02,07-03 |
| PR-07:205 | `game/src/interact/lockpick_table.gd:46-48,61-71` | 07-23,07-24,07-25 |
| PR-07:223 | `tools/parse_interactables.py:52-67,111-124,152,164` | 07-48 |
| PR-07:224 | `tools/parse_containers.py:85-128` | 07-29,07-26,07-27 |
| PR-07:225 | `game/src/missions/mission_controller.gd:6634-6671` (`_start_endgame`/ | 03-20,03-36,03-37,03-39 |
| PR-07:226 | `game/src/interact/lockpick_table.gd:17-24` (header) | 07-23,07-24,07-25 |
| PR-07:227 | `game/src/missions/mission_controller.gd:5543-5544,6215-6251` | 03-20,03-36,03-37,03-39 |
| PR-07:229 | `game/src/devices/device_layer.gd:188-365` + `game/src/devices/vault_d | 06-73,06-105,06-118,PAR-23 |
| PR-07:231 | `game/src/interact/thrown_bottle.gd:35,45-60` | 05-28,05-29,05-30,05-61 |
| PR-07:232 | `game/src/interact/street_car.gd` + `game/src/missions/mission_control | 03-20,03-36,03-37,03-39 |
| PR-07:233 | `tools/parse_containers.py:278-294` | 07-29,07-26,07-27 |
| PR-07:259 | `game/src/interact/escape_gate.gd:145-150` | 07-45,07-46,07-47,07-49 |
| PR-07:260 | `game/src/missions/mission_controller.gd:6215-6234` (+`:6256`) | 03-20,03-36,03-37,03-39 |
| PR-07:261 | `game/src/missions/mission_controller.gd:6643-6648,6605-6631` + `game/ | 03-20,03-36,03-37,03-39 |
| PR-07:262 | `game/src/interact/slip_puddle.gd:166-177,107-116` | 07-52,07-53,07-54,07-55 |
| PR-07:263 | `game/src/interact/slip_puddle.gd:152-165` | 07-52,07-53,07-54,07-55 |
| PR-07:264 | `game/src/devices/goo_pipe.gd:376-383` (+`:288,293-296,322-330`) | 07-62,07-63,07-64,07-65 |
| PR-07:265 | `game/src/interact/world_pickup.gd:31-39,160-167` | 07-73,07-74,07-75 |
| PR-07:266 | `game/src/interact/ladder_truck.gd:29-31,195-211` | 07-79 |
| PR-07:267 | `game/src/missions/mission_controller.gd:614-701` + `game/src/interact | 03-20,03-36,03-37,03-39 |
| PR-07:268 | `game/src/missions/mission_controller.gd:6673-6687` | 03-20,03-36,03-37,03-39 |
| PR-07:269 | `game/src/interact/escape_gate.gd:292-307` | 07-45,07-46,07-47,07-49 |
| PR-07:270 | `game/src/interact/escape_gate.gd:238-281` | 07-45,07-46,07-47,07-49 |
| PR-07:271 | `game/src/interact/escape_gate.gd:132-136,22-29` | 07-45,07-46,07-47,07-49 |
| PR-07:272 | `game/src/interact/slip_puddle.gd:103-122,36,174-177` | 07-52,07-53,07-54,07-55 |
| PR-07:273 | `game/src/interact/slip_puddle.gd:20-26` | 07-52,07-53,07-54,07-55 |
| PR-07:274 | `game/src/missions/mission_controller.gd:716-753,747-793` | 03-20,03-36,03-37,03-39 |
| PR-07:275 | `game/src/interact/toggleable_lantern.gd:27-30,95-98` | 07-80,03-12,03-51 |
| PR-07:276 | `game/src/interact/escape_gate.gd:284-307` + `mission_controller.gd:65 | 03-20,03-36,03-37,03-39 |
| PR-08:19 | `tools/audit_baseline.json:17-19,300-304,559-563` | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-08:23 | `build/qa/run_p0a_gates.sh`, `build/qa/run_p0b_gates.sh` (deleted, 233 | PAR-34,PAR-36 |
| PR-08:125 | `game/src/interact/loot_container.gd:26; swinging_door.gd:25; mission_ | 02-59,03-20,03-36,03-37 |
| PR-08:126 | `build/qa/run_final_gates.sh:344,353,361,410,451,628,639,661,683,705,1 | PAR-34,PAR-36 |
| PR-08:127 | `docs/REWRITE_SUMMARY.md:13` | 07-23,07-24,07-25 |
| PR-08:129 | `docs/REWRITE_SUMMARY.md:29,253-254` | PAR-29,04-37,04-44 |
| PR-08:196 | `game/tests/e2e/e2e_helpers.gd:625-676` + `e2e_tier1_features.gd:1971- | PAR-34 |
| PR-08:198 | `game/tests/probe_p1_safe.gd:71-72,287-289,313-514` | 07-51 |
| PR-08:203 | `game/tests/probe_safe_dressing.gd:2,7` | 07-51 |
| PR-08:206 | `game/tests/run_tests.gd:750,726` | 04-12,04-14,04-15,04-16 |
| PR-08:246 | `tools/audit_baseline.json:17-19` + `eb4d2b0f`; `tools/manifest_audit. | PAR-15,PAR-26,PAR-27,PAR-28 |
| PR-08:247 | `tools/audit_baseline.json` (HEAD `written_utc=2026-12-08T11:21:57Z`); | PAR-28,02-74 |
| PR-08:248 | `tools/gate_ratchet.json:124` (`literal_greps.sh_files=62`) vs HEAD tr | PAR-29,PAR-34,04-37,04-44 |
| PR-08:249 | `tools/check_gate_ratchet.py:1463-1464,1648-1655,1703-1706` + `Makefil | PAR-34 |
| PR-08:251 | `tools/gate_ratchet.json:321` (`measured_on=865c2cfe…`) | PAR-29,04-37,04-44 |
| PR-08:252 | `tools/check_gate_ratchet.py:970-972,1014-1016,1026` | PAR-34 |
| PR-08:308 | `build/qa/run_final_gates.sh` staged `:427-430,197` | PAR-34,PAR-36 |
| PR-08:309 | `build/qa/run_final_gates.sh:321-328,343…` (49× `flock tools/godot`) | PAR-34,PAR-36 |
| PR-08:310 | `Makefile:191-192` vs `tools/gate_ratchet.json` `string_audit` (routed | PAR-29,04-37,04-44 |
| PR-08:318 | `build/qa/run_final_gates.sh:564-566` | PAR-34,PAR-36 |
| PR-08:319 | `build/qa/run_final_gates.sh:344,353,…` (~24 sites) | PAR-34,PAR-36 |
| PR-08:321 | `build/qa/run_final_gates.sh:10-12` | PAR-34,PAR-36 |
| PR-08:322 | `build/qa/run_final_gates.sh:600`; `e2e_errscan.sh:64-65` | PAR-34,PAR-36 |
| PR-09:74 | `HEAD:game/src/interact/loot_container.gd:26`, `swinging_door.gd:25`,  | 02-59,03-20,03-36,03-37 |
| PR-09:75 | `HEAD:game/tests/run_tests.gd:207,4044`; `e2e_tier1_features.gd:1801`; | 07-23,07-24,07-25 |
| PR-09:76 | `docs/REWRITE_SUMMARY.md:235–240` | 07-23,07-24,07-25 |
| PR-09:78 | `eb4d2b0f` (69 files, +4468/−1633) | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-09:82 | `8dffef08:game/src/player/thief_character.gd` `_is_carried_bottle()` / | 02-59,05-01,05-02,05-03 |
| PR-09:83 | `eb4d2b0f:tools/extract_audio.py` | PAR-22 |
| PR-09:98 | 6 × `MM` files (above) | 02-59,07-01,07-02,07-03 |
| PR-09:100 | `game/tests/probe_loading_overlay_stuck.gd:1-…` (untracked) + `main_me | 02-23,02-24,02-25,02-26 |
| PR-09:103 | `tools/test_build_port_copy_table.py:1-60` (untracked) | PAR-23,PAR-24,PAR-25,02-97 |
| PR-09:105 | Staged set (50 files incl. `docs/REWRITE_SUMMARY.md` A, `AGENTS.md`, ` | PAR-34,PAR-36 |
| PR-09:186 | `game/src/player/thief_character.gd:1589-1601` vs `:3790-3795` | 02-59,05-01,05-02,05-03 |
| PR-09:187 | `game/src/player/thief_character.gd:4246-4269` | 02-59,05-01,05-02,05-03 |
| PR-09:188 | `game/src/player/thief_character.gd:4246-4269` | 02-59,05-01,05-02,05-03 |
| PR-09:189 | `game/src/player/thief_character.gd:4246-4269` vs `_throw_bottle():416 | 02-59,05-01,05-02,05-03 |
| PR-09:190 | `game/src/player/thief_character.gd:1589-1601` + `game/tests/*` (absen | 02-59,05-01,05-02,05-03 |
| PR-09:191 | `game/tests/probe_contracts_runtime.gd:526-552,575-645` | 07-30,07-31,07-32,07-33 |
| PR-09:192 | `game/src/player/thief_character.gd:4235-4241` | 02-59,05-01,05-02,05-03 |
| PR-09:193 | `game/src/player/thief_character.gd:4268` (cf. `:4184`) | 02-59,05-01,05-02,05-03 |
| PR-09:195 | `game/src/player/thief_character.gd:4235-4269` | 02-59,05-01,05-02,05-03 |
| PR-09:196 | `game/src/player/thief_character.gd:4265` | 02-59,05-01,05-02,05-03 |
| PR-09:198 | `game/tests/probe_contracts_runtime.gd:549-552` | 03-41,03-42,07-13,07-21 |
| PR-09:225 | `build/qa/run_final_gates.sh:343,352,360,409,414,419,450,614,627,638,6 | PAR-34,PAR-36 |
| PR-09:230 | `game/data/expansion/st_port.json` (MM; staged 92, WT 90 keys) | PAR-23,PAR-24,PAR-25,02-20 |
| PR-09:231 | `docs/reports/w5e-guard-state-tree.md:276-295` (unstaged) | 06-08,06-10,06-11,06-14 |
| PR-09:233 | `tools/audit_baseline.json` (unstaged, 212 lines) | PAR-28,02-74 |
| PR-09:234 | `tools/test_build_port_copy_table.py` (untracked, 100 lines) | PAR-25,02-108 |
| PR-09:236 | `game/src/interact/swinging_door.gd:627` (unstaged MM hunk) | 02-59,07-01,07-02,07-03 |
| PR-09:238 | W5 candle cluster unstaged: `level_loader.gd:9034-9136`, `level_niagar | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-09:239 | `tools/parse_tables.py:48-110` (`_glb_wick_tips`) | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-09:240 | ~15 files gdformat reflow mixed with substance | PAR-17,04-67,04-69,04-73 |
| PR-09:241 | `game/src/ui/hud.gd:3030,3039-3040` | 02-47,02-48,02-57,02-58 |
| PR-09:242 | `tools/manifest_audit.py`, `tools/generated_key_contracts.json` | PAR-15,PAR-26,PAR-27,PAR-28 |
| PR-09:298 | `game/src/player/pickpocket_fairy.gd:141-151` | 05-37,05-38,05-41,05-42 |
| PR-09:299 | `game/src/interact/swinging_door.gd:222-225` | 02-59,06-46,07-01,07-02 |
| PR-09:300 | `game/src/core/tat_sky.gdshader:150-163` | 04-1,04-2,04-3,04-6 |
| PR-09:301 | `game/src/core/game_state.gd:1124` | 03-41,03-42,07-13,07-21 |
| PR-09:304 | `game/src/player/slithersap_projectile.gd:82-87` | 05-58,07-68,07-69,05-23 |
| PR-09:305 | `den_candelabra_area.gd:82-84,51` | 03-08,03-09,03-10,03-11 |
| PR-09:306 | `game/src/core/weather_visuals.gd:386-402` | PAR-10,04-4,04-7,04-9 |
| PR-09:307 | `game/src/core/weather_profile.gd:102,1134` | 04-12,04-14,04-15,04-16 |
| PR-09:308 | `game/src/core/weather_visuals.gd:126-151` | PAR-10,04-4,04-7,04-9 |
| PR-09:309 | `tools/parse_weather.py:187-193` | PAR-10,PAR-11,PAR-12,PAR-13 |
| PR-09:310 | `tools/parse_tables.py:416,1299,1349` (+7 sites) | PAR-01,PAR-02,PAR-03,PAR-04 |
| PR-09:311 | `tools/extract_audio.py:18-19,296` | PAR-22 |
| PR-09:312 | `tools/parse_materials.py:557,1186-1193` | PAR-07,PAR-05,PAR-06,PAR-08 |
| PR-09:313 | `game/src/player/thief_character.gd:181,613,623` | 02-59,05-01,05-02,05-03 |
| PR-09:314 | `game/src/player/thief_character.gd:1834-1854` | 02-59,05-01,05-02,05-03 |
| PR-09:315 | `game/src/player/thief_character.gd:4765-4770,2305-2320` | 02-59,05-01,05-02,05-03 |
| PR-09:316 | `game/src/interact/loot_container.gd:306-313` | 02-59,06-46,07-20,07-26 |
| PR-09:317 | `game/src/interact/slip_puddle.gd:36,158-164` | 07-52,07-53,07-54,07-55 |
| PR-09:318 | `game/src/devices/turret_projectile.gd:306-317,255-263` | 06-70 |
| PR-09:319 | `game/src/devices/ward_zone.gd:111-114` | 06-84,06-85,06-86,06-107 |
| PR-09:321 | `tools/manifest_audit.py:1005-1014` | PAR-15,PAR-26,PAR-27,PAR-28 |
| PR-09:322 | `game/tests/test_batch2_b1_vault_goo_keys.gd` (census hunk) | 07-72 |
| PR-09:325 | `game/src/missions/mission_controller.gd:338-345` | 03-20,03-36,03-37,03-39 |
| PR-09:326 | `den_desk_lamp_area.gd:22-23,87-95` | 03-15,03-16,03-48,03-49 |
| PR-09:427 | `game/src/core/level_loader.gd:4842-4849` + `:4919-4922` | 03-02,03-28,04-28,04-38 |
| PR-09:428 | `.github/workflows/sonar.yml:97`, `Makefile:226` vs `tools/check_gate_ | PAR-34 |
| PR-09:429 | `tools/gate_ratchet.json` (`measured_on=865c2cfe`, floors 205/361) vs  | PAR-29,04-37,04-44 |
| PR-09:507 | `game/src/interact/loot_inventory.gd:441-442` ✓ | 07-30,07-31,07-32,07-33 |
| PR-09:509 | `docs/FIDELITY_GAPS.md:278` ✓ (SF-02 `lockable_door.gd:24-27`) | 07-23,07-24,07-25 |
| PR-IDX:20 | P0-A | 02-59,03-20,03-36,03-37 |
| PR-IDX:22 | P0-C | PAR-34,PAR-36 |
| LBL-01:20 | `tools/parse_tables.py:163-192` (`extract_datatables`) | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:21 | `tools/parse_tables.py:414-604, 195-243, 4817-4915, 5013-5151` (BP tem | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:22 | `tools/parse_tables.py:100-160` (`ue_mat4_to_godot_trs`) | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:23 | `tools/parse_materials.py:1138-1195` (`_stem_fallback_albedo`) | PAR-07,PAR-05,PAR-06,PAR-08 |
| LBL-01:24 | `tools/parse_materials.py:1311-1419` (TextureParameterValues classific | PAR-05,PAR-06,PAR-07,PAR-08 |
| LBL-01:25 | `tools/parse_materials.py:1286-1294` | PAR-09,PAR-05,PAR-06,PAR-07 |
| LBL-01:26 | `tools/parse_project_ini.py:154-165` (difficulty index claim) | PAR-32 |
| LBL-01:27 | `tools/parse_locres.py:82-128` | 02-07,02-69,02-104 |
| LBL-01:28 | `tools/tat-extract/Exporter.cs:40-57` (`Packages()`) | PAR-18,PAR-19,PAR-20,PAR-21 |
| LBL-01:29 | `tools/tat-extract/Exporter.cs:146-205` (`Tables()` roots) + `429-483` | PAR-18,PAR-19,PAR-21,PAR-35 |
| LBL-01:30 | `tools/tat-extract/Program.cs:79-84, 361-370` + `Exporter.cs:262, 396, | PAR-18,PAR-19,PAR-20,PAR-21 |
| LBL-01:31 | `tools/tat-extract/Exporter.cs:262, 396, 403, 772-775, 1356` (bare cat | PAR-18,PAR-19,PAR-21 |
| LBL-01:32 | `tools/tat-extract/Exporter.cs:1054-1056, 507` (overwrite-skip stalene | PAR-18,PAR-19,PAR-21 |
| LBL-01:33 | `tools/convert_wwise.py:102-139, 545-623` + `tools/extract_audio.py:29 | PAR-22 |
| LBL-01:34 | `tools/extract_audio.py:76-210` (chunk scan) | PAR-22 |
| LBL-01:35 | `tools/parse_devices.py:207-223, 80` | PAR-15,PAR-14,PAR-27,PAR-30 |
| LBL-01:36 | `tools/parse_devices.py:2027-2046` (transform fallback) | PAR-14,PAR-15,PAR-38,06-63 |
| LBL-01:37 | `tools/parse_weather.py:581-589, 534-560` (`choose_preset`) | PAR-10,PAR-11,PAR-12,PAR-13 |
| LBL-01:38 | `tools/parse_contracts.py:108-123, 252-255, 341-349` | 02-08 |
| LBL-01:39 | `tools/parse_input.py:175-182, 420-447` + `35-39` (shipping policy + V | PAR-35 |
| LBL-01:41 | `tools/parse_clues.py:248-255, 786-794` | PAR-39 |
| LBL-01:44 | `tools/parse_settings.py:384-389` (`reward_fallback`) | 07-30,07-31,07-32,07-33 |
| LBL-01:45 | `tools/parse_tables.py:4762-4808` (`write_device_manifest` → `devices. | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:46 | `tools/parse_tables.py:2124-2130` (`extract_levels` stale wipe) | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:50 | `tools/parse_vfx.py:88-150` + `tools/parse_niagara_overrides.py:38-188 | PAR-16,PAR-17,04-69,04-70 |
| LBL-01:52 | `tools/godot:1-110` + `tools/godot_locked.sh:1-39` | PAR-15,PAR-26,PAR-27,PAR-28 |
| LBL-01:53 | `tools/check_census.py:25-28, 75-104` | PAR-35,PAR-21 |
| LBL-01:55 | `tools/manifest_audit.py:149-175, 1290-1324` (`PRODUCERS` + `_normaliz | PAR-26,PAR-15,PAR-27,PAR-28 |
| LBL-01:56 | `tools/parse_tables.py:102-160` (rounding) + `tools/tat-extract/Export | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:58 | `tools/convert_videos.py:45-123` | PAR-18,PAR-20,PAR-21,04-50 |
| LBL-01:60 | `tools/tat-extract/Program.cs:44-55, 167-287` (Oodle pin) + `oodle_pin | PAR-18,PAR-20,PAR-21,04-50 |
| LBL-01:61 | `tools/parse_gameplay.py:57-64, 619-622, 672-678` (`req`/`cm`/anchors) | PAR-30,PAR-39,05-36 |
| LBL-01:63 | `tools/parse_audio_control.py` / `tools/parse_wwise.py` (verify + EXPE | PAR-31,PAR-38 |
| LBL-01:64 | `tools/extract_audio.py` + `tools/convert_wwise.py` (external tool dep | PAR-22 |
| LBL-01:65 | `tools/parse_quests.py:391-397` (`contract_order`) + `tools/parse_clue | PAR-39 |
| LBL-01:67 | `tools/parse_tables.py` content-overrides (`1754-2042`) + `tools/check | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:151 | `tools/parse_tables.py:2124-2130, 4406-4418` | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:152 | `tools/parse_tables.py:2725-2732, 2566-2574, 2733-2741` | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:153 | `tools/parse_tables.py:3164-3166, 3126-3158` (marker origin fix) | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:154 | `tools/parse_tables.py:3296-3319` (`TATWorldMapBoundary`) | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:155 | `tools/parse_tables.py:2419-2682` (swinging-door pre-pass) | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:156 | `tools/parse_tables.py:4206-4277` (LevelInstance merge) | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-01:157 | `tools/test_census.py:14-40` | PAR-35,PAR-21 |
| LBL-01:162 | `tools/check_census.py:75-92` (owned, full read) | PAR-35,PAR-21 |
| LBL-01:167 | `tools/check_logic_data.py` (owned, full read, 1437 lines) | PAR-35 |
| LBL-01:168 | `tools/check_devices_runtime.py` (owned, full read, 744 lines) + live  | 06-73,06-105,06-118,PAR-27 |
| LBL-01:171 | `tools/check_cubemap_export.py` (owned, full read, 120 lines) | 04-12,04-14,04-15,04-16 |
| LBL-01:173 | `game/data/generated/weather/map_weather.json` (live) + `tools/parse_w | PAR-10,PAR-11,PAR-12,PAR-13 |
| LBL-01:174 | `game/data/generated/materials.json` (live census) | PAR-05,PAR-06,04-67 |
| LBL-02:28 | `game/src/ui/input_glyphs.gd:378-398` (`icon_texture`) | 02-42,02-41,02-43,02-44 |
| LBL-02:29 | `game/src/ui/hud.gd:4806-4812` (stash-touch branch) | 02-47,02-48,02-57,02-58 |
| LBL-02:30 | `game/src/ui/settings_ui.gd:540` (`Settings.Header`) | 02-37,02-38,02-39,02-40 |
| LBL-02:31 | `game/src/ui/contract_table_ui.gd:260-288,297-326` (Host/Join/IP/free- | 02-11,02-12,02-13,02-14 |
| LBL-02:32 | `game/src/ui/hud.gd:3007-3087` (`_build_map_overlay`) | 02-47,02-48,02-57,02-58 |
| LBL-02:33 | `game/src/ui/hud.gd:2493,2557` (prompt colour) | 02-47,02-48,02-57,02-58 |
| LBL-02:34 | `game/src/ui/hud.gd:1624-1638` (stash confirm glyphs) | 02-41,02-42,02-43,02-44 |
| LBL-02:35 | `game/src/ui/input_glyphs.gd:223-238` (`format_legacy`) | 02-41,02-42,02-43,02-44 |
| LBL-02:36 | `game/src/ui/input_glyphs.gd:99-147` (`link_grid` in focus_nav; `toggl | 02-41,02-42,02-43,02-44 |
| LBL-02:37 | `game/src/ui/unlock_catalog.gd` (`can_purchase`) | 02-01,02-02,02-03,02-04 |
| LBL-02:38 | `game/src/ui/art_nouveau_theme.gd:186-187,253-254` (`font_size_px`, `a | 02-25,02-40 |
| LBL-02:39 | `game/src/ui/hud.gd` (whole file, 6,847 lines) | 02-47,02-48,02-57,02-58 |
| LBL-02:40 | `game/src/ui/hud.gd:1` + `:1132` (`extends CanvasLayer`, no `layer =`) | 02-01,02-02,02-03,02-04 |
| LBL-02:41 | `game/src/ui/settings_ui.gd:180-201` (`_load_string_table`/`_label`) | 02-37,02-38,02-39,02-40 |
| LBL-02:42 | `game/src/ui/ui_strings.gd:130-139` (`st_text`/`loc` split) | PAR-24,02-11,02-12,02-13 |
| LBL-02:43 | `game/src/ui/hud.gd:3432,3437,3454,3462` (pause buttons via `_loc_uppe | 02-28,02-29,02-30,02-31 |
| LBL-02:44 | `game/src/ui/hud.gd:64` (`VERSION_STRING = "v1.5.148559"`) | 02-47,02-48,02-57,02-58 |
| LBL-02:45 | `game/src/ui/loading_screen.gd:185-202,272-279` (hidden `_bar`) | 02-23,02-24,02-25,02-26 |
| LBL-02:46 | `game/src/ui/loading_screen.gd:16-25,138-146` (spinner texture-cap) | 02-23,02-24,02-25,02-26 |
| LBL-02:47 | `game/src/ui/main_menu.gd:36,830-834` (`STARTSCREEN_LOGO_MIN_SIZE` vs  | 02-28,02-29,02-30,02-31 |
| LBL-02:48 | `game/src/ui/main_menu.gd:237-246` (backdrop `SubViewport`) | 02-28,02-29,02-30,02-31 |
| LBL-02:49 | `game/src/ui/status_icon.gd:165-166` (`UPDATE_ALWAYS` + `MSAA_2X`) | 02-01,02-02,02-03,02-04 |
| LBL-02:50 | `game/src/ui/tool_preview.gd:45-91` (`setup`) | 02-77,02-78,02-79,02-80 |
| LBL-02:51 | `game/src/ui/wardrobe_ui.gd:554,815,1183,1231,1324-1325` (locked-hint  | 02-52,02-53,02-107,04-34 |
| LBL-02:52 | `game/src/ui/mobile_touch_ui.gd` (whole file) | 02-41,02-42,02-43,02-44 |
| LBL-02:54 | `game/src/ui/hud.gd:1996-2024` (KO skull counter) | 02-47,02-48,02-57,02-58 |
| LBL-02:55 | `game/src/ui/hud.gd:2025-2035` (compass PoI atlas) | 02-41,02-42,02-43,02-44 |
| LBL-02:56 | `game/src/ui/umg_layout_builder.gd` (whole file) | 02-95,02-21 |
| LBL-02:58 | `game/src/ui/hud.gd:4938-4969` + `focus_nav.gd:33-42,178-184` (ESC sta | 02-47,02-48,02-57,02-58 |
| LBL-02:59 | `game/src/ui/wardrobe_ui.gd:1-2` (header order) | 02-52,02-53,02-107,04-34 |
| LBL-02:60 | `game/src/ui/contract_table_ui.gd:67-118` (`_unhandled_input` ESC + co | 02-11,02-12,02-13,02-14 |
| LBL-02:61 | `game/src/ui/hud.gd:2518,2571` (`custom_minimum_size.x = 340`) | 02-47,02-48,02-57,02-58 |
| LBL-02:62 | `game/src/ui/hud.gd:4142,4943,4950,4953` (`pass` bodies) | 02-47,02-48,02-57,02-58 |
| LBL-02:63 | `game/src/ui/ledger_ui.gd:102` (catalog fail-closed) | 02-01,02-02,02-03,02-04 |
| LBL-02:64 | `game/src/ui/tutorial_ui.gd:37-40` (videos blocked) | 02-28,02-29,02-30,02-31 |
| LBL-02:66 | `game/src/ui/hud.gd:3261` (`"Esteemed Colleague -"`) + `:3568` (`"NOTI | 02-47,02-48,02-57,02-58 |
| LBL-02:67 | `game/src/ui/settings_ui.gd:31,540` (tab titles) | 02-37,02-38,02-39,02-40 |
| LBL-02:68 | `game/src/ui/hud.gd:109` (`TOOL_ICON_MAP`) | 02-47,02-48,02-57,02-58 |
| LBL-02:69 | `game/src/ui/hud.gd:2038-2135` (`_build_thief_plate`) + `:5511-5523` | 02-47,02-48,02-57,02-58 |
| LBL-02:71 | `game/src/ui/hud.gd:1943-1970` (retired compass ribbon) | 02-47,02-48,02-57,02-58 |
| LBL-02:72 | `game/src/ui/main_menu.gd:88-97,114,148-155` (`--perf-matrix`/`--qa-*` | 02-28,02-29,02-30,02-31 |
| LBL-02:73 | `game/src/ui/hud.gd:64` + `game/src/ui/main_menu.gd:101,109` (sentinel | 02-28,02-29,02-30,02-31 |
| LBL-02:74 | `game/src/ui/hud.gd:6282` (`cam.get_world_3d()`) | 02-47,02-48,02-57,02-58 |
| LBL-02:242 | `game/src/ui/hud.gd:2315-2320,2359,2340,5285` (stealth holder/orb) | 02-47,02-48,02-57,02-58 |
| LBL-02:243 | `game/src/ui/hud.gd:106,5407-5434` (gem slice selection) | 02-47,02-48,02-57,02-58 |
| LBL-02:244 | `game/src/ui/hud.gd:5368-5371,5262-5266` (gem array bind) | 02-47,02-48,02-57,02-58 |
| LBL-02:245 | `game/src/ui/hud.gd:5238-5239,5495` (lit area fraction) | 02-47,02-48,02-57,02-58 |
| LBL-02:246 | `game/src/ui/hud.gd:637-698,5208-5214,6416` (sound waves) | 02-47,02-48,02-57,02-58 |
| LBL-02:247 | `game/src/ui/hud.gd:5737-5752` (guard pip atlas) | 02-47,02-48,02-57,02-58 |
| LBL-02:248 | `game/src/ui/hud.gd:5846-5925` (guard pip placement) | 02-47,02-48,02-57,02-58 |
| LBL-02:249 | `game/src/ui/hud.gd:5928-5945` (guard alert fallback) | 02-47,02-48,02-57,02-58 |
| LBL-02:250 | `game/src/ui/hud.gd:802-882,2933-3004,4170` (lockpick dial) | 02-47,02-48,02-57,02-58 |
| LBL-02:251 | `game/src/ui/hud.gd:6064-6117` (lockpick strike) | 02-47,02-48,02-57,02-58 |
| LBL-02:252 | `game/src/ui/hud.gd:6002,6112,6115,4160,4182-4187` (lockpick pick and  | 02-47,02-48,02-57,02-58 |
| LBL-02:253 | `game/src/ui/hud.gd:1904-1941` (compass strip) | 02-47,02-48,02-57,02-58 |
| LBL-02:254 | `game/src/ui/hud.gd:5755-5818,493` (compass PoI projection) | 02-47,02-48,02-57,02-58 |
| LBL-02:255 | `game/src/ui/hud.gd:2421-2575` (prompt geometry) | 02-47,02-48,02-57,02-58 |
| LBL-02:256 | `game/src/ui/hud.gd:2467,2540,6727-6730` (prompt keycaps) | 02-47,02-48,02-57,02-58 |
| LBL-02:257 | `game/src/ui/hud.gd:701-799` (reticle modes) | 02-47,02-48,02-57,02-58 |
| LBL-02:258 | `game/src/ui/hud.gd:2594-2631` (hotbar anchor) vs `BPUI_HUD.json` slot | 02-47,02-48,02-57,02-58 |
| LBL-02:259 | `game/src/ui/hud.gd:2136-2285,73` (health/objectives stack) | 02-47,02-48,02-57,02-58 |
| LBL-02:260 | `game/src/ui/hud.gd:3225-3242,4281-4303` (letter scrollbar) | 02-47,02-48,02-57,02-58 |
| LBL-02:261 | `game/src/ui/hud.gd:4427-4431` + `game/src/ui/contract_table_ui.gd:660 | 02-11,02-12,02-13,02-14 |
| LBL-02:262 | `game/src/ui/hud.gd:1709-1752` (loot label suppression) | 02-47,02-48,02-57,02-58 |
| LBL-02:263 | `game/src/ui/hud.gd:6532-6541` (player resolution) | 02-47,02-48,02-57,02-58 |
| LBL-02:264 | `game/src/ui/wardrobe_ui.gd:944-1111` (figure stage) | 02-52,02-53,02-107,04-34 |
| LBL-02:265 | `game/src/ui/wardrobe_ui.gd:994-1004,1477-1510,1461-1470` (figure fram | 02-52,02-53,02-107,04-34 |
| LBL-02:266 | `game/src/ui/wardrobe_ui.gd:1740-1758,1372-1379` (outfit cycling) | 02-52,02-53,02-107,04-34 |
| LBL-02:267 | `game/src/ui/wardrobe_ui.gd:1627-1679,1513-1543` (head resolver, idle) | 02-52,02-53,02-107,04-34 |
| LBL-02:268 | `game/src/ui/mission_prep_ui.gd:57-65` (lobby camera citation) | 02-55,02-56,04-34,02-99 |
| LBL-02:269 | `game/src/ui/mission_prep_ui.gd:973-1003,1079-1118` (moon rig, composi | 02-55,02-56,04-34,02-99 |
| LBL-02:270 | `game/src/ui/mission_prep_ui.gd:1629-1641,1523,714-726` (prep fallback | 02-55,02-56,04-34,02-99 |
| LBL-02:271 | `game/src/ui/ledger_ui.gd:24-61` (fallback contracts) | 02-01,02-02,02-03,02-04 |
| LBL-02:272 | `game/src/ui/ledger_ui.gd:200,717,426` (ledger layout) | 02-01,02-02,02-03,02-04 |
| LBL-02:276 | `game/src/ui/progression_ui.gd:182,195-204` (title, gate chrome) | 02-54 |
| LBL-02:277 | `game/src/ui/progression_ui.gd:34,343-364` + three `XpBar` copies | 02-01,02-02,02-03,02-04 |
| LBL-02:278 | `game/src/ui/contract_table_ui.gd:575-581,470-487,660` (difficulty nam | 02-11,02-12,02-13,02-14 |
| LBL-02:282 | `game/src/ui/mobile_touch_ui.gd:383-391,417,264-267` (touch dispatch) | 02-57,02-63,02-64,02-65 |
| LBL-02:285 | `game/src/ui/art_nouveau_theme.gd:350-378,757-759` (focus style, modal | 02-25,02-40 |
| LBL-02:401 | `game/src/ui/hud.gd:455` (`_slot_owned = [true, true, false, true]`) | 02-47,02-48,02-57,02-58 |
| LBL-02:402 | `game/src/ui/hud.gd:345-349` (`skull_lbl`) | 02-47,02-48,02-57,02-58 |
| LBL-02:403 | `game/src/ui/hud.gd:432,436` (`_vis_smooth = 0.2`, `_gem_amount = 0.2` | 02-47,02-48,02-57,02-58 |
| LBL-02:404 | `game/src/ui/hud.gd:418-424,1133-1136` (`_hud_build_serial`, C-4 exper | 02-47,02-48,02-57,02-58 |
| LBL-02:405 | `game/src/ui/hud.gd:1005-1069` (`TacticalMapDraw._draw` tail) | 02-47,02-48,02-57,02-58 |
| LBL-02:406 | `game/src/ui/hud.gd:1072-1118` (`_compute_bounds`, `_world_to_screen`, | 02-47,02-48,02-57,02-58 |
| LBL-02:407 | `game/src/ui/hud.gd:5030-5038` (loot counter format) | 02-47,02-48,02-57,02-58 |
| LBL-02:408 | `game/src/ui/hud.gd:5056-5074` (free-play objective template) | 02-47,02-48,02-57,02-58 |
| LBL-02:409 | `game/src/ui/hud.gd:5096-5114` (objective marks and fallbacks) | 02-47,02-48,02-57,02-58 |
| LBL-02:410 | `game/src/ui/hud.gd:5042-5047` (INF-C01 heal scope) | 02-47,02-48,02-57,02-58 |
| LBL-02:411 | `game/src/ui/hud.gd:5128-5149` (`_endgame_escape_name`) | 02-47,02-48,02-57,02-58 |
| LBL-02:412 | `game/src/ui/hud.gd:5154-5159` + `game/src/ui/map_clues_overlay.gd:292 | 02-47,02-48,02-57,02-58 |
| LBL-02:413 | `game/src/ui/contract_table_ui.gd:78-92,113-134` (raw keycodes, no pad | 02-11,02-12,02-13,02-14 |
| LBL-02:414 | `game/src/ui/contract_table_ui.gd:142-155,171-198` (panel and splash g | 02-11,02-12,02-13,02-14 |
| LBL-02:415 | `game/src/ui/contract_table_ui.gd:236-252` (difficulty index suffix) | 02-11,02-12,02-13,02-14 |
| LBL-02:416 | `game/src/ui/map_clues_overlay.gd:23-62` (paper texture and backdrop s | 02-47,02-48,02-57,02-58 |
| LBL-02:420 | `game/src/ui/map_clues_overlay.gd:172-192,318-328` (hosting and floor- | 02-47,02-48,02-57,02-58 |
| LBL-02:496 | `extracted/json/UI/HUD/BPUI_HUD.json` (154) HotbarSizeBox chain vs `ga | 02-47,02-48,02-57,02-58 |
| LBL-02:497 | `extracted/json/UI/HUD/BPUI_GearHotbar.json` (67) vs `game/src/ui/hud. | 02-47,02-48,02-57,02-58 |
| LBL-02:498 | `extracted/json/UI/HUD/BPUI_PortraitFrame.json` (14) + `BPUI_Portrait_ | 02-01,02-02,02-03,02-04 |
| LBL-02:499 | `extracted/json/UI/Compass/BPUI_CompassPOI.json` (90) + `BPUI_Compass. | 02-47,02-48,02-57,02-58 |
| LBL-02:502 | `extracted/json/UI/Progression/BPUI_Progression.json` (28) vs `game/sr | 02-54 |
| LBL-02:503 | `extracted/json/UI/Progression/BPUI_Progression_Contract.json` (63) +  | 02-54 |
| LBL-02:504 | `extracted/json/UI/CharacterCustomization/BPUI_CharacterCustomization. | 02-52,02-53,02-107,04-34 |
| LBL-02:505 | `extracted/json/UI/Progression/BPUI_Ledger.json` (28) + ItemDisplay pa | 02-01,02-02,02-03,02-04 |
| LBL-02:507 | `extracted/json/Maps/MissionLobby/MissionLobby_Geo3.json` `.116` vs `g | 02-55,02-56,04-34,02-99 |
| LBL-02:508 | `extracted/json/Character/Player/DT_CharacterOutfitsMetadata.json` (54 | 02-52,02-53,02-107,04-34 |
| LBL-02:509 | `DT_CharacterOutfitsMetadata` rows vs `game/src/ui/wardrobe_ui.gd:1372 | 02-52,02-53,02-107,04-34 |
| LBL-02:510 | `extracted/json/Art/UI/HUD/Stealth_Ball/T_stealthball_Array.json` (1)  | 02-47,02-48,02-57,02-58 |
| LBL-02:511 | `game/src/ui/hud.gd:5247,5368-5434` (gem array bind bodies) | 02-47,02-48,02-57,02-58 |
| LBL-03:45 | `game/src/core/level_loader.gd:4936-4941` + `:4867` (actors loop) | 03-02,03-20,03-36,03-37 |
| LBL-03:46 | `game/src/missions/den_interactables/den_decoration_pedestal.gd:34-59` | 03-03,03-04,03-05,03-06 |
| LBL-03:47 | `game/src/missions/den_interactables/den_decoration_pedestal.gd:5,27-3 | 03-03,03-04,03-05,03-06 |
| LBL-03:48 | `game/src/missions/den_interactables/den_decoration_pedestal.gd:52-59` | 03-03,03-04,03-05,03-06 |
| LBL-03:49 | `game/src/missions/mission_controller.gd:1869-1883` (candelabras) | 03-02,03-15,03-16,03-20 |
| LBL-03:50 | `game/src/core/level_loader.gd:4772-4795, 9291` (procedural flame supp | 03-02,03-28,04-28,04-38 |
| LBL-03:51 | `game/src/missions/mission_controller.gd:1814-1827` (`DenShadeFill`) + | 03-15,03-16,03-20,03-36 |
| LBL-03:52 | `game/src/missions/den_interactables/den_desk_lamp_area.gd:84-100` | 03-15,03-16,03-48,03-49 |
| LBL-03:53 | `game/src/missions/den_interactables/den_desk_lamp_area.gd:73-81,89-10 | 03-15,03-16,03-48,03-49 |
| LBL-03:54 | `game/src/missions/mission_controller.gd:1465-1521` vs `:1871` (`BP_To | 03-15,03-16,03-20,03-36 |
| LBL-03:55 | `game/src/missions/den_interactables/den_gramophone_area.gd:20-30` | 03-13 |
| LBL-03:56 | `game/src/core/audio_manager.gd:2668-2705` + `den_gramophone_area.gd:1 | 03-13,03-46,05-63,06-113 |
| LBL-03:57 | `game/src/missions/mission_controller.gd:3476-3488` (gramophone placem | 03-20,03-36,03-37,03-39 |
| LBL-03:58 | `game/src/missions/den_interactables/den_map_table_area.gd:10-11` | 03-18,03-19 |
| LBL-03:59 | `game/src/missions/mission_controller.gd:213,2294-2309,3326-3335` (map | 03-20,03-36,03-37,03-39 |
| LBL-03:60 | `game/src/missions/mission_controller.gd:3299-3325` (gaze thresholds + | 03-20,03-36,03-37,03-39 |
| LBL-03:61 | `game/src/missions/mission_controller.gd:3348-3375,3427-3433` (H/R hin | 03-20,03-36,03-37,03-39 |
| LBL-03:62 | `game/src/missions/mission_controller.gd:1888-1901` (ledger blue wisp) | 03-20,03-36,03-37,03-39 |
| LBL-03:63 | `game/src/missions/mission_controller.gd:1993-1996` + `vfx_manager.gd: | 03-20,03-36,03-37,03-39 |
| LBL-03:64 | `game/src/missions/den_interactables/den_telescope_area.gd:13-15` + `m | 03-20,03-36,03-37,03-39 |
| LBL-03:65 | `game/src/missions/mission_controller.gd:3129` (ponder FOV 13°) | 03-20,03-36,03-37,03-39 |
| LBL-03:66 | `game/src/missions/mission_controller.gd:2453-2553` (`DenWindowVista`) | 03-20,03-36,03-37,03-39 |
| LBL-03:67 | `game/src/missions/mission_controller.gd:2044-2066` (`DenWestWindowBlo | 03-20,03-36,03-37,03-39 |
| LBL-03:68 | `game/src/missions/mission_controller.gd:1752-1772` + `level_loader.gd | 03-02,03-20,03-36,03-37 |
| LBL-03:69 | `game/src/missions/mission_controller.gd:1465-1521` (`_setup_thieves_d | 03-20,03-36,03-37,03-39 |
| LBL-03:70 | `game/src/core/weather_profile.gd:503,202,1115,1268` + `weather_visual | PAR-10,04-4,04-7,04-9 |
| LBL-03:71 | `game/src/missions/mission_controller.gd:3210-3236` (`_aim_den_desk_sp | 03-02,03-20,03-36,03-37 |
| LBL-03:72 | `game/src/missions/mission_controller.gd:1696-1846` (hand fills) | 03-20,03-36,03-37,03-39 |
| LBL-03:73 | `game/src/missions/mission_controller.gd:2105-2124` (`_tone_down_den_s | 03-20,03-36,03-37,03-39 |
| LBL-03:74 | `game/src/core/level_loader.gd:4533-4596,5038` + `mission_controller.g | 03-02,03-20,03-36,03-37 |
| LBL-03:75 | `game/src/missions/den_interactables/den_ledger_area.gd:8` / `den_ward | 03-03,03-04,03-05,03-06 |
| LBL-03:76 | `game/src/missions/den_interactables/den_telescope_area.gd:9` (`Prompt | 03-24,03-25,03-23 |
| LBL-04:36 | `weather_profile.gd:109` `FOG_DENSITY_SCALE := 0.03` | 04-12,04-14,04-15,04-16 |
| LBL-04:37 | `weather_profile.gd:115,119` `FOG_SKY_AFFECT_FLOOR=0.80`, `VOLUMETRIC_ | PAR-10,04-4,04-7,04-9 |
| LBL-04:38 | `weather_profile.gd:121` `FOG_HAZE_LUMA_FLOOR := 0.05` + `:623-688` `f | 04-12,04-14,04-15,04-16 |
| LBL-04:39 | `weather_profile.gd:681` overcast floor `0.025` vs shared `0.05` | 04-12,04-14,04-15,04-16 |
| LBL-04:40 | `weather_profile.gd:123-125` `MOON_ENERGY_SCALE=10.0`, clamp `[0.05,1. | 04-12,04-14,04-15,04-16 |
| LBL-04:41 | `weather_profile.gd:127-135,755-759` `AMBIENT_UE_TO_GODOT=0.08`, clamp | 04-12,04-14,04-15,04-16 |
| LBL-04:42 | `weather_profile.gd:149` `IBL_AMBIENT_PORT_SCALE := 1.0` + `cubemap_lo | 04-12,04-14,04-15,04-16 |
| LBL-04:43 | `weather_profile.gd:159` `NIGHT_EXPOSURE := 1.15` | 04-12,04-14,04-15,04-16 |
| LBL-04:44 | `weather_profile.gd:172,899-903` `BLOOM_TO_GLOW := 0.02` | 04-12,04-14,04-15,04-16 |
| LBL-04:45 | `weather_profile.gd:545-549` `fog_height_density()` = `height_falloff  | 04-12,04-14,04-15,04-16 |
| LBL-04:46 | `weather_profile.gd:1111-1129` volumetric fog block | 03-20,03-36,03-37,03-39 |
| LBL-04:47 | `weather_profile.gd:511-516` `is_night_preset()` + `:502-503` `is_indo | 04-12,04-14,04-15,04-16 |
| LBL-04:48 | `weather_profile.gd:792-798` `saturation()` precedence | 04-12,04-14,04-15,04-16 |
| LBL-04:49 | `weather_profile.gd:801-805` `brightness()` = `gain_midtones[0]` clamp | 04-12,04-14,04-15,04-16 |
| LBL-04:50 | `weather_profile.gd:825-889` `build_shadow_toe_lut()` | 03-02,03-28,04-12,04-14 |
| LBL-04:51 | `weather_profile.gd:1073-1079` indoor fog-energy compensation (Den) | 04-12,04-14,04-15,04-16 |
| LBL-04:52 | `weather_profile.gd:188-194,1262-1283` glow tiers (Den vs non-Den) | 04-12,04-14,04-15,04-16 |
| LBL-04:53 | `weather_visuals.gd:115-125,140-142` night-sky constants (`0.80`, `2.0 | PAR-10,04-4,04-7,04-9 |
| LBL-04:54 | `weather_visuals.gd:373` overcast radiance cap `700.0`, target `0.325` | PAR-10,04-4,04-7,04-9 |
| LBL-04:55 | `weather_visuals.gd:406-411` moon halo `0.45`, overcast scale `0.45*cl | PAR-10,04-4,04-7,04-9 |
| LBL-04:56 | `weather_visuals.gd:418` moon disc energy `clamp(0.3+0.5*bright,0.25,2 | PAR-10,04-4,04-7,04-9 |
| LBL-04:57 | `weather_visuals.gd:187-191` `moon_diameter_deg()` + `:95-98` constant | PAR-10,04-4,04-7,04-9 |
| LBL-04:58 | `weather_visuals.gd:421-429` stars `bright/8 × MIDNIGHT_CLEAR_STAR_SCA | PAR-10,04-4,04-7,04-9 |
| LBL-04:59 | `weather_visuals.gd:431-475` clouds: `haze=clamp(opacity*0.18,0,max)`, | PAR-10,04-4,04-7,04-9 |
| LBL-04:60 | `weather_visuals.gd:214-246` `horizon_color_of`/`zenith_color_of` fall | PAR-10,04-4,04-7,04-9 |
| LBL-04:61 | `tat_sky.gdshader:97` gradient `pow(1-up,1.4)`; `:103` zenith floor; ` | PAR-10,PAR-11,PAR-12,PAR-13 |
| LBL-04:64 | `weather_profile.gd:529-533` `moon_source_angle()` clamp `[0,90]` | 04-12,04-14,04-15,04-16 |
| LBL-04:65 | `weather_profile.gd:711-742` `moon_basis()` | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-04:66 | `weather_profile.gd:1085-1088` `fog_height=0.0` fixed | 04-12,04-14,04-15,04-16 |
| LBL-04:67 | `weather_profile.gd:491-496` `fog_sun_scatter()` = luminance of direct | 04-12,04-14,04-15,04-16 |
| LBL-04:68 | `weather_profile.gd:906-963` rain domain (`rain_intensity_01`) | PAR-10,PAR-11,PAR-12,PAR-13 |
| LBL-04:69 | `weather_visuals.gd:565-664` `make_rain()` particle counts/streaks | PAR-10,04-4,04-7,04-9 |
| LBL-04:70 | `weather_visuals.gd:670-742` rain occlusion grid 8×8, probes to `from_ | PAR-10,04-4,04-7,04-9 |
| LBL-04:71 | `weather_visuals.gd:747-791` lens rain (`tat_lens_rain.gdshader`) | PAR-10,04-4,04-7,04-9 |
| LBL-04:72 | `tools/parse_weather.py` (producer, consumed by domain) | PAR-10,PAR-11,PAR-12,PAR-13 |
| LBL-04:73 | `mission_controller.gd:1540,1548` `_apply_level_atmosphere()` second e | 03-20,03-36,03-37,03-39 |
| LBL-04:74 | `mission_controller.gd:427-431` Guildhall volumetric overwrite | 03-20,03-36,03-37,03-39 |
| LBL-04:75 | `main_menu.gd:471-477` menu sky handled after `apply_sky` | 02-28,02-29,02-30,02-31 |
| LBL-04:76 | `mission_prep_ui.gd:872-876` prep stage | 02-55,02-56,04-34,02-99 |
| LBL-04:77 | `level_loader.gd:1894` `get_material_for_ue()` null-info path | 03-02,03-28,04-28,04-38 |
| LBL-04:78 | `level_loader.gd:2127` emissive texture energy `2.2` hard-coded | 03-02,03-28,04-28,04-38 |
| LBL-04:79 | `level_loader.gd:2055-2074` HDR neon path (`plain_hdr_tint`) | 03-02,03-28,04-28,04-38 |
| LBL-04:80 | `level_loader.gd:1067-1139` `_apply_ue_pbr_params` (roughness/metallic | 03-02,03-28,04-28,04-38 |
| LBL-04:81 | `level_loader.gd:1326-1373` `_apply_ue_render_flags` + `:1383-1394` fo | 03-02,03-28,04-28,04-38 |
| LBL-04:82 | `level_loader.gd:1430-1619` emissive application + cream fix | 03-02,03-28,04-28,04-38 |
| LBL-04:83 | `level_loader.gd:1622-1735` `_build_glass_material` + `tat_glass.gdsha | 03-02,03-28,04-28,04-38 |
| LBL-04:84 | `level_loader.gd:1748-1828` masked-opacity albedo composition | 03-02,03-28,04-28,04-38 |
| LBL-04:85 | `level_loader.gd:1836-1891` `_build_beam_material` + `tat_beam.gdshade | 03-02,03-28,04-28,04-38 |
| LBL-04:86 | `level_loader.gd:1467-1507,1605-1614` emissive caps + two-tone | 03-02,03-28,04-28,04-38 |
| LBL-04:87 | `level_loader.gd:10100-10119` scale clamp `[0.05,40]` in `_dict_to_tra | 03-02,03-28,04-28,04-38 |
| LBL-04:88 | `level_loader.gd:10043-10125` `_dict_to_transform` basis/scale convent | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-04:89 | `level_loader.gd:10152-10168` `beam_card_transform` | 03-02,03-28,04-28,04-38 |
| LBL-04:90 | `level_loader.gd:10254-10257` spot/directional aim `rotate_object_loca | 03-02,03-28,04-28,04-38 |
| LBL-04:91 | `level_loader.gd:462-468` `light_energy_for_intensity` (sqrt+tanh, med | 03-02,03-28,04-28,04-38 |
| LBL-04:92 | `level_loader.gd:9531,9660` `_ground_wet` resolved per load | 03-02,03-28,04-28,04-38 |
| LBL-04:93 | `level_loader.gd:6201-6256` `_build_fog_volumes` (FogVolume density) | 03-02,03-28,04-28,04-38 |
| LBL-04:94 | `level_loader.gd:8699-8778` RectLight → omni+quad | 03-02,03-28,04-28,04-38 |
| LBL-04:95 | `level_loader.gd:9299-9361` `_build_post_process_gi_fills` (LumenSkyli | 03-02,03-28,04-28,04-38 |
| LBL-04:96 | `level_loader.gd:2347-2403` light-shaft material override in `_get_mes | 03-02,03-28,04-28,04-38 |
| LBL-04:97 | `level_loader.gd:2266-2337` `_split_guildhall_sign_mesh` | 03-02,03-28,04-28,04-38 |
| LBL-04:98 | `level_loader.gd:2627-2673` `_bind_glb_materials` + `:2665-2673` null- | 03-02,03-28,04-28,04-38 |
| LBL-04:99 | `level_loader.gd:6328,6637,9215-9217` `material_override` sites | 03-02,03-28,04-28,04-38 |
| LBL-04:102 | `level_loader.gd:10414-10551` landscape layered material | 03-02,03-28,04-28,04-38 |
| LBL-04:106 | `level_loader.gd:2453-2512` heuristic collision fallback (`aabb` mode  | 03-02,03-28,04-28,04-38 |
| LBL-04:107 | `level_loader.gd:2469-2512` + `:5925-6076` collider emission (no live  | 03-02,03-28,04-28,04-38 |
| LBL-04:108 | `game/src/ai/nav_runtime.gd:200-211,364-374` NavigationLink3D endpoint | 06-92,07-08,07-07,08-10 |
| LBL-04:111 | `weather_profile.gd:379-410` GI/AO approximations (SSIL/SSAO/SDFGI) | 04-12,04-14,04-15,04-16 |
| LBL-04:112 | `weather_profile.gd:1119-1129` (see volumetric row) + `:1284-1290` SSR | 04-12,04-14,04-15,04-16 |
| LBL-04:125 | `game_state.gd` (persistence-relevant seams) | 03-41,03-42,07-13,07-21 |
| LBL-04:126 | `save_system.gd` (contracts) | 07-43,05-46,05-47,05-48 |
| LBL-04:127 | `game_data.gd` (weather/lighting seams only) | 06-57,06-50 |
| LBL-04:129 | `audio_wwise.gd` / `audio_control.gd` / `audio_capture.gd` / `vo_direc | PAR-31 |
| LBL-04:130 | `weather_profile.gd:296-307` preset load fail-closed + cache | 04-12,04-14,04-15,04-16 |
| LBL-04:131 | `weather_profile.gd:1053-1055` `apply_environment` partial-apply contr | 04-12,04-14,04-15,04-16 |
| LBL-04:132 | `level_loader.gd:9531/9660` `_ground_wet` set in both sync+async paths | 03-02,03-28,04-28,04-38 |
| LBL-04:133 | `level_loader.gd:214-227` transform accounting vars | 03-02,03-28,04-28,04-38 |
| LBL-04:134 | `weather_visuals.gd:343-517` `make_sky` parameter assembly order | PAR-10,04-4,04-7,04-9 |
| LBL-04:135 | `weather_profile.gd:1186-1189` `background_color` → BG_COLOR then `app | 04-12,04-14,04-15,04-16 |
| LBL-04:136 | `level_loader.gd:10202` `Color(1.0,0.85,0.62)` default light colour | 03-02,03-28,04-28,04-38 |
| LBL-04:137 | `level_loader.gd:10212` DirectionalLight energy 0.45 hard-coded | 03-02,03-28,04-28,04-38 |
| LBL-04:271 | `level_loader.gd:5925-6004` `_add_collider` drop path | 03-02,03-28,04-28,04-38 |
| LBL-04:272 | `level_loader.gd:6012-6064` `_add_collider_shapes` + `:6145-6179` `che | 03-02,03-28,04-28,04-38 |
| LBL-04:273 | `level_loader.gd:337-360,4270-4286` budget partition constants + FTUE  | 03-02,03-28,04-28,04-38 |
| LBL-04:274 | `level_loader.gd:8162-8450` `_finalize` print coverage (closes :214-22 | 03-02,03-28,04-28,04-38 |
| LBL-04:275 | `level_loader.gd:10043-10125` `_dict_to_transform` malformed/clamp/mir | 03-02,03-28,04-28,04-38 |
| LBL-04:276 | `level_loader.gd:2469-2512` `_heuristic_shape` + `:2520-2566` `_fill_a | 03-02,03-28,04-28,04-38 |
| LBL-04:277 | `level_loader.gd:6076-6142` `_count_collision_path` / `_count_heuristi | 03-02,03-28,04-28,04-38 |
| LBL-04:278 | `level_loader.gd:6787-6872` `_merge_candidate` gates | 03-02,03-28,04-28,04-38 |
| LBL-04:279 | `level_loader.gd:6957-7108` `_build_merge_cell_mesh` + `:7172-7199` `_ | 03-02,03-28,04-28,04-38 |
| LBL-04:280 | `level_loader.gd:7295-7535` curb ribbons (`_build_one_curb_ribbon`, `_ | 03-02,03-28,04-28,04-38 |
| LBL-04:281 | `level_loader.gd:8935-9255` Niagara spawn body (`_emit_niagara`-equiva | 03-02,03-28,04-28,04-38 |
| LBL-04:282 | `mission_prep_ui.gd:939-963` `_apply_stage_grade` vs `weather_profile. | 02-55,02-56,04-12,04-14 |
| LBL-04:283 | `mission_prep_ui.gd:1079-1118` `_aim_stage_moon_and_key` + `:1034-1071 | 02-55,02-56,04-34,02-99 |
| LBL-04:378 | `game/src/core/level_loader.gd:2430-2434` + `:6676-6736` | 03-02,03-28,04-28,04-38 |
| LBL-04:392 | `game_data.gd:1285-1330` `_load_missions` | 06-57,06-50 |
| LBL-04:393 | `game_data.gd:1348-1390` `_load_clues` | 06-57,06-50 |
| LBL-04:394 | `game_data.gd:1272-1282` `_match_durations_of` | 06-57,06-50 |
| LBL-04:395 | `game_data.gd:1244-1263` `_mission_map_id` | 06-57,06-50 |
| LBL-04:396 | `game_data.gd:1546-1551`, `:1640` | 06-57,06-50 |
| LBL-04:397 | `game_data.gd:1668` `reachable` gate | 06-57,06-50 |
| LBL-04:398 | `game_data.gd:163-170` `_load_json` | 06-57,06-50 |
| LBL-04:421 | `audio_manager.gd:1172-1197` vs `audio_wwise.gd:559-575` | PAR-31,03-46,05-63,06-113 |
| LBL-04:422 | `audio_wwise.gd:536-551` curve unit normalisation | PAR-31 |
| LBL-04:423 | `audio_wwise.gd:1371-1415` master chain | PAR-31 |
| LBL-04:424 | `audio_wwise.gd:442-463` send routing | PAR-31 |
| LBL-04:435 | `auto_exposure.gd:149-162` `step` | 04-12,04-14,04-15,04-16 |
| LBL-04:508 | `game_data.gd:1-1193` (contracts/loot/briefing loaders) | 06-57,06-50 |
| LBL-04:509 | `game_data.gd:257-372` (`_load_curves`, `_load_tables_from_dir`, `_sto | 06-57,06-50 |
| LBL-04:510 | `game_data.gd:176-254` (abilities/timelines loaders) | 06-57,06-50 |
| LBL-04:511 | `game_data.gd:540-567` (`get_surface_loudness`) | 06-57,06-50 |
| LBL-04:512 | `game_data.gd:718-742` (`_load_contract_strings`) | 06-57,06-50 |
| LBL-04:513 | `game_data.gd:1090-1107` (`get_match_duration`) | 06-57,06-50 |
| LBL-04:514 | `game_data.gd` (whole file, 1817 lines) | 06-57,06-50 |
| LBL-04:518 | `vfx/niagara_params.gd:321-394` (`prepare`/`resolve`) | 04-72,04-71 |
| LBL-04:519 | `vfx/niagara_params.gd:399-526` (`decode_override`, `_load_file`) | 04-72,04-71 |
| LBL-04:520 | `vfx/niagara_params.gd:143-174` (`EVENT_GATED_SYSTEMS`, 30 rows) | 04-72,04-71 |
| LBL-04:521 | `vfx/niagara_params.gd:132` (`TINT_CHAIN`) vs `:62-112` (`PARAM_STATUS | 04-72,04-71 |
| LBL-04:522 | `vfx/niagara_params.gd:117-127` (`SKIPPED_REF_STATUS`) | 04-72,04-71 |
| LBL-04:523 | `vfx/niagara_library.gd:84-260` (`ensure_loaded`) | 04-69,04-78,04-74,04-75 |
| LBL-04:524 | `vfx/niagara_library.gd:341-357` (`_pick_material_colour`) | 04-69,04-78,04-74,04-75 |
| LBL-04:525 | `vfx/niagara_library.gd:305-319` (`fallback_tint`) | 04-69,04-78,04-74,04-75 |
| LBL-04:526 | `vfx/sprite_tokens.gd` (full, 192 lines) | PAR-17,04-67,04-73 |
| LBL-04:527 | `vfx/sprite_masks.gd` (full, 109 lines) | 04-73,05-63 |
| LBL-04:528 | `vfx/level_niagara_culler.gd` (full, 127 lines) | 04-77,03-08 |
| LBL-04:529 | `level_loader.gd:8905-8930` (`niagara_instance_size`) | 03-02,03-28,04-28,04-38 |
| LBL-04:530 | `level_loader.gd:8933-9255` (`_spawn_level_niagara`) | 03-02,03-28,04-28,04-38 |
| LBL-04:531 | `level_loader.gd:9273-9284` (`_niagara_param_colour`) | 03-02,03-28,04-28,04-38 |
| LBL-04:532 | `level_loader.gd:9215` (`material_override` on MultiMeshInstance3D) | 03-02,03-28,04-28,04-38 |
| LBL-04:536 | `audio_manager.gd:1172-1197` (`_apply_authored_attenuation`) vs `audio | PAR-31,03-46,05-63,06-113 |
| LBL-04:537 | `audio_manager.gd:1-484` (head: pins, trims, state) | 03-12,PAR-22,PAR-31,03-46 |
| LBL-04:540 | `audio_wwise.gd:620-849` (events/emitters/VO index surface) | PAR-31 |
| LBL-04:541 | `audio_wwise.gd:853-1367` (stats + parsing) | PAR-31 |
| LBL-04:542 | `audio_wwise.gd:1368-1676` (master chain, sends, unit fit, helpers) | PAR-31 |
| LBL-04:549 | FTUE 30,873-shape measurement (leftover from completion pass) | 03-02,03-28,04-28,04-38 |
| LBL-05:10 | `thief_character.gd:276-281, 2152-2159` locomotion speeds are free `@e | 02-59,05-01,05-02,05-03 |
| LBL-05:11 | `thief_character.gd:39-57, 1271-1278` capsule/eye hybrid provenance | 02-59,05-01,05-02,05-03 |
| LBL-05:12 | `thief_character.gd:24-32, 147` world FOV hardcodes 16:9 vertical 54.5 | 02-59,05-01,05-02,05-03 |
| LBL-05:13 | `thief_character.gd:148, 2182-2184` sprint FOV +4.0° | 02-59,05-01,05-02,05-03 |
| LBL-05:14 | `thief_character.gd:64-66, 2030-2040` procedural lean | 02-59,05-01,05-02,05-03 |
| LBL-05:15 | `thief_character.gd:75-132, 2808-2942` step-up/step-down calibration c | 02-59,05-01,05-02,05-03 |
| LBL-05:16 | `thief_character.gd:168-169, 1418-1424, 2132-2143` sprint stamina hyst | 02-59,05-01,05-02,05-03 |
| LBL-05:17 | `thief_character.gd:2160-2179, 4254-4285, 4288-4316, 4651-4703` stamin | 02-59,05-01,05-02,05-03 |
| LBL-05:18 | `thief_character.gd:2178-2179` stamina regen has no cooldown delay | 02-59,05-01,05-02,05-03 |
| LBL-05:19 | `thief_character.gd:736-745` per-character stat mods ignored | 02-59,05-01,05-02,05-03 |
| LBL-05:20 | `thief_character.gd:1486-1504, 1585-1598, 1733-1754, 1802-1838` `get_t | 02-59,05-01,05-02,05-03 |
| LBL-05:21 | `thief_character.gd:1733-1735, 1802-1838` loadout availability never c | 02-59,05-01,05-02,05-03 |
| LBL-05:22 | `thief_character.gd:1734, 1772, 1891-1893` blackjack is a slotless fal | 02-59,05-01,05-02,05-03 |
| LBL-05:23 | `thief_character.gd:3787-3825, 3930, 3809, 3823` ability-key grapple b | 02-59,05-01,05-02,05-03 |
| LBL-05:24 | `thief_character.gd:1505-1514, 1775-1795` zipwire tap/hold semantics i | 02-59,05-01,05-02,05-03 |
| LBL-05:25 | `thief_character.gd:3847-3883` zipwire anchor validation heuristics in | 02-59,05-01,05-02,05-03 |
| LBL-05:26 | `thief_character.gd:3899-3933` zipwire stun-on-target missing | 02-59,05-01,05-02,05-03 |
| LBL-05:27 | `thief_character.gd:2084-2118, 390-402` grapple travel/vault constants | 02-59,05-01,05-02,05-03 |
| LBL-05:28 | `thief_character.gd:152-166, 3924-3930` wire cooldown primary and upgr | 02-59,05-01,05-02,05-03 |
| LBL-05:31 | `thief_character.gd:6236-6325` held-input smoke trajectory preview | 02-59,05-01,05-02,05-03 |
| LBL-05:32 | `thief_character.gd:581, 3936-3997` slithersap teleports a puddle inst | 02-59,05-01,05-02,05-03 |
| LBL-05:33 | `thief_character.gd:4530-4603, 586-590` pickpocket fairy model replace | 02-59,05-01,05-02,05-03 |
| LBL-05:34 | `thief_character.gd:4170-4193` fairy target selection has no lineage c | 02-59,05-01,05-02,05-03 |
| LBL-05:35 | `thief_character.gd:1601-1607, 1533-1541` thief-vision granted by thre | 02-59,05-01,05-02,05-03 |
| LBL-05:36 | `thief_character.gd:4345-4357` heightened senses implemented as a manu | 02-59,05-01,05-02,05-03 |
| LBL-05:37 | `thief_character.gd:620-622, 4254-4285` dash constants and requirement | 02-59,05-01,05-02,05-03 |
| LBL-05:38 | `thief_character.gd:628-630, 4311-4316` dodge distance/cooldown/direct | 02-59,05-01,05-02,05-03 |
| LBL-05:39 | `thief_character.gd:4319-4327` air-dodge upward boost invented | 02-59,05-01,05-02,05-03 |
| LBL-05:40 | `thief_character.gd:2189-2191` jump ignores authored blocked tags | 02-59,05-01,05-02,05-03 |
| LBL-05:41 | `thief_character.gd:3226-3238, 4330-4342` climb-down speeds/look inven | 02-59,05-01,05-02,05-03 |
| LBL-05:42 | `thief_character.gd:870-896` + `character_movement.json` surface_wall_ | 02-59,05-01,05-02,05-03 |
| LBL-05:43 | `thief_character.gd` (absence) vs `CharMoveComp._scrambleEnabled` | 02-59,05-01,05-02,05-03 |
| LBL-05:44 | `thief_character.gd:3161-3256` wall-climb authored constraints ignored | 02-59,05-01,05-02,05-03 |
| LBL-05:45 | `thief_character.gd:3104-3128` mantle variant selection reduced to hei | 02-59,05-01,05-02,05-03 |
| LBL-05:46 | `thief_character.gd:2067-2080` mantle movement is a position lerp | 02-59,05-01,05-02,05-03 |
| LBL-05:47 | `thief_character.gd:953-1003` blanket fall immunity + invented chain l | 02-59,05-01,05-02,05-03 |
| LBL-05:48 | `thief_character.gd:1014-1037, 2240-2274` landing/sprint-panting stimu | 02-59,05-01,05-02,05-03 |
| LBL-05:49 | `thief_character.gd:1174-1244, 2002-2013` downed presentation: prone f | 02-59,05-01,05-02,05-03 |
| LBL-05:50 | `thief_character.gd:1156-1158, 1247-1266` post-revive cooldown is a de | 02-59,05-01,05-02,05-03 |
| LBL-05:51 | `thief_character.gd:2430-2464` shock debuff stored, never applied; mon | 02-59,05-01,05-02,05-03 |
| LBL-05:52 | `thief_character.gd:3795-3809, 3739-3752` disguise toggle/steal confla | 02-59,05-01,05-02,05-03 |
| LBL-05:53 | `thief_character.gd:3810-3825, 403` astral/Moth ability invented | 02-59,05-01,05-02,05-03 |
| LBL-05:54 | `animation_library.gd:166, 177-182` + `thief_character.gd:5217-5228` w | 02-59,05-01,05-02,05-03 |
| LBL-05:57 | `anim_notify.gd:86-93, 5621-5631 (thief)` blackjack contact timing is  | 05-62 |
| LBL-05:58 | `thief_character.gd:428-445, 3326-3398` lockpick hand stand-in | 02-59,05-01,05-02,05-03 |
| LBL-05:59 | `thief_character.gd:143` hold-interact duration 0.45 s unevidenced | 02-59,05-01,05-02,05-03 |
| LBL-05:60 | `thief_character.gd:2388-2400` ward-slow hook values unverified in-lan | 02-59,05-01,05-02,05-03 |
| LBL-05:61 | `thief_character.gd:1930-1946` co-op broadcast is pose-only | 02-59,05-01,05-02,05-03 |
| LBL-05:62 | `thief_character.gd:3932, 3975, 4285, 4316, 4556, 4570, 4666` + `smoke | 02-59,05-01,05-02,05-03 |
| LBL-05:63 | `thief_character.gd:23, 5685-5735, 6360-6366` procedural fallback rig  | 02-59,05-01,05-02,05-03 |
| LBL-05:171 | `game/src/core/input_actions.gd:968-977` vs `thief_character.gd:1549-1 | 02-59,05-01,05-02,05-03 |
| LBL-05:173 | `game/src/core/input_context.gd:241-242,34-61` vs `extracted/json/Game | 02-59,05-01,05-02,05-03 |
| LBL-05:174 | `game/src/player/thief_character.gd:24-35,147-148,2182-2184` vs `BP_Pl | 02-59,05-01,05-02,05-03 |
| LBL-05:175 | `game/src/player/thief_character.gd:251-260,3292-3311,3448-3459` vs `D | 02-59,05-01,05-02,05-03 |
| LBL-05:176 | `thief_character.gd:2246-2252,2269-2274` vs `DA_LoudnessModifiers` + ` | 02-59,05-01,05-02,05-03 |
| LBL-05:177 | `thief_character.gd:350-351,1156-1158,1247-1263` vs `GE_PostReviveCool | 02-59,05-01,05-02,05-03 |
| LBL-05:178 | `game/src/interact/loot_inventory.gd:50-57,176-211` vs `GE_CarryingLar | 02-59,05-01,05-02,05-03 |
| LBL-05:179 | `game/src/interact/slip_puddle.gd:99-117` vs `BP_MagicSlime_PuddleClus | 07-52,07-53,07-54,07-55 |
| LBL-05:180 | `game/src/interact/loot_inventory.gd` (absence) + `game_state.gd:485-5 | 03-20,03-36,03-37,03-39 |
| LBL-05:181 | `game/src/core/net_manager.gd:189-205,343-360,501-534` + `thief_charac | 02-13,02-17,02-59,05-01 |
| LBL-06:34 | `game/src/ai/statetree/shadow_runner.gd:46-48`, `guard_bindings.gd:197 | 06-08,06-10,06-11,06-14 |
| LBL-06:35 | `game/src/devices/alarm_eye.gd:265-271,248-262` (whole file: no rotati | PAR-14,06-17,06-18,06-19 |
| LBL-06:36 | `game/src/ai/guard_ai.gd:2006-2007,2298-2299,2365-2366` vs `1391-1407` | 06-08,06-10,06-11,06-14 |
| LBL-06:37 | `game/src/devices/ward_zone.gd` (no interact/prompt anywhere) | 06-84,06-85,06-86,06-107 |
| LBL-06:38 | `game/src/devices/security_turret.gd:224-225,753-781`; `alarm_eye.gd:1 | PAR-14,06-17,06-18,06-19 |
| LBL-06:39 | `game/src/devices/security_turret.gd:754,895`; `alarm_eye.gd:275` | PAR-14,06-17,06-18,06-19 |
| LBL-06:40 | `game/src/devices/alarm_eye.gd:314-334,229` | 06-31,06-43,06-81,06-82 |
| LBL-06:41 | `game/src/devices/alarm_eye.gd:248-262` | PAR-14,06-17,06-18,06-19 |
| LBL-06:42 | `game/src/devices/security_turret.gd:216,648` | PAR-14,06-17,06-18,06-19 |
| LBL-06:43 | `game/src/devices/security_turret.gd:608-618` | PAR-14,06-17,06-18,06-19 |
| LBL-06:44 | `game/src/devices/security_turret.gd:645-665` | PAR-14,06-08,06-10,06-11 |
| LBL-06:45 | `game/src/devices/security_turret.gd:832-851,957-965` | PAR-14,06-17,06-18,06-19 |
| LBL-06:46 | `game/src/devices/security_turret.gd:1012-1023` | PAR-14,06-17,06-18,06-19 |
| LBL-06:47 | `game/src/devices/security_turret.gd:336-416` (no collider built) | PAR-14,06-17,06-18,06-19 |
| LBL-06:48 | `game/src/devices/turret_projectile.gd:279-301` | 06-70 |
| LBL-06:49 | `game/src/ai/civilian_npc.gd:90-97,515-537,695-696` | 06-90,06-91,05-56,05-63 |
| LBL-06:50 | `game/src/ai/civilian_npc.gd:620-625` | 06-08,06-10,06-11,06-14 |
| LBL-06:51 | `game/src/ai/guard_ai.gd:2291-2317` | 06-08,06-10,06-11,06-14 |
| LBL-06:52 | `game/src/ai/guard_ai.gd:167-173,1667,175-183` | 06-08,06-10,06-11,06-14 |
| LBL-06:53 | `game/src/ai/hearing_data.gd:414-425` | 05-61,06-15,06-44,06-61 |
| LBL-06:54 | `game/src/devices/device_layer.gd:34-36,620-638` | 06-73,06-105,06-118,06-98 |
| LBL-06:55 | `game/src/devices/device_layer.gd:208-300` | 06-73,06-105,06-118,06-98 |
| LBL-06:56 | `game/src/devices/security_beam.gd:102-109` + producer `devices_runtim | 06-87,06-88,06-89 |
| LBL-06:57 | `game/src/ai/guard_roster.gd:10-22`; `guard_ai.gd:228-231` | 06-08,06-10,06-11,06-14 |
| LBL-06:58 | `game/src/ai/nav_steering.gd:13-21,161-190`; `nav_runtime.gd:109-113` | 06-92,07-08,07-07,08-10 |
| LBL-06:59 | `game/src/devices/security_turret.gd:61-65,932-936` | PAR-14,06-17,06-18,06-19 |
| LBL-06:60 | `game/src/devices/security_turret.gd:74-78` vs `918-921` | 06-21,PAR-14,06-17,06-18 |
| LBL-06:61 | `game/src/devices/security_turret.gd:997-1005` | PAR-14,06-17,06-18,06-19 |
| LBL-06:62 | `game/src/devices/security_turret.gd:35,274-275`; `alarm_eye.gd:23,138 | PAR-14,06-17,06-18,06-19 |
| LBL-06:63 | `game/src/devices/security_turret.gd:952` | PAR-14,06-08,06-10,06-11 |
| LBL-06:64 | `game/src/devices/alarm_eye.gd:397,391-392`; `213` | 06-31,06-43,06-81,06-82 |
| LBL-06:65 | `game/src/devices/alarm_eye.gd:421-426` | 06-31,06-43,06-81,06-82 |
| LBL-06:66 | `game/src/devices/security_beam.gd:135-143,286-308` | 06-87,06-88,06-89 |
| LBL-06:68 | `game/src/devices/ward_zone.gd:478-489` | 06-84,06-85,06-86,06-107 |
| LBL-06:69 | `game/src/ai/reaction_roles.gd:93-98` | 06-01,06-02,06-03,06-04 |
| LBL-06:70 | `game/src/ai/guard_ai.gd:1797,1879,2001` | 06-08,06-10,06-11,06-14 |
| LBL-06:71 | `game/src/ai/hearing_occlusion.gd:33-43,540-557` | 06-53,06-54,06-55,06-56 |
| LBL-06:73 | `game/src/ai/statetree/guard_bindings.gd:40` ; `events.gd:65` | 06-08,06-10,06-11,06-14 |
| LBL-06:74 | `game/src/stealth/light_probe.gd:198,211` | 06-23,07-61 |
| LBL-06:75 | `game/src/ai/sight_model.gd:110-115` | 06-23 |
| LBL-06:76 | `game/src/ai/nav_runtime.gd:56-58` | 06-92,07-08,07-07,08-10 |
| LBL-06:159 | `game/src/ai/statetree/coverage.gd:249-258` vs `bindings.gd:261-287,65 | 06-78,06-76,06-79 |
| LBL-06:160 | `game/src/ai/statetree/coverage.gd:89-116,179-246` | 06-78,06-76,06-79 |
| LBL-06:161 | `game/src/ai/statetree/coverage.gd:320-343` | 06-75,06-76,06-77,06-78 |
| LBL-06:163 | `game/src/ai/statetree/trace.gd:59-70,196` consumer `shadow_runner.gd: | 06-75,06-76,06-77,06-80 |
| LBL-07:26 | `game/src/core/save_system.gd:1704` (`bank_payout`, consumed via `miss | 07-30,07-31,07-32,07-33 |
| LBL-07:27 | `game/src/interact/loot_inventory.gd:426-486` (`build_payout`: `origin | 07-30,07-31,07-32,07-33 |
| LBL-07:28 | `game/src/interact/loot_inventory.gd:443-444` + `game/src/core/game_st | 03-41,03-42,07-13,07-21 |
| LBL-07:29 | `game/src/missions/mission_controller.gd:161,639-…` (`_payout_applied` | 03-20,03-36,03-37,03-39 |
| LBL-07:30 | `game/src/missions/mission_controller.gd:338-394` (`_on_coop_run_resol | 03-20,03-36,03-37,03-39 |
| LBL-07:31 | `game/src/missions/mission_controller.gd:7241-7244,6779,6790-6811` + ` | 02-13,02-17,03-20,03-36 |
| LBL-07:32 | `game/src/interact/loot_container.gd:241-248,678-729` (`configure` rea | 02-59,06-46,07-20,07-26 |
| LBL-07:33 | `game/src/interact/loot_container.gd:450-495` (`get_interact_secondary | 02-59,06-46,07-20,07-26 |
| LBL-07:34 | `game/src/interact/loot_container.gd:724` (`l.requires_hold_take = cla | 02-59,06-46,07-20,07-26 |
| LBL-07:35 | `game/src/interact/loot_container.gd:728-729` (`l.global_position = ma | 02-59,06-46,07-20,07-26 |
| LBL-07:37 | `game/src/interact/loot_inventory.gd:12-19,95-100` (slot costs) + `loo | 07-30,07-31,07-32,07-33 |
| LBL-07:38 | `game/src/interact/loot_inventory.gd:432-444` (difficulty loot multipl | 02-10,07-30,07-31,07-32 |
| LBL-07:39 | `game/src/core/game_state.gd:1221-1227` (`compute_stealth_bonus_multip | 03-41,03-42,07-13,07-21 |
| LBL-07:40 | `game/src/missions/mission_controller.gd:5826-5843` (`_audit_loot_econ | 03-20,03-36,03-37,03-39 |
| LBL-07:41 | `game/src/missions/mission_controller.gd:5517-5520` (six hand-placed f | 03-20,03-36,03-37,03-39 |
| LBL-07:42 | `game/src/interact/swinging_door.gd:30-33,556` (90° / 0.4 s) + `game/s | 02-59,07-01,07-02,07-03 |
| LBL-07:43 | `game/src/interact/lockable_door.gd:121-368` (whole class) | 02-59,07-01,07-02,07-03 |
| LBL-07:44 | `game/src/interact/swinging_door.gd:344-372,338-341` (`open_angle_deg` | 02-59,07-01,07-02,07-03 |
| LBL-07:45 | `game/src/interact/escape_gate.gd:284-307` (`_on_body_entered`) + `mis | 07-45,07-46,07-47,07-49 |
| LBL-07:46 | `game/src/missions/mission_controller.gd:6180-6182` (legacy escape fal | 03-20,03-36,03-37,03-39 |
| LBL-07:47 | `game/src/missions/mission_controller.gd:6557-6562,6509-6511` (`_start | 03-20,03-36,03-37,03-39 |
| LBL-07:48 | `game/src/interact/loot_container.gd:291-302` + `swinging_door.gd:210- | PAR-01,PAR-02,PAR-03,PAR-04 |
| LBL-07:49 | `game/src/interact/loot_container.gd:172-176,291-298` + `swinging_door | 02-59,06-46,07-01,07-02 |
| LBL-07:50 | `game/src/interact/world_pickup.gd:31-39,168-176` (ammo refill) + `:15 | 07-73,07-74,07-75 |
| LBL-07:51 | `game/src/interact/thrown_bottle.gd:35,45-51,60` (`angular_velocity=(6 | 05-28,05-29,05-30,05-61 |
| LBL-07:52 | `game/src/interact/street_car.gd:58-81` + `mission_controller.gd:594-6 | 03-20,03-36,03-37,03-39 |
| LBL-07:53 | `game/src/interact/ladder_truck.gd:25-39,195-211` + `mission_controlle | 03-20,03-36,03-37,03-39 |
| LBL-07:56 | `game/src/devices/goo_pipe.gd:376-383` (`_spawn_puddle(pos)` → `setup( | 07-52,07-53,07-54,07-55 |
| LBL-07:57 | `game/src/interact/slip_puddle.gd:115-117` (documented skip) + `:99-11 | 07-52,07-53,07-54,07-55 |
| LBL-07:59 | `game/src/devices/device_layer.gd:208-367` (vault site dedup policy) | 06-73,06-105,06-118,06-98 |
| LBL-07:62 | `game/src/missions/mission_controller.gd:6055-6067,6118-6139` + `game/ | 03-20,03-36,03-37,03-39 |
| LBL-07:63 | `game/src/missions/safe_room_dressing.gd:97-115` (`SafeRoomPortalTrigg | 07-46,07-80,03-12,03-51 |
| LBL-07:64 | `game/src/interact/clue_item.gd:89-115` (collect/re-read) | 07-77,06-48 |
| LBL-07:66 | `game/src/interact/loot_stash.gd:10,66-70` + `loot_container.gd:638-67 | 02-59,06-46,07-20,07-26 |
| LBL-07:67 | `game/src/missions/mission_controller.gd:5719` (`_spawn_quest_loot_at` | 03-20,03-36,03-37,03-39 |
| LBL-07:68 | `game/src/missions/den_interactables/den_decoration_pedestal.gd:5,25-2 | 03-03,03-04,03-05,03-06 |
| LBL-07:69 | `game/src/interact/toggleable_lantern.gd:27-30` (not registered with ` | 07-80,03-12,03-51 |
| LBL-07:70 | `game/src/interact/escape_gate.gd:238-275` (spectate) | 07-45,07-46,07-47,07-49 |
| LBL-07:167 | `game/src/missions/mission_controller.gd:6618-6621` vs `:7241-7244` (` | 03-20,03-36,03-37,03-39 |
| LBL-07:168 | `mission_controller.gd:6479-6497` (`_tick_respawn_hold`) + `game/src/p | 02-59,03-20,03-36,03-37 |
| LBL-07:169 | `mission_controller.gd:6401-6402,6410-6414,6423-6427,6712-6717,7037-70 | 03-20,03-36,03-37,03-39 |
| LBL-07:170 | `mission_controller.gd:161,339-344,1104,6659-6662` | 03-20,03-36,03-37,03-39 |
| LBL-07:171 | `mission_controller.gd:324-329` (`_on_coop_run_request`) + `:6655,6661 | 03-20,03-36,03-37,03-39 |
| LBL-07:172 | `mission_controller.gd:6693-6699` + `game/src/core/save_system.gd:1456 | 03-20,03-36,03-37,03-39 |
| LBL-07:173 | `mission_controller.gd:389-394` vs `:6716-6717` | 02-47,02-48,02-57,02-58 |
| LBL-07:174 | `game/src/core/save_system.gd:1699-1702,1720-1727` + ledger cap | 07-43,05-46,05-47,05-48 |
| LBL-07:175 | `mission_controller.gd:6980-7016` (`is_respawn_blocked`), `:6964-6974` | 03-20,03-36,03-37,03-39 |
| LBL-07:176 | `mission_controller.gd:1711,1755,1772,1813,1832` (Den hand fills) | 03-20,03-36,03-37,03-39 |
| LBL-07:177 | `mission_controller.gd:2152-2178,2294-2295,3304-3325` (Den map tokens) | 03-20,03-36,03-37,03-39 |
| LBL-07:178 | `mission_controller.gd:3394-3403` (`_refresh_den_lookat_card` changed  | 03-20,03-36,03-37,03-39 |
| LBL-07:179 | `mission_controller.gd:5962-5977` (`door_spawn_records` fallback leaf) | 03-20,03-36,03-37,03-39 |
| LBL-07:180 | `mission_controller.gd:7253-7257` (`_exit_tree`) vs `:3184-3190` (pond | 03-20,03-36,03-37,03-39 |
| LBL-07:181 | `mission_controller.gd:3806,4314-4330,4374-4399` (fallback honesty, co | 03-20,03-36,03-37,03-39 |
| LBL-07:197 | `game/tests/test_bughunt_m06_devices_interact.gd:13-15,292-344` (suite | 02-59,06-46,07-20,07-26 |
| LBL-07:198 | `game/tests/test_batch2_b1_vault_goo_keys.gd:282,284` (suite 152) | 07-72 |
| LBL-07:199 | `game/tests/test_interact_missions_ui_wave5.gd:104-113,127-129` (suite | 02-59,06-46,07-20,07-26 |
| LBL-07:220 | `game/src/interact/swinging_door.gd:30-33,556` (90° / 0.4 s) vs `locka | 02-59,07-01,07-02,07-03 |
| LBL-07:222 | `game/src/interact/loot_container.gd:678-729` (`_open_container`, no l | 02-59,06-46,07-20,07-26 |
| LBL-08:17 | `tools/check_gate_ratchet.py:1464` (`verify_logs = require_logs or gen | PAR-34 |
| LBL-08:18 | `tools/gate_ratchet.json:321` (`measured_on=865c2cf…`) vs HEAD `4780b4 | PAR-29,04-37,04-44 |
| LBL-08:19 | `game/tests/e2e/e2e_helpers.gd:629-676` (`suite_ratchet_stats`) + `e2e | PAR-34 |
| LBL-08:20 | `build/qa/run_final_gates.sh:598-602` (e2e_errscan comment) | PAR-34,PAR-36 |
| LBL-08:21 | `build/qa/run_final_gates.sh:344,353,361,365,443,486,620,631,645,653,6 | PAR-34,PAR-36 |
| LBL-08:22 | `Makefile:191-192` vs `tools/gate_ratchet.json` string_audit | PAR-29,04-37,04-44 |
| LBL-08:23 | `build/qa/run_final_gates.sh:564-566` (`probe_leak` marker `PROBE star | PAR-34,PAR-36 |
| LBL-08:24 | `game/tests/probe_statetree_shadow.gd:2` vs `build/qa/run_final_gates. | PAR-34,PAR-36 |
| LBL-08:26 | `game/tests/e2e/e2e_tier1_features.gd:2047-2051` (T1-22-E skip) + `bui | PAR-34,04-36,05-52,05-62 |
| LBL-08:28 | `build/qa/*.sh` capture/helper scripts with only `set -u` (no `-e`, no | PAR-34 |
| LBL-08:30 | `tools/check_scripts_compile.gd:30-40` | PAR-34,PAR-04,PAR-10,PAR-14 |
| LBL-08:32 | `tools/check_gate_ratchet.py:68-93` (log-size floors) + `:1420-1460` ( | PAR-34 |
| LBL-08:33 | `game/tests/run_tests.gd` in-process blocks (145 `print("PASS:` / 262  | PAR-34 |

### 3b. WEAK findings (basename/constant overlap only — likely adjudicated, not proven)

| Set:line | Finding | Candidate RE tickets | Paths |
|---|---|---|---|
| PR-02:49 | 23 | 02-94,02-99,02-100 | game/src/ui/map_clues_overlay.gd |
| PR-02:108 | 80 | 04-34,05-62 | game/src/ui/tool_preview.gd |
| PR-03:14 | F-02 | 03-46,05-63,06-113 | game/src/core/audio_manager.gd |
| PR-05:27 | 05-16 | 05-26,05-27 | game/src/player/smoke_projectile.gd |
| PR-05:96 | 05-R26 | PAR-30,05-17,05-20,05-31 | game/data/generated/gameplay/character_movement.json |
| PR-06:83 | `game/src/devices/pressure_plate.gd:17-26,130-160 (prior lines) | 08-29 | game/src/devices/pressure_plate.gd |
| PR-06:176 | `game/src/ai/nav_steering.gd:161-190 | 06-92 | game/src/ai/nav_steering.gd |
| PR-06:202 | `game/src/ai/statetree/guard_bindings.gd:462-513,579-588 | 06-76 | game/src/ai/statetree/guard_bindings.gd |
| PR-06:204 | `game/src/ai/statetree/guard_bindings.gd:145-148,473-478 | 06-76 | game/src/ai/statetree/guard_bindings.gd |
| PR-06:258 | `game/tests/test_devices_power_defaults.gd:148-180 | 06-87 | game/tests/test_devices_power_defaults.gd |
| PR-06:310 | `game/src/devices/pressure_plate.gd:17-22 | 08-29 | game/src/devices/pressure_plate.gd |
| PR-06:346 | `game/src/devices/pressure_plate.gd:91,203-217 | 08-29 | game/src/devices/pressure_plate.gd |
| PR-07:228 | `game/src/devices/pressure_plate.gd:235,289-305` | 08-29 | game/src/devices/pressure_plate.gd |
| PR-08:193 | `game/tests/probe_door_leaves.gd:16-38` + `run_tests.gd:8203` | 07-07 | game/tests/probe_door_leaves.gd |
| PR-08:204 | `game/tests/e2e/e2e_tier4_scenarios.gd:429,443` | 04-36 | game/tests/e2e/e2e_tier4_scenarios.gd |
| PR-09:197 | `game/src/interact/loot_item.gd:250-278` | 02-45,02-46,04-6,04-12 | game/src/interact/loot_item.gd |
| PR-09:237 | `game/tests/probe_niagara.gd` (unstaged) | 04-67 | game/tests/probe_niagara.gd |
| PR-09:320 | `game/src/core/audio_manager.gd:21,2746,2723-2725,2939` | 03-46,05-63,06-113 | game/src/core/audio_manager.gd |
| PR-09:324 | `game/tests/e2e/e2e_tier4_scenarios.gd:429` | 04-36 | game/tests/e2e/e2e_tier4_scenarios.gd |
| PR-09:505 | `docs/REWRITE_SUMMARY.md:215-217` vs `map_clues_overlay.gd:31,211-218` | 02-94,02-99,02-100 |  |
| PR-09:508 | `game/src/core/audio_manager.gd:2745` | 03-46,05-63,06-113 | game/src/core/audio_manager.gd |
| LBL-02:65 | `game/src/ui/map_clues_overlay.gd:211-217,688,733,739-743` (floor-name | 02-94,02-99,02-100 | game/src/ui/map_clues_overlay.gd |
| LBL-02:279 | `game/src/ui/map_clues_overlay.gd:866-873,788-803` (fallback projectio | 02-94,02-99,02-100 | game/src/ui/map_clues_overlay.gd |
| LBL-02:417 | `game/src/ui/map_clues_overlay.gd:31-32,204-222,739-743` (floor identi | 02-94,02-99,02-100 | game/src/ui/map_clues_overlay.gd |
| LBL-02:418 | `game/src/ui/map_clues_overlay.gd:80-99` (`UnknownVaultLayer` badge) | 02-94,02-99,02-100 | game/src/ui/map_clues_overlay.gd |
| LBL-02:419 | `game/src/ui/map_clues_overlay.gd:367-418` (`_input` pad/key map) | 02-94,02-99,02-100 | game/src/ui/map_clues_overlay.gd |
| LBL-04:110 | `cubemap_loader.gd:157-210` irradiance integral | 04-57 |  |
| LBL-04:128 | `audio_manager.gd:164,1138-1140` `Weather_isExterior` state + `:195,12 | 03-46,05-63,06-113 |  |
| LBL-04:420 | `audio_manager.gd:1049-1060` `_apply_bus_level` | 03-46,05-63,06-113 |  |
| LBL-04:434 | `auto_exposure.gd:71-75` `V3_CURVE_POINTS` | 04-55 |  |
| LBL-04:436 | `auto_exposure.gd:58` `AEM_CALIBRATION=0.008984375` | 04-55 |  |
| LBL-04:437 | `auto_exposure.gd:112-134` `configure` | 04-55 |  |
| LBL-04:538 | `audio_manager.gd:485-1355` (lifecycle, buses, control plane, emitters | 03-46,05-63,06-113 |  |
| LBL-04:539 | `audio_manager.gd:1356-3136` (music/VO/beds/footsteps/voices tail) | 03-46,05-63,06-113 |  |
| LBL-05:29 | `smoke_projectile.gd:51, 68, 75` projectile body constants invented | 05-26,05-27 |  |
| LBL-05:30 | `smoke_projectile.gd:132-173` smoke detonation/non-constants | 05-26,05-27 |  |
| LBL-06:67 | `game/src/devices/pressure_plate.gd:17-26,130-160` | 08-29 | game/src/devices/pressure_plate.gd |
| LBL-07:54 | `game/src/devices/pressure_plate.gd:235-256,289-305` (`_resolve_player | 08-29 | game/src/devices/pressure_plate.gd |
| LBL-07:55 | `game/src/devices/pressure_plate.gd:163-187` (pad press/restore visual | 08-29 | game/src/devices/pressure_plate.gd |
| LBL-07:61 | `game/src/devices/vault_door.gd:327-352` (prompt) | PAR-23 | game/src/devices/vault_door.gd |
| LBL-07:221 | `game/src/devices/vault_door.gd:32,67` (8.0 s slide) — footage 32:50–3 | PAR-23 | game/src/devices/vault_door.gd |
| LBL-08:14 | `game/tests/probe_door_leaves.gd:37-38` (suite 134, `run_tests.gd:8201 | 07-07 | game/tests/probe_door_leaves.gd |

### 3c. UNMAPPED findings (no RE ticket shares path/constant — GAP list)

| Set:line | Finding | Paths |
|---|---|---|
| PR-01:81 | `tools/test_wave3_parser.py:1-162; tools/test_parse_tables_lockdown_am | tools/test_parse_tables_lockdown_ambient_262.py, tools/test_wave3_parser.py |
| PR-01:131 | `docs/REWRITE_SUMMARY.md:206,285` |  |
| PR-01:173 | `tools/usd_to_gltf.py:96,103,166,175,216,224` | tools/usd_to_gltf.py |
| PR-01:199 | `tools/check_consumers.py:179-186,391-425` | tools/check_consumers.py |
| PR-01:203 | `tools/check_anim_meta.py:51-76` | tools/check_anim_meta.py |
| PR-01:205 | `tools/check_content_overrides.py:411-436` | tools/check_content_overrides.py |
| PR-01:211 | `tools/test_census.py:19-40` | tools/test_census.py |
| PR-01:221 | `docs/REWRITE_SUMMARY.md:1-305` |  |
| PR-01:239 | `docs/REWRITE_SUMMARY.md:16-17,45` |  |
| PR-02:37 | 11 |  |
| PR-02:46 | 20 | game/src/ui/post_match_ui.gd |
| PR-02:101 | 73 | game/src/ui/unlock_catalog.gd |
| PR-02:102 | 74 | game/src/ui/unlock_catalog.gd |
| PR-02:104 | 76 | game/src/ui/post_match_ui.gd |
| PR-02:105 | 77 | game/src/ui/post_match_ui.gd |
| PR-02:111 | 83 | game/src/ui/clue_reader_ui.gd |
| PR-02:114 | 86 | game/src/ui/review_mode.gd |
| PR-03:20 | F-08 |  |
| PR-04:77 | F15 |  |
| PR-05:52 | 05-R12 |  |
| PR-06:85 | `game/src/devices/device_geometry.gd:23-27 (prior lines) | game/src/devices/device_geometry.gd |
| PR-06:91 | `game/src/devices/junction.gd:49-51; magnetic_lock.gd:51-52; acoustic_ | game/src/devices/junction.gd |
| PR-06:194 | `game/src/ai/statetree/interpreter.gd:50-72 | game/src/ai/statetree/interpreter.gd |
| PR-06:196 | `game/src/ai/statetree/interpreter.gd:1005-1027 vs :346-359,1035-1069 | game/src/ai/statetree/interpreter.gd |
| PR-06:198 | `game/src/ai/statetree/interpreter.gd:195-203,850-865 + tree_model.gd: | game/src/ai/statetree/interpreter.gd |
| PR-06:200 | `game/src/ai/statetree/tree_model.gd:656-658,906-920 + interpreter.gd  | game/src/ai/statetree/tree_model.gd |
| PR-06:210 | `game/src/ai/statetree/trace.gd:79-93,113-141,163-204 | game/src/ai/statetree/trace.gd |
| PR-06:216 | `game/src/ai/statetree/tree_model.gd:431-435,466-473 | game/src/ai/statetree/tree_model.gd |
| PR-06:218 | `game/tests/run_tests.gd:12920-12921 | game/tests/run_tests.gd |
| PR-06:256 | `game/tests/test_hearing_ranges.gd:1-386 + build/qa/retired_tests.txt | game/tests/test_hearing_ranges.gd |
| PR-06:260 | `game/tests/test_hearing_ranges.gd:221-224,234-240 | game/tests/test_hearing_ranges.gd |
| PR-06:262 | `game/tests/test_w7h_surface_hearing.gd:43,337-354,459-460 | game/tests/test_w7h_surface_hearing.gd |
| PR-06:264 | `game/tests/test_light_once.gd:97-105 | game/tests/test_light_once.gd |
| PR-06:266 | `game/tests/test_w9p4_shadow.gd:18-24,45-47 | game/tests/test_w9p4_shadow.gd |
| PR-06:316 | `game/src/devices/junction.gd:1-15,49-51 + magnetic_lock.gd:51-52 + ac | game/src/devices/junction.gd |
| PR-07:190 | Tests at HEAD (`run_tests.gd:207,4044`; `test_t10_gameplay.gd:22` prel |  |
| PR-07:230 | `game/src/devices/magnetic_lock.gd:51-52`, `junction.gd:50-51` | game/src/devices/magnetic_lock.gd |
| PR-07:234 | `tools/parse_loot.py:200-210,342` | tools/parse_loot.py |
| PR-07:235 | REWRITE_SUMMARY claims |  |
| PR-08:20 | `game/tests/test_review_baker.gd:150`, `game/tests/test_review_core_ba | game/tests/run_tests.gd, game/tests/test_review_baker.gd |
| PR-08:21 | `game/tests/run_tests.gd:10911-10914`, `game/tests/t08_material_checks | game/tests/run_tests.gd, game/tests/t08_material_checks.gd |
| PR-08:22 | `build/qa/retired_tests.txt` (`test_w7e_endgame.gd` entry) |  |
| PR-08:124 | `docs/REWRITE_SUMMARY.md:3,246-256,283` |  |
| PR-08:128 | `docs/REWRITE_SUMMARY.md:26-28` |  |
| PR-08:130 | `docs/REWRITE_SUMMARY.md:30-35` |  |
| PR-08:131 | `docs/REWRITE_SUMMARY.md:258-264` vs HEAD pins |  |
| PR-08:132 | `game/tests/run_tests.gd` (HEAD diff :750) | game/tests/run_tests.gd |
| PR-08:133 | `game/tests/probe_den_spawn.gd`; `probe_den_ui.gd`; `probe_p1_beams.gd | game/tests/probe_den_spawn.gd |
| PR-08:134 | `docs/REWRITE_SUMMARY.md:24-25,244-246` |  |
| PR-08:135 | `docs/REWRITE_SUMMARY.md:285` |  |
| PR-08:136 | `docs/FIDELITY_GAPS.md:924,1450` (STAGED) |  |
| PR-08:137 | `docs/FIDELITY_GAPS.md:9-91,287-299` |  |
| PR-08:138 | `docs/REWRITE_SUMMARY.md:283` (#455) |  |
| PR-08:190 | `game/tests/t08_material_checks.gd:61-81` + `run_tests.gd:7832-7856,86 | game/tests/t08_material_checks.gd |
| PR-08:191 | `game/tests/run_tests.gd:7302,7969,7997,8024,8051,8094,8132,8149,8183` | game/tests/run_tests.gd |
| PR-08:192 | `game/tests/run_tests.gd:8204` + `probe_w1c_void.gd:43-62` | game/tests/run_tests.gd |
| PR-08:194 | `game/tests/run_tests.gd:8317-8322` | game/tests/run_tests.gd |
| PR-08:195 | `game/tests/run_tests.gd:8209-8210` | game/tests/run_tests.gd |
| PR-08:197 | `game/tests/probe_lock_inventory.gd:112-113` | game/tests/probe_lock_inventory.gd |
| PR-08:199 | `game/tests/probe_auto_exposure.gd:81,136,437,509-515` | game/tests/probe_auto_exposure.gd |
| PR-08:200 | `build/qa/retired_tests.txt:32` |  |
| PR-08:201 | `game/tests/probe_statetree_shadow.gd:2,106-129` | game/tests/probe_statetree_shadow.gd |
| PR-08:202 | `game/tests/test_review_baker.gd:150` + `test_shaders_wave2.gd:167` (+ | game/tests/test_review_baker.gd |
| PR-08:205 | `game/tests/e2e/run_e2e_tests.gd:27-154` | game/tests/e2e/run_e2e_tests.gd |
| PR-08:207 | `game/tests/run_tests.gd:30-57` | game/tests/run_tests.gd |
| PR-08:208 | `game/tests/e2e/e2e_p2_parity.gd:77-112` | game/tests/e2e/e2e_p2_parity.gd |
| PR-08:250 | `build/qa/retired_tests.txt:32` vs `18d721b8` |  |
| PR-08:306 | `build/qa/retired_tests.txt:32` |  |
| PR-08:307 | `.github/workflows/sonar.yml:97` vs `run_final_gates.sh` qa_gate_ratch |  |
| PR-08:311 | `build/qa/capture_landscape.sh:105,110`; `capture_lighting.sh:105,110` | build/qa/capture_landscape.sh |
| PR-08:312 | `build/qa/capture_e2e_parity.sh:36-38,41-42,79-94` | build/qa/capture_e2e_parity.sh |
| PR-08:313 | `build/qa/capture_mp_only.sh:14-16`; `capture_track_c.sh:23-25`; `capt | build/qa/capture_mp_only.sh |
| PR-08:314 | `build/qa/session_start.sh:14-15,37,44`; `session_stop.sh:53-54` | build/qa/session_start.sh |
| PR-08:315 | `build/qa/nav_runtime_probe.sh:37-42` | build/qa/nav_runtime_probe.sh |
| PR-08:316 | `build/qa/run_wave2_probes.sh:56-57` | build/qa/run_wave2_probes.sh |
| PR-08:317 | `build/qa/test_gamma74_evidence_failclosed.sh:17-18` | build/qa/test_gamma74_evidence_failclosed.sh |
| PR-08:320 | `build/qa/measure_fps.sh:11`; `measure_fps_focus.sh:10,12-20` | build/qa/measure_fps.sh |
| PR-08:323 | `Makefile:310-314` |  |
| PR-08:324 | `build/qa/run_perf_matrix.sh:78,390-405` | build/qa/run_perf_matrix.sh |
| PR-08:325 | `build/qa/p0b_live_capture.sh:567-576,676`; `pixel_stats*.sh`; `ablate | build/qa/p0b_live_capture.sh |
| PR-08:405 | `.github/workflows/sonar.yml:79-119` vs `Makefile:310-314,223-226,157- |  |
| PR-08:406 | `Makefile:310-314,372-376` | build/qa/check_export_presets.gd |
| PR-08:407 | `build/qa/export_stamp.sh:73-94` + `game/export_presets.cfg:24` (`embe | build/qa/export_stamp.sh, game/export_presets.cfg |
| PR-08:408 | `Makefile:379-380` + `build/qa/export_stamp.sh:29,205-208` | build/qa/export_stamp.sh |
| PR-08:409 | `.github/workflows/code-quality.yml:23-25`; `dead-code-and-deps.yml:30 |  |
| PR-08:410 | `.github/workflows/sonar.yml:36,59-77` |  |
| PR-09:77 | `18d721b8` (whole commit: 20 files, +103/−3320) |  |
| PR-09:79 | `eb4d2b0f` → `18d721b8` doc churn |  |
| PR-09:80 | `18d721b8:build/qa/run_p0a_gates.sh`, `run_p0b_gates.sh` | build/qa/run_p0a_gates.sh |
| PR-09:81 | `8dffef08:game/src/interact/loot_item.gd` `prop_scale_kept_large` | game/src/interact/loot_item.gd |
| PR-09:97 | `game/project.godot:29,41` (WT unstaged) + `game/addons/breakpoint_mcp |  |
| PR-09:99 | `game/tests/probe_wick2.gd`, `probe_wick_geom.gd`, `probe_wick_measure | game/tests/probe_wick2.gd |
| PR-09:101 | `game/tests/probe_shift_tap_hold.gd:1-…` (untracked) | game/tests/probe_shift_tap_hold.gd |
| PR-09:102 | `game/tests/probe_candle_capture.gd:7` | game/tests/probe_candle_capture.gd |
| PR-09:104 | `game/addons/breakpoint_mcp/LICENSE`, `README.md` (untracked) |  |
| PR-09:194 | `game/src/interact/loot_item.gd:11-12,277-278` | game/src/interact/loot_item.gd |
| PR-09:226 | `game/project.godot:1-41,281-292` (unstaged) |  |
| PR-09:227 | `game/addons/breakpoint_mcp/` (14 files, 9,340 GDScript lines, 480K) |  |
| PR-09:228 | 10 untracked `game/tests/probe_*.gd` | build/qa/gate_manifest.py |
| PR-09:229 | `game/tests/run_tests.gd` (MM; unstaged +5,671 of 5,724-line HEAD diff | game/tests/run_tests.gd |
| PR-09:232 | `docs/REWRITE_SUMMARY.md:29` (staged) |  |
| PR-09:235 | `docs/audit_post_rewrite/_scope.md` (untracked) |  |
| PR-09:243 | SKIP→FAIL family (`probe_auto_exposure`, `probe_lock_inventory`, `prob |  |
| PR-09:302 | `game/tests/probe_p1_beams.gd:560-567` | game/tests/probe_p1_beams.gd |
| PR-09:303 | `docs/reports/sprint-wave3-plan-20261208.md:11` |  |
| PR-09:323 | `game/tests/probe_den_spawn.gd:255-263` | game/tests/probe_den_spawn.gd |
| PR-09:327 | `weather_profile/guard_ai/audio_manager/test_batch2…` whole diffs |  |
| PR-09:328 | `eb4d2b0f` metadata |  |
| PR-09:426 | `docs/FIDELITY_GAPS.md:1447` (WT) + `18d721b8` deletions | build/qa/run_p0a_gates.sh |
| PR-09:506 | `game/tests/test_review_baker.gd:150`; `test_shaders_wave2.gd:182` ✓ | game/tests/test_review_baker.gd |
| PR-09:510 | `REWRITE_SUMMARY:205-206` (st_port 59→92) |  |
| PR-IDX:21 | P0-B |  |
| LBL-01:40 | `tools/parse_quests.py:1250-1287` (`resolve_demand`) | tools/parse_quests.py |
| LBL-01:42 | `tools/parse_spawners.py:297-357` (`hidden_static_meshes` + `CIVILIAN_ | tools/parse_spawners.py |
| LBL-01:43 | `tools/parse_unlocks.py:150-162` (`SHOP_CATEGORIES`) + `94-111` (save- | tools/parse_unlocks.py |
| LBL-01:47 | `tools/parse_nav.py:79-92, 27-52` (MAPS hardcode + off-mesh merge) | tools/parse_nav.py |
| LBL-01:48 | `tools/parse_collision.py:653-674` (`_no_geom_reason`) | tools/parse_collision.py |
| LBL-01:49 | `tools/parse_stealthball_array.py:265-279, 186` (`_selection`, `direct | tools/parse_stealthball_array.py |
| LBL-01:51 | `tools/parse_anim_meta.py:114-131` (`_notify_time`) | tools/parse_anim_meta.py |
| LBL-01:54 | `tools/check_parser_coverage.py:59-80` + `game/data/generated/parser_c | tools/check_parser_coverage.py |
| LBL-01:57 | `tools/usd_to_gltf.py:21-39, 143-200` (USDA header fallback) | tools/usd_to_gltf.py |
| LBL-01:59 | `tools/png_rgba.py:86-175` | tools/png_rgba.py |
| LBL-01:62 | `tools/parse_state_tree.py:421-560, 81-93` | tools/parse_state_tree.py |
| LBL-01:66 | `tools/check_consumers.py` + `tools/consumer_allowlist.json` (19 rules | tools/check_consumers.py, tools/consumer_allowlist.json |
| LBL-01:68 | `tools/prepare_mobile_project.py:35-44` (`USED_LEVEL_ROOTS`) + `tools/ | tools/prebake_texture_cap.py, tools/prepare_mobile_project.py |
| LBL-01:158 | `tools/test_parse_umg.py:27-38` (+ tmp path) | tools/test_parse_umg.py |
| LBL-01:159 | `tools/test_parse_materials.py` (real-gen branch) | tools/test_parse_materials.py |
| LBL-01:160 | `tools/test_check_consumers.py` (459 lines, 29 checks) | tools/test_check_consumers.py |
| LBL-01:161 | `tools/test_parse_collision.py`, `test_parse_input.py`, `test_manifest | tools/test_parse_collision.py |
| LBL-01:163 | `tools/check_parser_coverage.py:59-81, 132-148` (owned, full read) | tools/check_parser_coverage.py |
| LBL-01:164 | `tools/check_generated_schemas.py:108-127, 138-207` (owned, full read) | tools/check_generated_schemas.py |
| LBL-01:165 | `tools/check_consumers.py:189-215, 349, 363-365` (owned, full read) | tools/check_consumers.py |
| LBL-01:166 | `tools/check_literal_greps.py` (owned, full read, 436 lines) | tools/check_literal_greps.py |
| LBL-01:169 | `tools/check_clue_quests.py` (owned, full read, 672 lines) + live `clu | tools/check_clue_quests.py |
| LBL-01:170 | `tools/check_content_overrides.py` (owned, full read) | tools/check_content_overrides.py |
| LBL-01:172 | `tools/check_anim_meta.py` (owned, full read, 391 lines) + consumer | game/src/core/animation_library.gd, tools/check_anim_meta.py |
| LBL-02:53 | `game/src/ui/review_mode.gd:437,458,469,496` (hardcoded HUD strings) | game/src/ui/review_mode.gd |
| LBL-02:57 | `game/src/ui/focus_nav.gd:21-25` (ring-link reconstruction) | game/src/ui/focus_nav.gd |
| LBL-02:70 | `game/src/ui/clue_reader_ui.gd:258-264` (hidden title label) | game/src/ui/clue_reader_ui.gd |
| LBL-02:273 | `game/src/ui/post_match_ui.gd:29-31,291-391` (two-page rackup) | game/src/ui/post_match_ui.gd |
| LBL-02:274 | `game/src/ui/post_match_ui.gd:483-537,649-722` (haul arithmetic, FTUE  | game/src/ui/post_match_ui.gd |
| LBL-02:275 | `game/src/ui/post_match_ui.gd:36,537` (XP earned label) | game/src/ui/post_match_ui.gd |
| LBL-02:280 | `game/src/ui/unlock_catalog.gd:21-27,84-121,319-328,292` (catalog gate | game/src/ui/unlock_catalog.gd |
| LBL-02:281 | `game/src/ui/map_boundaries.gd:96,175-199` (boundary tolerances) | game/src/ui/map_boundaries.gd |
| LBL-02:283 | `game/src/ui/tutorial_ui.gd:343-357,444-451` + `tutorial_text.gd:152-1 | game/src/ui/tutorial_ui.gd |
| LBL-02:284 | `game/src/ui/review_mode.gd:31-35,155-163,229` (header drift) | game/src/ui/review_mode.gd |
| LBL-02:500 | `extracted/json/UI/XP/BPUI_EndMatchXPScreen.json` (94) vs `game/src/ui | game/src/ui/post_match_ui.gd |
| LBL-02:501 | `extracted/json/UI/XP/BPUI_EndMatchXPScreen.json` Default + `BPUI_XPBa | game/src/ui/post_match_ui.gd |
| LBL-02:506 | `BPUI_CharacterCustomization.json` (159) vs port wardrobe tree (slot-f |  |
| LBL-03:77 | `game/tests/probe_den_ui.gd:81-108` | game/tests/probe_den_ui.gd |
| LBL-03:78 | `game/tests/test_den_station_chain.gd:73-76` | game/tests/test_den_station_chain.gd |
| LBL-03:79 | *(missing)* candelabra / wall-light / deco-anchor tests |  |
| LBL-04:62 | `tat_sky.gdshader:116-132` cloud scatter `pow(dot,4)*1.4`, horizon ban |  |
| LBL-04:63 | `tat_sky.gdshader:161-181` moon disc shading |  |
| LBL-04:100 | `foyer_dressing.gd:110-122,125-160` material_override on collected ite |  |
| LBL-04:101 | `foyer_dressing.gd:36-51,163-229` invented placements/text |  |
| LBL-04:103 | `tat_landscape.gdshader:167-175` roughness/specular |  |
| LBL-04:104 | `collision/authored_collision.gd:16-20,637` AggGeom box extent convent |  |
| LBL-04:105 | `collision/authored_collision.gd:185-197` non-uniform scaled variants  |  |
| LBL-04:109 | `own_world_3d` usage (core/missions) |  |
| LBL-04:113 | `tat_glass.gdshader` (whole) |  |
| LBL-04:114 | `tat_hdr_emissive.gdshader` |  |
| LBL-04:115 | `tat_beam.gdshader:158` halo/beam (see beam row) |  |
| LBL-04:116 | `level_niagara.gdshader` |  |
| LBL-04:117 | `tat_lens_rain.gdshader` |  |
| LBL-04:118 | `tat_storefront_decal.gdshader` + loader `:1942-1960` |  |
| LBL-04:119 | `tat_alarm.gdshader` |  |
| LBL-04:120 | `tat_vine_lock.gdshader` |  |
| LBL-04:121 | `tat_ward.gdshader` / `tat_ward_shard.gdshader` |  |
| LBL-04:122 | `tat_escape_portal.gdshader` |  |
| LBL-04:123 | `tat_smoke.gdshader`, `tat_xray.gdshader`, `tat_npr.gdshader` |  |
| LBL-04:124 | `tat_emissive_cpd.gdshader` |  |
| LBL-04:284 | `foyer_dressing.gd:34-37,110-122` bulb emissive vs `MI_LightBeam` |  |
| LBL-04:285 | `foyer_dressing.gd:125-160` cyan node (confirming first-pass row) |  |
| LBL-04:417 | `audio_capture.gd:83-199,248-316` |  |
| LBL-04:418 | `audio_control.gd:556-586` `evaluate_curve` |  |
| LBL-04:419 | `audio_control.gd:833-893` `select_media` |  |
| LBL-04:438 | `auto_exposure_controller.gd:54-107` |  |
| LBL-04:439 | `auto_exposure_meter.gd:58-121` + `.glsl:37-68` |  |
| LBL-04:543 | `vo_director.gd` (full, 510 lines) |  |
| LBL-04:547 | Merge A/B capture artifacts (scope item 4) | build/qa/w9_perf_ab.sh |
| LBL-04:548 | Curb ribbon frames (scope item 4) |  |
| LBL-04:550 | POI cyan node `82A7FF` (scope item 5) |  |
| LBL-04:551 | `foyer_dressing.gd:110-122` bulb repair (companion re-verification) |  |
| LBL-05:55 | `animation_library.gd:190-261, 430-433` montage sections never honoure |  |
| LBL-05:56 | `animation_library.gd:1093-1125` retarget clip pick can silently take  |  |
| LBL-05:172 | `game/src/core/input_actions.gd:38-52,127-133,146-155` | game/src/core/input_actions.gd |
| LBL-06:72 | `game/src/devices/device_geometry.gd:23-27` | game/src/devices/device_geometry.gd |
| LBL-06:77 | `game/src/devices/junction.gd:49-51`, `magnetic_lock.gd:51-52`, `acous | game/src/devices/junction.gd |
| LBL-06:162 | `game/src/ai/statetree/trace.gd:113-141,79-93` | game/src/ai/statetree/trace.gd |
| LBL-07:36 | `game/src/interact/loot_item.gd:249-266` (`_fit_prop_scale` tier targe | game/src/interact/loot_item.gd |
| LBL-07:58 | `game/src/devices/power_source.gd:119-139` (`take_damage`/`tick`) | game/src/devices/power_source.gd |
| LBL-07:60 | `game/src/devices/magnetic_lock.gd:51-52`, `junction.gd:50-51`, `acous | game/src/devices/magnetic_lock.gd |
| LBL-07:65 | `game/src/quests/personal_quest.gd:27-37` + `personal_quest_spawner.gd | game/data/expansion/personal_spider.json, game/src/quests/personal_quest.gd |
| LBL-07:192 | `game/tests/test_w7s_loot_save.gd:176-187` (suite 90, `_check_free_pla | game/tests/test_w7s_loot_save.gd |
| LBL-07:193 | `game/tests/test_t02_state_lifecycle.gd:14-15,537-565` (suite 91) | game/tests/test_t02_state_lifecycle.gd |
| LBL-07:194 | `game/tests/test_w7s_loot_inventory.gd:139,142-143,355-357,385,390-397 | game/tests/test_w7s_loot_inventory.gd |
| LBL-07:195 | `game/tests/test_t10_gameplay.gd:266-280` + `test_w9p2_locks.gd:80-91, | game/tests/test_t10_gameplay.gd |
| LBL-07:196 | `game/tests/test_interact_devices_wave4.gd:154-157,162-169,326-350` (s | game/tests/test_interact_devices_wave4.gd |
| LBL-07:200 | `game/tests/probe_p1_doors.gd:312-318` + `game/tests/run_tests.gd:175- | game/tests/probe_p1_doors.gd, game/tests/run_tests.gd |
| LBL-07:201 | `game/tests/run_tests.gd:6537-6568` (70.5 power, in-process) | game/tests/run_tests.gd |
| LBL-07:202 | `game/tests/test_steam_parity_333.gd:104-146` (suite 151) | game/tests/test_steam_parity_333.gd |
| LBL-07:203 | `game/tests/e2e/e2e_p2_parity.gd:413-442` (P2 census) | game/tests/e2e/e2e_p2_parity.gd |
| LBL-07:204 | `game/tests/test_batch2_b2_endgame_postmatch.gd:274-291` (suite 153) + | game/tests/test_batch2_b2_endgame_postmatch.gd |
| LBL-07:205 | `game/tests/test_followup_341.gd:113-153` (suite 186) + `test_followup | game/tests/test_followup_341.gd |
| LBL-07:206 | Absence sweep (grep, this pass): `_audit_loot_economy`, `active_escape |  |
| LBL-07:207 | `game/tests/test_respawn_wave1.gd:102-214` (suite 170), `test_w7e_endg | game/tests/test_respawn_wave1.gd |
| LBL-07:223 | Footage segment S27 locked door 20:05 (KF082) |  |
| LBL-08:13 | `game/tests/run_tests.gd:8202` + `game/tests/probe_w1c_void.gd:57-62` | game/tests/probe_w1c_void.gd, game/tests/run_tests.gd |
| LBL-08:15 | `game/tests/run_tests.gd:7300,7967,7995,8022,8049,8092,8130,8181` vs ` | game/tests/run_tests.gd |
| LBL-08:16 | `game/tests/run_tests.gd:8314-8320` | game/tests/run_tests.gd |
| LBL-08:25 | `game/tests/probe_t08_red.gd:2-5,89` | game/tests/probe_t08_red.gd |
| LBL-08:27 | `game/tests/e2e/e2e_p2_parity.gd:77-96` | game/tests/e2e/e2e_p2_parity.gd |
| LBL-08:29 | `build/qa/run_perf_matrix.sh:78` (`set -u` at line 78, after 77 lines  | build/qa/run_perf_matrix.sh |
| LBL-08:31 | `game/export_presets.cfg` + `build/qa/check_export_presets.gd` + `Make | build/qa/check_export_presets.gd, game/export_presets.cfg |
| LBL-08:34 | `Makefile:310-314` (`check-fast`) vs AGENTS.md daily gate |  |
| LBL-08:35 | `.github/workflows/sonar.yml:36,59-69` |  |
| LBL-08:36 | `build/qa/retired_tests.txt` (38 entries) + `build/qa/gate_manifest.py | build/qa/gate_manifest.py, game/tests/test_wave2_fix_b_smoke.gd |
| LBL-08:37 | `game/project.godot` (no GUT, no `.gutconfig`) |  |
| LBL-08:439 | `game/tests/run_tests.gd:7844-7854` (suite 96 consumption) | game/tests/run_tests.gd |
| LBL-08:440 | `game/tests/run_tests.gd:7300,7967,7995,8022,8049,8092,8130,8147,8181` | game/tests/run_tests.gd |
| LBL-08:441 | `game/tests/run_tests.gd:8315-8320` (+ comment `:8309-8313`) | game/tests/run_tests.gd |
| LBL-08:442 | `game/tests/run_tests.gd:8328` + aggregation pattern throughout | game/tests/run_tests.gd |
| LBL-08:443 | `game/tests/run_tests.gd:9137-9138, :9176, :9254` (inside `_run_suite9 | game/tests/run_tests.gd |
| LBL-08:444 | `game/tests/run_tests.gd:8207-8208` + inline exact censuses `:535, :54 | game/tests/run_tests.gd |
| LBL-08:445 | `game/tests/run_tests.gd:4662-4666` (block 51) | game/tests/run_tests.gd |
| LBL-08:446 | `game/tests/run_tests.gd:8480, :8810, :9043` (+ internal labels `:8822 | game/tests/run_tests.gd |
| LBL-08:447 | `game/tests/run_tests.gd:8083` vs `:8184, :8187` | game/tests/run_tests.gd |
| LBL-08:448 | Block order `:5366` (82) before `:5492` (55); `:7059` (75) after `:686 |  |
| LBL-08:449 | `game/tests/run_tests.gd:194, :7188-7189, :4873/:4881/:4913, :3043, :4 | game/tests/run_tests.gd |
| LBL-08:450 | `game/tests/run_tests.gd:493-501` (block 11 downscale exception) | game/tests/run_tests.gd |
| LBL-08:451 | `game/tests/run_tests.gd:7133-7135` (suite 75) | game/tests/run_tests.gd |

### 3d. Appendix rows (separate census)

- `docs/audit_line_by_line/appendix_file_inventory.md`: 91 candidate verdict/blocker rows by the narrow scan (file-verdict / field / blocker tables). RE mapping: `appendix_native_door.md` fields fold into RE-08 tickets 08-01..08-10 (door ctor defaults) — verified by field-name overlap in spot-checks, not line-cited. `appendix_re_extracts.md` blockers fold into RE-04 (sky/fog blockers 3a/3b), RE-05 (dodge/smoke/fairy), RE-06 (turret projectiles) and RE-08 (FOVBoost/replication) — the appendix is a pre-RE extract log, superseded by those tickets. `appendix_file_inventory.md` rows are Pass/OK inventory verdicts (not defects); RE lanes do not re-adjudicate non-GDScript inventory rows (scenes/configs/JSON/CSProj) — counted here for completeness, mapped=N/A-by-design (inventory, not findings). Exact appendix row→ticket pairs are not machine-asserted; treat appendix coverage as folded-by-topic, not line-proven.
- `docs/audit_line_by_line/appendix_native_door.md`: 0 candidate verdict/blocker rows by the narrow scan (file-verdict / field / blocker tables). RE mapping: `appendix_native_door.md` fields fold into RE-08 tickets 08-01..08-10 (door ctor defaults) — verified by field-name overlap in spot-checks, not line-cited. `appendix_re_extracts.md` blockers fold into RE-04 (sky/fog blockers 3a/3b), RE-05 (dodge/smoke/fairy), RE-06 (turret projectiles) and RE-08 (FOVBoost/replication) — the appendix is a pre-RE extract log, superseded by those tickets. `appendix_file_inventory.md` rows are Pass/OK inventory verdicts (not defects); RE lanes do not re-adjudicate non-GDScript inventory rows (scenes/configs/JSON/CSProj) — counted here for completeness, mapped=N/A-by-design (inventory, not findings). Exact appendix row→ticket pairs are not machine-asserted; treat appendix coverage as folded-by-topic, not line-proven.
- `docs/audit_line_by_line/appendix_re_extracts.md`: 13 candidate verdict/blocker rows by the narrow scan (file-verdict / field / blocker tables). RE mapping: `appendix_native_door.md` fields fold into RE-08 tickets 08-01..08-10 (door ctor defaults) — verified by field-name overlap in spot-checks, not line-cited. `appendix_re_extracts.md` blockers fold into RE-04 (sky/fog blockers 3a/3b), RE-05 (dodge/smoke/fairy), RE-06 (turret projectiles) and RE-08 (FOVBoost/replication) — the appendix is a pre-RE extract log, superseded by those tickets. `appendix_file_inventory.md` rows are Pass/OK inventory verdicts (not defects); RE lanes do not re-adjudicate non-GDScript inventory rows (scenes/configs/JSON/CSProj) — counted here for completeness, mapped=N/A-by-design (inventory, not findings). Exact appendix row→ticket pairs are not machine-asserted; treat appendix coverage as folded-by-topic, not line-proven.

## 4. GAP lists (absent-without-reason files + unmapped/weak findings)

### 4a. Production files with no RE citation and no owning reason (48 files)

- `game/src/ai/statetree/interpreter.gd` — 1136L interpreter with PR-06 findings (L194,196,198); RE 06-75..06-80 cite shadow_runner/coverage, never interpreter
- `game/src/ai/statetree/trace.gd` — 217L trace (PR-06:210, LBL-06:162); no RE ticket
- `game/src/ai/statetree/tree_model.gd` — 969L tree model (PR-06:198,200,216); RE 06-78 cites coverage.gd only — model semantics unvalidated
- `game/src/core/animation_library.gd` — 1207L GuardAnimationLibrary (LBL-05:55-56 findings); RE 05 covers thief/fairy anims, never this library
- `game/src/core/audio_capture.gd` — 411L capture tap has 0 code refs (grep stem=0) and only LBL-04:417 citation; no RE ticket — dead/QA instrument unvalidated
- `game/src/core/audio_control.gd` — 1114L Wwise control plane (LBL-04:418-419 findings); RE 01-22 covers producer synth deletion only, consumer unvalidated
- `game/src/core/auto_exposure_controller.gd` — 169L meter-mode adapter (LBL-04:438 OK-verified, no RE ticket); 04-55 covers WP exposure only
- `game/src/core/auto_exposure_meter.gd` — 264L GPU meter (LBL-04:439); headless-unverifiable, no RE ticket
- `game/src/core/collision/authored_collision.gd` — 835L AggGeom shapes (LBL-04:104-105, PR-04 F38-F44 via loader); RE 04 collider tickets cite level_loader, never this file
- `game/src/core/foyer_dressing.gd` — 310L dressing repair (invented placements/material_override, LBL-04:100-101) has no RE ticket
- `game/src/core/input_actions.gd` — 1147L Enhanced-Input table (LBL-05:172); RE 02 glyph tickets cite sheet, never this builder
- `game/src/core/input_context.gd` — 379L InputContext autoload; no RE ticket (input claims ride glyph/settings tickets)
- `game/src/core/vo_director.gd` — 510L VO director (LBL-04:543 roster); no RE ticket
- `game/src/devices/vine_lock.gd` — 288L one-way barrier via vfx_manager/mission_controller; no RE ticket (ward tickets cover ward_zone only)
- `game/src/interact/loot_item.gd` — 395L collectible/quest item (_fit_prop_scale LBL-07:36, PR09 rows unmapped); RE 07 owns containers/inventory but never this file
- `game/src/missions/guard_placement.gd` — pure placement rules consumed by mission_controller; no ticket cites file — placement rules unvalidated
- `game/src/quests/npc_clue_actor.gd` — Spider-chain actor (LBL-07:79 roster only); expansion-only, no RE ticket
- `game/src/quests/npc_clue_dialogue.gd` — Spider modal dialogue; expansion-only, no RE ticket
- `game/src/quests/personal_quest.gd` — 416L Spider chain (LBL-07:65 UNVERIFIED_PORT_DECISION, expansion); no RE ticket
- `game/src/quests/personal_quest_spawner.gd` — 486L spawner; expansion-only, no RE ticket
- `game/src/ui/clue_reader_ui.gd` — 308L parchment reader (PR-02:83, LBL-02:70 findings); no RE ticket — UI gap
- `game/src/ui/focus_nav.gd` — 267L gamepad focus nav (LBL-02:57, PR-02 rows); no RE ticket — UI gap
- `game/src/ui/map_boundaries.gd` — 221L boundary reader (LBL-02:281); no RE ticket — UI gap
- `game/src/ui/post_match_ui.gd` — 1026L rack-up/XP screen with PR-02:20/76/77 + LBL-02:273-275,500-501 findings; RE 02 never cites file — largest UI gap
- `game/src/ui/review_mode.gd` — 496L free-camera review (PR-02:86, LBL-02:53,284); no RE ticket (04-35 reviews env only via addons builder)
- `game/src/ui/status_icon.gd` — 207L HUD status icons (PR-02:86 companion); no RE ticket
- `game/src/ui/tutorial_text.gd` — 188L FTUE text renderer (LBL-02:283 companion); no RE ticket
- `game/src/ui/tutorial_ui.gd` — 512L FTUE/browser (LBL-02:283); RE 02-29 covers main_menu tutorial button only — screen itself unvalidated
- `game/src/ui/unlock_catalog.gd` — 328L Black Market catalog (PR-02:73-74, LBL-02:37,63,280); no RE ticket — UI gap
- `tools/check_anim_meta.py` — 391L gate; LBL-01:172; RE 01 PAR-34..36 sample gates generically, never this body
- `tools/check_clue_quests.py` — 672L gate; LBL-01:169; no RE ticket
- `tools/check_consumers.py` — 502L gate; PR-01:199 + LBL-01:66,165; no RE ticket
- `tools/check_content_overrides.py` — 446L gate; LBL-01:170; no RE ticket
- `tools/check_generated_schemas.py` — 211L schema gate; LBL-01:164; no RE ticket
- `tools/check_literal_greps.py` — 436L literal-grep gate; LBL-01:166; no RE ticket
- `tools/check_parser_coverage.py` — 203L coverage gate; LBL-01:54,163; no RE ticket
- `tools/parse_anim_meta.py` — 476L producer; LBL-01:51 + check_anim_meta pairing; no RE ticket
- `tools/parse_collision.py` — 908L producer; LBL-01:48; RE 04 collider tickets cite consumer loader, never producer
- `tools/parse_input.py` — 823L producer; RE 02 glyph/input tickets cite GDScript sheet only
- `tools/parse_loot.py` — 488L producer; PR-07:234 finding; RE 07 loot tickets cite containers/inventory + parse_settings, never parse_loot
- `tools/parse_nav.py` — 734L producer; LBL-01:47; RE 06-92 nav ticket cites nav_runtime/nav_steering, never producer
- `tools/parse_niagara_overrides.py` — 335L overrides producer; RE 04-72 cites generated overrides JSON, never producer
- `tools/parse_quests.py` — 1742L producer; LBL-01:40 finding; RE 01 never cites (quests outside PAR-30..33 gameplay lane sample)
- `tools/parse_spawners.py` — 538L producer; LBL-01:42; no RE ticket
- `tools/parse_state_tree.py` — 1587L producer; LBL-01:62; RE 08-25 StateTree runtime UNVERIFIED but producer itself uncited
- `tools/parse_stealthball_array.py` — 426L producer; LBL-01:49; appendix stealth-ball formula settled native-side (08-adjacent), producer uncited
- `tools/parse_unlocks.py` — 754L producer feeding unlock_catalog.gd (itself GAP); no RE ticket
- `tools/usd_to_gltf.py` — 539L USD->glTF converter; PR-01:173 + LBL-01:57 findings; no RE ticket

### 4b. Findings with no RE mapping

- WEAK: 42 rows (§3b) — adjudication plausible by basename/constant overlap, not proven; manual confirm recommended for the `pressure_plate.gd` cluster (RE 08-29 is the only basename hit, RE-07/PR-06/LBL-06/LBL-07 plate findings likely need a dedicated ticket) and the `audio_manager.gd`/`auto_exposure.gd` seam rows (04-55 is WP-side only).
- UNMAPPED: 232 rows (§3c). Cluster summary (deterministic): PR-08 (tests/gates/build, 47 mostly `game/tests/*` + `build/qa/*` + REWRITE_SUMMARY-claim rows — RE has no test-tree lane, so this is structural, not an oversight in matching) and LBL-08 (same reason); PR-09 rewrite-diff/claim rows (commit-metadata, breakpoint_mcp, probe-shrapnel — no RE lane owns diff-provenance); LBL-01 residue-pass rows (`parse_quests/parse_nav/parse_collision/parse_anim_meta/check_*.py` producers/gates — same files as §4a GAPs); LBL-02 `post_match_ui/unlock_catalog/tutorial_*/review_mode/focus_nav/clue_reader_ui` rows — same files as §4a GAPs; LBL-04 shader-inventory rows (`tat_*gdshader` wholes, `foyer_dressing`, `authored_collision`, `audio_*`, `auto_exposure_*`, `vo_director`) — same GAP files plus `.gdshader` files outside the `.gd`+.py+.cs census (the shader set itself is unmapped as files; RE-04 adjudicates `tat_sky`/`tat_beam`/`level_niagara` only).

## 5. Commands + verbatim outputs (trimmed)

```bash
$ python3 census: glob game/src/**/*.gd + tools/*.py + tools/tat-extract/*.cs
gd=137 py=94 cs=2 total=233  # obj/ generated .cs excluded (tat-extract/obj/Debug|Release AssemblyInfo/GlobalUsings)

$ python3 ticket parse: start_re over docs/re_validation/0[1-8]*.md
tickets parsed: 584  Counter({'06':125,'02':109,'07':83,'04':79,'05':63,'03':56,'PAR':39,'08':30})

$ python3 file coverage
cited-full=111 cited-base=17 absent=105 (absent+reason=57 gap=48)

$ python3 finding rows (Location-header tables + paragraph rows)
PR-01 rows=94 MAPPED=85 WEAK=0 UNMAPPED=9
PR-02 rows=93 MAPPED=83 WEAK=2 UNMAPPED=8
PR-03 rows=42 MAPPED=40 WEAK=1 UNMAPPED=1
PR-04 rows=59 MAPPED=58 WEAK=0 UNMAPPED=1
PR-05 rows=50 MAPPED=47 WEAK=2 UNMAPPED=1
PR-06 rows=148 MAPPED=126 WEAK=7 UNMAPPED=15
PR-07 rows=81 MAPPED=76 WEAK=1 UNMAPPED=4
PR-08 rows=72 MAPPED=23 WEAK=2 UNMAPPED=47
PR-09 rows=92 MAPPED=61 WEAK=6 UNMAPPED=25
PR-IDX rows=3 MAPPED=2 WEAK=0 UNMAPPED=1
LBL-01 rows=73 MAPPED=49 WEAK=0 UNMAPPED=24
LBL-02 rows=127 MAPPED=109 WEAK=5 UNMAPPED=13
LBL-03 rows=35 MAPPED=32 WEAK=0 UNMAPPED=3
LBL-04 rows=174 MAPPED=134 WEAK=8 UNMAPPED=32
LBL-05 rows=65 MAPPED=60 WEAK=2 UNMAPPED=3
LBL-06 rows=49 MAPPED=45 WEAK=1 UNMAPPED=3
LBL-07 rows=80 MAPPED=58 WEAK=4 UNMAPPED=18
LBL-08 rows=38 MAPPED=13 WEAK=1 UNMAPPED=24
LBL-IDX rows=0 MAPPED=0 WEAK=0 UNMAPPED=0
TOTAL rows=1375 MAPPED=1101 WEAK=42 UNMAPPED=232

$ cross-check vs source INDEX prose (live)
PR-02: INDEX 'rows 1-93' (parse 93 OK); PR-03: '42 findings' (parse 42 OK); PR-04: '59 rows machine-checked' (parse 59 OK)
LBL-04: INDEX '103 rows' vs live parse 174 (follow-up passes appended; INDEX prose stale — live count used)
```

## 6. Honest residuals (not covered by this matrix)

- **Runtime behaviour:** this matrix proves citation coverage (path/constant overlap between audits and RE tickets). It runs no Godot/make/gate and proves no runtime PASS. RE tickets marked UNVERIFIED/STILL_UNVERIFIED remain unverified here too.
- **KF pixels:** visual-frame claims (KF001–KF040+) are adjudicated inside RE tickets (viewed frames cited per ticket); this matrix does not re-view pixels and maps KF-only findings by shared path text only. Rows whose only anchor is a KF image path with no code path score WEAK/UNMAPPED even if a ticket viewed the same frame.
- **`.gdshader` / `.glsl` / scene / config files** are outside the 233-file production census (brief scope: `game/src/**/*.gd` + `tools/*.py` + `tools/tat-extract/*.cs`). LBL-04 shader-inventory rows therefore appear as UNMAPPED findings without a corresponding file row; `game/src/core/tat_sky.gdshader`/`tat_beam.gdshader`/`level_niagara.gdshader` are heavily ticketed in RE-04 but not counted as files here.
- **Semantic equivalence:** MAPPED means overlap, not proof. Known soft spots: RE-06 StateTree tickets (06-75..06-80) share `statetree/` paths with PR-06 interpreter/tree_model/trace findings but cite `shadow_runner.gd`/`coverage.gd` — counted WEAK/UNMAPPED above where overlap is basename-only, correctly flagging the interpreter/model gap.

