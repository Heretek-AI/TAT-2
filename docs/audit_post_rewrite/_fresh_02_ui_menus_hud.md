# _fresh_02 — UI / Menus / HUD — Fresh Zero-Trust Audit (Depth-1 Lead 02) — FINAL

Branch `rewrite`, HEAD `1c8dc3cad4125025c8db3a3815ed2842c0b7889f`. STRICT read-only:
no game edits, no make/CI/Godot runs. Sole write target: this file.
Method: Depth-2 Leaves B/E/F returned in full and were lead re-verified at live
`file:line` (grep/sed/python read-only censuses + KF pixel views); Leaves A/C/D
finals never landed, so the Depth-1 lead self-completed hud/menu/loading/settings/
ledger/wardrobe/prep/postmatch with the same greps this session. Prior reports
(`docs/re_validation/02_ui_hud.md`, `docs/re_validation/_closure_02_03.md`,
`docs/audit_post_rewrite/02_ui_menus_hud.md`) treated as untrusted until re-verified.
Runtime behaviour was not executed (forbidden); code-true fixes are marked as such.

## Headline: old "UI not in HEAD" premise is dead at this HEAD

- `git diff db3ee7f2..HEAD -- game/src/ui/` = **15 files, +1443/−825** (with
  `game/data/expansion/st_port.json`: 16 files, +2024/−960); UI landed in
  `42e87f59 fix(waves1-4)`. HEAD `1c8dc3ca` touches **zero** UI files.
- `st_port.json`: `db3ee7f2` 59/66 → `983c06c6` 90/105 (+31 w3) → `42e87f59`
  **100/116** (48 w3 + 52 gen, 100 distinct texts). Decoded census = **0 unrouted**
  under both rulers (port∪ST54 and +sources) — lead + Leaf F agree; see LF-1..LF-9
  for the remaining gate defects the census cannot see.

## Findings

