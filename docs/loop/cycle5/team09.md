# T09 — UI, HUD, Menus, Localization (Wave 1 dossier, READ-ONLY)

- HEAD: `970f1cccd9f3ceb5c230cd5d9426f17a896f9e02`
- Scope audited: `game/src/ui/` = **27 `.gd` files, 24,632 lines** (`hud.gd` 7,112; `wardrobe_ui.gd` 1,947; `mission_prep_ui.gd` 1,824; `settings_ui.gd` 1,408; `ledger_ui.gd` 1,350; `main_menu.gd` 1,218; `post_match_ui.gd` 1,124; `map_clues_overlay.gd` 980). No Godot/Ghidra/game run by this lane — every runtime claim below is **`not verified`**.
- Sources: `docs/loop/cycle5/CYCLE_5_PROGRAM.md:72-73`, `docs/loop/dump2/SUMMARY.md:53-58`, `docs/loop/dump2/unparsed86.md` UI rows (OSEPingSystemInfoAsset :49, OSERadialSettingsAsset :50, TATMapSpriteDataAsset :72, TATTransientMapActorDataAsset :84, TATPostMatchFeedbackTipDataAsset :77, TATUIColorsData :86, TATCharactersMetadata :68, LevelSequence :29, MediaPlayer :38), `extracted/json/UI/`, `extracted/json/StringTables/`, Steam `TAT/Content/Movies/`.
- Live captures (dump2, SUMMARY.md:53-58): `"[F] [HOLD] TAKE PURSE" at 131.7/134.1 cm → 2 s hold → counter 0 → £45 (D2E48/D2E50)`; `"JOIN GAME / TOGGLE MODE / TOGGLE DIFFICULTY (CityMap)"`; `"CHANGE DECORATION (Den deco)"`; `"[F] COMPLETE CONTRACT (Den, outro letter)"`; `"FTUE tutorial modal + [SPACE] CONTINUE"`; `"Looks like there's a note for ye."`

## Counts (this lane)

| Metric | Value |
|---|---|
| UI `.gd` files / lines | 27 / 24,632 |
| `Color(` occurrences in `game/src/ui/` | 371 (`hud.gd` 142, `art_nouveau_theme.gd` 81, `map_clues_overlay.gd` 25, `wardrobe_ui.gd` 20, rest ≤16) |
| Generated StringTables on disk | 54 JSON in `game/data/generated/tables/StringTables/` (36 top-level + Clues/Missions/Objectives/Quests subdirs) |
| `en.csv` lines | 4,082 |
| Locales shipped | 8 (`en, de-DE, es-ES, fr-FR, ja-JP, pt-BR, zh-Hans, zh-Hant`) |
| Movies: Steam mp4 / `videos.json` / `.ogv` on disk | 15 (13 FTUE + Intro + Splash) / 15 / 15 (`find game/assets -name "*.ogv"` = 15) |
| UMG layouts generated / consumable / reference-only | 225 / 66 / 159 (`layout_dispositions.json` census) |
| `umg_layout_builder.gd` runtime consumers in `game/src/` | **0** (only `game/tests/probe_umg_441.gd:18` preloads it) |
| LevelSequence dumps | 3 (`LS_Airship_Launch`, `LS_Electrotype_Booth_Interact`, `LS_PlayerEscapedFade`) |

---

## T09-01 — `hud.gd` prompt/interact strings vs live captures → **REWRITE (prompt composition); KEEP ([SPACE] CONTINUE path)**

