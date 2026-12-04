# Canonical Keyframe Index & Continuous Timeline — `clip_20261203_steam_full` (official Steam build, full mission, 2026-12-03)

Ground-truth ingest of the official Steam build full-mission capture
`STEAM Full Mission 2026-12-03 18-33-13.mp4`. Visual-only: every claim below
is seen in a frame; audio streams are out of scope for this ingest and are not
analyzed (capture-machine audio is background music, ignored).

> **Provenance note:** `Johnny Cipher` is the capture machine's Steam account
> persona, not shipped game copy. The HUD player card shows it top-right with
> level `4`. The capture is an OBS window recording (`OBS Studio 32.2.2`): frames
> carry OS window chrome (`y=0..69`, `TAT` title bar) and an FPS counter. Clean
> keyframes crop the 70 px title bar (`crop=3840:2090:0:70`) and scale without
> distortion (`scale=1920:1045,pad=1920:1080:0:17:black`). Mission played on an
> Xbox controller throughout (`A`/`B`/`X`/`Y`, `LB`/`RB`, `LT`/`RT` prompts).
> The video wins over any doc.

---

## 1. Clip Metadata Header (`ffprobe` Verified, Video Stream Only)

| Property | Verified Value |
|---|---|
| **Source File** | `$HOME/Videos/gameplay 12-3-2026/STEAM Full Mission 2026-12-03 18-33-13.mp4` |
| **Build** | Official Steam build `1.5.148559` (verified in Pause Menu footer, `KF107`) |
| **Container / Format** | `mov,mp4,m4a,3gp,3g2,mj2` (`major_brand: iso4`, `encoder: OBS Studio (32.2.2)`) |
| **Format Duration** | `2255.750000 s` (`37:35.75`, `start_time: 0.000000`) |
| **File Size** | `2,673,535,041` bytes (`2.49 GiB` / `2.67 GB`) |
| **Overall Bitrate** | `9,481,671` bps (`9.48 Mbps`) |
| **Video Stream (`#0`)** | `h264` (`High`, `avc1`, level `52`, `avc1.640034`), `3840x2160` (`16:9`, SAR `1:1`, DAR `16:9`) |
| **Video Frame Rate & Frames** | `r_frame_rate: 60/1` (`60.000 fps`), `avg_frame_rate: 60/1`, `nb_frames: 135,345`, `bit_rate: 9,276,755` bps (`8`-bit progressive) |
| **Video Colorimetry** | `pix_fmt: yuv420p`, `color_range: tv`, `color_space: bt709`, `color_transfer: bt709`, `color_primaries: bt709`, `chroma_location: left` |
| **Audio Stream (`#1`)** | `aac` (`simple_aac_recording0`) — out of scope (capture-machine background music, ignored); no audio rows in this ingest |
| **Clean Keyframe Set** | `110` `1920x1080` JPEGs under `docs/reference/clip_20261203_steam_full/clean/`, total `8,520,552` bytes (`8.13 MiB`), extracted via `tools/extract_kf.sh` |
| **Mission** | Full playthrough: Main menu → Den hub (`Mustache` purchase `£5,000`) → `Vault Heist` (`Steal Warburg Effigy`, `CONSTABLES' GUILDHALL`, `Novice`, `Solo`, `120 min`) → `MISSION SUCCESS!` (`£4,635` haul, `£25,910` assets, `+150 XP`) → Den return → Pause |

---

## 2. Complete Continuous Segment Table (`00:00.00–37:35.75`)

Every segment below is strictly contiguous (`Seg[n].End == Seg[n+1].Start`) across `2255.75 s` (`00:00.00–37:35.75`) with zero gaps or overlaps. See `SEGMENTS.md` for phase rationale and structural notes.

