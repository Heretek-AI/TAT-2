# Implementation Prompt — TAT-2 Bug-Hunt & Steam Parity Remediation (`#353`–`#391` + `#98`, `#239`, `#254`, `#313`)

## 1. Mission

Fix all **43 verified open issues** in the TAT-2 Godot 4.7.2 port (`#353`–`#391` from the `d05103b1` full-codebase bug hunt plus `#98`, `#239`, `#254`, `#313`) across **12 ordered, file-disjoint milestones** explicitly split between **Gemini 4 Hydrogen** (4 complex 3D-math, state-machine, persistence, and shader milestones) and **OpenCode + DeepSeek V4.1 1017** (8 well-scoped, mechanically verified milestones). **Read this entire file before writing a single line of code**; your training data is out of date for Godot 4.7.2, UE 5.5 Thick As Thieves ground truth, and this repository's gate contracts.

---

## 2. How to Work

1. **Execute milestones in order (`M01` → `M12`)** — or run your assigned model's milestones in order on their designated branch/PR batches once upstream dependencies merge into `main`.
2. **Every acceptance check must pass before moving on.** An acceptance check is binary (exit `0` + exact printed token). Never move forward on "looks good".
3. **One coherent commit per milestone (or PR batch) with explicit staging** (`git add <exact files>`). Never run `git add -A` when Batch D or other unrelated files are present.
4. **Never weaken, skip, or delete a test** (`AGENTS.md` Rule 3). Never add `NOSONAR`. Fix the root cause; changing an existing assertion requires citing Steam ground truth in `docs/reference/clip_20261203_steam_full/clean/KF*.jpg`.
5. **Never invent APIs or UI strings.** Look up APIs in this exact order: (a) live source in `game/src/`, (b) `game/data/generated/` schemas, (c) a throwaway headless Godot experiment in `/tmp/tat2_spike/`. Route every new UI string through `UIStrings.st_text` / `st_upper` / `st_template` / `loc` / `loc_template` / `InputGlyphs` on a **single source line**.
6. **Log every discovery or discrepancy in `docs/NOTES.md`** (or the milestone PR body) with verbatim command output and `file:line`.
7. **Stop after 3 failed attempts on the same error.** Write down the exact command, stderr, and what was tried, then ask the user or hand off to Gemini 4 Hydrogen.
8. **Hard NEVER rules:**
   - NEVER edit `game/` while any Godot process is running (`pgrep -a -i godot` must be empty).
   - NEVER run two Godot/Vulkan processes in parallel, and NEVER wrap `build/qa/run_final_gates.sh`, `build/qa/nav_runtime_probe.sh`, or `build/qa/runtime_smoke.sh` in an outer `flock`.
   - NEVER hand-edit `game/data/generated/` or commit `extracted/`, `game/assets/ue/`, `game/data/generated/`, `build/` outputs, or `game/.godot/`.
   - NEVER run `make check-fast`, `make audit`, or `make normalize` on every small edit. Iterate with single-file headless tests (`tools/godot --headless --path game --script res://tests/<test>.gd`) and `tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"`. Run `make check-fast && make test-producers && make gate-ratchet` **once per PR batch** at integration.
   - NEVER commit literal `/home/...` machine-local paths (`hygiene / No machine-local paths` fails CI); use `$HOME` or `<repo>`.

---

## 3. Paths and Setup

- **Target repository:** `<repo>` (`$HOME/Projects/TAT-2`), default branch `main` (verified baseline `d05103b1`, after Batch D merges).
- **Steam reference baseline (read-only):** `docs/reference/clip_20261203_steam_full/` (`110` keyframes `clean/KF001`–`KF110`, `BREAKDOWN.md`, `PORT_FINDINGS.md`, `PARITY_SPEC.md`).
- **Steam UE 5.5 install (read-only):** `$HOME/.steam/steam/steamapps/common/Thick As Thieves/`.
- **Pinned toolchain (verified live on `d05103b1`):**
  ```bash
  tools/godot --version
  # Expected: 4.7.2.stable.official.ed1daf0bf
  python3 --version
  # Expected: Python 3.15.2
  ```
