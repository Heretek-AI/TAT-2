# STEAM INVENTORY — generated 2026-12-11 (Cycle 5 census)

## Install (on-disk truth)
- files=162 bytes=3808652406 (3.55 GiB)
- extensions: .dll:63, .pak:58, .mp4:15, .txt:5, .exe:4, .bin:3, .dat:2, .ini:2, .ucas:2, .utoc:2, .cur:1, .tps:1
- TAT/Binaries/Win64/TAT-Win64-Shipping.exe 156.6 MiB
- TAT/Content/Paks/pakchunk0-Windows.pak 172.7 MiB
- TAT/Content/Paks/pakchunk0-Windows.ucas 2653.9 MiB
- TAT/Content/Paks/pakchunk0-Windows.utoc 3.4 MiB
- TAT/Content/Paks/global.ucas 3.1 MiB
- Manifest_UFSFiles_Win64.txt lines=22006
- Manifest_NonUFSFiles_Win64.txt lines=148
- Manifest_DebugFiles_Win64.txt lines=8
- Movies (15): Advanced_Tutorial_Thief_Difficulty.mp4, Advanced_Tutorial_Thief_Difficulty_02.mp4, Crouching_Noise_Tutorial_Video.mp4, IntroCutscene_animatic_v2.mp4, Lean_and_turret_video.mp4, ShadowStealth_01_video.mp4, ShadowStealth_02_video.mp4, ShadowStealth_03_Stims_Video.mp4, SmokeBomb_LOS_video.mp4, SplashScreen.mp4, Sprinting_Noise_Tutorial_Video.mp4, Takedown_01_video.mp4, Vistara_Diamond_Tutorial_Video.mp4, Walking_Noise_Tutorial_Video.mp4, lockpicking_tutorial_video.mp4

## UFS manifest top-level prefixes (/Game roots)
- TAT/Content/Art 10019
- TAT/Content/MaterialLibrary 1705
- TAT/Content/Audio 1560
- TAT/Content/Gameplay 1195
- TAT/Content/Maps 762
- TAT/Content/ThirdParty 550
- TAT/Content/UI 330
- TAT/Content/AI 177
- TAT/Content/Test 109
- TAT/Content/Developers 59
- TAT/Content/StringTables 54
- TAT/Content/Character 43
- TAT/Content/Core 31
- TAT/Content/Missions 30
- TAT/Config/Environment 24
- TAT/Content/Editor 21
- TAT/Content/Movies 20
- TAT/Content/Localization 9
- TAT/Content/VFX 9
- TAT/Plugins/OSECore 7
- TAT/Plugins/Wwise 7
- TAT/Content/Graphics 7
- TAT/Content/ClothSimulation 7
- TAT/Content/Destructibles 7
- TAT/Plugins/UltraDynamicSky 6

## Extracted census (extracted/census.json)
- total=12560 dumped=12453 missing=107 missing_non_test=45
- classes=132; top: GameplayAbilityBlueprint={'total': 105, 'dumped': 105}, OSEGameplayAbilitySet={'total': 39, 'dumped': 39}, UserDefinedStruct={'total': 14, 'dumped': 14}, Blueprint={'total': 1446, 'dumped': 1428}, SmartObjectDefinition={'total': 10, 'dumped': 10}, CurveFloat={'total': 15, 'dumped': 14}, TATAlertnessSettingsAsset={'total': 1, 'dumped': 1}, BehaviorTree={'total': 1, 'dumped': 1}, BlackboardData={'total': 1, 'dumped': 1}, TATAIStatesSpeedMapping={'total': 2, 'dumped': 2}, TATDetectionSettingsAsset={'total': 3, 'dumped': 3}, TATHearingStimLoudnessModifiers={'total': 1, 'dumped': 1}, DataTable={'total': 60, 'dumped': 60}, EnvQuery={'total': 13, 'dumped': 13}, AnimMontage={'total': 213, 'dumped': 213}
- extracted/json files=12545

## Godot port tree (game/src, non-addon .gd)
- files=145 lines=111516
- top 15 by lines:
  - game/src/core/level_loader.gd 11326
  - game/src/player/thief_character.gd 7943
  - game/src/missions/mission_controller.gd 7654
  - game/src/ui/hud.gd 7112
  - game/src/core/audio_manager.gd 3640
  - game/src/ai/guard_ai.gd 3550
  - game/src/core/save_system.gd 2434
  - game/src/core/game_data.gd 2120
  - game/src/ui/wardrobe_ui.gd 1947
  - game/src/core/vfx_manager.gd 1879
  - game/src/ui/mission_prep_ui.gd 1824
  - game/src/core/audio_wwise.gd 1683
  - game/src/core/weather_profile.gd 1571
  - game/src/ui/settings_ui.gd 1408
  - game/src/ui/ledger_ui.gd 1350

## Label census (game/src)
- PORT_DECISION hits=77 files=27
- STILL_UNVERIFIED hits=73 files=23
- INVENTED_IN_PORT hits=5 files=4

## dump2 session data
- /tmp/opencode/dump2/D2E108 files=1
- /tmp/opencode/dump2/D2E109 files=34
- /tmp/opencode/dump2/D2E110 files=34
- /tmp/opencode/dump2/D2E111 files=34
- /tmp/opencode/dump2/D2E112 files=40
- /tmp/opencode/dump2/D2E113 files=10
- /tmp/opencode/dump2/nav files=3
- /tmp/opencode/dump2/static_extract files=2
- docs/loop/dump2/: GHIDRA_QUEUE.md, REPORT.md, SUMMARY.md, gen_static_gaps.py, missing107.md, static_gaps.json, unparsed86.md
- tools/re/offline_dump/dump2/: __pycache__, drive.sh, extract_ai_graphs.py, extract_class_assets.py, gdb_call_ufunction.sh, gdb_clienttravel.sh, gdb_fname_travel.sh, gdb_travel.sh, gdb_travel_copy.sh, gdb_travel_world.sh, live_actors.py, nav_doorlinks.py, nav_tlinks.py, test_re2_nav_wedges.py
