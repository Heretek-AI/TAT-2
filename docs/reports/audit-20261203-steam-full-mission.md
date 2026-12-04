# Full-Mission Steam Parity Audit Report (`clip_20261203_steam_full`, 2026-12-03)

Comprehensive audit of the TAT-2 Godot 4.7.2 port (`game/src/`) against the full start-to-end official Steam gameplay capture (`STEAM Full Mission 2026-12-03 18-33-13.mp4`, `37:35.75`, build `1.5.148559`, `Vault Heist` / `Steal Warburg Effigy` at `CONSTABLES' GUILDHALL`), ingested in `docs/reference/clip_20261203_steam_full/` (`40` contiguous segments `S01`–`S40`, `110` clean + `110` annotated `1920x1080` keyframes `KF001`–`KF110`).

## 1. Executive Summary

| Classification | Count | Share | Meaning |
|---|---|---|---|
| **HAVE** | `15` | `25.0%` | Implemented and matches official Steam behavior (minor caveats noted inline) |
| **WRONG** | `25` | `41.7%` | Implemented in `game/src/`, but diverges from Steam truth (improper flow, copy, color, or wiring) |
| **MISSING** | `20` | `33.3%` | Absent, deferred as a data-only marker, or unwired in `game/src/` |
| **Total Audited** | **`60`** | **`100%`** | Across 4 pillars: Mission/Respawn (`17`), Interactables/Keys (`11`), Devices/AI (`15`), Hub/UI/Visuals (`17`) |

## 2. GitHub Tracking Issue Map

| Issue | Priority | Status | Scope |
|---|---|---|---|
| **#333** | `P1` | Opened | Knockout/respawn loop (5 s timer, `[X] [HOLD] RESPAWN`), safe-room enemy-disperse block + green silhouette, compass skull counter, physical loot drop/recovery (`SF-01`) |
| **#334** | `P1` | Opened | Wire `GameState.has_stolen_key()` (`0` callers) to key-only doors, `Already Have Key`, `Requires Vault Key to Unlock`, `You opened the vault!` (`SF-02`) |
| **#335** | `P1` | Opened | Red `2ND FLOOR EXIT MM:SS`, `Quest objective is complete! (for now)`, `<delta> worth of loot added to the stash (now <total>)`, sequential `MISSION SUCCESS!` → `XP BREAKDOWN` → Den (`SF-03/04/05`) |
| **#336** | `P2` | Opened | Parchment Map/Clues overlay (`FIRST FLOOR`/`BASEMENT`/`CLUES`/clock/`AUTO`/`???`), parchment clue reader, lockpick gold tumblers + `PRESS [X] TO CRACK` + `LOCK LEVEL <N>`, display case `[HOLD] LOCK` (`SF-09`) |
| **#337** | `P2` | Opened | Turret warm-white → red alert beam + cyan electric lightning KO, guard red eyes/hip flashlight/icon alerts/blue electric baton melee VFX, red pressure plate mesh, 3D thorny vines, Vistara belt-key icons (`SF-07/11`) |
| **#338** | `P2` | Opened | Physical prop carry/drop (`[LT] DROP`), gamepad Ping Wheel (`ALERT`/`[B] CANCEL`), `SafeRoomMarker` wiring (`safe_room_linked`), Xbox glyph icons & hardcoded KBM tabs, Settings Video parity (`SF-06`) |
| **#278** | `P1` | Updated | Added `KF110` goo pipe (`[X] TURN VALVE` → purple splat) and `KF082`/`KF095`–`KF096` Chambers Vault door evidence (`SF-10`, `SF-02`) |
| **#285** | `P3` | Updated | Added full-mission reference coverage note (`110` keyframes, `131`-row `COMPARISON_TEMPLATE_FULL.md`) |

---

## 3. Pillar 1 — Mission Lifecycle, Respawn/Knockout, Stash & Post-Match (`17` items)