| # | Location | Tag | Sev | Evidence vs UE5/KF | Fix |
|---|---|---|---|---|---|
| 1 | `tools/build_port_copy_table.py:438-482` + `game/data/expansion/st_port.json` | BAD_TEST_OR_GATE | P1 | `--check` fails at HEAD (Leaf F replication; not executed per brief): regenerated ≠ file in exactly 3 lines — gen sites `mission_controller.gd` 3376→3381 (`loc("KILCAIRN SKYLINE")` = `:3381`), 3466→3471 (`loc("TELESCOPE")` = `:3471`), 3851→3856 ("Esteemed Colleague — Infiltrate…" = `:3856`), lead grep/sed-verified; census=0 but byte-compare exit 1. | Regenerate `st_port.json` at merged HEAD (3 site lines); add site-validity to census. |
| 2 | `tools/build_port_copy_table.py:343-377` (`w3.` preservation) | BAD_TEST_OR_GATE | P2 | Tautology (prior 02-107): `w3.` rows preserved verbatim → byte-compare blind to drift; census checks texts not sites. Exact-literal audit (Leaf F): **w3 16/58 exact, 42/58 stale**; lead samples match (`contract_table_ui.gd:263` now comment, `:322` now `_refresh_list`, `hud.gd:1626-27`→`:1629-30`, `wardrobe_ui.gd:1231/1324`→`:1249/:1342`). | Refresh w3 sites on regeneration; validate text-on-site-line in census. |
| 3 | `game/data/expansion/st_port.json:521-530,561-570` | TECH_DEBT | P2 | Dead rows (NEW): `w3.contract_table_ui.host_co_op` ("Host Co-op") + `w3…co_op_mode_pending` — lead `grep '"Host Co-op"' game/src/ui/*.gd` = 0 hits; chrome removed (`contract_table_ui.gd:260-262`). Census cannot flag dead rows. | Delete both keys. |
| 4 | `game/src/ui/mobile_touch_ui.gd:165,669` + `tools/build_port_copy_table.py:320-341` | PARSER_DEFECT | P2 | Slug collision (NEW, lead-confirmed): gen `mobile_touch_ui.skill` sites [167,669] text `SKILL` (`loc("SKILL")` `:165`) but `:669` is `loc("Skill")`; `w3…skill` site 557 stale (actual 669). First-text-wins collapse misattributes; byte-compare blind. | Drop gen site 669; set `w3…skill` site to 669 or case-split key. |
| 5 | `tools/build_port_copy_table.py:226-288,32-35` | PARSER_DEFECT | P2 | Scanner artifact (NEW): ≤3-line marker lookback captures `st_*("ST_Screens",…)` first arg at `mission_prep_ui.gd:1711` (marker `:1713`) → spurious row text `ST_Screens` (table name, not a literal). | Exclude `st_*` first-arg from lookback, or drop row. |
| 6 | `docs/REWRITE_SUMMARY.md:206,321` | TECH_DEBT | P2 | Lead grep: `:206` "59 → 92 strings; census now 0 unrouted", `:321` "33 literals". Leaf F history: 33/92 never existed (59→90 at `983c06c6`); census-0 true only from `42e87f59`. | Correct to 31/90, 100 at `42e87f59`, census-0 from `42e87f59`; name ruler. |
| 7 | `tools/build_port_copy_table.py:451-457` (comment `:455`) | TECH_DEBT | P2 | Lead grep `:455` "Known residual: 9 strict-unrouted (02-100)". No committed HEAD reproduces 9 (db3 a=40; 983c a=10; 42e87f59/HEAD a=b=0). | Update/remove residual claim (now 0). |
| 8 | `tools/test_build_port_copy_table.py:1-209` | BAD_TEST_OR_GATE | P2 | Covers preserve/dup-drop/norm-escape/synthetic census; gaps: no site-validity/dead-row/slug/byte-drift test, no full-54 pin, stale "101 keys" comments (builder `:367`). Not executed (brief). | Add those tests; fix 101→100 comments. |
| 9 | `tools/parse_locres.py:164-171` ruler note | TECH_DEBT | P2 | Producer writes `sources.json` (3404/2946 lead-verified); builder census deliberately excludes it (`:161`) though runtime `Loc` reads it. Moot at HEAD (a==b==0) but `983c06c6` doc claim silently used +sources ruler. | Keep ST+port ruler; state it wherever "0 unrouted" is cited. |
| 10 | `game/src/ui/hud.gd:1629-1631` | BROKEN | P2 | Pad: `InputGlyphs.prompt("interact", loc("Deposit"))` correct. KBM: `return "[F] %s" % loc("Deposit")` — hardcoded `[F]` ignores rebinding (shipped `GetInputGlyphFromInputAction` resolves live binding). Prior 02-47 still open. | KBM via `prompt("interact",…)`; cancel via `prompt("pause",…)`. |
| 11 | `game/src/ui/hud.gd:6127` | BROKEN | P2 | `_map_title_lbl` aliases parchment `_title_lbl` (`:3032-3041` region), then `:6127` overwrites it with `loc("Tactical Map").to_upper() + " — " + map_title` (PORT COPY) — teal-era title survives on the parchment sheet vs shipped single `BPUI_MapTool_HUDWidget` title. | Stop overwriting the alias; let overlay own the title (map-name row only). |
| 12 | `game/src/ui/hud.gd:6666-6760` (`_set_prompt`/`_set_secondary_prompt`) | BROKEN | P2 | Both hand-parse leading `[KEY]` and remap only `"E"` (`:6682-6685`, `:6729-6732` region); `[F]`/`[X]`/multi-token pass verbatim (`key.to_upper()`). Authored chain is structured (`BPUI_Hud_InteractPrompt.json` Press/Hold/Extra + `_OnPromptChanged`; `ST_HUD Interact.HoldAction="[Hold] {action}"`, no key token). | Providers return `(action_id, verb)`; keycap via `InputGlyphs.text(action_id)`; delete token parsing. |
| 13 | `game/src/ui/hud.gd:2470,2543,2518,2532-2535,2571` | TECH_DEBT | P2 | Keycaps built literal `"F"` (`white_keycap("F",13)` ×2); rows fixed 380px (`offset ±190`, `custom_minimum_size.x=340` ×2). Authored: `BPUI_Hud_InteractPromptLine.json` `InputGlyph` PaperSprite swapped per hardware + `txt_fallback_key`; `BPUI_Hud_InteractPrompt.json` `SizeBox_73 MaxDesiredWidth 1500` (`:1127-1129` lead grep). | Build keycaps empty from structured action; size rows to authored 1500 chain. |
| 14 | `game/src/ui/input_glyphs.gd:222-238` (`format_legacy`) | TECH_DEBT | P2 | Zero production callers (lead grep: definition + docstring + `game/tests/test_input.gd:300-302` only); HUD hand-parses instead (row 12). | Wire setters through `format_legacy` (delete E-remap) or delete function+test pin. |
| 15 | `game/src/ui/hud.gd:3388-3431,5499-5501` (pause) | PARSER_DEFECT | P2 | Resume/Settings/Den/Quit via bare `_loc_upper("Resume"/…)` → `Loc.t()` direct (`:5499`), bypassing `st_port` pre-pass + `st_text` (`ui_strings.gd:110-131`). Authored keys exist verbatim: `ST_GeneralUI.json:33-38` `Escape.Resume/Settings/ToMainMenu/Quit/toThievesDen/BlockPlayer`; widget bindings `BPUI_StartMenuOptions.json:94-151`. | Route via `st_text("ST_GeneralUI","Escape.*")`; delete pause `_loc_upper`. |
| 16 | `game/src/ui/hud.gd:3406-3418` (pause Den/Quit) | BROKEN | P2 | Den button always built → `_pause_return_to_den()`, no visibility gate; no BlockPlayer, no ToMainMenu (lead grep: authored rows/widgets exist, Godot pause has only 4 buttons). Authored default `Escape.toThievesDen` Collapsed + `SetReturnToThievesDenVisibility` map-type gate (`BPUI_StartMenuOptions.json:146-156,1194`). | Gate Den by map-type predicate; add BlockPlayer + ToMainMenu wired to authored handlers. |
| 17 | `game/src/ui/hud.gd:64,3451-3472` (pause footer) | UNVERIFIED_PORT_DECISION | P2 | `VERSION_STRING="v1.5.148559"` hardcoded; footer prints stripped build + difficulty + seed. No Version/TextBlock footer in `BPUI_StartMenuOptions.json` census (prior 02-74); difficulty routing itself keyed correctly. | Source build from export/`ProjectSettings` or label PORT_DECISION. |
| 18 | `game/src/ui/hud.gd:2894-2897` (lockpick prompt) | BROKEN | P2 | KBM prompt from `key_label("SpaceBar"/"Escape")`, not bound-action glyphs. Comment (`:2890-2893`) argues printed key must match keys `_input` reads (SPACE/ESC) — intentional, but still not rebind/device-routed via `bracket(<action read>)` as authored `BPUI_InputActionIcon` model requires. | Use `bracket()` on the actions `_input` actually reads. |
| 19 | `game/src/ui/hud.gd:4408-4410` (Den card icon) | BROKEN | P2 | `_den_device_icon.visible = show_badge and tex != null` — pad miss hides icon entirely instead of UE `Text_FallbackKey` text (`BPUI_InputActionIcon.hpp:8` `UTextBlock* Text_FallbackKey`; `BPUI_InputActionIcon.json:597`). Glyph-source badge deleted (row 25) leaving this consumer gap. | Fall back to `InputGlyphs.text()` when `icon_texture()` is null. |
| 20 | `game/src/ui/hud.gd:5362-5395` (`gem_slice_for`) | TECH_DEBT | P2 | Authored linear bucket now primary (`int(amount*layers)` clamp, comment cites `SetStealthValue` bytecode); nearest-lit-fraction + angle picker retained below as dead fallback when `_gem_array==null` returns -1 above it — unreachable second rule. | Delete/quarantine picker tail so selection has one rule. |
| 21 | `game/src/core/localization.gd:17-19,124-141,219-264` + `tools/parse_locres.py:168-171` | BROKEN | P1 | Reverse map first-GUID-wins over GUID-sorted `sources.json` (`sort_keys=True`). Lead census: 3404 keys → 2946 values, **253 duplicate values, 34 differ in de-DE** (e.g. `"Continue"`: winner `77D54AB1…` untranslated → English fallback though `ST_Screens.Screen.Continue`="Fortfahren"; `"Takedown"`, `"Unlimited"`, `"0"` same). Prior 02-70/02-105. | Try sibling GUIDs for same source when winner yields no active-locale translation. |
| 22 | `game/src/ui/ui_strings.gd:23-46,130-131` | BROKEN | P2 | `raw()` returns caller fallback on missing table/key; `table()` caches `{}` permanently; `st_text()` routes fallback through `t()` — missing authored key indistinguishable downstream (no counter on this path). | Count/log missing keys (reuse `Loc` diagnostics) or fail closed in tests. |
| 23 | `game/src/ui/ui_strings.gd:85-126` | BROKEN | P2 | `_port_translation()` gates on `has_method("current_locale")` (`:97`) but `localization.gd:86` defines only `get_locale()` → always falls to `OS.get_locale()`, ignoring settings locale. Latent today (st_port 100 strings, 0 translations) but port `"Contract"` collides with authored values. | Call `get_locale()`; consult authored `Loc` first for table-present texts. |
| 24 | `game/src/ui/ui_strings.gd:195-197` (`clear_cache`) | TECH_DEBT | P2 | Clears only table cache; `_port_loaded`/`_port_by_text` never reset → stale PORT COPY across data-tree switches (stated test purpose). | Reset port cache state in `clear_cache()`. |
| 25 | `game/src/ui/ui_strings.gd:5-6,17,27` (`TABLE_DIR` flat join) | TECH_DEBT | P2 | Header "54 generated (1,687 rows) ship under …/StringTables/" is true on disk (lead: generated recursive 54/1687/1555, identical to extracted) — Leaf B's flat-glob 36/1411 is the *flat* subset. But `table()` joins `TABLE_DIR+name.json` flat, so the 18 subdir tables (15 `ST_Contract*` + 3) are unreachable by bare name via `st_*` (contracts load via explicit subdir path `game_data.gd:719-726`). | Join subdir-aware or document that subdir tables are GameData-only. |
| 26 | `game/src/ui/input_glyphs.gd:72-98` (`_ensure_tables`) | TECH_DEBT | P2 | DT 132 rows load; distinct KeyNames 125; `Enter` in 3 rows naming 2 sprites (lead: `NewRow_34`→`S_Controller_PC_Enter`, `NewRow_89/90`→`S_Controller_PC_Confirm`); line 91 first-wins silently, winner = JSON insertion order. UE tie-break not in dumps (UNVERIFIED). | Pin explicit tie-break (prefer `…_Enter`) or warn on conflicting dups + test. |
| 27 | `game/src/ui/input_glyphs.gd:492-511` (`_kbm_atlas_texture`) | TECH_DEBT | P2 | NEW asymmetry: `_xbox_atlas_texture` latches `_xbox_missing` (`:471-483`); new KBM path has no latch → missing sheet re-probes `ResourceLoader.exists` every call. | Mirror per-path missing latch for both KBM sheets. |
| 28 | `game/src/ui/input_glyphs.gd:328-391` vs `extracted/json/Art/UI/Icons/Input/S_Controller_PC_Plus.json` | STUB_OR_NOOP | P2 | Dead sprite (prior 02-49): extract authors Plus (More UV 512,512) but 0/132 DT rows reference it (lead python: in_DT=False, in_code=False). Explains GT 89 PC vs code 88. | No code change; comment omission as unreachable-by-DT. |
| 29 | `game/src/ui/focus_nav.gd:99-147` (`link_grid`) | STUB_OR_NOOP | P2 | Zero callers game-wide (lead grep: definition only); leaves left/right empty for single-column rows, breaking its own ring contract. | Delete, or adopt for wardrobe/ledger grids and delete ring there. |
| 30 | `game/src/ui/focus_nav.gd:21-25,75-94,249-252` | UNVERIFIED_PORT_DECISION | P2 | Tree-order wrap ring is labelled reconstruction of authored `BP_GetDesiredFocusTarget`; `link_ring`/`link_grid` force `FOCUS_ALL`; `ring_is_complete()` vacuously true for ≤1 control. | Pin ring order per-menu in tests or adopt `link_grid`; preserve original `focus_mode`. |
| 31 | `game/src/ui/tutorial_ui.gd:343-374,447` | INVENTED_LOGIC | P2 | `_classify` else-branch → STORY bucket tab-labelled authored `ST_MapTool.CluePage.Clues`="Clues" yet holds `Tut_Fey_Intro`/`Tut_Contract1_*` etc.; cards print technical `ST_Table.Tut_…` id as visible copy (`:447` region lead-read). | Group by authored FTUE flow or relabel honestly; hide key id. |
| 32 | `game/src/ui/tutorial_ui.gd:37-99,470-476` | STUB_OR_NOOP | P2 | `[ VIDEO ]` marker unreachable today (Leaf B census: 0/109 bodies empty); 6 `VIDEO_ROW_IDS` are comment-admitted inferences, 8 `UNBOUND_VIDEOS`+SplashScreen unbound (lead: `videos.json` 15 ids). | Wire `VideoStreamPlayer` or remove marker/button claim. |
| 33 | `game/src/ui/tutorial_text.gd:49-72` (`_load_inputs`) | BROKEN | P2 | Only `Look` authors `FallbackActions:[IA_LookGamepad]` (lead DT read, 14 rows) but loader reads `InputAction` only; on pad `IA_LookMouseKeyboard` yields no key → `<img id="Look"/>` silently vanishes. | Resolve `FallbackActions` when primary yields no key on active device. |
| 34 | `game/src/ui/tutorial_text.gd:13-20,117-120` | TECH_DEBT | P2 | Header claims 15 DT ids (actual 14, lead python) and `<Num>`→Special + unknown-tag plain-text — `color_for()` falls back to Default `#ffffff` (lead sed `:118-120`); impact latent (tags used: Highlight/Danger only per Leaf B). | Fix header (14); map `<Num>`→Special or drop claim; strip unknown tags to inner text. |
| 35 | `game/src/ui/umg_layout_builder.gd:97-102` | BROKEN | P1 | Producer emits `text` as dict; builder checks `text is String` → never fires. Lead census: **296 text nodes, 296 dicts, 0 strings** in 225 layouts → every built Label empty, contradicting `:97` "survives verbatim". | Read dict shape (resolve key/tableid via UIStrings/Loc, else sourcestring). |
| 36 | `game/src/ui/umg_layout_builder.gd:82-85` (brush) | STUB_OR_NOOP | P2 | Builder never reads `brush` (lead sed 1-150: no handling); producer emits `resource_object` (lead census 298 brush nodes) → TextureRects textureless. | Assign texture from `resource_object` or report via `unsupported_types()`. |
| 37 | `game/src/ui/umg_layout_builder.gd:103-109,121-145` | STUB_OR_NOOP | P2 | Sizing reads `min_desired_size` (lead census: **0 occurrences**); producer emits `width/height_override` (208 nodes). Slot drops (lead census): padding 469, h/v-align 679/713, alignment 136, auto_size 100 — `_apply_slot` applies anchors/offsets only; Grid columns never set; WidgetSwitcher children stacked visible. | Read overrides; apply/report padding/alignment/grid/switcher fields. |
| 38 | `tools/parse_umg.py:55-100,297-301` | PARSER_DEFECT | P2 | Docstring (`:8-11`) promises unhandled props recorded, but `_extract_brush` keeps only `BRUSH_KEYS`; subkeys (`UVRegion`, `OutlineSettings`, `ResourceName`, `bIsDynamicallyLoaded`) silently dropped (UV crop lost); `TintColor` emitted twice (`tintcolor` + `tint_color`). | Record dropped brush subkeys in `unknown_fields`; extract `UVRegion`; drop duplicate tint. |
| 39 | `game/src/ui/umg_layout_builder.gd:16-32,60-67,91-92` | TECH_DEBT | P2 | `TYPE_MAP` == producer buildable set (15) but `build()` silently maps unknown → bare `Control`; zero production callers (lead grep: only `probe_umg_441.gd` + census ref). Dispositions: 66 consumable / 159 reference_only (lead json). | Warn/fail when `unsupported_types()` non-empty; keep labelled probe tooling. |
| 40 | `game/src/ui/main_menu.gd:688-705,41-42` (anchors) | UNVERIFIED_PORT_DECISION | P2 | Initial `PRESET_RIGHT_WIDE` offsets −406/−64 overwritten by fractions (right inset 0.068 / left 0.693); `menu_v` anchor_top 0.26806→0.92, separation 5. Authored `BPUI_MainMenu.json` OverlaySlot_2 `Padding.Right=256, VAlign_Center`, button slots Top/Bottom 16 (32px gaps). Fractions track KF pixels but don't arithmetically match authored pad. | Label PORT_APPROX or derive from slot data. |
| 41 | `game/src/ui/main_menu.gd:27,712-733` (logo) | TECH_DEBT | P2 | Crops `Rect2(19,389,2012,1269)` from 2048 sheet; authored `BPUI_MainMenu.json:172-198` Logo brush = full `T_TaT_Logo_Primary_White` 960×960, no crop authored. (Prior dead-const sub-claim not reproduced: no `STARTSCREEN_LOGO_MIN_SIZE` at HEAD.) | Cite crop as port reconstruction vs authored 960 brush. |
| 42 | `game/src/ui/main_menu.gd:660-673` (`_make_menu_btn`) | UNVERIFIED_PORT_DECISION | P2 | Sets `b.text` only; focus/hover GOLD — no leading pad-glyph element. Prior-viewed `docs/reference/clip_20261203_steam_full/clean/KF003_00m04s_loading1.jpg` shows focused `Ⓐ`+teal (re_validation 02-33; not re-viewed this session — pixel leg UNVERIFIED). | Prefix focused row with authored glyph + teal token, or label PORT_DECISION. |
| 43 | `game/src/ui/main_menu.gd:240-250,481-503` (backdrop) | UNVERIFIED_PORT_DECISION | P2 | `scaling_3d_scale=0.75`, `background_energy_multiplier=1.8`, `fog_sky_affect=0.5`, `volumetric_fog_sky_affect=0.0`. Authored `BeautifulCorner_Startscreen_Lighting.json`: volumetric ON, density 0.0/SecondFog 0.0272, albedo C791FF purple. Scalars 1.8/0.75 have no authored counterpart (closure 02-35 legs stand). | Enable volumetric to match authored or label PORT_DECISION; cap overrides. |
| 44 | `game/src/ui/main_menu.gd:90-117` (TitleScreen) | UNVERIFIED_PORT_DECISION | P2 | `_ready` boots menu directly (perf-matrix/NO_STAGE/autostart); no `*title*` file (lead ls empty). Authored `BPUI_TitleScreen.json` (Logging in…, queue collapsed, `T_loadingScreen_1`) + `BPUI_TitleScreen.hpp` exist. KF001 interim (Leaf C): menu direct, no tutorial row. | Label skip PORT_DECISION or build TitleScreen flow. |
| 45 | `game/src/ui/mission_prep_ui.gd:723-735` (`_controls_lbl`) | TECH_DEBT | P2 | Label built/texted then `visible=false` kept for T05 pin (comment admits tree-read contract). Authored READY is action-bound (`ReadyActionHandle`, `BPUI_MissionLobby.json:7774-7783` per prior 02-56) — now routed (row 47 clean) but dead label remains. | Delete hidden label + fix T05 pin to read buttons. |
| 46 | `game/src/ui/mission_prep_ui.gd:484,984,164,478-483` (env hooks) | UNVERIFIED_PORT_DECISION | P2 | `TAT2_UI_NO_STAGE` skip + `TAT2_PREP_STAGE=legacy` bypass live in ship code (both comment-labelled PORT_DECISION/QA-only, unset in shipped paths). | Move to harness/debug builds only. |
| 47 | `game/src/ui/mission_prep_ui.gd:1649-1650` (+ old/gh tables) | INVENTED_LOGIC | P2 | Hardcoded `std_times=[120,45,30]` (+ `[75,30,25]`, `[55,20,20]`, `[60,30,20]`) vs authored `{MatchDurationInMinutes}` data-bound placeholder (`BPUI_MissionLobby.json:976-980`; `ST_Screens.json:57,60,94-95`). Mission select-by-id fixed (`:1515-1530`) but positional `matching[]` fallback remains. | Source minutes from mission/session data; select by authored id only. |
| 48 | `game/src/ui/mission_prep_ui.gd:182,497-504` (stage viewport) | UNVERIFIED_PORT_DECISION | P2 | `STAGE_VIEWPORT_SIZE=1280×720` floor (comment-labelled PORT_DECISION, no UMG pin). | Tie to window resolution or keep named render floor. |
| 49 | `game/src/ui/progression_ui.gd:29-30,165` | UNVERIFIED_PORT_DECISION | P2 | Standalone `CanvasLayer` 1100×660 panel comment-labelled `# EXPANSION: standalone vs authored Ledger tab (02-54)`; authored is `BPUI_Progression_C` tab inside `BPUI_Ledger` TileViews. Gate-only duplicate BackButton deleted (clean list). | Present as Ledger tab or keep EXPANSION label. |
| 50 | `game/src/ui/post_match_ui.gd:450-486` (`_refresh_haul`) | UNVERIFIED_PORT_DECISION | P2 | Rows keyed (`CashInHand`/`CashInStash`/`TotalAssets`/`TotalHaul`); `cash_hand` derived fallback `score/max(cash-stashed-reward)`; Total Haul = sum "matching banked money_taken" (comment `:460-461`). No gross-ever-collected ("Original") row in this file vs settled contract (AGENTS.md); code order Cash→Stash→Assets→TotalHaul vs Leaf D interim KF104 order claim Cash→Stash→TotalHaul→TotalAssets — lead did not view KF104 this session: order UNVERIFIED. | View `docs/reference/clip_20261203_steam_full/clean/KF104_37m16s_mission_success_haul_4635.jpg` + `KF105_37m26s_mission_success_xp_244.jpg`; pin Original basis + row order. |
| 51 | `extracted/json/UI/SessionSelect/BPUI_ServerListPanel.json` (no consumer) | STUB_OR_NOOP | P1 | Authored stack exists (`BPUI_ServerListPanel`/`SessionQuery`/`ServerRow` + `ST_ListenServers.json:11-15` FindGames/HostGamePrivate/Public/NoSessionsFound, lead grep) with generated layouts, but zero SessionSelect consumer in `game/src/ui/*` (IP chrome removed, browser never built). Prior 02-14/02-15 stand as missing. | Build panel (search/refresh/filters/rows) from dump or record omission as PORT_DECISION. |
| 52 | `game/src/ui/mobile_touch_ui.gd:597-615` + `game/src/ui/hud.gd:370,6666-6670` | BROKEN | P2 | Preferred `hud.get("current_prompt_verb")` (`:604`) — hud defines no such property (only `current_prompt`, lead grep) → always falls to legacy leading-`[...]` strip (`:612-615`). Second strip of same token parser as row 12. | HUD exposes structured `(action_id, verb)`; mobile renders verb only. |
| 53 | `game/src/ui/mobile_touch_ui.gd:478,41` | TECH_DEBT | P2 | `hold` read at `:478` never used; `_tool_badges` (`:41`) declared never used (lead grep). | Delete both. |
| 54 | `game/src/ui/mobile_touch_ui.gd:621` (vs `:35`) | BROKEN | P2 | `_button_touches.has(_interact_btn_id)` checks int-indexed dict (touch index→id, `:35` comment) for String key — always false; press-glow suppression never engages. | Check values (`_button_touches.values().has(id)`). |
| 55 | `game/src/ui/mobile_touch_ui.gd:435-438,492-494` | BROKEN | P2 | Multi-touch edge (code-confirmed, runtime unverified): first finger release erases `_held_actions` + dispatches release while second finger still holds same button. | Track per-action touch count. |
| 56 | `game/src/ui/map_clues_overlay.gd:425-456,522-552,682` | UNVERIFIED_PORT_DECISION | P2 | Lead-viewed `docs/reference/clip_20261203_steam_full/clean/KF037_04m20s_map_first_floor.jpg`: shipped angled parchment over live world, right rail AUTO→ROOFTOP→SECOND→FIRST→BASEMENT, footer `FLIP BETWEEN MAP AND CLUES [RT]`, clock `119:28`. Port: centered 960×600 sheet over blur+0.72 dim, horizontal tabs, flip text without RT glyph (`:682`), invented floor subtitle (`:539-552`). RT input works (`:134-141` per Leaf E). | Match rail order+glyph or record presentation deviation as PORT_DECISION. |
| 57 | `game/src/ui/hud.gd:6122-6126` + `game/src/ui/map_clues_overlay.gd:739` | TECH_DEBT | P2 | Den map name via `loc("Thieves' Den")` (both sites lead-read) while Guildhall/OldManor siblings keyed; text ∈ st_port, ∉ full-54 values; no `CityMap.ThievesDen`-style key found (lead grep: only Guildhall/OldManor keys in the searched window — full census owed). | Key Den name if authored row exists elsewhere, else keep honest PORT COPY. |
| 58 | `game/src/missions/mission_controller.gd:6755,7068,7242` + `game/src/ui/hud.gd:3532-3534` | BROKEN | P1 | Live KO/respawn/objective lines route `show_stacked_toast → show_text(text,"",eye)` → MAJOR_LOOT glyph + generic cue (lead sed all three sites; `hud:3532-3534` passes `""` icon). Typed helpers (`show_knocked_out` etc.) have **zero callers** outside `ui_toast.gd` (lead grep). DT rows demand per-type icon/cue (NewRow_7/4/16 lead census). Prior 02-80. | Route live lines through typed helpers carrying row icon/cue. |
| 59 | `game/src/ui/ui_toast.gd:243-254` (`show_dropped_loot`) | BROKEN | P2 | Still passes `MAJOR_LOOT_ICON` glyph (`:248`) though DT NewRow_13 `DefaultIcon=S_LootItem_Artifact_Chalice` (lead census) = same decoded `CHALICE_REGION` taken row now uses. | Pass `_atlas_icon(LOOT_SHEET, CHALICE_REGION)`. |
| 60 | `game/src/ui/hud.gd:1587` vs `game/src/ui/ui_toast.gd:304-314` | BROKEN | P2 | Vault-opened live path still `show_stacked_toast(loc("You opened the vault!"))` (no such `ST_Toasts` key); correct `show_vault_opened()` (vault atlas + stinger = NewRow_19) has zero callers. | Call `show_vault_opened()` at vault open. |
| 61 | `game/src/ui/ui_toast.gd:58-69,439-444` + `game/src/core/audio_manager.gd:2280-2281` | STUB_OR_NOOP | P2 | Per-row DT cues now passed verbatim (LOOT_SOUND deleted) but `play_ui` lowercases unknown → falls to registered `ui_click` (`:241,2280-2281` lead grep) — every row incl. vault music stinger audibly plays menu click. Partial 02-81. | Register per-row streams or label cues silent STUB. |
| 62 | `game/src/ui/ui_toast.gd:335-372,426-427` (singleton) | STUB_OR_NOOP | P2 | Mechanism implemented (suppress on duplicate key) but zero callers pass `singleton_key` (lead grep: definition/meta only); DT `SingletonToast=true`×5 (lead census) unwired; replace-vs-suppress semantics undecoded. Partial 02-82. | Wire 5 singleton rows or label STUB; decode semantics. |
| 63 | `game/src/ui/ui_toast.gd:227-239` (`show_stash_value_changed`) | UNVERIFIED_PORT_DECISION | P2 | Reuses `STASH_ICON`; no DT row maps to `StashValueChanged` (23-row lead census; text exists in `ST_Toasts`). Leaf E viewed `docs/reference/clip_20261203_steam_full/clean/KF083_21m10s_stash_deposit_790.jpg`: no toast in frame (pre-deposit prompt only). | Decode broadcaster→row binding or drop to counted fallback. |
| 64 | `game/src/ui/hud.gd:3518-3536` (notification) | UNVERIFIED_PORT_DECISION | P2 | `ShowHudNotification|PlayNotification` grep `game/src`+`game/tests` = 0 (lead); authored `BPUI_Notification.json` `PlayNotification`/`ShowHudNotification`/`FadeShow` (lead grep `:97,117,137`) + `BPI_HudNotification.hpp:7` unimplemented; banner conflates into toast stack + invented `CLUE — NOTICE:` prefix (`loc` at `:3524` region, PORT COPY marked). | Decode `BPUI_Notification` graph; separate notification surface or PORT_DECISION. |
| 65 | `game/src/ui/ui_toast.gd:70,95-96,375,401-421,507-516` | TECH_DEBT | P2 | Lead-viewed `docs/reference/clip_20261203_steam_full/clean/KF056_08m55s_death1_respawned.jpg` (bare icon + white text, minimal dark pill) + `docs/reference/clip_20261203_steam_full/clean/KF100_35m20s_death5_loot_dropped.jpg` (stacked rows, white text, right-edge clip `dropp`/`is no`). Port: 560px teal-bordered smoke panel (`_smoke_style` border `(0.32,0.62,0.64,0.55)`), `TEAL_TEXT` label, 34px icon in bordered well, `AUTOWRAP_WORD_SMART` always full text. | Match shipped pill (white text, bare icon, no border/well); decide wrap-vs-clip. |
| 66 | `game/src/ui/unlock_catalog.gd:319-328` + `game/src/ui/ledger_ui.gd:1063` | INVENTED_LOGIC | P2 | `lock_reason()` synthesizes unlocalised `"Requires Level/Contract %d"`; Ledger LOCKED preview shows it while authored `condition_text()` exists and is used elsewhere (`ledger_ui.gd:830,1040`, `progression_ui.gd:417`). | Prefer `condition_text()` in preview. |
| 67 | `game/src/ui/review_mode.gd:31-35` vs `:155-163` | TECH_DEBT | P2 | Header claims per-sublevel loader calls/budgets; code does one `load_sublevels_async` with `MobileProfile.max_lights()` (comment at `:155-163` itself says one call). Dev-only doc drift. | Fix header comment. |

