# TAT-2 Steam Parity Engineering Specification — PR Batch 2 & PR Batch 3

**Target Workspace:** `$HOME/Projects/TAT-2`
**Branching & Sequencing:**
- **Batch 2 (`feat/steam-parity-batch-2`)** branches from `main` **after Batch 1 (`#333`, `feat/steam-parity-333`) is committed and merged** (do not branch while `#333` edits are uncommitted).
- **Batch 3 (`feat/steam-parity-batch-3`)** branches from `main` **after Batch 2 merges**, because `guard_ai.gd`, `hud.gd`, `swinging_door.gd`, `mission_controller.gd`, and `run_tests.gd` overlap across Batch 2 and Batch 3.
**Generated-Data Rule (`AGENTS.md` Rule 5):** `game/data/generated/` is produced by `tools/parse_*.py` (`make normalize`) and **must never be hand-edited**.

---

## 1. Non-Negotiable Constraints & Global Gate Invariants

1. **String Audit Floor (`build/qa/w9/p3_string_audit.py`):**
   - Baseline on `feat/steam-parity-333` (`HEAD`): `total=318 routed=318 authored=207 routed_authored=207 invented=111`.
   - Active CI/gate limits: `--min-routed 306 --min-authored 195 --max-invented 112` (ratchet floor: `authored: 199, invented: 112, routed: 311`).
   - **Critical Headroom & Single-Line Rule:** Only **1** invented string slot remains (`111 / 112`). Every UI string added or changed in `game/src/ui/*.gd`, `mission_controller.gd`, `loot_container.gd`, `loot_item.gd`, `clue_item.gd`, `escape_gate.gd`, and `den_interactables/*.gd` **MUST**:
     1. Route through `UIStrings.st_text` / `st_upper` / `st_template` / `loc` / `loc_template` / `InputGlyphs` using **exact authored `ST_*` keys or `game/data/generated/localization/sources.json` strings** (Section 4).
     2. Be written on a **single source line** (`p3_string_audit.py:254-311` uses single-line regexes; multi-line calls fail attribution or miscount invented strings).
     3. Never contain literal `"GHOST"`, `"BRAWLER"`, or `"CONSTABULARY"` (`tools/check_literal_greps.py`).
2. **Literal Greps, Script Compile & Orphan Test Rule (`gate_manifest.py`):**
   - Never introduce `maxi(100`, `count % 12`, `3 + count % 2`, `GDScript.new()`, or `.source_code` in `game/src/**/*.gd`.
   - Every new `.gd` script under `game/src/` increases `compile.checked` (floor `274` in `tools/gate_ratchet.json`).
   - **`orphans=0` (`build/qa/gate_manifest.py:260`):** Every new `game/tests/*.gd` file (`test_batch2_*.gd`, `test_batch3_*.gd`) **MUST** be scheduled in `game/tests/run_tests.gd` (or a registered E2E/QA gate) — never leave an unscheduled test file.
3. **Serialized Verification & Parallel Worktrees (`AGENTS.md`):**
   - Workers in isolated worktrees symlink `game/assets`, `game/data/generated`, `extracted`, and `tools/bin` (read-only) and copy `game/.godot`. Never run `make normalize` or mutate `game/data/` inside a symlinked worktree.
   - Minimize `make` / Godot invocations during iteration; run full verification **once per batch at integration** (`make check-fast && make gate-ratchet`). Never wrap `build/qa/run_final_gates.sh`, `build/qa/nav_runtime_probe.sh`, or `build/qa/runtime_smoke.sh` in an outer `flock`, and never run parallel GPU captures.
4. **Docs Updates per Batch:**
   - Assign `docs/FIDELITY_GAPS.md` and `docs/HANDOFF_NEXT_AGENT.md` updates to the **batch integration commit** (after merging `B1 + B2` for Batch 2, and `C1 + C2 + C3` for Batch 3) so parallel worker lanes stay disjoint.
5. **Canonical Batch Verification Command:**
   ```bash
   make check-fast
   make gate-ratchet
   python3 build/qa/w9/p3_string_audit.py --min-routed 306 --min-authored 195 --max-invented 112
   ```

---

## 2. PR Batch 2 (`feat/steam-parity-batch-2`) — `#334`, `#278`, `#335`

Batch 2 splits into **two file-disjoint worktree lanes** (Lane B1 and Lane B2). `game/tests/run_tests.gd` scheduling entries for `B1` & `B2` are added cleanly at batch integration (or in non-overlapping table entries).

### Lane B1: `#334` + `#278` — Keys, Key-Locked Doors, Chambers Vault Door, Goo Pipes, Level Loader & TimelineComponents

#### Authored Data & Producer Status
- `game/data/generated/gameplay/devices_runtime.json` already emits:
  - `goo_pipe` (`BP_GooPipe_C`): **135 instances** (90 `guildhall`, 45 `old_manor`, 0 `ftue`/`thieves_den`). `family_defaults.goo_pipe.metric`: `auto_off_seconds = 7.0`, `puddle_radius_m = 2.0`, `spawn_interval_seconds = 2.5`, `puddle_emitter_velocity_m_s = {min: 2.5, max: 6.0}`, `particle_count = {min: 3, max: 3}`, `trace_cone_deg = 45.0`.
  - `vault_door`: **12 instances** (6 `guildhall`, 6 `old_manor`): `BP_VaultDoor_Sliding_C` (`"single"`, 5), `BP_VaultDoor_Sliding_StartsOpen_C` (`"single_starts_open"`, 5), `BP_VaultDoor_SlidingDouble_C` (`"double"`, 1), `BP_VaultDoor_SlidingDouble_AlwaysOpen_C` (`"double_always_open"`, 1). `family_defaults.vault_door.metric`: `slide_seconds = 8.0`, `slide_distance_m = -3.0` (`single`) / `-2.75` (`double`), `can_lockpick = false`. Per-instance `params._lockConfig` has `KeyTag.TagName` (`Item.Key.Vault.VaultA/B/C`), `IncorrectKeyTags`, `IncorrectKeyMessage`.
- **No `tools/parse_devices.py` or `make normalize` change is required.**

#### Owned Files (Disjoint from Lane B2)
- `game/src/core/level_loader.gd` *(isolate static vault door leaves/wheels and goo valves so static MultiMesh/StaticBody3D never blocks opened vault doorways, preserving `gh_src_sum == 64660`)*
- `game/src/core/game_state.gd` *(additive key-tag matching helpers + `vault_opened` signal for HUD toast decoupling)*
- `game/src/ai/guard_ai.gd` *(pickpocket & KO loot duplicate-key check + feedback)*
- `game/src/interact/lockable_door.gd`
- `game/src/interact/swinging_door.gd`
- `game/src/devices/vault_door.gd` *(new)*
- `game/src/devices/goo_pipe.gd` *(new)*
- `game/src/devices/device_layer.gd`
- `game/tests/run_tests.gd` *(update `suite 70.9` + schedule `test_batch2_b1_vault_goo_keys.gd`)*
- `game/tests/test_batch2_b1_vault_goo_keys.gd` *(new unit suite + `#278` TimelineComponents census)*

#### Detailed Module Contracts