| Item | Status | Issue | Exact `game/src/` Citations | Technical Gap / Parity Note |
|---|---|---|---|---|
| 120-min main timer (`7200 s`) | **HAVE** | — | `mission_controller.gd:1007-1013,5427-5430`; `game_data.gd:717-726` | Resolves from `MatchDurationsByDifficulty` (`7200 s` Guildhall contract) and renders `MM:SS`. |
| 20-min `2ND FLOOR EXIT` timer | **WRONG** | `#335` | `hud.gd:968-981,3454-3469`; `mission_controller.gd:1205-1214` | `1200 s` duration works, but HUD renders invented `"DOOR MM:SS"` + yellow banner instead of red `2ND FLOOR EXIT MM:SS`. |
| Warburg Effigy value (`+£2,500`) + bonus (`+£1,000`) | **HAVE** | — | `mission_controller.gd:4770-4775`; `loot_inventory.gd:294-310,420-425` | Authored quest loot `value` added to carried haul; `build_payout()` adds `+£1,000` on objective-complete escape. |
| `Quest objective is complete! (for now)` / `no longer complete.` toasts | **WRONG** | `#335`, `#333` | `mission_controller.gd:5527-5528`; `game_state.gd:627-651` | Prints invented `"THE MAGIC DOOR HAS BEEN SUMMONED"`; objectives are one-way latches with no drop/revert path. |
| 5 s `Time Until Respawn: 0:04..0:00` | **WRONG** | `#333` | `thief_character.gd:304,978-1002`; `mission_controller.gd:5647-5666` | Uses 10 s bleed-out (`"DOWNED — %ds"`) then calls `_finish_run("capture")` ending the mission immediately. |
| `[X] [HOLD] RESPAWN` at safe room | **MISSING** | `#333` | `mission_controller.gd:5664-5666` | No hold-to-respawn prompt, input handler, or multi-life safe-room respawn loop. |
| Safe-room enemy-disperse block + green silhouette | **MISSING** | `#333` | `mission_controller.gd:3786-3843`; `hud.gd:1021-1030` | No enemy-presence check in safe room, no disperse block message, no green silhouette shader. |
| Compass skull death counter | **MISSING** | `#333` | `hud.gd:1320-1375`; `game_state.gd:85-130` | Compass strip renders heading/ticks only; no death counter state or skull icon. |
| Physical loot drop on KO + world recovery | **MISSING** | `#333` | `mission_controller.gd:5664-5666`; `ui_toast.gd:26-28` | Carried loot never drops into the world on KO; `Loot.Dropped` toast unimplemented. |
| `<delta> worth of loot added to the stash (now <total>)` toast | **WRONG** | `#335` | `hud.gd:1114-1120`; `ui_toast.gd:74-76,94-96` | Prints `"You stashed the {MajorLootName}!"` per major item only; minor deposits stay silent. |
| Deposit all carried loot (major + minor) | **HAVE** | — | `loot_stash.gd:85-147` | `deposit_all()` moves all non-quest major+minor entries into `stashed_loot_value`. |
| Stash persistence across knockouts | **WRONG** | `#333` | `loot_inventory.gd:407,414-425`; `mission_controller.gd:5664-5666` | Kept on capture payout, but KO ends run immediately so no multi-life in-run persistence exists. |
| Payout under `Stashed Cash` | **WRONG** | `#335` | `hud.gd:2749-2761`; `post_match_ui.gd:351-376` | `build_payout()` tracks `"stashed"`, but neither HUD result panel nor `PostMatchUI` displays a `"Stashed Cash"` row. |
| Portal → spectate (`VIEW THE NEXT/PREVIOUS PLAYER`) → `LOADING...` | **WRONG** | `#335` | `escape_gate.gd:92-100`; `mission_controller.gd:5541-5550` | Jumps directly to `hud.show_result()` with no spectate transition or post-escape loading screen. |
| Page 1 `MISSION SUCCESS!` (`MISSION`, `CONTRACT`, `ILL-GOTTEN GAINS`) | **WRONG** | `#335` | `hud.gd:2472-2516,2728-2761`; `post_match_ui.gd:351-376` | Inline panel headers `"ESCAPED"` and omits `Stashed Cash`, `Total Haul`, and `Your Total Assets`. |
| Page 2 `XP BREAKDOWN` (all rows + animated bar) | **WRONG** | `#335` | `hud.gd:2505-2511`; `post_match_ui.gd:225-264,406-418`; `save_system.gd:1355-1366` | Optional button modal; omits `Major Loot`, `Minor Loot`, `No Contract`, `Matchmaking Bonus`, `Co-op Bonus`, and `before -> after` animation. |
| Direct Den return | **HAVE** | — | `hud.gd:2512-2516,4708-4710` | `CONTINUE` transitions directly to `DEN_SCENE_PATH`. |