## Fixed at HEAD (verified-clean — do not regress)

- **HUD/menus:** stash `InputEventAction` hoist above joypad block (`hud.gd:4730` before `:4735`); lockpick per-section completion (`:6030-6075`, all-broken check); gem linear bucket primary (`:5362+`); teal map panel deleted, parchment sole chrome (`:3023-3041` — residual title overwrite is row 11); ledger `FALLBACK_CONTRACTS` deleted + PORT COPY Journal unavailable notice (`ledger_ui.gd:28-29,629-700` region); contract-table Host/Join/IP row removed (`contract_table_ui.gd:256-262`, net calls target real `net_manager.gd:110/122 host/join`); wardrobe Vistara/Primary decline branch (`:1217-1244`) + seats `[0,3]`; prep READY via rebindable `interact` (`mission_prep_ui.gd:328-332,740-746`); progression duplicate BackButton deleted (`:194`); tutorial row hidden by default (`main_menu.gd:806`, KF001 interim: PLAY/SETTINGS/CREDITS/QUIT only, `docs/reference/clip_20261203_steam_full/clean/KF001_00m01s_main_menu_neon.jpg`); quit two-step arm on authored confirmation row (`main_menu.gd:828-843`, PORT_DECISION no window); loading: dead bar/subtitle gone (value-cache API kept), Balthazar `font_display()` + 37px + shadow (2,3) + tint D6F7FE-equivalent `(0.672,0.930,0.991)`, spinner canvas-scaled 160 from authored 240, KF cite corrected to full `docs/reference/clip_20261203_steam_full/clean/KF032_03m35s_loading2.jpg` (`loading_screen.gd:12`, `:204-268`), poll race backstops code-present (120-frame scene-name + 3600 cap, runtime unverified); settings: no modal title built (`settings_ui.gd:537-548` passes `""`; `make_modal` omits title `art_nouveau_theme.gd:677+`), `Settings.Header` key gone.
- **Glyphs/strings:** 106 code regions (62 More + 26 Sheet + 16 Xbox + 2 PadSheet) — lead census: DT 106 distinct sprites all in code, 104 GT-checked rects **0 mismatches** (2 no-UV sprites derive (0,0)); whole-sheet return gone (`icon_texture` null-on-miss `:521-534`); pad badge code deleted (0 `_badge` refs); DT generated==extracted 132 rows; tutorial tables 75/22/12 generated==extracted (Leaf B, spot-agreed); focus ESC protocol wired (`hud.gd:4902` per Leaf B).
- **Touch/map/toast:** press-on-down/release-on-up (`mobile_touch_ui.gd:467-494`); Map button via `ST_HUD/MapButtonLabel` dispatching `map_toggle` (`:211-218`, consumed `hud.gd:4720`); sprint real-dt clamp 0.25, moth branch gone (lead grep Astral = 0 hits); map legend/title/clock/AUTO keyed legs (`map_clues_overlay.gd:533,607-634,693-711,737`); `map_boundaries.gd` fail-closed (Leaf E full read); toast helper icons/cues structure fixed (Lullaby (0,1540,220) / Vault (1024,0,256) / RecallStone (1280,0,256) / Chalice (1024,768,256) — lead GT spot-reads match `ui_toast.gd:44-57`; DT census lead: 23 rows, NoCooldown×23, Singleton×5, timers 60×22+1200×1 → no-timers behaviour correct); toast text templates keyed (`ST_Toasts`).
- **Census/corpus:** decoded UI census 0 unrouted both rulers (lead 91 distinct/105 sites; Leaf F whole-tree mirror agrees); StringTables 54 files/1687 entries/1555 distinct extracted **and** generated identical (lead python: 54 tables dict-equal); `st_port` header arithmetic honest (100/116).