- **Branching strategy (4 clean PR batches):**
  - **PR Batch 1 (`feat/bughunt-p1-core`, Gemini 4 Hydrogen):** `M02` (`#353`, `#358`, `#366`, `#367`) + `M03` (`#354`, `#359`, `#360`, `#254`)
  - **PR Batch 2 (`feat/bughunt-p1-save-gameplay`, Hydrogen + DeepSeek):** `M05` (`#373`, `#374`, `#381`, `#382`, `#383` — Hydrogen) + `M04` (`#361`–`#365` — DeepSeek) + `M06` (`#368`–`#372` — DeepSeek)
  - **PR Batch 3 (`feat/bughunt-ui-net-polish`, DeepSeek):** `M07` (`#375`–`#378`, `#386`) + `M08` (`#379`, `#380`, `#387`–`#390`) + `M09` (`#357`, `#384`, `#385`, `#98`)
  - **PR Batch 4 (`feat/bughunt-render-ini-signoff`, Hydrogen + DeepSeek):** `M10` (`#355`, `#356`, `#239`, `#313` — Hydrogen) + `M11` (`#391` — DeepSeek) + `M12` (Final Gate & Sign-Off)
- **Worktree rule (if parallelizing):** Symlink `game/assets`, `game/data/generated`, `extracted`, and `tools/bin` read-only into the worktree; copy `game/.godot`. Never run `make normalize` inside a symlinked worktree.

---

## 4. Verified Facts (Live on `HEAD d05103b1`)

### 4.1 Toolchain & Gate Baselines
```text
tools/godot --version         -> 4.7.2.stable.official.ed1daf0bf
check_scripts_compile.gd      -> scripts checked: 323, broken: 0
test_m2_player.gd (uncapped)  -> 22 PASS, M2_SUMMARY: fails=0 (1 engine ERROR: Parameter "material" is null.)
run_tests.gd                  -> 408 PASS, 0 FAIL, SUMMARY: fails=0 (10 engine ERROR: lines)
p3_string_audit.py            -> total=387 routed=387 authored=282 routed_authored=282 invented=105 (max 112 -> 7 slots left)
gate_manifest.py              -> tracked=185 reachable=147 retired=38 orphans=0 (PASS)
```

### 4.2 Model Allocation Matrix (`43` Issues)

| Milestone | Assigned Model | Issues Covered | Why This Model |
|---|---|---|---|
| **M01** | OpenCode + DeepSeek V4.1 1017 | Preflight spike | Deterministic command execution |
| **M02** | **Gemini 4 Hydrogen** | `#353`, `#358`, `#366`, `#367` | 3D Basis transpose math, sphere-origin scaling, vault aperture alignment & duplicate-pair dedup |
| **M03** | **Gemini 4 Hydrogen** | `#354`, `#359`, `#360`, `#254` | Cross-system state machines (Thief Vision overlays, KO interact arbitration, Chaser claim leak, zipwire stagger strand) |
| **M04** | OpenCode + DeepSeek V4.1 1017 | `#361`, `#362`, `#363`, `#364`, `#365` | Well-localized per-method fixes with crisp unit assertions |
| **M05** | **Gemini 4 Hydrogen** | `#373`, `#374`, `#381`, `#382`, `#383` | High-risk `SaveSystem` schema, stashed-loot XP payout ledger, KO objective-revert invariants |
| **M06** | OpenCode + DeepSeek V4.1 1017 | `#368`, `#369`, `#370`, `#371`, `#372` | Self-contained interactable/device logic fixes |
| **M07** | OpenCode + DeepSeek V4.1 1017 | `#375`, `#376`, `#377`, `#378`, `#386` | Mechanical UI input/gamepad routing (`InputEventJoypadButton`, `ESC` consumption, FTUE hub check) |
| **M08** | OpenCode + DeepSeek V4.1 1017 | `#379`, `#380`, `#387`, `#388`, `#389`, `#390` | Mechanical UI layout, spectate timer, XP row math, and map marker caching |
| **M09** | OpenCode + DeepSeek V4.1 1017 | `#357`, `#384`, `#385`, `#98` | Tween ownership, offline RPC guard, engine `ERROR:` allowlist cleanup, Den wardrobe/map table |
| **M10** | **Gemini 4 Hydrogen** | `#355`, `#356`, `#239`, `#313` | Compositor lifecycle, volumetric smoke/beam shaders, and live GPU ROI capture verification |
| **M11** | OpenCode + DeepSeek V4.1 1017 | `#391` | Python producer (`parse_project_ini.py`) + `Progression` getter wiring + `make normalize` |
| **M12** | OpenCode + DeepSeek V4.1 1017 | Sign-off | Serialized final gate verification, docs updates, PR delivery |