---

## 4. Pillar 2 — Interactables, Key Inventory, Lockpicking, Carry/Drop & Clues (`11` items)

| Item | Status | Issue | Exact `game/src/` Citations | Technical Gap / Parity Note |
|---|---|---|---|---|
| Distinct named keys (`Guildhall Key`, `Vault Key`) in HUD | **HAVE** *(display only)* | `#334` | `game_state.gd:131-140,680-712`; `hud.gd:2041-2079` | Renders bottom-left above hotbar, but `has_stolen_key()` has **0 callers** anywhere in `game/src/`. |
| Repeat guard pickpocket showing `Already Have Key` | **MISSING** | `#334` | `guard_ai.gd:2538-2565,2601-2607` | Never checks `has_stolen_key()`; steals duplicate keys and awards value again. |
| `Requires Vault Key to Unlock` prompt | **MISSING** | `#334` | `lockable_door.gd:24-27`; `swinging_door.gd:174-202` | `CanBeLockpicked == false` key-only doors (`BP_VaultDoor_Sliding_C`) are skipped during lock setup. |
| `You opened the vault!` toast | **MISSING** | `#334` | `vo_director.gd:188-190`; `device_layer.gd:36,204-213` | No vault-opening interaction handler or toast exists (`vo_director.gd:188`: `# caller: none`). |
| `Chambers Vault` circular door (`vault_door`) | **MISSING** | `#278`, `#334` | `device_layer.gd:35-38,189-213`; `swinging_door.gd:174-176` | `"vault_door"` is a deferred data-only `Node3D` marker (`device_deferred = true`). |
| `[X] PICK LOCK` + `LOCK LEVEL <N>` prompt | **WRONG** | `#336` | `loot_container.gd:409-413`; `swinging_door.gd:396-399` | Uses port suffix `(Lv %d)` instead of `LOCK LEVEL <N>`. |
| Circular keyhole overlay (1–2 gold tumblers → green) | **WRONG** | `#336` | `hud.gd:605-664,2153-2220` | Draws uncracked tumblers cyan/teal (`0.45, 0.94, 0.92`) instead of gold. |
| `PRESS [X] TO CRACK` / `PRESS [B] TO CANCEL` | **WRONG** | `#336` | `hud.gd:2182-2230,3179-3191,4268-4273` | Prints `"[SPACE] / [LMB] STRIKE PIN · [ESC] CANCEL"` and handles keyboard/mouse only. |
| Physical prop carry / drop (`[LT] DROP`) | **MISSING** | `#338` | `thief_character.gd:3454-3469,3520-3524`; `world_pickup.gd:123-126` | `_is_carrying()` only checks `carried_loot`; bottles are abstract `charges["bottle"]` with no physical carry/drop. |
| Parchment clue note reader (`Barnaby`, `Commissioner`) | **WRONG** | `#336` | `clue_item.gd:88-104`; `hud.gd:2897-2907` | Authored texts exist in `clues.json`, but reading only displays a 110-char truncated 5.5 s toast banner. |
| Display case `[X] OPEN` / `[HOLD] LOCK` / `[HOLD] TAKE <ITEM>` | **WRONG** | `#336` | `loot_container.gd:414,422-448`; `loot_inventory.gd:353-366` | Secondary prompt is `[HOLD] DESTROY` instead of `[HOLD] LOCK`; loot prompt omits `[HOLD] TAKE`. |

---

## 5. Pillar 3 — Devices, Traps, Guards, Turrets & Vistara Diamond (`15` items)