## Lane disposition

| Lane | Scope | Disposition |
|---|---|---|
| A hud | prompts/pause/stash/lockpick/gem/map-root | SELF-COMPLETED by lead (rows 10-20 + clean list) |
| B glyphs/strings | glyphs/ui_strings/focus/tutorial/umg/localization | RETURNED, lead-verified (rows 21-39; row 25 corrected vs leaf flat-glob) |
| C menu/loading/settings | main_menu/loading/settings/theme | SELF-COMPLETED (rows 40-44 + clean list; KF001 leg = Leaf C interim) |
| D ledger/wardrobe/prep | ledger/wardrobe/prep/contract/postmatch/progression | SELF-COMPLETED (rows 45-51 + clean list; KF104/105 legs UNVERIFIED row 50) |
| E touch/map/toast/misc | touch/map/toast/misc files | RETURNED, lead-verified incl. lead KF037/KF056/KF100 views (rows 52-67) |
| F st_port/producer | st_port/build_port_copy_table/parse_locres | RETURNED, lead-verified (rows 1-9) |

## Counts (FINAL — recomputed from table above)

- Finding rows: **69** (ids 1–67 + addendum 68–69 sequential). Severity: **P0×0,
  P1×6** (rows 1, 21, 35, 51, 58, 68), **P2×63**.