### 4.3 Surprises Called Out Loudly
1. **`p3_string_audit.py` is single-line regex only:** Multi-line `UIStrings.st_text(...)` calls are miscounted as invented strings. Keep every call on **one source line**.
2. **`gate_manifest.py` requires `orphans=0`:** Every new `game/tests/test_bughunt_*.gd` MUST be registered in `game/tests/run_tests.gd` (or it fails CI immediately).
3. **`test_m2_player.gd` now passes uncapped (`22 PASS`)**, so do not regress M2 convergence when touching `thief_character.gd`.
4. **Live `run_tests.gd` has `10` engine `ERROR:` lines masked by `e2e_errscan_allowlist.txt`** (`#385`): `ThiefCharacter._tick_coop_broadcast` `!is_inside_tree()`, `NetManager.request_run_resolved` RPC-on-self (`#384`), and 3× `Parameter "material" is null.`. Fixing `#384` + `#385` removes real runtime errors.

### 4.4 Not Verified — Be Careful
- **Batch D uncommitted diffs (`build/qa/run_final_gates.sh`, `game/tests/probe_turret_tracking.gd`)**: Wait for Batch D to merge into `main` before branching Batch 1, OR branch strictly from `origin/main` in a separate worktree.
- **GPU ROI edge-contrast captures (`#239`, `#313`, `#356`)**: Headless Godot cannot render Vulkan Forward+ visual captures; verify visual shaders via serialized Xvfb GPU capture (`review_mode.tscn`) in `M10`.
- **Live Den mesh wardrobe LOS (`#98`)**: Confirm `DenWardrobeArea` `interaction_point` clears `SM_ThievesDen_Wardrobe` open wings (`~0.62 m`) on the live Den mesh in `M09`.

---

## 5. Target Layout (New Test Files to Add & Register in `game/tests/run_tests.gd`)

```text
game/tests/
  test_bughunt_m02_geom_vault.gd       # M02: #353, #358, #366, #367 (Hydrogen)
  test_bughunt_m03_states_zipwire.gd   # M03: #354, #359, #360, #254 (Hydrogen)
  test_bughunt_m04_ai_smoke_slots.gd   # M04: #361, #362, #363, #364, #365 (DeepSeek)
  test_bughunt_m05_save_xp_ko.gd       # M05: #373, #374, #381, #382, #383 (Hydrogen)
  test_bughunt_m06_devices_interact.gd # M06: #368, #369, #370, #371, #372 (DeepSeek)
  test_bughunt_m07_ui_gamepad_ftue.gd  # M07: #375, #376, #377, #378, #386 (DeepSeek)
  test_bughunt_m08_postmatch_hud.gd    # M08: #379, #380, #387, #388, #389, #390 (DeepSeek)
  test_bughunt_m09_vfx_net_den.gd      # M09: #357, #384, #385, #98 (DeepSeek)
  test_bughunt_m10_render_beams.gd     # M10: #355, #356, #239, #313 (Hydrogen)
tools/
  test_bughunt_m11_ini_progression.py  # M11: #391 (DeepSeek)
```

---

## 6. Milestones (`M01`–`M12`)

### M01 — Baseline Spike & Environment Self-Check `[OpenCode + DeepSeek V4.1 1017]`
- **Do:**
  1. Confirm `pgrep -a -i godot` is empty and `git status -sb` shows clean `main` (or your clean feature branch from `origin/main`).
  2. Run the 4 baseline verification commands below and record their exact outputs in `docs/NOTES.md`.
- **Acceptance:**
  ```bash
  tools/godot --version                                                   # 4.7.2.stable.official.ed1daf0bf
  tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"  # broken: 0
  python3 build/qa/w9/p3_string_audit.py                                  # invented <= 112
  python3 build/qa/gate_manifest.py                                       # GATE_MANIFEST: PASS, orphans=0
  ```