Evidence:
- `hud.gd:6906` `func _set_prompt(raw)`: parses leading `[KEY]`, remaps legacy `E`→live glyph via `InputGlyphs.text("interact")` (#389), special-cases `rest == "Open Door"`/`"Close Door"` → `ST_Interactables PromptOpen/PromptClose`, then `interact_lbl.text = rest.to_upper()`. `_set_secondary_prompt` at `:6952` mirrors it. `set_steal_prompt` at `:3572` just forwards to `_set_prompt`.
- `[SPACE] CONTINUE` is authored-path: `hud.gd:1855` and `:3291` build `("[%s]  " + UIStringsScript.st_upper("ST_Screens", "Screen.Continue", "CONTINUE")) % InputGlyphs.text("jump")` → matches live `[SPACE] CONTINUE` (SUMMARY.md:57). ✅
- TAKE composition lives upstream, not in hud: `loot_item.gd:336` uses `ST_Interactables PromptTakeItemSingle "Take {Item}"`; `loot_inventory.gd:552,556` builds `"Take %s"`; `world_pickup.gd:150` hardcodes `InputGlyphs.prompt("interact", "Take Bottle")`, `:155` `"Take"`. `ST_Interactables` also carries `PromptTakeItem "Take {Num} {Item}"`, `PromptTakeCallingCard`, `PromptElectrotypeTakeClue "Take Message"` (generated table read this pass). No literal `TAKE PURSE` anywhere in `game/src/` (grep = 0) — the live `[F] [HOLD] TAKE PURSE` (£45, D2E48/D2E50) must be composed as `[F]`+`[HOLD]`+`"Take "+item`; the `[HOLD]` prefix in-port appears only as secondary-prompt copy (`hud.gd:2567-2568` `"[F] [HOLD] LOCK" / "[F] [HOLD] TAKEDOWN"`, `hud.gd:2792` `"[HOLD] PING MENU"`). Whether the loot path emits the `[HOLD]` segment for hold-to-take is **not verified** (no run this lane).
- `[F] COMPLETE CONTRACT`: authored row exists — `ST_Interactables PromptCompleteContract = "Complete Contract!"` (generated table); literal grep in `game/src/` = 0. Key-level usage **not verified** this pass.
- `hud.gd:3671` `INVENTED_IN_PORT` is **not a prompt string**: it is the C3-01 post-match payout guard — *"no score-derived fabrication. UE FMatchPersistentData has no score field… A blank match_id therefore paints the haul header only"*. Correct fail-closed behaviour; KEEP. Other hud labels: `PORT_DECISION #338` at `:4475` (H/R Den hint badges keep letter glyphs — no authored pad binding, legit expansion-shaped), `:4993`/`:6839` settle-as-capture on quit/WM-close (*"pending native dump"*, `:6748` `kept_on_capture is STILL_UNVERIFIED`). These three are RE gaps, not expansion decisions — downgrade candidates for the T10 PORT_DECISION court.
- `"Looks like there's a note for ye."` ✅ authored: `ST_Tutorial_ThievesDen.Tut_TD_Contract_Intro` (generated table :9; `en.csv:3528`).

Closer: Wave-2 lane greps `JoinGame/PromptCompleteContract/PromptTakeItem` key usage across `game/src/`, then one driven Godot run (T-lane owner) comparing composed prompt text vs D2E48 capture byte-for-byte.

## T09-02 — `main_menu.gd` / `settings_ui.gd` / `mobile_touch_ui.gd` vs UMG dumps → **KEEP (all three); PORT-MISSING (UMG parity for menu/settings); KEEP-as-port-only (mobile)**

Evidence:
- `main_menu.gd` (1,218 lines): PLAY/PlayTutorial rows via `ST_Screens Screen.MainMenu.Play/PlayTutorial` (`:796,804`); `UpdatePlayButtonVisibility` decoded predicate `:972-977` (*"ftue_state!=0 OR Settings.ShowNormalPlayIfTutorialUnstarted"*). UMG source `extracted/json/UI/Frontend/BPUI_MainMenu.json` disposition = `reference_only` (unsupported: `BPUI_Button_Menu_C, BPUI_ToastContainerWidget_C, CommonLazyImage`) — the port re-implements the menu natively; no parity claim possible from the builder (see T09-09).
- `settings_ui.gd` (1,408 lines): tabs are a hardcoded const `TABS = ["GENERAL", "VIDEO", "AUDIO", "CONTROLS"]`; labels loaded from `ST_Settings.json` (`ST_SETTINGS_PATH`); resolution ladder hardcoded (`RESOLUTIONS` 1280×720…3840×2160, `DEFAULT_RESOLUTION "1920x1080"`), FOV 50–105, volume step 0.05. UMG `BPUI_SettingsMenu.json` = `reference_only` with 9 unsupported types (`BPUI_Settings_Audio_C … TATTabSwitcher, BackgroundBlur`). Curve assets `GamepadLookSensitivityCurve/MouseLookSensitivityCurve` exist in the dump dir; consumption **not verified** this pass.
- `mobile_touch_ui.gd` (669 lines): **no UE counterpart** — `rglob("*Mobile*")` and `rglob("*Touch*")` over `extracted/json/UI/` both return `[]`. This is a port-only Android overlay (header: *"only instantiated when MobileProfile.is_mobile()"*); theme routed through `ThemeScript.TOUCH_*` tokens (`art_nouveau_theme.gd`, *"alphas are port-authored"*, HARD_LIMIT 5.2 class). Legit port-expansion surface; KEEP, but it must stay labelled port-only (owner rule: PORT_DECISION only for expansion/never-implemented — mobile qualifies as expansion-only-if-shipped-game-has-no-touch-UI, which the empty dump search supports but does not prove; closer: steam manifest grep for `Touch/Mobile` paths).
- Live CityMap strings `JOIN GAME / TOGGLE MODE / TOGGLE DIFFICULTY` are authored in `ST_Metagame` (`JoinGame/ToggleGameMode/ToggleGameDifficulty`, extracted :11-13; `en.csv:2548-2550`) and `CHANGE DECORATION` in `en.csv:692`; no literal matches in `game/src/` (grep = 0). Where the port's CityMap surface lives (contract_table substitute?) and whether it consumes these keys is **not verified**.

Closer: Wave-2 grep `ST_Metagame` key usage; decide CityMap screen ownership (T04 den-hub lane owns `BP_MapNode+0x460` travel).

## T09-03 — `tutorial_ui.gd` / `tutorial_text.gd` vs 15 Movies side-channel → **KEEP (text browser/renderer); PORT-MISSING (movie playback + `DA_Tutorial_*` engine)**

Evidence:
- Steam truth: `TAT/Content/Movies/` = `SplashScreen.mp4` + `IntroCinematic/IntroCutscene_animatic_v2.mp4` + `Tutorial/FTUE/` **13 mp4s** (`Advanced_Tutorial_Thief_Difficulty{,_02}`, `Crouching_Noise_Tutorial_Video`, `Lean_and_turret_video`, `lockpicking_tutorial_video`, `ShadowStealth_0{1,2,3*}`, `SmokeBomb_LOS_video`, `Sprinting_Noise_Tutorial_Video`, `Takedown_01_video`, `Vistara_Diamond_Tutorial_Video`, `Walking_Noise_Tutorial_Video`). ✓ 15 total.
- Port side: `game/data/generated/videos.json` lists all 15 with `.ogv` targets + durations; 15 `.ogv` files exist under `game/assets/ue/videos/`. **But no player:** grep `VideoStreamPlayer|VideoStream` in `game/src/` = 0 hits (only doc comments). `tutorial_ui.gd:35-38` admits it: *"Playback stays blocked (no VideoStreamPlayer in the port yet), which is why the ids are only used for the [ VIDEO ] marker"*; `:85-89` SplashScreen *"has no FileMediaSource… No port consumer plays it"*. The `[ VIDEO ]` PORT_VIDEO marker (`:59-68` `VIDEO_ROW_IDS`, 6 row→video bindings) renders only for body-less rows — *"today every such row has prose, so zero are rendered"* (`:56-58`).
- `tutorial_text.gd` (187 lines) is the strong part: resolves `<img id=".."/>` via `DT_RichTextInputs` (15 ids) + `InputGlyphs`, and `<Highlight>/<Danger>/<Special>/<Noise>` via `DT_RichTextStyleSheet_FTUE` (#00D8CC/#BD1F1F/#D0AA4E/#6195FF), with counted fallbacks. KEEP.
- `DA_Tutorial_*` (TATTutorialScript ×7) is NEEDS-PRODUCER per unparsed86:85 — `parse_clues.py:570` reads only `DA_Tutorial_Test.json` clue facts; the step engine (`BP_TutorialAction_PlayFairyVO`, `ShowInfographic`, `TATTutorialCondition_AllOf`) has no producer and no gd consumer. The FTUE_P entry problem (SUMMARY.md:79-87) blocks live proof anyway.

Closer: T04 FTUE lane owns `DA_Tutorial_*` producer; T09 Wave-2 adds one `VideoStreamPlayer` surface in `tutorial_ui.gd` bound to `VIDEO_ROW_IDS` (fail-pre test: body-less row shows marker, no player → blank).

## T09-04 — `contract_table_ui` / `ledger_ui` / `mission_prep_ui` / `post_match_ui` vs `DA_PostMatchFeedbackTips` → **KEEP (screens, data-driven); PORT-MISSING (`DA_PostMatchFeedbackTips` tips)**

Evidence:
- `DA_PostMatchFeedbackTips.json` (`extracted/json/UI/PostMatch/`): `Tips` array has **exactly 1 entry** — `TipText` GUID `21A42C9E4DCDC15E56842D95CDCD7225` = *"Thick as Thieves is a game of stealth, where reckless behavior is punished ruthlessly. Stick to the shadows and stay quiet."* + `TipSprite S_ToolAbility_Mask_BreakInvisibility`. Grep `PostMatchFeedback|FeedbackTip` in `game/src/` = 0 → no consumer, no producer (unparsed86:77 NEEDS-PRODUCER). The tip text *does* exist in the locres (`en.csv` sources.json hash `21A42C9E…`), so it can surface today only if code asks for it by GUID — nothing does.
- `post_match_ui.gd` (1,124 lines) is otherwise authored-clean: copy from `ST_PostMatch` (71 rows) + `ST_Screens`, XP weights from `Progression.xp_award`, one labelled port string `PORT_XP_EARNED` (no authored total row). `hud.gd:3300` notes the old invented *"CONTRACT COMPLETE / …"* panel was replaced by `ST_Screens.PostMatch` rows.
- `contract_table_ui.gd` (779) reads `GameData.contracts`; `ledger_ui.gd` (1,350) reads the unlock catalog and **fails closed** when empty (`_journal_notice`/`_market_notice`, PORT COPY labelled — the invented six-contract fallback was deleted, header cites audit 02). `mission_prep_ui.gd` (1,824) carries one `PORT_DECISION` at `:179` (1280×720 render floor, *"no such pin in BPUI_MissionLobby"*) and two **hardcoded location descriptions** (`LOC_OLD_MANOR_DESC`, `LOC_GUILDHALL_DESC` consts at file top) instead of StringTable rows — see hardcoded list.

Closer: tiny producer `parse_postmatch_tips.py` emitting the single tip (+sprite) into `post_match_ui` rotation; or Wave-2 decision that 1 tip is not worth a rotation (then DELETE the DA from scope with this proof).

## T09-05 — `ping_radial_ui` vs `DA_PingSystemInfo` + `DA_TATRadialSettings` → **REWRITE (data-driven producer)**

Evidence:
- `ping_radial_ui.gd` (99 lines) hardcodes everything today: 3 sectors (`QUESTION ? / X / ALERT !`, dividers **150°/270°/30°**), `r_out 98.0 / r_in 34.0`, `COLORS` = `[(0.62,0.72,1.00),(0.75,0.78,0.88),(1.00,0.82,0.45)]`, highlight wedge `±58°`. `hud.gd` delegates (`:1149-1151`, `:3094`, `:4615-4979`) and sizes labels from `PingRadialDraw.COLORS[i]` (`:3124`).
- Shipped data (`extracted/json/UI/PingSystem/DA_PingSystemInfo.json`, OSEPingSystemInfoAsset): **19 `PingInfo` entries** (`PingSystem.Context.Go/Enemy/Looting/Attacking/Going/Trap.Mechanical/Watching/Suspicion/…`), each with ST_Social name (`Ping.Here "Here"`), sprite (`S_ping_here`), authored `Color` hex (Enemy `C03D42`, Going `D250AA`, Trap `` `FFAC00` ``), `NumSimultaneousAllowed`, `MaxRange 9999999.0`, `ShowInMenu` flags (14 true / 5 false in sampled order); plus `SprayPages` (1), `SpriteTextures` (4), `PingResponseInfo` (Affirmative→`Ping.Yes "Yes"`…). `DefaultSingleInputPingTag = PingSystem.Context.Going`, `DefaultDoubleInputPingTag = …Enemy`.
- `DA_TATRadialSettings.json` (OSERadialSettingsAsset): `DirectionalInput IA_Radial_Directional`, `CancelInput IA_Radial_Cancel`, page/select actions, `GamepadAnalogStickRetractionDeadzone 0.25`. Grep for both DA names in `game/src/` = 0 (matches unparsed86:49-50 *"data hardcoded"*). The 3-sector wheel is a *subset* presentation (single/double-tap pings promoted to a wheel?) — the mapping from 19 contexts → 3 sectors is **not verified** anywhere in-repo.

Closer: producer emitting `ping_system.json` (contexts, colors, sprites, ShowInMenu, caps) + `radial_settings.json` (deadzone/actions); Wave-2 rewires `ping_radial_ui` to data, keeping the 3-sector geometry only if a dump/BP proves the single-input subset. Needs the BPUI_PingSystemRadial_Ping dump read (extracted, unparsed this pass).

## T09-06 — `wardrobe_ui` (1,947 lines) / `unlock_catalog` vs `DA_CharactersMetadata` → **KEEP `unlock_catalog`; REWRITE wardrobe defaults (transcription → producer)**

Evidence:
- `unlock_catalog.gd` (328 lines) is the model citizen: reads `gameplay/unlocks.json` (`tat2.unlock_catalog/1`), asserts `EXPECTED_ENTRIES 68` (tools 7 / guild_perks 7 / spider_cosmetics 28 / chameleon_cosmetics 26), fails closed, *"Nothing in this class invents a price"*. Both `ledger_ui` and `wardrobe_ui` consume it. KEEP.
- `DA_CharactersMetadata.json` (`extracted/json/Character/Player/`, TATCharactersMetadata, unparsed86:68 CONSUMED-UNVERIFIED): `Characters[]` keyed `ETATCharacter::Character1…`, each with `LocalizedName/Description` (ST_BlackMarket `Thief.Chameleon.Title "The Chameleon"`, description *"…Unlocked in Contract 3."*), `AbilityLoadoutConfig.LoadoutSlotBlocks`, `ToolLoadoutConfig.AvailableLoadout/DefaultLoadout`. No producer (grep tools/parse = 0 per unparsed86); values are **transcribed** into `thief_character.gd:6,9,651,660,4975`, `save_system.gd:124`, and `wardrobe_ui.gd:248-258` (`_default_slots()`: *"Authored defaults (DA_CharactersMetadata): Spider Zipwire + Smoke, Chameleon Glamour + Smoke… out[1] = \"smoke_bomb\""* — slot 2 hardcoded, slots derived from `_signatures()`).
- Wardrobe's own authored grounding is otherwise strong: slot model remapped to `LoadoutToolButton_{primary,slot1,slot2,vistara}` (header, BPUI_CharacterCustomization dump), 18/18 Chameleon head rows mapped to Cotter meshes, outfits from `DT_CharacterOutfitsMetadata.json`.

Closer: producer `characters.json` from `DA_CharactersMetadata` (names/descriptions/loadout blocks); wardrobe + thief_character read it, deleting the `:248` transcription and `thief_character.gd:6,9` cites. Regression: mutate DA default in fixture → wardrobe default follows.

## T09-07 — `DA_UIColorsData` SemanticColorPalettes vs hardcoded colors → **PORT-MISSING (producer + theme wiring)**

Evidence:
- `extracted/json/UI/Data/DA_UIColorsData.json` (TATUIColorsData, unparsed86:86): **4 semantic palettes**, each Light/Dark hex — Success `8BFF92`/`4D9754`, Error `FF8773`/`AF423A`, Caution `F9F7AA`/`B39F4A`, Processing `85CCE2`/`438FAC`.
- Grep `UIColorsData|SemanticColorPalette|ColorPalettes` in `game/src/` = **0**. The port theme `art_nouveau_theme.gd` (779 lines, 81 `Color(`) centralizes tokens (`TEAL`, `GOLD`, `IVORY`, `PINK_LOCKED`, `GREEN_COMPLETED`, `RED_INSUFFICIENT`, touch tokens…) but **self-documents as port-authored**: *"no UE cooked source exists, so the theme file is the source of truth"* (P2-1 token block) and touch alphas *"port-authored for finger-target legibility (HARD_LIMIT 5.2 class)"*. Remaining inline color sites: `hud.gd` 142, `map_clues_overlay.gd` 25, `wardrobe_ui.gd` 20, `mission_prep_ui.gd` 16, `main_menu.gd` 13, `ledger_ui.gd` 12.
- Semantic roles in-port are named ad hoc (`GREEN_COMPLETED/PURCHASED`, `RED_INSUFFICIENT`, `PINK_*`) rather than bound to the shipped `UI.ColorPalettes.*` tags. Whether any shipped screen actually keys off these 4 palettes (vs. BP owning them in C++) is **not verified** — the DA exists, so *something* consumed it in UE.

Closer: producer `ui_colors.json` (4 palettes × Light/Dark); theme exposes `semantic(tag, dark)`; Wave-2 maps `GREEN_*/RED_INSUFFICIENT/PINK_*` onto Success/Error/Caution and proves or retires each former inline site. If no screen binds them, record DELETE with the grep proof above.

## T09-08 — City-map: `map_clues_overlay` / `map_boundaries` vs `DA_MapActorSprites` + `DA_TransientMapActors` → **PORT-MISSING (both producers)**

Evidence:
- `DA_MapActorSprites.json` (`extracted/json/Gameplay/WorldMap/`, TATMapSpriteDataAsset, unparsed86:72): `SpriteTable` = **23 entries** (`MapSprite.Player` → `S_Glyph_PlayerOnMap`, color `65FFFE`, size 75; `…PlayerAllied 5EFF3F`; `EscapeRoute.Open/Summonable/Taken`; `MajorLoot` → `S_LootItem_Talisman_02`, `E8BC00`, size 100; `LootStash.Open/Closed`; `AmmoStation`; …). Grep `MapActorSprites|SpriteTable` in `game/src/` = 0.
- `DA_TransientMapActors.json` (TATTransientMapActorDataAsset, unparsed86:84): **1 entry** — `TransientMapActor.PlayerKO`, `GeneralAreaRadius 350.0`, `GeneralAreaColor FFCE00`/`Alternative FFFFFF`, `UpdateGeneralAreaFrequency 10.0`, `DefaultSpriteTag MapSprite.PlayerKO`. Grep in `game/src/` = 0.
- Port side: `map_clues_overlay.gd` (980 lines) hardcodes `FLOOR_TABS`/`ALL_TABS`, parchment/paper tokens (`PARCHMENT_CREAM`, `INK_DARK`…), blur shaders; its one `PORT_DECISION` (`:11`) keys AUTO floor-follow off `MapBoundaries.label_source` strings (`"First Floor"/"Second Floor"/"Rooftop"/"Basement"`). `map_boundaries.gd` (220 lines) is a correct reader for authored `TATWorldMapBoundary` actors (13 across Guildhall/OldManor/FTUE/ThievesDenTest, `BoxExtent` class-default 100 cm reasoning) — **but the generated `*.tatlevel.json` carries no `map_boundaries` array today** (header: *"returns an empty array today, which the HUD reports as fallback (the player-centred 64 m window is the port's labelled stand-in)"*; producer contract is an unlanded `parse_tables` patch). Map markers therefore have neither authored boundaries nor authored sprites.

Closer: two small producers (`map_sprites.json` 23 rows, `transient_map_actors.json` 1 row) + the `map_boundaries` emitter in `parse_tables.py`; overlay consumes sprite tag/color/size instead of procedural glyphs. The 64 m fallback window must be labelled PORT (expansion-shaped stand-in) or removed once boundaries land.

## T09-09 — `umg_layout_builder.gd` vs BP_MapNode UMG/timeline dumps → **KEEP-as-library; PORT-MISSING (runtime wiring)**

Evidence:
- `umg_layout_builder.gd` (145 lines): faithful `tat2.umg/1` consumer — `TYPE_MAP` (15 types: CanvasPanel→Control, VerticalBox→VBoxContainer, TextBlock→Label…), `unsupported_types()` fail-visible, docstring: *"never invents layout… must never be asked to build a reference-only layout expecting full parity"*. `tools/parse_umg.py` exists and generated **225 layout JSONs** under `game/data/generated/ui/layouts/` + `layout_dispositions.json` (66 consumable / 159 reference_only / 147 widget types).
- **Zero runtime consumers**: grep `umg_layout_builder` across `game/src/` returns only its own header comments; the sole preload is the probe `game/tests/probe_umg_441.gd:18`, and `run_tests.gd:12148` asserts the census (*"225 layouts, 1,982 widgets… 66 consumable layouts built by umg_layout_builder"*). Every shipped screen (`main_menu`, `settings_ui`, `hud`, …) hand-builds its Control tree instead.
- `BP_MapNode` lives at `extracted/json/UI/CityMap/BP_MapNode.json` (with `BP_CityMap.json`, `BPUI_MapPreview.json`); by-widget disposition lookup for `BP_MapNode` returned `None` in this audit (**not verified** why — key naming vs. parse coverage is a Wave-2 question; neighboring `BPUI_MapToolDisplay` = `reference_only`, unsupported `BPUI_MapLegend_C, BPUI_MapTool_CluesPage_C, BPUI_MissionTimeRemaining_C`).

Closer: Wave-2 either (a) wires the builder into one screen (suggest `loading_screen`/`BPUI_LoadingScreen`, cheapest consumable) behind a parity screenshot test, or (b) DELETEs builder+generated layouts as dead pipeline weight with the zero-consumer grep as proof. Keeping an unused 225-file generated tree indefinitely is the worst option.

## T09-10 — Localization: StringTables ×54 vs generated csv; LevelSequence ×3 → **KEEP (localization pipeline); DELETE (LevelSequence from port scope)**

Evidence:
- StringTables: `extracted/json/StringTables/` = 54 JSON (36 top-level incl. `ST_HUD, ST_Screens, ST_Settings, ST_PostMatch, ST_Metagame, ST_Tutorial*, ST_Toasts` + `Clues/Missions/Objectives/Quests` subdirs); generated copy `game/data/generated/tables/StringTables/` = **54 JSON** (counted this pass, recursive). `ui_strings.gd` (200 lines) is the single reader: `table()/raw()` over the generated tables + `Loc` routing + expansion table `res://data/expansion/st_port.json` for port-only literals (header: *"54 generated StringTables (1,687 rows)"* — row count **not re-verified** this pass).
- `localization.gd` reverse-maps source→GUID from `en.csv` (4,082 lines), registers 8 shipped locales, deliberately *never returns a GUID*; header pins *"the pre-W9 3,404-key / 2,946-source dictionary"*. `en.csv` carries the structured keys (`ST_Metagame.JoinGame,Join Game` :2548) alongside raw GUID rows (`A95C9EE1…,Change Decoration` :692). Pipeline KEEP. (Note: `sources.json` in the same dir is a hash→source dump also consumed by parsers — not a runtime file.)
- LevelSequence ×3 (unparsed86:29 NOT-CONSUMED-PROVEN): `extracted/json/Maps/Guildhall/Sequencer/LS_Airship_Launch.json` (referenced by `Guildhall_Sequencer.json` in the same dump set), `extracted/json/Gameplay/Clues/LS_Electrotype_Booth_Interact.json` (`BindingReferences` → `SM_Clue`/`SM_Electrotype…`), `extracted/json/Art/Effects/LS_PlayerEscapedFade.json` (`MovieScene…Signature 994381B0-…`). Port proof: grep `LevelSequence|MovieScene` producers = 0 (`parse_tables.py` has none); no gd consumer; no sequence player exists (cf. T09-03, no `VideoStreamPlayer` either). These are cinematic side-channel assets, like the movies — the port has no consumer surface for any of the three.
- Verdict rationale: DELETE from port scope = stop generating/carrying them and record this lane's zero-consumer grep + unparsed86:29 as the proof. The one arguable exception is `LS_Electrotype_Booth_Interact` (a clue-interact animation bound to `SM_Clue`/`SM_Electrotype`) — if the electrotype booth needs its authored motion in Wave 2, port *that one* as a bespoke animation beat (T05/T08), not a generic LevelSequence player. `LS_Airship_Launch` (Guildhall airship cinematic) and `LS_PlayerEscapedFade` (fade) have no gameplay consumer at all.

Closer: T10 dead-code court ratifies DELETE; T05 confirms electrotype-booth motion source (BP vs LS) before Wave-2 spends anything.

---

## Hardcoded-data list (consolidated, Wave-2 burn-down order)

1. **Ping radial** — `ping_radial_ui.gd`: 3 sectors, dividers 150/270/30°, radii 98/34, `COLORS` triples. Source: `DA_PingSystemInfo` (19 contexts) + `DA_TATRadialSettings` (deadzone 0.25). *(T09-05)*
2. **UI semantic colors** — `art_nouveau_theme.gd` 81 `Color(` port-authored tokens + 290 inline sites elsewhere in `ui/` (worst: `hud.gd` 142). Source: `DA_UIColorsData` 4 palettes. *(T09-07)*
3. **Map sprites/transient actors** — `map_clues_overlay.gd` procedural markers, hardcoded floor tabs, 64 m fallback window. Source: `DA_MapActorSprites` (23 rows) + `DA_TransientMapActors` (1 row) + `TATWorldMapBoundary` actors (13). *(T09-08)*
4. **Wardrobe defaults** — `wardrobe_ui.gd:248-258` `_default_slots()` transcription (`out[1]="smoke_bomb"`), `thief_character.gd:6,9` cites. Source: `DA_CharactersMetadata` loadout blocks. *(T09-06)*
5. **Mission-prep location copy** — `mission_prep_ui.gd` `LOC_OLD_MANOR_DESC`/`LOC_GUILDHALL_DESC` literal consts. Source: StringTables (row existence **not verified** this pass — check `ST_Missions_*`/`ST_OldManor_map`).
6. **Settings ladders** — `settings_ui.gd` `RESOLUTIONS`, FOV 50–105, `TABS` const. Source: `BPUI_Settings_*` dumps + `ST_Settings` (labels already table-driven; ladders are port-canonical).
7. **Post-match tip** — absent entirely. Source: `DA_PostMatchFeedbackTips` (1 tip). *(T09-04)*
8. **Tutorial videos** — ids bound by name inference (`VIDEO_ROW_IDS`), zero playback. Source: 15 mp4→ogv already converted. *(T09-03)*
9. **Prompt HOLD composition** — `[HOLD]` segment for take-type interactions not proven in loot path. Source: live D2E48/D2E50 + `ST_Interactables PromptTake*`. *(T09-01)*
10. **UMG layouts** — 225 generated, 0 runtime consumers. *(T09-09)*

## Top divergences

1. **Live `[F] [HOLD] TAKE PURSE` (£45) has no authored composition proof in-port** — hud renders whatever upstream sends; the `[HOLD]` prefix appears in-port only on LOCK/TAKEDOWN/PING prompts. (T09-01)
2. **19 authored ping contexts + responses + sprites vs a 3-sector hardcoded wheel** — the single biggest data-vs-code gap in UI. (T09-05)
3. **Map has neither authored boundaries (producer unlanded) nor authored sprites (no producer)** — two missing producers stack into one fallback-window screen. (T09-08)
4. **15 converted tutorial/intro movies, zero playback surface** — conversion pipeline done, player never built. (T09-03)
5. **225 UMG layouts generated, builder consumed only by a probe test** — pipeline output with no product surface. (T09-09)
6. **Semantic palettes shipped (`Success/Error/Caution/Processing`) but theme is self-declared port-authored** — 371 `Color(` sites, foundational ones documented as invented. (T09-07)

## Not verified (explicit)

- All runtime behaviour (no Godot run this lane; `tools/godot_locked.sh` untouched, per charter).
- `DA_Tutorial_*` step semantics; `BP_MapNode` disposition key absence; `ui_strings.gd` "1,687 rows" claim; mobile-touch absence in the full Steam manifest (searched `extracted/json/UI/` only); key-level usage of `ST_Metagame.JoinGame` / `PromptCompleteContract`; whether any shipped BP binds `DA_UIColorsData` palettes.
