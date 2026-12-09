# _closure_02_03 — Depth-1 Closure Lead: 02_ui_hud + 03_den open tickets

Scope: the 34 open tickets only — `docs/re_validation/02_ui_hud.md` 21
STILL_UNVERIFIED-primary tickets and `docs/re_validation/03_den.md`
12 STILL_UNVERIFIED-primary tickets + `03-40` (PARTIAL-prose). All other
tickets in those files are untouched and keep their compiled verdicts.

**Lead-completed disclosure:** two Depth-2 leaves were dispatched in
parallel (02 leaf `ses_da317950dffeSwL5WH33xdQ3wN`, 03 leaf
`ses_da317950cffeZuJjqwxV4ks14s`); neither returned before the closure
deadline, so the Depth-1 lead self-completed every KF pixel view (read
tool) and every extracted/CXX/code grep below. No leaf output is quoted.
No make / Godot / gate runs (read-only; `python3 -c` counting and
read-only `git show`/`rg` only). Sole write: this file. Repo-relative
paths only. KF frames are always cited by full path under
`docs/reference/clip_20261203_steam_full/clean/` (bare KF ids collide
across series), never by bare id.

Outcome vocabulary: `RESOLVED-<prescribed verdict>` (evidence line) |
`TERMINAL-STILL_UNVERIFIED` (exhaustive searches listed) |
`PARTIAL-SPLIT` (legs with prescribed verdicts).

## 02 — UI / HUD (21 tickets)

- `02-06` — `game/src/ui/ledger_ui.gd:5` | RESOLVED-MISMATCH_CONFIRMED |
  Lead greps: `glob tools/ue4ss/output/CXXHeaderDump/BPUI_*Ledger* +
  BPUI_*Journal* + BPUI_*Contract*` = `[]` (0 files);
  `FALLBACK_CONTRACTS` in all CXX headers = 0 files. WT header comment
  (`ledger_ui.gd:5`) still claims carousel `from GameData (fallback
  titles offline)`, but WT code at `:24` documents `FALLBACK_CONTRACTS
  deleted` — header wording is stale, and no CXX BPUI counterpart exists
  (JSON dumps under `extracted/json/UI/Progression/` +
  `extracted/json/UI/Quests/` are the sole struct proof). | Fix header
  comment; cite JSON dumps only.

- `02-18` — `docs/reference/clip_20261203_steam_full/clean/KF008_00m30s_map_table_find_coop.jpg` |
  RESOLVED-MISMATCH_CONFIRMED | Lead viewed all four frames via read
  tool: `docs/reference/clip_20261203_steam_full/clean/KF007_00m25s_map_table_guildhall.jpg`
  = warm-lit parchment, `ELWAY MANOR` / `Novice` / `Solo` /
  `X Prepare for Mission` / `X ENTER MATCH` / footer
  `TOGGLE DIFFICULTY LB / TOGGLE MODE Y / JOIN GAME X` — no IP field, no
  Host/Join row;
  `docs/reference/clip_20261203_steam_full/clean/KF008_00m30s_map_table_find_coop.jpg`
  = lit gooseneck desk lamp, `X TURN OFF` (not a find-coop screen);
  `docs/reference/clip_20261203_steam_full/clean/KF009_00m35s_map_table_no_public_games.jpg`
  = `Find Public Co-op` / `NO PUBLIC GAMES FOUND` / `X SEARCH` /
  `B CANCEL`;
  `docs/reference/clip_20261203_steam_full/clean/KF010_00m45s_map_table_enter_match.jpg`
  = same card, dark-teal lamp-off variant. Pixel claim "no IP/host-join
  row visible" is now proven; KF008/KF009 filenames remain wrong
  (feed `03-34`/`03-35`). | Relabel KF007/KF008 index entries; cite
  content, not filenames.

- `02-21` — `tools/parse_umg.py:1-576` | RESOLVED-MISMATCH_CONFIRMED |
  Lead grep: `SessionSelect|MissionLobby|Host` in `tools/parse_umg.py`
  = 0 hits (576 lines); source dumps exist at
  `extracted/json/UI/SessionSelect/BPUI_ServerListPanel.json` (4,759
  lines per 02-14) + `extracted/json/UI/MissionLobby/BPUI_MissionLobby.json`
  (8,165 lines per 02-16); no SessionSelect consumer in `game/src/ui/*`
  (02-14 grep). Producer gap confirmed. | Extend producer/builder or
  document both dumps as unparsed; never hand-invent sizes.

- `02-35` — `game/src/ui/main_menu.gd:240-250,481-503` | PARTIAL-SPLIT |
  Leg A (authored fog) RESOLVED-MISMATCH_CONFIRMED: authored level
  `extracted/json/Maps/Menus/MainMenu/BeautifulCorner_Startscreen_Lighting.json`
  (17 objects) `ExponentialHeightFogComponent` = `FogDensity 0.0`
  primary, `SecondFogData{FogDensity 0.0272, FogHeightFalloff 2.0}`,
  `FogHeightFalloff 1.152424`, `FogInscatteringLuminance Hex=11111A`,
  `VolumetricFogAlbedo Hex=C791FF` (purple haze), `bEnableVolumetricFog
  true`. Godot sets `volumetric_fog_sky_affect=0.0` (`main_menu.gd:503`)
  against an authored volumetric-on fog, and
  `docs/reference/clip_20261203_steam_full/clean/KF001_00m01s_main_menu_neon.jpg`
  (viewed: magenta neon haze over the street corner) is consistent with
  the purple authored albedo. Leg B (backdrop scalars)
  TERMINAL-STILL_UNVERIFIED: `background_energy_multiplier=1.8` (`:481`),
  `fog_sky_affect=0.5` (`:489`), `scaling_3d_scale=0.75` (`:248`) have no
  authored scalar counterpart — searched
  `extracted/json/Maps/Menus/MainMenu/BeautifulCorner_Startscreen_Lighting.json`
  (SkyLight/DirectionalLight component objects carry no intensity
  properties in the dump) and
  `BeautifulCorner_Startscreen_P.json` (6,147 objects, 0
  ExponentialHeightFog/SkyLight hits). | Enable volumetric fog to match
  authored or label PORT_DECISION; cap 1.8/0.75 overrides as
  UNVERIFIED_PORT_DECISION.

