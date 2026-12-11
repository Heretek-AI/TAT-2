# _fresh_wave2_02_03 — Fresh Wave-2 Adversarial Verification (Domains 02+03)

Branch `rewrite`, HEAD `1c8dc3cad4125025c8db3a3815ed2842c0b7889f`. STRICT read-only
(no edits, no make/Godot runs). Sole write target: this file.
Subjects: `docs/audit_post_rewrite/_fresh_02_ui_menus_hud.md` (67 rows) and
`docs/audit_post_rewrite/_fresh_03_den_hub.md` (64 rows).
Method: 2 Depth-2 leaves (02-P1+sample / 03-P1+CDO) returned in full and lead
re-verified at live `file:line`; lead independently viewed every named KF frame
below by full repo-relative path (read tool), re-ran the UMG/localization
censuses, checked UMG/StringTable and Den CDOs in `extracted/json/`, and ran a
fabricated-citation sweep (every cited path exists; every cited line in range;
spot lines content-matched). Verdicts: CONFIRMED / REFUTED / PARTIAL.

## Headline

- **02 P1s (1, 21, 35, 51, 58): 4 CONFIRMED, 1 PARTIAL** (21: mechanism+counts
  exact, one sub-example wrong). **No P1 fabricated.**
- **03 P1s: 5/6 open CONFIRMED; 03-36R PARTIAL** — its headline scene-reload
  mechanism is REFUTED (one fabricated sub-citation, below); only a narrower
  in-Den pause-return residual survives (downgrade P1→P2). All 3 REFUTED_PRIOR
  code closures (03-04/03-14/03-38) and all 4 KF relabels CONFIRMED.
- Machine recounts confirm both claimed tallies: 02 = 67 sequential rows,
  P1×5/P2×62, tags BROKEN×17 TECH_DEBT×19 UPC×13 STUB×8 PARSER×4 BAD_GATE×3
  INVENTED×3 (=67); 03 = 64 rows, P1×13/P2×51, tags VERIFIED_CLEAN×19
  MISMATCH×16 REFUTED_PRIOR×18 NEW×9 STILL_UNVERIFIED×2. Diff claim re-run:
  `db3ee7f2..HEAD -- game/src/ui/` = 15 files +1443/−825 (matches _fresh_02).

## Domain 02 — P1 verdicts

| Row | Verdict | Live evidence (lead + leaf) |
|---|---|---|
| 1 st_port drift | CONFIRMED | `tools/build_port_copy_table.py:443` byte-compare, `:479` exit 1; in-memory regen differs in exactly 3 site lines. Live: `game/src/missions/mission_controller.gd:3381` `loc("KILCAIRN SKYLINE")`, `:3471` `loc("TELESCOPE")`, `:3856` `loc("Esteemed Colleague — …")`; stale sites `3376/3466/3851` in `game/data/expansion/st_port.json`. Census-0-but-byte-fail stands (regen not executed per brief; leaf in-memory compare only). |
| 21 Loc reverse-map | PARTIAL | Mechanism+counts CONFIRMED: `game/src/core/localization.gd:17-19,219-220,239-240,263-264` first-wins (`if not _source_to_key.has(src)`), no sibling retry at `:140-141`; `tools/parse_locres.py:169` `sort_keys=True`. Lead census: `sources.json` 3404 keys / 2946 distinct / 253 dup values / 34 differ de-DE (exact). `Continue` winner `77D54AB1…` untranslated vs sibling `ST_Screens.Screen.Continue`="Fortfahren"; `Unlimited`/`0` winners likewise untranslated. **Sub-example REFUTED:** `Takedown` sorted winner `0139B523…` → de "Überwältigen" (translated, merely different from sibling "Herunternehmen") — not English-fallback as written. |
| 35 UMG text dict | CONFIRMED | `game/src/ui/umg_layout_builder.gd:97-102` requires `text is String`; lead recursive census of `game/data/generated/ui/layouts/`: 225 files, **296 text nodes all dicts, 0 strings**. Every built Label empty stands. |
| 51 SessionSelect missing | CONFIRMED | Only `game/src` hit is the comment at `game/src/ui/contract_table_ui.gd:256` ("browser is MISSING_IN_PORT"); authored `extracted/json/UI/SessionSelect/BPUI_ServerListPanel.json` + generated layouts exist; `extracted/json/StringTables/ST_ListenServers.json:11-15` FindGames/HostGamePrivate/HostGamePublic/NoSessionsFound. Zero consumer. |
| 58 Toast type routing | CONFIRMED | `game/src/missions/mission_controller.gd:6755,7068,7242` all route via `show_stacked_toast`; `game/src/ui/hud.gd:3532-3534` passes `""` icon → generic MAJOR_LOOT glyph+cues. Typed helpers (`show_knocked_out` `game/src/ui/ui_toast.gd:273`, `show_vault_opened:304`, respawn/objective) have zero callers outside `ui_toast.gd`. |