- Tags: BROKEN×18, TECH_DEBT×19, UNVERIFIED_PORT_DECISION×13, STUB_OR_NOOP×8,
  PARSER_DEFECT×4, BAD_TEST_OR_GATE×3, INVENTED_LOGIC×4. (Sum 18+19+13+8+4+3+4 = 69.)
- Fixed-at-HEAD verified-clean groups: 4 bullets (HUD/menus, glyphs/strings,
  touch/map/toast, census/corpus) — prior P1s closed there are not counted above.
- Status: FINAL. Zero pending markers (verified by grep in lead reply).

## Appendix A — Self-completion evidence (Lanes A/C/D, lead-run this session)

Lane A (`hud.gd`) verdicts, each re-derived by lead grep/sed at HEAD `1c8dc3ca`:

- Stash touch path FIXED: `InputEventAction` branch hoisted to `:4730`, joypad block
  follows at `:4735`; comment `:4727-4729` states the type argument explicitly.
- Lockpick FIXED: `_attempt_lockpick_strike` (`:6030-6075`) flags the hit section,
  then requires every flag true before advancing/finishing; jam path unchanged.
- Lockpick prompt STILL OPEN (row 18): `key_label("SpaceBar"/"Escape")` at
  `:2896-2897`; neighbouring comment documents intent, not rebind routing.