### M02 — 3D Collision, Acoustic Portal Basis & Vault Door Geometry/Dedup `[Gemini 4 Hydrogen]`
- **Issues:** `#353`, `#358`, `#366`, `#367`
- **Owned files:** `game/src/core/collision/authored_collision.gd`, `game/src/ai/hearing_occlusion.gd`, `game/src/devices/vault_door.gd`, `game/src/devices/device_layer.gd`, `game/tests/test_bughunt_m02_geom_vault.gd`
- **Do:**
  1. **`#353` (`game/src/core/collision/authored_collision.gd`):** `_append_sphere` emits transformed triangle vertices into the concave mesh — it does NOT create a `CollisionShape3D`/`SphereShape3D`, so no shape-node edit applies. Parenthesize the radius before the transform multiply: build each unit vertex, scale by `radius` (`(unit * r)`), THEN apply `xf` (`xf * (unit * r)`), so `xf.origin` is never scaled by `radius`. The capsule sibling (`_append_capsule`) shares `_append_quad` and must keep Godot's clockwise front-face winding (cross product points inward on outward faces).
  2. **`#358` (`hearing_occlusion.gd`):** In `_point_in_row`, construct `Basis` from the row-major portal rows using transposed rows (`Basis(row0, row1, row2).transposed()`) so world-to-local projection aligns with the 285 authored acoustic portals.
  3. **`#366` (`vault_door.gd`):** Align vault door leaf, wheel, and blocker to the authored wall aperture origin (remove hardcoded `(0, 1.6, 0)` offset drift) and slide double leaves in opposite directions (`-X` and `+X`) so they do not overlap across center.
  4. **`#367` (`device_layer.gd`):** Deduplicate co-located closed + `StartsOpen`/`AlwaysOpen` `VaultDoor` pairs at identical coordinates (6 per map on 3 sites) so only the active variant spawns per site.
  5. Write `game/tests/test_bughunt_m02_geom_vault.gd` asserting all 4 fixes and printing `M02_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"  # broken: 0
  tools/godot --headless --path game --script res://tests/test_bughunt_m02_geom_vault.gd  # M02_SUMMARY: fails=0
  ```

### M03 — Thief Vision Overlay, Chameleon KO-Loot, Chaser Claims & Zipwire Strand `[Gemini 4 Hydrogen]`
- **Issues:** `#354`, `#359`, `#360`, `#254`
- **Owned files:** `game/src/player/thief_character.gd`, `game/src/ai/guard_ai.gd`, `game/src/ai/reaction_roles.gd`, `game/src/core/xray_overlay.gd`, `game/tests/test_bughunt_m03_states_zipwire.gd`
- **Do:**
  1. **`#354` (`xray_overlay.gd`, `thief_character.gd`):** Separate crimson Vistara guard silhouette priority from emerald safe-room disperse silhouette (`KF068`–`KF069`, `KF080`) so active Vistara Vision never gets overwritten by the safe-room silhouette (and disabling either restores cleanly).
  2. **`#359` (`thief_character.gd`):** In `_get_nearest_ko_guard`, yield to KO guard carried-loot/key interaction before Chameleon disguise steal, and mark the guard stripped once disguise is taken.
  3. **`#360` (`guard_ai.gd`, `reaction_roles.gd`):** Release combat Chaser claim on `knock_out()` and `COMBAT -> ALERTED` exit, and prune expired outside noise events in `ReactionRoles`.
  4. **`#254` (`thief_character.gd`):** When `can_act()` becomes `false` (stagger or modal) while `is_wire_hanging == true`, also detach/exit wire hang (or track release on `can_act()` return) so the player is never stranded mid-air.
  5. Write `game/tests/test_bughunt_m03_states_zipwire.gd` printing `M03_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script res://tests/test_bughunt_m03_states_zipwire.gd  # M03_SUMMARY: fails=0
  tools/godot --headless --path game --script res://tests/test_m2_player.gd                 # M2_SUMMARY: fails=0
  ```

### M04 — Guard KO Cleanup, £0 Stolen Keys, Slot-5 Dash, Smoke Sight/Noise & Prop Drop `[OpenCode + DeepSeek V4.1 1017]`
- **Issues:** `#361`, `#362`, `#363`, `#364`, `#365`
- **Owned files:** `game/src/ai/guard_ai.gd`, `game/src/player/thief_character.gd`, `game/src/player/smoke_projectile.gd`, `game/src/devices/security_turret.gd`, `game/src/ai/civilian_npc.gd`, `game/tests/test_bughunt_m04_ai_smoke_slots.gd`
- **Do:**
  1. **`#361` (`guard_ai.gd`):** In `knock_out()`, hide `AlertFill` bar, reset alert text tint, and hide/disable `EyeGlow` spheres.
  2. **`#362` (`guard_ai.gd`):** Guard-carried keys (`Guildhall Key`, `Vault Key`) must award `£0` cash loot value on steal (`KF043`, `KF047`), not `£90–£180`.
  3. **`#363` (`thief_character.gd`):** Include slot `5` (`"dash"`) in `get_tool_slots()` to stay in sync with `tool_5`.
  4. **`#364` (`smoke_projectile.gd`, `security_turret.gd`, `civilian_npc.gd`):** Emit the `7 m` detonation noise once (remove duplicate throw-emission), and add smoke-volume LOS occlusion checks to `SecurityTurret` and `CivilianNPC` sight.
  5. **`#365` (`thief_character.gd`, `light_probe.gd`):** Raycast forward before dropping carried prop so it does not clip into walls, clamp airborne dash to horizontal XZ plane, and align LightProbe/HUD light-sector angle sign.
  6. Write `game/tests/test_bughunt_m04_ai_smoke_slots.gd` printing `M04_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script res://tests/test_bughunt_m04_ai_smoke_slots.gd  # M04_SUMMARY: fails=0
  ```