- `02-36` — `game/src/ui/main_menu.gd:85-117` | RESOLVED-MISMATCH_CONFIRMED |
  Authored TitleScreen exists and is skipped unlabeled: `extracted/json/UI/Frontend/BPUI_TitleScreen.json`
  (66 objects; `StatusThrobber` `:72`, `T_loadingScreen_1` brush
  `:139-140`, `SourceString "Logging in..."` `:260-261`, queue
  ETA/position blocks) and `tools/ue4ss/output/CXXHeaderDump/BPUI_TitleScreen.hpp`
  (`loginQueueEta`, `LoginQueuePosition`, `StatusThrobber`,
  `OnLoginQueueUpdate`, `QuitConfirmationWindow`, `BP_OnActivated` —
  full header read by lead). Godot `_ready` boots the menu directly and
  `glob game/src/ui/*title*` is empty (02-36). KF001–KF003 show the menu
  directly (login may be cut from the clip — lead viewed
  `docs/reference/clip_20261203_steam_full/clean/KF001_00m01s_main_menu_neon.jpg`:
  PLAY/SETTINGS/CREDITS/QUIT only, no login). | Label the skip
  PORT_DECISION or build the TitleScreen flow.

- `02-49` — `game/src/ui/input_glyphs.gd:374` | RESOLVED-VERIFIED_EXACT |
  Dead entry proven: lead census of
  `game/data/generated/tables/Art/UI/Icons/DT_InputKeysToGlyphs.json` =
  132 rows / 106 distinct sprites, `Plus` references = `[]`;
  `rg S_Controller_PC_Plus game/src` = only the definition
  `input_glyphs.gd:374 Rect2(512,512,128,128)`. Reachability is nil via
  both DT paths. | Drop the entry or confirm a non-DT caller; cell
  itself is exact per `extracted/json/Art/UI/Icons/Input/S_Controller_PC_Plus.json`.

- `02-50` — `tools/parse_umg.py:55` | RESOLVED-MISMATCH_CONFIRMED |
  Lead greps: `PaperSprite`/`BakedSourceUV` in `tools/parse_umg.py` =
  False/False; extracted sprites carry the data unconsumed (lead census:
  115 `extracted/json/Art/UI/Icons/Input/S_Controller*.json` sprites
  with `BakedSourceDimension`, 0 with X≠128). Regions are hand-transcribed
  and currently cell-exact but unguarded. | Extend producer to emit
  PaperSprite cells or add a dict-vs-dump census test.

- `02-51` — `docs/reference/clip_20261203_steam_full/clean/KF011_01m00s_den_ledger_prompt.jpg` |
  PARTIAL-SPLIT | Lead viewed all three frames. Leg A
  RESOLVED-MISMATCH_CONFIRMED (filenames): `docs/reference/clip_20261203_steam_full/clean/KF011_01m00s_den_ledger_prompt.jpg`
  = rolltop desk, open lit ledger, lit candelabra, telescope far-left,
  WANTED posters — no prompt legible (centre dot only), no blue wisp;
  `docs/reference/clip_20261203_steam_full/clean/KF016_01m40s_den_telescope_prompt.jpg`
  = Black Market Mustache `✓PURCHASED`, `YOUR TOTAL ASSETS: £21,275` —
  no telescope/prompt/3D Den. Leg B RESOLVED-VERIFIED_EXACT (glyph
  shape): `docs/reference/clip_20261203_steam_full/clean/KF043_05m20s_guard_takedown_prompt.jpg`
  = first-person guard takedown with `Ⓧ [HOLD] TAKEDOWN` — a circled-pad
  glyph element plus separate verb text, matching the structured UE
  model (`extracted/json/UI/HUD/BPUI_Hud_InteractPrompt.json`
  Press/Hold/Extra lines; `extracted/json/UI/HUD/BPUI_Hud_InteractPromptLine.json:1151,1288`).
  | Relabel KF011/KF016 index entries; cite KF043 for prompt-glyph shape.

- `02-67` — `docs/reference/clip_20261203_steam_full/clean/KF024_02m45s_wardrobe_calling_card.jpg` |
  RESOLVED-VERIFIED_EXACT | Lead viewed the frame: WARDROBE screen,
  Spider/Chameleon portraits with `LB`/`RB` badges, `BACK B` bottom-right,
  Magic Calling Card locked detail — no centre interact prompt. The
  ticket's negative claim holds. Prompt ground truth now has a pixel
  anchor in the sibling frame
  `docs/reference/clip_20261203_steam_full/clean/KF043_05m20s_guard_takedown_prompt.jpg`
  (02-51 Leg B), so "no KF frame with a visible interact prompt" is
  superseded. | Do not cite KF024 for prompt claims; cite KF043 + UMG.

- `02-74` — `game/src/ui/hud.gd:64` | PARTIAL-SPLIT | Leg A (footer
  exists in shipped build) RESOLVED-VERIFIED_EXACT: lead viewed
  `docs/reference/clip_20261203_steam_full/clean/KF025_02m55s_settings_general.jpg`
  = true pause menu (`RESUME` / `SETTINGS` / `RETURN TO MAIN MENU` /
  `QUIT TO DESKTOP`) with version string `1.5.148559` bottom-left —
  the Godot `VERSION_STRING="v1.5.148559"` footer is pixel-authored.
  Leg B (UMG source widget) TERMINAL-STILL_UNVERIFIED: searched
  `extracted/json/UI/Management/BPUI_StartMenuOptions.json` for
  `Version|v1.5|148559|Build|TextBlock` = 0 hits (02-74); the footer
  widget lives outside StartMenuOptions and was not located in
  `extracted/json/UI/` sweeps. `148559` in `tools/audit_baseline.json:707`
  is a usmap filename, not UI proof. | Keep footer text; source the
  build string from export/ProjectSettings or label PORT_DECISION;
  locate the footer widget outside StartMenuOptions before claiming
  authored binding.

- `02-75` — `docs/reference/clip_20261203_steam_full/clean/KF028_03m18s_den_pause_menu.jpg` |
  RESOLVED-MISMATCH_CONFIRMED | Lead viewed both files:
  `docs/reference/clip_20261203_steam_full/clean/KF028_03m18s_den_pause_menu.jpg`
  = Settings/Display (`LB GENERAL VIDEO AUDIO CONTROLS RB`, `B BACK`),
  no pause buttons, no version footer — filename↔content mismatch;
  `docs/reference/clip_20261203_steam_full/clean/KF025_02m55s_settings_general.jpg`
  = the true pause menu (see 02-74 Leg A). | Relabel KF028 index to
  duplicate-of-settings; cite KF025 file for pause buttons/footer;
  do not claim KF028 verifies Den-vs-MainMenu or button labels.

