# T09 — UI, HUD, Menus, Localization (Wave 1 + Depth-2 merged dossier, 2026-12-11)

- HEAD: `b5ee979cd2c032415acc325460e581850bba0496` (Wave-1 draft was at `970f1ccc`)
- Scope: `game/src/ui/` = 27 `.gd`, 24,632 lines (`hud.gd` 7,112; `wardrobe_ui.gd` 1,947;
  `mission_prep_ui.gd` 1,824; `settings_ui.gd` 1,408; `ledger_ui.gd` 1,350; `main_menu.gd` 1,218;
  `post_match_ui.gd` 1,124; `map_clues_overlay.gd` 980). Each lane verified depth-2.
- Method: **No Godot/Ghidra/game run — runtime claims = `not verified`.** Wave-1 claims
  (hud PromptTake*, 0 VideoStreamPlayer, 371 `Color(`, 225 UMG layouts/probe-only consumer)
  each re-proved/refuted with worker grep+recounts below.
- Key correction up front: **no `tools/parse_localization*.py` exists** — StringTables flow
  through `parse_tables.py:332-334`, locres CSVs through `parse_locres.py` (T09-10).

## Counts

| Verdict | Lanes |
|---|---|
| KEEP | T09-01 hud prompts (arch; 4 literal sites REWRITE), T09-04 contract/ledger/prep, T09-06 unlock_catalog, T09-10 StringTables (4) |
| REWRITE | T09-02 menus/settings, T09-06 wardrobe (leg), T09-07 ui colors, T09-08 maps (leg) (see sections) |
| PORT-MISSING | T09-03 movies playback + DA_Tutorial steps, T09-04 post-match tip, T09-05 ping/radial, T09-08 map sprites+transient, T09-09 runtime wiring (5) |
| DELETE | 0 — UMG builder blocked by probe census (T09-09); nothing meets delete bar |

## T09-01 — hud prompt composition vs `PromptTake*` — **KEEP (architecture), 4 literal sites REWRITE**

Wave-1 claim **refuted as framed, mechanism confirmed shipped-side**: no `PromptTakePurse`
key exists anywhere in `extracted/json` (grep 0); purse prompt is runtime `{Item}` substitution.
Shipped (`ST_Interactables.json:11-54`): `PromptTakeItemSingle="Take {Item}"`,
`PromptTakeItem="Take {Num} {Item}"`, `PromptTakeDown="Takedown"`, `PromptPickpocket="Pickpocket"`,
`PromptOpen/PromptClose`; hold marker is authored template `ST_HUD.json:22 Interact.HoldAction="[Hold] {action}"`;
`ST_Screens Screen.Continue="Continue"`. Live `[F] [HOLD] TAKE PURSE` = glyph + HoldAction + Take{Item}.
Port composition correct: `InputGlyphs.prompt` (`input_glyphs.gd:211-215`, live InputMap key
`:165-207`), device-delegated (`hud.gd:5115-17` → `thief_character.gd:4782-83`, 17+
`get_interact_prompt` implementers), `_set_prompt` re-keys legacy E only (`hud.gd:6906-6944`),
table-driven CONTINUE (`hud.gd:1855,3291`), exemplar `loot_item.gd:330-338`.
Divergent literal sites (ranked): (1) `loot_inventory.gd:552,556-557` `"Take %s"/"Steal %s"`
bypass `PromptTakeItemSingle/{Num}` — common loot path; (2) `thief_character.gd:4813`
`"[HOLD] TAKEDOWN"` bypasses PromptTakeDown+HoldAction; (3) `guard_ai.gd:3428,3430`
`"LOOT %s"/"PICK POCKET"` vs authored `PromptPickpocket`; (4) `thief_character.gd:4777,4786,4789`
disguise/steal literals, no authored row; (5) `hud.gd:1670-71` deposit `"[F] %s"` vs authored
`ST_HUD.Stash.depositPrompt` (unused). Counts: hud `InputGlyphs.` 27 lines, `st_*` 57,
`InputGlyphs.prompt(` 2 real sites.

## T09-02 — main_menu / settings / mobile_touch — **PARTIAL (REWRITE)**