1. **`level_loader.gd` Static-Batch Isolation for Movable Vault & Goo Meshes (`run_tests.gd:535`):**
   - `Guildhall_Gameplay.tatlevel.json` currently contains static mesh entries for `/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Door`, `SM_VaultLargeA_Wheel`, `SM_VaultDoor`, `/Game/Art/Gameplay/GooValve/SM_GooValve_Body`, `SM_GooValve_Valve` (and `SM_VaultLargeA_Wall`, `SM_VaultDoor_B` frames).
   - **Critical Invariant (`run_tests.gd:535`):** `gh_census.source_sublevels` sum in Guildhall **MUST remain `gh_src_sum == 64660`**. Do **not** drop/delete static mesh records before `batches` accounting!
   - Following the `level_loader.gd:4276-4330` pattern (`is_ward_shard` / `TURRET_HEAD_MESH`):
     - For movable vault leaves (`SM_VaultLargeA_Door`, `SM_VaultLargeA_Wheel`, `SM_VaultDoor`) and goo valves (`SM_GooValve_Valve`, `SM_GooValve_Body`), mark `hidden_in_game = true` and `no_collide = true` (and `per_instance = true` if needed) so static closed-door geometry and `StaticBody3D` collision never block an opened `vault_door.gd` doorway or duplicate `goo_pipe.gd`, while `source_sublevels` / `gh_src_sum == 64660` stays exact! Keep static vault wall frames (`SM_VaultLargeA_Wall`, `SM_VaultDoor_B`) visible/collidable if not duplicated by `vault_door.gd` (or suppress leaf/wheel only and keep wall frame authored by `level_loader.gd` — verify zero z-fighting).

2. **`GameState` (`game/src/core/game_state.gd`) — Keys & Vault Signal:**
   - Preserve `stolen_keys: Array[String]`, `STOLEN_KEY_NAMES`, `add_stolen_key(key_id)`, `has_stolen_key(key_id)`, `stolen_key_display_name(key_id)`, `stolen_key_display_names()` (`suite 60b`).
   - Add signal `vault_opened(door_id: String)` so `vault_door.gd` notifies `hud.gd` without Lane B1 editing `hud.gd`.
   - Add `has_matching_key(key_tag: String) -> bool`:
     - Exact match: `has_stolen_key(key_tag)`.
     - Tag-to-port bridge (`guard_roster.gd:249-260`, `mission_controller.gd:4235-4248`): match `"Item.Key.Vault.*"` when `has_stolen_key(key_tag)` OR (`has_stolen_key("key_vault")` **and** no specific `Item.Key.Vault.*` tag is in `stolen_keys` — preserving `IncorrectKeyTags` mismatch checks); match `"Item.Key.Guildhall*"` -> `has_stolen_key("key_guildhall")`; `"Item.Key.OldManor*"` / `"Item.Key.Manor*"` -> `has_stolen_key("key_manor")`.
   - Add `has_incorrect_vault_key(incorrect_tags: Array) -> bool` and `key_display_name_for_tag(key_tag: String) -> String`.

3. **`guard_ai.gd` — Duplicate Key Check on BOTH Pickpocket & KO Loot (`#334`):**
   - Check `is_duplicate_carried_key() -> bool`: `true` when `str(carried_item.get("kind", "")) == "key"` and `int(carried_item.get("value", 0)) <= 0` (or pure-key pocket) and `GameState.has_stolen_key(str(carried_item.get("id", carried_item.get("name", ""))))` (or `GameState.has_matching_key(...)`).
   - Cover **BOTH** alert states in `get_interact_prompt()` (`guard_ai.gd:2601-2607`) and `interact()` / `steal_carried_item()`:
     - Standing/calm (`NEUTRAL` `[F] PICK POCKET`) **AND** `Alertness.KNOCKED_OUT` (`[F] LOOT <item>`).
     - When `is_duplicate_carried_key()` is `true`:
       - `get_interact_prompt()` returns `UIStringsScript.st_upper("ST_Interactables", "ErrorDuplicateKey", "Already Have Key")` (`"ALREADY HAVE KEY"`).
       - `interact()` / `steal_carried_item()` plays `AudioManager.play_ui("error")`, returns `{}` without stealing/removing the guard's key or duplicating `GameState.stolen_keys`.
     - If the guard carries non-key loot (`value > 0` and `kind != "key"`), pickpocket/KO loot continues normally.

4. **`lockable_door.gd` & `swinging_door.gd` — Key-Locked Non-Vault Doors (`ST_Lockpicking.LockPicking.Lock.KeyRequired`):**
   - **CRITICAL Existing Test Contract (`test_w9p2_locks.gd:127-135`, `test_w10_locks.gd:122-160`):**
     - `swinging_door.configure({"class": "BP_VaultDoor_Sliding_C", "locked": true, "can_lockpick": false, "key_tag": "Item.Key.Vault.VaultA"})` **MUST** keep `d_key.locked == false` (`unpickable` exclusion from lockpicking).
     - Keep `locked` strictly for **lockpickable** lock state (`can_lockpick == true`), and track `key_locked: bool` separately!
   - When `key_locked` is `true`:
     - Missing key: `get_interact_prompt()` returns `UIStringsScript.st_template("ST_Lockpicking", "LockPicking.Lock.KeyRequired", "Requires {Key} to Unlock", {"Key": GameState.key_display_name_for_tag(key_tag)})`; interacting refuses to open.
     - Matching key held: `get_interact_prompt()` returns `InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Lockpicking", "LockPicking.Lock.KeyUnlock", "Unlock with Key"))`; interacting unlocks (`key_locked = false`) and opens the door.

5. **`vault_door.gd` (`game/src/devices/vault_door.gd`) — Chambers Vault Circular Door (`#334`, `#278`, `KF086`, `KF095`–`KF096`):**
   - Registered in `device_layer.gd._make_device(rec, family_defaults)` for `family == "vault_door"`.
   - **Variants & Meshes:**
     - `single` / `single_starts_open`: `SM_VaultLargeA_Door.glb` (circular leaf + `StaticBody3D` blocker), `SM_VaultLargeA_Wheel.glb` (spin wheel child of leaf), wall frame `SM_VaultLargeA_Wall.glb` (if not duplicated by static level; or leave `SM_VaultLargeA_Wall` static in `level_loader.gd`). `single_starts_open` initializes `is_open = true`, `locked = false`.
     - `double` / `double_always_open`: `SM_VaultDoor.glb` twin sliding leaves (`slide_distance_m = -2.75`). `double_always_open` initializes open and unlocked.
   - **Prompts & Lock Config (`_lockConfig`):**
     - Matching key (`GameState.has_matching_key(key_tag)`): `InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Lockpicking", "LockPicking.Lock.KeyUnlock", "Unlock with Key"))` (supports tap `interact` and hold `interact_hold`).
     - Wrong vault key (`GameState.has_incorrect_vault_key(incorrect_key_tags)`): `UIStringsScript.st_text("ST_Lockpicking", "Locked.Vault.IncorrectKey", "A vault key can only open the vault it was made for. This is the wrong vault for the key you have. ")`.
     - Missing key: `UIStringsScript.st_template("ST_Lockpicking", "LockPicking.Lock.KeyRequired", "Requires {Key} to Unlock", {"Key": GameState.key_display_name_for_tag(key_tag)})`.
   - **Slide Timeline (`slide_seconds = 8.0`, `KF096`):**
     - Spin wheel first `~1.2s`, then slide leaf + its `StaticBody3D` collision by `slide_distance_m` (`-3.0 m` single, `-2.75 m` double) over `slide_seconds = 8.0` (cubic ease in/out).
     - Emit `GameState.vault_opened.emit(device_id)` and trigger `AudioManager.play_vo_cue("opening_vault", global_position)`.