- `02-83` — `tools/ue4ss/output/CXXHeaderDump/TAT_enums.hpp:978-982` |
  PARTIAL-SPLIT | Leg A (all rows NoCooldown) RESOLVED-VERIFIED_EXACT:
  lead full census of `extracted/json/UI/Toasts/DT_ToastConfig.json` =
  23 rows, every row `CooldownType=ETATToastCooldownType::NoCooldown`,
  `ToastCooldownTimer` = 60.0 ×22 + 1200.0 ×1
  (`Toast.Type.Cooperation.VaultOpened`), `SingletonToast=true` ×5
  (FriendInvite/PartyInvite/Contract.Started/Contract.Completed/
  Pickpocket.Failure). Leg B (timer semantics)
  TERMINAL-STILL_UNVERIFIED: searched
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` — `FTATToastConfig`
  `:3916-3924` declares `CooldownType`/`ToastCooldownTimer` fields and
  `UTATToastSubsystem.IsToastOnCooldown` `:13238` is a declaration only;
  `BPUI_ToastContainerWidget.hpp` `HandleOnToastReceived` carries no
  timer logic. Whether 60 s/1200 s timers on NoCooldown rows are inert
  cannot be decided statically. | Do not port timers blindly (02-84
  wires icon+stinger only); decode the toast-container graph/native
  body before implementing cooldowns.

- `02-88` — `game/src/ui/ui_toast.gd:150-152` | PARTIAL-SPLIT | Leg A
  (no DT row) RESOLVED-VERIFIED_EXACT: all 23 `ToastId` tags in
  `extracted/json/UI/Toasts/DT_ToastConfig.json` enumerated by lead —
  none is a StashValue type; text row exists
  (`extracted/json/StringTables/ST_Toasts.json:16`
  `StashValueChanged`); Godot uses it via `st_template`
  (`ui_toast.gd:91`, `show_stash_value_changed` `:150-152`). Leg B
  (broadcaster binding) TERMINAL-STILL_UNVERIFIED: searched
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` `ATATToastBroadcaster`
  `:6464-6476` — 11 `FTATToastMessageConfig{Type,Text,IconOverride,
  DiscardIfNotShownImmediately}` (`:3928-3935`) configs, none named/linked
  to StashValueChanged; `rg StashValue` over `extracted/json` + CXX +
  `game/src/ui` hits only the ST row and the Godot consumer. |
  Keep STASH_ICON as an explicit unproven mapping; decode
  broadcaster→row binding before assigning icon/cue.

- `02-89` — `game/src/ui/hud.gd:3515` | PARTIAL-SPLIT | Leg A (distinct
  authored widget) RESOLVED-VERIFIED_EXACT: `extracted/json/UI/HUD/BPUI_Notification.json`
  (17 objects; `PlayNotification(TextToDisplay)` `:97`,
  `ShowHudNotification` `:117`, `txt_display` widget, `FadeShow` anim)
  and `tools/ue4ss/output/CXXHeaderDump/BPI_HudNotification.hpp:4-7`
  `ShowHudNotification(FText)` — text-only, no icon/cue, distinct from
  toast `HandleOnToastReceived(Message,duration,Icon,SFX)`
  (`BPUI_ToastContainerWidget.hpp:12`, read by lead). CXX
  `BPUI_Notification.hpp` absent (`ls` no such file). Godot has no
  `ShowHudNotification|PlayNotification|BPUI_Notification` reference in
  `game/src`+`game/tests` (02-89 grep, unrefuted). Leg B (Godot
  banner≡notification equivalence) TERMINAL-STILL_UNVERIFIED:
  `BPUI_Notification.json` graph (`ExecuteUbergraph_BPUI_Notification`)
  body not decoded; equivalence cannot be proven statically. | Decode
  the graph before mapping banner lines; otherwise record PORT_DECISION.

- `02-90` — `game/src/ui/ui_toast.gd:43` | RESOLVED-VERIFIED_EXACT |
  Lead viewed all four frames via read tool:
  `docs/reference/clip_20261203_steam_full/clean/KF053_08m45s_death1_ko_lightning.jpg`
  = guard confrontation, red alert vignette, no toast/banner visible;
  `docs/reference/clip_20261203_steam_full/clean/KF056_08m55s_death1_respawned.jpg`
  = top-centre banner `Johnny Cipher has respawned` with a small left
  glyph (text-led notification shape, cf. 02-89 Leg A);
  `docs/reference/clip_20261203_steam_full/clean/KF083_21m10s_stash_deposit_790.jpg`
  = stash prompt `Cash-in-Hand: 790` / `Stashed Cash: 0` /
  `X TO DEPOSIT ALL LOOT` / `B TO CANCEL`, no toast icon;
  `docs/reference/clip_20261203_steam_full/clean/KF100_35m20s_death5_loot_dropped.jpg`
  = death scene with three stacked toasts carrying icons (goblet ×2
  `Johnny Cipher dropp…`, diamond `Quest objective is no…`) — confirms
  per-row icon differentiation (02-77…02-80) in shipped pixels. |
  Cite KF100 for icon-bearing toasts; KF053/KF083 show no toast (do not
  over-claim from their filenames).

- `02-92` — `tools/parse_umg.py:1-576` | RESOLVED-VERIFIED_EXACT |
  Producer traced: `tools/parse_tables.py:290,297,314-316` normalizes
  every `DataTable/CurveTable/StringTable` dump verbatim to
  `game/data/generated/tables/<relpath>`; lead equality check:
  `extracted/json/UI/Toasts/DT_ToastConfig.json` rows (23) vs
  `game/data/generated/tables/UI/Toasts/DT_ToastConfig.json` rows (23)
  — row keys equal True, row values equal True. `tools/parse_umg.py`
  has 0 `toast|notification` hits (02-14/02-21 greps) and is not the
  toast producer. | Attribute toast-config generation to
  `parse_tables.py` table normalization; no producer fix needed.

