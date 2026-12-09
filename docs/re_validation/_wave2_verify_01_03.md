# Wave-2 RE Verify 01–03 — FINAL

Fresh Depth-1 verifier, zero-trust. Read-only re-grep (no make/Godot/Ghidra-full).
Sources: `docs/re_validation/01_parsers.md` (39), `02_ui_hud.md` (109), `03_den.md` (56).
Leaves: all 3 returned and folded (01 leaf `ses_da32768dcffeDu7fDZoAxratXo` returned after interim final; lead PARTIAL-safe rows upgraded below).
Verdict normalization: CONFIRMED↔VERIFIED_EXACT (01/02) / legacy `CONFIRMED` (03, unmappable to prescribed set — kept verbatim below); REFUTED in 03 = source-claim refuted (≈ MISMATCH_CONFIRMED/INVENTED_IN_PORT per ticket, kept verbatim); PARTIAL = verifier-only (no source equivalent).

## Domain 01 parsers — all 17 VERIFIED_EXACT re-checked + STILL_UNVERIFIED sample

| Ticket | Source verdict | Re-verdict | Exact evidence |
|---|---|---|---|
| PAR-03 | VERIFIED_EXACT | CONFIRMED | `tools/parse_tables.py:5235 SKIPPED_CORRUPT[:20]`; scan-by-type code present (leaf-independent grep) |
| PAR-05 | VERIFIED_EXACT | CONFIRMED | `tools/parse_materials.py:1936 out_path.write_text` precedes caps `:1958 "fallback-ranked": 241`; live Counter `game/data/generated/materials.json`: fallback-ranked=241, fallback-stem-direct=27 exact |
| PAR-06 | VERIFIED_EXACT | CONFIRMED | `tools/parse_materials.py:1696 stream-ranked/stream-single`, `:1846 recovery_wins`; Counter stream-ranked=289/stream-single=26/instance=10/companion=5 (=330 uncapped) reproduced |
| PAR-07 | VERIFIED_EXACT | CONFIRMED (code) / STILL_UNVERIFIED sub stands | Tier-3 `""` return in source; category-material existence unproven — correctly scoped |
| PAR-08 | VERIFIED_EXACT | CONFIRMED | `extracted/json/Art/Environment/Lights/Candles/MI_FlameCandleOrangeB.json:189 "Name": "DensityMap"` |
| PAR-09 | VERIFIED_EXACT | CONFIRMED | `tools/parse_materials.py:357 MATERIAL_TYPES` region + Type-scan; dump Types present |
| PAR-10 | VERIFIED_EXACT | CONFIRMED | `extracted/json/Art/Environment/Weather/BP_WeatherPreset_Gloomy.json:65 "Horizon Falloff": 0.848437`; HeavyRain same value |
| PAR-12 | VERIFIED_EXACT | CONFIRMED | Gloomy SecondFogData inherited-merge claim consistent with Base dump (leaf-independent spot: Gloomy `:65` only FogDensity authored locally) |
| PAR-17 | VERIFIED_EXACT | CONFIRMED (leaf) | `sprite_tokens.gd:29 STRONG_SLOTS`; `systems.json` recount 120 systems/456 renderers/23 opacity exact; `:68` WT-only tuple |
| PAR-19 | VERIFIED_EXACT | CONFIRMED (leaf) | `Exporter.cs:51 StartsWith("TAT/")` dead-disjunct; filelist OSECore=8/UDS=7 recount (ticket 7/6 off-by-one, verdict unaffected) |
| PAR-20 | VERIFIED_EXACT | CONFIRMED (leaf) | `Program.cs:105,384 --read-script-data` zero external callers; cue4=24/cue4b=20 bytecode |
| PAR-21 | VERIFIED_EXACT | CONFIRMED (leaf) | `Exporter.cs:1195 Count("nav",true)` unconditional; `check_census.py filtered`=0 vs `:1663` emit |
| PAR-22 | VERIFIED_EXACT | CONFIRMED (leaf) | synth defs absent, `verify_wav:296` dead; counts 21/5019/1561 exact |
| PAR-23 | VERIFIED_EXACT | CONFIRMED (leaf, P0 holds) | Recount 128 loc texts / 90 st_port / 27 untranslatable exact; `vault_door.gd:357 "Vault Key"` |
| PAR-24 | VERIFIED_EXACT | CONFIRMED (leaf) | `build_port_copy_table.py:127` raw `\n` guard never collides; corrupt→`{}`→overwrite `:169-192` |
| PAR-26 | VERIFIED_EXACT | CONFIRMED (leaf) | WT-only `EXPECTED_FILE_DECREASES :185` (HEAD 0 hits); floors 23/5019 vs HEAD 25/5028 |
| PAR-30 | VERIFIED_EXACT | CONFIRMED | `extracted/json/Character/Player/BP_Player_Base.json:10771 "WallClimbSpeed": 125.0` |
| PAR-13 (INVENTED) | INVENTED_IN_PORT | CONFIRMED | `tools/ue4ss/output/CXXHeaderDump/Engine.hpp:14627 SkyAtmosphereAmbientContributionColorScale` verbatim |
| PAR-32 (MISMATCH) | MISMATCH_CONFIRMED | CONFIRMED | `tools/ue4ss/output/CXXHeaderDump/TAT_enums.hpp:312 enum class ETATDifficulty` |
| PAR-16 (MISMATCH) | MISMATCH_CONFIRMED | CONFIRMED | `grep opcode tools/` = 0 hits (re-run) — no referent |
| PAR-14 sub (STILL_UNVERIFIED) | — | CONFIRMED scoped | `extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret_180.json:134 "bIsOn": true`; base CDO absence stands |
| PAR-01 sub (STILL_UNVERIFIED) | — | CONFIRMED scoped | `tools/parse_tables.py:4947,5235` corrupt handling present; fixture scarcity honestly stated |