Shipped (`BPUI_MainMenu.json`): 5 buttons PlayTutorial/Play/Settings/Credits/Quit (ST_Screens
`Screen.MainMenu.*`), `LoadThievesDenLevel`; `BPUI_TitleScreen` + `BPUI_ConfirmationWindow`
(Quit→`Screen.MainMenu.Quit.Confirmation`, OnQuitGameConfirmed, login/queue widgets);
`BPUI_SettingsMenu` tabs General/Video/Audio/Controls, rows in `BPUI_Settings_{General(8),
Video(13),Audio(4),Input}.json` (FOV 80–100 st1, ResolutionScale 25–100, volumes 0–100,
sensitivity curves), **no DA settings asset**. Port menu order/labels/focus RE-aligned
(`main_menu.gd:716-842,981-1027`) but responsive fracs/chrome hardcoded (`:43-48,304,353-489`).
Divergences: (1) **HIGH quit**: shipped confirmation window vs port two-press relabel
(`main_menu.gd:892-902` — the file's sole PORT_DECISION); TitleScreen login/queue absent.
(2) **HIGH PLAY**: shipped→ThievesDen vs port boots contract#1 directly (`:808-813,1116-1138`).
(3) **HIGH video rows**: DisplayMonitor/MotionBlur/PostProcess/Shadow/Texture/ViewDistance
omitted-collapsed (`settings_ui.gd:654-670`), duplicate GraphicsQuality dropdown (`:759-777`),
ranges hardcoded (`:23-47`, FOV 50–105 vs shipped 80–100). (4) Analytics row + single-curve
sensitivities missing. (5) Persistence via `SaveSystem.data['settings']`→`user://tat2_save.json`
(`:262-267,528`; NO ConfigFile). (6) **mobile_touch wholly port-invented** (`mobile_touch_ui.gd`
122-579; 14 buttons, TOUCH_* tokens) — no shipped counterpart beyond MobileFontScale 1.5;
must be labelled EXPANSION or removed per owner rule (currently unlabelled risk).

## T09-03 — tutorial text vs movies — **PORT-MISSING (playback + step engine); text KEEP**

Claim A **refuted literally, confirmed in substance**: `grep VideoStreamPlayer game/src` = 2 hits,
both comments (`tutorial_ui.gd:36,88` "no VideoStreamPlayer in the port yet"); broader
`VideoStream|.ogv|.mp4` = 3 comment hits. **Zero playback code/consumers** of `videos.json`.
Claim B **confirmed**: `videos.json` 15 ids (1 Intro + 1 Splash + 13 Tutorial/FTUE),
15 `.ogv` on disk via `tools/convert_videos.py`; extracted-tree mp4s = 0 (side-channel).
Port binding is inference-only (`tutorial_ui.gd:60-92`: 6 bound, 8 UNBOUND, FileMediaSource
NOT_EXTRACTED; `[VIDEO]` marker only `:471-478`). Text source is StringTables (75+22+12 rows,
`ui_strings.gd:33-37` → generated `ST_Tutorial*.json`, rendered `:453`) — faithful.
**DA_Tutorial step layer wholly absent**: `TATTutorialScript` ×7 NEEDS-PRODUCER
(`static_gaps.json:1537-1543`; producer output in `/tmp/.../class_assets.json`, Actions `"<deep>"`),
port has **no step engine** (browser-only, ESC `:154-165`) — static_gaps' "consumer tutorial_ui
step engine" note is **false**. `[SPACE] CONTINUE` lives in HUD letter (`hud.gd:1855`), not tutorial.

## T09-04 — contract_table / ledger / mission_prep / post_match — **KEEP ×3, tip PORT-MISSING**

`contract_table_ui.gd` KEEP data-driven (`GameData.contracts` `:310-318`, display `:331,364`;
`game_data.gd:835` ← `contracts.json`, 16 contracts). `ledger_ui.gd` KEEP (`unlock_catalog.gd:19`
prices/gates fail-closed `:34-35,725`). `mission_prep_ui.gd` KEEP-with-divergence (missions
`:1477-1483` from `contracts.json` durations; fallback `LOC` consts `:28-29`, minutes tables
`:1649-1657` match today, description literals `:1670-1685` + labelled PORT COPY templates).
**Post-match tip PORT-MISSING**: shipped `DA_PostMatchFeedbackTips.json` (TATPostMatchFeedbackTipDataAsset)
= exactly 1 tip (Mask_BreakInvisibility sprite + "Thick as Thieves is a game of stealth…stay quiet",
key `21A42C9E…`); grep in `game/src` for Tip/DA_PostMatch = **0 hits**, no producer output landed
(only config ref `project_settings.json:593`). `post_match_ui.gd` XP/haul itself table-driven
(`:457,505,681-740`, sole literal labelled PORT `XP earned:36`). Hooks verified
(`mission_controller.gd:55,61,2328,3647`).

## T09-05 — ping_radial vs DA_PingSystemInfo + DA_TATRadialSettings — **PORT-MISSING data layer (HIGH)**

Wave-1 "hardcoded today" **CONFIRMED**: `ping_radial_ui.gd` has zero generated reads
(only `preload ui_strings:11`). Shipped (`UI/PingSystem/DA_PingSystemInfo.json`,
OSEPingSystemInfoAsset): 19 PingInfo (16 ShowInMenu, 8-digit quirks aside), tags
`PingSystem.Context.Going/Enemy`, colours (Go FFFFFF, Enemy C03D42, Going D250AA,
Mechanical FFAC00, Suspicion/Locked 99A0E8), ST_Social names/sprites/audio, SprayPages ×1
(8 sprays), PingResponseInfo ×3. `DA_TATRadialSettings`: inputs IA_Radial_Directional/Cancel/
Next/Prev/Select×2, deadzone **0.25**. Both NEEDS-PRODUCER (`static_gaps:1213-1229`) but producer
output exists in `/tmp/.../class_assets.json`.
Port hardcoded: LABEL_COUNT=3 (`:13`), invented COLORS triples (`:14-18`, **none matches any DA
hex**), radii 98/34 (`:44-45`), dividers `[150,270,30]°` (`:50-57,93-99`), labels Question/X/Alert
(`:77-84`), no deadzone anywhere; HUD wheel ±120 hardcoded (`hud.gd:3105-3125`). 16 menu contexts
+ responses/sprays unreachable. Closer: producer→`generated/ui/ping_system.json`+`radial_settings.json`
→ sectors/colours/deadzone from data (19→3 mapping itself **not verified**).

## T09-06 — wardrobe/unlock_catalog vs DA_CharactersMetadata — **catalog KEEP; wardrobe REWRITE**

Shipped `DA_CharactersMetadata.json` (TATCharactersMetadata): 2 characters (Chameleon/Spider),
per-char loadout configs (Avail/Default/Featured), outfits 26/28, starting gear, **no prices**
(prices via `DA_UnlockableContentEntries` → `parse_unlocks.py:94-111` → `unlocks.json`: 68 entries,
CuckooClock 7500/C6, Chameleon 10000/C3). Port `unlock_catalog.gd` **KEEP**: fully producer-driven
(`:19,50-134` reload fail-closed, `:193-255` accessors, **zero hardcoded prices**); wardrobe outfits
from generated DT metadata (`:1744-1778`).
Wardrobe REWRITE (no DA producer, no `characters.json`): signatures/slots hardcoded
(`wardrobe_ui.gd:89-100`: VistaraDiamond seated fixed `[3]` — **DA seats Primary1+Secondary2,
Vistara in neither Avail/Default**), `_default_slots()` inventions (`:247-261`), mesh/transcription
lists (COTTER 18, CARD 10, `tool_preview.gd:18-27 TOOL_MESHES` incl. insult_fairy). Divergences:
outfit cycler bypasses ownership (`:1365-1387`); level tag regexed from copy (`:1392-1399`);
thief id drift `disguise≠glamour`, `fairy` collapses CuckooClock+Pickpocket (`thief_character.gd:666,670`),
`dash` absent from DA ToolAvail. Cited audit lines `:511,520,4290` are now **stale/drifted**
(sprint/wall-climb) — live transcription at `:651-674`.

## T09-07 — DA_UIColorsData palettes — **REWRITE (claim CONFIRMED with counting caveat)**

Recount: `Color(` occurrences in `game/src/ui/*.gd` = **371** (364 lines/19 files; Δ7 ternary
double-hits e.g. `hud.gd:853`). Top: hud 142 occ, art_nouveau_theme 81, map_clues 25, wardrobe 20,
mission_prep 16. Shipped `UI/Data/DA_UIColorsData.json` (TATUIColorsData): **4 palettes, 8 colours**
— Success 8BFF92/4D9754, Error FF8773/AF423A, Caution F9F7AA/B39F4A, Processing 85CCE2/438FAC
(Light/Dark). NEEDS-PRODUCER (`unparsed86.md:86`); dump2 producer output truncates to `<deep>`;
**no generated ui-colors JSON** (`generated/ui/` = layouts + dispositions + stealthball only).
Port: grep consumers = **0**; none of the 8 hexes appear in `game/src`/`game/data`.
`art_nouveau_theme.gd` self-documents "no UE cooked source exists…theme file is source of truth"
(`:22`). Divergence quantified: **0/371 data-driven**. Closer: producer emit full Light/Dark →
theme/hud semantic mapping; Light-vs-Dark selection rule **not verified**.

## T09-08 — city-map sprites DA_MapActorSprites + transient actors — **PORT-MISSING (both)**

Shipped complete: `DA_MapActorSprites.json` 23 Tag→{Sprite,Hex,A,Size} (Player 65FFFE/75,
EscapeRoute×5, MajorLoot, Vault/QuestLoot, Door/Exit…); `DA_TransientMapActors.json` 1 entry
`TransientMapActor.PlayerKO` (general-area radius 350, colour FFCE00, update 10 Hz).
Both NEEDS-PRODUCER (`static_gaps:1420-1427,1528-1535`); standalone producer only, **no landed
generated map_sprites/transient JSON** (INI binding survived: `parse_project_ini.py:902-903`).
Port: `hud.gd:913-1097 TacticalMapDraw` fully procedural (r3.2 dots, diamonds, triangles, rings —
no `draw_texture`, no SpriteTable lookup); `map_clues_overlay.gd` hardcoded tabs/legend
(`:29-30,699-722`); `map_boundaries.gd:22-27` reader returns `[]` (no tatlevel bounds) ⇒ 64 m
FALLBACK BOUNDS stand-in. Grep `PlayerKO|GeneralArea|TransientMapActor|SpriteTable` = **0**.
Boundaries/2048-px anchors unused; screen-constant px vs authored SpriteSize 46–100.

## T09-09 — umg_layout_builder vs UMG dumps — **KEEP-as-library; PORT-MISSING runtime wiring**

Claim A **CONFIRMED**: 225 layouts exactly (`generated/ui/layouts/**/*.json` recursive);
census `layout_dispositions.json`: consumable 66 / reference_only 159 / 147 widget types;
producer `tools/parse_umg.py`. Claim B **CONFIRMED**: `grep umg_layout_builder|layouts/ game/src`
= **NONE** (hud `:93` stealthball only); sole preload `game/tests/probe_umg_441.gd:18`
(+ `run_tests.gd:12148-49`). ⇒ **DELETE blocked** — retirement must be a set {builder, probe, census}.
Builder (`umg_layout_builder.gd` 145 ln) faithful skeleton (TYPE_MAP 15 `:16-32`, anchors/offsets
`:127-145`) with large silent drops over 225 trees: slot padding×469/align×679+713/align×136/auto×100,
node size overrides ×197/179, brush×298/visibility×272/font×268/colour×215/`is_variable`×388 all unread;
`min_desired_size` read (`:104-109`) occurs **0×** in dumps (dead branch). Animations (64/225 layouts)
ignored — no timeline field in `tat2.umg/1`; `BP_MapNode.json` (TimelineTemplate ×1) excluded by
producer glob `BPUI_*` (`parse_umg.py:621`) ⇒ 0 MapNode layouts. Closer: wire-vs-retire decision +
glob/timeline producer fix (travel semantics = T04 den-hub lane).

## T09-10 — localization StringTables ×54 + LevelSequence ×3 — **KEEP tables; sequences bespoke-PORT**

StringTables **PASS 54/54 identical**: shipped `extracted/json/StringTables/**` 54 files,
1,687 keys; generated `tables/StringTables/**` 54/54, **0 diff** (full entries-dict equality).
Premise correction: **no `parse_localization*.py`** — tables via `parse_tables.py:332-334`,
locres CSVs via `parse_locres.py` → `localization/{en,de-DE,…}.csv` (3,405 rows) + sources.json.
Consumer `ui_strings.gd:17,33-48` (table cache; PORT COPY `st_port.json` 100 entries checked
first `:25,59-99`); usage `st_*`×251 across 132 distinct table+keys, **0 missing**; 176/231 calls
carry fallback literals (dead while resolving, drift risk). Only 19/54 tables named literally;
rest data-driven/unused (`loc()` coverage vs sources NOT verified).
LevelSequence×3 **zero-consumer CONFIRMED**: `LS_PlayerEscapedFade` (escape point),
`LS_Airship_Launch` (Guildhall_Sequencer binding), `LS_Electrotype_Booth_Interact` — grep
`LevelSequence|MovieScene|sequence_player` + asset names in `game/src`+`generated` = **0**.
Recommendation: **do not build a generic Sequencer player, do not delete extracted evidence** —
port 3 bespoke AnimationPlayer recreations keyed to their BP call sites; track semantics need
BP graph read (not verified).

## Closing queue (Wave 2, named)

1. T09-03: VideoStreamPlayer wiring for 15 bound movies (FileMediaSource trigger RE) +
   DA_Tutorial step-script producer/engine (or proven-dead).
2. T09-05/T09-07/T09-08: land the three NEEDS-PRODUCER outputs as generated JSON
   (ping/radial, ui-colors full Light/Dark, map sprites+transient) with consumers; secrets =
   19→3 sector mapping, palette Light/Dark rule, S_*→T_* equivalents.
3. T09-01: replace 5 literal prompt sites with ST rows (loot_inventory first).
4. T09-02: quit confirmation window; PLAY→ThievesDen; missing settings rows/ranges;
   label-or-remove mobile_touch per owner rule.
5. T09-04: post-match tip producer+consumer. T09-06: DA_CharactersMetadata producer →
   wardrobe/thief rosters data-driven (kill Vistara fixed seat or document BPUI source).
6. T09-09: wire-vs-retire decision for builder+probe+census as a set; BP_MapNode glob fix.
7. T09-10: 3 bespoke LevelSequence recreations; fallback-literal drift sweep (176 sites).
8. All: serialized `tools/godot_locked.sh` UI-suite rerun Wave 3 — **not verified** this wave.
