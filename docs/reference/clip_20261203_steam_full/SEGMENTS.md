# Verified Segments — `clip_20261203_steam_full` (official Steam build, full mission)

Status: **VERIFIED — 107 clean `1920x1080` keyframes extracted (`clean/`), 40 contiguous segments (`S01–S40`).**
Boundaries below are verified against 5-second-interval full-run survey contact sheets (`sheet_01`–`sheet_19`) and 1-fps accurate-seek transition strips (`t01`–`t09`) across the full `2255.75 s` (`00:00.00–37:35.75`) capture. Visual-only ingest: audio streams are out of scope (capture-machine audio is background music, ignored).

Contiguity: `Seg[n].End == Seg[n+1].Start` across the full `2255.75 s` (`00:00.00–37:35.75`), zero gaps or overlaps.

| SegID | Start | End | Duration | Phase Label | Coverage Dimension | Linked Keyframes |
|---|---|---|---|---|---|---|
| **S01** | `00:00.00` | `00:03.50` | `3.50 s` | Main menu (`THICK AS THIEVES`, `Mac Neish / Jeweller` neon flicker, `[A] PLAY`) | `ui-hud` | `KF001`, `KF002` |
| **S02** | `00:03.50` | `00:04.80` | `1.30 s` | Loading Screen 1 (Kilcairn skyline, dirigibles, moon, `LOADING...`) | `ui-hud` | `KF003` |
| **S03** | `00:04.80` | `00:23.00` | `18.20 s` | Thieves' Den hub entry, Gramophone & trunk chalice (`[X] CHANGE DECORATION`) | `visuals-vfx` | `KF004`–`KF006` |
| **S04** | `00:23.00` | `00:57.00` | `34.00 s` | Map table (`CONSTABLES' GUILDHALL`), `[X] FIND PUBLIC CO-OP` (`NO PUBLIC GAMES FOUND`), lamp toggle, `[X] ENTER MATCH` | `ui-hud` | `KF007`–`KF010` |
| **S05** | `00:57.00` | `01:38.00` | `41.00 s` | Ledger UI (`[X] READ LEDGER`, `JOURNAL` Contracts #1–#3, `BLACK MARKET`, `Mustache` `5,000` purchase: `£26,275 → £21,275`) | `ui-hud` | `KF011`–`KF015` |
| **S06** | `01:38.00` | `01:58.00` | `20.00 s` | Telescope (`[X] PONDER`, giant rotating golden cheese wedge + moon, `[X] EXIT`) | `visuals-vfx` | `KF016`, `KF017` |
| **S07** | `01:58.00` | `02:49.00` | `51.00 s` | Wardrobe UI (`[X] CUSTOMIZE LOADOUT`, `The Spider`/`The Chameleon`, slots `1–4`, `Head`/`Body`/`Calling Card`) | `ui-hud` | `KF018`–`KF024` |
| **S08** | `02:49.00` | `03:19.00` | `30.00 s` | Pause & Settings UI (`GENERAL`, `VIDEO` `Windowed` `1920x1440` `FOV 86`, `AUDIO`) | `ui-hud` | `KF025`–`KF028` |
| **S09** | `03:19.00` | `03:22.00` | `3.00 s` | Map table confirmation modal (`Join Mission with these settings?`, `[A] PREPARE FOR MISSION`) & loading flash | `ui-hud` | `KF029` |
| **S10** | `03:22.00` | `03:34.50` | `12.50 s` | Mission Preparation (`Vault Heist`, `Time Limit: 120 minutes`, `Contract Inactive`, `[X] READY` + 6 s countdown) | `ui-hud` | `KF030`, `KF031` |
| **S11** | `03:34.50` | `03:39.50` | `5.00 s` | Loading Screen 2 (Kilcairn skyline, `LOADING...`) | `ui-hud` | `KF032` |
| **S12** | `03:39.50` | `03:47.50` | `8.00 s` | Briefing letter (`Steal the magical artifact known as the Warburg Effigy... 120 minutes... 20 minutes once summoned`, `[A] CONTINUE`) | `ui-hud` | `KF033` |
| **S13** | `03:47.50` | `04:18.00` | `30.50 s` | Safe-room spawn (`Mission: Steal Warburg Effigy`, `£0`), rooftop/alley exit, green house icon & Guildhall gate approach | `gameplay-features` | `KF034`–`KF036` |
| **S14** | `04:18.00` | `04:58.00` | `40.00 s` | Map & Clues overlay (`CONSTABLES' GUILDHALL` `119:27`, `BASEMENT`, `CLUES`), `[HOLD] PING MENU` wheel & gate | `ui-hud` | `KF037`–`KF040` |
| **S15** | `04:58.00` | `05:30.00` | `32.00 s` | Smoke Bomb `[2]` throw, first guard pickpocket/takedown & `Guildhall Key` acquisition | `gameplay-features` | `KF041`–`KF043` |
| **S16** | `05:30.00` | `07:05.00` | `95.00 s` | `MACLEOD` street, vintage truck (`[X] INTERACT`), `Mac Neish Jeweller` street & second guard takedown (`Already Have Key`) | `visuals-vfx` | `KF044`–`KF047` |
| **S17** | `07:05.00` | `08:44.00` | `99.00 s` | Courtyard planter, Zipwire gate crossing, turret bot (`white` → `red` alert beam) & guard confrontation | `ai-npcs` | `KF048`–`KF052` |
| **S18** | `08:44.00` | `08:57.00` | `13.00 s` | **Death 1 & Respawn** (`Johnny Cipher was knocked out by the guards`, `Time Until Respawn: 0:04..0:00`, `[X] [HOLD] RESPAWN`, skull icon) | `gameplay-features` | `KF053`–`KF056` |
| **S19** | `08:57.00` | `10:25.00` | `88.00 s` | Second approach: `Vistara Diamond` gate scan, griffin courtyard, archway & `KELVIN` crane / purple spotlight | `visuals-vfx` | `KF057`–`KF060` |
| **S20** | `10:25.00` | `11:50.00` | `85.00 s` | Rooftop traverse, turret bot close-up, tank yard & window interior entry | `gameplay-features` | `KF061`–`KF063` |
| **S21** | `11:50.00` | `13:07.00` | `77.00 s` | Interior billiard room, guard baton melee, glowing Zipwire & safe-room corridor ascent | `ai-npcs` | `KF064`–`KF066` |
| **S22** | `13:07.00` | `13:30.00` | `23.00 s` | **Death 2 & Safe-Room Enemy-Disperse Respawn** (`An enemy exists within the safe room, wait for them to disperse`, green translucent guard silhouette) | `ai-npcs` | `KF067`–`KF070` |
| **S23** | `13:30.00` | `14:38.00` | `68.00 s` | Foyer overlook, purple arcane ward barrier & green thorny vines | `visuals-vfx` | `KF071`, `KF072` |
| **S24** | `14:38.00` | `14:48.00` | `10.00 s` | **Death 3 & Respawn** (Foyer ward KO → `Time Until Respawn: 0:04..0:00` → `Johnny Cipher has respawned`) | `gameplay-features` | `KF073` |
| **S25** | `14:48.00` | `16:40.00` | `112.00 s` | Foyer & library exploration, first loot (`£45`), green vines + red alarm, Barnaby clue note (`Worthington...`) | `loot-objectives` | `KF074`–`KF077` |
| **S26** | `16:40.00` | `19:30.00` | `170.00 s` | Library stealth, display case `Owl Statue` (`£45 → £420`), `Vistara Diamond` RED guard silhouettes, filing corridor & rolltop desk (`£745`) | `loot-objectives` | `KF078`–`KF081` |
| **S27** | `19:30.00` | `21:05.00` | `95.00 s` | `Requires Vault Key to Unlock`, guard takedown, checkered hall loot (`£745 → £790`) & bathroom | `loot-objectives` | `KF082` |
| **S28** | `21:05.00` | `21:21.00` | `16.00 s` | **Loot Stash Deposit** (`790 worth of loot added to the stash (now 790)`, carried loot `£790 → £0`) & gallery return | `loot-objectives` | `KF083` |
| **S29** | `21:21.00` | `21:34.00` | `13.00 s` | **Death 4 & Respawn** (Foyer ward KO → `Johnny Cipher has respawned`; `£0` carried, `£790` safely stashed) | `gameplay-features` | `KF084` |
| **S30** | `21:34.00` | `23:35.00` | `121.00 s` | Second run: Commissioner clue note (`Chambers Vault`), gallery, basement descent & smoke bomb | `loot-objectives` | `KF085` |
| **S31** | `23:35.00` | `25:55.00` | `140.00 s` | Chambers Vault exterior door, storage/cellar loot (`£0 → £515`), purple spotlight foyer & parlor smoke bomb | `loot-objectives` | `KF086`, `KF087` |
| **S32** | `25:55.00` | `27:10.00` | `75.00 s` | Cellar/crypt descent, chest `Hippo Statue` (`£515 → £740 → £885`), blue mist & locked crypt gate | `loot-objectives` | `KF088` |
| **S33** | `27:10.00` | `29:50.00` | `160.00 s` | Crypt tripwires, `Vistara Diamond` RED guards, `Cat Statue` + carry/drop (`[LT] DROP`), loot climb (`£885 → £1,355`) | `gameplay-features` | `KF089`–`KF091` |
| **S34** | `29:50.00` | `32:10.00` | `140.00 s` | `MAP` (`First Floor` `93:53` / `Basement` `93:48`), foyer purple puddle VFX, parlor guard pickpocket/takedown (`Vault Key` acquired) | `ai-npcs` | `KF092`–`KF094` |
| **S35** | `32:10.00` | `33:55.00` | `105.00 s` | Return to Chambers Vault, **Vault Door Unlock** (`You opened the vault!`), purple vault beam, alarm & vault loot (`£1,355 → £2,355`) | `gameplay-features` | `KF095`, `KF096` |
| **S36** | `33:55.00` | `35:13.00` | `78.00 s` | **Warburg Effigy Grab** (`£2,355 → £4,855`, `Quest objective is complete!`, `2ND FLOOR EXIT 19:57`), crypt escape & guard fight | `loot-objectives` | `KF097`, `KF098` |
| **S37** | `35:13.00` | `35:27.00` | `14.00 s` | **Death 5 & Loot Drop** (`Johnny Cipher dropped the Hippo Statue!`, `Chalice`, `Warburg Effigy`; `Quest objective is no longer complete.`) | `gameplay-features` | `KF099`, `KF100` |
| **S38** | `35:27.00` | `37:02.50` | `95.50 s` | Loot recovery (`£0 → £2,845`, `Warburg Effigy` re-acquired!), staircase ascent, guard smoke/takedown & **2ND FLOOR EXIT Portal** | `loot-objectives` | `KF101`, `KF102` |
| **S39** | `37:02.50` | `37:28.50` | `26.00 s` | Spectate transition (`VIEW THE NEXT/PREVIOUS PLAYER`), Loading, **`MISSION SUCCESS!`** (`£4,635` Haul / `£25,910` Assets) & **`XP BREAKDOWN`** (`244/500`) | `ui-hud` | `KF103`–`KF105` |
| **S40** | `37:28.50` | `37:35.75` | `7.25 s` | **Den Return** & **Pause Menu** (`RESUME`, `SETTINGS`, `RETURN TO MAIN MENU`, `QUIT TO DESKTOP`, `1.5.148559`) | `ui-hud` | `KF106`, `KF107` |

## Structural notes (verified)

1. **Mission & Contract**: `Vault Heist` (`Steal Warburg Effigy`) at `CONSTABLES' GUILDHALL`, `Difficulty: Novice`, `Mode: Solo`, `Contract Inactive`, `Time Limit: 120 minutes`, escape window `20 minutes` (`2ND FLOOR EXIT 19:57` down to `16:54` at portal entry).
2. **Deaths vs. Stash**: Five deaths/knockouts occur (`S18`, `S22`, `S24`, `S29`, `S37`), all caused by guards/turrets/wards in live combat/stealth (none were disconnects). Loot deposited in the stash at `S28` (`£790`) persists across `S29`–`S38` and pays out under `Stashed Cash: £790` in `S39`. Carried loot dropped on `S37` (`Death 5`) remains physically on the crypt table/floor and is recovered in `S38` (`£2,845` `Cash in Hand`).
3. **Final Payout Math**: `26,275` starting assets (`KF013`) − `5,000` (`Mustache` purchase at `01:35`) + `4,635` Total Haul (`1,000` Warburg Effigy + `2,845` Cash in Hand + `790` Stashed Cash) = **`£25,910`** `Your Total Assets` (`KF104`).
4. **End-State Flow**: `2ND FLOOR EXIT` portal (`37:00–37:02`) → black spectate transition (`37:03–37:05`) → `LOADING...` (`37:06`) → `MISSION SUCCESS!` haul screen (`37:07–37:16`) → `XP BREAKDOWN` (`37:17–37:28`) → Thieves' Den return (`37:29–37:30`) → Pause menu (`37:31–37:35.75`, build `1.5.148559`).
