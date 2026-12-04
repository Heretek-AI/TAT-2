# Comprehensive Codebase, Steam Parity & Inflight Work Audit (`2026-12-04`)

- **Audit Date:** 2026-12-04
- **Clean `HEAD` Audited:** `70742f39` (`fix(gameplay): Steam knockout/respawn loop, skull counter, and loot drop/recovery (#333) (#339)`) via a temporary detached read-only worktree (removed after verification; zero modifications to repo code, data, or config).
- **Inflight State Audited Separately:** Main checkout `$HOME/Projects/TAT-2` (`feat/parity-batch-all`, 64 staged + 3 `AM` unstaged entries), 9 linked OpenCode worktrees (`$HOME/Projects/TAT-2-wt/{b1,b2,c1,c2,c3,r1,r2,r3,r4}`), local/remote branches, and live GitHub PR/issue state (`gh pr list --state open` = `[]`).
- **Steam & UE 5.5 Ground Truth:** `$HOME/Projects/TAT-2/docs/reference/clip_20261203_steam_full/` (`40` segments `S01`–`S40`, `110` keyframes `KF001`–`KF110`, `BREAKDOWN.md`, `PORT_FINDINGS.md`, `COMPARISON_TEMPLATE_FULL.md`, `PARITY_SPEC.md`), `docs/reports/audit-20261203-steam-full-mission.md`, and `$HOME/.steam/steam/steamapps/common/Thick As Thieves/` (build `1.5.193.148559 //TAT/tat_release_nosrc`, `tatp-1.5.148559-release-193`) + extracted UE 5.5 dumps (`extracted/`, `tools/ue4ss/output/CXXHeaderDump/`).

---

## 1. Executive Summary

### 1.1 `HEAD` (`70742f39`) Health vs. Code & Parity Reality
On clean `HEAD` (`70742f39`), the automated daily gates pass (`make check-fast`: 276/0 compile, `run_tests.gd` 368 `PASS:` / 0 fails, `make audit` 12,664/12,703 = 99.7%; `make gate-ratchet`: 72 gates / 67 bindings; `make test-producers`: all pass; `runtime_smoke.sh 45`: 0 errors; `run_e2e_tests.gd`: 311/311). **However, deep code inspection, UE 5.5 reverse engineering, and standalone test execution prove that green daily gates mask serious defects on `HEAD`:**
- **Standalone failure on `HEAD`:** `test_m2_player.gd` **fails live (`M2_SUMMARY: fails=1`)** at `M2.3` (`cam_pos.z = -0.045332` vs `< -0.05`) when run normally without `run_final_gates.sh`'s `--fixed-fps 10` workaround (`#81`), and `make check-fast` does not execute `test_m2_player.gd`.
- **Newly merged `#333` (`PR #339`) has live gameplay/UI regressions:** `hud.show_result()` never hides `respawn_lbl`/`respawn_block_lbl` (leaking respawn UI onto `PostMatchPanel`), `hud._process()` clamps `set_downed_display()` to `0:04` so the countdown appears frozen at `0:04` for the first 5 s of bleed-out before disappearing, `_spawn_dropped_loot()` spawns dropped items `+0.5 m` in mid-air with no floor snap or wall clearance, `is_respawn_blocked()` uses a wall-blind 8 m sphere, `_play_knockout_gloat()` fires on the 10 s bleed-out signal instead of the 5 s respawn loop, and `UIToast` (`MAX_VISIBLE = 4`) evicts KO/drop toasts when 3+ items drop.
- **Core structural bugs on `HEAD`:** `guard_ai` + `reaction_roles` makes `ROLE_CHASER` dead code beyond `1.0 m` (guards cannot chase into melee); `level_loader` initializes `_parity_only` *after* parsing sublevels (bypassing `TAT2_PARITY_ONLY`), leaves `198`/`108` movable vault/goo meshes static-batched with collision, transposes Niagara `Basis` matrices, skips `_merge_skip_visual` recovery in async load, and scopes `safe_room_links` per sublevel; `tat_npr.gdshader` uses inverted reverse-Z depth (fading SNN out near camera and keeping it at infinity); `audio_manager._is_indoor()` hits the exact `Array[PhysicsBody3D]` -> `Array[RID]` type error previously fixed in `_occluded()`; `hearing_occlusion.path()` ignores walls behind a first portal hit and rejects 73.3% (209/285) of authored portals via a 3.0 m broad-phase radius; `light_probe` treats `SpotLight3D` as an omnidirectional sphere; `thief_character` wipes horizontal velocity to 0 every frame during `dash_active` / `dodge_active`; `e2e_errscan_allowlist.txt` masks up to 673 runtime `ERROR:` lines (including 58 broken deferred `hud.gd` calls, 13 freed lambdas, 11 `!is_inside_tree()`, and leaked RIDs), and `T1-22-E` increments `h.passed += 1` before printing `SKIP`.
- **UE 5.5 reverse-engineering contradictions:** Multiple producers (`parse_spawners.py`, `parse_settings.py`, `parse_project_ini.py`, `coop_provenance.json`) label values `"NOT SERIALIZED"` or `"port decision"` even though `$HOME/.steam/steam/steamapps/common/Thick As Thieves/` (`DefaultGame.ini`, `CXXHeaderDump/TAT_enums.hpp`, `GE_HealthPickup.json`, `GA_HoldThrowable.json`, `DT_HearingStimuli`) explicitly authors them (`0.33 * HealthMax` heal vs full heal; `23.0 m/s` throw speed vs `12.0 m/s`; `15.0 m` bottle noise vs `10.0 m`; `DefaultLootSlotSize[2]=3`; `TATProgressionSettings` incl. `CoopXPMultiplier=1.5`; `ETATDifficulty` 0/1/2). Meanwhile, `181` `GA_*` abilities (`#276`), `213` `AnimMontage`s / `317` notifies (`#277`), `85` `TimelineTemplate`s (`#278`), `822` `TATSecurityLockdownComponent`s (`#262`), `1,711` `TATActionNodeComponent_Ambient`, `OldManor.Briefing` / `Mission.OldManor.LootTheRoom`, and `149` device + `1,122` material ignored params remain unconsumed.

### 1.2 Inflight OpenCode State (`feat/parity-batch-all` & `TAT-2-wt/*`)
- **0 open PRs**, **9 dirty uncommitted worktrees** (`b1, b2, c1, c2, c3, r1, r2, r3, r4`, all branched at `70742f39` with zero commits) and **1 staged/unstaged union integration tree** on `feat/parity-batch-all` (`64` staged files `+8,546/-194`, plus `3` `AM` unstaged test edits).
- **Not merge-ready:** Live checks on `feat/parity-batch-all` **FAIL** `run_tests.gd` (`SUMMARY: fails=5`: Suites `65`, `70.6`, `88`, `156` 180s timeout hang, `164` + thousands of `Parameter "fd" is null` errors in `hud.gd:3865`), **FAIL** `make test-producers` (`test_anim_consumer_pins.py`: `AN_ThiefNisha_Zipwire__Reload_Montage`), and **FAIL** `make audit` (3 unrefreshed producer SHA-256 baselines). Worktrees `c1`, `c2`, `c3`, `r1`, `r3`, and `r4` also fail local compile, standalone test, or symlinked-data checks (`r3` has `broken: 31` from a duplicate `var _timing` in `level_loader.gd:8354`).
- **Critical inflight logic defects:** `GameState.has_matching_key` checks `Item.Key.Guildhall` instead of authored `Item.Key.Buildings.Guildhall`; `PostMatchUI` opens synchronously over `spectate`/`LOADING...` on the same frame; `guard_ai` calls non-existent `player.trigger_damage_flash()`; turret `SearchCone` and guard `HipCone` `CylinderMesh` geometries are oriented 180° backwards; `xray_overlay.set_belt_key_icon` / `set_guard_silhouette` and `map_clues_overlay.add_unknown_vault_marker` have 0 callers; `hud.gd` shows KBM `[F]`/`[C]` on lockpick despite listening to `SPACE`/`ESC`; `thief_character.get_look_secondary_prompt()` returning `"[RMB] DROP"` hijacks `_unhandled_input` and breaks hold-to-steal while carrying a prop.

### 1.3 Finding Counts by Attribution & Severity

| Scope | CRITICAL | HIGH | MEDIUM | LOW | INFO | Total |
|---|---:|---:|---:|---:|---:|---:|
| **`HEAD` (`70742f39`)** | 6 | 30 | 28 | 10 | 4 | **78** |
| **Inflight (`feat/parity-batch-all` & `TAT-2-wt/*`)** | 2 | 12 | 9 | 4 | 1 | **28** |

---

## 2. Subsystem Coverage Summary (`HEAD 70742f39`)

Every subsystem across `$HOME/Projects/TAT-2` was inspected (140 `HEAD` source/shader/compute files + 1 `.import` under `game/src/`, plus `game/data/`, `game/tests/`, `tools/`, `build/qa/`, and Steam RE):