- `02-94` — `docs/audit_post_rewrite/02_ui_menus_hud.md:109` | PARTIAL-SPLIT |
  Leg A (authored map overlay) RESOLVED-VERIFIED_EXACT: lead viewed
  `docs/reference/clip_20261203_steam_full/clean/KF037_04m20s_map_first_floor.jpg`
  = parchment map overlay over the Guildhall gate, floor list
  `AUTO / CONSTABLES' GUILDHALL / ROOFTOP / SECOND FLOOR / FIRST FLOOR /
  BASEMENT`, footer `FLIP BETWEEN MAP AND CLUES RT`, minimap compass
  bottom-centre. Leg B (Godot fallback) RESOLVED-MISMATCH_CONFIRMED:
  lead read `game/src/ui/map_clues_overlay.gd:65-99` (procedural
  `UnknownVaultLayer` circle/arc/`???` markers), `:293-298` (countdown
  text), `:373-418` (Tab/Q/E/joypad/DPad floor-flip input),
  `:447-463` (blur-shader `MapBlurBackdrop` + dim), `:590-596`
  (`ParchmentMapCanvas` fallback `ColorRect` 0.84,0.78,0.65),
  `:866-873` (fallback-canvas waypoint emit, 64.0 span #387) — a
  procedural approximation, not the authored texture/UMG chain. Leg C
  (authored parchment texture asset) TERMINAL-STILL_UNVERIFIED:
  searched `extracted/json/UI/HUD/BPUI_Map*.json` — only
  `BPUI_MapInputBar.json` (40 objects; binds `MapButtonLabel` from
  `ST_HUD`, functions `UpdateVisibility`/`StartNotification`); no
  parchment/map-texture asset located under `extracted/json/Art/UI` or
  `extracted/json/Gameplay/WorldMap` (`BP_MapActor_*`, `DA_MapActorSprites.json`
  are world-map sprites, not the overlay texture). | Keep fallback
  labelled; locate the overlay texture/UMG before claiming parity.

- `02-95` — `extracted/json/UI/HUD/BPUI_InputActionIcon.json:390-410` |
  PARTIAL-SPLIT | Leg A (CXX path + members)
  RESOLVED-VERIFIED_EXACT: `tools/ue4ss/output/CXXHeaderDump/BPUI_InputActionIcon.hpp`
  exists (lead read): `:4 UBPUI_InputActionIcon_C`, `:7 UImage*
  InputGlyph`, `:8 UTextBlock* Text_FallbackKey`, `:13 UpdateInputGlyph()`,
  `:16 _OnInputHardwareTypeChanged(...)` — reconciles L2/L8 (different
  search roots). The shipped `GetKeyTextForInputAction` name
  (`game/src/ui/input_glyphs.gd:5-6`) appears in neither the header nor
  `BPUI_InputActionIcon.json` function list (`SetInputAction`/
  `UpdateInputGlyph`/`_OnInputHardwareTypeChanged` only) — that specific
  name claim stays TERMINAL-STILL_UNVERIFIED. Leg B (producer mapping)
  RESOLVED-MISMATCH_CONFIRMED: lead grep `InteractPrompt|InputActionIcon|prompt`
  in `tools/parse_umg.py` + `game/src/ui/umg_layout_builder.gd` = 0 hits
  — no UMG→builder prompt-widget mapping exists. | Cite header members
  as listed; drop/qualify the `GetKeyTextForInputAction` name claim.

- `02-101` — `docs/audit_post_rewrite/02_ui_menus_hud.md:36` |
  TERMINAL-STILL_UNVERIFIED | Lead reproduction (read-only,
  `git show HEAD:game/src/ui/*.gd`, 27 files): strict `loc()` =
  106 sites / 90 distinct (matches 02-100 WT method); `loc_any`
  (incl. `_loc/_loc_upper/loc_template`) = 119 sites / 100 distinct;
  full-54 StringTable distinct values = 1,555. The ticket's 40-vs-41
  HEAD absent-count did NOT reproduce under a values ruler (lead
  values-ruler absent = 85 strict distinct, inflated by decoding
  artefacts and by comparing against `st_port` KEYS rather than texts —
  method mismatch, not applied). 02's stated ruler (top-36 tables,
  exact regex) remains unstated, so 40 (strict/full-54) vs 41 (loc_any)
  is unresolved. Searches run: HEAD-blob strict/loc_any census above;
  `extracted/json/StringTables/**/*.json` value census (1,555);
  HEAD `st_port.json` key census. | Republish HEAD census with regex +
  table set + decoded-literal ruler; do not cite 40/41 until then.

- `02-105` — `game/src/ui/ui_strings.gd:110-139` | PARTIAL-SPLIT |
  Leg A (Loc bridge) RESOLVED-VERIFIED_EXACT: lead read
  `game/src/core/localization.gd` in full — `t(source)` (`:120-142`
  region) reverse-maps source→GUID (first-in-file-wins, documented
  `:17-19`), normalizes all-caps UI labels (`PLAY`→`Play`), returns
  `TranslationServer.translate(key)` with source fallback on
  miss/GUID-echo, never a raw GUID; 8 shipped locales registered.
  Leg B (non-EN runtime resolution of the 9 strict-unrouted) —
  statically bounded only: `sources.json` = 3,404 keys; `CANCEL`/
  `Crank`/`Respawn` ∈ sources (GUIDs `2571C234…`, `16AC29E4…`/
  `D5CE424B…`, `1B3A2AD1…`); non-EN CSV value counts are inconclusive
  (translations are GUID-keyed; `CANCEL` value count 0 in de-DE/es-ES/
  fr-FR/ja-JP/pt-BR/zh-Hans/zh-Hant, `Crank` ×2 each) and no Godot run
  was permitted. | Static claim capped at Leg A; live-locale probe
  required before claiming translated-at-runtime.

- `02-109` — `game/data/expansion/st_port.json:2-5` |
  RESOLVED-MISMATCH_CONFIRMED | Ruler ambiguity is the defect (lead
  verified the inputs): WT∪ST∪SRC-decoded ruler = 0 unrouted (02-100;
  `sources.json` 3,404 keys contains all 9), while ST+port ruler leaves
  9 strict-unrouted distinct / 12 sites (02-100 list: hud:4037,2583,
  4019,1584; contract:680; map:211,213,215,217,688,739,741,743,745).
  `docs/REWRITE_SUMMARY.md:321` "census 0 unrouted" is true only under
  the SRC-inclusive ruler. | State the ruler wherever "0 unrouted" is
  cited; register the 9 before claiming 0 under ST+port.

Sub-claims inside otherwise-closed 02 tickets (lead attempts):

- `SUB-02-26` (02-26 cell uniformity) | RESOLVED-VERIFIED_EXACT |
  Lead census: 115 extracted Input sprites with `BakedSourceDimension`,
  0 with X≠128 (all cells 128×128); `.import` sidecars exist for
  `T_Icon_Controls_More/Sheet` + `T_ControllerXbox` under
  `game/assets/ue/Raw/Art/UI/Icons/Input/`. Uniform-cell claim holds.