### Domain 02 — sampled P2 verdicts

- **2 w3 preservation — PARTIAL.** Logic confirmed (`tools/build_port_copy_table.py:343-377` verbatim preserve; samples stale as cited). Arithmetic slip: recount = **17/58 sites exact, 41/58 stale** (16/48 distinct keys exact), not "16/58 exact, 42/58 stale"; "`:263` now comment" imprecise (`game/src/ui/contract_table_ui.gd:263` is now `var bottom…`; comment block `:256-261`). Direction stands.
- **3 dead st_port rows — CONFIRMED.** `game/data/expansion/st_port.json:521,561` keys exist; `grep "Host Co-op" game/src/ui/*.gd` = 0 code hits.
- **4 slug collision — CONFIRMED.** gen `mobile_touch_ui.skill` sites [167,669] text SKILL vs `game/src/ui/mobile_touch_ui.gd:669` `loc("Skill")` (`:165` `loc("SKILL")`); w3 site 557 stale.
- **5 ST_Screens spurious row — CONFIRMED.** `mission_prep_ui.st_screens` text `ST_Screens` site `:1713` (marker) from `st_text("ST_Screens",…)` at `:1706/1710` region.
- **14 format_legacy dead — CONFIRMED.** `game/src/ui/input_glyphs.gd:222` def; only test callers `game/tests/test_input.gd:300-302`; zero production callers.
- **15 pause bypass — CONFIRMED.** `game/src/ui/hud.gd:3388,3393,3410,3418` `_loc_upper(...)`; `:5499-5501` `_loc`→`Loc.t()` direct bypassing `game/src/ui/ui_strings.gd:110-116` port pre-pass. Authored keys verbatim `extracted/json/StringTables/ST_GeneralUI.json:33-38`.
- **23 locale gate — CONFIRMED.** `game/src/ui/ui_strings.gd:97` `has_method("current_locale")`; `game/src/core/localization.gd:86` defines only `get_locale()` → falls to `OS.get_locale()`.
- **24 clear_cache — CONFIRMED.** `game/src/ui/ui_strings.gd:196-197` clears only `_cache`; `_port_loaded/_port_by_text` never reset.
- **25 flat TABLE_DIR — CONFIRMED.** `game/src/ui/ui_strings.gd:17,27` flat join; disk recursive 54 vs flat 36; contracts load by subdir path `game/src/core/game_data.gd:719`.
- **26 Enter dup — CONFIRMED.** `game/src/ui/input_glyphs.gd:91` first-wins; DT 132 rows/125 KeyNames; `NewRow_34`→PC_Enter wins over `89/90`→PC_Confirm by insertion order.
- **27 KBM latch asymmetry — CONFIRMED.** `_xbox_missing` latch `game/src/ui/input_glyphs.gd:471-483`; `_kbm_atlas_texture:492-511` re-probes `ResourceLoader.exists` every call.
- **28 PC_Plus dead sprite — CONFIRMED.** `extracted/json/Art/UI/Icons/Input/S_Controller_PC_Plus.json` exists (512,512); 0/132 DT rows and 0 code refs.
- **29 link_grid dead — CONFIRMED.** `game/src/ui/focus_nav.gd:99` def only; zero callers game-wide.
- **33 tutorial Look fallback — CONFIRMED.** `game/src/ui/tutorial_text.gd:49-72` reads `InputAction` only; DT `Look` order `IA_LookMouseKeyboard` + Fallback `[IA_LookGamepad]` (`game/data/generated/tables/UI/HUD/FTUE/DT_RichTextInputs.json`, 14 rows).
- **36/37 UMG brush+sizing — CONFIRMED.** Builder never reads `brush` (0 hits); lead census: 298 brush nodes, `min_desired_size` 0, width/height-override 208, slot padding 469 / h-align 679 / v-align 713 / alignment 136 / auto_size 100; `_apply_slot` anchors/offsets only.
- **38 parse_umg brush drop — CONFIRMED.** `tools/parse_umg.py:55` `BRUSH_KEYS` only; `_extract_brush:77-100` drops UVRegion etc., emits both `tintcolor`+`tint_color`.
- **39 builder silent-Control — CONFIRMED.** `game/src/ui/umg_layout_builder.gd:16-32,60-67` unknown→bare Control; production callers 0 (only `game/tests/probe_umg_441.gd`); dispositions 66/159 re-read.
- **42 main-menu focus glyph — PARTIAL→pixel CONFIRMED.** Lead-viewed `docs/reference/clip_20261203_steam_full/clean/KF003_00m04s_loading1.jpg`: focused `PLAY` carries pad Ⓐ glyph + teal text (fresh marked this UNVERIFIED; pixel leg now confirmed). Code leg as fresh-cited (`game/src/ui/main_menu.gd:660` `_make_menu_btn` sets `b.text` only; func existence lead-verified, GOLD-focus leg not independently re-grepped).
- **47 std_times hardcoded — CONFIRMED.** `game/src/ui/mission_prep_ui.gd:1649` `[120,45,30]` (+1642/1645/1647 tables) vs authored `{MatchDurationInMinutes}` placeholder.
- **50 postmatch haul — PARTIAL (upgraded).** Lead-viewed `docs/reference/clip_20261203_steam_full/clean/KF104_37m16s_mission_success_haul_4635.jpg`: rows Cash in Hand £2,845 / Stashed Cash £790, then **Total Haul £4,635**, then **Your Total Assets £25,910** below. Code order `game/src/ui/post_match_ui.gd:467,474,484,489` = Cash→Stash→**TotalAssets→TotalHaul** (rows added Assets before TotalHaul) — order mismatch now pixel-CONFIRMED (fresh's Leaf-D interim order was right). Formula `cash_hand+stashed+reward` (`:496`) matches KF arithmetic (2845+790+1000=4635). "Original/gross-ever-collected" basis leg stays UNVERIFIED (no such row in KF104 either; payout-producer trace not run).
- **54 mobile touch bug — CONFIRMED.** `game/src/ui/mobile_touch_ui.gd:35` comment int-indexed dict; `:621` `_button_touches.has(_interact_btn_id)` (String key) always false.
- **61 toast cue fallback — CONFIRMED.** `game/src/core/audio_manager.gd:2245+` `play_ui` lowercases/aliases unknown → `ui_click`; authored per-row cues in `game/src/ui/ui_toast.gd:58-69` therefore inaudible-as-authored (comment there admits pass-through).
- **KF lead views (02):** `docs/reference/clip_20261203_steam_full/clean/KF001_00m01s_main_menu_neon.jpg` PLAY/SETTINGS/CREDITS/QUIT only (tutorial-hidden claim CONFIRMED); `docs/reference/clip_20261203_steam_full/clean/KF037_04m20s_map_first_floor.jpg` angled parchment, right rail AUTO→…→BASEMENT, `FLIP BETWEEN MAP AND CLUES [RT]`, clock 119:28 (row 56 CONFIRMED); `docs/reference/clip_20261203_steam_full/clean/KF056_08m55s_death1_respawned.jpg` bare icon+white text minimal pill and `docs/reference/clip_20261203_steam_full/clean/KF100_35m20s_death5_loot_dropped.jpg` white stacked rows clipped at right edge `dropp`/`is no` (row 65 CONFIRMED both legs); `docs/reference/clip_20261203_steam_full/clean/KF083_21m10s_stash_deposit_790.jpg` shows deposit prompt only, no toast (row 63 frame leg CONFIRMED); `docs/reference/clip_20261203_steam_full/clean/KF105_37m26s_mission_success_xp_244.jpg` XP breakdown only (no haul contradiction).

## Domain 03 — P1 verdicts

### Open P1s

| Row | Verdict | Live evidence (lead + leaf) |
|---|---|---|
| 03-02 deco dedupe | CONFIRMED | 3 un-deduped appends `game/src/core/level_loader.gd:4799-4801,4856-4862,4930-4935`; hub only warns `game/src/missions/thieves_den_hub.gd:85-88` then spawns all; save defaults `game/src/core/save_system.gd:455-458` keys 0..3 only. |
| 03-11 candelabra fade | CONFIRMED | `game/src/missions/den_interactables/den_candelabra_area.gd:94` instant `_spot.visible = lit`, no tween in file. CDO `extracted/json/Art/Environment/Lights/Table/BP_CandelabraTableA.json[1]`: `UseLightFade=true, LightFadeTimelinePlayrate=0.25, LightIntensity=5.0, LightColor FF944A`; parent `extracted/json/Art/Environment/Lights/BP_ToggleableLight_Spot.json[28]` `TimelineLength=1.0` → ~4s fade authored. |
| 03-12 candelabra cue | CONFIRMED | `den_candelabra_area.gd:52-55` only records `"on"/"off"`; 0 `play_cue`. CDO[1] `OnSound=Play_Prop_Interact_Candleabra_On` / `OffSound=…_Off` (Candleabra spelling verbatim); no candleabra entry in `CUE_PINS` `game/src/core/audio_manager.gd:255-288`. |
| AiStim NEW (gramophone noise) | CONFIRMED | `extracted/json/Art/Environment/Props/Musical/Phonograph/BP_Phonograph.json[3]`: `AiStimPeriod=2.0`, `TimeToWaitUntilAutomaticallyTurnedOff=30.0`; `ReportAiNoise` FuncMap present. `game/src/core/audio_manager.gd:2722-2748` `start_gramophone()` emits no NoiseBus stimulus; grep `AiStim\|ReportAiNoise` over `game/src` = 0. Magnitude leg remains UNVERIFIED (as fresh states). |
| 03-44R wall `_bound` | CONFIRMED | `game/src/missions/den_interactables/den_wall_light_area.gd:62` `_bound=true` pre-search; sole call `_ready:32`; `interact:54-56` no retry; shape miss `:134-135` warns uncounted. Desk twin `:51` identical. |
| 03-36R scene-reload | **PARTIAL — headline mechanism REFUTED** | Stash+capture+seed lines exact (`mission_controller.gd:228,291-292,1128-1129,1963`, default `:225`), fresh-instance premise true (`game/scenes/mission.tscn` root = `mission_controller.gd`, not autoloaded; `change_scene_to_file` at `game/src/ui/hud.gd:6617,6630`). **But the claimed clobber does not exist:** `reset_run_modes_for_hub` (`hud.gd:6635-6645`) never assigns `active_map_id` (only `active_contract_order=1:6636` + seed-if-0). Lead trace of mission-return: deploy leaves `active_map_id=guildhall` in the `GameState` autoload (`mission_controller.gd:3563` / `reset_run game_state.gd:336`); fresh `_ready:291-292` recaptures it **before** its own `:301` assign; contract-1 display map is `thieves_den`, so the stash survives `start_contract(1)` (guard at `:1128`); hub seed `:1963` reapplies guildhall. **Mission-return via scene reload SURVIVES — fresh's "still silently resets" is refuted for that path.** Residual confirmed: in-Den gazed-but-undeployed selection + Den pause-return (`active_map_id==thieves_den`, capture no-ops, default `old_manor` wins), because `_apply_den_selection` deliberately does not sync `active_map_id` (`:2382-2384`). Downgrade residual to P2. |

### REFUTED_PRIOR P1 closures (verify-fixed)

- **03-04 per-pedestal keys — CONFIRMED fixed.** Hub stamps `deco_index` meta `game/src/missions/thieves_den_hub.gd:105` pre-`add_child:118`; `den_decoration_pedestal.gd:41,42,60-61,70` per-pedestal key + legacy migration `:43-47`.
- **03-14 gramophone loud fallback — CONFIRMED fixed.** `thieves_den_hub.gd:130` authored gate, `:134-139` `push_error`, `:140` counted fallback, `:153` `stats["gramophone"]=1 if authored else 0`.
- **03-38 opener pre-seed — CONFIRMED fixed.** `mission_controller.gd:3540-3547` pre-seeds `selected_order` to gazed map; inactive leg `game/src/ui/mission_prep_ui.gd:1706,1710` Contract Inactive + `ContractWrongMap`.
- **KF relabels (03-33/34/35/23) — CONFIRMED by lead pixel views:** `docs/reference/clip_20261203_steam_full/clean/KF006_00m20s_den_trunk_chalice.jpg` hippo+crystal simultaneous, `X CHANGE DECORATION`, no chalice; `docs/reference/clip_20261203_steam_full/clean/KF007_00m25s_map_table_guildhall.jpg` ELWAY MANOR lit, Novice/Solo, ENTER MATCH, no Guildhall card; `docs/reference/clip_20261203_steam_full/clean/KF008_00m30s_map_table_find_coop.jpg` gooseneck lit, `X TURN OFF` (co-op screen is `docs/reference/clip_20261203_steam_full/clean/KF009_00m35s_map_table_no_public_games.jpg` "Find Public Co-op / NO PUBLIC GAMES FOUND", lead-viewed); `docs/reference/clip_20261203_steam_full/clean/KF016_01m40s_den_telescope_prompt.jpg` Black Market Mustache PURCHASED, total assets £21,275, no telescope.

### Domain 03 — sampled P2 verdicts + CDO spot-checks

- Lamp CDOs CONFIRMED: WallA `EmissiveMaterialStrength=50.0` + `EnableEmisShape=true` (via A3 template chain), DeskA3 `100.0`, Index=2, no On/OffSound override → Base `extracted/json/Art/Environment/Lights/BP_ToggleableLight_Base.json[1]` `Play_Prop_Lamp_LightSwitch_Generic_On/_Off`; `MI_LightSmGlassA_Gold.json[0]` `EmissiveStrength=50.0` (lead-read). Wall/desk cue rows 03-46/03-51 (0 cue calls in `den_wall_light_area.gd:54-56` / `den_desk_lamp_area.gd:43-45`) CONFIRMED.
- Gramophone cue-edge NEW CONFIRMED (`den_gramophone_area.gd:51-52` unconditional cue vs failed `start_gramophone` false paths `audio_manager.gd:2723-2729`); disc-spin comment CONFIRMED (`audio_manager.gd:2744-2746` cites `_gramophone_disc_spin`, 0 definitions in `game/src` — sole hit is the comment itself); desk spot-silent NEW CONFIRMED (`den_desk_lamp_area.gd:61-62` `if _spot != null` no else vs wall counted else).
- Map-table PORT COPY row CONFIRMED: `den_map_table_area.gd:5-6,11` claims no authored row, refuted by `extracted/json/UI/CityMap/BP_MapNode.json` CDO[1] `InteractPrompt{SourceString:"Enter Match"}` (lead-read; fresh's `:639-644` line range exact). Telescope Ponder CDO + KF017 exit-only legs CONFIRMED (`docs/reference/clip_20261203_steam_full/clean/KF017_01m45s_telescope_cheese_moon.jpg` shows `X EXIT` only, lead-viewed). KF010 dark-map leg CONFIRMED (`docs/reference/clip_20261203_steam_full/clean/KF010_00m45s_map_table_enter_match.jpg` flat dark-teal, lead-viewed).
- Latent-guard row (03-30) CONFIRMED: `mission_controller.gd:6823` `_finish_run` gates only `state=="playing"` (`:6829`), `:7041` `_enter_respawn_loop` only state/`_respawn_pending` (`:7042-7045`) — no `_is_thieves_den` early-out in either body (lead-read).

## Fabricated-citation sweep

- Systematic sweep over both files: **0 missing files, 0 out-of-range lines** (42 distinct paths in _fresh_02, 27 in _fresh_03); content spot-checks at ~30 exact lines all matched (`hud.gd:1629,2470,3388,5499,6127,6666`; `mission_controller.gd:228,291,1128,1963,3536,6755`; hub `:105,130,140,153`; candelabra `:52,78,94`; wall `:32,62,124`; builder `:455`; ui_strings `:97`).
- **One fabricated sub-citation (03-36R):** "hub return sets `active_map_id=thieves_den` (`hud.gd:6635-6645`)" — that function contains no such assignment (see trace above). Related minor slip: `hud.gd:6613` cited as a `change_scene_to_file` site is the `_pause_return_to_den` func header; the call is `:6617` (`:6630` is correct).
- **02 row 21 `Takedown` sub-example** wrong as documented above (winner translated). **02 row 2** denominator slip (16/58 → 17/58 sites). No other fabricated cites found; all CDO values, census numbers (3404/2946/253/34; 225/296/298/0/208 + slot keys), and KF pixel claims sampled reproduce verbatim at HEAD `1c8dc3ca`.

## Bottom line

_fresh_02: **P1s 4 CONFIRMED + 1 PARTIAL (21); sampled P2s CONFIRMED except rows 2/21 arithmetic, row 42 pixel now confirmed, row 50 order now pixel-confirmed.** _fresh_03: **open P1s 5 CONFIRMED + 03-36R PARTIAL (headline refuted, P2 residual); 3 code closures + 4 KF relabels CONFIRMED; CDO legs (candelabra fade/cues, phonograph 30s/2.0s/ReportAiNoise/VinylTimeline, wall 50/desk 100/Generic cues) all verbatim.** One fabricated mechanism sub-citation total (03-36R hud clobber). No runtime/Godot evidence in any lane — visual claims rest on code + KF pixels only; rows marked UNVERIFIED above remain so.
