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
  (02 leaf concurs; leaf-verified cites folded in.) Stale header comment
  `ledger_ui.gd:5` `## contract carousel from GameData (fallback titles
  offline)`; `grep FALLBACK_CONTRACTS game/src/ui/ledger_ui.gd` hits
  only the `:23-29` deletion note (`FALLBACK_CONTRACTS deleted`), never
  a `const`; `ls tools/ue4ss/output/CXXHeaderDump/BPUI_*Ledger*
  BPUI_*Journal* BPUI_*Contract*` = no such files (0);
  `rg -F FALLBACK_CONTRACTS tools/ue4ss/output/CXXHeaderDump` = 0 hits.
  JSON-only proof: `extracted/json/UI/Progression/BPUI_Ledger.json:592-626`
  (`Screen.Ledger.BlackMarket`/`Screen.Ledger.Journal`) +
  `extracted/json/UI/Quests/BPUI_ContractJournalScreen.json`. | Correct
  the `:5` comment to cite GameData + explicit catalog-unavailable
  empty state; cite JSON dumps only; do not claim a CXX BPUI counterpart
  (absence in CXX alone does not prove invention — cf. 02-01/02-02).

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

- `02-21` — `tools/parse_umg.py:1-576` | RESOLVED-MISSING_IN_PORT |
  **Lead correction after leaf return (leaf refutes lead's first read):**
  `grep SessionSelect|MissionLobby|Online|Host tools/parse_umg.py` = 0
  hits is true but stale — lead verified live that generated layouts
  ALREADY exist: `game/data/generated/ui/layouts/SessionSelect/`
  (`BPUI_ServerListPanel.json`, `BPUI_SessionQuery.json`,
  `BPUI_ServerRow.json`, `BPUI_SessionSearch.json`,
  `BPUI_SessionButton.json`) + `.../MissionLobby/`
  (`BPUI_MissionLobby.json`, `BPUI_LobbyPlayerInfo.json`).
  `tools/parse_umg.py` is generic (`parse_widget :422`, `_build_tree
  :342`, `_extract_widget :207`, `_extract_slot :141`) and needs no
  special-casing; layouts are `reference_only` (CommonUI types absent
  from `TYPE_MAP`/`UMG_BUILDABLE_TYPES`). The gap is consumer-side: no
  SessionSelect consumer in `game/src/ui/*` (02-14 grep; only
  `game/tests/probe_umg_441.gd` consumes layouts). Ticket premise
  "extend producer" is refuted. | Build the consumer / extend the
  builder's TYPE_MAP, or document `reference_only`; never hand-invent
  sizes.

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
  ExponentialHeightFog/SkyLight hits). Leaf adds: `rg -i
  FogSkyAffect|VolumetricFogSkyAffect|BackgroundEnergyMultiplier`
  over extracted/CXX = 0 hits; authored SkyLight `Intensity=2.0`;
  PostProcess `BloomIntensity=6.336`, `ColorGainShadows=1.8` (the 1.8
  value coincides with the Godot multiplier but is unproven as its
  source). Legs per leaf: fog_affect 0.5 / volumetric 0.0 are
  RESOLVED-INVENTED_IN_PORT (no authored keys); 1.8 stays
  UNVERIFIED_PORT_DECISION. | Enable volumetric fog to match authored
  or label PORT_DECISION; cap 1.8/0.75 overrides as
  UNVERIFIED_PORT_DECISION.