| Subsystem | `HEAD` Files Audited | Inflight Delta | Coverage Status | Primary `HEAD` Findings |
|---|---:|---|---|---|
| `game/src/core/` (incl. `collision/`, `vfx/`, shaders) | 53 / 53 | 0 added / 11 modified (`M`) | 100% inspected | `H-C01`, `H-C02`, `H-H01`–`H-H09`, `H-M01`–`H-M11`, `H-L01`–`H-L04`, `H-I04` |
| `game/src/player/` | 3 / 3 | `thief_character.gd` modified | 100% inspected | `H-H10`, `H-M12`–`H-M14`, `H-L05`–`H-L06`, `H-I02` |
| `game/src/ai/` (incl. `statetree/`) | 20 / 20 | `guard_ai.gd` modified | 100% inspected | `H-C03`, `H-H11`–`H-H12`, `H-M15`–`H-M16`, `H-L07`, `H-I03` |
| `game/src/stealth/` | 3 / 3 | None | 100% inspected | `H-H13` |
| `game/src/interact/` | 14 / 14 | 8 files modified | 100% inspected | `H-H14`–`H-H16`, `H-M17`–`H-M19` |
| `game/src/devices/` | 11 / 11 | +2 (`vault_door.gd`, `goo_pipe.gd`) | 100% inspected | `H-C04`, `H-H17`–`H-H18`, `H-M20`, `H-L08` |
| `game/src/missions/` (incl. `den_interactables/`) | 9 / 9 | 2 files modified | 100% inspected | `H-H19`–`H-H20`, `H-M21`–`H-M23` |
| `game/src/quests/` | 4 / 4 | None | 100% inspected | `H-L09` |
| `game/src/ui/` | 23 / 23 | +3 (`map_clues_overlay`, `clue_reader_ui`, `ping_radial_ui`) | 100% inspected | `H-C05`, `H-H21`–`H-H24`, `H-M24`, `H-L10` |
| `game/data/` (`expansion/` + `generated/`) | 6 exp + 442 gen | 0 (unregenerated) | 100% schema/consumer checked (`163/442` read, `279` allowlisted) | `H-H25`–`H-H28`, `H-M25`–`H-M26` |
| `game/tests/` | `run_tests.gd`, `e2e/*`, `test_*`, `probe_*` | +14 added (`A`/`AM`) + 3 modified (`M`) | Live suites + static integrity audited | `H-H29`–`H-H30`, `H-M27`, `H-I01` |
| `tools/` (`tat-extract/`, `parse_*.py`, `check_*.py`, `test_*.py`) | 30 producers + extractor + 34 `test_*.py` (`24` in `make test-producers`) | 3 producers + 1 py test | 100% inventoried; producers cross-checked vs Steam | `H-H25`–`H-H28`, `H-M26` |
| `build/qa/` | 117 scripts (`47 .sh + 45 .gd + 25 .py`; `72` gated, `53` of `92` `.sh`/`.gd` unreferenced) | `capture_p5_ui.gd` modified | Audited + `gate_manifest` / `p3_string_audit` run | `H-H29`–`H-H30`, `H-M27`–`H-M28` |
| Steam UE 5.5 (`Thick As Thieves` + `extracted/` + `CXXHeaderDump/`) | 22,006 manifest entries / 12,453 dumps | N/A (read-only baseline) | Targeted RE across `DefaultGame.ini`, `TAT_enums.hpp`, `GA_*`, `AM_*`, `TimelineTemplate`, `Maps/` | Baseline for `H-H25`–`H-H28` |

---

## 3. Clean `HEAD` (`70742f39`) Findings (Severity-Ordered)

### 3.1 CRITICAL (`6`)

#### [H-C01] `TAT2_PARITY_ONLY` flag initialized too late in `level_loader.gd`, bypassing expansion mesh filtering on parse
- **Severity:** `CRITICAL` | **Category:** `Bug` | **Attribution:** `HEAD 70742f39`
- **Location:** `game/src/core/level_loader.gd:3886-3891` (`_new_build_ctx`), `4169-4170` (`_parse_sublevel_file`), `8261-8265` (`load_sublevels`), `8328-8334` (`load_sublevels_async`)
- **Evidence:** Both `load_sublevels()` (`8261`) and `load_sublevels_async()` (`8328`) invoke `_parse_sublevels_with_graph(...)` *before* calling `_new_build_ctx(...)` (`8265`, `8334`). `_parity_only` and `_content_rule_classes` are initialized inside `_new_build_ctx()`, yet `_parse_sublevel_file()` checks `if _parity_only and _parity_skip_mesh(m_dict, result): continue` (`4169`). On initial map load, `_parity_only` stays `false` throughout JSON parsing, so expansion-tagged meshes are never filtered.

#### [H-C02] Movable vault doors and goo pipe valves remain static-batched with `StaticBody3D` collision (`#258`, `#278`, `#334`)
- **Severity:** `CRITICAL` | **Category:** `Logic Breakdown` / `Gameplay` | **Attribution:** `HEAD 70742f39`
- **Location:** `game/src/core/level_loader.gd:344-350` (`MERGE_EXCLUDE_TOKENS`), `4324-4330` (`_parse_sublevel_file`); `game/data/generated/levels/{Guildhall,OldManor}/*_Gameplay.tatlevel.json` (`198` Guildhall / `108` Old Manor instances)
- **Evidence:** `level_loader.gd:4324` only isolates 4 meshes per-instance (`BEAM_CARD_MESH`, `is_ward_shard`, `GC_BOOKCASE_GLASS_MESH`, `TURRET_HEAD_MESH`). `SM_VaultLargeA_Door`, `SM_VaultLargeA_Wheel`, `SM_VaultDoor`, `SM_GooValve_Body`, and `SM_GooValve_Valve` are batched with static `StaticBody3D` colliders, permanently blocking vault doorways even once dynamic vault doors are spawned.
- **Steam Reference:** `KF086`, `KF095`–`KF096` (sliding circular Chambers Vault door), `KF110` (goo pipe valve).

#### [H-C03] Guard combat `ROLE_CHASER` is unreachable outside `MELEE_RADIUS` (`1.0 m`) — guards cannot chase into melee
- **Severity:** `CRITICAL` | **Category:** `Logic Breakdown` / `Gameplay` | **Attribution:** `HEAD 70742f39`
- **Location:** `game/src/ai/guard_ai.gd:1719-1731` (`_service_combat`); `game/src/ai/reaction_roles.gd:137-153` (`claim_combat`)
- **Evidence:** Whenever `dist > MELEE_RADIUS` (`1.0 m`), `guard_ai.gd:1729` passes `wants_chaser = false` into `_combat_role(player, false)`. In `reaction_roles.gd:143-146`, `if not wants_chaser: return ROLE_RANGED` executes *before* `if claims.has(listener_id): return ROLE_CHASER`. Consequently `if role == COMBAT_ROLE_CHASER:` at `guard_ai.gd:1730` is unreachable outside `1.0 m`, and even an existing chaser immediately loses its claim and retreats to the `2–10 m` `ROLE_RANGED` band if the player steps to `1.01 m`.

#### [H-C04] `169+` authored gameplay `TimelineComponents` deferred as empty `Node3D` (`vault_door`, `goo_pipe`, `junction`, `magnetic_lock`, `acoustic_portal`) & secret bookcases absent (`#278`, `#334`)
- **Severity:** `CRITICAL` | **Category:** `Logic Breakdown` / `Gameplay` | **Attribution:** `HEAD 70742f39`
- **Location:** `game/src/devices/device_layer.gd:35-38, 185-219, 444-449` (`_make_device`); `game/data/generated/gameplay/devices_runtime.json`
- **Evidence:** `_make_device()` omits handlers for `goo_pipe` (`135` runtime placements: `90` Guildhall, `45` OldManor), `vault_door` (`12` runtime placements: `6` Guildhall, `6` OldManor), `junction` (`11`), `magnetic_lock` (`12`), and `acoustic_portal` (`14` loaded / `285` total), falling through to `Node3D.new(); node.set_meta("device_deferred", true)` (`212-214`). Secret bookcase doors (`~10` `TimelineComponents`) have no handler in `devices/` or `interact/`.
- **Steam Reference:** `KF086`, `KF095`–`KF096` (Chambers Vault door unlock + slide + `You opened the vault!`), `KF110` (`[X] TURN VALVE` goo pipe eruption + purple splat).