### M05 — SaveSystem Settings Persistence, Stashed-Loot XP, KO Metadata & Async Guard `[Gemini 4 Hydrogen]`
- **Issues:** `#373`, `#374`, `#381`, `#382`, `#383`
- **Owned files:** `game/src/core/save_system.gd`, `game/src/missions/mission_controller.gd`, `game/src/core/game_state.gd`, `game/src/interact/loot_inventory.gd`, `game/tests/test_bughunt_m05_save_xp_ko.gd`
- **Do:**
  1. **`#382` (`save_system.gd`):** In `load_save()`, preserve all 7 live settings keys (`bindings`, `resolution`, `fps_limit`, `window_mode`, mouse/gamepad sensitivities, `"custom"` quality preset) instead of stripping/resetting them.
  2. **`#381` (`loot_inventory.gd`, `save_system.gd`):** Track stashed loot items (major/minor counts) in `last_match` so stashed loot earns Major/Minor Loot XP (`KF083`, `KF104`–`KF105`).
  3. **`#383` (`save_system.gd`):** Do not award `contracts`+`time` XP on `No Contract` runs, include `coop_bonus` in saved XP, and ensure `_migrate_save_schema()` runs visibly without masking errors.
  4. **`#373` (`mission_controller.gd`, `game_state.gd`):** Preserve `fact` and `requires_hold_take` metadata on KO dropped loot (`KF100`–`KF101`), and do NOT reset already-stashed `set_item_*` objectives on KO.
  5. **`#374` (`mission_controller.gd`):** Add `if not is_inside_tree(): return` validity guard immediately after `await _start_nav_runtime()` in `start_contract()`.
  6. Write `game/tests/test_bughunt_m05_save_xp_ko.gd` printing `M05_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script res://tests/test_bughunt_m05_save_xp_ko.gd  # M05_SUMMARY: fails=0
  ```

### M06 — Vault Opening Lockout/SFX, Goo Pipe Orientation, Turret 3D Aim & DisplayCase Lock `[OpenCode + DeepSeek V4.1 1017]`
- **Issues:** `#368`, `#369`, `#370`, `#371`, `#372`
- **Owned files:** `game/src/devices/vault_door.gd`, `game/src/devices/goo_pipe.gd`, `game/src/devices/security_turret.gd`, `game/src/interact/loot_container.gd`, `game/src/interact/loot_item.gd`, `game/tests/test_bughunt_m06_devices_interact.gd`
- **Do:**
  1. **`#368` (`vault_door.gd`):** Return `""` from `get_interact_prompt()` and ignore interact while the `9.2 s` opening sequence is running; play authored vault open/close SFX.
  2. **`#369` (`goo_pipe.gd`):** Aim goo blobs along the pipe's authored nozzle orientation/offset (`KF110`), fire first burst immediately on valve turn (remove `2.5 s` initial delay), and rotate `SM_GooValve_Valve` crank mesh while active.
  3. **`#370` (`security_turret.gd`):** In `_aim_at()`, preserve vertical pitch (`to.y`) so turrets aim accurately at elevated targets.
  4. **`#371` (`loot_container.gd`):** DisplayCase `[HOLD] LOCK` must clear stale `lockpick_progress`, emit noise/SFX, and remain available when broken overlay is bound.
  5. **`#372` (`loot_item.gd`):** Route `requires_hold_take` prompt through `InputGlyphs.prompt("interact", ...)` on a single line so `[F]`/`[X]` keycap appears.
  6. Write `game/tests/test_bughunt_m06_devices_interact.gd` printing `M06_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script res://tests/test_bughunt_m06_devices_interact.gd  # M06_SUMMARY: fails=0
  python3 build/qa/w9/p3_string_audit.py                                                      # invented <= 112
  ```