- `02-36` — `game/src/ui/main_menu.gd:85-117` | PARTIAL-SPLIT |
  Leg A (authored TitleScreen) RESOLVED-VERIFIED_EXACT:
  `extracted/json/UI/Frontend/BPUI_TitleScreen.json` (66 objects;
  `StatusThrobber` `:72`, `T_loadingScreen_1` `:139-140`,
  `SourceString "Logging in..."` `:260-261`, collapsed queue
  ETA/position) + `tools/ue4ss/output/CXXHeaderDump/BPUI_TitleScreen.hpp`
  (`loginQueueEta`, `LoginQueuePosition`, `StatusThrobber`,
  `StartTitleScreenLoginFlow`, `OnLoginQueueUpdate`,
  `QuitConfirmationWindow` — leaf + lead reads concur). Leaf correction
  to the ticket: CXX `BPUI_TitleScreen.hpp`/`BPUI_MainMenu.hpp`/
  `BPUI_LoadingScreen.hpp` all EXIST (ticket's "CXX absent" was wrong);
  JSON proof path is `extracted/json/UI/Frontend/BPUI_TitleScreen.json`.
  Leg B (Godot skip) RESOLVED-MISMATCH_CONFIRMED: `_ready` boots the
  menu directly (`:85-117`), `glob game/src/ui/*title*` empty; KF001–KF003
  (`docs/reference/clip_20261203_steam_full/clean/KF001_00m01s_main_menu_neon.jpg`
  viewed: PLAY/SETTINGS/CREDITS/QUIT) show menu-direct — login may be
  cut from this capture, so KF absence proves nothing about the build. |
  Label the skip PORT_DECISION or build the TitleScreen flow.

- `02-49` — `game/src/ui/input_glyphs.gd:374` | RESOLVED-INVENTED_IN_PORT |
  Dead entry proven (lead census + leaf concurs): `game/data/generated/tables/Art/UI/Icons/DT_InputKeysToGlyphs.json`
  = 132 rows / 106 distinct sprites, `Plus` references = `[]`;
  `rg S_Controller_PC_Plus game/src` = only the definition
  `input_glyphs.gd:374 Rect2(512,512,128,128)` — 0 callers. Cell is
  exact vs UE (`extracted/json/Art/UI/Icons/Input/S_Controller_PC_Plus.json`
  BakedSourceUV{512,512} on `T_Icon_Controls_More` — leaf corrects the
  ticket's Sheet attribution) but unreachable: no DT row, not in
  `KBM_MORE_REGIONS`/`KBM_SHEET_REGIONS`. Godot-added dead entry. |
  Drop it, register it in `KBM_MORE_REGIONS`, or add a DT row.

- `02-50` — `tools/parse_umg.py:55` | PARTIAL-SPLIT | Leg A (producer
  gap) RESOLVED-MISMATCH_CONFIRMED: `BRUSH_KEYS :55` =
  `(ImageSize,ResourceObject,ImageType,TintColor,Margin,DrawAs,Tiling,
  Mirroring)`; `_extract_brush :73-103` never reads
  `BakedSourceUV`/`BakedSourceDimension`/`BakedSourceTexture` (lead +
  leaf greps False). Leg B (current data) RESOLVED-VERIFIED_EXACT:
  hand-transcribed rects are cell-exact today (02-41/02-42 censuses
  rechecked by leaf: 0 mismatches, 0 duplicate cells; 115 extracted
  sprites with 128 cells, 0 non-128) but unguarded. | Extend
  `_extract_brush` with a PaperSprite branch or add a dict-vs-dump
  census test pinning all three region dicts.

- `02-51` — `docs/reference/clip_20261203_steam_full/clean/KF011_01m00s_den_ledger_prompt.jpg` |
  PARTIAL-SPLIT | Leaf caveat adopted: read-tool frames arrive as
  relayed descriptions, not bits — glyph-level identity cannot be
  certified from them. Leg A (filenames) RESOLVED-MISMATCH_CONFIRMED:
  `docs/reference/clip_20261203_steam_full/clean/KF011_01m00s_den_ledger_prompt.jpg`
  = rolltop desk, open lit ledger, lit candelabra, telescope far-left,
  WANTED posters — no prompt legible (centre dot only), no blue wisp;
  `docs/reference/clip_20261203_steam_full/clean/KF016_01m40s_den_telescope_prompt.jpg`
  = Black Market Mustache `✓PURCHASED`, `YOUR TOTAL ASSETS: £21,275` —
  no telescope/prompt/3D Den. Leg B (prompt visibility)
  RESOLVED-VERIFIED_EXACT qualitatively:
  `docs/reference/clip_20261203_steam_full/clean/KF043_05m20s_guard_takedown_prompt.jpg`
  shows a visible hold-takedown prompt (`[HOLD] TAKEDOWN` + circled-X
  glyph element) matching the structured UE model
  (`extracted/json/UI/HUD/BPUI_Hud_InteractPrompt.json`
  Press/Hold/Extra lines; `BPUI_Hud_InteractPromptLine.json:1151,1288`).
  Pixel-exact keycap identity TERMINAL-STILL_UNVERIFIED (relayed
  descriptions only). | Relabel KF011/KF016; cite KF043 qualitatively;
  re-dispatch an image-capable pass for bit-exact glyph claims.

- `02-67` — `docs/reference/clip_20261203_steam_full/clean/KF024_02m45s_wardrobe_calling_card.jpg` |
  PARTIAL-SPLIT | KF024 leg RESOLVED-VERIFIED_EXACT: frame viewed
  (lead + leaf) — WARDROBE screen, Spider/Chameleon portraits with
  `LB`/`RB` badges, `BACK B`, Magic Calling Card detail, no centre
  interact prompt; the ticket's negative claim holds and KF024 cannot
  prove prompt behaviour. Any-frame leg RESOLVED-VERIFIED_EXACT
  (qualitative): leaf `ls`-verified
  `docs/reference/clip_20261203_steam_full/clean/KF045_05m40s_vintage_truck_interact.jpg`
  shows `X INTERACT`, plus KF043 hold-takedown (02-51) — "no KF frame
  with a visible interact prompt" is superseded, but no exhaustive
  110-frame pixel scan was run. | Do not cite KF024 for prompt claims;
  cite KF043/KF045 qualitatively + UMG/StringTables for ground truth.

- `02-74` — `game/src/ui/hud.gd:64` | PARTIAL-SPLIT | **Lead correction
  after leaf return:** the true pause frame is
  `docs/reference/clip_20261203_steam_full/clean/KF107_37m34s_pause_menu_148559.jpg`
  (leaf `ls`-verified; lead `ls` confirmed) = `RESUME` / `SETTINGS` /
  `RETURN TO MAIN MENU` / `QUIT TO DESKTOP` with footer `1.5.148559`.
  Leg A (footer in shipped build) RESOLVED-VERIFIED_EXACT on KF107 —
  the Godot `VERSION_STRING="v1.5.148559"` (`hud.gd:64`, stripped in
  `_pause_footer_text :3449-3472`) footer is pixel-authored. Leg B
  (UMG source widget) RESOLVED-MISMATCH_CONFIRMED that
  `extracted/json/UI/Management/BPUI_StartMenuOptions.json`
  `Version|v1.5|148559|Build|TextBlock` = 0 hits (leaf rc=1, 72,983
  bytes; CXX `BPUI_StartMenuOptions.hpp` absent) — the footer widget
  lives outside StartMenuOptions; its authored source string remains
  TERMINAL-STILL_UNVERIFIED (`rg 148559` hits only `hud.gd` + the
  `tools/audit_baseline.json:707` usmap filename). | Keep footer text;
  source the build string from export/ProjectSettings or label
  PORT_DECISION; locate the footer widget outside StartMenuOptions
  before claiming authored binding.

- `02-75` — `docs/reference/clip_20261203_steam_full/clean/KF028_03m18s_den_pause_menu.jpg` |
  RESOLVED-MISMATCH_CONFIRMED | **Lead correction after leaf return:**
  `docs/reference/clip_20261203_steam_full/clean/KF025_02m55s_settings_general.jpg`
  is Settings (`GENERAL/VIDEO/AUDIO/CONTROLS`), NOT pause — lead's
  first read misattributed the KF025 image block (tool blocks arrive
  unlabeled; leaf cross-check + `ls` prevails).
  `docs/reference/clip_20261203_steam_full/clean/KF028_03m18s_den_pause_menu.jpg`
  = Settings/Display (`LB GENERAL VIDEO AUDIO CONTROLS RB`, `B BACK`,
  version `1.5.148559` on the settings overlay), no pause buttons.
  True pause = `docs/reference/clip_20261203_steam_full/clean/KF107_37m34s_pause_menu_148559.jpg`
  (see 02-74): `RETURN TO MAIN MENU`, no Den entry, no Block Player.
  | Relabel KF025/KF028 index entries to their settings content; cite
  KF107 file for pause buttons/footer; do not claim KF028 verifies
  Den-vs-MainMenu or button labels.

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
  leaf adds: `BPUI_ToastWidget` graph (`ShowToastMessage` + `K2_SetTimer`
  → `OnToastTimedOut`) implements display duration only — no
  `CooldownType`/`ToastCooldownTimer`/`SingletonToast` strings in any
  toast BP graph; native owner is `UTATToastSubsystem` (`_toastStatus`/
  `_toastQueue` `:13231`). Whether 60 s/1200 s timers on NoCooldown rows
  are inert cannot be decided statically; singleton replace-vs-suppress
  semantics likewise. | Do not port timers blindly (02-84 wires
  icon+stinger only); decode `UTATToastSubsystem` body before
  implementing cooldowns/singletons.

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

- `02-90` — `game/src/ui/ui_toast.gd:43` | PARTIAL-SPLIT | **Lead
  downgrade after leaf return** (leaf: relayed descriptions cannot claim
  in-frame toast-icon parity; lead concurs and narrows its first read):
  `docs/reference/clip_20261203_steam_full/clean/KF053_08m45s_death1_ko_lightning.jpg`
  — relayed content is a crank/guard scene, no KO toast claimable
  (TERMINAL). `docs/reference/clip_20261203_steam_full/clean/KF056_08m55s_death1_respawned.jpg`
  — `Johnny Cipher has respawned` banner with an unidentifiable small
  left glyph (text leg RESOLVED-VERIFIED_EXACT; icon sprite e.g.
  `S_Gear_RecallStone` TERMINAL). `docs/reference/clip_20261203_steam_full/clean/KF083_21m10s_stash_deposit_790.jpg`
  — stash-deposit prompt (`Cash-in-Hand: 790` / `X TO DEPOSIT ALL LOOT`),
  not a `StashValueChanged` toast (MISMATCH_CONFIRMED for filename
  claim; toast icon TERMINAL). `docs/reference/clip_20261203_steam_full/clean/KF100_35m20s_death5_loot_dropped.jpg`
  — loot-dropped/objective lines legible (text leg
  RESOLVED-VERIFIED_EXACT; per-row icon identity TERMINAL — lead's
  earlier "goblet icons" read is withdrawn as unverifiable). | Cite
  KF056/KF100 for toast text only; in-frame icon/fingerprint parity
  requires an image-capable re-check — do not claim pixel parity.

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
  (authored map textures) RESOLVED-VERIFIED_EXACT (existence) /
  TERMINAL-STILL_UNVERIFIED (fallback binding): lead verified live —
  `extracted/json/Art/Gameplay/Gear/Map/Guildhall_map_textures/v3/` holds
  `T_mapTool_guildhall_exterior.json`, `_firstFloor`, `_secondFloor`,
  `_basement`, `_thirdFloor`, `_blank`; authored `BPUI_MapToolDisplay`
  uses `T_mapTool_guildhall_exterior` for its banner, and
  `extracted/json/UI/HUD/BPUI_MapInputBar.json` (40 objects) binds
  `MapButtonLabel` from `ST_HUD`. But the Godot `_fallback_canvas` (flat
  `ColorRect`, not the exterior texture) shows only when no hosted map
  exists — which fallback the shipped KF037 uses is unproven. Leaf
  sub-legs folded: (c) shipped flip is `RT` (KF037 footer) vs Godot
  shoulders/Q/E — RESOLVED-MISMATCH_CONFIRMED; `waypoint_requested` emit
  (`:873`) has 0 consumers (leaf grep = `:18,:873` only) —
  RESOLVED-MISSING_IN_PORT; floor-less `???` markers (`fl==""` passes
  the `:89` filter on every tab) — RESOLVED-INVENTED_IN_PORT for the
  pinning behaviour. | Keep fallback labelled; bind the authored
  `T_mapTool_guildhall_*` textures or prove the hosted path before
  claiming parity; wire `waypoint_requested` consumers.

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
  PARTIAL-SPLIT | **Leaf reproduction upgrades lead's terminal:**
  at pinned `18d721b8` (the ticket's HEAD), with decoded-literal ruler
  `\bloc\(\s*"((?:\\.|[^"\\])*)"\)` over 27 `game/src/ui/*.gd` files and
  full-54 ST corpus (1,687 entries / 1,555 distinct — lead census
  concurs): strict = 109 sites / 91 distinct → **40 absent / 50 sites**
  vs `HEADport∪ST`; `loc_any` = 122 / 101 → **41 absent / 52 sites**
  (ticket said 41/51 — off by one site). At current HEAD both collapse
  to the 02-100 numbers (strict 106/90 → 9/12; loc_any 119/100 → 10
  absent) because the WT 31-key port commit landed. Legs: pinned-commit
  reproduction RESOLVED-VERIFIED_EXACT; current-HEAD restatement
  RESOLVED-MISMATCH_CONFIRMED (02's numbers stale); top-36-table variant
  and 02's exact original regex TERMINAL-STILL_UNVERIFIED (unstated).
  Lead's first-pass values-ruler attempt (85 absent) is withdrawn as a
  keys-vs-texts method mismatch. | Republish with regex + table set +
  revision pinned; cite 40 (strict) / 41 (loc_any) only at `18d721b8`.

- `02-105` — `game/src/ui/ui_strings.gd:110-139` | PARTIAL-SPLIT |
  Leg A (Loc bridge) RESOLVED-VERIFIED_EXACT: lead read
  `game/src/core/localization.gd` in full — `t(source)` (`:120-142`
  region) reverse-maps source→GUID (first-in-file-wins, documented
  `:17-19`), normalizes all-caps UI labels (`PLAY`→`Play`), returns
  `TranslationServer.translate(key)` with source fallback on
  miss/GUID-echo, never a raw GUID; 8 shipped locales registered.
  Leg B (non-EN resolution of the 9 strict-unrouted) PARTIAL:
  leaf verified statically — `Crank` GUIDs `16AC29E4…`/`D5CE424B…` carry
  non-EN translations in shipped CSVs (de-DE `Kurbeln`, fr-FR
  `Manivelle`, ja-JP `巻き上げる`) → RESOLVED-VERIFIED_EXACT (shipped
  static); `CANCEL` GUID `2571C234…` is ABSENT from de-DE/fr-FR/ja-JP
  rows (lead concurs: value-count 0 in all 7 non-EN CSVs) → would
  return authored `CANCEL` unchanged unless the compiled `.translation`
  carries the key → RESOLVED-MISSING_IN_PORT (shipped data) /
  TERMINAL-STILL_UNVERIFIED (resource-level). No Godot run permitted. |
  Register/route `CANCEL` via an ST key; live-locale probe still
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

- `SUB-02-26` (02-26 cell uniformity) | PARTIAL-SPLIT | Declared cells
  RESOLVED-VERIFIED_EXACT: 115 extracted Input sprites with
  `BakedSourceDimension`, 0 with X≠128 (lead census; leaf concurs);
  `.import` hygiene (mipmaps off etc.) read by leaf. Actual atlas pixel
  uniformity TERMINAL-STILL_UNVERIFIED: `.import` carries no per-cell
  metadata; needs pixel comparison or a render test.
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
- RESOLVED: **10** — 02 (7): `02-06, 02-18, 02-21, 02-49, 02-75, 02-92,
  02-109`; 03 (3): `03-07, 03-14, 03-32`.
- PARTIAL-SPLIT: **21** — 02 (14): `02-35, 02-36, 02-50, 02-51, 02-67,
  02-74, 02-83, 02-88, 02-89, 02-90, 02-94, 02-95, 02-101, 02-105`;
  03 (7): `03-13, 03-22, 03-25, 03-27, 03-40, 03-42, 03-45`.
- TERMINAL-STILL_UNVERIFIED: **3** — 03: `03-05, 03-28, 03-29`.
- Check: 10 resolved + 21 split + 3 terminal = **34** ✓.
  (Post-leaf reconciliation moved `02-36, 02-50, 02-67, 02-90` from
  resolved→split and `02-101` from terminal→split; `02-21` verdict
  corrected to MISSING_IN_PORT, `03-07` resolved→split reversed.)
- Sub-claims additionally attempted (not counted above): `SUB-02-26`
  PARTIAL-SPLIT, `SUB-02-29`/`SUB-02-30`/`SUB-02-33` PARTIAL-SPLIT,
  `SUB-02-53` RESOLVED-MISMATCH_CONFIRMED,
  `SUB-03-20`/`SUB-03-36` TERMINAL-STILL_UNVERIFIED.

*Compiled lead-first, leaf-reconciled (Depth-2 leaves
`ses_da317950dffeSwL5WH33xdQ3wN` (02) and `ses_da317950cffeZuJjqwxV4ks14s`
(03) both returned after first write; their stronger/correcting cites —
03-07 ExtendedBounds, 03-25 CDO prompt binding, 03-22 journal
interactable, 02-21 emitted layouts, 02-74/75 KF107 true pause frame,
02-90 downgrade, 02-94 `T_mapTool_guildhall_*` textures, 02-101
pinned-commit reproduction — were verified live by the lead (`ls`/`rg`
hits quoted above) and folded in; lead's misreads (KF025 attribution,
02-21 producer gap, 02-90 icon claim, 02-101 terminal) are corrected
in-place and flagged. KF pixel claims rest on relayed image-backend
descriptions in both lead and leaf passes — no bit-exact glyph claim is
made anywhere above. No game code edited, no make/Godot/gate runs.
Only this file written.*
