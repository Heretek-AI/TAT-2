# LANE2 — map-table + mission-select UI (tags: map-table-manors, mission-ui-select)

Branch: `feat/playtest-1203-parity-sweep`. No commits/pushes. No Godot runs (python-only verification). No regen run.
Read-only boundaries respected: `extracted/`, `game/assets/ue/`, `game/data/generated/`, `game/src/core/level_loader.gd`, gate/tooling json, `docs/FIDELITY_GAPS.md` untouched.

Extends OPEN P1 #254 (map-table bullet only: "only the manor grows and shrinks on the map table the guildhall doesnt"). Does not duplicate the zipwire/invisible-ceiling bullets — those belong to other lanes.

## Adjudication

### Bug 3 (user claim: both manors glow in the official build) — NOT REAL
The official build does NOT glow both tokens. Steam `KF03` (`00:20`, `KF03_00m20s_map_table_manors.jpg`) shows exactly the port's behavior: Guildhall token lamp-lit/selected under the banker's lamp with `F ENTER MATCH`, Elway Manor token dark at the map's left edge. Port `PCKF02` (`00:13`, `PCKF02_00m13s_den_hub.jpg`) matches: white glowing selected token + brown unselected token. The unselected token is dark in BOTH builds by design (selection highlight, not a missing-glow bug). No fix.

### #254 grow/shrink ("only the manor grows") — no per-map branch in HEAD
`_update_map_token_highlights` (`game/src/missions/mission_controller.gd:1870-1910`) loops over ALL `_den_tokens` with one symmetric path: `target = minis_base * 1.15` when selected else `minis_base`, 0.25 s sine tween, warm-gold emissive on/off. Both tokens get `minis_base` from the same UE-ratio spawn (`mission_controller.gd:1788-1802`, `1838`), both selection entry points (`set_den_selected_map` :1919-1926 and the gaze bypass :2805-2810) converge on the same highlight function. There is no per-map `if manor`-style branch to fix. Either #254 predates the symmetric highlight (2b76bbc) or it describes lamp-pool perception (Guildhall sits under the desk spot; the manor token is 1.66x larger so its scale step reads bigger). Recorded, not reproduced in code. Test gap noted below.

## Evidence table

| Claim | Frame | Keyframe file | Code | Extracted-data ref |
|---|---|---|---|---|
| Only selected token lamp-lit in official | steam `00:20` | `KF03_00m20s_map_table_manors.jpg` (Guildhall lit + `F ENTER MATCH`, Elway dark left) | `mission_controller.gd:1870-1910` (emissive on selected only) | — (visual ground truth) |
| Port matches: selected glows, other brown | port `00:13` | `PCKF02_00m13s_den_hub.jpg` | same | — |
| Guildhall splash was wrong-map (FIXED) | port `00:43` | `PCKF05_00m43s_mission_select.jpg` (brown-brick splash on #02 Guildhall contract) | `contract_table_ui.gd:16-21` + `_splash_for` `:402-437` | `extracted/json/Art/UI/Map/Textures/T_MapBuilding_GuildHall_D.json` exists; `game/assets/ue/Raw/Art/UI/Map/Textures/T_MapBuilding_GuildHall_D.png` + `Raw/Art/UI/Shell/MapSplash_Guildhall.png` + `Raw/Art/UI/Icons/Rewards/Maps/T_Map_Guildhall.png` all on disk but never in the old candidate order |
| Modal core text verbatim — no fix | steam `00:51` / port `00:43` | `KF06_00m51s_map_modal.jpg` / `PCKF05` | `contract_table_ui.gd:497-500` via `CityMap.ConfirmJoinLobby` | `extracted/json/StringTables/ST_ThievesDen.json`: `"CityMap.ConfirmJoinLobby": "Join Mission with these settings?\r\nDifficulty: {difficulty}\r\nMode: {mode}"` |
| Prep 120 min vs 55 min is mission data, not a bug | steam `00:57` / port `00:50` | `KF07` (Item Collection 120) / `PCKF06` (Cleanout 55) | `mission_prep_ui.gd:1466-1478` (`std [120,45,30]` vs `gh [55,20,20]`); `mission_prep_ui.gd:189` `COUNTDOWN_SECONDS = 6.0` (steam `IN 5…` / port `IN 4…` are both mid-6s-countdown captures) | `game/data/generated/gameplay/contracts.json` `mission_durations`: guildhall `[7200,2700,1800]`, `Mission.Guildhall.LootTheRoom` `[3300,1200,1200]`; `tools/test_parse_contracts.py` PASS (9 checks) |
| Token size ratio authored | — | — | `mission_controller.gd:1787-1802` (`0.24 * 45.56192/27.39531`) | `extracted/json/Art/UI/Map/SM_MapBuilding_{GuildHall,OldManor}.json` `ExtendedBounds.SphereRadius` = `27.395309` / `45.56192` |

## Fix applied (1 file)

`game/src/ui/contract_table_ui.gd` — `_splash_for` + `SPLASH_CANDIDATES` resolved every Guildhall contract to the OldManor building texture (first existing candidate was cross-map `OldManor_D`; the real Guildhall art sorted after it and the `Content/` + `Map/Textures/MapSplash_*` entries never existed on disk). Now same-map-first with on-disk paths only:
- guildhall → `Shell/MapSplash_Guildhall.png`, then `Map/Textures/T_MapBuilding_GuildHall_D.png`, then `Icons/Rewards/Maps/T_Map_Guildhall.png`
- old_manor → `Map/Textures/T_MapBuilding_OldManor_D.png`, then `Icons/Rewards/Maps/T_Map_OldManor.png`
- loading screens last. Stale `Content/` entries removed; all 7 listed paths verified present via python `os.path.exists` sim (guildhall→splash, old_manor→OldManor_D).

Verification (no Godot): python path-resolution sim + `python3 tools/test_parse_contracts.py` PASS. GDScript headless check not run per lane rules.

## Not changed (deliberate)

- 3D token highlight/emission/scale: symmetric in HEAD; no per-map defect found.
- Modal `[H]/[R]` hint row (`contract_table_ui.gd:563-568`): extra vs steam KF06 but disclosed PORT COPY; card already carries H/R (matches steam KF03 hints). Left for design call, not a parity bug in core text.
- Contract list `#01–#16` + co-op rows (PCKF05): no steam counterpart frame (steam goes map table → modal directly); list content matches `GameData.contracts` ordering. Left as port flow.
- Prep mission selector dropdown: port shows Cleanout selector where steam KF07 shows a fixed mission; data rows are authored-correct. Left as port flow.

## Regen needed?
No. Producer data already correct (durations, strings, meshes, textures all on disk). Fix is consumer-side path order only. Do NOT run `make normalize` / `parse_*.py` for this.

## Open questions
1. #254's animation report cannot be closed from stills alone: no FULL frame shows Elway selected in either ingest (port Elway toggle `~00:34` is SURVEY-only). A 1 s hunt strip around port `00:33–00:36` could confirm the Guildhall token visibly shrinks back — suggested, not done (no Godot/video tooling in this lane).
2. `run_tests.gd:34d` asserts token scale in `[base, base*1.15]` for both but never asserts *which* token is grown for a given selection — the per-map animation state #254 asks for. Suggested E2E/test-lane follow-up (not this lane's files).
3. Whether the contract-list step should exist at all on the Den `F` path (steam KF03 `F ENTER MATCH` → modal, no list) is a flow-parity question for the UI owner; out of this fix's scope.
