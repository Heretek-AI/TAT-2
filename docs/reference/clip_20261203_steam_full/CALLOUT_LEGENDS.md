# Callout Legends

Numbered legend tables for every annotated keyframe in `clip_20261203_steam_full`.
Badge IDs `[1]..[N]` match the badges rendered on `annotated/<same filename as clean/>`
exactly. Visual-only ingest: audio streams are out of scope.

Badge colour key: Amber `#FFB300` = Visual (`V*`); Cyan `#00E5FF` = HUD/UI (`UI*`);
Magenta `#FF4081` = Gameplay (`G*`).

Regenerate images and this file with:
`/usr/bin/python3 docs/reference/clip_20261203_steam_full/tools/render_annotations.py`
`/usr/bin/python3 docs/reference/clip_20261203_steam_full/tools/render_annotations.py --emit-legends`

## Code taxonomy

| Code | Category | Meaning |
|---|---|---|
| V1 | Visual | Lighting: key/fill, practicals, neon, volumetrics, shadows |
| V2 | Visual | Sky, atmosphere, fog, weather (rain, wetness, puddles) |
| V3 | Visual | Materials and shaders: albedo, roughness, glass, emissive |
| V4 | Visual | Geometry and level dressing: architecture, props, layout |
| V5 | Visual | Characters and animation: 1P hands/tools, NPCs, takedowns |
| V6 | Visual | VFX and particles: smoke, barriers, beams, electric arcs |
| V7 | Visual | Camera and post: FOV, framing, motion, exposure, grade |
| UI1 | HUD/UI | Front-end menus (Startscreen, Pause, Settings) |
| UI2 | HUD/UI | In-world interaction prompts |
| UI3 | HUD/UI | Persistent HUD: player card, compass, tools, health, light gem |
| UI4 | HUD/UI | Full-screen panels: Wardrobe, Journal, Market, Map, Briefing, Post-Match |
| UI5 | HUD/UI | Alerts and feedback: toasts, timers, respawn, skull counter |
| G1 | Gameplay | Interactables and stations (den, doors, loot, stash, scope) |
| G2 | Gameplay | Traversal and movement (zipwire, climb, stairs, portals) |
| G3 | Gameplay | Tools and abilities (smoke bomb, zipwire, Vistara diamond) |
| G4 | Gameplay | AI and guards: patrol, perception, alert, takedowns, turrets |
| G5 | Gameplay | Hazards and mission flow: beams, barriers, tripwires, escape |

### KF001 — `KF001_00m01s_main_menu_neon.jpg`
(00:01.00, S01)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Neon Flicker (Dim) | Mac Neish / Jeweller neon dim at 00:01 before full-lit state |
| `2` | `UI1` | HUD/UI | Main Menu Stack | THICK AS THIEVES logo with PLAY / SETTINGS / CREDITS / QUIT |
| `3` | `V2` | Visual | Rain & Wet Cobbles | Rain streaks and puddle reflections on street cobbles |

### KF002 — `KF002_00m03s_main_menu_play.jpg`
(00:03.00, S01)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Neon Full-Lit | Mac Neish / Jeweller magenta cursive neon fully lit |
| `2` | `UI1` | HUD/UI | [A] PLAY Focus | Xbox [A] PLAY button focused in green highlight |

### KF003 — `KF003_00m04s_loading1.jpg`
(00:04.00, S02)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V2` | Visual | Kilcairn Skyline & Moon | Illustrated night skyline with twin searchlight dirigibles and full moon |
| `2` | `UI4` | HUD/UI | LOADING... Spinner | Centered cyan/white spinner ring above LOADING... and gold emblem |

### KF004 — `KF004_00m05s_den_entry_moonshaft.jpg`
(00:05.00, S03)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Volumetric Moonshaft | Teal-cyan moonlight shaft streaming through arched Den window |
| `2` | `UI3` | HUD/UI | Player Card & Compass | Top-right Johnny Cipher level 4 card and top-center compass |

### KF005 — `KF005_00m08s_den_gramophone.jpg`
(00:08.00, S03)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | [X] TURN ON / gramophone horn | `[X] TURN ON` / gramophone horn, candelabra, purple egg, pink gem |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF006 — `KF006_00m20s_den_trunk_chalice.jpg`
(00:20.00, S03)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | [X] CHANGE DECORATION | `[X] CHANGE DECORATION`, golden chalice on trunk |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF007 — `KF007_00m25s_map_table_guildhall.jpg`
(00:25.00, S04)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | CONSTABLES' GUILDHALL | `CONSTABLES' GUILDHALL`, `Novice`, `Solo`, `[X] Prepare for Mission`, `KILCAIRN` map |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF008 — `KF008_00m30s_map_table_find_coop.jpg`
(00:30.00, S04)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | [X] FIND PUBLIC CO-OP | `[X] FIND PUBLIC CO-OP`, marble bust, brass banker's lamp |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF009 — `KF009_00m35s_map_table_no_public_games.jpg`
(00:35.00, S04)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Find Public Co-op Modal | NO PUBLIC GAMES FOUND modal with [X] SEARCH and [B] CANCEL |