| Item | Status | Issue | Exact `game/src/` Citations | Technical Gap / Parity Note |
|---|---|---|---|---|
| Turret warm-white searchlight cone (`KF050`) | **WRONG** | `#337` | `security_turret.gd:42-46,285-293` | Cool blue-white `SpotLight3D` (`0.82, 0.894, 1.0`) with no volumetric cone mesh. |
| Turret red alert beam on detection (`KF051`) | **WRONG** | `#337` | `security_turret.gd:52-54,642-654` | Only 3.5 cm `LensLamp` turns red; `_spot.light_color` stays cool blue-white. |
| Turret cyan electric lightning bolt KO (`KF053`) | **MISSING** | `#337` | `security_turret.gd:670-705`; `turret_projectile.gd:21-26,78-94` | Fires gray `FireArrow_Shaft` with amber flash; `spawn_lightning_beam` never called. |
| Guard glowing red eyes | **MISSING** | `#337` | `guard_ai.gd:377-389,1172-1206` | Bound to human brown eye materials (`MI_Eye_Base_Brown`); no emissive red eye glow. |
| Guard directional hip flashlight | **WRONG** | `#337` | `guard_ai.gd:355-359,2471-2507` | Only `ClubLantern` guards carry an `OmniLight3D` lantern; regular guards lack hip `SpotLight3D`. |
| Guard overhead alert icon progression | **WRONG** | `#337` | `guard_ai.gd:667-672,2406-2423` | Plain billboard `Label3D` ASCII text (`"?"`, `"!"`, `"!!"`, `"ZZZ"`) instead of fill-meter icons. |
| Guard glowing blue electric baton melee strike (`KF065`) | **MISSING** | `#337` | `guard_ai.gd:779-807,832-848` | Flat damage + stagger with no blue baton VFX or 1P electric arm flash. |
| Safe-room enemy-disperse green guard silhouette (`KF069`) | **MISSING** | `#333` | `mission_controller.gd:5647-5667` | Absent due to instant-fail capture on knockout. |
| Goo pipe `[X] TURN VALVE` → purple goo eruption (`KF110`) | **MISSING** | `#278` | `device_layer.gd:35-38,185-219`; `slip_puddle.gd:1-91` | `"goo_pipe"` is a deferred data-only marker (`device_deferred = true`); no valve or splat eruption. |
| Crypt diagonal crisscrossing white beams (`KF090`) | **HAVE** | — | `security_beam.gd:72-99,183-228`; `tat_beam.gdshader:41-46` | Adopts `SM_LightBeam` cards with `BaseRotation` and additive warm-white HDR beams. |
| Crypt red floor pressure plates (`KF090`) | **WRONG** | `#337` | `pressure_plate.gd:84-107,147-212` | Overlap/damage logic works, but `_build()` creates an invisible `SphereShape3D` collider with no visual plate. |
| Purple crystalline ward barriers (`KF071`) | **HAVE** | — | `ward_zone.gd:44,145-178,209-302`; `device_layer.gd:342-383` | Adopts `SM_BlockerWard_*` shards shaded purple (`#FF4DFD`), blocking only the player. |
| Green glowing thorny vines (`KF072`, `KF076`) | **WRONG** | `#337` | `vine_lock.gd:1-64,88-133`; `tat_vine_lock.gdshader:1-52` | Flat `2.6 × 3.4 m` `QuadMesh` glyph shader on one hard-coded doorway; invented 0.35 s dwell shatter. |
| Vistara RED guard silhouettes through walls (`KF080`, `KF089`) | **HAVE** | — | `thief_character.gd:1438-1443`; `xray_overlay.gd:15-20,59-86` | Applies `MI_XrayGuard` (`depth_test_disabled`, red Fresnel rim, 25 m range) on guards. |
| Vistara floating red key icons on guard belts | **MISSING** | `#337` | `guard_ai.gd:2568-2599`; `xray_overlay.gd:15-36` | Guards attach a small `CarriedKeyMesh` GLB only; no floating red belt-key icon in Vistara Vision. |

---

## 6. Pillar 4 — Hub, UI Panels, In-Mission HUD, Map/Ping & Controller Glyphs (`17` items)