- Gem FIXED-primary / dead-tail (row 20): linear bucket `int(amount*layers)` at
  `:5378-5380` region; picker loop retained below it.
- Map chrome FIXED except title (row 11): teal panel deleted (`:3023-3041`),
  parchment hosted in `_map_root`; `:6127` still overwrites aliased title.
- Pause STILL OPEN (rows 15-17): bare `_loc_upper` literals `:3388-3431`;
  `_loc` bypass `:5499-5501`; no BlockPlayer/ToMainMenu buttons; footer + version
  `:64,3451-3472`. Authored keys lead-grepped in `ST_GeneralUI.json:33-38`.
- Prompts STILL OPEN (rows 12-14, 19): `[KEY]` reparse + E-only remap both setters;
  literal `"F"` keycaps `:2470,2543`; 380px rows / 340px mins; Den icon hides on miss
  `:4408-4410`; `format_legacy` test-only (grep: def + `test_input.gd:300-302`).

Lane C (`main_menu`/`loading_screen`/`settings_ui`/`art_nouveau_theme`) verdicts:

- Tutorial FIXED-hidden: button built `:791-797`, `visible=false` `:806` with FTUE
  predicate cited (`BPUI_MainMenu.json:774-1016`); Leaf C interim KF001 view agrees:
  `docs/reference/clip_20261203_steam_full/clean/KF001_00m01s_main_menu_neon.jpg`
  shows PLAY/SETTINGS/CREDITS/QUIT only. No getter exists to show it (row 44-adjacent).