6. **`goo_pipe.gd` (`game/src/devices/goo_pipe.gd`) — Goo Pipe Valve & Slithersap Eruption (`#278`, `KF110`):**
   - Registered in `device_layer.gd._make_device(rec, family_defaults)` for `family == "goo_pipe"`.
   - Meshes: `SM_GooValve_Body.glb` + crank `SM_GooValve_Valve.glb` at `Vector3(-0.297, 0.531, 0.357)`. Register in `"interactables"`.
   - Prompts (`KF110`): active -> `InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Interactables", "PromptCloseValve", "Close Valve"))`; idle -> `InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Interactables", "PromptOpenValve", "Open Valve"))`.
   - Active behavior: `auto_off_seconds = 7.0`, burst every `spawn_interval_seconds = 2.5` firing `3` blobs (`trace_cone_deg = 45.0`, speed `[2.5, 6.0]` m/s, gravity `9.8`), spawning `SlipPuddle` (`puddle_radius_m = 2.0`, `SLIP_KNOCKDOWN_DURATION = 10.0`) on floor raycast hit (or deterministic floor plane fallback for headless tests).

7. **`device_layer.gd` & `#278` TimelineComponents Census + `suite 70.9`:**
   - Update `device_layer.gd._make_device(rec: Dictionary, family_defaults: Dictionary) -> Node3D` to instantiate `VaultDoorScript` for `"vault_door"` and `GooPipeScript` for `"goo_pipe"` (removing `device_deferred = true`).
   - Update `run_tests.gd:6781-6787` (`suite 70.9`): verify `w3_deferred` does **not** include `"goo_pipe"` or `"vault_door"`, verify `"junction"` remains deferred, and verify `vault_door` / `goo_pipe` spawn as active runtime nodes.
   - **`#278` TimelineComponents Census (`test_batch2_b1_vault_goo_keys.gd`, scheduled in `run_tests.gd`):**
     - Audit and report per-class, per-map counts for all `#278` gameplay-bearing classes vs cosmetic-only timelines:
       - **Consumed / Runtime:** `BP_GooPipe_C` (135: 90 GH, 45 OM -> `goo_pipe.gd`), `BP_VaultDoor_Sliding*` (12: 6 GH, 6 OM -> `vault_door.gd`), `BP_LadderTruckA_C` (2 GH -> `ladder_truck.gd`), `BP_EscapePoint_C` (20: 10 GH, 10 OM -> `escape_gate.gd`), `BP_LootStashInteractable_Secret_ThinWall_C` (114: 2 FTUE, 48 GH, 64 OM -> `loot_container.gd` / `loot_stash.gd`), `BP_Detector_PressurePlate_C`, `BP_SecurityTurret*`, `BP_WardZone_Blocker_C`, `BP_PowerSupply_*`, `BP_Manor_Bookcase_Cabinet*` (18 glass-leaf GC owners).
       - **Recorded with Explicit Reason (Deferred / Traversal / Static):** `BP_Manor_SecretBookcaseDoor_AttachedSwitch_C` / `BP_OldManor_SecretPassage_4x8_C` (Old Manor secret bookcase doors, 7–10 records: deferred secret switch/passage wave), `BP_SlidingGate_WallCWLrgAGate*` / `BP_WallCWLrgAGate1_C` (8 gates across FTUE/GH: static exterior boundary gates without power/switch gameplay wiring), `BP_TATAcousticPortal_C` (`acoustic_portal` in `devices_runtime.json`, 4+ audio occlusion portals: deferred audio portal wave), `BP_Urban_Ext_Wall_Vent_C` (4 GH) + `BP_VentB_End_C` (10 OM = 14 vents: cosmetic/static grate vents).
       - **Cosmetic-Only Timelines (Listed Separately):** `BP_Toggleable*Light*`, `BP_Phonograph_C`, `BP_Automobile_*Alarm*`, `BP_Dumbwaiter_C`, `BP_Window*` / `BP_GB_Window*`, `GC_*VFX`, `BP_*PostProcVolume`.
     - Verify census sums match authored counts per map (`guildhall`, `old_manor`, `ftue`) with zero silent omissions!

---

### Lane B2: `#335` — Escape HUD, Stash Toast, Save XP Breakdown & Sequential Post-Match Flow

#### Owned Files (100% Disjoint from Lane B1)
- `game/src/ui/hud.gd`
- `game/src/ui/ui_toast.gd`
- `game/src/interact/loot_stash.gd`
- `game/src/interact/escape_gate.gd`
- `game/src/missions/mission_controller.gd`
- `game/src/core/save_system.gd` *(store `major_loot`, `minor_loot` XP counts/values and `xp_before -> xp_after` / `level_before -> level_after` in `record_contract_complete()`)*
- `game/src/ui/post_match_ui.gd`
- `game/tests/test_batch2_b2_endgame_postmatch.gd` *(new unit suite, scheduled in `run_tests.gd`)*

#### Detailed Module Contracts

1. **Endgame Escape Route HUD (`hud.gd` — `2ND FLOOR EXIT MM:SS` in red, `ST_Toasts.QuestObjectiveComplete`):**
   - Connect `GameState.vault_opened` (guarded `has_signal("vault_opened")`) in `hud.gd:_ready()` -> single-line `show_toast(UIStringsScript.loc("You opened the vault!"))`.
   - When `GameState.phase == GameState.PHASE_ENDGAME`, update `_update_objectives_and_loot()` (`hud.gd:3519-3549`) and display red `#E03A3A` endgame exit readout (`_endgame_exit_lbl` / objective timing):
     - Resolve active/nearest `escape_gate` route key (`GH.secondfloor` `"2nd Floor Exit"`, `GH.FirstFloor`, `GH.Basement`, `GH.ParadeSQ`, `OM.*`), defaulting on Guildhall endgame to `UIStringsScript.st_upper("ST_EscapeNames", "GH.secondfloor", "2nd Floor Exit")` (`"2ND FLOOR EXIT"`).
     - Replace invented `"DOOR "` prefix (`hud.gd:3521`) with `<ESCAPE_NAME> <MM:SS>` using `phase_countdown_text()`. Preserve `phase_countdown_text()`, cleanout/freeplay format (`hud.gd:3501-3517`), and `GameState.loot_goal` format (`"(£) 1234 / £ 4000"`).
   - In `mission_controller._start_endgame()`, show `ST_Toasts.QuestObjectiveComplete` (`"Quest objective is complete! (for now)"`) toast alongside endgame portal activation.

2. **Stash Deposit Value Toast (`ui_toast.gd`, `loot_stash.gd`, `hud.gd` — `ST_Toasts.StashValueChanged`):**
   - Add `UIToast.stash_value_changed_text(delta: int, total: int) -> String` and `UIToast.show_stash_value_changed(delta: int, total: int, duration_s: float = 4.0) -> PanelContainer` using single-line `UIStringsScript.st_template("ST_Toasts", "StashValueChanged", "{StashDelta} worth of loot added to the stash (now {StashTotal})", {"StashDelta": "£" + GameState.format_thousands(delta), "StashTotal": "£" + GameState.format_thousands(total)})`.
   - **Preserve `test_w9p3_map_toast.gd` (`suite 108`) & `suite 89.61-63`:** Keep `UIToast.stashed_text()`, `UIToast.show_stashed_loot()`, `LootStash.prompt_for()`, and `hud._carried_loot_changed` (`notify_carried_loot_changed`) intact. Drive `StashValueChanged` directly from `LootStash.deposit_all()` -> `hud.show_stash_value_changed(deposited_value, new_total)` with a 1-frame duplicate suppression guard in `hud` so real stash deposits show the exact `KF083` toast while synthetic `notify_carried_loot_changed` tests stay 100% green.

3. **Save XP Breakdown Persistence (`save_system.gd:1355-1380`):**
   - Extend `record_contract_complete()` (and side/cleanout XP recording when applicable) to record `major_loot` count/XP, `minor_loot` count/XP, `matchmaking_bonus`, `coop_bonus`, `no_contract` flag, `xp_before`, `xp_after`, `level_before`, and `level_after` in `SaveSystem._last_xp_award`.
   - Ensure existing XP calculation invariants and `suite 91` (`test_t02_state_lifecycle.gd`) + `progression_ui.gd` tests remain 100% green!