### M07 — Gamepad Input Routing (`SettingsUI`, `MissionLetter`, `PingRadial`, `Wardrobe`, `Prep`) & FTUE HUD `[OpenCode + DeepSeek V4.1 1017]`
- **Issues:** `#375`, `#376`, `#377`, `#378`, `#386`
- **Owned files:** `game/src/ui/settings_ui.gd`, `game/src/ui/hud.gd`, `game/src/ui/ping_radial_ui.gd`, `game/src/ui/wardrobe_ui.gd`, `game/src/ui/mission_prep_ui.gd`, `game/tests/test_bughunt_m07_ui_gamepad_ftue.gd`
- **Do:**
  1. **`#375` (`settings_ui.gd`):** Move `tab_prev`/`tab_next` (`LB`/`RB`) handling out of the `InputEventKey`-only branch so gamepad `LB`/`RB` switches tabs.
  2. **`#376` (`settings_ui.gd`):** Remove the 6 duplicate Touch Look sensitivity sliders on the mobile Controls tab (keep exactly 1).
  3. **`#377` (`hud.gd`):** Do NOT treat `active_contract_order == 0` as Den Hub when on FTUE map (`map_id == "ftue"` or non-den scene); show hotbar, objectives, and stealth gem in FTUE.
  4. **`#378` (`hud.gd`, `ping_radial_ui.gd`):** Consume `ESC`/`ui_cancel` inside Mission Start Letter and Ping Radial so it never leaks to Pause Menu; add gamepad `A`/`B` handling and `device_changed` glyph refresh.
  5. **`#386` (`wardrobe_ui.gd`, `mission_prep_ui.gd`):** Add gamepad `LB`/`RB`/`X`/`B` navigation, `device_changed` glyph updates, and fix `400` vs `468` card wrap width.
  6. Write `game/tests/test_bughunt_m07_ui_gamepad_ftue.gd` printing `M07_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script res://tests/test_bughunt_m07_ui_gamepad_ftue.gd  # M07_SUMMARY: fails=0
  python3 build/qa/w9/p3_string_audit.py                                                     # invented <= 112
  ```

### M08 — PostMatchUI Spectate/Continue/XP, Tactical Map, Steam Copy & Minor HUD/Den Fixes `[OpenCode + DeepSeek V4.1 1017]`
- **Issues:** `#379`, `#380`, `#387`, `#388`, `#389`, `#390`
- **Owned files:** `game/src/ui/post_match_ui.gd`, `game/src/interact/escape_gate.gd`, `game/src/ui/map_clues_overlay.gd`, `game/src/ui/loading_screen.gd`, `game/src/ui/clue_reader_ui.gd`, `game/src/ui/hud.gd`, `game/src/ui/ui_toast.gd`, `game/src/core/game_state.gd`, `game/src/missions/den_interactables/den_gramophone_area.gd`, `game/tests/test_bughunt_m08_postmatch_hud.gd`
- **Do:**
  1. **`#379` (`escape_gate.gd`, `post_match_ui.gd`, `hud.gd`):** Wire `cycle_spectate()` during live spectate window (`KF103`), require single `CONTINUE` per page (`Page 1 -> Page 2 -> Den`), and align Page 1 haul/headers (`KF104`).
  2. **`#380` (`post_match_ui.gd`):** Include `loot_xp` in `_expected_xp()` so non-FTUE wins never render a bogus `Finished Tutorial` XP row (`KF105`).
  3. **`#387` (`map_clues_overlay.gd`):** Refresh vault markers only on map open / floor change (not every `_process` frame), and default basement-level vaults to `"basement"`, not `"first_floor"`.
  4. **`#388` (`loading_screen.gd`, `clue_reader_ui.gd`, `hud.gd`):** Align `LoadingScreen`, `ClueReaderUI`, and `LockpickDial` layout/copy with `KF032`, `KF077`, `KF085`, `KF108`.
  5. **`#389` (`hud.gd`, `ui_toast.gd`):** Fix `_set_prompt` `[E]`→`F` mapping, honor `duration_s` in `UIToast`, and avoid mutating `.position` after `PRESET_CENTER_*` layout.
  6. **`#390` (`game_state.gd`, `den_gramophone_area.gd`):** Fix `has_incorrect_vault_key()` false-positive on generic `key_vault`, and guard `den_gramophone_area.playing` when `AudioManager == null`.
  7. Write `game/tests/test_bughunt_m08_postmatch_hud.gd` printing `M08_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script res://tests/test_bughunt_m08_postmatch_hud.gd  # M08_SUMMARY: fails=0
  python3 build/qa/w9/p3_string_audit.py                                                   # invented <= 112
  ```