- Quit IMPROVED-partial: two-step arm on authored confirmation row
  (`main_menu.gd:828-843`); no `BPUI_ConfirmationWindow` widget built — labelled
  PORT_DECISION in code. Counted under FIXED list, not a finding row.
- Anchors/logo/focus/backdrop STILL OPEN (rows 40-43): fractions vs authored 256 pad;
  logo crop vs authored 960 brush; GOLD focus, no glyph element; volumetric-off
  scalars vs authored volumetric-on fog. Lead sed-verified each block.
- Loading FIXED (clean list): comment cite corrected to full KF032 path
  (`loading_screen.gd:12`), Balthazar via `font_display()` (`:204-205`), 37px +
  shadow (2,3) (`:258-266` region), spinner 160 canvas-scale from authored 240
  (`:226-230`), tint `(0.672,0.930,0.991,0.96)` = D6F7FE, dead bar/subtitle removed
  (`:45` + value-cache API). Poll backstops present in code (`:95-133` region);
  runtime race outcome NOT executable in this lane — marked code-present only.
- Settings FIXED: `make_modal(..., "", "")` (`settings_ui.gd:537-548`); theme helper
  omits title for empty text (`art_nouveau_theme.gd:677+`, title-null branch).
  Prior `Settings.Header` defect closed; no invented modal title remains.

Lane D (`ledger`/`wardrobe`/`mission_prep`/`contract_table`/`post_match`/`progression`):

- Ledger FIXED: `FALLBACK_CONTRACTS` const gone (grep: deletion note only
  `ledger_ui.gd:28-29`); empty catalog → `pass` + PORT COPY Journal notice in
  `_refresh_journal` (lead sed `:629-700` region). Black Market notice unchanged.
- Co-op PARTIAL (row 51): Host/Join/IP row removed (`contract_table_ui.gd:256-262`
  comment + bottom row free-play/deploy only `:262-330` region); transport names
  align (`net_manager.gd:110 host`, `:122 join` lead grep); SessionSelect browser
  itself still unbuilt despite generated layouts existing (parse_umg generic).
- Wardrobe FIXED-branch: `DeclineVistaraSwap` seat 3 / `DeclinePrimarySwap` seat 0
  (`:1217-1244` lead sed), seats `[0,3]` (`:93`), candidate row hidden for signature
  seats (`:1298`). Residual: header still says "pickers ONLY slot1/slot2" while
  prior revalidation noted a collapsed primary picker in the dump — picker-tree
  presence not fully re-censused this session; default `slither_sap` slot-2
  (`:258`) remains pin-against-`DefaultLoadout` only (prior 02-53 sub-claim).
- Prep MIXED: READY rebindable FIXED (`:328-332` + `:740-746`); select-by-id FIXED
  (`:1515-1530`); hidden `_controls_lbl` (row 45), env hooks (row 46), hardcoded
  duration tables (row 47), 1280×720 floor (row 48) remain, all comment-labelled.
- Progression PARTIAL: duplicate BackButton deleted (`:194-196` comment + footer
  single control); standalone 1100×660 EXPANSION panel remains (row 49).
- Postmatch UNVERIFIED (row 50): haul rows keyed, totals comment-claimed to match
  banked `money_taken`; lead did not view KF104/KF105 pixels this session and did
  not trace the payout producer, so Original/gross basis stays open for Lane D-final.

## Appendix B — Census detail (lead reproductions cited in rows)

- Glyphs: `KBM_MORE_REGIONS` 62 + `KBM_SHEET_REGIONS` 26 + `XBOX_SPRITE_REGIONS` 16
  + `PAD_SHEET_REGIONS` 2 = 106 `Rect2` entries (regex count, this session).
  DT rows 132, distinct sprites 106, all 106 present in code dicts (python set diff
  = empty). Extract GT rect compare: 104 sprites carry `BakedSourceUV`+dimension,
  104 checked, 0 mismatches; `S_Controller_PC_A` / `S_Controller_Xbox_Confirm`
  derive (0,0) from `BakedRenderData` (Leaf B). `S_Controller_PC_Plus` exists in
  extract, absent from DT and code (row 28).
- StringTables: extracted recursive 54 files / 1687 entries / 1555 distinct;
  generated recursive identical counts and per-table dict equality 54/54 (lead
  python this session). Flat generated subset (top-level only) 36 files / 1411
  entries / 1289 distinct — explains Leaf B's 36/1411 figure; row 25 stands because
  `UIStrings.table()` joins flat (`TABLE_DIR+name`, `ui_strings.gd:17,27`).
- Localization: `en.csv` 3404 keys == `sources.json` 3404 keys; distinct English
  values 2946; duplicate values 253; differing de-DE among dups 34 (lead csv census:
  `Continue`, `Takedown`, `Unlimited`, `0`, `None` examples). Reverse-map builders
  first-wins at `localization.gd:219-220,239-240,263-264` (lead sed).
- UMG layouts: 225 files; text nodes 296 all dict-typed 0 string-typed; brush nodes
  298; `min_desired_size` 0; width/height-override nodes 208; slot-key census
  padding 469, h-align 679, v-align 713, alignment 136, auto_size 100 (lead python
  walks this session). Dispositions: 225 layouts, 66 consumable / 159 reference_only.