4. **Live Extraction -> Spectate -> Loading -> 2-Page `PostMatchUI` (`escape_gate.gd`, `mission_controller.gd`, `hud.gd`, `post_match_ui.gd`):**
   - **CRITICAL Existing Contracts Preserved:**
     - `test_t02_state_lifecycle.gd` (`suite 91`): `mission_controller._finish_run(...)` MUST immediately bank payout once (`SaveSystem.bank_payout`), mirror `GameState.last_payout`, call `SaveSystem.record_contract_complete`, set `GameState.state = "victory"/"failed"`, call `GameState.resolve_phase()`, and call `hud.show_result(...)` when `hud != null`.
     - `test_w10_screens.gd` (`suite 112`):
       - `hud.show_result(...)` MUST keep `result_lbl.text` containing `"TIME EXPIRED"`, `"MAGIC DOOR COLLAPSED"`, `"CAUGHT"`, or `"ESCAPED"`.
       - `hud._open_post_match_xp()` MUST instantiate `PostMatchUI` (`layer = 25`), connect `continue_requested` & `closed`, and restore focus.
       - **`INV-1a.2` & `INV-1a.6`:** Pressing **`ContinueButton`** (`_continue_btn`, labeled `ST_Screens.Screen.Continue` `"CONTINUE"`) **MUST immediately emit `continue_requested` and close `PostMatchUI` (`is_open() == false`) on a single press**!
       - **Standalone Test Safety:** `_continue_to_den()` / Den scene transition must check `if not is_inside_tree()` or missing mission/Den context (`get_tree().get_first_node_in_group("mission") == null`) and avoid calling `change_scene_to_file` inside headless standalone UI tests (`test_w10_screens`, `test_w9p3_screens`, `test_focus_walk`).
     - `test_focus_walk.gd:149`: Page 1 and Page 2 MUST each have **`>= 2` visible focusable controls** (so `FocusNavScript.focusable_controls(walk_root).size() >= 2` and `ring_is_complete() == true`!).
     - `test_w9p3_screens.gd` (`suite 106`): Keep `open_result()`, `debug_controls()`, `ui_cancel` close, `XP.Breakdown` rows, `+120`, `Level {CurrentLevel}`, and `Escaped`/`Caught` tokens accessible in `_labels_text(scr)`.
   - **Live Mission Flow & Two-Page UI (`KF102`–`KF106`):**
     - **Live Gameplay (`mission_controller` + `hud`):** When escaping in a live mission (`_finish_run("escape")` with live HUD + `mission` group node), show Spectator controls (`ST_HUD.Spectator.ViewNextPlayer`, `Spectator.ViewPreviousPlayer`, `Spectator.Escape`) when co-op allies remain or brief post-escape beat, then fade through `LOADING...` (`ST_GeneralUI.Loading` = `"Loading..."`) directly into `PostMatchUI` (Page 1), while headless tests calling `hud.show_result(...)` / `hud._open_post_match_xp()` keep synchronous behavior.
     - **Page 1 (`KF104` — Summary & Haul):**
       - Header: `ST_Screens.Screen.PostMatch.Success` (`"MISSION SUCCESS!"`) on win (plus status label `ST_PostMatch.PostMatch.Status.Escaped` / `Caught`), `PostMatch.Mission.<Map>.<Type>.<Result>`, `Screen.MissionLobby.ContractInactive` when no contract.
       - Columns: `Screen.PostMatch.CashInHand` (`"Cash in Hand"`), `Screen.PostMatch.CashInStash` (`"Stashed Cash"`), `Screen.Label.TotalHaul` (`"Total Haul"`), `Screen.Label.TotalAssets` (`"Your Total Assets"`).
       - Visible focusable buttons on Page 1 (**>= 2**): **`XpBreakdownButton`** (navigates to Page 2 via `set_page(2)`) and **`ContinueButton`** (`_continue_btn`: single-click closes UI & emits `continue_requested`!).
     - **Page 2 (`KF105`–`KF106` — `XP BREAKDOWN`):**
       - Header: `ST_PostMatch.XP.Breakdown` (`"XP BREAKDOWN"`).
       - Breakdown rows from `SaveSystem._last_xp_award`: `XP.Breakdown.Extraction.Successful`, `XP.Breakdown.Mission.Successful`, `XP.Breakdown.Contract.NoContract` / `Contract.Successful`, `XP.Breakdown.Difficulty`, `XP.Breakdown.Loot.Major`, `XP.Breakdown.Loot.Minor`, `XP.Breakdown.Matchmaking`, `XP.Breakdown.Coop`, `XP.Breakdown.Time`.
       - Animated slanted `XpBar` (`create_tween()` from `xp_before` to `xp_after`), `+N` XP badge, `Level {CurrentLevel}`, `LEVEL UP!` on level gain.
       - Visible focusable buttons on Page 2 (**>= 2**): **`SummaryBackButton`** (`set_page(1)`) and **`ContinueButton`** (`_continue_btn`).

---

## 3. PR Batch 3 (`feat/steam-parity-batch-3`) — `#336`, `#337`, `#338`

Batch 3 branches from post-Batch-2 `main` and runs in **three worktree lanes** (`C1`, `C2`, `C3`).
**Strict `hud.gd` Conflict Prevention (`C2` vs `C3`):**
- **Lane C1 (`#337`):** Zero UI files (`devices/`, `ai/`, `core/vfx_manager.gd`). 100% disjoint from `C2` & `C3`.
- **Lane C2 (`#336`) vs Lane C3 (`#338`) `hud.gd` Split:**
  - **Lane C2 (`#336`)** owns `map_clues_overlay.gd`, `clue_reader_ui.gd`, and `hud.gd`'s Map/Clues, Clue Reader, and Lockpick Keyhole visual/input blocks (keeping `"T_Lockpicking_BG"` & `"T_Lockpicking_KeyholeCover"` literals inside `hud.gd` for `T1-15-A`).
  - **Lane C3 (`#338`)** extracts the 3-sector Ping Wheel into **`ping_radial_ui.gd`** and touches ONLY `_build_ping_radial` / `open_ping_radial` / `close_ping_radial` / `safe_room_linked` anchor / Den card `InputGlyphs` / `_on_input_device_changed` (or `C2` merges into `feat/steam-parity-batch-3` first, then `C3` rebases its minimal `hud.gd` hooks cleanly!).
  - New Batch 3 test files (`test_batch3_c1_*.gd`, `test_batch3_c2_*.gd`, `test_batch3_c3_*.gd`) are registered in `game/tests/run_tests.gd` at Batch 3 integration (`orphans=0`).

---

### Lane C1: `#337` — Devices, AI VFX & Vistara Belt-Key + Safe-Room Silhouette

#### Owned Files (100% Disjoint from C2 & C3)
- `game/src/devices/security_turret.gd`
- `game/src/devices/turret_projectile.gd`
- `game/src/core/vfx_manager.gd`
- `game/src/ai/guard_ai.gd`
- `game/src/devices/pressure_plate.gd`
- `game/src/devices/vine_lock.gd`
- `game/src/devices/xray_overlay.gd`
- `game/tests/test_batch3_c1_vfx_devices.gd` *(new unit suite, scheduled in `run_tests.gd`)*

#### Detailed Module Contracts