| Item | Status | Issue | Exact `game/src/` Citations | Technical Gap / Parity Note |
|---|---|---|---|---|
| Main Menu `Mac Neish` neon flicker (`S01`) | **HAVE** | — | `tat_hdr_emissive.gdshader:11-42`; `main_menu.gd:331-339,597-598` | Spatial-phase flicker shader + `_shop_glow` oscillation active. |
| Den Gramophone `[X] TURN ON` & `[X] CHANGE DECORATION` (`S03`) | **WRONG** | `#338` | `den_gramophone_area.gd:7-10`; `den_decoration_pedestal.gd:23-24` | Prompts `TURN ON MUSIC` / `TURN OFF MUSIC` instead of `TURN ON`; no decoration toggle on gramophone. |
| Telescope cheese wedge (`[X] PONDER` / `[X] EXIT`, `S06`) | **HAVE** | — | `den_telescope_area.gd:7-10`; `mission_controller.gd:2689-2735` | 13° zoom camera viewing moon + rotating golden cheese wedge with 3 chunks. |
| Wardrobe (`The Spider`/`The Chameleon`, slots `1–4`, cosmetics) | **HAVE** | — | `wardrobe_ui.gd:91-104,412-413,785-806,1057` | Signature slots locked, `The Chameleon` locked, `Head`/`Body`/`Calling Card` selectors present. |
| Ledger (`JOURNAL` Contracts #1–#3, `BLACK MARKET` deduction) | **HAVE** | — | `ledger_ui.gd:590-700,1006-1028`; `save_system.gd:1652-1682` | Deducts immediately and saves `currency` (note: no `Buy <Item> for £X?` confirm modal). |
| Map Table `CONSTABLES' GUILDHALL` & `Prepare for Mission` | **HAVE** | — | `mission_controller.gd:2904-2908`; `contract_table_ui.gd:164-226` | Difficulty/mode selection and confirmation flow wired. |
| Map Table `[X] FIND PUBLIC CO-OP` (`NO PUBLIC GAMES FOUND`) | **MISSING** | *(out of scope for solo offline port)* | `contract_table_ui.gd:228-249`; `den_map_table_area.gd:10-11` | Direct-IP ENet Host/Join only; no public matchmaking browser modal. |
| Settings `GENERAL` (`Sprint Toggle`, `Language`) | **HAVE** | — | `settings_ui.gd:509-521` | `Sprint Toggle`, `Reduced Camera Bounce`, `Language`, sensitivity sliders present. |
| Settings `VIDEO` (`Windowed`, resolution, `FOV 86`, `Custom`) | **WRONG** | `#338` | `settings_ui.gd:17-28,251,524-539,619-637` | `Fullscreen` bool only, no resolution/`FPS Limit`, displays Godot vertical FOV (`54.54`) instead of horizontal (`86`), single preset. |
| Settings `AUDIO` (`Master`/`Music`/`SFX`/`Dialogue`) | **HAVE** | — | `settings_ui.gd:542-551` | All 4 sliders present (+ `Ambience`, `UI`). |
| In-mission parchment Map (`FIRST FLOOR`/`BASEMENT`/`CLUES`) | **MISSING** | `#336` | `hud.gd:2233-2300` | Single teal `TACTICAL MAP` canvas with no parchment styling or floor/clues tabs. |
| Map live countdown (`119:27`), `AUTO` floor toggle, `???` vault | **MISSING** | `#336` | `hud.gd:2233-2300` | Absent from map overlay. |
| Radial Ping Menu (`[RB] [HOLD] PING MENU`, `ALERT`/`[B] CANCEL`) | **WRONG** | `#338` | `hud.gd:845-876,2303-2342,3216-3256` | Sectors are `LOOT/DANGER/MOVE/OBJECTIVE` (no `ALERT`); `_input` handles mouse only, not gamepad `RB`/stick/`B`. |
| Health Bar hidden at 100% HP, shown on damage | **HAVE** | — | `hud.gd:1521-1567,3828-3841` | Hidden at `hp_frac >= 0.999` and shown on damage (no trailing red drain bar). |
| Light Gem + red player-noise arcs | **HAVE** | — | `hud.gd:518-543,1689-1705,3478-3492` | Directional Light Gem + bilateral red `SoundWavesDraw` driven by player `NoiseBus`. |
| Green house safe-room icon (`KF035`) | **WRONG** | `#338` | `hud.gd:35,1021-1030,1055-1069` | `SafeRoomMarker` gates on `safe_room_linked`, which is never set `true` in `game/src/`. |
| Xbox controller glyph switching (`A`/`B`/`X`/`Y`/`LB`/`RB`/`LT`/`RT`) | **WRONG** | `#338` | `input_glyphs.gd:41-65,185-216`; `ledger_ui.gd:174-179`; `settings_ui.gd:210-217`; `hud.gd:3097-3101` | Text swaps dynamically, but `icon_name()` has 0 callers (no button sprites), and Ledger/Settings/Den card hardcode KBM `[Q]/[E]` and `H`/`R`/`F`. |