- Tutorial: `DT_RichTextInputs` 14 rows (lead json), `Look` sole `FallbackActions`
  bearer → `IA_LookGamepad`; `videos.json` 15 ids (lead json list); generated
  tutorial tables 75 / 22 / 12 entries (lead json) matching Leaf B equality claim.
- st_port: `count=100`, `sites=116`, `len(strings)=100`, distinct texts 100,
  `w3.*` 48 (lead json + Leaf F). Decoded UI census (lead): 91 distinct / 105 sites,
  unrouted vs port∪ST54 = 0, vs +sources = 0. Prior 9 unrouted all in_port at HEAD.

## Appendix C — KF pixel record (full paths; bare ids never used)

- `docs/reference/clip_20261203_steam_full/clean/KF001_00m01s_main_menu_neon.jpg` —
  Leaf C interim view: menu idle, PLAY/SETTINGS/CREDITS/QUIT, no tutorial row.
- `docs/reference/clip_20261203_steam_full/clean/KF037_04m20s_map_first_floor.jpg` —
  lead view: angled parchment over live world, right rail AUTO/ROOFTOP/SECOND/
  FIRST/BASEMENT, footer FLIP BETWEEN MAP AND CLUES + RT glyph, clock 119:28.
- `docs/reference/clip_20261203_steam_full/clean/KF056_08m55s_death1_respawned.jpg` —
  lead view: small bare icon + white "has respawned" text on minimal dark pill.
- `docs/reference/clip_20261203_steam_full/clean/KF100_35m20s_death5_loot_dropped.jpg` —
  lead view: stacked drop/objective rows, white text, right-edge clipping.
- `docs/reference/clip_20261203_steam_full/clean/KF003_00m04s_loading1.jpg` — cited
  from prior 02-33 only (pad `Ⓐ` focus); NOT re-viewed this session (row 42 pixel leg
  marked UNVERIFIED accordingly).
- `docs/reference/clip_20261203_steam_full/clean/KF032_03m35s_loading2.jpg` — cited
  as the corrected loading proof path in code (`loading_screen.gd:12`); pixels not
  re-viewed this session.
- `docs/reference/clip_20261203_steam_full/clean/KF053_08m45s_death1_ko_lightning.jpg`,
  `docs/reference/clip_20261203_steam_full/clean/KF083_21m10s_stash_deposit_790.jpg` —
  Leaf E views (no toast in either frame); lead confirmed files exist by ls only.
- `docs/reference/clip_20261203_steam_full/clean/KF104_37m16s_mission_success_haul_4635.jpg`,
  `docs/reference/clip_20261203_steam_full/clean/KF105_37m26s_mission_success_xp_244.jpg` —
  existence ls-confirmed; pixels NOT viewed by lead (row 50 UNVERIFIED).

## Appendix D — Not verified / limits of this lane

- No Godot/make/CI execution (brief): AtlasTexture pixel crops, RichText BBCode
  rendering, grab_focus synchrony, UMG builder visual output, loading poll race
  outcome, multi-touch release timing, and toast tweens are code-assessed only.
- Lane A/C/D Depth-2 finals never returned; Appendices A-C are lead self-completion
  greps, narrower than a full leaf read (hud.gd skimmed by targeted blocks, not
  every line). Residual hud interior defects beyond the blocks above are NOT
  excluded by this file.
- UE duplicate-DT-key resolution (`Enter`, row 26) and `Text_FallbackKey` show/hide
  branch (row 19) have no decoded bytecode in inspected dumps: UNVERIFIED beyond
  widget inventory (`BPUI_InputActionIcon.hpp:7-16` lead-read).
- Wardrobe picker-tree census and postmatch payout-producer trace (rows 50, App.A)
  remain owed to a Lane D-final; both are explicitly marked, not silently closed.

## Addendum — user-reported "three debrief panels missing" (lead-verified)

The three authored panels are the left stack in
`docs/reference/clip_20261203_steam_full/clean/KF030_03m25s_mission_prep_vault_heist.jpg`
and `docs/reference/clip_20261203_steam_full/clean/KF031_03m30s_mission_prep_countdown.jpg`:
(1) Location — map name + splash + flavor, (2) Mission — title/duration/body,
(3) Contract — title/body. Dump proof: `extracted/json/UI/MissionLobby/BPUI_MissionLobby.json`
`BriefingPanel` SizeBox WidthOverride 1250 (`:6284-6308`) hosting MapOverlay/
MissionOverlay/ContractOverlay with `MapNameText:1120`, `MapFlavorText:1069`,
`MissionTitleText:1266`, `MissionDescText:1164`, `MissionDurationText:1216`,
`ContractTitleText:1020`, `ContractDescText:968`. (KF029 is the pre-prep confirm
modal; KF033 briefing letter is a separate post-loading screen, present in
`hud.gd` mission-letter flow — not part of this finding.)

| # | Location | Tag | Sev | Evidence vs UE5/KF | Fix |
|---|---|---|---|---|---|
| 68 | `game/src/ui/mission_prep_ui.gd:593-603,765-773` | BROKEN | P1 | All three cards ARE built and populated (`_make_card` Location `:604-608`, Mission `:640-646`, Contract `:675-680`; refreshes `:1543-1556`, `:1612-1635`, `:1686-1691`; `_ready:241` + `open_prep:253` call `_refresh_all`) — but inside `PrepLeftCardsScroll` (ScrollContainer, `PRESET_TOP_LEFT`, position (28,34), `:593-602`) whose height is never set positive: `_build_all` sets no bottom offset, and `_ensure_stage_size` sets `lc.offset_bottom = -maxf(size.y - 34.0 - 12.0, 0.0)` (`:770-773`) — negative under TOP_LEFT anchors (anchor_bottom=0) → viewport height collapses to 0 → entire three-panel stack clipped invisible (matches user report; code-evident, runtime not executed per lane). Authored `BriefingPanel` is a fixed 1250-wide SizeBox showing all three at once (KF030/KF031). Existing test only pins scroll existence (`game/tests/test_t05_ui_contract.gd:253`), not visibility/height. | Set `offset_bottom = size.y - 12.0` (positive, TOP_LEFT) or anchor scroll bottom to viewport; add visibility/height test at 720p+1080p for all three cards; remove scroll if stack fits authored layout. |
| 69 | `game/src/ui/mission_prep_ui.gd:604-640,667-672` | INVENTED_LOGIC | P2 | Deviations visible once row 68 is fixed: invented `"LOCATION"` header label (`:604-608`, PORT COPY; authored panel title IS the map name, KF030) and invented 380×28 `OptionButton` MissionSelector (`:667-672`) inside Mission card — authored MissionOverlay shows static title/duration/desc (KF030/KF031; dump `MissionButton`/`MissionTitleText`/`MissionDurationText` above), no dropdown. Art box also shrunk to 152px (`:619-640` comment admits 720p compromise). | Drop LOCATION header (title = map name); replace OptionButton with authored button/title presentation or label EXPANSION; restore authored splash proportions. |