1. **Security Turret Searchlight & Electric Lightning KO (`security_turret.gd`, `turret_projectile.gd`, `vfx_manager.gd` — `KF047`, `KF052`):**
   - **CRITICAL Preservation (`run_tests.gd:6553-6566`, `suite 70.6`):** Keep idle `CameraViewLight` (`SpotLight3D`: `spot_angle = 36.0`, `spot_range = 11.0`, `light_energy = 15.0`) and `LensLamp` `albedo_color` at **`Color(0.82, 0.894, 1.0)`**!
   - **Volumetric Cone + Alert Shift:** Add a child volumetric searchlight cone (`CylinderMesh`, bottom radius `tan(deg_to_rad(half_fov_deg)) * sight_m`) tinted warm-white/pale (`Color(1.0, 0.96, 0.84, 0.20)`) when idle/patrolling. When `_alarm_hold > 0`, `alarm_raised`, or actively tracking target, shift `CameraViewLight`, `LensLamp`, and cone to **crimson red** (`Color(0.95, 0.14, 0.14)`).
   - **Cyan Electric Lightning (`turret_projectile.gd` + `vfx_manager.gd`):** On fire, call `VfxManager.spawn_electric_arc(parent, muzzle_pos, target_pos, 0.18)` (`Color(0.28, 0.90, 1.0)`); on projectile hit / KO, spawn cyan electric impact flash (`VfxManager.spawn_electric_impact(...)`).

2. **Guard Glowing Red Eyes, Hip Flashlight, Overhead Alert Icon & Electric Baton (`guard_ai.gd` — `KF026`, `KF047`, `KF050`, `KF052`):**
   - Add emissive crimson eye glow (`Color(1.0, 0.12, 0.10)`, `emission_energy = 2.8`) while preserving `MI_Eye_Base_Brown` material rescue fallback.
   - Attach directional hip `SpotLight3D` (`spot_range = 10.0`, `spot_angle = 32.0`, warm-white `Color(1.0, 0.93, 0.78)`) + subtle cone mesh at hip height (`y = 1.05 m`), disabled when `state == Alertness.KNOCKED_OUT` (`5`).
   - Upgrade `alert_indicator` (`Label3D` node name & `visible`/`text` preserved) with billboarded icon + suspicion fill progression (`?`/diamond filling upward -> red eye/`!` at alert).
   - Attach emissive cyan-blue baton VFX (`Color(0.24, 0.85, 1.0)`) on melee swing; trigger `VfxManager.spawn_electric_arc(...)` + `player.trigger_damage_flash(Color(0.25, 0.86, 1.0))` (guarded `has_method`) inside `_apply_guard_melee_hit()`.

3. **Pressure Plate Mesh (`pressure_plate.gd` — `KF090`):**
   - Build visible dark metallic frame (`0.92 x 0.04 x 0.92 m`) + raised **crimson red floor pad** (`0.82 x 0.05 x 0.82 m`, `Color(0.76, 0.12, 0.12)`) matching `plate_extent_cm = [45.0, 45.0, 3.0]` that depresses `-0.025 m` (`0.2 s`) and brightens when triggered. Keep `Area3D` trigger geometry and `suite 70` checks untouched.

4. **Thorny Green Vine Lock (`vine_lock.gd` — `KF085`):**
   - **CRITICAL Preservation (`probe_p1_ward.gd:217-243`):** Keep `vine_lock._visual` as the exact `MeshInstance3D` with `QuadMesh(2.6, 3.4)`, `position.y = 1.68`, `rotation.y = PI * 0.5`, `ShaderMaterial` (`tat_vine_lock.gdshader`), and `vine_color == Color(0.1334, 1.0, 0.0, 1.0)`, plus `_blocker` `VineBox` `(0.08, 3.36, 2.56)`!
   - Attach 3D thorny emerald-green glowing vine meshes (`CylinderMesh` curved segments + cone thorns, `Color(0.18, 0.72, 0.26)`, `emission = Color(0.15, 0.85, 0.30)`) as **sibling/child nodes alongside `_visual`** (`_vine_3d_root`), toggling visibility with `active`.

5. **Vistara X-Ray Belt-Key Icons & Green Guard Silhouette (`xray_overlay.gd` — `KF065`, `KF069`):**
   - Floating crimson belt-key billboard (`no_depth_test = true`, `render_priority = 12`, `T_LootableKeys_SecretChestKey_Wide.png` / `T_Glyph_MajorLoot.png` tinted `Color(0.98, 0.18, 0.22)`) at hip height (`+1.0 m`) on guards carrying a key.
   - Translucent emerald-green X-ray guard silhouette (`depth_test_disabled`, `Color(0.18, 0.95, 0.45, 0.45)`) on occluded guards when Thief Vision is active, restoring original materials cleanly on disable.

---

### Lane C2: `#336` — Parchment Map/Clues, Clue Reader, Lockpick Keyhole & Container Prompts

#### Owned Files (Disjoint from C1 & C3)
- `game/src/ui/map_clues_overlay.gd` *(new)*
- `game/src/ui/clue_reader_ui.gd` *(new)*
- `game/src/ui/hud.gd` *(Map/Clues, Clue Reader, Lockpick Keyhole blocks ONLY)*
- `game/src/interact/clue_item.gd`
- `game/src/interact/loot_container.gd`
- `game/src/interact/loot_item.gd`
- `game/src/interact/swinging_door.gd` *(optional only if adding gamepad `[X]` glyph via `InputGlyphs`, keeping `(Lv %d)` intact!)*
- `game/tests/test_batch3_c2_map_clues_lockpick.gd` *(new unit suite, scheduled in `run_tests.gd`)*

#### Detailed Module Contracts

1. **Parchment Map & Clues Overlay (`map_clues_overlay.gd` + `hud.gd` — `KF037`–`KF039`):**
   - Blurred darkened 3D backdrop + parchment sheet (`T_Paper01.png` / warm cream `Color(0.90, 0.85, 0.74)`).
   - Header tabs: `FIRST FLOOR`, `SECOND FLOOR`, `ROOFTOP`, `BASEMENT`, `CLUES` (`sources.json`; `ST_MapTool.CluePage.Clues`), **`AUTO`** badge (`ST_MapTool.AutoMap`), and live clock (`phase_countdown_text()`).
   - Keep `TacticalMapDraw` (`map_clicked` waypoint, `MapBoundariesScript` checked by `suite 108`), add `???` unknown vault PoI marker, legend from `ST_MapTool.Legend.*`, and `CLUES` sub-page (`ST_MapTool.CluePage.TimerInfo`, `Input.PrevClue` / `Input.NextClue`, `"Flip Between Map and Clues"`).
   - Input: `TAB`/`ESC`/`map_toggle`/`JOY_BUTTON_B` closes (stamping `_pause_consumed_frame` + `FocusNavScript` per `suite 140`); `LB`/`RB` / `Q`/`E` flips Map/Clues; D-pad navigates floors/clues. Preserve `hud._map_root`, `hud._map_draw`, `hud._map_foot_lbl`, `hud.toggle_map_overlay()`, `hud.is_map_open()` (`suite 108`, `suite 112`).

2. **Clue Pickup & Parchment Clue Reader (`clue_item.gd` + `clue_reader_ui.gd`):**
   - `clue_item.gd`: single-line `InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Interactables", "PromptRead", "Read"))`.
   - Opening reads full clue text from `clues.json` on parchment sheet (`T_Paper01.png`) with `InputGlyphs.prompt("jump", UIStringsScript.st_upper("ST_Screens", "Screen.Continue", "Continue"))` (`[A] CONTINUE` / `[SPACE] CONTINUE`). Closes on `SPACE`/`ENTER`/`ESC`/`JOY_BUTTON_A`/`JOY_BUTTON_B` (with `_pause_consumed_frame` + `FocusNavScript` stamp).