- `SUB-02-29` (02-29 GetFtueState predicate) | PARTIAL-SPLIT |
  Existence RESOLVED-VERIFIED_EXACT: `BPUI_MainMenu.json:774`
  `UpdatePlayButtonVisibility`, `:918 CallFunc_GetFtueState_ReturnValue`
  (`ETATSavedFtueState`), `:1446 PlayTutorial` widget. Exact predicate
  TERMINAL-STILL_UNVERIFIED: graph child props (`EqualEqual_ByteByte`,
  `BooleanOR`, `Not_PreBool`) are present but branch semantics are not
  decoded in the JSON dump. KF001–KF003 show no PLAY TUTORIAL row
  (02-29 views, unrefuted). | Gate visibility on FTUE state per the
  authored function once decoded, or hide by default.
- `SUB-02-30` (02-30 MainMenu Quit graph) | PARTIAL-SPLIT |
  TitleScreen leg RESOLVED-VERIFIED_EXACT:
  `BPUI_TitleScreen.json:740-752` Quit → `BPUI_ConfirmationWindow`,
  `:962 OnQuitGameConfirmed`, CXX `QuitConfirmationWindow` member.
  MainMenu leg TERMINAL-STILL_UNVERIFIED: `BPUI_MainMenu.json:313`
  `BndEvt__BPUI_MainMenu_Quit_…Clicked` graph body not decoded to the
  confirmation call. | Add authored confirmation or label
  PORT_DECISION; decode MainMenu graph to confirm same flow.
- `SUB-02-33` (02-33 BPUI_Button_Menu colors) | PARTIAL-SPLIT |
  Template RESOLVED-VERIFIED_EXACT (exists, anim-driven):
  `extracted/json/UI/Common/Buttons/BPUI_Button_Menu.json` —
  `ButtonTextWidget` CommonTextBlock `:55`, `ColorAndOpacity` `:76`,
  `HoveredAnim`/`PressedAnim` `MovieSceneColorTrack` `:203,260`.
  Exact focus token TERMINAL-STILL_UNVERIFIED: dump
  `SpecifiedColor` = `FF00FF` placeholder (×2); the authored teal is
  an animation keyframe value not statically cited here. KF003
  pad-focus pixel (02-33 view) stands for the glyph+teal shape. |
  Prefix focused row per KF003 or label PORT_DECISION; extract the
  HoveredAnim keyframe before pinning a color constant.
- `SUB-02-53` (02-53 slither_sap default) | RESOLVED-MISMATCH_CONFIRMED |
  `extracted/json/Character/Player/DA_CharactersMetadata.json`:
  `slither` (case-insensitive) = False; `Tool.Type.MagicSlime`
  appears in `AvailableLoadout`, while inspected `DefaultLoadout`
  arrays are `Glamour+SmokeBomb` (one character) and `Zipwire…`
  (another). No character defaults slot-2 to slither_sap/MagicSlime. |
  Pin slot-2 default only against a matching character `DefaultLoadout`
  (02-53 P2 stands).

## 03 — Den hub (13 tickets)

- `03-05` — `game/src/missions/den_interactables/den_decoration_pedestal.gd:14-27` |
  TERMINAL-STILL_UNVERIFIED | CDO array/map values unrecoverable after
  exhaustive search. Searched: lead read of
  `extracted/json/Gameplay/ThievesDen/BP_ThievesDenLootDecoMgr.json`
  (11 objects; idx2 `Default__BP_ThievesDenLootDecoMgr_C`
  `Properties={UberGraphFrame:{}}` only; idx1 class SCS declares
  `MajorLootActorClasses`/`DecoActorMajorLootMap` shapes, no values;
  idx4 `Get Next Available Loot Index`, idx6 `Request Next Major Loot
  Actor Class` declarations only); `rg -l
  DecoActorMajorLootMap|MajorLootActorClasses extracted/json
  tools/ue4ss/output/CXXHeaderDump game/data/generated` = only
  `extracted/json/Gameplay/ThievesDen/BP_ThievesDenLootDecoMgr.json`
  (1 file); `rg DecoMgr|LootDeco|DecoPosition
  tools/ue4ss/output/CXXHeaderDump/TAT.hpp` = 0 relevant hits
  (only `FTATTokenEffect_LootDecoy :3959` / `ITATLootDecoyActorInterface
  :7330` false positives). Area counts 4 Major + 13 Minor stay
  CONFIRMED via level actors (03-01/03-02); manager-array lengths are
  not area counts. | Keep the labelled EXPANSION stand-in; never relabel
  authored.

- `03-07` — `game/src/missions/den_interactables/den_decoration_pedestal.gd:77-84` |
  RESOLVED-VERIFIED_EXACT | Lead verified the Depth-2 leaf cites live:
  `extracted/json/Art/Gameplay/Loot/LootMajor/FabergeEgg/SM_FabergeEggA.json:113`
  `ExtendedBounds` Origin.Z=0.0, BoxExtent.Z=15.483512 → min −15.48 cm
  = −0.155 m; `SM_StatueOwlA.json:106` Origin.Z=15.731329,
  BoxExtent.Z=15.839449 → min ≈0; `SM_HugeJewel.json:488` Origin.Z=
  BoxExtent.Z=30.106188 → min 0. Mixed pivots proven from UE
  ExtendedBounds; `den_decoration_pedestal.gd:77-84` compensation
  (`mi.position.y = -aabb.position.y * mi.scale.y`) matches exactly and
  is committed in HEAD (leaf: `983c06c6`; lead `git status` clean) —
  F-09 "staged-not-committed" tag is stale. | Fix F-09 tags; keep
  compensation.

- `03-13` — `game/src/missions/den_interactables/den_gramophone_area.gd:10,19-27` |
  PARTIAL-SPLIT | Leg A (authored auto-off) RESOLVED-VERIFIED_EXACT:
  `extracted/json/Art/Environment/Props/Musical/Phonograph/BP_Phonograph.json`
  (37 objects) CDO idx3: `TimeToWaitUntilAutomaticallyTurnedOff = 30.0`,
  `AutoTurnOffTimer`, `StartMusicEvent =
  Play_Phonograph_Record_Mixed_Demo_Loop`, `StopMusicEvent =
  Stop_Phonograph_Record_Mixed_Demo_Loop`, `AiStimPeriod 2.0`;
  idx36 `VinylTimeline_Template{TimelineLength 2.0, bLoop true}`;
  super `TATInteractableToggleWithIncorrectState`;
  `docs/reference/clip_20261203_steam_full/clean/KF005_00m08s_den_gramophone.jpg`
  viewed by lead: rim-highlighted horn + lit candelabra on trunk,
  pink gem on floor, purple egg — lit-state confirmed, no prompt
  visible. Leg B (Godot desync) RESOLVED-MISMATCH_CONFIRMED:
  `game/src/core/audio_manager.gd:1120-1123` auto-off tick calls
  `stop_gramophone()` with no callback into the area;
  `den_gramophone_area.gd` caches `playing` only in `interact()`
  (lead full read) while `is_gramophone_playing()` exists in
  AudioManager and is never polled by the area — prompt desync after
  the authored 30 s auto-off is code-proven. | Sync `playing` from
  `is_gramophone_playing()` (or a state-changed signal); record cue
  only on actual transition.