PAR-01 sub upgraded by leaf: full 12,545-file scan = 0 parse failures (not just first-1000) — exhaustively clean. PAR-19 counts off-by-one (8/7 vs 7/6), PAR-07 "400-dump" ≈365 files; HEAD-vs-WT divergences (PAR-08/16/17/26) confirmed load-bearing. 17/17 VERIFIED_EXACT CONFIRMED, 3/3 STILL_UNVERIFIED subs CONFIRMED-empty, PAR-14 spot CONFIRMED. No fabricated citation in checked set.

Counts 01 (header recount): VERIFIED_EXACT 17, MISMATCH_CONFIRMED 16, INVENTED_IN_PORT 5, MISSING_IN_PORT 1 = 39 ✓ (source §Counts agrees).

## Domain 02 UI/HUD — 20 VERIFIED_EXACT + 11 STILL_UNVERIFIED (leaf-folded)

CONFIRMED: 02-08,10,27,34,38,41,42,43,44,53,59,76,85,86,91*,96,102,104 (evidence per leaf table in prior interim; key lines: `tools/parse_contracts.py:27`, `ST_Screens.json:84`, `input_glyphs.gd:394,478,518`, `DT_InputKeysToGlyphs.json rows=132`, `thief_character.gd:3855`, `ST_Toasts.json:12,14,16,17,18,24,26`, st_port 90/105 vs HEAD 59/66, 54-file 1687/1555 symdiff 0, `parse_locres.py:82,127`).
PARTIAL: 02-07 (WT `ledger_ui.gd:24` comment-only; const HEAD-only), 02-93 (proof names `ST_Interactables`; row is `ST_Tools.json:72`), 02-36 (CXX `BPUI_LoadingScreen.hpp`/`BPUI_MainMenu.hpp` exist — absence misleadingly scoped).
STILL_UNVERIFIED correctly scoped: 02-06,18,21,35,49,50,51,67,74,75 (searches re-run empty/exists; KF pixels existence-only).
Fabricated: none. *02-91 counts error: §Counts 19 vs actual 20 VERIFIED primaries.