3. **Lockpick Keyhole Gold-to-Green Tumblers & Gamepad Prompts (`hud.gd` — `KF108`, `T1-15-A`):**
   - **CRITICAL Preservation (`e2e_tier1_features.gd:1521` `T1-15-A` & `test_lockpick_cancel.gd` `suite 102`):** Keep `"T_Lockpicking_BG"` and `"T_Lockpicking_KeyholeCover"` texture references directly inside `game/src/ui/hud.gd`!
   - Update `LockpickDialDraw` in `hud.gd`: uncracked tumbler arcs **gold/amber** (`Color(0.95, 0.72, 0.20, 0.98)`), cracked arcs **green** (`Color(0.10, 0.90, 0.40, 0.98)`), centered over `T_Lockpicking_KeyholeCover.png`.
   - Prompts (single-line!): `PRESS [X] TO CRACK` (`ST_GeneralUI.Term.Press` + `InputGlyphs.bracket("interact")` + `ST_Lockpicking.Lockpicking.Prompt.Interact`) and `PRESS [B] TO CANCEL` (`ST_GeneralUI.Term.Press` + `InputGlyphs.bracket("crouch")` + `ST_GeneralUI.Prompt.ToCancel`).
   - Accept `JOY_BUTTON_X` alongside `KEY_SPACE` / `MOUSE_BUTTON_LEFT` to strike; accept `JOY_BUTTON_B` alongside `KEY_ESCAPE` to cancel (always stamping `_pause_consumed_frame` before `_finish_lockpick(false)`).

4. **Door/Container Lock Level & Display Case `[HOLD] LOCK` / `[HOLD] TAKE` (`swinging_door.gd`, `loot_container.gd`, `loot_item.gd` — `KF077`, `KF078`, `KF109`):**
   - **CRITICAL Preservation (`run_tests.gd:4850` `suite 53`, `probe_p1_doors.gd:346`, `test_gc_break_trigger.gd:154-156`, `suite 89`):**
     - `swinging_door.get_interact_prompt()` **MUST KEEP** `"(Lv %d)"` format (`"[F] PICK LOCK (Lv %d)"` / `InputGlyphs.prompt(...) + " (Lv %d)"`) because `suite 53` and `probe_p1_doors.gd:346` assert exact `"(Lv %d)"` equality!
     - `loot_container.get_interact_prompt()` uses Steam's multi-line `LOCK LEVEL <N>` (`InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Lockpicking", "Lockpicking.Pompt.Start", "Pick Lock")) + "\n" + UIStringsScript.st_template("ST_Lockpicking", "LockPicking.Lock.Level", "Lock Level {LockLevel}", {"LockLevel": str(maxi(lock_level, 1))})`).
     - Destructible chests (`has_broken_overlay()` / `BP_ChestTrunk_*`) **MUST KEEP** `[F] [HOLD] DESTROY` in `get_interact_secondary_prompt()` and `break_container(actor)` in `interact_hold(actor)`.
     - **Display Case `[HOLD] LOCK` (`loot_container.gd`):** For display cases (`container_class.find("DisplayCase") >= 0` and not `has_broken_overlay()`):
       - When closed & unlocked (`not opened and not locked`): `get_interact_secondary_prompt()` returns `"[F] [HOLD] " + UIStringsScript.st_upper("ST_Lockpicking", "LockPicking.Lock.NoKeyLock", "Lock")` (or `InputGlyphs` equivalent).
       - In `interact_hold(actor)` (`loot_container.gd:434-448`): add DisplayCase branch that sets `locked = true` (within authored `lock_level`) when `not opened and not locked and container_class.find("DisplayCase") >= 0`! (When `has_broken_overlay()` is `true`, keep `break_container(actor)`.)
     - **Display Case `[HOLD] TAKE <ITEM>` (`loot_item.gd`):** Add `requires_hold_take: bool = false` (set when spawned inside a display case). When `requires_hold_take` is `true`:
       - `get_interact_hold_seconds()` returns `maxf(authored_steal_time_s(loot_tier, loot_tag, label), 0.5)` (non-zero hold floor even when no `DT_LootInfo` steal time row exists!).
       - `get_interact_prompt()` returns `[HOLD] TAKE <ITEM>` via `ST_HUD.Interact.HoldAction` + `ST_Interactables.PromptTakeItemSingle`, leaving `LootInventoryScript.prompt_for()` (`suite 89.27 / 89.46`) unchanged!

---

### Lane C3: `#338` — Physical Prop Carry/Drop, Ping Wheel, SafeRoomMarker, Xbox Glyphs, Gramophone & Settings Video

#### Owned Files (Disjoint from C1 & C2)
- `game/src/player/thief_character.gd`
- `game/src/interact/world_pickup.gd`
- `game/src/ui/input_glyphs.gd`
- `game/src/ui/ledger_ui.gd`
- `game/src/ui/settings_ui.gd`
- `game/src/missions/den_interactables/den_gramophone_area.gd`
- `game/src/missions/mission_controller.gd` *(`SafeRoomMarker` link wiring)*
- `game/src/ui/ping_radial_ui.gd` *(new)*
- `game/src/ui/hud.gd` *(Ping delegation, `SafeRoomMarker` anchor/visibility, Den card `InputGlyphs`, `_on_input_device_changed` ONLY)*
- `game/tests/probe_den_ui.gd` *(if updating bare `"TURN ON"` under `AGENTS.md` Rule 3)*
- `game/tests/test_batch3_c3_carry_ping_ui.gd` *(new unit suite, scheduled in `run_tests.gd`)*

#### Detailed Module Contracts

1. **Physical Prop Carry & `[LT] DROP` (`thief_character.gd`, `world_pickup.gd` — `KF091`, `suite 48`):**
   - **CRITICAL Preservation (`run_tests.gd:4296-4302`, `suite 48`):** Keep `world_pickup.gd` `Kind.THROWABLE` fallback adding `+1` to `charges["bottle"]` whenever `not carryable` OR `not actor.has_method("pickup_prop")` (so `P1MockActor` in `suite 48` passes unchanged!).
   - For props with `carryable = true`: `pickup_prop(prop)` attaches prop to `CarryAnchor` in front-lower camera space (`Vector3(0.0, -0.35, -0.75)`), disables prop collision while held, updates `_is_carrying()` (`thief_character.gd:3520`) to include `carried_prop != null`, and shows single-line `InputGlyphs.prompt("secondary_action", UIStringsScript.loc("Drop").to_upper())` (`[LT] DROP` / `[RMB] DROP`). Pressing `secondary_action` while `carried_prop != null` calls `drop_carried_prop()` (wall-raycast clearance + forward toss); `_throw_bottle()` continues working when `carried_prop == null`.

2. **3-Sector Ping Wheel & Gamepad `RB` (`ping_radial_ui.gd`, `hud.gd` — `KF040`):**
   - 3-sector radial: Top-Left `?` (`QUESTION`, `sources.json`), Top-Right `X`, Bottom `!` (`ALERT`, `sources.json`), Center `[B] TO CANCEL` (`InputGlyphs.bracket("crouch") + " " + UIStringsScript.st_upper("ST_GeneralUI", "Prompt.ToCancel", "To Cancel")`).
   - Support `MMB`, `JOY_BUTTON_RIGHT_SHOULDER` (`RB` / `ping_menu`), Right-Stick angle (`JOY_AXIS_RIGHT_X/Y`), and `JOY_BUTTON_B` / `ESC` cancel. Preserve `open_ping_radial()`, `close_ping_radial()`, `is_ping_radial_open()`, `get_active_pings()`.