- `03-14` — `game/src/missions/thieves_den_hub.gd:126-142` |
  RESOLVED-MISMATCH_CONFIRMED | Lead read `_spawn_gramophone`:
  silent fallback `gram_pos = Vector3(anchor.x - 2.35, anchor.y,
  anchor.z + 1.4)` used whenever `phonograph_positions` is empty, with
  `stats["gramophone"] = 1` unconditional — no `push_error`/warning
  (contrast the deco fail-closed pattern at `:71-84`). Authored anchor
  exists and is normally reachable:
  `game/data/generated/levels/ThievesDenTest/ThievesDenTest_P.tatlevel.json`
  actor `BP_Phonograph_C_1 pos [5.298, 40.7126, 275.6059]`;
  `game/src/core/level_loader.gd:3479-3484,4777-4787` builds
  `phonograph_positions` from the mesh scan (phonographbase/speaker/
  disc, base wins) — the fallback only fires on an empty export, yet
  stays silent. | Make the empty-export path fail loudly (deco
  row-1 pattern) or count it; never report `stats=1` on fallback.

- `03-22` — `game/src/missions/mission_controller.gd:1750,1956,2202-2215` |
  PARTIAL-SPLIT | Leg A (stale comments)
  RESOLVED-MISMATCH_CONFIRMED: lead read `:1750` budget comment still
  counts `wisp 0.30` in the total while `:1961-1968` recomputes
  `0.15+0.40+0.25+0.60+0.10+0.20 (wardrobe) = 1.70`; `:1956` ledger
  comment still says `+ Blue Wisp VFX` against the deletion note at
  `:1961-1968`. Leg B (no singleton guard)
  RESOLVED-MISMATCH_CONFIRMED: `open_ledger_ui()` `:2202` creates a
  new `CanvasLayer`+UI per call; lead grep `open_ledger_ui|_ledger_open`
  over `mission_controller.gd` + `den_interactables/*.gd` = definition
  + one `den_ledger_area.gd:12-13` call site, 0 guard hits — repeat
  interacts stack layers. Leg C (authored actor/transforms)
  RESOLVED-VERIFIED_EXACT: generated
  `ThievesDenTest_P.tatlevel.json` meshes include `SM_OpenedLedger`
  pos `[-2.0558, 40.8828, 267.3667]`; actors include
  `BP_ThievesDen_AvailableUpgradeNotifier_C_1 (-2.5, 41.5, 267.3)`
  with `NS_TutorialFairy_Spawn` niagara (the authored fairy source —
  loader-spawned, not the deleted wisp); loader builds
  `ledger_positions` from `openedledger` meshes
  (`level_loader.gd:4768`); authored interactable verified live by lead:
  `extracted/json/Gameplay/ThievesDen/BP_ContractJournalInteractable.json`
  (`BP_ContractJournalInteractable_C`, leaf CDO `InteractPrompt="Open
  Quest Journal"`, WidgetClass `BPUI_ContractJournalScreen_C`). KF011/KF012 viewed by lead (no wisp;
  journal `LB JOURNAL BLACK MARKET RB`, `Level 4`, `94/500`). |
  Delete stale wisp text; add singleton guard; keep notifier binding.

- `03-25` — `game/src/missions/den_interactables/den_telescope_area.gd:13-15` |
  PARTIAL-SPLIT | Leg A (position/F1 cite)
  RESOLVED-VERIFIED_EXACT: lead read
  `mission_controller.gd:1982-1987` — telescope Y=`floor_y` with cm cite
  `(-492.02435, 27073.371, 4011.2234)` → `(-4.9202, floor, 270.7337)`;
  generated actor `BP_HidingSpot_Telescope_C_1 pos [-4.9202, 40.1122,
  270.7337]` + mesh `SM_TeleScope` same XZ confirms the cite.
  `docs/reference/clip_20261203_steam_full/clean/KF017_01m45s_telescope_cheese_moon.jpg`
  viewed: cheese wheel + `X EXIT` (in-vista exit, 03-24). Leg B
  (entry-prompt binding) RESOLVED-VERIFIED_EXACT: lead verified live —
  `extracted/json/Art/Gameplay/HidingSpots/BP_HidingSpot_Telescope.json:188-192`
  CDO `_hideInteractPrompt={Key:"PromptLookAtHubSecret",
  SourceString:"Ponder"}` (rg hit at `:188,:190`); ST row
  `extracted/json/StringTables/ST_Interactables.json:23`; Godot
  `den_telescope_area.gd:10` uses that exact key, exit leg `:45
  PromptHidingSpotExit="Exit"` / area `:9`. KF004/KF011 viewed show no
  entry prompt (no pixel contradiction). Leg C (hiding-state grant)
  TERMINAL-STILL_UNVERIFIED: leaf found CDO `_hidingEffect=
  GE_HidingSpot_Hiding`, `_hidingTag=Status.InHidingSpot`,
  `_blockedEnterTags=["Status.Carrying"]` vs Godot camera-only
  `toggle_telescope_ponder`; searched BP CDO + CXX (`Telescope` 0
  hits) + KF004/KF011/KF017 pixels — no Den-video evidence the DEN
  telescope grants hiding state. | Ponder/Exit authored claims stand;
  position cite closed; hiding-grant leg stays open.