| SegID | Start | End | Duration | Scene/UI State | Visual Summary | Linked Keyframes |
|---|---|---|---|---|---|---|
| **S01** | `00:00.00` | `00:03.50` | `3.50 s` | **Main Menu** | Rainy street, `Mac Neish / Jeweller` neon flicker off→on, `THICK AS THIEVES`, `PLAY / SETTINGS / CREDITS / QUIT`, `[A] PLAY`. | `KF001`, `KF002` |
| **S02** | `00:03.50` | `00:04.80` | `1.30 s` | **Loading Screen 1** | Illustrated Kilcairn skyline, twin searchlight dirigibles, full moon, spinner + `LOADING...`, gold emblem. | `KF003` |
| **S03** | `00:04.80` | `00:23.00` | `18.20 s` | **Den Hub Entry & Props** | Moonshaft attic, `Johnny Cipher` (`4`) + compass, gramophone `[X] CHANGE DECORATION`, candelabra, trunk chalice. | `KF004`–`KF006` |
| **S04** | `00:23.00` | `00:57.00` | `34.00 s` | **Map Table & Co-op Modal** | `CONSTABLES' GUILDHALL`, `[X] FIND PUBLIC CO-OP` (`NO PUBLIC GAMES FOUND`), banker's lamp toggle, `[X] ENTER MATCH`. | `KF007`–`KF010` |
| **S05** | `00:57.00` | `01:38.00` | `41.00 s` | **Ledger (`JOURNAL` & `BLACK MARKET`)** | Contracts #1–#3, `YOUR TOTAL ASSETS: £26,275`, browses `Insult Fairy` / `Master Thief Difficulty`, buys `Mustache` (`£5,000`). | `KF011`–`KF015` |
| **S06** | `01:38.00` | `01:58.00` | `20.00 s` | **Telescope** | `[X] PONDER` → rooftop silhouettes, full moon, giant rotating golden cheese wedge + chunks, `[X] EXIT`. | `KF016`, `KF017` |
| **S07** | `01:58.00` | `02:49.00` | `51.00 s` | **Wardrobe UI** | `The Spider`/`The Chameleon`, Loadout slots `1–4` (`Zipwire`, `Smoke Bomb`, `Insult Fairy`, `Vistara Diamond`), `Head`/`Body`/`Calling Card`. | `KF018`–`KF024` |
| **S08** | `02:49.00` | `03:19.00` | `30.00 s` | **Pause & Settings UI** | `GENERAL`, `VIDEO` (`Windowed`, `1920x1440`, `FOV 86`, `Custom`), `AUDIO` (`Master 14`, `Music 4`, `SFX 100`, `Dialogue 100`), Den pause modal. | `KF025`–`KF028` |
| **S09** | `03:19.00` | `03:22.00` | `3.00 s` | **Map Confirmation Modal** | `Join Mission with these settings? / Difficulty: Novice / Mode: Solo` + `[A] PREPARE FOR MISSION` / `[B] CANCEL` + loading flash. | `KF029` |
| **S10** | `03:22.00` | `03:34.50` | `12.50 s` | **Mission Preparation** | `CONSTABLES' GUILDHALL`, `Vault Heist`, `Time Limit: 120 minutes`, `Contract Inactive`, `[X] READY` + `MISSION STARTING IN 6...1...`. | `KF030`, `KF031` |
| **S11** | `03:34.50` | `03:39.50` | `5.00 s` | **Loading Screen 2** | Kilcairn skyline illustration + spinner + `LOADING...`. | `KF032` |
| **S12** | `03:39.50` | `03:47.50` | `8.00 s` | **Briefing Letter** | Parchment over blurred alley: `Steal the magical artifact known as the Warburg Effigy... 120 minutes... 20 minutes once summoned`, `[A] CONTINUE`. | `KF033` |
| **S13** | `03:47.50` | `04:18.00` | `30.50 s` | **Safe-Room Spawn & Gate Approach** | Spawns in alley/safe-room (`£0`, `Mission: Steal Warburg Effigy`), green house icon, climbs to `CONSTABLES' GUILDHALL` gate. | `KF034`–`KF036` |
| **S14** | `04:18.00` | `04:58.00` | `40.00 s` | **Map, Clues & Ping Wheel** | `CONSTABLES' GUILDHALL` (`119:27`), `BASEMENT` (`119:23`), `CLUES` (`Steal the Warburg Effigy`, `119:19`), `[RB] [HOLD] PING MENU` wheel. | `KF037`–`KF040` |
| **S15** | `04:58.00` | `05:30.00` | `32.00 s` | **Smoke Bomb & First Key** | Throws Smoke Bomb `[2]`, pickpockets/takedowns guard (`Guildhall Key` acquired). | `KF041`–`KF043` |
| **S16** | `05:30.00` | `07:05.00` | `95.00 s` | **Streets, Truck & 2nd Guard** | `MACLEOD` vertical sign, vintage truck `[X] INTERACT`, `Mac Neish Jeweller` street, second guard takedown (`Already Have Key`). | `KF044`–`KF047` |
| **S17** | `07:05.00` | `08:44.00` | `99.00 s` | **Courtyard, Turret & Guard** | Courtyard steps, Zipwire gate pillar, turret bot (`white` → `red` alert beam), guard confrontation. | `KF048`–`KF052` |
| **S18** | `08:44.00` | `08:57.00` | `13.00 s` | **Death 1 & Respawn** | Electric KO (`Johnny Cipher was knocked out by the guards`), `Time Until Respawn: 0:04..0:00`, `[X] [HOLD] RESPAWN`, `Johnny Cipher has respawned`, skull icon. | `KF053`–`KF056` |
| **S19** | `08:57.00` | `10:25.00` | `88.00 s` | **2nd Approach & `KELVIN` Crane** | `Vistara Diamond` at gate, griffin courtyard, archway, `KELVIN` crane & purple rooftop spotlight. | `KF057`–`KF060` |
| **S20** | `10:25.00` | `11:50.00` | `85.00 s` | **Rooftops, Turret & Window Entry** | Purple spotlight roof, turret bot close-up, tank yard truck, window interior entry. | `KF061`–`KF063` |
| **S21** | `11:50.00` | `13:07.00` | `77.00 s` | **Billiard Room & Corridor** | Billiard room, guard baton melee (health bar appears), glowing Zipwire, safe-room corridor ascent. | `KF064`–`KF066` |
| **S22** | `13:07.00` | `13:30.00` | `23.00 s` | **Death 2 & Safe-Room Disperse** | KO timer → `[X] [HOLD] RESPAWN` blocked by `An enemy exists within the safe room, wait for them to disperse` (green translucent guard silhouette) → respawn. | `KF067`–`KF070` |
| **S23** | `13:30.00` | `14:38.00` | `68.00 s` | **Foyer & Purple Arcane Ward** | Foyer overlook, purple crystalline arcane ward & green thorny vines. | `KF071`, `KF072` |
| **S24** | `14:38.00` | `14:48.00` | `10.00 s` | **Death 3 & Respawn** | Foyer ward KO → `Time Until Respawn: 0:04..0:00` → `Johnny Cipher has respawned`. | `KF073` |
| **S25** | `14:48.00` | `16:40.00` | `112.00 s` | **First Loot, Vines & Barnaby Clue** | Foyer purple lights, first loot (`£45`), green vines + red alarm, Barnaby clue note (`Worthington...`). | `KF074`–`KF077` |
| **S26** | `16:40.00` | `19:30.00` | `170.00 s` | **Display Case, `Vistara` & Desk** | Library display case `Owl Statue` (`£45 → £420`), `Vistara Diamond` RED guard silhouettes, filing corridor, rolltop desk (`£745`). | `KF078`–`KF081` |
| **S27** | `19:30.00` | `21:05.00` | `95.00 s` | **Vault Key Gate & Checkered Hall** | `Requires Vault Key to Unlock`, guard takedown, checkered hall loot (`£745 → £790`), bathroom. | `KF082` |
| **S28** | `21:05.00` | `21:21.00` | `16.00 s` | **Loot Stash Deposit** | Golden stash deposit (`790 worth of loot added to the stash (now 790)`), carried loot `£790 → £0`. | `KF083` |
| **S29** | `21:21.00` | `21:34.00` | `13.00 s` | **Death 4 & Respawn** | Foyer ward KO → `Johnny Cipher has respawned` (`£0` carried, `£790` preserved in stash). | `KF084` |
| **S30** | `21:34.00` | `23:35.00` | `121.00 s` | **2nd Run & Commissioner Clue** | Commissioner clue (`Chambers Vault`), gallery, basement descent, smoke bomb. | `KF085` |
| **S31** | `23:35.00` | `25:55.00` | `140.00 s` | **Vault Door & Cellar Loot** | Chambers Vault exterior door, storage/cellar loot (`£0 → £515`), purple spotlight foyer, parlor smoke bomb. | `KF086`, `KF087` |
| **S32** | `25:55.00` | `27:10.00` | `75.00 s` | **Crypt Chest & `Hippo Statue`** | Crypt descent, chest `Hippo Statue` (`£515 → £740 → £885`), blue mist, locked crypt gate. | `KF088` |
| **S33** | `27:10.00` | `29:50.00` | `160.00 s` | **Crypt Tripwires & Carry/Drop** | Crypt purple mist, horizontal tripwire beams, `Vistara` RED guards, `[LT] DROP` green bottle, `Cat Statue` (`£885 → £1,355`). | `KF089`–`KF091` |
| **S34** | `29:50.00` | `32:10.00` | `140.00 s` | **Map, Purple Puddle & `Vault Key`** | `MAP` (`First Floor` `93:53`), foyer purple arcane puddle VFX, parlor guard pickpocket/takedown (`Vault Key` acquired!). | `KF092`–`KF094` |
| **S35** | `32:10.00` | `33:55.00` | `105.00 s` | **Vault Door Unlock & Loot** | Unlocks Chambers Vault (`You opened the vault!`), purple vault beam, alarm & vault loot (`£1,355 → £2,355`). | `KF095`, `KF096` |
| **S36** | `33:55.00` | `35:13.00` | `78.00 s` | **Warburg Effigy & Escape Timer** | Golden Warburg Effigy pedestal, `Johnny Cipher took the Warburg Effigy!` (`£4,855`), `2ND FLOOR EXIT 19:57`, crypt escape. | `KF097`, `KF098` |
| **S37** | `35:13.00` | `35:27.00` | `14.00 s` | **Death 5 & Loot Drop** | Guard KO impact, drops `Hippo Statue`, `Chalice`, `Warburg Effigy` (`Quest objective is no longer complete.`), respawn. | `KF099`, `KF100` |
| **S38** | `35:27.00` | `37:02.50` | `95.50 s` | **Loot Recovery & Escape Portal** | Recovers dropped loot (`£0 → £2,845`, `Warburg Effigy` re-acquired!), ascends stairs, enters `2ND FLOOR EXIT` purple portal (`16:54`). | `KF101`, `KF102` |
| **S39** | `37:02.50` | `37:28.50` | `26.00 s` | **Spectate, Haul & XP Screens** | Spectate (`VIEW THE NEXT/PREVIOUS PLAYER`), Loading, `MISSION SUCCESS!` (`£4,635` Haul / `£25,910` Assets), `XP BREAKDOWN` (`244/500`). | `KF103`–`KF105` |
| **S40** | `37:28.50` | `37:35.75` | `7.25 s` | **Den Return & Pause Menu** | Returns to Thieves' Den (`37:29`), opens Pause menu (`RESUME / SETTINGS / RETURN TO MAIN MENU / QUIT TO DESKTOP`, `1.5.148559`). | `KF106`, `KF107` |