3. **`SafeRoomMarker` Wiring (`mission_controller.gd`, `hud.gd` — `suite 133`):**
   - Pass `bool((chosen_transform as Dictionary).get("safe_room_linked", false))` from `mission_controller.gd:3914` to `hud.call("set_safe_room_linked", ...)`. Anchor `hud.safe_room_marker` (`T_Glyph_SafeRoom.png`) cleanly near top-left objectives/compass while visibility stays driven solely by `safe_room_linked` (`probe_safehouse_marker.gd` `suite 133`).

4. **Xbox/KBM Sprite Glyphs & Den Card Icons (`input_glyphs.gd`, `hud.gd`):**
   - Add `InputGlyphs.icon_texture(id: String, device: String = "") -> Texture2D` (mapping `icon_name()` to `T_Icon_Controls_XBox.png` / `T_Icon_Controls_Sheet.png` regions or color-coded Xbox badges) and update Den look-at card + HUD hints dynamically on `InputContext.device_changed`.

5. **Ledger & Settings Tab Hints (`ledger_ui.gd`, `settings_ui.gd`):**
   - Remove all hardcoded `"[Q]"` / `"[E]"` literals; route tab hints through `InputGlyphs.bracket("tab_prev")` / `InputGlyphs.bracket("tab_next")` (`[LB]` / `[RB]` on pad, `[Q]` / `[E]` on KBM), refreshing on `InputContext.device_changed`. Preserve `suite 60c` (`68` rows, `"£ 7,500"`) and `test_w7v_ui_acceptance.gd`.

6. **Den Gramophone Prompt (`den_gramophone_area.gd` vs `probe_den_ui.gd`):**
   - Route through `UIStringsScript.st_upper("ST_Interactables", "PromptTurnOn", "Turn On")` / `PromptTurnOff`.
   - If updating to bare `[X] TURN ON` / `[X] TURN OFF` per `KF005`, **also update `probe_den_ui.gd:54-70`** (preserving `checks=10` total!) citing `ST_Interactables.PromptTurnOn` and `KF005` under `AGENTS.md` Rule 3. Otherwise keep `PromptTurnOn + " " + UIStringsScript.loc("Music")` so `probe_den_ui` passes untouched.

7. **Settings Display/Video Tab & Vertical FOV Preservation (`settings_ui.gd` — `KF072`):**
   - **CRITICAL Preservation (`suite 54`, `T3-14`, `T4-01`, `test_m2_player.gd:85`):**
     - `_fov_slider.value`, `SaveSystem.settings["fov"]`, and `thief_character.base_fov` **MUST remain in vertical FOV** (`CAMERA_FOV = 54.54`, slider range `50..105`)!
     - On `_fov_val` display label, optionally render the equivalent 16:9 horizontal FOV (e.g. `85°` / `86°` via `rad_to_deg(2.0 * atan(tan(deg_to_rad(vfov) * 0.5) * (16.0 / 9.0)))`) — **never** overwrite `_fov_slider.value` or `settings["fov"]` with horizontal `86`!
   - Add authored `ST_Settings` Display/Video rows:
     - `Window Mode` (`Settings.Display.WindowMode`: `Windowed`, `Fullscreen`, `Windowed Fullscreen`) -> `DisplayServer.window_set_mode(...)` (guarded headless).
     - `Resolution` (`Settings.Display.Resolution`, `Settings.Display.Resolution.Option` e.g. `1920 x 1080`) -> `DisplayServer.window_set_size(...)` in Windowed mode (guarded headless).
     - `FPS Limit` (`Settings.FPSLimit`: `30`, `60`, `120`, `Unlimited`) -> `Engine.max_fps`.
     - `Quality Preset` (`Settings.GraphicsQuality.QualityPreset.Custom`: `"Custom"`).
   - Preserve `_language_option` (`suite 60g` 8 locales) and `SaveSystem.get_settings()` persistence.

---

## 4. StringTable & Gate Compliance Matrix (`p3_string_audit.py`)

**Rule:** Every string below exists verbatim in `game/data/generated/tables/StringTables/*.json` or `game/data/generated/localization/sources.json`, and **must be called on a single source line**, keeping `invented == 111 <= 112`.

| Batch / Lane | Feature / Context | Method | Exact Table / Key or `sources.json` Literal | Authored Value |
|---|---|---|---|---|
| **B1 (`#334`)** | Guard pickpocket / KO duplicate key | `st_upper` | `ST_Interactables` / `ErrorDuplicateKey` | `"Already Have Key"` |
| **B1 (`#334`)** | Key-required door / vault locked | `st_template` | `ST_Lockpicking` / `LockPicking.Lock.KeyRequired` | `"Requires {Key} to Unlock"` |
| **B1 (`#334`)** | Unlock with key prompt | `st_upper` | `ST_Lockpicking` / `LockPicking.Lock.KeyUnlock` | `"Unlock with Key"` |
| **B1 (`#334`)** | Wrong vault key feedback | `st_text` | `ST_Lockpicking` / `Locked.Vault.IncorrectKey` | `"A vault key can only open the vault it was made for. This is the wrong vault for the key you have. "` |
| **B1 (`#334`)** | Vault opened toast | `loc` | `sources.json` | `"You opened the vault!"` |
| **B1 (`#278`)** | Goo pipe open / close valve | `st_upper` | `ST_Interactables` / `PromptOpenValve`, `PromptCloseValve` | `"Open Valve"` / `"Close Valve"` |
| **B2 (`#335`)** | 2nd Floor Exit HUD label | `st_upper` | `ST_EscapeNames` / `GH.secondfloor` (also `GH.FirstFloor`, `GH.Basement`, `GH.ParadeSQ`) | `"2nd Floor Exit"` |
| **B2 (`#335`)** | Endgame objective complete toast | `st_text` | `ST_Toasts` / `QuestObjectiveComplete` | `"Quest objective is complete! (for now)"` |
| **B2 (`#335`)** | Stash deposit value toast | `st_template` | `ST_Toasts` / `StashValueChanged` | `"{StashDelta} worth of loot added to the stash (now {StashTotal})"` |
| **B2 (`#335`)** | Spectator controls & Loading | `st_text` | `ST_HUD` / `Spectator.ViewNextPlayer`, `Spectator.ViewPreviousPlayer`, `Spectator.Escape`; `ST_GeneralUI` / `Loading` | `"View the next player"`, `"View the previous player"`, `"Escape"`, `"Loading..."` |
| **B2 (`#335`)** | Post-match Page 1 & Page 2 | `st_upper` / `st_text` | `ST_Screens` / `Screen.PostMatch.Success`, `Screen.PostMatch.CashInHand`, `Screen.PostMatch.CashInStash`, `Screen.Label.TotalHaul`, `Screen.Label.TotalAssets`, `Screen.Continue`, `Screen.MissionLobby.ContractInactive`; `ST_PostMatch` / `XP.Breakdown`, `XP.Breakdown.Extraction.Successful`, `XP.Breakdown.Mission.Successful`, `XP.Breakdown.Contract.NoContract`, `XP.Breakdown.Loot.Major`, `XP.Breakdown.Loot.Minor`, `XP.Breakdown.Matchmaking`, `XP.Breakdown.Coop`, `PostMatch.Mission.GuildHall.VaultHeist.Success` | Exact table values |
| **C2 (`#336`)** | Map floors & Clues | `loc` / `st_text` | `sources.json` (`"First Floor"`, `"Second Floor"`, `"Rooftop"`, `"Basement"`, `"Flip Between Map and Clues"`); `ST_MapTool` / `AutoMap`, `CluePage.Clues`, `CluePage.TimerInfo`, `Input.PrevClue`, `Input.NextClue`, `Legend.*` | Exact table/sources values |
| **C2 (`#336`)** | Clue interact & reader | `st_upper` | `ST_Interactables` / `PromptRead`; `ST_Screens` / `Screen.Continue` | `"Read"`, `"Continue"` |
| **C2 (`#336`)** | Lockpick keyhole prompts | `st_upper` | `ST_GeneralUI` / `Term.Press`, `Prompt.ToCancel`; `ST_Lockpicking` / `Lockpicking.Prompt.Interact` | `"Press"`, `"To Cancel"`, `"to Crack"` |
| **C2 (`#336`)** | Container lock level & Display case | `st_template` / `st_upper` | `ST_Lockpicking` / `LockPicking.Lock.Level`, `LockPicking.Lock.NoKeyLock`; `ST_Interactables` / `PromptTakeItemSingle`, `PromptDestroyDeployable` | `"Lock Level {LockLevel}"`, `"Lock"`, `"Take {Item}"`, `"Destroy"` |
| **C3 (`#338`)** | Prop drop prompt | `loc` | `sources.json` | `"Drop"` |
| **C3 (`#338`)** | Ping radial sectors & cancel | `loc` / `st_upper` | `sources.json` (`"Question"`, `"Alert"`); `ST_GeneralUI` / `Prompt.ToCancel` | `"Question"`, `"Alert"`, `"To Cancel"` |
| **C3 (`#338`)** | Den Gramophone | `st_upper` | `ST_Interactables` / `PromptTurnOn`, `PromptTurnOff` | `"Turn On"`, `"Turn Off"` |
| **C3 (`#338`)** | Settings Video/Display | `st_text` | `ST_Settings` / `Settings.Display.WindowMode`, `Settings.Display.WindowMode.Windowed`, `Settings.Display.WindowMode.Fullscreen`, `Settings.Display.WindowMode.WindowedFullscreen`, `Settings.Display.Resolution`, `Settings.Display.Resolution.Option`, `Settings.FPSLimit`, `Settings.FPSLimit.Unlimited`, `Settings.Camera.FOV`, `Settings.GraphicsQuality.QualityPreset.Custom` | Exact table values |