### KF010 — `KF010_00m45s_map_table_enter_match.jpg`
(00:45.00, S04)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | [X] ENTER MATCH | `[X] ENTER MATCH`, `CONSTABLES' GUILDHALL`, `Prepare for Mission` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF011 — `KF011_01m00s_den_ledger_prompt.jpg`
(01:00.00, S05)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | [X] READ LEDGER | `[X] READ LEDGER`, open candlelit ledger book on rolltop desk |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF012 — `KF012_01m10s_ledger_journal.jpg`
(01:10.00, S05)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Ledger Journal Tab | [LB] JOURNAL tab showing Level 4 (94/500) and Contracts #1-#3 |

### KF013 — `KF013_01m15s_ledger_black_market_insult.jpg`
(01:15.00, S05)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Black Market Assets | YOUR TOTAL ASSETS: (£) 26,275 above TOOLS, PERKS, and COSMETICS |

### KF014 — `KF014_01m20s_ledger_black_market_master.jpg`
(01:20.00, S05)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Master Thief Difficulty preview (... | `Master Thief Difficulty` preview (`A difficult setting...`), `BACK [B]` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF015 — `KF015_01m35s_ledger_buy_mustache_modal.jpg`
(01:35.00, S05)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Mustache (£5,000) | Mustache cosmetic row (£5,000, Unlocked at Level 3) selected for purchase |

### KF016 — `KF016_01m40s_den_telescope_prompt.jpg`
(01:40.00, S06)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Brass tripod telescope by leaded... | Brass tripod telescope by leaded arched window (`[X] PONDER`) |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF017 — `KF017_01m45s_telescope_cheese_moon.jpg`
(01:45.00, S06)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V2` | Visual | Cheese Wedge & Moon | Giant rotating golden cheese wedge with orbiting chunks below full moon |
| `2` | `UI2` | HUD/UI | [X] EXIT Prompt | Centered [X] EXIT prompt in telescope view |

### KF018 — `KF018_02m00s_den_armoire_loadout.jpg`
(02:00.00, S07)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | [X] CUSTOMIZE LOADOUT | `[X] CUSTOMIZE LOADOUT`, illuminated open armoire & mirror |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF019 — `KF019_02m05s_wardrobe_zipwire.jpg`
(02:05.00, S07)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | WARDROBE | `WARDROBE`, `[LB] The Spider`, `The Chameleon [RB]`, `Edit Loadout` (`1–4`), `Zipwire` tooltip |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF020 — `KF020_02m10s_wardrobe_smoke_bomb.jpg`
(02:10.00, S07)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Smoke Bomb slot 2 expanded tool row | `Smoke Bomb` slot `2` expanded tool row |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF021 — `KF021_02m15s_wardrobe_insult_fairy.jpg`
(02:15.00, S07)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Insult Fairy (LOCKED) | `Insult Fairy` (`LOCKED`), pink padlock |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF022 — `KF022_02m25s_wardrobe_vistara_diamond.jpg`
(02:25.00, S07)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Vistara Diamond (The Vistara Diam... | `Vistara Diamond` (`The Vistara Diamond cannot be swapped out`) |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF023 — `KF023_02m35s_wardrobe_head_eyepatch.jpg`
(02:35.00, S07)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Head cosmetics grid | `Head` cosmetics grid, `Eyepatch` (`LOCKED`) |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF024 — `KF024_02m45s_wardrobe_calling_card.jpg`
(02:45.00, S07)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Calling Card grid | `Calling Card` grid, `Magic Calling Card` (`LOCKED`) |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF025 — `KF025_02m55s_settings_general.jpg`
(02:55.00, S08)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | [LB] GENERAL VIDEO AUDIO CONTROLS... | `[LB] GENERAL VIDEO AUDIO CONTROLS [RB]`, `English`, `Sprint Toggle`, `BACK [B]` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF026 — `KF026_03m00s_settings_video.jpg`
(03:00.00, S08)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | VIDEO: Windowed | `VIDEO`: `Windowed`, `1920 x 1440`, `FPS Limit Unlimited`, `Field of View 86`, `Custom`, `Low`/`Medium` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF027 — `KF027_03m10s_settings_audio.jpg`
(03:10.00, S08)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | AUDIO: Master Volume 14 | `AUDIO`: `Master Volume 14`, `Music Volume 4`, `SFX Volume 100`, `Dialogue Volume 100` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF028 — `KF028_03m18s_den_pause_menu.jpg`
(03:18.00, S08)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI1` | HUD/UI | RESUME / SETTINGS / RETURN TO MAI... | `RESUME / SETTINGS / RETURN TO MAIN MENU / QUIT TO DESKTOP` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF029 — `KF029_03m20s_map_confirm_modal.jpg`
(03:20.00, S09)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Join Mission with these settings?... | `Join Mission with these settings? / Difficulty: Novice / Mode: Solo`, `[A] PREPARE FOR MISSION`, `[B] CANCEL` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF030 — `KF030_03m25s_mission_prep_vault_heist.jpg`
(03:25.00, S10)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Vault Heist Prep | CONSTABLES' GUILDHALL — Vault Heist, Time Limit: 120 minutes, Contract Inactive |
| `2` | `V5` | Visual | 3D Spider Rooftop | 3D Spider avatar (Johnny Cipher) on slate rooftop under full moon |

### KF031 — `KF031_03m30s_mission_prep_countdown.jpg`
(03:30.00, S10)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | MISSION STARTING IN 5... | `MISSION STARTING IN 5...`, `READY`, `[X] UNREADY`, `[B] BACK` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF032 — `KF032_03m35s_loading2.jpg`
(03:35.00, S11)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | LOADING... | `LOADING...`, Kilcairn skyline + dirigibles + moon |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF033 — `KF033_03m40s_briefing_warburg_effigy.jpg`
(03:40.00, S12)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Warburg Effigy Briefing | Parchment letter: Warburg Effigy, 120 minutes, magic door 20 minutes, [A] CONTINUE |
| `2` | `V7` | Visual | Blurred Alley Backdrop | Out-of-focus alley/safe-room backdrop behind briefing sheet |

### KF034 — `KF034_03m50s_saferoom_exit_alley.jpg`
(03:50.00, S13)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G2` | Gameplay | Safe-room portal wall outline in... | Safe-room portal wall outline in alley |
| `2` | `UI3` | HUD/UI | 1P Viewmodel & Gem | 1P tool viewmodel and bottom-center Light Gem |

### KF035 — `KF035_03m55s_saferoom_house_icon.jpg`
(03:55.00, S13)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | (£) 0 | `(£) 0`, `Mission: Steal Warburg Effigy`, green house icon, `[1][2][4]`, `[MAP] [RB] [HOLD] PING MENU` |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF036 — `KF036_04m15s_guildhall_gate_approach.jpg`
(04:15.00, S13)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | CONSTABLES' GUILDHALL wrought-iro... | `CONSTABLES' GUILDHALL` wrought-iron gate arch & steps |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF037 — `KF037_04m20s_map_first_floor.jpg`
(04:20.00, S14)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Map Overlay (119:27) | CONSTABLES' GUILDHALL FIRST FLOOR parchment map with 119:27 mission clock |

### KF038 — `KF038_04m25s_map_basement.jpg`
(04:25.00, S14)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | BASEMENT | `BASEMENT`, `119:23`, `???` vault room marker |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF039 — `KF039_04m30s_map_clues.jpg`
(04:30.00, S14)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | CLUES | `CLUES`, `119:19`, `Main Objective: Steal the Warburg Effigy` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF040 — `KF040_04m55s_ping_menu_wheel.jpg`
(04:55.00, S14)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Radial Ping Menu (ALERT | Radial Ping Menu (`ALERT`, `[B] CANCEL`) |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF041 — `KF041_05m00s_smoke_bomb_equip.jpg`
(05:00.00, S15)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Smoke Bomb [2] held in 1P hand (T... | Smoke Bomb `[2]` held in 1P hand (`THROW [RT]`) |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF042 — `KF042_05m15s_smoke_plume_guard.jpg`
(05:15.00, S15)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Guard inside opaque Smoke Bomb plume | Guard inside opaque Smoke Bomb plume |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF043 — `KF043_05m20s_guard_takedown_prompt.jpg`
(05:20.00, S15)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | [X] [HOLD] TAKEDOWN on constable... | `[X] [HOLD] TAKEDOWN` on constable (`Guildhall Key` acquired) |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF044 — `KF044_05m30s_macleod_sign_street.jpg`
(05:30.00, S16)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Vertical gold MACLEOD sign | Vertical gold `MACLEOD` sign, `Guildhall Key` in HUD |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF045 — `KF045_05m40s_vintage_truck_interact.jpg`
(05:40.00, S16)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G2` | Gameplay | Vintage truck [X] INTERACT | Vintage truck `[X] INTERACT`, Zipwire equipped |
| `2` | `UI3` | HUD/UI | 1P Viewmodel & Gem | 1P tool viewmodel and bottom-center Light Gem |

### KF046 — `KF046_06m05s_macneish_street_night.jpg`
(06:05.00, S16)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Mac Neish / Jeweller magenta neon... | `Mac Neish / Jeweller` magenta neon on street |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF047 — `KF047_06m50s_guard_takedown_already_key.jpg`
(06:50.00, S16)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | [X] [HOLD] TAKEDOWN | `[X] [HOLD] TAKEDOWN`, `Already Have Key` |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF048 — `KF048_07m20s_guildhall_courtyard_steps.jpg`
(07:20.00, S17)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Courtyard steps & wrought-iron fence | Courtyard steps & wrought-iron fence |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF049 — `KF049_07m40s_zipwire_gate_pillar.jpg`
(07:40.00, S17)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G2` | Gameplay | Zipwire aimed at MACLEOD / gate p... | Zipwire aimed at `MACLEOD` / gate pillar |
| `2` | `UI3` | HUD/UI | 1P Viewmodel & Gem | 1P tool viewmodel and bottom-center Light Gem |

### KF050 — `KF050_08m05s_turret_bot_white_beam.jpg`
(08:05.00, S17)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Turret Bot (White Beam) | Tripod turret bot sweeping courtyard with warm-white searchlight cone |

### KF051 — `KF051_08m10s_turret_bot_red_alert.jpg`
(08:10.00, S17)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Turret Bot (Red Alert) | Turret bot switched to crimson alert beam after spotting player |

### KF052 — `KF052_08m40s_guard_alert_confrontation.jpg`
(08:40.00, S17)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Alerted guard (crimson exclamatio... | Alerted guard (crimson exclamation/pipes) confronting player |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF053 — `KF053_08m45s_death1_ko_lightning.jpg`
(08:45.00, S18)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Electric KO Arc VFX | Cyan electric arc VFX on player knockout |
| `2` | `UI5` | HUD/UI | Respawn Timer (0:04) | Time Until Respawn: 0:04 countdown |

### KF054 — `KF054_08m47s_death1_respawn_timer.jpg`
(08:47.00, S18)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Johnny Cipher was knocked out by... | `Johnny Cipher was knocked out by the guards`, `Time Until Respawn: 0:02` |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF055 — `KF055_08m51s_death1_hold_respawn.jpg`
(08:51.00, S18)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | [X] [HOLD] RESPAWN | `[X] [HOLD] RESPAWN`, glowing magenta portal rectangle |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF056 — `KF056_08m55s_death1_respawned.jpg`
(08:55.00, S18)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI5` | HUD/UI | Respawned & Skull Counter | Johnny Cipher has respawned toast + skull death counter beside compass |

### KF057 — `KF057_09m30s_vistara_diamond_gate.jpg`
(09:30.00, S19)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Vistara Diamond [4] held at wroug... | `Vistara Diamond` `[4]` held at wrought-iron gate |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF058 — `KF058_09m40s_griffin_courtyard.jpg`
(09:40.00, S19)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Twin stone griffin statues flanki... | Twin stone griffin statues flanking Guildhall stairs |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF059 — `KF059_10m05s_kelvin_crane_skyline.jpg`
(10:05.00, S19)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | KELVIN illuminated sign & steel c... | `KELVIN` illuminated sign & steel crane |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF060 — `KF060_10m40s_rooftop_purple_spotlight.jpg`
(10:40.00, S20)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G2` | Gameplay | Purple rooftop spotlight cone | Purple rooftop spotlight cone |
| `2` | `UI3` | HUD/UI | 1P Viewmodel & Gem | 1P tool viewmodel and bottom-center Light Gem |

### KF061 — `KF061_10m55s_turret_rooftop_close.jpg`
(10:55.00, S20)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Turret bot close-up beside crane... | Turret bot close-up beside crane lattice |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF062 — `KF062_11m10s_tank_yard_truck.jpg`
(11:10.00, S20)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Industrial tank yard | Industrial tank yard, truck, barrels, wet cobbles |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF063 — `KF063_11m45s_window_entry_interior.jpg`
(11:45.00, S20)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G2` | Gameplay | Interior window entry into Guildhall | Interior window entry into Guildhall |
| `2` | `UI3` | HUD/UI | 1P Viewmodel & Gem | 1P tool viewmodel and bottom-center Light Gem |

### KF064 — `KF064_12m05s_billiard_room.jpg`
(12:05.00, S21)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Billiard room table | Billiard room table, chandeliers, armchairs |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF065 — `KF065_12m25s_guard_baton_melee.jpg`
(12:25.00, S21)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Guard glowing blue baton melee st... | Guard glowing blue baton melee strike, top-left Health Bar visible |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF066 — `KF066_12m35s_zipwire_glow.jpg`
(12:35.00, S21)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Blue/purple glowing Zipwire viewm... | Blue/purple glowing Zipwire viewmodel hit/charge effect |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF067 — `KF067_13m08s_death2_ko_timer.jpg`
(13:08.00, S22)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Johnny Cipher was knocked out by... | `Johnny Cipher was knocked out by the guards`, `Time Until Respawn: 0:03`, green house |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF068 — `KF068_13m15s_death2_saferoom_enemy_wait.jpg`
(13:15.00, S22)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI5` | HUD/UI | Safe-Room Enemy Block | An enemy exists within the safe room, wait for them to disperse |
| `2` | `G4` | Gameplay | Green Guard Silhouette | Green translucent guard silhouette patrolling inside safe room |

### KF069 — `KF069_13m22s_death2_green_guard_saferoom.jpg`
(13:22.00, S22)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Green translucent guard silhouett... | Green translucent guard silhouette inside safe room |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF070 — `KF070_13m30s_death2_respawn_house.jpg`
(13:30.00, S22)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Johnny Cipher has respawned | `Johnny Cipher has respawned`, green house icon |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF071 — `KF071_14m15s_purple_ward_approach.jpg`
(14:15.00, S23)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Purple crystalline arcane ward ba... | Purple crystalline arcane ward barrier across foyer |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF072 — `KF072_14m25s_green_vines_ward.jpg`
(14:25.00, S23)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Green glowing thorny arcane vines... | Green glowing thorny arcane vines beside purple ward |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF073 — `KF073_14m39s_death3_ward_ko.jpg`
(14:39.00, S24)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Time Until Respawn: 0:03 | `Time Until Respawn: 0:03`, KO by foyer ward |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF074 — `KF074_15m45s_foyer_purple_lights.jpg`
(15:45.00, S25)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Foyer upper gallery under purple... | Foyer upper gallery under purple spotlights |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF075 — `KF075_15m55s_first_loot_45.jpg`
(15:55.00, S25)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | (£) 45 first loot pickup in desk/... | `(£) 45` first loot pickup in desk/library |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF076 — `KF076_16m10s_green_vines_red_alarm.jpg`
(16:10.00, S25)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Green thorny vines + red alarm wa... | Green thorny vines + red alarm wash in gallery |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF077 — `KF077_16m35s_clue_barnaby_note.jpg`
(16:35.00, S25)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Clue note: Worthington - That hor... | Clue note: `Worthington - That horse painting in the director's office isn't what it looks like. - Barnaby` |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF078 — `KF078_17m45s_display_case_owl_statue.jpg`
(17:45.00, S26)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Glass display case containing gol... | Glass display case containing golden Owl Statue (`[X] OPEN` / `[X] [HOLD] LOCK`) |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF079 — `KF079_17m55s_owl_statue_taken_420.jpg`
(17:55.00, S26)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Johnny Cipher took the Owl Statue! | `Johnny Cipher took the Owl Statue!`, `(£) 420` |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF080 — `KF080_18m15s_vistara_red_guard_files.jpg`
(18:15.00, S26)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Vistara Diamond RED guard silhoue... | `Vistara Diamond` RED guard silhouette behind filing cabinets |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF081 — `KF081_19m15s_rolltop_desk_loot_745.jpg`
(19:15.00, S26)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Rolltop desk loot | Rolltop desk loot, `(£) 745` |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF082 — `KF082_20m05s_requires_vault_key.jpg`
(20:05.00, S27)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI2` | HUD/UI | Requires Vault Key | Requires Vault Key to Unlock prompt at vault-locked door |

### KF083 — `KF083_21m10s_stash_deposit_790.jpg`
(21:10.00, S28)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Loot Stash Deposit | Golden stash deposit VFX; 790 worth of loot added to the stash (now 790) |

### KF084 — `KF084_21m25s_death4_ward_ko_zero.jpg`
(21:25.00, S29)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Foyer ward KO | Foyer ward KO, `(£) 0` carried (`£790` preserved in stash) |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF085 — `KF085_22m00s_clue_chambers_vault.jpg`
(22:00.00, S30)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Clue note: Please relocate all no... | Clue note: `Please relocate all notable valuables to the Chambers Vault. Nothing else has the right level of shielding. - Commissioner's Office` |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF086 — `KF086_23m50s_chambers_vault_door.jpg`
(23:50.00, S31)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Giant circular steel Chambers Vau... | Giant circular steel Chambers Vault door |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF087 — `KF087_24m55s_foyer_purple_spotlight.jpg`
(24:55.00, S31)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V1` | Visual | Purple spotlight cone on checkere... | Purple spotlight cone on checkered foyer floor, `(£) 515` |
| `2` | `UI3` | HUD/UI | HUD & Light Gem | Persistent HUD state, loot counter, and bottom-center Light Gem |

### KF088 — `KF088_26m20s_crypt_chest_loot.jpg`
(26:20.00, S32)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Open wooden chest in crypt ((£) 740 | Open wooden chest in crypt (`(£) 740`, `Hippo Statue`) |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF089 — `KF089_27m15s_crypt_purple_mist_diamond.jpg`
(27:15.00, S33)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Crypt purple mist | Crypt purple mist, `Vistara Diamond` RED guard silhouette, `(£) 885` |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF090 — `KF090_28m00s_crypt_tripwire_beams.jpg`
(28:00.00, S33)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G5` | Gameplay | Crypt Tripwire Beams | Diagonal crisscrossing white tripwire beams and red floor pressure plates |
| `2` | `G3` | Gameplay | Vistara Diamond Scan | Vistara Diamond [4] held in right hand revealing red guard silhouette |

### KF091 — `KF091_28m45s_carry_drop_lt_bottle.jpg`
(28:45.00, S33)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Carry / Drop ([LT] DROP) | Carrying green glass bottle with bottom-right [LT] DROP prompt |

### KF092 — `KF092_29m55s_map_first_floor_93m.jpg`
(29:55.00, S34)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | MAP: CONSTABLES' GUILDHALL | `MAP`: `CONSTABLES' GUILDHALL`, `FIRST FLOOR`, `93:53`, `(£) 1,355` |
| `2` | `UI3` | HUD/UI | Xbox Controls & Account | Johnny Cipher (Level 4) card and controller button prompts |

### KF093 — `KF093_30m35s_foyer_purple_splat_vfx.jpg`
(30:35.00, S34)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Purple arcane puddle/splat VFX on... | Purple arcane puddle/splat VFX on checkered foyer floor |
| `2` | `UI3` | HUD/UI | Mission HUD & Loot | Top-left loot tally and Steal Warburg Effigy objective |

### KF094 — `KF094_31m50s_parlor_guard_vault_key.jpg`
(31:50.00, S34)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI3` | HUD/UI | Guildhall + Vault Keys | Both Guildhall Key and Vault Key displayed in bottom-left HUD |

### KF095 — `KF095_32m50s_vault_door_unlock.jpg`
(32:50.00, S35)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | [X] OPEN at Chambers Vault door w... | `[X] OPEN` at Chambers Vault door with `Vault Key` |
| `2` | `UI3` | HUD/UI | Loot Tally & Keys | Top-left loot counter and bottom-left key inventory |

### KF096 — `KF096_32m55s_vault_opened_beam.jpg`
(32:55.00, S35)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Chambers Vault Opened | You opened the vault! toast with glowing purple vault spotlight beam |

### KF097 — `KF097_33m55s_warburg_effigy_pedestal.jpg`
(33:55.00, S36)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Warburg Effigy Pedestal | Glowing golden Warburg Effigy bust on vault pedestal (£2,355 carried) |

### KF098 — `KF098_34m00s_warburg_taken_2nd_floor_exit.jpg`
(34:00.00, S36)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI5` | HUD/UI | 2ND FLOOR EXIT 19:57 | Quest objective is complete! (for now), £4,855 carried, red 2ND FLOOR EXIT 19:57 timer |

### KF099 — `KF099_35m13s_death5_ko_impact.jpg`
(35:13.00, S37)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G4` | Gameplay | Guard melee KO flash (white/blue... | Guard melee KO flash (white/blue freeze) |
| `2` | `UI3` | HUD/UI | Stealth Light Gem | Bottom-center Light Gem exposure & noise-arc state |

### KF100 — `KF100_35m20s_death5_loot_dropped.jpg`
(35:20.00, S37)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI5` | HUD/UI | Loot Dropped on KO | Johnny Cipher dropped Hippo Statue / Chalice; Quest objective is no longer complete. |

### KF101 — `KF101_36m00s_loot_recovery_silver_vase.jpg`
(36:00.00, S38)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Dropped Loot Recovery | Recovering dropped Silver Vase, Chalice, and Warburg Effigy from crypt table |

### KF102 — `KF102_36m58s_escape_portal_entry.jpg`
(36:58.00, S38)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G2` | Gameplay | 2ND FLOOR EXIT Portal | Entering glowing magenta/purple 2ND FLOOR EXIT escape portal (16:58) |

### KF103 — `KF103_37m04s_spectate_transition.jpg`
(37:04.00, S39)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | Spectate Transition | VIEW THE NEXT/PREVIOUS PLAYER + 2,845 Johnny Cipher during escape transition |

### KF104 — `KF104_37m16s_mission_success_haul_4635.jpg`
(37:16.00, S39)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | MISSION SUCCESS! Haul | Warburg Effigy +£1,000, Cash in Hand £2,845, Stashed Cash £790, Total Haul £4,635, Assets £25,910 |

### KF105 — `KF105_37m26s_mission_success_xp_244.jpg`
(37:26.00, S39)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI4` | HUD/UI | XP BREAKDOWN Screen | Level 4 (244/500), Getaway 100, Mission 20, Major Loot 12, Minor Loot 18 |

### KF106 — `KF106_37m29s_den_return.jpg`
(37:29.00, S40)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Thieves' Den Return | Direct return to moonlit Thieves' Den attic after XP screen |

### KF107 — `KF107_37m34s_pause_menu_148559.jpg`
(37:34.00, S40)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI1` | HUD/UI | Pause Menu & Build ID | RESUME / SETTINGS / RETURN TO MAIN MENU / QUIT TO DESKTOP; footer 1.5.148559 |

### KF108 — `KF108_17m43s_lockpick_keyhole_2tumbler.jpg`
(17:43.00, S26)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `G1` | Gameplay | Lockpick Keyhole (2 Tumblers) | Circular keyhole minigame with 2 gold tumblers; PRESS [X] TO CRACK / PRESS [B] TO CANCEL |

### KF109 — `KF109_26m16s_chest_pick_lock_level1.jpg`
(26:16.00, S32)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `UI2` | HUD/UI | [X] PICK LOCK (Level 1) | Crypt chest showing [X] PICK LOCK and LOCK LEVEL 1 prompt |

### KF110 — `KF110_30m37s_goo_pipe_splat_foyer.jpg`
(30:37.00, S34)

| # | Code | Category | Label | Observed Detail |
|---|---|---|---|---|
| `1` | `V6` | Visual | Goo Pipe Purple Splat | Purple goo blobs erupting from ceiling/wall goo pipe across checkered foyer floor |