---

## 3. Keyframe Extraction Table (`KF001–KF110`)

All `110` files reside in `docs/reference/clip_20261203_steam_full/clean/`, extracted via `tools/extract_kf.sh` (`crop=3840:2090:0:70,scale=1920:1045,pad=1920:1080:0:17:black`). Total: `8,520,552` bytes (`8.13 MiB`).

| KF_ID | Timestamp | Seg | Filename | Size_B | Verified On-Screen Text & Key Observed Elements |
|---|---|---|---|---|---|
| `KF001` | `00:01.00` | `S01` | `KF001_00m01s_main_menu_neon.jpg` | `73,627` | `THICK AS THIEVES`, `PLAY / SETTINGS / CREDITS / QUIT`; `Mac Neish / Jeweller` neon dim/flickering |
| `KF002` | `00:03.00` | `S01` | `KF002_00m03s_main_menu_play.jpg` | `76,633` | `Mac Neish / Jeweller` neon full-lit, `[A] PLAY` focused |
| `KF003` | `00:04.00` | `S02` | `KF003_00m04s_loading1.jpg` | `77,027` | `LOADING...`, `THICK AS THIEVES`, Kilcairn skyline, twin dirigibles, full moon |
| `KF004` | `00:05.00` | `S03` | `KF004_00m05s_den_entry_moonshaft.jpg` | `50,667` | `Johnny Cipher`, `4`; Den attic volumetric moonshaft, armoire, desk |
| `KF005` | `00:08.00` | `S03` | `KF005_00m08s_den_gramophone.jpg` | `64,345` | `[X] TURN ON` / gramophone horn, candelabra, purple egg, pink gem |
| `KF006` | `00:20.00` | `S03` | `KF006_00m20s_den_trunk_chalice.jpg` | `64,875` | `[X] CHANGE DECORATION`, golden chalice on trunk |
| `KF007` | `00:25.00` | `S04` | `KF007_00m25s_map_table_guildhall.jpg` | `86,348` | `CONSTABLES' GUILDHALL`, `Novice`, `Solo`, `[X] Prepare for Mission`, `KILCAIRN` map |
| `KF008` | `00:30.00` | `S04` | `KF008_00m30s_map_table_find_coop.jpg` | `70,190` | `[X] FIND PUBLIC CO-OP`, marble bust, brass banker's lamp |
| `KF009` | `00:35.00` | `S04` | `KF009_00m35s_map_table_no_public_games.jpg` | `72,956` | `Find Public Co-op`, `NO PUBLIC GAMES FOUND`, `[X] SEARCH`, `[B] CANCEL` |
| `KF010` | `00:45.00` | `S04` | `KF010_00m45s_map_table_enter_match.jpg` | `69,899` | `[X] ENTER MATCH`, `CONSTABLES' GUILDHALL`, `Prepare for Mission` |
| `KF011` | `01:00.00` | `S05` | `KF011_01m00s_den_ledger_prompt.jpg` | `77,447` | `[X] READ LEDGER`, open candlelit ledger book on rolltop desk |
| `KF012` | `01:10.00` | `S05` | `KF012_01m10s_ledger_journal.jpg` | `102,424` | `[LB] JOURNAL`, `BLACK MARKET [RB]`, `Level 4`, `94/500`, `Contract #2` (`Into the Lion's Den`), `Contract #3` (`In the Eye of the Beholder`) |
| `KF013` | `01:15.00` | `S05` | `KF013_01m15s_ledger_black_market_insult.jpg` | `107,011` | `YOUR TOTAL ASSETS: (£) 26,275`, `Insult Fairy` preview, `TOOLS`, `GUILD PERKS`, `SPIDER COSMETICS`, `CHAMELEON COSMETICS` |
| `KF014` | `01:20.00` | `S05` | `KF014_01m20s_ledger_black_market_master.jpg` | `106,333` | `Master Thief Difficulty` preview (`A difficult setting...`), `BACK [B]` |
| `KF015` | `01:35.00` | `S05` | `KF015_01m35s_ledger_buy_mustache_modal.jpg` | `110,975` | `Mustache` (`5,000`, `A mustache look for Spider. Unlocked at Level 3.`) |
| `KF016` | `01:40.00` | `S06` | `KF016_01m40s_den_telescope_prompt.jpg` | `55,551` | Brass tripod telescope by leaded arched window (`[X] PONDER`) |
| `KF017` | `01:45.00` | `S06` | `KF017_01m45s_telescope_cheese_moon.jpg` | `51,580` | `[X] EXIT`, giant rotating golden cheese wedge + chunks, cratered full moon |
| `KF018` | `02:00.00` | `S07` | `KF018_02m00s_den_armoire_loadout.jpg` | `83,604` | `[X] CUSTOMIZE LOADOUT`, illuminated open armoire & mirror |
| `KF019` | `02:05.00` | `S07` | `KF019_02m05s_wardrobe_zipwire.jpg` | `82,193` | `WARDROBE`, `[LB] The Spider`, `The Chameleon [RB]`, `Edit Loadout` (`1–4`), `Zipwire` tooltip |
| `KF020` | `02:10.00` | `S07` | `KF020_02m10s_wardrobe_smoke_bomb.jpg` | `83,039` | `Smoke Bomb` slot `2` expanded tool row |
| `KF021` | `02:15.00` | `S07` | `KF021_02m15s_wardrobe_insult_fairy.jpg` | `80,983` | `Insult Fairy` (`LOCKED`), pink padlock |
| `KF022` | `02:25.00` | `S07` | `KF022_02m25s_wardrobe_vistara_diamond.jpg` | `80,683` | `Vistara Diamond` (`The Vistara Diamond cannot be swapped out`) |
| `KF023` | `02:35.00` | `S07` | `KF023_02m35s_wardrobe_head_eyepatch.jpg` | `85,787` | `Head` cosmetics grid, `Eyepatch` (`LOCKED`) |
| `KF024` | `02:45.00` | `S07` | `KF024_02m45s_wardrobe_calling_card.jpg` | `83,261` | `Calling Card` grid, `Magic Calling Card` (`LOCKED`) |
| `KF025` | `02:55.00` | `S08` | `KF025_02m55s_settings_general.jpg` | `46,343` | `[LB] GENERAL VIDEO AUDIO CONTROLS [RB]`, `English`, `Sprint Toggle`, `BACK [B]` |
| `KF026` | `03:00.00` | `S08` | `KF026_03m00s_settings_video.jpg` | `59,645` | `VIDEO`: `Windowed`, `1920 x 1440`, `FPS Limit Unlimited`, `Field of View 86`, `Custom`, `Low`/`Medium` |
| `KF027` | `03:10.00` | `S08` | `KF027_03m10s_settings_audio.jpg` | `40,121` | `AUDIO`: `Master Volume 14`, `Music Volume 4`, `SFX Volume 100`, `Dialogue Volume 100` |
| `KF028` | `03:18.00` | `S08` | `KF028_03m18s_den_pause_menu.jpg` | `26,574` | `RESUME / SETTINGS / RETURN TO MAIN MENU / QUIT TO DESKTOP` |
| `KF029` | `03:20.00` | `S09` | `KF029_03m20s_map_confirm_modal.jpg` | `59,037` | `Join Mission with these settings? / Difficulty: Novice / Mode: Solo`, `[A] PREPARE FOR MISSION`, `[B] CANCEL` |
| `KF030` | `03:25.00` | `S10` | `KF030_03m25s_mission_prep_vault_heist.jpg` | `102,422` | `MISSION PREPARATION`, `CONSTABLES' GUILDHALL`, `Vault Heist`, `Time Limit: 120 minutes`, `Contract Inactive`, `[X] READY` |
| `KF031` | `03:30.00` | `S10` | `KF031_03m30s_mission_prep_countdown.jpg` | `103,098` | `MISSION STARTING IN 5...`, `READY`, `[X] UNREADY`, `[B] BACK` |
| `KF032` | `03:35.00` | `S11` | `KF032_03m35s_loading2.jpg` | `78,766` | `LOADING...`, Kilcairn skyline + dirigibles + moon |
| `KF033` | `03:40.00` | `S12` | `KF033_03m40s_briefing_warburg_effigy.jpg` | `70,382` | `Esteemed Colleague - Steal the magical artifact known as the Warburg Effigy... 120 minutes... 20 minutes once summoned.`, `[A] CONTINUE` |
| `KF034` | `03:50.00` | `S13` | `KF034_03m50s_saferoom_exit_alley.jpg` | `46,320` | Safe-room portal wall outline in alley |
| `KF035` | `03:55.00` | `S13` | `KF035_03m55s_saferoom_house_icon.jpg` | `67,853` | `(£) 0`, `Mission: Steal Warburg Effigy`, green house icon, `[1][2][4]`, `[MAP] [RB] [HOLD] PING MENU` |
| `KF036` | `04:15.00` | `S13` | `KF036_04m15s_guildhall_gate_approach.jpg` | `97,113` | `CONSTABLES' GUILDHALL` wrought-iron gate arch & steps |
| `KF037` | `04:20.00` | `S14` | `KF037_04m20s_map_first_floor.jpg` | `92,516` | `CONSTABLES' GUILDHALL`, `FIRST FLOOR`, `119:27`, `AUTO`, `FLIP BETWEEN MAP AND CLUES [RB]` |
| `KF038` | `04:25.00` | `S14` | `KF038_04m25s_map_basement.jpg` | `95,983` | `BASEMENT`, `119:23`, `???` vault room marker |
| `KF039` | `04:30.00` | `S14` | `KF039_04m30s_map_clues.jpg` | `72,066` | `CLUES`, `119:19`, `Main Objective: Steal the Warburg Effigy` |
| `KF040` | `04:55.00` | `S14` | `KF040_04m55s_ping_menu_wheel.jpg` | `91,680` | Radial Ping Menu (`ALERT`, `[B] CANCEL`) |
| `KF041` | `05:00.00` | `S15` | `KF041_05m00s_smoke_bomb_equip.jpg` | `84,673` | Smoke Bomb `[2]` held in 1P hand (`THROW [RT]`) |
| `KF042` | `05:15.00` | `S15` | `KF042_05m15s_smoke_plume_guard.jpg` | `62,850` | Guard inside opaque Smoke Bomb plume |
| `KF043` | `05:20.00` | `S15` | `KF043_05m20s_guard_takedown_prompt.jpg` | `40,836` | `[X] [HOLD] TAKEDOWN` on constable (`Guildhall Key` acquired) |
| `KF044` | `05:30.00` | `S16` | `KF044_05m30s_macleod_sign_street.jpg` | `66,466` | Vertical gold `MACLEOD` sign, `Guildhall Key` in HUD |
| `KF045` | `05:40.00` | `S16` | `KF045_05m40s_vintage_truck_interact.jpg` | `80,992` | Vintage truck `[X] INTERACT`, Zipwire equipped |
| `KF046` | `06:05.00` | `S16` | `KF046_06m05s_macneish_street_night.jpg` | `76,472` | `Mac Neish / Jeweller` magenta neon on street |
| `KF047` | `06:50.00` | `S16` | `KF047_06m50s_guard_takedown_already_key.jpg` | `50,829` | `[X] [HOLD] TAKEDOWN`, `Already Have Key` |
| `KF048` | `07:20.00` | `S17` | `KF048_07m20s_guildhall_courtyard_steps.jpg` | `90,348` | Courtyard steps & wrought-iron fence |
| `KF049` | `07:40.00` | `S17` | `KF049_07m40s_zipwire_gate_pillar.jpg` | `84,775` | Zipwire aimed at `MACLEOD` / gate pillar |
| `KF050` | `08:05.00` | `S17` | `KF050_08m05s_turret_bot_white_beam.jpg` | `94,148` | Turret bot with warm-white searchlight cone |
| `KF051` | `08:10.00` | `S17` | `KF051_08m10s_turret_bot_red_alert.jpg` | `91,200` | Turret bot in red alert state, red beam glow |
| `KF052` | `08:40.00` | `S17` | `KF052_08m40s_guard_alert_confrontation.jpg` | `94,957` | Alerted guard (crimson exclamation/pipes) confronting player |
| `KF053` | `08:45.00` | `S18` | `KF053_08m45s_death1_ko_lightning.jpg` | `87,139` | Cyan electric KO arc VFX, red damage vignette, `Time Until Respawn: 0:04` |
| `KF054` | `08:47.00` | `S18` | `KF054_08m47s_death1_respawn_timer.jpg` | `80,224` | `Johnny Cipher was knocked out by the guards`, `Time Until Respawn: 0:02` |
| `KF055` | `08:51.00` | `S18` | `KF055_08m51s_death1_hold_respawn.jpg` | `86,603` | `[X] [HOLD] RESPAWN`, glowing magenta portal rectangle |
| `KF056` | `08:55.00` | `S18` | `KF056_08m55s_death1_respawned.jpg` | `64,897` | `Johnny Cipher has respawned`, skull icon beside compass |
| `KF057` | `09:30.00` | `S19` | `KF057_09m30s_vistara_diamond_gate.jpg` | `88,948` | `Vistara Diamond` `[4]` held at wrought-iron gate |
| `KF058` | `09:40.00` | `S19` | `KF058_09m40s_griffin_courtyard.jpg` | `78,617` | Twin stone griffin statues flanking Guildhall stairs |
| `KF059` | `10:05.00` | `S19` | `KF059_10m05s_kelvin_crane_skyline.jpg` | `75,305` | `KELVIN` illuminated sign & steel crane |
| `KF060` | `10:40.00` | `S20` | `KF060_10m40s_rooftop_purple_spotlight.jpg` | `73,907` | Purple rooftop spotlight cone |
| `KF061` | `10:55.00` | `S20` | `KF061_10m55s_turret_rooftop_close.jpg` | `94,352` | Turret bot close-up beside crane lattice |
| `KF062` | `11:10.00` | `S20` | `KF062_11m10s_tank_yard_truck.jpg` | `86,876` | Industrial tank yard, truck, barrels, wet cobbles |
| `KF063` | `11:45.00` | `S20` | `KF063_11m45s_window_entry_interior.jpg` | `76,348` | Interior window entry into Guildhall |
| `KF064` | `12:05.00` | `S21` | `KF064_12m05s_billiard_room.jpg` | `74,394` | Billiard room table, chandeliers, armchairs |
| `KF065` | `12:25.00` | `S21` | `KF065_12m25s_guard_baton_melee.jpg` | `70,693` | Guard glowing blue baton melee strike, top-left Health Bar visible |
| `KF066` | `12:35.00` | `S21` | `KF066_12m35s_zipwire_glow.jpg` | `71,526` | Blue/purple glowing Zipwire viewmodel hit/charge effect |
| `KF067` | `13:08.00` | `S22` | `KF067_13m08s_death2_ko_timer.jpg` | `51,148` | `Johnny Cipher was knocked out by the guards`, `Time Until Respawn: 0:03`, green house |
| `KF068` | `13:15.00` | `S22` | `KF068_13m15s_death2_saferoom_enemy_wait.jpg` | `35,693` | `[X] [HOLD] RESPAWN`, `An enemy exists within the safe room, wait for them to disperse` |
| `KF069` | `13:22.00` | `S22` | `KF069_13m22s_death2_green_guard_saferoom.jpg` | `56,120` | Green translucent guard silhouette inside safe room |
| `KF070` | `13:30.00` | `S22` | `KF070_13m30s_death2_respawn_house.jpg` | `46,367` | `Johnny Cipher has respawned`, green house icon |
| `KF071` | `14:15.00` | `S23` | `KF071_14m15s_purple_ward_approach.jpg` | `76,568` | Purple crystalline arcane ward barrier across foyer |
| `KF072` | `14:25.00` | `S23` | `KF072_14m25s_green_vines_ward.jpg` | `84,966` | Green glowing thorny arcane vines beside purple ward |
| `KF073` | `14:39.00` | `S24` | `KF073_14m39s_death3_ward_ko.jpg` | `89,375` | `Time Until Respawn: 0:03`, KO by foyer ward |
| `KF074` | `15:45.00` | `S25` | `KF074_15m45s_foyer_purple_lights.jpg` | `72,115` | Foyer upper gallery under purple spotlights |
| `KF075` | `15:55.00` | `S25` | `KF075_15m55s_first_loot_45.jpg` | `64,539` | `(£) 45` first loot pickup in desk/library |
| `KF076` | `16:10.00` | `S25` | `KF076_16m10s_green_vines_red_alarm.jpg` | `79,227` | Green thorny vines + red alarm wash in gallery |
| `KF077` | `16:35.00` | `S25` | `KF077_16m35s_clue_barnaby_note.jpg` | `68,487` | Clue note: `Worthington - That horse painting in the director's office isn't what it looks like. - Barnaby` |
| `KF078` | `17:45.00` | `S26` | `KF078_17m45s_display_case_owl_statue.jpg` | `81,967` | Glass display case containing golden Owl Statue (`[X] OPEN` / `[X] [HOLD] LOCK`) |
| `KF079` | `17:55.00` | `S26` | `KF079_17m55s_owl_statue_taken_420.jpg` | `73,907` | `Johnny Cipher took the Owl Statue!`, `(£) 420` |
| `KF080` | `18:15.00` | `S26` | `KF080_18m15s_vistara_red_guard_files.jpg` | `65,013` | `Vistara Diamond` RED guard silhouette behind filing cabinets |
| `KF081` | `19:15.00` | `S26` | `KF081_19m15s_rolltop_desk_loot_745.jpg` | `87,892` | Rolltop desk loot, `(£) 745` |
| `KF082` | `20:05.00` | `S27` | `KF082_20m05s_requires_vault_key.jpg` | `70,137` | `Requires Vault Key to Unlock` prompt at vault-locked door |
| `KF083` | `21:10.00` | `S28` | `KF083_21m10s_stash_deposit_790.jpg` | `104,043` | Golden stash deposit frame (`790 worth of loot added to the stash (now 790)`) |
| `KF084` | `21:25.00` | `S29` | `KF084_21m25s_death4_ward_ko_zero.jpg` | `76,017` | Foyer ward KO, `(£) 0` carried (`£790` preserved in stash) |
| `KF085` | `22:00.00` | `S30` | `KF085_22m00s_clue_chambers_vault.jpg` | `64,877` | Clue note: `Please relocate all notable valuables to the Chambers Vault. Nothing else has the right level of shielding. - Commissioner's Office` |
| `KF086` | `23:50.00` | `S31` | `KF086_23m50s_chambers_vault_door.jpg` | `81,967` | Giant circular steel Chambers Vault door |
| `KF087` | `24:55.00` | `S31` | `KF087_24m55s_foyer_purple_spotlight.jpg` | `76,471` | Purple spotlight cone on checkered foyer floor, `(£) 515` |
| `KF088` | `26:20.00` | `S32` | `KF088_26m20s_crypt_chest_loot.jpg` | `84,562` | Open wooden chest in crypt (`(£) 740`, `Hippo Statue`) |
| `KF089` | `27:15.00` | `S33` | `KF089_27m15s_crypt_purple_mist_diamond.jpg` | `85,786` | Crypt purple mist, `Vistara Diamond` RED guard silhouette, `(£) 885` |
| `KF090` | `28:00.00` | `S33` | `KF090_28m00s_crypt_tripwire_beams.jpg` | `78,763` | Horizontal white tripwire beams across crypt hall, `(£) 985` |
| `KF091` | `28:45.00` | `S33` | `KF091_28m45s_carry_drop_lt_bottle.jpg` | `73,932` | Carrying green glass bottle (`[LT] DROP` bottom-right), `(£) 1,085` |
| `KF092` | `29:55.00` | `S34` | `KF092_29m55s_map_first_floor_93m.jpg` | `97,114` | `MAP`: `CONSTABLES' GUILDHALL`, `FIRST FLOOR`, `93:53`, `(£) 1,355` |
| `KF093` | `30:35.00` | `S34` | `KF093_30m35s_foyer_purple_splat_vfx.jpg` | `75,038` | Purple arcane puddle/splat VFX on checkered foyer floor |
| `KF094` | `31:50.00` | `S34` | `KF094_31m50s_parlor_guard_vault_key.jpg` | `61,394` | Parlor guard area; `Guildhall Key` + `Vault Key` both visible in bottom-left HUD |
| `KF095` | `32:50.00` | `S35` | `KF095_32m50s_vault_door_unlock.jpg` | `74,361` | `[X] OPEN` at Chambers Vault door with `Vault Key` |
| `KF096` | `32:55.00` | `S35` | `KF096_32m55s_vault_opened_beam.jpg` | `66,574` | `You opened the vault!`, glowing purple vault spotlight beam |
| `KF097` | `33:55.00` | `S36` | `KF097_33m55s_warburg_effigy_pedestal.jpg` | `94,698` | Glowing golden **Warburg Effigy** bust on pedestal (`(£) 2,355`) |
| `KF098` | `34:00.00` | `S36` | `KF098_34m00s_warburg_taken_2nd_floor_exit.jpg` | `74,327` | `Johnny Cipher took the Warburg Effigy!`, `Quest objective is complete! (for now)`, `(£) 4,855`, `2ND FLOOR EXIT 19:57` |
| `KF099` | `35:13.00` | `S37` | `KF099_35m13s_death5_ko_impact.jpg` | `79,680` | Guard melee KO flash (white/blue freeze) |
| `KF100` | `35:20.00` | `S37` | `KF100_35m20s_death5_loot_dropped.jpg` | `46,455` | `Johnny Cipher dropped the Hippo Statue!`, `Chalice`, `Quest objective is no longer complete.`, `18:35` |
| `KF101` | `36:00.00` | `S38` | `KF101_36m00s_loot_recovery_silver_vase.jpg` | `86,326` | Recovering dropped loot on crypt table (`Silver Vase`, `Warburg Effigy`, `Chalice`, `(£) 145`) |
| `KF102` | `36:58.00` | `S38` | `KF102_36m58s_escape_portal_entry.jpg` | `63,412` | Entering glowing magenta/purple `2ND FLOOR EXIT` portal (`16:58`, `(£) 2,845`) |
| `KF103` | `37:04.00` | `S39` | `KF103_37m04s_spectate_transition.jpg` | `15,823` | Black spectate transition (`2,845 Johnny Cipher`, `VIEW THE NEXT/PREVIOUS PLAYER`) |
| `KF104` | `37:16.00` | `S39` | `KF104_37m16s_mission_success_haul_4635.jpg` | `73,205` | `MISSION SUCCESS!`: `You got out with the Warburg Effigy! + £1,000`, `Cash in Hand: £2,845`, `Stashed Cash: £790`, `Total Haul: £4,635`, `Your Total Assets: £25,910` |
| `KF105` | `37:26.00` | `S39` | `KF105_37m26s_mission_success_xp_244.jpg` | `76,493` | `XP BREAKDOWN`: `Level 4`, `244/500`, `Getaway Successful 100`, `Mission Successful 20`, `Major Loot 12`, `Minor Loot 18`, `Matchmaking Bonus 0` |
| `KF106` | `37:29.00` | `S40` | `KF106_37m29s_den_return.jpg` | `61,392` | Return to Thieves' Den moonshaft attic (`Johnny Cipher`, `4`) |
| `KF107` | `37:34.00` | `S40` | `KF107_37m34s_pause_menu_148559.jpg` | `31,599` | Pause menu: `RESUME / SETTINGS / RETURN TO MAIN MENU / QUIT TO DESKTOP`, footer `1.5.148559` |
| `KF108` | `17:43.00` | `S26` | `KF108_17m43s_lockpick_keyhole_2tumbler.jpg` | `31,344` | Circular keyhole lockpick minigame (2 gold tumblers, `PRESS [X] TO CRACK` / `PRESS [B] TO CANCEL`) |
| `KF109` | `26:16.00` | `S32` | `KF109_26m16s_chest_pick_lock_level1.jpg` | `73,194` | Crypt chest `[X] PICK LOCK` (`LOCK LEVEL 1`) before 1-tumbler crack |
| `KF110` | `30:37.00` | `S34` | `KF110_30m37s_goo_pipe_splat_foyer.jpg` | `62,561` | Goo pipe valve (`[X] TURN VALVE`) eruption: purple goo blobs splattering across foyer floor |