---

## 5. Existing Test & Gate Preservation Matrix

| Suite / Gate | File | Contract to Preserve / Explicit Rule-3 Update Rule |
|---|---|---|
| **Suite `5.x` (Level Census)** | `game/tests/run_tests.gd:535` | Preserve `gh_src_sum == 64660` (`source_sublevels` counts) when `level_loader.gd` isolates movable vault door leaves/wheels and goo valves. |
| **Suite `48`** | `game/tests/run_tests.gd:4296-4302` | Preserve `world_pickup.gd` `Kind.THROWABLE` `+1 bottle` fallback on non-carryable / `P1MockActor` targets. |
| **Suite `53` & `probe_p1_doors`** | `run_tests.gd:4850`, `probe_p1_doors.gd:346` | Preserve `swinging_door.get_interact_prompt()` `"(Lv %d)"` format (`"[F] PICK LOCK (Lv N)"`). |
| **Suite `54`, `M2`, `T3-14`, `T4-01`** | `run_tests.gd:4978`, `test_m2_player.gd:85`, `e2e_tier3/4` | Preserve `_fov_slider.value`, `SaveSystem.settings["fov"]`, and `thief_character.base_fov` in vertical FOV (`54.54`, `75.0`, `91.0`). |
| **Suite `60b/60c/60d/60g`** | `game/tests/run_tests.gd` | Preserve `hud._loot_lbl` format, `GameState.stolen_key_display_name()`, `ledger_ui._sections()` (68 rows, `"£ 7,500"`), `escape_gate` 3x3x3 trigger, `settings_ui._language_option` (8 locales). |
| **Suite `70.6`** | `game/tests/run_tests.gd:6553-6566` | Preserve `SecurityTurret` idle `CameraViewLight` and `LensLamp` `Color(0.82, 0.894, 1.0)`. |
| **Suite `70.9`** | `game/tests/run_tests.gd:6781-6787` | **Update with `#278` proof (Lane B1):** `goo_pipe` and `vault_door` move from `deferred_families()` into runtime; only `"junction"` / remaining deferred families stay in `deferred_families()`. |
| **Suite `89`** | `game/tests/test_w7s_loot_inventory.gd` | Preserve `LootInventoryScript.prompt_for()` (`"[E] Steal Purse"`, `"[E] Take Vistara Files"`), `LootStashScript.prompt_for()` (`"[F] Deposit All Loot"`), and payout rules. |
| **Suite `91 (T02-B)`** | `game/tests/test_t02_state_lifecycle.gd` | Preserve `_finish_run()` immediate single banking (`SaveSystem.bank_payout`), `GameState.last_payout` mirror, `GameState.resolve_phase()`, and headless `hud == null` tolerance. |
| **Suites `101` & `114`** | `test_w9p2_locks.gd`, `test_w10_locks.gd` | Preserve `swinging_door.configure({"class": "BP_VaultDoor_Sliding_C", "locked": true, "can_lockpick": false, ...})` leaving `d_key.locked == false` for lockpicking exclusion (`key_locked` tracked separately). |
| **Suite `102` & `140`** | `test_lockpick_cancel.gd`, `probe_esc_focus_stamp.gd` | Preserve `ESC` canceling lockpick with `_pause_consumed_frame` stamp and `FocusNavScript` install on all ESC-closing overlays. |
| **Suite `106`, `112` & `focus_walk`** | `test_w9p3_screens.gd`, `test_w10_screens.gd`, `test_focus_walk.gd:149` | Preserve single-click `ContinueButton` closing `PostMatchUI` (`INV-1a.2`/`INV-1a.6`), `>= 2` visible focusable controls per page, standalone `SceneTree` safety on `_continue_to_den()`, `FocusNavScript` ring completeness, `ui_cancel` close, `XP.Breakdown` rows, `hud.show_result()` statuses. |
| **Suite `108`** | `test_w9p3_map_toast.gd` | Preserve `UIToast.stashed_text()` / `show_stashed_loot()` and `W9P3-C4.38`/`40` (`notify_carried_loot_changed`) by driving `StashValueChanged` from `LootStash.deposit_all` / HUD deposit callback. |
| **Suite `120`** | `test_gc_break_trigger.gd` | Preserve `[HOLD] DESTROY` on destructible chests (`BP_ChestTrunk_MajorLoot_C_0`); scope `[HOLD] LOCK` / `[HOLD] TAKE` to `DisplayCase` / display-case items (`get_interact_hold_seconds() >= 0.5`). |
| **Suite `133`** | `probe_safehouse_marker.gd` | Preserve `hud.safe_room_marker` (`TextureRect`, `T_Glyph_SafeRoom.png`) toggling solely via `hud.safe_room_linked`. |
| **E2E `T1-15-A`** | `game/tests/e2e/e2e_tier1_features.gd:1521` | Preserve `"T_Lockpicking_BG"` and `"T_Lockpicking_KeyholeCover"` literals in `game/src/ui/hud.gd`. |
| **Gate `probe_p1_ward`** | `game/tests/probe_p1_ward.gd:217-243` | Preserve `vine_lock._visual` (`QuadMesh(2.6, 3.4)`, `tat_vine_lock.gdshader`, `Color(0.1334, 1.0, 0.0, 1.0)`); attach 3D thorny vine meshes alongside `_visual`. |
| **Gate `probe_den_ui`** | `game/tests/probe_den_ui.gd:54-70` (`checks=10`) | If changing gramophone prompt to bare `"TURN ON"`, update `probe_den_ui.gd:54-70` with `ST_Interactables.PromptTurnOn` + `KF005` proof while keeping `checks=10`. |
| **Gate `gate_manifest.py`** | `build/qa/gate_manifest.py:260` | Schedule every new `game/tests/test_batch*.gd` file in `game/tests/run_tests.gd` (`orphans=0`). |