### M09 — VfxManager Tweens, NetManager Offline RPC Guard, `e2e_errscan` Errors & Den Stations `[OpenCode + DeepSeek V4.1 1017]`
- **Issues:** `#357`, `#384`, `#385`, `#98`
- **Owned files:** `game/src/core/vfx_manager.gd`, `game/src/core/net_manager.gd`, `game/src/player/thief_character.gd`, `game/src/missions/mission_controller.gd`, `game/tests/e2e/e2e_errscan_allowlist.txt`, `game/tests/test_bughunt_m09_vfx_net_den.gd`
- **Do:**
  1. **`#357` (`vfx_manager.gd`):** Bind Tweens in `spawn_sap_burst` and `spawn_smoke_plume` to the owned VFX light node (`light.create_tween()`) rather than `get_tree().create_tween()`.
  2. **`#384` (`net_manager.gd`):** Guard `rpc_id(1)` calls when `multiplayer.multiplayer_peer is OfflineMultiplayerPeer` (dispatch locally instead of emitting RPC `ERROR`).
  3. **`#385` (`thief_character.gd`, `e2e_errscan_allowlist.txt`):** Guard `ThiefCharacter._tick_coop_broadcast` with `if not is_inside_tree(): return`, fix null-material engine `ERROR:` call sites, and tighten `e2e_errscan_allowlist.txt` entries that are now eliminated.
  4. **`#98` (`mission_controller.gd`):** Move `DenWardrobeArea` `interaction_point` outside `SM_ThievesDen_Wardrobe`'s open-wing collision (`>= 0.70 m` forward) and verify `READ LEDGER` / `CUSTOMIZE LOADOUT` / `ENTER MATCH` prompts all fire cleanly.
  5. Write `game/tests/test_bughunt_m09_vfx_net_den.gd` printing `M09_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script res://tests/test_bughunt_m09_vfx_net_den.gd  # M09_SUMMARY: fails=0
  tools/godot --headless --path game --script res://tests/probe_den_spawn.gd             # fails=0
  ```

### M10 — AutoExposure Compositor Leak, Smoke Plume & Volumetric Searchlight Shaders `[Gemini 4 Hydrogen]`
- **Issues:** `#355`, `#356`, `#239`, `#313`
- **Owned files:** `game/src/core/auto_exposure_controller.gd`, `game/src/core/tat_smoke_plume.gdshader`, `game/src/core/level_loader.gd`, `game/src/devices/security_turret.gd`, `game/src/core/tat_beam.gdshader`, `game/tests/test_bughunt_m10_render_beams.gd`
- **Do:**
  1. **`#355` (`auto_exposure_controller.gd`):** In `_exit_tree()`, remove the injected `AutoExposureMeter` effect from any pre-existing shared `Compositor` (not just self-owned compositors).
  2. **`#356` (`tat_smoke_plume.gdshader`):** Raise smoke alpha ceiling above `0.62` and add warm-lit rim/diffuse shading matching Steam opaque plume (`KF042`).
  3. **`#313` & `#239` (`level_loader.gd`, `security_turret.gd`, `tat_beam.gdshader`):** Replace flat unshaded `StandardMaterial3D` (`alpha = 0.08`) on `_is_additive_light_shaft` (`VFX_SkySearchLight_Mesh`, `lightshaft`, `godray`) and `security_turret.gd` `SearchCone` with a soft Fresnel-edge + axial-fade + distance-fade volumetric beam shader; run a serialized GPU capture (`review_mode.tscn --map=guildhall`) to verify `#239` & `#313` visually.
  4. Write `game/tests/test_bughunt_m10_render_beams.gd` printing `M10_SUMMARY: fails=0`.
- **Acceptance:**
  ```bash
  tools/godot --headless --path game --script res://tests/test_bughunt_m10_render_beams.gd  # M10_SUMMARY: fails=0
  ```

### M11 — `DefaultGame.ini` Parser Coverage & `Progression` Runtime Wiring `[OpenCode + DeepSeek V4.1 1017]`
- **Issues:** `#391`
- **Owned files:** `tools/parse_project_ini.py`, `game/src/core/progression.gd`, `tools/test_bughunt_m11_ini_progression.py`
- **Do:**
  1. Parse the 25 remaining `DefaultGame.ini` TAT tuning sections in `tools/parse_project_ini.py` (never hand-edit `game/data/generated/`).
  2. Wire unused `Progression` scoring/looting getters to their runtime consumers where Steam ground truth confirms active use (or document inert/unused sections explicitly in `tools/parser_ignored_params.json`).
  3. On the **main checkout only** (never a symlinked worktree), run `make normalize` and `make audit-refresh-stamps REASON='Parse 25 DefaultGame.ini TAT sections (#391)' APPROVED_BY='<actual-independent-reviewer>'`, where `<actual-independent-reviewer>` is the identity of the named independent reviewer who approved the stamp refresh (obtain approval first; never use a fixed placeholder value such as `reviewer:bughunt-m11`).
  4. Write `tools/test_bughunt_m11_ini_progression.py` asserting all 25 sections parse cleanly.