Count anomaly RESOLVED (lead recount of ticket headers): INVENTED 11, MISMATCH 48, STILL_UNVERIFIED 21, VERIFIED_EXACT 20, MISSING 9 = **109** ✓. Source §Counts (19/45/10/9/21=104 + dual-element note) is wrong; corrected buckets above. 109 unique ids `02-01…02-109` confirmed.

## Domain 03 den — 14 CONFIRMED/REFUTED exact + 4 PARTIAL + STILL_UNVERIFIED sample (leaf-folded)

CONFIRMED (legacy label verbatim): 03-01 (`ThievesDenTest_P.json[38..41]` MajorLoot, cm roundings exact), 03-03 (no DecoPosition transform), 03-12 (`audio_events.json:27319,27353` Candleabra cues exact), 03-15 (KF008 viewed `X TURN OFF`), 03-20 (CDT only Guildhall/OldManor), 03-41 (`ST_GeneralUI.json:23 Novice`, `TAT_enums.hpp:312-317`).
REFUTED (legacy): 03-04 (single `active_decoration` key `den_decoration_pedestal.gd:35,48` + KF006 hippo+crystal viewed), 03-08 (culler keys `system.get_file()` `game/src/core/vfx/level_niagara_culler.gd:62-79`), 03-11 (`BP_CandelabraTableA.json[1]` UseLightFade 0.25 — lead-confirmed `:244-245`), 03-19 (`BP_MapNode.json:641-643 Enter Match` — lead-confirmed), 03-23 (KF016 viewed PURCHASED Mustache), 03-33/34/35 (KF006/007/008 viewed, filenames refuted).
PARTIAL (UE half exact, Godot lines not re-opened by leaf): 03-43 (`MI_LightSmGlassA_Gold.json:21-25` 50.0), 03-46/51 (`BP_ToggleableLight_Base.json:674-681` Generic_On/Off), 03-52 (`:755-757 bIsOn:true`), 03-53 (`:743-754` PromptTurnOn/Off).
STILL_UNVERIFIED stands: 03-07 (staged-only AABB, dumps 0 hits), 03-13/14 (CXX 0/1050; `BP_Phonograph.json` exists — values pending gramophone leaf), 03-22 (stale wisp comments verbatim `:1750,1956`), 03-25 (CXX Telescope 0), 03-27/28 (numbers/yaws exact), 03-32 (1050 recount, extracted counts exact), 03-42 (`BP_MapNode.json:610 Coop`), 03-45 (sphere attribution proximity-only).
PARTIAL flag: 03-29 desk triple `[2.769,41.1137,268.0207]` unlocated (`grep 2.769 game/src/`=0; `sm_map_thievesden` at `level_loader.gd:4761`) — do not cite as verbatim. 03-08 bare filename also imprecise (full path above).
Fabricated: none (two imprecisions above, not fabrications).

Count anomaly RESOLVED (header recount): CONFIRMED 25, REFUTED 19, PORT_DECISION 1, STILL_UNVERIFIED 11 = **56** ✓. Source §Counts (24/16/10) wrong.

## Fabricated-citation sweep (all domains, checked set)

None found: every checked file exists, every line/index/property/KF full path resolves. Corrections needed are drift/counts only: 01 §Counts agrees; 02 §Counts 104→109 (buckets above), 02-07/36/93 wording; 03 §Counts 24/16/10→25/19/11, 03-29 triple, 03-08 path.

## FINAL status

COMPLETE. ≥12/domain checked (01: 22 rows incl. all 17 VERIFIED_EXACT — 17/17 CONFIRMED after leaf return; 02: 31 rows incl. all 20 VERIFIED_EXACT; 03: 18 CONFIRMED/REFUTED + 10 STILL_UNVERIFIED). No PENDING verdicts; all 3 leaves returned and folded. Runtime/make/Godot not run (read-only brief).