#### [H-C05] Newly merged `#333` (`PR #339`) HUD leaks `respawn_lbl`/`respawn_block_lbl` onto `PostMatchPanel`, misses KO init/signal disconnect, and evicts dropped-loot toasts
- **Severity:** `CRITICAL` | **Category:** `Bug` / `Gameplay` | **Attribution:** `HEAD 70742f39` (PR #339)
- **Location:** `game/src/ui/hud.gd:1130-1132, 1334-1345, 1458-1471, 2777-2787, 2974-2985`; `game/src/ui/ui_toast.gd:25, 237-242`
- **Evidence:**
  1. `hud.show_result()` (`2777-2787`) hides `downed_lbl` and modals, **never calling `set_respawn_prompt(false)`** or clearing `_respawn_open`, leaving `[F]/[X] [HOLD] RESPAWN` and `respawn_block_lbl` visible over `PostMatchPanel` if time expires while downed.
  2. `_setup_authored_toast()` (`1130-1132`) connects `knockout_count_changed` without seeding initial `GameState.knockout_count`, and `_exit_tree()` (`1334-1345`) forgets to disconnect `carried_loot_changed`.
  3. `skull_lbl` (`1458-1471, 2985`) renders Unicode `"☠"` with no `add_theme_font_override("font", ...)` (default engine fallback font) in a fixed `52x20` box.
  4. `UIToast.MAX_VISIBLE := 4` (`ui_toast.gd:25, 237-242`) immediately `queue_free()`s oldest live toasts when >4 are queued; on KO with 3+ carried items + `QuestObjectiveUncomplete`, the KO and first dropped-loot toasts (`KF100`) are evicted before being seen.

#### [H-C06] `test_m2_player.gd` fails live on clean `HEAD` (`M2.3`) without `--fixed-fps 10` (`#81`)
- **Severity:** `CRITICAL` | **Category:** `Bug` / `Test Integrity` | **Attribution:** `HEAD 70742f39`
- **Location:** `game/tests/test_m2_player.gd:103, 182-191`; `build/qa/run_final_gates.sh:286-293`
- **Evidence:** Running `tools/godot --headless --path game --script res://tests/test_m2_player.gd` on clean `HEAD` exits `1` (`M2_SUMMARY: fails=1`): `FAIL: M2.3 1P anim check failed: zw=true(AN_ThiefNisha_Zipwire_StandIdle) cam_pos=(0.192253, -0.617012, -0.045332) sb=true disg=true`. `make check-fast` omits `test_m2_player.gd`, and `run_final_gates.sh:289-292` injects `--fixed-fps 10` to force `dt = 0.1s` so the 0.2s crossfade clears `-0.05` (`-0.094`) in one frame instead of testing deterministic animation advancement (`seek()`/`advance()`).

---

### 3.2 HIGH (`30`)

| ID | Category | Location & Symbols | Concrete Evidence & Steam / UE 5.5 Baseline |
|---|---|---|---|
| **H-H01** | `Bug` | `game/src/core/level_loader.gd:7879-7887` (`_spawn_level_niagara`) | Constructs `Basis` row-major (`b[0..2], b[3..5], b[6..8]`) vs column-major `_record_basis` (`8701-8706`) and `_build_volumes` (`7756-7763`), transposing/inverting rotated Niagara placements before scaling. |
| **H-H02** | `Logic Breakdown` / `Visual Fidelity` | `game/src/core/level_loader.gd:7865-7874`; `vfx/level_niagara_culler.gd:16-19,49-68`; `vfx/sprite_masks.gd:12-15` | Skips event-gated Niagara placements (`if not active: continue`) contrary to `level_niagara_culler.gd:16-19`; `set_system_active()` has **0 callers** in `game/src/`. Only `6/29` sampled sprite textures pass `SpriteMasks.acceptable()`, collapsing 120 systems (`#279`) onto additive billboards (`level_niagara.gdshader`). |
| **H-H03** | `Bug` | `game/src/core/level_loader.gd:8392-8395` (`load_sublevels_async`) | Unlike sync `_build_draw_items()` (`6487`), ignores `merged_instances < 0` failure and never clears `"_merge_skip_visual"`, silently dropping geometry on failed async cell merges under `TAT2_MERGE_CELLS=plain`. |
| **H-H04** | `Logic Breakdown` | `game/src/core/level_loader.gd:4410-4461` (`_parse_sublevel_file`) | `safe_room_links` is local to each `.tatlevel.json` sublevel; links between `BP_TATSafeRoom` (`Guildhall_P`) and `TATSafeRoomPlayerStart` (`Guildhall_Gameplay`) are not resolved globally across sublevels. |
| **H-H05** | `Visual Fidelity` / `Logic Breakdown` | `game/src/core/level_loader.gd:6915-6963` (`plan_light_selection`); `mobile_profile.gd:14` | `160` light budget vs `982` Guildhall lights (`#91`) uses wall-blind Euclidean `_spill()` and applies Guildhall coordinate bounds (`6948`) without checking `map_hint == "guildhall"`. |
| **H-H06** | `Bug` / `Visual Fidelity` | `game/src/core/tat_npr.gdshader:28-33,65-69,88-91`; `ose_renderer.gd:54-73` | Reads unlinearized Godot reverse-Z depth (`1.0` near, `0.0` far) into `smoothstep(12.5, 35.0, center_d * 35.0)`, fading SNN **out** near camera and keeping it full-strength at infinity; `_resize()` ignores camera FOV changes. |
| **H-H07** | `Bug` | `game/src/core/vfx_manager.gd:546-572` (`spawn_footprint_decal`); `340-348` (`spawn_window_godray`) | `spawn_footprint_decal()` mutates shared `_footprint_quad.material` across all active footprint instances, resetting alpha on each step. `spawn_window_godray() -> Node3D` has a bare `return` (`348`) violating its typed return signature. |
| **H-H08** | `Bug` / `Gameplay` | `game/src/core/audio_manager.gd:1815-1848` (`_scene_surface`, `_is_indoor`) | `_is_indoor()` (`1844`) calls `excluded.append_array(body.get_collision_exceptions())` on `Array[RID]` (same runtime script error previously fixed in `_occluded()` `1243-1247`); `_scene_surface()` discards `preferred` footstep surfaces (`Carpet`, `Glass`, `Metal`). |
| **H-H09** | `Logic Breakdown` / `Bug` | `game/src/core/save_system.gd:1185-1202, 1243-1288, 1328-1383` | `record_contract_complete()` omits `major_loot`/`minor_loot` XP and awards 0 XP on `No Contract` runs (Steam `KF104`–`KF105` awarded `+150 XP`: 100 getaway, 20 mission, 12 major, 18 minor); `write_save()` ignores `_load_failed`, risking overwriting a corrupt save. |
| **H-H10** | `Bug` / `Gameplay` | `game/src/player/thief_character.gd:1831-1837, 3527-3575` (`_physics_process`, `_use_dash`, `_do_dodge`) | Sets `velocity.x = 0.0; velocity.z = 0.0` every physics frame while `dash_active` or `dodge_active` is `true`, turning `#276` dash (`8 m/s`) and dodge (`10 m/s`) into a 0.2–0.3 s stationary freeze. |
| **H-H11** | `Bug` / `Gameplay` | `game/src/ai/hearing_occlusion.gd:99-116, 142, 172`; `game/data/generated/gameplay/hearing.json` | `path()` returns `clear = true` on the first portal hit without continuing the ray (ignoring walls behind portals); `PORTAL_BROAD_PHASE_M = 3.0` falsely rejects **209/285 (73.3%)** authored portals (up to `16.94 m` half-diagonal); `closed_door_at` uses a fixed `1.6 m` pivot radius. |
| **H-H12** | `Gameplay` / `Steam Parity` | `game/src/ai/guard_ai.gd:2538-2565, 2601-2637`; `guard_carried_item.gd:9-13` | `#334` Pickpocket & KO loot never check `GameState.has_stolen_key()`, stealing duplicate keys and re-awarding value instead of `"ALREADY HAVE KEY"` (`KF047`); prompts hardcode `"[F] PICK POCKET"`. |
| **H-H13** | `Bug` / `Gameplay` | `game/src/stealth/light_probe.gd:208-221, 231-239`; `thief_character.gd:1410-1423` | `SpotLight3D` checked only by `dist_sq <= spot_range^2` without cone direction/angle (`-basis.z` / `spot_angle`), illuminating the player behind/outside spotlight cones; `_directional_occluded` uses local `light.basis` instead of `global_transform.basis`. |
| **H-H14** | `Gameplay` / `Steam Parity` | `game/src/interact/lockable_door.gd:23-27`; `swinging_door.gd:174-205`; `loot_container.gd:274-280`; `game_state.gd:761-762` | `#334` `GameState.has_stolen_key()` has **0 callers** in `game/src/`. `CanBeLockpicked == false` key-only doors/containers are stripped of locks instead of gated on `ST_Lockpicking.LockPicking.Lock.KeyRequired` (`KF082`, `KF094`–`KF095`). |
| **H-H15** | `Gameplay` / `Steam Parity` | `game/src/interact/clue_item.gd:88-114`; `game/src/ui/hud.gd:3029-3039` | `#336` Clues are one-shot (`if collected: return`), hardcode `[E]`/`[Read]`, have no parchment reader modal (`KF077`, `KF085`), truncate to `110` chars in a toast, and suffer a `5.5 s` uncancelled timer race hiding a second clue early. |
| **H-H16** | `Gameplay` / `Steam Parity` | `game/src/interact/world_pickup.gd:123-151`; `thief_character.gd:3520-3524` | `#338` Bottles convert to abstract `charges["bottle"]` with hardcoded `[E]` prompts rather than physical prop carry/drop (`[LT] DROP`, `KF091`). |
| **H-H17** | `Visual Fidelity` / `Gameplay` | `game/src/devices/security_turret.gd:42-54,285-315,642-705`; `turret_projectile.gd:21-95` | `#337` Cool blue-white `SpotLight3D` without volumetric cone (`KF050`), never switches beam color to red on alarm (only 3.5 cm `LensLamp` changes, `KF051`), and fires gray arrow shafts instead of cyan electric lightning KO (`KF053`). |
| **H-H18** | `Visual Fidelity` / `Gameplay` | `game/src/devices/pressure_plate.gd:84-107` | `#337` `_build()` creates only a `CollisionShape3D` (`SphereShape3D`) with **zero `MeshInstance3D`**, leaving the `BP_Detector_PressurePlate_C` runtime trigger actor without its own visual mesh (unlike Steam `KF090` red-lit floor plates; static floor plate geometry in `review_guildhall_06_vault.png` comes from baked level meshes, not `pressure_plate.gd`). |
| **H-H19** | `Bug` / `Gameplay` | `game/src/missions/mission_controller.gd:5882-5908` (`_spawn_dropped_loot`) | `#333` (PR #339): spawns KO-dropped loot `+0.5 m` in mid-air at grid offsets without `_ground_spawn_node()` or wall clearance rays, letting items float or clip into walls/pillars (`KF101`). |
| **H-H20** | `Bug` / `Gameplay` | `game/src/missions/mission_controller.gd:5732, 5811-5837` (`is_respawn_blocked`) | `#333` (PR #339): checks a naive 3D `8.0 m` sphere radius around player spawn, allowing guards on the far side of walls or adjacent floors to block `[HOLD] RESPAWN` indefinitely. |
| **H-H21** | `Bug` / `Visual Fidelity` | `game/src/core/tat_xray.gdshader:9,21-28`; `xray_overlay.gd:16-80` | Declares `: source_color` on linear HDR `Color(5,0,0)` (sRGB-corrupting intensity), lacks `!FRONT_FACING` normal flip under `cull_disabled`, skips category switches while `_xray_on == true`, and lacks Steam green safe-room silhouette (`KF069`) / Vistara red belt-key icons (`KF080`, `KF090`, `#337`). |
| **H-H22** | `Gameplay` / `Steam Parity` | `game/src/ui/hud.gd:419-423,1061-1109`; `mission_controller.gd:3786-3845` | `#338` `safe_room_linked` is never set `true` in `game/src/` (`SafeRoomMarker` permanently hidden), and `safe_room_marker` is added to `_root` with zero position/anchors (overlapping `(0,0)` top-left stack if enabled, vs Steam `KF035`). |
| **H-H23** | `Gameplay` / `Steam Parity` | `game/src/ui/hud.gd:1157-1164,2536-2580,2777-2836,3545-3546`; `ui_toast.gd:74-116`; `post_match_ui.gd:360-490` | `#335` Endgame timer prints invented `"DOOR MM:SS"` instead of red `"2ND FLOOR EXIT MM:SS"` (`KF098`); stash toast omits minor loot & delta/total format (`KF083`); post-match headers `"ESCAPED"`, omits `Stashed Cash`, `Major/Minor Loot`, `No Contract`, `Matchmaking/Co-op Bonus`, and `xp_before -> xp_after` bar tween (`KF104`–`KF105`). |
| **H-H24** | `Gameplay` / `Steam Parity` | `game/src/ui/hud.gd:659,855-886,1320-1332,2235-2365,3228-3388,4403-4945`; `input_glyphs.gd:270-275`; `settings_ui.gd`; `ledger_ui.gd`; `wardrobe_ui.gd`; `contract_table_ui.gd` | `#336`/`#338`: Single teal `TACTICAL MAP` (no parchment/floors/clues/clock/`AUTO`/`???`); cyan lockpick tumblers + `[SPACE]/[LMB]`/`[ESC]` KBM-only; mouse-only Ping Wheel without `ALERT`; `input_glyphs.icon_name()` has 0 callers; `_set_prompt` clobbers `[E]->F` even on pad; Settings Video shows vertical FOV `54` without Window Mode/Resolution/FPS Limit/Custom (`KF026`); Ledger/Wardrobe/Settings/MapTable hardcode KBM `[Q]/[E]`/`[H]/[R]/[F]`. |
| **H-H25** | `Hallucinated Setting` | `tools/parse_spawners.py:13-16,338-345`; `game/data/generated/gameplay/spawners.json` | Falsely claims `"NOT SERIALIZED"` and invents full heal, `12.0 m/s` bottle throw, and `10.0 m` bottle noise. UE 5.5 explicitly serializes **`0.33 * HealthMax`** (`GE_HealthPickup.json:34-99`), **`23.0 m/s`** (`GA_HoldThrowable.json` `MaxSpeed: 2300.0`), and **`15.0 m`** (`BP_Throwable_Base_Projectile.json` + `DT_HearingStimuli` / `hearing.json`). |
| **H-H26** | `Hallucinated Setting` / `Logic Breakdown` | `tools/parse_settings.py:296,321-327`; `tools/parse_project_ini.py:7,89,146-154`; `game/data/expansion/coop_provenance.json:59` | Falsely claims XP amounts, `CoopXPMultiplier`, `major_slot_cost: 3`, and `ETATDifficulty` indices are unauthored/port decisions: `DefaultGame.ini` (`721-735`, `652-665`) + `CXXHeaderDump/TAT_enums.hpp` (`312-317, 600-605`) explicitly author all of them plus ~25 unparsed tuning sections (`TATLockpickingSettings`, `OSELightDetectionSettings`, `TATUnifiedStealthSettings`, `TATPlayerInventorySettings`, `OSECameraSettings`, `RespawnPenalty=-200`). |
| **H-H27** | `Logic Breakdown` / `Data Gap` | `tools/parse_quests.py:10,56`; `tools/parse_contracts.py:34-71,138-172` | Omits `ST_MatchQuest_Facts_OldManor.json` (`briefing_present: false` for all 3 Old Manor missions) and omits `Mission.OldManor.LootTheRoom` (`QG_OldManor_LootTheRoom.json` has `Node_16=4000`, `Node_15=6000`, `Node_17=8000` — note out-of-order node suffixes). |
| **H-H28** | `Logic Breakdown` / `Data Gap` | `tools/parse_devices.py:1478-1498,1653-1662`; `tools/parse_tables.py:1318-1519`; `tools/parser_ignored_params.json`; `extracted/json/` | `parse_devices.py` hardcodes `vault_door.slide_seconds=8.0`, queries `BP_OSESimpleWindow_C` for `vault_door` `MaxLockLevel`, hardcodes `noise_alarm.metric`, and leaves **149 device params + 1,122 material params** unreviewed. Unparsed UE 5.5 systems: `181` `GA_*` abilities (`#276`), `213` `AnimMontage`s / `317` notifies (`#277`), `85` `TimelineTemplate`s (`#278`), `822` `TATSecurityLockdownComponent` + `1,711` `TATActionNodeComponent_Ambient` + `741` `IncorrectObjectState` + `162` `TATSpawnModifierGrantItems` + `127` `BP_Puddle_C` (`#262`); multi-spawner `_actor_spawner_component_fields` drops all siblings. |
| **H-H29** | `Bug` / `Test Integrity` | `build/qa/runtime_smoke_scan.sh:30,63-74`; `build/qa/e2e_errscan_allowlist.txt:28-42` | `runtime_smoke_scan.sh` defines `$ALLOW` and never reads it, while unconditionally allowing `Parameter "fd" is null`. `e2e_errscan_allowlist.txt` masks up to **638 `run_tests` + 33 `e2e` + 2 `e2e_a2` ERRORs** (58 broken `hud.gd::_hide_loot_label_if_grouped` deferred calls, 13 freed lambdas, 11 `!is_inside_tree()`, 10 null materials, 1 leaked `RendererSceneCull::Instance` RID). |
| **H-H30** | `Test Integrity` | `game/tests/e2e/e2e_tier1_features.gd:2042-2045`; `probe_geometry_placement.gd:411-416`; `test_m2_player.gd` | `T1-22-E` increments `h.passed += 1` *before* printing `SKIP` when Steam refs are missing; `probe_geometry_placement.gd` emits `PASS` when skipping `--load-map`; `test_m2_player.gd` calls private `_` methods directly and depends on `--fixed-fps 10`. |

---

### 3.3 MEDIUM (`28`)

| ID | Category | Location & Symbols | Concrete Evidence |
|---|---|---|---|
| **H-M01** | `Bug` / `Visual Fidelity` | `tat_escape_portal.gdshader:19-22,103-104`; `tat_vine_lock.gdshader:26`; `tat_alarm.gdshader:9`; `level_niagara.gdshader:21` | Declares `: source_color` on linear UE `LinearColor` parameters (sRGB-distorting colors), and `tat_escape_portal` multiplies alpha twice under `blend_add` (`a^2` fringe dimming). |
| **H-M02** | `Bug` / `Visual Fidelity` | `game/src/core/tat_landscape.gdshader:132-158` | Divides puddle tint by `total` when `0.001 < total < 1.0`, and overwrites brick fallback with flat puddle color when `total <= 0.001`. |
| **H-M03** | `Visual Fidelity` | `game/src/core/tat_vine_lock.gdshader:18-21`; `devices/vine_lock.gd:15-63` | Omits 2048 px `T_DoorWard_Mask.png`, rendering a flat `2.6x3.4 m` quad with invented `0.35 s` dwell shatter instead of 3D thorny vines (`KF072`, `KF076`, `#337`). |
| **H-M04** | `Visual Fidelity` | `game/src/core/tat_ward.gdshader`; `tat_ward_shard.gdshader:9-13,25` | Procedural object-space grid + hardcoded purple shard color (ignoring MID `WardColor`), diverging from Steam's undulating perimeter energy/flame border (`KF072`). |
| **H-M05** | `Bug` / `Visual Fidelity` | `game/src/core/tat_lens_rain.gdshader:9,21` | `screen_tex` lacks `repeat_disable`, allowing edge-wrap artifacts when refraction offset exceeds `[0, 1]`. |
| **H-M06** | `Logic Breakdown` | `game/src/core/save_system.gd:312-320,420-443` | `apply_saved_settings()` ignores `window_mode`, lacks `resolution`, `fps_limit`, `display_monitor`, `motion_blur`, and vertical->horizontal FOV mapping (`KF026`, `#338`). |
| **H-M07** | `Bug` | `game/src/core/audio_manager.gd:2631-2639` (`_horn_second_blast`) | Checks `tree != null` then calls `await get_tree().create_timer(0.15).timeout` unsafely instead of `tree`. |
| **H-M08** | `Logic Breakdown` / `Visual Fidelity` | `game/src/core/audio_manager.gd:2309-2382,2458-2504`; `audio_mix.json:5-13`; `audio_control.json` | Menu `title_music_enabled` stays `true` despite silent Steam menu (`#282`); loading silence polls at `LOADING_SYNC_MS`; only `180/1,296` Wwise events, `14/23` switch groups, `4/8` state groups, `14/48` RTPCs named (`#264`). |
| **H-M09** | `Bug` / `Visual Fidelity` | `game/src/core/auto_exposure_controller.gd:123-147`; `auto_exposure.gd:95-104`; `cubemap_loader.gd:71-80` | `_exit_tree()` leaks `AutoExposureMeter` on shared `camera.compositor` when `_owns_compositor == false`; AEM (`"fixed"`) and IBL (`"off"`) disabled by default (`#284`). |
| **H-M10** | `Bug` | `game/src/core/input_context.gd:26-53, 300-313` | `_tick_cancel_distance()` mutates `_modals` mid-iteration (`pop_modal`) and `return`s early; `LOCKPICK_DISABLED` omits `primary_action`/`secondary_action`/`secondary_interact`. |
| **H-M11** | `Logic Breakdown` | `game/src/core/save_system.gd:1415-1429`; `progression.gd` | Defers authored `Progression.initial_unlocked_content()` (8) & `post_ftue_unlocked_content()` (3) (`adopted: false`) in favor of curated starter lists. |
| **H-M12** | `Gameplay` / `Steam Parity` | `game/src/player/thief_character.gd:1215-1230,1309-1310,1430,1565-1567,4886-4896` | `#276` `"dash"` slot 5 has no input binding (`tool_1`..`4` only), falls back to blackjack viewmodel, and displays `"TAKEDOWN"` reticle. |
| **H-M13** | `Dead Code` / `Bug` | `game/src/player/thief_character.gd:894-896,3577-3696` | `_try_climb_down`, `_toggle_heightened_senses`, and 14 stagger wrapper functions have **0 callers**; `_apply_fall_damage` ignores `fall_immunity` metadata set by `_try_climb_down`. |
| **H-M14** | `Steam Parity` | `game/data/generated/gameplay/player_tools.json`; `thief_character.gd:575-611,3526-3696` | `#276` `58` authored abilities vs `4` invented port tools (`53` remain unimplemented); physical `[LT] DROP` prop carry/drop absent (`#338`, `KF091`). |
| **H-M15** | `Logic Breakdown` | `game/src/ai/reaction_roles.gd:197-201`; `guard_ai.gd:1853-1854` | `ReactionRoles.prune()` erases hearing events after `1.5 s`, allowing subsequent guards scanning the same downed body to bypass the max-2 witness cap. |
| **H-M16** | `Visual Fidelity` / `Steam Parity` | `game/src/ai/guard_ai.gd:377-389,667-672,832-847,2406-2507,2568-2598` | `#337` Guards have brown eyes (`MI_Eye_Base_Brown`), no hip `SpotLight3D` cone (only club-lantern `OmniLight3D`), ASCII `Label3D` alert markers (`?`/`!`/`!!`/`ZZZ`), no blue electric baton melee VFX (`KF065`), and no Vistara red belt-key icon (`KF080`). |
| **H-M17** | `Steam Parity` | `game/src/interact/escape_gate.gd:237-252` | `#335` Immediately emits `extracted` -> `hud.show_result()`, skipping Steam's spectate transition (`VIEW THE NEXT/PREVIOUS PLAYER`) and `LOADING...` screen (`KF102`–`KF104`). |
| **H-M18** | `Logic Breakdown` / `Steam Parity` | `game/src/interact/loot_container.gd:404-448,572-626`; `loot_item.gd:117-127,282-289`; `loot_inventory.gd:353-366` | `#336` Uses `(Lv %d)` instead of `LOCK LEVEL <N>`; display cases show `[HOLD] DESTROY` instead of `[HOLD] LOCK` (`KF078`); spawned container loot drops `loot_tag` & `requires_hold_take`; `_deposit_stash` sets `opened = true` before checking result and suppresses repeat empty-stash toasts. |
| **H-M19** | `Bug` / `Contract` | `game/src/interact/loot_inventory.gd:286-322`; `loot_item.gd:209-215,327-332` | `#333` `carry()` drops `fact_ids`, `fact_params`, `fact_source`, `personal_quest_id`, and `authored_actor_class`; `loot_item.set_highlighted(true)` re-shows `Label3D` (`visible = on or is_quest_item`) previously suppressed by `hud.gd`. |
| **H-M20** | `Visual Fidelity` | `game/src/core/tat_beam.gdshader` + `devices/security_beam.gd` (live capture `06_vault.png`) | `#239`/`#313` In `review_guildhall_06_vault.png`, `SM_LightBeam` renders as a thick solid white-gold bloom bar across the upper-mid frame (and street searchlights lack subtle soft cone falloff). |
| **H-M21** | `Bug` / `Steam Parity` | `game/src/missions/mission_controller.gd:5480-5513,5746-5748`; `hud.gd:2966-2974,3477-3481` | `#333` (PR #339) `hud.set_downed_display()` clamps `ceil(seconds)` to `4`, keeping `"Time Until Respawn: 0:04"` frozen during seconds `10..5` then hiding it before counting `0:04..0:00` (`KF053`–`KF055`); `_play_knockout_gloat()` is attached to 10 s `downed` instead of 5 s `_enter_respawn_loop()`, skipping gloat on 5–10 s respawns. |
| **H-M22** | `Hallucinated Setting` / `Steam Parity` | `game/src/missions/mission_controller.gd:5583-5584` | `#335` `_start_endgame()` prints invented `"THE MAGIC DOOR HAS BEEN SUMMONED"` instead of `ST_Toasts.QuestObjectiveComplete` (`"Quest objective is complete! (for now)"`). |
| **H-M23** | `Steam Parity` / `Logic Breakdown` | `den_gramophone_area.gd:7-10`; `den_map_table_area.gd:10-12`; `mission_controller.gd:2905-2910` | `#338` Gramophone says `"TURN ON MUSIC"` instead of `"TURN ON"`; `#98` Map Table prompt (`"ENTER MATCH"`) conflicts with look-at card (`"Prepare for Mission"`). |
| **H-M24** | `Visual Fidelity` | `game/src/ui/hud.gd:1839-1955,3699-3916` | `#225` Fixed prompt widths (`180 px` crank, `380 px` interact) risk clipping long strings; `_crank_prompt_lbl` never refreshes on device switch; crank gem brightness (`0.002` in `ADJUDICATION.md`) unverified by re-capture. |
| **H-M25** | `Hallucinated Setting` | `game/data/expansion/personal_spider.json:242,261-275` | Uses invented `"OldManor.Courtyard.C1"` (0 hits in `OldManor_Gameplay.json`) and claims `"UE pins carry no yaw"` despite `Yaw: -90.0` in `Guildhall_Gameplay.json`. |
| **H-M26** | `Bug` / `Hallucinated Setting` | `tools/parse_niagara_overrides.py:192`; `parse_tables.py:4497`; `parse_gameplay.py:690-699` | `skipped_unknown` counter never incremented/reported; `parse_tables.py` mutates `parse_interactables.py`'s output; `parse_gameplay.py` hardcodes guard capsule (`0.45`/`1.18`) and `AIC_Bouncer` `30.0 m` lose-sight (`AIC_GuardBase` is `25.0 m`). |
| **H-M27** | `Bug` / `QA Gap` | `build/qa/w9/p3_string_audit.py:45-58,111-116,269,381-385`; `tools/gate_ratchet.json` | `EXTRA_FILE_NAMES` omits `escape_gate.gd` & `den_interactables/*.gd` (skipping `DICT_UI_RE`/`HUD_CALL_LITERAL_RE`); dead `--expressions` flag & `if False` expression; `112` invented UI string ceiling; `gate_ratchet.json` `measured_on` lags at `87a4a28`. |
| **H-M28** | `QA Hygiene` | `build/qa/retired_tests.txt:57`; 9 `flatpak` `.sh` scripts; 53 unreferenced `build/qa/` scripts | `test_w7e_endgame.gd` retired leaving 25 escape markers uncovered; 9 QA `.sh` scripts invoke `flatpak` directly instead of `tools/godot` (`AGENTS.md` Rule 7), 5 use `set +e`, 53 `build/qa/` scripts are dead/unreferenced. |

---

### 3.4 LOW (`10`) & INFO (`4`)

- **`H-L01` (Dead Code):** `game_state.gd:43-45` `outfit_body`/`outfit_head`/`calling_card` mirrors have no gameplay reader; `game_state.gd:761-762` `has_stolen_key()` has 0 callers in `game/src/`.
- **`H-L02` (Dead Code):** `vfx_manager.gd:6-9, 873, 1003, 1103, 1161` `QA_ONLY` builders (`spawn_foyer_security_beam`, `spawn_arcane_ward`, `spawn_vine_lock`, `spawn_crimson_alarm`) and `tat_alarm.gdshader` have 0 gameplay callers.
- **`H-L03` (Dead Code):** `animation_library.gd:277-304, 729-751` `get_sections()`, `notify_at()`, and `ensure_tp_combat_clip()` have 0 gameplay callers (`#277`).
- **`H-L04` (Dead Code):** `tat_beam.gdshader:53-61` (5 unused uniforms), `tat_storefront_decal.gdshader:13-17` (4 unused uniforms), `foyer_dressing.gd:161` (unused `root` param).
- **`H-L05` (Bug / State Hygiene):** `thief_character.gd:978-1025` (`#333` PR #339): `_enter_downed()` leaves `staggered`, `stagger_active`, `_interact_hold_sec`, `astral_active` set; `revive()` assumes 100% HP (`GE_SetPlayerAttributesAfterRecoverFromDowned` unextracted).
- **`H-L06` (Input Glyph Bypass):** Hardcoded KBM `[E]`/`[F]` prompts in `thief_character.gd:3105-3124`, `lockable_door.gd:337-353`, `swinging_door.gd:399-430`, `loot_container.gd:427`, `loot_inventory.gd:360-365`, `loot_stash.gd:76-79`, `clue_item.gd:110-113`, `world_pickup.gd:126-131`.
- **`H-L07` (Stealth Mismatch):** `civilian_npc.gd:649-681` `_on_noise_record` omits `astral_active` suppression (present in `guard_ai.gd:2052` and civilian sight `:597`).
- **`H-L08` (Input Glyph Bypass):** `devices/power_source.gd:114-116` hardcodes `"[F] POWER ..."` without `InputGlyphs`.
- **`H-L09` (Input Glyph Bypass):** `quests/npc_clue_actor.gd:24` hardcodes `const PROMPT_TALK = "[E] Talk"`.
- **`H-L10` (Dead UI & Copy):** `hud.gd` retains permanently hidden compat stubs (`lockpick_bar`, `hotbar_lbl`, `slot_count_lbls`) + `PORT COPY` strings (`"DOOR "`, `"TACTICAL MAP"`, `"TUMBLER %d / %d"`, `"MOVE"`, `"OBJECTIVE"`, `"CLUE —"`, `"NOTICE"`, `POST_MATCH_UI` `PORT_XP_EARNED`); `ladder_truck.gd` lacks a `.gd.uid` sidecar.
- **`H-I01` (Data Consumers):** `check_consumers.py` confirms **163 / 442 (36.9%)** generated JSONs are runtime-read; **279 / 442 (63.1%)** are allowlisted (`blocked_on_team: 240` incl. all 221 `ui/layouts/**`, `tables/WwiseAudio/**`, `state_speeds.json`).
- **`H-I02` (Traversal `#254`/`#280`):** Release-to-detach landed on `HEAD`, while Guildhall courtyard->terrace stair headroom pinch (`1.64 m < 1.82 m`) and `CT_WireCrank` lvl-0 (`6.0 s`) remain open.
- **`H-I03` (Inactive StateTree):** `StateTreeWriterSpike`, `StateTreeShadowRunner` (`default=off`), and `ReactionRoles.claim_fixer` remain inactive/unconsumed runtime seams (`#89`, `#139`).
- **`H-I04` (Documented `PORT_APPROX` Constants):** `foyer_dressing.gd`, `weather_profile.gd`, `weather_visuals.gd`, `tat_sky.gdshader`, `niagara_library.gd`, `input_actions.gd:125`, `audio_control.gd`, `audio_mix.json`, and `save_system.gd:1487` (`128`-entry FIFO ledger) carry documented port approximations.

---

## 4. Inflight OpenCode Work, Worktrees & PR Audit (Separate from `HEAD`)

### 4.1 Live Git / Worktree / PR Inventory
- **Open GitHub PRs (`gh pr list --state open`):** `[]` (0 open PRs; PR `#339` for `#333` squash-merged to `main` at `70742f39` on 2026-12-04T03:56:04Z; `25` open issues remain).
- **`git worktree list` (10 active checkouts, all anchored at `70742f39` with 0 new commits):**
  - `$HOME/Projects/TAT-2` `[feat/parity-batch-all]` — **64 staged files** (`+8,546/-194`: 22 added, 42 modified) + **3 unstaged `AM` files** (`game/tests/probe_map_table_tokens_254.gd`, `game/tests/test_batch3_c3_carry_ping_ui.gd`, `game/tests/test_loader_hardening_258.gd`; `git diff --stat`: `3 files changed, +28/-19`).
  - `$HOME/Projects/TAT-2-wt/b1` `[feat/steam-parity-b1]` — 6 modified (`+203/-1`), 5 untracked (`goo_pipe.gd`, `vault_door.gd`, `test_batch2_b1_vault_goo_keys.gd`, `HANDOFF_STEAM_PARITY_BATCHES.md`, `PARITY_SPEC.md`).
  - `$HOME/Projects/TAT-2-wt/b2` `[feat/steam-parity-b2]` — 7 modified (`+632/-15`), 3 untracked (`test_batch2_b2_endgame_postmatch.gd`, `HANDOFF`, `PARITY_SPEC`).
  - `$HOME/Projects/TAT-2-wt/c1` `[feat/steam-parity-c1]` — 7 modified (`+641/-2`), 3 untracked (`test_batch3_c1_vfx_devices.gd`, `HANDOFF`, `PARITY_SPEC`).
  - `$HOME/Projects/TAT-2-wt/c2` `[feat/steam-parity-c2]` — 4 modified (`+147/-21`), 5 untracked (`clue_reader_ui.gd`, `map_clues_overlay.gd`, `test_batch3_c2_map_clues_lockpick.gd`, `HANDOFF`, `PARITY_SPEC`).
  - `$HOME/Projects/TAT-2-wt/c3` `[feat/steam-parity-c3]` — 8 modified (`+659/-99`), 4 untracked (`ping_radial_ui.gd`, `test_batch3_c3_carry_ping_ui.gd`, `HANDOFF`, `PARITY_SPEC`).
  - `$HOME/Projects/TAT-2-wt/r1` `[feat/remain-r1]` — 5 modified (`+273/-11`), 4 untracked (`test_r1_*.gd`); **missing `game/data/generated` symlink**.
  - `$HOME/Projects/TAT-2-wt/r2` `[feat/remain-r2]` — 6 modified (`+170/-6`), 1 untracked (`test_audio_parity_282_264.gd`).
  - `$HOME/Projects/TAT-2-wt/r3` `[feat/remain-r3]` — 5 modified (`+317/-34`), 4 untracked (`probe_abilities_census_276.gd`, `probe_map_table_tokens_254.gd`, `test_loader_hardening_258.gd`, `test_parse_tables_lockdown_ambient_262.py`).
  - `$HOME/Projects/TAT-2-wt/r4` `[feat/remain-r4]` — 1 modified (`capture_p5_ui.gd` `+19/-4`), 1 untracked (`test_den_station_chain.gd`); **missing `game/data/generated` symlink**.

### 4.2 Union / Drift / Overlap Analysis (`feat/parity-batch-all` vs. `b1..r4`)
- **Clean Structural Merges:** `51/64` files are byte-identical to their single originating worktree. Multi-lane overlaps in `guard_ai.gd` (`b1+c1`), `level_loader.gd` (`b1+r1+r3`), `mission_controller.gd` (`b2+c3+r2`), `thief_character.gd` (`c3+r2`), and `hud.gd` (`b2+c2+c3`) preserved all hunks without accidental overwrites (minor smell: `hud.gd:_input` has two sequential `InputEventJoypadButton` blocks at `3628` and `3684`).
- **Integration Fixes Applied ONLY in `feat/parity-batch-all` (not backported to worktrees):** `guard_ai.gd:2673` (`visual_root.add_child(_alert_fill)`), `test_batch3_c1_vfx_devices.gd` (`absf` vs 3-arg `is_equal_approx` + `vine.call("shatter")`), `clue_reader_ui.gd` (`_unhandled_input` joypad), `map_clues_overlay.gd:245` (`auto_floor` cleared on `"clues"`), `run_tests.gd` (`suite 70.9` updated + suites `152`–`165` registered), and `AM` unstaged edits in `probe_map_table_tokens_254.gd`, `test_loader_hardening_258.gd`, and `test_batch3_c3_carry_ping_ui.gd` (`PingRadialScript` -> `PingRadialUIRef`).

### 4.3 Inflight Findings (Separated from `HEAD`)

#### CRITICAL (`2`)
- **`INF-C01` [`feat/parity-batch-all`] Integration Fails `run_tests.gd` (5 Failures + 180s Timeout + Thousands of `hud.gd:3865` Errors), `make test-producers`, and `make audit`:**
  - `run_tests.gd` exits `1` (`SUMMARY: fails=5`, 380 `PASS:`):
    - **Suite `65`** (`6` `CLS_Contract_02` clue node/body/prompt mismatches — broken by C2 `clue_item.gd` prompt refactor);
    - **Suite `70.6`** (`turret failed: ... spot=false lamp=false` — broken by C1 `security_turret.gd` changes);
    - **Suite `88`** (`Spider personal chain settle path: ["readable prompt=[F] READ"]` — broken by C2 `clue_item.gd`);
    - **Suite `156`** (`test_batch3_c3_carry_ping_ui.gd` **TIMEOUT after 180s**, `exit=124` — never called `quit()`; corroborated by standalone `TAT-2-wt/c3` `TIMEOUT (124)` at line 77 before `quit()`);
    - **Suite `164`** (`probe_map_table_tokens_254.gd` fails on Manor `0.399151` vs Guildhall `0.276` highlight comparison even with unstaged `AM` edit);
    - Plus thousands of `ERROR: Parameter "fd" is null.` at `hud.gd:3865` (`_update_objectives_and_loot`).
  - `make test-producers` exits `1`: `tools/test_anim_consumer_pins.py` -> `FAIL: unconsumed: AN_ThiefNisha_Zipwire__Reload_Montage in no table`.
  - `make audit` exits `1` (`3` failures): `parse_tables.py`, `parse_niagara_overrides.py`, and `convert_wwise.py` hashes drift from `tools/audit_baseline.json` because `make normalize` + `--refresh-stamps` have not been run.
- **`INF-C02` [`TAT-2-wt/r3`] `level_loader.gd:8354` Duplicate `var _timing` Breaks Compilation of 31 Scripts:**
  - `check_scripts_compile.gd` fails with `scripts checked: 279, broken: 31` (`Parse Error: There is already a variable named "_timing" declared in this scope`), cascading to `mission_controller.gd`, `thief_character.gd`, `test_loader_hardening_258.gd`, `probe_map_table_tokens_254.gd`, `probe_montages.gd`, and `test_m2_player.gd`. *(Resolved during union into `feat/parity-batch-all`, still broken in `r3`.)*

#### HIGH (`12`)
- **`INF-H01` [`b1`, `feat/parity-batch-all`] Key Tag Prefix Mismatch (`#334`):** `game_state.gd:787-790,816-824` matches `Item.Key.Guildhall` / `Item.Key.OldManor`, missing the actual authored `.tatlevel.json` tags `Item.Key.Buildings.Guildhall` and `Item.Key.Buildings.OldManor`, and formats `"Requires Guildhall to Unlock"` instead of `"Requires Guildhall Key to Unlock"` (pinned by `test_batch2_b1_vault_goo_keys.gd:145`).
- **`INF-H02` [`b2`, `feat/parity-batch-all`] Live Extraction Spectate & `LOADING...` Covered Synchronously by `PostMatchUI` (`#335`):** `hud.gd:2976-2988` reveals `_spectate_box` / `_loading_lbl` and immediately calls `_open_post_match_xp()` (`layer=25`) on the same frame; `escape_gate.cycle_spectate()` and `end_spectate()` have 0 runtime callers.
- **`INF-H03` [`b2`, `feat/parity-batch-all`] `PostMatchUI` Level-Up Bar Clamps to 0 & Page Switch Drops Focus (`#335`):** `post_match_ui.gd:548-576` sets `base = xp_total_for_level(lvl_after)`, clamping `total - base` to `0` until mid-tween on level-ups; `set_page()` (`141-147`) hides the currently focused button without reassigning focus (`gui_get_focus_owner() == null`).
- **`INF-H04` [`c1`, `feat/parity-batch-all`] `xray_overlay.set_belt_key_icon` & `set_guard_silhouette` Have 0 Gameplay Callers (`#337`):** Implemented in `xray_overlay.gd:112-197` and tested only in `test_batch3_c1_vfx_devices.gd` — never wired in `thief_character.gd`, `guard_ai.gd`, or safe-room respawn.
- **`INF-H05` [`c1`, `feat/parity-batch-all`] `guard_ai` Calls Non-Existent `player.trigger_damage_flash()` (`#337`):** `guard_ai.gd:880-881` gates on `player.has_method("trigger_damage_flash")`, which exists only on `C1MockPawn`, never on `thief_character.gd`.
- **`INF-H06` [`c1`, `feat/parity-batch-all`] Turret `SearchCone` & Guard `HipCone` Oriented 180° Backwards (`#337`):** Both `security_turret.gd:345-347,668-674` and `guard_ai.gd:2633-2650` place `CylinderMesh` `top_radius` (narrow tip) at `+fwd` and `bottom_radius` (wide base) at the emitter.
- **`INF-H07` [`c2`, `feat/parity-batch-all`] `loot_item.requires_hold_take` Has 0 Setters & Bypasses `"INVENTORY FULL"` (`#336`):** Never set by `loot_container.gd` or `mission_controller.gd`, and `loot_item.gd:274` short-circuits before `LootInventoryScript.prompt_for(self)`.
- **`INF-H08` [`c2`, `feat/parity-batch-all`] `map_clues_overlay` `???` Markers Unwired & Unaligned (`#336`):** `add_unknown_vault_marker`/`set_unknown_vault_markers` (`68-76,218-237`) have 0 callers in `game/src/`, `UnknownVaultLayer` hardcodes `world_span = 120.0` independent of `TacticalMapDraw`, and `select_prev/next_clue()` never scroll `_clues_scroll`.
- **`INF-H09` [`c2`, `feat/parity-batch-all`] KBM Lockpick Prompt Displays `[F]` / `[C]` Instead of `[SPACE]` / `[ESC]` (`#336`):** `hud.gd:2339,4735` prints `InputGlyphs.bracket("interact")` / `bracket("crouch")` (`[F]`/`[C]` on KBM), while `hud._input` (`3575-3595`) listens to `KEY_SPACE`/`MOUSE_BUTTON_LEFT`/`KEY_ESCAPE`; `_on_input_device_changed()` never updates `_lockpick_status_lbl`.
- **`INF-H10` [`c3`, `feat/parity-batch-all`] `get_look_secondary_prompt()` Returning `"[RMB] DROP"` Breaks Hold-to-Steal (`#338`):** `thief_character.gd:1185` enters the hold-secondary deferred branch whenever `get_look_secondary_prompt() != ""`, skipping `get_hold_interactable()` and delaying `F` taps until release whenever carrying a prop.
- **`INF-H11` [`c1`, `c2`, `c3`] Worktree Compile / Standalone Test Failures:** `c1` fails `check_scripts_compile.gd` (`broken: 1`, 3-arg `is_equal_approx`); `c2` standalone `test_batch3_c2_map_clues_lockpick.gd` fails (`Identifier not found: GameState`); `c3` standalone `test_batch3_c3_carry_ping_ui.gd` times out (`exit=124` after 60s due to missing `AudioManager`/`GameState` autoloads -> `new()` error before `quit()`).
- **`INF-H12` [`r1`, `r4`] Missing `game/data/generated` Symlinks Break `p3_string_audit` & `r1` Niagara/Lighting Tests:** `r1` (`test_r1_niagara_status.gd` 5 fails, `test_r1_scene_lighting_trace.gd` 1 fail) and `r4` both fail `p3_string_audit.py` (`authored=0 < 195`) because `game/data/generated` is not symlinked.

#### MEDIUM (`9`), LOW (`4`), INFO (`1`)
- **`INF-M01` [`b1`, `main`]:** `lockable_door.set_key_lock()` (`365-367`) has 0 callers in `game/src/`.
- **`INF-M02` [`b1`, `main`]:** `vault_door.gd` declares `signal opened` (`19`) and never emits it; `double` leaves slide in the same `-X` direction overlapping across center (`187-189,295-297`); spin->slide tick double-counts `delta` (`285-291`).
- **`INF-M03` [`b2`, `main`]:** `mission_controller._start_endgame()` (`5590`) retains invented `"THE MAGIC DOOR HAS BEEN SUMMONED"` toast alongside `QuestObjectiveComplete`.
- **`INF-M04` [`c1`, `main`]:** `pressure_plate.gd:171` and `vfx_manager.gd:1513` allocate tweens on `SceneTree` rather than owned nodes; `LAMP_SPOTTED_COLOR` (`security_turret.gd:53`) is unused.
- **`INF-M05` [`c2`, `main`]:** `ClueReaderUI` does not block player movement/actions in `thief_character.can_act()`.
- **`INF-M06` [`c3`, `main`]:** `hud._refresh_den_glyphs()` (`3437-3448`) skips `_den_card_lines_box` keycap rebuild; `SaveSystem.apply_saved_settings()` ignores `window_mode`/`resolution`/`fps_limit` on boot until Settings opens.
- **`INF-M07` [`r3`, `main` `AM`]:** `test_loader_hardening_258.gd` unstaged edit removed the freed-parent `_async_parent_alive` check (due to typed `parent: Node3D` parameter); `probe_map_table_tokens_254.gd` & `test_loader_hardening_258.gd` lack `await process_frame` after `queue_free()`.
- **`INF-M08` [`main`]:** `run_tests.gd:8143-8154` (suites `154..160`, `162..165`) checks bare label prefixes instead of requiring `PASS` / `fails=0`.
- **`INF-M09` [`b1..r4`]:** All 9 worktrees fail `gate_manifest.py` locally (`orphans=1..4`) because `run_tests.gd` registration lives only in `feat/parity-batch-all`.
- **`INF-L01` (`b1`):** `goo_pipe._clear_blobs(keep_host)` has an unused `keep_host` parameter (`goo_pipe.gd:296`).
- **`INF-L02` (`b2`):** `ui_toast.show_stash_value_changed(..., duration_s)` ignores its `duration_s` parameter (`ui_toast.gd:140-141`).
- **`INF-L03` (`c3`):** `thief_character.drop_carried_prop` leaves `Area3D` `WorldPickup` floating at camera-lower height (`thief_character.gd:3534-3581`).
- **`INF-L04` (`r1`/`r2`/`r3`):** Normalized data outputs (`niagara_overrides.json`, `audio_events.json`, `tatlevel.json` `lockdown_binds`) have not been regenerated via `make normalize` yet.
- **`INF-I01` (Hygiene Risk):** `docs/HANDOFF_STEAM_PARITY_BATCHES.md:69` contains a literal posix home-path example string in a file scanned by `.github/workflows/hygiene.yml`.

---

## 5. Verification Log & Visual Capture Summary

### 5.1 Clean `HEAD` (`70742f39`) Live Runs (Temporary Detached Worktree)

| Check | Outcome | Verbatim Key Output |
|---|---|---|
| `make check-fast` | **PASS (0)** | `scripts checked: 276, broken: 0`; `run_tests.gd`: `368 PASS`, `SUMMARY: fails=0`; `AUDIT PASS` (`12664/12703` = 99.7%, `unexpected 0`) |
| `make gate-ratchet` | **PASS (0)** | `CONTENT_OVERRIDES: PASS`; `runner/binding self-check 72 gates, 67 ratchet bindings`; `GATE_RATCHET: PASS` |
| `make test-producers` | **PASS (0)** | All `tools/test_*.py` suites green |
| `build/qa/gate_manifest.py` | **PASS (0)** | `GATE_MANIFEST: tracked=146 reachable=107 retired=39 orphans=0` |
| `build/qa/w9/p3_string_audit.py` | **PASS (0)** | `UI_STRINGS total=318 routed=318 authored=207 routed_authored=207 invented=111` |
| `build/qa/test_perf_guard.sh` | **PASS (0)** | `PERF_GUARD_TEST PASS checks=87 fails=0` |
| `build/qa/runtime_smoke.sh 45` | **PASS (0)** | `RUNTIME_SMOKE_SCAN PASS exit=124 errors=0 raw=0 allowed=0 script_errors=0 shader_errors=0 mission_ready=1` |
| `res://tests/e2e/run_e2e_tests.gd` | **PASS (0)** | `SUMMARY: fails=0 passed=311 total=311` (32 `ERROR:` & 111 `WARNING:` lines in-run within allowlist ceilings; 3 RID / 19 ObjectDB / 2 resources leaked at exit) |
| `probe_p1_doors` / `probe_p1_beams` / `probe_niagara` / `test_steam_parity_333` | **PASS (0)** | `49/0`, `9/0`, `NIAGARA_PROBE PASS`, `STEAM_PARITY_333_SUMMARY: fails=0 checks=40` |
| `res://tests/test_m2_player.gd` | **FAIL (1)** | `FAIL: M2.3 1P anim check failed: zw=true(AN_ThiefNisha_Zipwire_StandIdle) cam_pos=(0.192253, -0.617012, -0.045332) sb=true disg=true` / `M2_SUMMARY: fails=1` |
| `review_mode.tscn --map=guildhall` (GPU capture, `DISPLAY=:0`) | **PASS (0)** | `CAPTURE_EXIT=0`, 6 PNGs; inspected `01_kf16_gate.png` (wet ground/gate/postbox/clocktower clean, `lights=160`) and `06_vault.png` (static floor plates lack red emissive indicators, missing turret volumetric cones, and bright horizontal `SM_LightBeam` bloom bar) |
| Non-Godot data checks (`check_generated_schemas`, `check_consumers`, `check_logic_data`) | **PASS (0)** | `GENERATED_SCHEMAS PASS files=20 allowed=20`; `KEY_CONTRACTS PASS files=38 keys=283`; `163/442` runtime-read / `279` allowlisted; `LOGIC_DATA PASS: 22750 checks, 0 failures` |
| Full 72-gate `run_final_gates.sh`, `linux-build`, `OldManor`/`FTUE` GPU captures | **NOT VERIFIED** | Not run (out of read-only audit scope / time) |

### 5.2 Inflight `feat/parity-batch-all` & `TAT-2-wt/*` Live Runs (Read-Only)
- **`feat/parity-batch-all` (`TAT-2`):** `check_scripts_compile.gd` (`295/0`), `p3_string_audit.py` (`383/280/103`), `check_literal_greps.py` (`0` hits), `gate_manifest.py` (`160/121/39/0`), `check_gate_ratchet.py`, `test_parse_tables_lockdown_ambient_262.py` (`12`) **PASS**. **`run_tests.gd` FAIL** (`SUMMARY: fails=5`: Suites `65`, `70.6`, `88`, `156` 180s timeout, `164`); **`make test-producers` FAIL** (`test_anim_consumer_pins.py`: `AN_ThiefNisha_Zipwire__Reload_Montage`); **`make audit` FAIL** (`3` changed producer SHA-256 hashes). `runtime_smoke.sh` and `run_e2e_tests.gd` on `feat/parity-batch-all` were **not verified**.
- **Worktrees (`b1..r4`):** `b1` (`95/0`), `b2` (`87/0`), `r2` (`49/0`) **PASS** compile + non-Godot + lane tests; `c1` **FAIL** compile (`broken: 1`); `c2` **FAIL** standalone test (`GameState`); `c3` **FAIL/TIMEOUT** (`exit=124`); `r1` **FAIL** `p3_string_audit` & 2/4 tests (missing `generated` symlink); `r3` **FAIL** compile (`broken: 31`); `r4` **FAIL** `p3_string_audit` (missing `generated` symlink, `test_den_station_chain` `12/0` PASS).

---

## 6. Non-Modification Verification
- Temporary `HEAD` worktree and capture directory were removed after verification (`git worktree list` restored to original 10 entries).
- `git status --short` and `git diff` confirm zero tracked source, data, or config files were altered by this audit across `$HOME/Projects/TAT-2` or `$HOME/Projects/TAT-2-wt/*` (only this new report under `docs/reports/` was added).