- **Acceptance:**
  ```bash
  python3 tools/test_bughunt_m11_ini_progression.py  # PASS
  make test-producers                                # exit 0
  make audit                                         # AUDIT PASS
  ```

### M12 — Final Serialized Gate Verification, Docs Update & PR Delivery `[OpenCode + DeepSeek V4.1 1017]`
- **Do:**
  1. Register all new `game/tests/test_bughunt_m*.gd` suites in `game/tests/run_tests.gd` (with strict `M0X_SUMMARY: fails=0` matchers).
  2. Update `docs/FIDELITY_GAPS.md` and `docs/HANDOFF_NEXT_AGENT.md` with verbatim outputs and **commit the documentation first** — any docs commit after the gates changes HEAD, so a gate run recording the earlier HEAD cannot satisfy the final-revision requirement. Do not edit tracked files after step 3 without re-running it.
  3. Confirm `pgrep -a -i godot` is empty, then run the serialized gate suite once per PR batch, and — before declaring M12 sign-off — run the full serial gate pipeline on the final (post-docs-commit) revision (never wrapped in an outer `flock`; the runner manages its own lock). Record the gate output outside tracked files (gitignored logs / run dir only), never by committing it:
     ```bash
     python3 build/qa/w9/p3_string_audit.py
     make check-fast
     make test-producers
     make gate-ratchet
     build/qa/run_final_gates.sh
     bash build/qa/poststamp_gate_ratchet.sh
     python3 tools/check_gate_ratchet.py --require-logs
     ```
     Sign-off is invalid without the `run_final_gates.sh` result for the final revision.
  4. Open PRs with `Closes #<N>` for every fixed issue, verify `git status --short` has zero stray/extracted files and zero `/home/...` paths, and resolve all PR review threads before merging.
- **Acceptance:**
  ```bash
  make check-fast       # exit 0, SUMMARY: fails=0, AUDIT PASS
  make test-producers   # exit 0
  make gate-ratchet     # GATE_RATCHET: PASS
  build/qa/run_final_gates.sh   # FINAL_GATES PASS on the final revision (no outer flock)
  bash build/qa/poststamp_gate_ratchet.sh
  python3 tools/check_gate_ratchet.py --require-logs   # strict local verification incl. final logs
  ```

---

## 7. Gotchas (Re-read Before Every Milestone)

1. **`p3_string_audit.py` headroom is 7 invented strings (`105/112`)** — single-line `UIStrings`/`InputGlyphs` calls only.
2. **Never leave an unregistered `game/tests/*.gd`** — `gate_manifest.py` fails immediately if `orphans > 0`.
3. **Never edit `game/` while Godot is running** — check `pgrep -a -i godot` before every edit and every test run.
4. **Never run `make normalize` inside a symlinked worktree** — it mutates the shared main checkout's `game/data/generated/`.
5. **Never commit machine-local home paths (e.g., `$HOME` expanded to `/home/<user>/...`)** — `hygiene / No machine-local paths` is a required CI gate.
6. **Pre-commit `gdscript-lint` fails on pristine legacy files** — new files should be gdlint-clean; if committing touches legacy files, document `--no-verify` reason in commit message.
7. **Physics tests flake under CPU load** — if a physics test fails, re-run serially with `pgrep -a -i godot` empty before attributing it to code.
8. **Wait for Batch D to merge before branching Batch 1** (or branch cleanly from `origin/main` in an isolated worktree without touching `build/qa/run_final_gates.sh` or `game/tests/probe_turret_tracking.gd`).

---

## 8. Definition of Done

- [ ] All 43 issues (`#353`–`#391` + `#98`, `#239`, `#254`, `#313`) fixed at root cause with regression tests registered in `game/tests/run_tests.gd` (or `tools/test_*.py`).
- [ ] `make check-fast`, `make test-producers`, and `make gate-ratchet` pass verbatim on every PR batch (`0` broken scripts, `SUMMARY: fails=0`, `orphans=0`, `AUDIT PASS`, `GATE_RATCHET: PASS`).
- [ ] Zero weakened/skipped tests, zero `NOSONAR`, zero machine-local `/home/...` paths, zero committed extracted/derived files.
- [ ] All PR review threads verified and resolved; all PRs merged; `docs/FIDELITY_GAPS.md` and `docs/HANDOFF_NEXT_AGENT.md` updated with verbatim outputs.