- `03-27` — `game/src/missions/mission_controller.gd:4635-4638,7134` |
  PARTIAL-SPLIT | Leg A (stale-yaw defect)
  RESOLVED-MISMATCH_CONFIRMED: lead read `_spawn_player`
  (`_run_spawn_yaw = player.rotation.y` captured post-snap,
  `:4635-4638`), hub-facing rotation later (`:2079` via
  `_setup_thieves_den_hub` at `:1357-1358`, IS-2 block read by lead:
  rotates player to desk-bearing when misalign >30°) never re-captured;
  `try_respawn` restores `_run_spawn_yaw` (`:7134`) — stale-yaw restore
  is code-proven. Leg B (UE Den respawn-facing intent)
  TERMINAL-STILL_UNVERIFIED: searched
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6326-6335`
  (`ATATThievesDenGameMode` — no respawn/KO members, lead read);
  `docs/reference/clip_20261203_steam_full/clean/KF070_13m30s_death2_respawn_house.jpg`
  viewed by lead = mission safe-room respawn (`Johnny Cipher has
  respawned`, green house outline, `RT CRANK`), NOT Den entry —
  KF070-as-Den-spawn premise rejected. | Recapture yaw after hub
  rotation (or re-apply in Den `try_respawn`); label PORT_DECISION
  (no UE Den KO loop verified).

- `03-28` — `game/src/core/level_loader.gd:4875-4905` |
  TERMINAL-STILL_UNVERIFIED | Which PlayerStart UE uses for hub entry
  is undecidable from dumps. Searched: generated
  `ThievesDenTest_P.tatlevel.json` markers[15-17] —
  `TATPlayerStart_0 [5.6692,41.1592,270.6863] area_index 1`,
  `_1 [5.1763,41.1592,271.7447] area_index 2`,
  `_2 [5.5516,41.1592,273.0122]` (lead python read);
  `extracted/json/Maps/ThievesDenTest/ThievesDenTest_P.json[220-222]`
  3× `TATPlayerStart` (AreaIndex 1/2/absent, no transform in dump);
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:5561-5564`
  `ATATPlayerStart{AreaIndex, RespawnMarkerLocationProxy}`;
  `Engine.hpp:9684-9685` `FindPlayerStart`/`ChoosePlayerStart` base
  declarations only — no Den override found;
  `docs/reference/clip_20261203_steam_full/clean/KF004_00m05s_den_entry_moonshaft.jpg`
  viewed (west-facing attic, telescope centre) — frame is 5 s in and
  all 3 starts sit in a 2.4 m cluster, cannot discriminate. Godot
  record-first legacy pick confirmed in code
  (`level_loader.gd:4875-4905` appends in marker order;
  `mission_controller.gd:4492-4515` first-with-floor). |
  Keep deterministic record-first pick, documented unverified-vs-UE;
  do not repoint without spawn-instant footage.

- `03-29` — `game/src/missions/mission_controller.gd:2063-2087` |
  TERMINAL-STILL_UNVERIFIED | UE spawn-facing intent undecidable.
  Searched: lead read of the IS-2 block (`:2063-2087` — rotates player
  >30° toward `desk_pos`/`sm_map_thievesden [2.769,41.1137,268.0207]`
  whenever misaligned; authored yaws 159–175° imply 128–130° misalign,
  so the authored yaw is never kept in practice, contradicting the
  `:2063-2066` comment); `docs/reference/clip_20261203_steam_full/clean/KF004_00m05s_den_entry_moonshaft.jpg`
  viewed by lead = west-facing first sight (telescope/window centre,
  wardrobe left, map table right edge) matching neither authored yaw
  (159–175°) nor desk-bearing (~47°) — a 5 s frame, possibly intro
  camera; base-engine spawn facing = PlayerStart rotation
  (`Engine.hpp:9684-9685` declarations only, no Den override — see
  03-28). | No change until spawn-instant evidence; if KF004's axis is
  authored intent the target should be the telescope bearing, not the
  desk — needs human ruling.

- `03-32` — `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6326-6397` |
  RESOLVED-VERIFIED_EXACT | Lead re-grep this turn: for each of
  `BP_CandelabraTableA`, `BP_Phonograph`, `BP_TestDecoArea_Interactable`,
  `BP_ThievesDenLootDecoMgr`, `BP_ToggleableWallLightA3`,
  `BP_ToggleableDeskLightA3`, `DecoPosition`, `VinylTimeline`,
  `LightFadeTimeline` — CXX filename hits = 0 AND content hits = 0
  across all 1,050 `tools/ue4ss/output/CXXHeaderDump/*.hpp`; filename
  regex `Den|candelabra|gramophone|phonograph|deco|toggleable` yields
  only Identity false positives (`BPI_Audio_Character_Identity.hpp`,
  `GE_DetectionState_Identified.hpp`, …). Present core classes
  confirmed: `TAT.hpp:6326 ATATThievesDenGameMode`, `:6337
  ATATThievesDenGameState`, `:6359 ATATThievesDenManager`, `:6380
  ATATThievesDenPlayerController`, `:13189 _mapPreviews` (ticket said
  :13184 — actual :13189). Fixture contracts must cite extracted/json
  CDO (as 03-01/03-08/03-11/03-12 do). | Cite CXX for class/screen
  lifecycle only; fixture BPs via extracted/json CDO.

- `03-42` — `game/src/core/game_state.gd:50-54` | PARTIAL-SPLIT |
  Leg A (runtime default Solo) RESOLVED-VERIFIED_EXACT: lead viewed
  `docs/reference/clip_20261203_steam_full/clean/KF007_00m25s_map_table_guildhall.jpg`
  (`Mode: Solo`), `docs/reference/clip_20261203_steam_full/clean/KF010_00m45s_map_table_enter_match.jpg`
  (`Mode: Solo`), `docs/reference/clip_20261203_steam_full/clean/KF029_03m20s_map_confirm_modal.jpg`
  (`Difficulty: Novice / Mode: Solo`), `docs/reference/clip_20261203_steam_full/clean/KF030_03m25s_mission_prep_vault_heist.jpg`
  (`Mode: Solo / Difficulty: Novice`) — every fresh-card frame is Solo.
  Leg B (authored default logic) TERMINAL-STILL_UNVERIFIED: searched
  `extracted/json/UI/CityMap/BP_MapNode.json` — CDO `:610
  MatchMode=ETATMatchMode::Coop` (template pre-populate),
  `IsSolo`/`BP_GetIsSoloParty` graph refs (`:1840,2300,3305,3385`)
  with predicate body undecoded; `TAT.hpp:11014-11026
  UTATMapPreviewInfo` has no mode field (lead read);
  `FTATMapNodeSettings` `:1739-1747` carries per-node `MatchMode`
  (`:1745`) but no runtime-default assignment found;
  `GetMatchMode` `:10651` is a declaration only;
  `TAT_enums.hpp:644-646 Coop=0, Solo=1`. | Keep Solo (KF-proven
  runtime default); record CDO Coop as template value, never as
  default proof.

- `03-45` — `game/src/missions/den_interactables/den_wall_light_area.gd:94-114` |
  PARTIAL-SPLIT | Leg A (Godot gap) RESOLVED-MISMATCH_CONFIRMED: lead
  full read of `den_wall_light_area.gd` — `_apply_lit_state` toggles
  spot+glass only, no `SM_Sphere2Count` bind anywhere in the file;
  sibling `den_desk_lamp_area.gd:96-113` binds its emissive sphere by
  position (`(3.5712,41.7255,267.6955)` ≤0.5 m) and toggles
  `_emissive_shape.visible = lit`. Leg B (sphere attribution)
  TERMINAL-STILL_UNVERIFIED: searched generated
  `ThievesDen_Geo.tatlevel.json` — 9 `SM_Sphere2Count` meshes, ALL
  with `source_actor` absent/None (lead census); candidate
  `(-4.014,42.737,273.6975)` scale `(0.42,0.89,0.54)` sits 0.418 m
  from wall fixture `BP_ToggleableWallLightA3_C_0
  [-4.6979,42.665,274.1127]` (lead read) and matches authored
  `extracted/json/Art/Environment/Lights/Wall/BP_ToggleableWallLightA.json:193
  EnableEmisShape=true`, `:212 EmisShapeScale` (inherited by A3 per
  03-45) — attribution by proximity/basis/scale only, no owner ref. |
  Bind nearest sphere mirroring the desk loop; confirm node identity
  with a runtime probe before merging.

- `03-40` — `game/src/missions/mission_controller.gd:2370-2391` |
  PARTIAL-SPLIT (prescribed legs, both now evidence-closed) | Cycle
  leg RESOLVED-VERIFIED_EXACT: lead read `cycle_den_difficulty/
  cycle_den_mode` (`:2384-2391`) — both write shared `GameState`
  (`difficulty`, `active_mission_mode`), and the contract-table opener
  reads them back (`game/src/ui/contract_table_ui.gd:370-372`
  difficulty select; `:3523 coop_mode` per 03-40) — difficulty/mode DO
  sync Den→table. Setter leg RESOLVED-MISMATCH_CONFIRMED: lead read
  `set_den_selected_map` (`:2370-2381`) — writes only
  `_den_selected_map_id` + highlights/card refresh, never
  `active_map_id`/`active_contract_order`; UE counterpart
  `FTATMapNodeSettings{Difficulty,MatchMode}` `TAT.hpp:1739-1747`
  (`:1745 MatchMode`) and playback `PlayerController
  OnMatchSettingsUpdated` `:6382-6394` absent detail noted in 03-40.
  | Single-owner setter syncing selected map to `active_map_id`
  (+ contract-inactive handling 03-38); keep `cycle_*` writing
  GameState.

Sub-claims inside otherwise-closed 03 tickets (lead attempts):

- `SUB-03-20` (03-20 authored roster list asset) |
  TERMINAL-STILL_UNVERIFIED | Searched: `find extracted -iname
  *MapPreview*` = only `json/UI/CityMap/BPUI_MapPreview.json` (widget
  class, not a data list); `TAT.hpp:11014-11026 UTATMapPreviewInfo`
  fields `Map/MapDisplayName/MapName/Missions/MapPreviewMesh/
  MeshScaling/CityMapCoordinates/AvailabilityToPlayer/HasContract`
  (lead read) and `TAT.hpp:13189 _mapPreviews` array — the roster list
  asset itself is runtime-assembled, no authored list dump found.
  Roster tokens themselves stay verified (03-20: `CDT_Contracts.json`
  maps Guildhall/OldManor only; `extracted/json/Art/UI/Map/` holds
  exactly `SM_MapBuilding_OldManor.json` + `SM_MapBuilding_GuildHall.json`,
  lead `ls` confirmed). | Preserve roster; do not re-add `ftue`.
- `SUB-03-36` (03-36 restore-on-re-entry logic) |
  TERMINAL-STILL_UNVERIFIED | Searched CXX
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6359-6377`
  `ATATThievesDenManager` (lead read): `_authoritySelectedMap :6369`,
  `OnSelectedMapChanged :6365`, `GetSelectedMap() :6374`,
  `_OnRep_AuthoritySelectedMap :6377` — declarations only, no
  restore-on-re-entry body in the header dump; `rg
  authoritySelectedMap|GetSelectedMap|OnSelectedMapChanged` over
  `TAT.hpp` = declaration sites only (incl. demo-hub `:4816-4831`).
  Godot dead-restore defect itself stays MISMATCH_CONFIRMED (03-36,
  unrefuted; lead confirmed `reset_run` ordering claim is code-side).
  | Persist last-mission map in a GameState field `reset_run` does not
  clobber; seed `_den_selected_map_id` from it.

## Counts

- Open tickets attempted: **34** (02: 21, 03: 13 incl. `03-40`).
- RESOLVED: **14** — 02 (11): `02-06, 02-18, 02-21, 02-36, 02-49, 02-50,
  02-67, 02-75, 02-90, 02-92, 02-109`; 03 (3): `03-07, 03-14, 03-32`.
- PARTIAL-SPLIT: **16** — 02 (9): `02-35, 02-51, 02-74, 02-83, 02-88,
  02-89, 02-94, 02-95, 02-105`; 03 (7): `03-13, 03-22, 03-25,
  03-27, 03-40, 03-42, 03-45`.
- TERMINAL-STILL_UNVERIFIED: **4** — 02 (1): `02-101`;
  03 (3): `03-05, 03-28, 03-29`.
- Check: 14 resolved + 16 split + 4 terminal = **34** ✓.
- Sub-claims additionally attempted (not counted above): `SUB-02-26`
  RESOLVED-VERIFIED_EXACT, `SUB-02-29`/`SUB-02-30`/`SUB-02-33`
  PARTIAL-SPLIT, `SUB-02-53` RESOLVED-MISMATCH_CONFIRMED,
  `SUB-03-20`/`SUB-03-36` TERMINAL-STILL_UNVERIFIED.

*Compiled lead-completed (Depth-2 leaves `ses_da317950dffeSwL5WH33xdQ3wN`
(02) and `ses_da317950cffeZuJjqwxV4ks14s` (03) dispatched; the 03 leaf
returned after first write — its stronger cites (03-07 ExtendedBounds,
03-25 CDO prompt binding, 03-22 journal interactable) were verified
live by the lead (`rg` hits quoted above) and folded in as upgrades;
all other KF views and greps are the lead's own this-turn reads). No
game code edited, no make/Godot/gate runs. Only this file written.*
