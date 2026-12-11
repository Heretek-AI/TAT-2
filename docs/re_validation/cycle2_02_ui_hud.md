# Cycle 2 Phase B — 02_ui_hud RE & PROVE (Depth-1 lead compile)

**HEAD:** leaves verified at `a70ac6e3383cfdab141de837ac247d33e8e77a41` (branch `rewrite`);
lead re-spot-verified worst anchors at compile HEAD `06bd3526b4ad89c64bea11c709a6d4f883e5681a`
(`post_match_ui.gd:892`, `hud.gd:4614,1008,6300`, `main_menu.gd:806,916` — lines unchanged).
Dispatch pins `2753348e`/`6ff4bff5` are stale. Inputs: `docs/loop/MASTER_PROMPT.md`,
`docs/loop/cycle_2/audit/INDEX.md`, `docs/loop/cycle_2/audit/02_ui_hud.md` (38 findings:
P1×5 `UIH-02..06`, P2×33 `UIH-01,07..38`) + leaf-C UNVERIFIED items.
**Rule:** read-only RE wave — no code edits, no Godot run (runtime behaviour **UNVERIFIED**,
Godot lines below are static code proof only). UE sources searched read-only:
`tools/ue4ss/output/CXXHeaderDump/` + `*.usmap`, `extracted/json/**`, `game/data/generated/**`,
`docs/reference/clip_20261203_steam_full/clean/` (only frames a leaf states it viewed are cited
as visual proof; listed-not-viewed frames are never guessed at).
Verdicts ∈ {`VERIFIED_EXACT`, `MISMATCH_CONFIRMED`, `INVENTED_IN_PORT`, `MISSING_IN_PORT`,
`STILL_UNVERIFIED`}; sub-legs needing a UE dump stay `NEEDS UE5 DUMP` inside the ticket.

**Counts:** 64 tickets (`C2-02-01..64`) covering all 5 P1s, all 33 P2 audit rows (some split
into sub-tickets), the verified-clean prep companions, every leaf-C UNVERIFIED item, and the
in-domain DESIGN-CALL placeholder.
**Histogram:** `VERIFIED_EXACT` ×18 · `MISMATCH_CONFIRMED` ×22 · `INVENTED_IN_PORT` ×14 ·
`MISSING_IN_PORT` ×3 · `STILL_UNVERIFIED` ×7.

## Tickets

`C2-02-01` | UIH-05 (P1) | `INVENTED_IN_PORT` | Godot `game/src/ui/post_match_ui.gd:889-892`
`_payout()` fabricates `{kept:_score, original:_score, money_taken:_score, stashed:0}` when
`get_last_match()` (`save_system.gd:1944-1945`) lacks `match_id`, displayed at `:453-464,496`
(twin fabrication `hud.gd:3600-3605`); banked record is distinct-valued
(`loot_inventory.gd:457-486,530-535`; `save_system.gd:1778-1784` rejects blank-`match_id`
banking, so the fallback surfaces a never-banked score). | UE5.5 exact:
`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:85-94` `FMatchPersistentData{OriginalCarriedLootValue:90,
KeptCarriedLootValue:91, MoneyTaken:94}` — three distinct persisted fields, held by
`UTATMatchPersistenceGameInstanceSubsystem._persistentData` (`TAT.hpp:11053`), fed by
`ClientStashMatchData` (`TAT.hpp:5533`), read as `DisplayData`
(`BPUI_PostMatchRackup_AllPlayers.hpp:22`, `TotalHaul:25-27`); KF104 viewed (Cash £2,845 +
Stashed £790 + Mission £1,000 = Total Haul £4,635, no Original row). Gross-ever computation
body not decoded in headers. | Action: return `{}` fail-closed when `match_id` empty (both
`post_match_ui.gd:892` and `hud.gd:3600-3605`) and add a regression test asserting no haul rows paint.

`C2-02-02` | UIH-06 (P1) | `INVENTED_IN_PORT` | Godot `post_match_ui.gd:519-529` infers a
"Finished Tutorial" row from `remainder = _xp_awarded − _expected_xp()` where
`_expected_xp():832-854` hand-mirrors save pricing (own comment `:837-839` documents the
bogus-row bug class); save already banks `ftue_xp` (`save_system.gd:1550-1562`, exposed
`last_xp_award_detail:1670-1671`) and `_xp_awarded` is a HUD level-delta
(`hud.gd:1778-1789,3809`), not the banked pair. | UE5.5 exact: `TAT.hpp:105-110`
`FMatchPersistentData{XPGained:105, XPGainedArray:106, IsFTUEMatch:110}`;
`FTATFinishedMatchXPGained{AmountXP,CategoryTag}` (`TAT.hpp:1183-1188`); authority
`ATATPlayerState.AuthorityGrantXPWhenMatchEnds` (`TAT.hpp:5690`) → `_persistentXPGainedData`
(`TAT.hpp:11055`); label `extracted/json/StringTables/ST_PostMatch.json:24`
`XP.Breakdown.FinishedTutorial` — FTUE is a banked array entry, never a UI remainder. |
Action: delete remainder inference `:519-529`; render Finished Tutorial only from banked
`detail.ftue_xp > 0`.

`C2-02-03` | UIH-24 | `INVENTED_IN_PORT` | Godot `post_match_ui.gd:649,720-737`: when
`_last_award()` empty or `reason≠"credited"` (guard `:690`), `_xp_rows()` recomputes
Contract/Mission/Getaway/Time via `ProgressionScript.xp_award(...)` + `_loot_counts()`;
credited branch `:707-713` also falls back per-field to `xp_award()` defaults. | UE5.5 exact:
same banked-array contract as `C2-02-02` (`TAT.hpp:106,1183-1188,11055`); KF105 viewed —
UE XP Breakdown paints fixed banked rows (Getaway 100, Mission 20, Major 12, Minor 18);
no `BPUI_EndMatchXPScreen.hpp` in CXX dump, JSON carries `XPGainedArray` as default only. |
Action: fail-closed blank XP rows when credited detail absent; drop `:720-737` recompute and
per-field `xp_award` defaults in `:707-713`.

`C2-02-04` | UIH-02 (P1) | `VERIFIED_EXACT` | Godot `game/src/ui/map_boundaries.gd:56-70`
`for_map()` → `parse(doc.get("map_boundaries"))` (`:88`), fed by `hud.gd:6156-6157`
(`authored` when non-empty); audit premise "producer not emitted / patch pending" is **stale
at this HEAD** — producer live at `tools/parse_tables.py:3488-3546,4466` (landed `f1bf0589`;
`build/qa/w9/parse_tables-map-boundaries.patch` still exists but content already merged),
generated rows present: Guildhall 5, OldManor 6, FTUE 1, ThievesDenTest 1 (=13). | UE5.5
exact: `TAT.hpp:7005-7022` `ATATWorldMapBoundary` (`MapLabel@0x02B0`, `MapType@0x02C0`,
`AutoSwitchBounds@0x02C8`, anchors `@0x0350/0x0360`, `MapRenderTextureHeightOffset@0x039C`,
`_boxComponent@0x03B0`); `extracted/json/Maps/Guildhall/Guildhall_P.json` `_0` anchors
`315,621→1712,1679`, offset `7500` matching generated rows. Sub-leg `STILL_UNVERIFIED`:
root `BoxComponent` carries no serialized `BoxExtent` in dumps (`{99,74.976,99}` at `:2853`
is `_1`'s `AutoSwitchOverlapComponent`), so producer's 100 cm default = **NEEDS UE5 DUMP**
searched (no CDO default in CXX dump) → route to 01_parsers. | Action: close UIH-02 on shipped
maps; delete stale "empty today" headers (`map_boundaries.gd:22-27,54-55`; `hud.gd:6153-6155`)
and the redundant patch file; hand the 100 cm `BoxExtent` proof to 01_parsers.

`C2-02-05` | UIH-10 | `INVENTED_IN_PORT` | Godot `hud.gd:1005-1009`
`elif boundary_source == "fallback"` → draws `FALLBACK BOUNDS - NO AUTHORED
TATWorldMapBoundary`, self-labelled `# PORT COPY (diagnostic…)` at `:1006`; unreachable on
the 4 shipped maps today (rows non-empty per `C2-02-04`) but shipped code reachable on any
map with missing boundaries; fail-closed residuals remain at `map_boundaries.gd:96`
(invented 16×0.5×16 size), `:198` (Y-slack). | UE5.5: `FALLBACK BOUNDS` = 0 hits in
`TAT.hpp` + `extracted/json/UI/MapTool/BPUI_MapToolDisplay.json` (searched); authored map is
`ATATWorldMapBoundary` `MapMaterial`/`mapTexture`/anchors (`TAT.hpp:7011-7014`). KF037/KF038/
KF092 exist in `clean/` (not viewed this leaf — no visual claim). | Action: gate the
diagnostic string behind a debug flag so it can never render in shipping play.

`C2-02-06` | UIH-03 (P1) | `MISMATCH_CONFIRMED` | Godot `hud.gd:4614-4628` spectate branch
consumes RIGHT/TAB/LEFT/ENTER/KP_ENTER/SPACE only; ESC falls through to `_process:4948`
`_toggle_pause()` over the live spectate overlay (no `_spectate_live` guard in poll
`:4917-4948` or `_toggle_pause/_set_paused:6541+`); pad spectate `:4768-4781` likewise
leaves B unstamped — unlike letter/lockpick/ping which consume ESC first. | UE5.5 exact for
cycle/finish, none for ESC: `TAT.hpp:6132-6144` `ATATSpectatorPawn` has only
`_cycleNextPlayerAction/_cyclePrevPlayerAction/_finishEscapingAction`;
`extracted/json/UI/HUD/BPUI_HUD.json` `SpectatorUI` + `CycleNext/PrevSpectator`;
`BPUI_SpectatorFollowedPlayerInfo.json` display-only; `GA_Player_FinalKO_Respawn.hpp:15`
`TryEnableSpectatorMode` — ESC-during-spectate = **NEEDS UE5 DUMP** (cooked BP pause logic),
searched `CXXHeaderDump/{TAT,Party,GA_Player_FinalKO_Respawn,BPUI_*}` +
`extracted/json/UI/HUD/**`. Port-internal inconsistency is itself proven. | Action: consume
ESC in both spectate branches with `_pause_consumed_frame` stamp (port-internal consistency),
unless a UE dump proves pause-over-spectate is authored.

`C2-02-07` | UIH-04 (P1) | `MISMATCH_CONFIRMED` | Godot `main_menu.gd:806`
`tutorial_btn.visible = false` (connected `:797`); `_on_tutorial_pressed:916` UI-unreachable;
no FTUE-state flag exists in `save_system.gd`/`game_state.gd` (only FTUE XP/bankroll constants).
| UE5.5 exact for shape, body blocked: `CXXHeaderDump/BPUI_MainMenu.hpp:18` declares
`UpdatePlayButtonVisibility()` (no body); `TAT_enums.hpp:780-784`
`ETATSavedFtueState{Unstarted=0, InThievesDen=1, Complete=2}`; `TAT.hpp:12312/12334`
`TATSaveGame::SetFtueState/GetFtueState`; `extracted/json/UI/Frontend/BPUI_MainMenu.json`
locals show `GetFtueState` + `EqualEqual_ByteByte` + 2×`BooleanOR` + 2×`ESlateVisibility`
Selects but no bytecode body → which states show Play vs PlayTutorial = **NEEDS UE5 DUMP**
(BP script disassembly). KF001/KF002 viewed (menu shows PLAY/SETTINGS/CREDITS/QUIT only —
consistent with hide-after-Complete, not proof for fresh saves). | Action: decompile
`UpdatePlayButtonVisibility`, persist `ETATSavedFtueState` in SaveSystem, gate
`tutorial_btn.visible` on the decoded predicate instead of unconditional `false`.

`C2-02-08` | UIH-01a seat-set | `VERIFIED_EXACT` | Godot `wardrobe_ui.gd:93-94`
`SIGNATURE_SLOTS=[0,3]`, `SLOT_COUNT=4`; `:1851-1868` `_normalize_slots` forces sigs, caps
swappable `out[1..2]`; `:10-14,89-92` seeds `[zipwire/glamour, vistara_diamond]`. | UE5.5
exact: cooked `extracted/json/UI/CharacterCustomization/BPUI_CharacterCustomization.json` has
exactly `LoadoutToolButton_primary/slot1/slot2/vistara` (×6 each, clicked delegates), tags
`PrimaryTool, SecondaryTool×2, PrimaryTool isVistara`, `MovementAbility`=0 hits;
`CXXHeaderDump/BPUI_CharacterCustomization.hpp` absent (searched). This resolves the settings
leaf's slot-enum block (S-07): the cooked widget tree *is* the seat set. | Action: close the
seat-set half of UIH-01 as BPUI-proven; do **not** add a MovementAbility wardrobe widget.

`C2-02-09` | UIH-01b empty seat | `VERIFIED_EXACT` | Godot `thief_character.gd:512,1711-1715`
MovementAbility "ships empty", `tool_5=pass`; `:2147-2183` `get_tool_slots` = 1P+2S+
vistara-overlay, no move seat. | UE5.5 exact: `DA_CharactersMetadata.json`
`AbilityLoadoutConfig.Available/Default=[]` both thieves, block `Loadout.Slot.MovementAbility×1`;
`Tool` defaults len2 `[Zipwire/Glamour, SmokeBomb]`; CXX `MovementAbility` = 0 hits. |
Action: keep authored-but-empty recorded; no seat wiring until a non-empty DA row appears.

`C2-02-10` | UIH-01c defaults | `MISMATCH_CONFIRMED` | Godot `wardrobe_ui.gd:247-259`
`_default_slots out[2]="slither_sap"` (+ false "authored" comment) vs
`thief_character.gd:866-869` `_loadout_secondary_b=""`, reader `:841-854` (`tools[2]`). |
UE5.5 exact: same `DA_CharactersMetadata.json` DefaultLoadout len2 as `C2-02-09` — second
Secondary ships **empty**; `slither_sap`/MagicSlime is not a default. | Action: set wardrobe
`out[2]=""`, fix comment, pin fresh-save seat-B empty.

`C2-02-11` | UIH-07 | `MISMATCH_CONFIRMED` | Godot `game/tests/e2e/e2e_tier1_features.gd:2222`
pin `ratio ∈ [0.99,1.51]` passes a never-grown token (base ratio 1.0); tier2 companion
`:1430-1431` same shape. | UE5.5 exact: `mission_controller.gd:2334` `MINIS_SELECT_GROW=1.5`,
`:2351` 0.25s linear; `extracted/json/UI/CityMap/BP_MapNode.json` CDO `SelectedMeshScale: 1.5`
+ `Timeline_Template` length 0.25 Scale track — selected token must peak at ~1.5×. | Action:
tighten both e2e pins (selected ratio ~[1.49,1.51] post-tween, unselected ≈1.0).

`C2-02-12` | UIH-08 | `VERIFIED_EXACT` | Godot `mission_prep_ui.gd:1807-1811` `_loc_fmt`
definition only; repo grep = def + audit doc, zero callers (sibling `_loc:1803` is called). |
UE5.5: n/a — port-internal dead code, code proof suffices. | Action: delete `_loc_fmt` in Fix wave.

`C2-02-13` | UIH-09 | `VERIFIED_EXACT` | Godot `mission_prep_ui.gd:220-221,1292,1304`
`_thief_body_node`/`_thief_head_node` decl+2 assigns, zero reads in `game/src` (locals used
`:1294-1295,1307-1308`); audit's absolute "never read" is **refuted for tests**:
`run_tests.gd:416-418,5089-5092`, `e2e_tier1_features.gd:538-556`,
`e2e_tier2_boundaries.gd:412-414` read them via `mp.get("_thief_*_node")`. | UE5.5: n/a —
port-internal test seam. | Action: keep vars as test seam or delete *and* rewire those three
test files to anchor children; do not blind-delete.

`C2-02-14` | UIH-11 | `MISMATCH_CONFIRMED` | Godot `hud.gd:4917-4929` pause poll checks
only `_pause_consumed_frame` (`:4918`), `FocusNav.escape_consumed_this_frame()` (`:4923`),
`_npc_dialogue_closed_frame` (`:4930`) — never `get_viewport().is_input_handled()` (used
elsewhere `:4691/4721/4738`); stamp census holds today (FocusNav marks in
contract_table/ledger/mission_prep/post_match/progression/settings/tutorial/wardrobe; dual
stamps `clue_reader_ui.gd:177-180`, `map_clues_overlay.gd:422-425`); audit sub-claim on
`review_mode.gd:296-298` (literal unstamped ESC→`quit()`) is confirmed in code but
**refuted as live risk** (standalone dev scene, header `:3-5` "no HUD", no pause poll
co-resident). | UE5.5: n/a — Godot port-internal protocol; searched `CXXHeaderDump/TAT.hpp`
(pause hits = swivel/simulation only) + `extracted/json/UI/Management/BPUI_StartMenuOptions.json`. |
Action: add `is_input_handled()` guard in poll as defence-in-depth; do not stamp review_mode.

`C2-02-15` | UIH-12 | `MISMATCH_CONFIRMED` | Godot `tool_preview.gd:45-91` (`:57-74` injects
WorldEnvironment/lights, `:88-90` `cam.current/environment`) with zero `own_world_3d`
assert/guard in file; all callers pre-set it (`ledger_ui.gd:454` before `setup:457-460`,
`wardrobe_ui.gd:777` before `:1148-1151`; `wardrobe:838` is the separate preview world). |
UE5.5: n/a — Godot SubViewport contract (latent only). | Action: add
`assert(viewport.own_world_3d)` fail-closed guard at top of `setup()`.

`C2-02-16` | UIH-13 | `VERIFIED_EXACT` | Godot `hud.gd:4098-4101` `set_lockpick_progress()`
bare `pass`; grep `game/src`+`game/tests` = definition only, zero callers incl.
string/`call()` refs. | UE5.5: live lockpick UI is the dial minigame
(`extracted/json/UI/Lockpick/BPUI_LockpickMinigame.json`, CXX `BPUI_LockpickCursor.hpp` /
`BPI_LockpickMInigameUI.hpp`) — no UE counterpart for this legacy bar method. | Action:
delete `set_lockpick_progress`.

`C2-02-17` | UIH-14 | `VERIFIED_EXACT` | Godot `hud.gd:3966,3972` args `_count/_positions`
unused, body only hides+clears `skull_lbl`; but live-wired: GameState signal connects
`:1487-1491`, seed `:1498`, disconnects `:1867-1872`,
`game/tests/test_steam_parity_333.gd:187,191` calls asserting hidden/empty; intentional
no-visual seam (`:3963-3965`), compass reads GameState at `:3991` — audit's dead/no-caller
sub-claim **refuted**. | UE5.5 exact-supporting: CXX `BP_KOIndicator.hpp` +
`extracted/json/Gameplay/Compass/BP_KOIndicator.json` = per-death POI, matching the
retired-counter design. | Action: keep as documented retired-counter sink (or rename); do
not delete without removing signal connects and updating test_333.

`C2-02-18` | UIH-15 | `VERIFIED_EXACT` | Godot `hud.gd:79-97,133-143,5347-5353` cites
`BPUI_UniversalStealthBall`, labels `STEALTH_ORB_SHADER` PORT_APPROX fallback when payload
absent. | UE5.5 exact: CXX `UniversalStealthBall` = 0 hits/no `.hpp`, but JSON exact —
`extracted/json/UI/HUD/BPUI_UniversalStealthBall.json` `NumTexturesInArray=21.0`, tint
`(0.082283,0.109462,0.686685,1)`, `ImageSize 144x144`; `T_stealthball_Array.json` 256×256
`PF_DXT5`, `PackedData=21`, `Mips[0].SizeZ=21`; payload **present**:
`game/data/generated/ui/stealthball_array.json` `status=payload_present,slices=21` +
`slice_00..20.png` (21) under both `extracted/assets/.../T_stealthball_Array/` and
`game/assets/ue/Raw/.../T_stealthball_Array/`; KF016/017/024/025 are
den-telescope/wardrobe/settings frames, not HUD StealthBall frames (not viewed this leaf). |
Action: downgrade to labelled PORT_APPROX-only: re-cite JSON/payload gate, fix KF16/17/24/25
colour cites, keep fallback for absent payload.

`C2-02-19` | UIH-16 | `INVENTED_IN_PORT` | Godot `hud.gd:6295-6303` hard-codes `"ttl":15.0`
+ global cap `>6` in `_add_ping`. | UE5.5 exact: `extracted/json/UI/PingSystem/BP_PingActor_ScreenSpaceWidget.json`
`PingDespawnTime=5.0` (`AOSEPingActor`, `OSECore.hpp:1748`); `DA_PingSystemInfo.json`
`NumSimultaneousAllowed` per-tag 1/3/5 (Enemy/Highlight=5, traps/eye/ghost=3, most=1) — no
15 s, no global 6; `GA_PingSystem_Trigger.hpp` only declares `ExecuteUbergraph_*`. | Action:
replace 15.0/global-6 with UE `PingDespawnTime=5.0` + per-context `NumSimultaneousAllowed`
from a producer-consumed ping table.

`C2-02-20` | UIH-17 | `INVENTED_IN_PORT` | Godot `hud.gd:1606-1617` `show_stash_confirm`
(caller `game/src/interact/loot_container.gd:752-759`) reimplements the panel; site comment
`:1603-1605` is `Wave2 Lane E D3` with no `PORT_DECISION` tag. | UE5.5 exact:
`BPUI_StashModal.hpp` `UBPUI_StashModal_C:UTATScreenWidget`
(`ConfirmLootDeposit/OnDepositConfirmed/LootInventory`); `BPUI_StashModal.json` prompts
`Press` + gamepad + `ST_HUD Stash.depositPrompt="to deposit all loot"`; child
`BPUI_StashProgress.json` labels `Stash.inHand="Cash-in-Hand:"` / `Stash.StashedCash`. |
Action: tag the site `PORT_DECISION` mapped to `BPUI_StashModal+BPUI_StashProgress` (or
rebind to that widget), correcting the Cash-in-Hand ST key.

`C2-02-21` | UIH-18 | `VERIFIED_EXACT` | Godot `main_menu.gd:653` sole `_loc_upper` hit in
file (grep `_loc_upper\(` = def only, `:653-657`); menu buttons use
`UIStringsScript.st_upper` (`:736,751,763,770,777`); `hud.gd:5520` is a separate live helper. |
UE5.5: n/a (Godot-internal; `CXXHeaderDump/BPUI_MainMenu.hpp:1-35` +
`extracted/json/UI/Frontend/BPUI_MainMenu.json` bind `ST_Screens.Screen.MainMenu.*`, no helper). |
Action: delete `main_menu.gd:653-657` in Fix wave.

`C2-02-22` | UIH-19 | `INVENTED_IN_PORT` | Godot `main_menu.gd:63-64`
`STARTSCREEN_TRIM_SPECULAR_MAX=0.30`/`ROUGHNESS_MIN=0.55` applied `:575-576`, trigger `:568`
uses stale `0.35/0.45` (comment `:60-61` disagrees with consts); `_build_3d_backdrop:245`,
`MENU_RAIN_INTENSITY=1.0:22` self-admitted APPROXIMATE `:18-21`; backdrop/rain funcs
`:431,443,520,532,564,571,582`. | UE5.5: no clamp counterpart searched —
`BPUI_MainMenu.hpp` (buttons/`SwitchCameraPosition` only), `MainMenu.hpp:8-19` `AMainMenu_C`
(no material fields), `MI_StoneTrimsheetB_Grey.json` sole scalar `RefractionDepthBias=0.0`
(parent `M_EnvBasic`); backdrop/rain **are** authored in level data
(`BeautifulCorner_Startscreen_P.json` `SM_Trim_SmB_*`×96, `NS_Rain_BC` on `NiagaraActor_8`,
`MainMenu.json` `CineCamera`×22) but level Ubergraph body = **NEEDS UE5 DUMP** (graph nodes
absent from extracted JSON; `ExecuteUbergraph_MainMenu` name only); KF001/KF002 viewed
(muted gold trim, rain streaks, PLAY/SETTINGS/CREDITS/QUIT). | Action: remove/derive the
0.30–0.55 clamp from decoded `M_EnvBasic` layer defaults and fix `:568` drift, keeping
backdrop/rain seeded from level-JSON params.

`C2-02-23` | UIH-20 | `INVENTED_IN_PORT` | Godot `main_menu.gd:170-182`
`_maybe_autostart_contract` reads `tat2/debug_autostart_contract` (`:171`) + `--qa-free-play`
(`:180`, also `--qa-contract=/--qa-mission=` `:176-179`, `--perf-matrix:94`), mutating
GameState + scene-changes `:217-242` from shipping `_ready:122`. | UE5.5: no counterpart —
`MainMenu.hpp` `ReceiveBeginPlay→DispayMainMenu` (TitleScreen→MainMenu only),
`BPUI_MainMenu.hpp` no QA/autostart fields; mitigated by absence in `game/project.godot`
(asserted `e2e_tier2_boundaries.gd:1888`). | Action: move autostart/perf-matrix into the test
harness or gate behind `OS.is_debug_build()` so shipped menu code can't boot a contract.

`C2-02-24` | UIH-21 | `INVENTED_IN_PORT` | Godot `ledger_ui.gd:615-621` `_open_progression()`
spawns standalone `ProgressionUI` CanvasLayer `ui.layer = 25` (entry button `:308`); already
self-marked `# EXPANSION: standalone panel vs authored Ledger tab (02-54)` at
`progression_ui.gd:29` — EXPANSION admitted, not UE parity. | UE5.5 exact:
`extracted/json/UI/Progression/BPUI_Ledger.json` [4] `ProgressionTab:BPUI_Progression_C`,
[1] `BlackMarketTab`, [20] `TabSwitcher:TATTabSwitcher`, [26] ChildProperties
`BlackMarketTab/ProgressionTab/TabSwitcher` — in-widget tab, no overlay layer. | Action:
embed progression as a `TATTabSwitcher` tab page inside LedgerUI and delete the layer-25
spawn (or keep the EXPANSION marker explicitly accepted by owner).

`C2-02-25` | UIH-22 | `INVENTED_IN_PORT` | Godot `progression_ui.gd:33`
`UNLOCK_LADDER_COUNT = 5`, consumed `progression_ui.gd:388` inside invented
`_refresh_unlocks():362`. | UE5.5 exact: `extracted/json/UI/Progression/BPUI_Progression.json`
[26] ChildProperties only `BPUI_XPBar/ContractList/StatList/NumEmptyBookends/NumContracts`;
`grep -ci unlock` = 0 — no unlock-ladder widget in UE. | Action: delete
`_refresh_unlocks`/`UNLOCK_LADDER_COUNT`; render only XPBar + ContractList + StatList as authored.

`C2-02-26` | UIH-23 | `MISMATCH_CONFIRMED` | Godot `progression_ui.gd:303-308`
`_refresh_stats()` hardcodes exactly 3 rows (`takedowns`/`clue_facts`/`stolen_keys` off
GameState), omitting authored stats; justifying comment `:16-17,:295-297` ("DT_PlayerStats
is not in the generated table set") is **stale/false at this HEAD**. | UE5.5 exact:
`extracted/json/Gameplay/Progression/DT_PlayerStats.json` Rows =
`PlayerStats.Alarms.Disabled, Cooperation.Respawns, Detected, Keys.Acquired, Locks.Picked`
(`TATPlayerStatInfo`), mirrored at `game/data/generated/tables/Gameplay/Progression/DT_PlayerStats.json`
with reader `GameData.get_player_stat_def()` (`game/src/core/game_data.gd:586-589`); labels
`extracted/json/StringTables/ST_Screens.json` `Screen.Stat.GuardKOs="Guards Knocked Out"`,
`Lockpicks="Locks Picked"`, `Stashes="Stashes Used"`; `BPUI_Progression.json` [3] `StatList`,
[18] `RefreshStatEntries`. Note: ticket's `LocksPicked` is authored as `Lockpicks`/
`PlayerStats.Locks.Picked`; GuardKOs/Stashes have ST labels but no DT row; C++ aggregation
= **NEEDS UE5 DUMP** searched (no Ledger/Progression header in CXX dump). | Action: drive
StatList rows from DT_PlayerStats/ST_Screens keys with real counters; correct stale comments.

`C2-02-27` | UIH-25 | `MISMATCH_CONFIRMED` | Godot `ledger_ui.gd:1097-1113`
`_on_buy_pressed()` never disables `_buy_btn` (only `.visible`/`.text` writes `:1018-1070`,
connected `:506`) and calls `SaveSystem.purchase_by_save_id(category,_selected_id,price)`
with caller-supplied price; `save_system.gd:1992` `purchase_item(category,item_id,cost)`
trusts `cost` by design (`:1988-1991`), rechecking only owned (`:2008`) and funds (`:2010`),
and `:2006` `cost < 0` lets `cost==0` through despite the `:1991` "zero-cost mismatch"
comment; mitigations: catalog recheck `ledger_ui.gd:1105-1110`, synchronous `write_save()`
`:2016`. | UE5.5: `extracted/json/UI/Progression/BPUI_BlackMarket.json` exposes only event
`OnAnyItemPurchased` (no purchase-authority/RPC function in JSON tree); CXXHeaderDump
searched — no BlackMarket/Ledger/RPC header → UE purchase authority **NEEDS UE5 DUMP**. |
Action: disable/guard `_buy_btn` in-flight in `_on_buy_pressed`, and re-derive/validate price
against the catalog in `purchase_item` (reject `cost<=0` for priced rows).

`C2-02-28` | UIH-26 | `MISMATCH_CONFIRMED` | Godot `umg_layout_builder.gd:121-145` — zero
`game/src` callers (only `game/tests/probe_umg_441.gd:18`, registered `run_tests.gd:12096`);
`_apply_slot` applies anchors/offsets only, dropping padding/alignment (also z-order/brushes). |
UE5.5 exact: extracted UMG dumps carry `LayoutData.Alignment` + Slot `Padding`, preserved by
producer `tools/parse_umg.py:168-179` — builder drops both. | Action: wire builder into
shipped menus implementing padding/alignment, or label it test-only reference tooling.

`C2-02-29` | UIH-27 | `MISSING_IN_PORT` | Godot `ui_toast.gd:243,259,273,286,304`
(`show_dropped_loot/show_objective_reverted/show_knocked_out/show_respawned/show_vault_opened`)
zero callers in `game/src`+`game/tests`; live KO path `mission_controller.gd:7093-7104`
builds text lines via `hud.gd:3536` `show_text`, bypassing atlas icons/cues (`show_major_loot/
show_stashed_loot/show_stash_value_changed` are live by contrast). | UE5.5 exact:
`extracted/json/UI/Toasts/DT_ToastConfig.json` authored rows `Toast.Type.Gameplay.Knockout.ByGuard`,
`…Respawn`, `…Quest.Objective…`, `Loot.Dropped` (NewRow_13), `Cooperation.VaultOpened`
(NewRow_19, icon `S_glyph_Vault`, 1200s NoCooldown). | Action: route KO/respawn/objective/
vault paths through the typed helpers (preserving icons/cues) or delete the five dead helpers.

`C2-02-30` | UIH-28 | `INVENTED_IN_PORT` | Godot `mobile_touch_ui.gd:16-23,122-349`
hardcoded-fraction touch overlay, spawned only when `MobileProfile.is_mobile()`
(`mission_controller.gd:283-286`); buttons carry `PORT COPY` notes but no EXPANSION label. |
UE5.5: searched `CXXHeaderDump` (no touch BPUI; only generic `Engine.hpp`) +
`extracted/json/UI` (no touch widget) + `extracted/raw/TAT/Config/DefaultInput.ini`
(`DefaultTouchInterface=/Engine/MobileResources/HUD/DefaultVirtualJoysticks`,
`bAlwaysShowTouchInterface=False`) — no authored touch overlay in the searched Steam dump;
non-Windows/Android pak existence beyond this remains open. | Action: formally record as
EXPANSION with the searched proof (keep `is_mobile()` gating) rather than UE parity.

`C2-02-31` | UIH-29a | `VERIFIED_EXACT` | Godot `game/data/expansion/st_port.json` — 100 keys
in `strings`, every entry `"translations": {}` (python count: empty=100/100); mobile-touch
button strings are port inventions. | UE5.5: port-internal; python scan of all
`extracted/json/StringTables/**` for `skill` = 0 hits. | Action: populate translations or
drop the empty field and fail the audit when a routed string has no locale row.

`C2-02-32` | UIH-29b/c | `MISMATCH_CONFIRMED` | Godot: `w3.mobile_touch_ui.skill` lists site
`mobile_touch_ui.gd:557` but live `:557` is `if not _held_actions.has("sprint"):` — real
`loc("Skill")` at `mobile_touch_ui.gd:669`; duplicate pair `mobile_touch_ui.skill` (`SKILL`,
sites 167/669) vs `w3.…` (`Skill`); first-wins code verified `ui_strings.gd:79-80` inside loop
`:73` — but texts differ by case so `_port_by_text` keys never collide today (0 exact-text
dups; first-wins impact refuted for current data, latent only). | UE5.5: port-internal (same
scan as `C2-02-31`). | Action: fix site to `:669`, delete the `w3.` duplicate, add audit
rejecting case-insensitive duplicate `text` values.

`C2-02-33` | UIH-30 | `INVENTED_IN_PORT` | Godot `contract_table_ui.gd:375`
`var clue_text: String = "• Reconnoiter the landmark for clues."` bare, no
`loc()`/`st_text()`, absent from `st_port` (probe `Reconnoiter` → []); neighbours `:374/:382`
are loc'd. | UE5.5: port-internal no-UE-counterpart — `reconnoiter` absent from all
`extracted/json/StringTables/**` and `docs/reference/clip_20261203_steam_full/clean/`
(grep + python scan, 0 hits). | Action: route `:375` through `UIStringsScript.loc()` and
register in `st_port.json`.

`C2-02-34` | UIH-31 | `INVENTED_IN_PORT` | Godot `unlock_catalog.gd:323,325,327`
`lock_reason()` (`:319-328`) returns bare `"Requires Level %d"` / `"Requires Contract %d"`,
no `loc()`/st_port; contrast `condition_text()` `:244-245` returning authored gate text from
generated `unlocks.json` (`"Unlocked at Level 20."`), itself assigned raw by
`progression_ui.gd:417` / `ledger_ui.gd:830,1040`. | UE5.5 exact rows (embedded):
`extracted/json/StringTables/ST_BlackMarket.json`
`KeysToEntries["Difficulty.Medium.Description"]="…Unlocked in Contract 4."`,
`["CallingCard.Spider.Gold.Description"]="…Unlocked at Level 15."`; `requires level` /
`requires contract` = 0 hits in all ST_* — the "Requires…" phrasing is port-internal. |
Action: localize `lock_reason()` via `loc()`+st_port (or derive from `condition_text()`) and
pass `condition_text()` through `t()`.

`C2-02-35` | UIH-32a/b | `MISMATCH_CONFIRMED` | Godot `ledger_ui.gd:640` bare `"Contract %d"`,
`:776` bare `"Location: %s\n"`, `:994` bare `"(%s  (£ %s)"` (also bare `£` `:856,:1067`) —
none loc'd, none in `st_port`; `post_match_ui.gd:36` `const PORT_XP_EARNED = "XP earned"` is
routed via `loc()` at `:98` but **absent from `st_port`** despite comment `:33-34`. | UE5.5:
`Contract %d`/`Location: %s` templates **NEEDS UE5 DUMP** (not conclusively scanned; no such
row surfaced in ST_* pattern scans); generated+extracted `ST_PostMatch` (71 rows) has
`XP.Breakdown*` and `XP.MaxLevel='MAX'`, no "XP earned" total row. | Action: route all through
`loc()`/`st_text()`, register in `st_port`.

`C2-02-36` | UIH-32c | `MISMATCH_CONFIRMED` | Godot `post_match_ui.gd:471,481,496` bare
`"£ " + _money(…)`, `:486` `"(£) "`; `st_text(…, "")` at `:472-476/:484/:487-491` each
guarded by `if label != ""` → missing key silently omits the row (keys exist today in
generated ST_Screens: `Screen.PostMatch.CashInHand/CashInStash/Label.TotalAssets/TotalHaul`);
audit sub-claim "`loc()` missing-key = blank" **refuted** — `game/src/core/localization.gd:134-137`
returns source + counts missing. | UE5.5 exact: `extracted/json/StringTables/ST_Screens.json`
`KeysToEntries["Screen.PostMatch.LootEarned"]="Loot Earned: £{0}"`,
`["Screen.PostMatch.NumLoot"]="Loot: £{0}"` — £ lives inside authored templates in UE,
hardcoded outside them in the port. | Action: use `st_template()` with authored £ templates;
replace `""` fallbacks with non-empty fallbacks (fail loud in audit).

`C2-02-37` | UIH-32d | `MISMATCH_CONFIRMED` | Godot `main_menu.gd:1061-1063` loc literals
**are** registered in `st_port` with correct sites (`main_menu.warren_spector_studio_director`,
`paul_neurath_executive_producer`, `godot_4_7_port_tat_2`) — that part of audit refuted;
`:1012` tail registered as `w3.main_menu.otherside_entertainment_megabit` but site stale
(listed `:947`, actual `:1012`). | UE5.5: port-internal (comments mark PORT COPY; authored
neighbour `ST_Credits Company.Otherside` used at `:1060`); no ST row for the three credit
lines in scanned ST_*. | Action: fix the w3 site line 947→1012.

`C2-02-38` | UIH-33 | `VERIFIED_EXACT` | Godot `mission_prep_ui.gd:174`
`LOBBY_STAGE_EXCLUDE_TOKENS=[]`; `:1037-1044` `_stage_exclusion_token` early-returns `""` at
`:1038-1039`, loop unreachable; sole caller `:1006`, `excluded` print `:1019-1020` dead. |
UE5.5: n/a — port stage-cull rule (`:990-1020`); searched `BPUI_MissionLobby.json`
(Stage/Viewport = 0 hits) + CXX dump, no exclusion-token counterpart. | Action: populate
tokens only with capture evidence per `:166-173`, else delete `:174,1006-1010,1019-1020,1037-1044`.

`C2-02-39` | UIH-34 | `MISMATCH_CONFIRMED` | Godot `mission_prep_ui.gd:180-182` 1280×720 floor
(uses `:497,504,799-800`), `:482-484` `TAT2_UI_NO_STAGE` skip, `:162-164`+`:991-998`
`TAT2_PREP_STAGE=legacy` bypass — all ship-code, self-labelled PORT_DECISION, unset in shipped
paths. | UE5.5: **NEEDS UE5 DUMP** searched: CXXHeaderDump (1050 files) has no
`BPUI_MissionLobby.hpp` (only `BPUI_MissionTimeRemaining.hpp`); `MissionLobby` hits =
`TAT.hpp:11171-11181` `UTATMissionLobbyScreenWidget` (MatchSettings+delay only);
`extracted/json/UI/MissionLobby/BPUI_MissionLobby.json`: `1280`=0, `720`=0, Stage=0,
Viewport=0; authored sizing is `BriefingPanel WidthOverride 1250.0` (`:6292`); KF030 viewed
(all cards visible, no pin provable from frame); BP event-graph sizing not decoded. |
Action: move env hooks to harness/debug-only, keep 1280×720 only as documented SSIL floor
(or tie to window) pending BP-graph RE.

`C2-02-40` | UIH-35 | `MISMATCH_CONFIRMED` | Godot `focus_nav.gd:99-147,213-214,235-244`
`link_grid`/`remembered()`/`ring_map` zero callers src+tests (`remember()`/`restore()`/
`link_ring`/`install` ARE live); ring sets left=prev/right=next on all axes (`:91-94`),
self-admitted reconstruction `:21-25`. | UE5.5 exact: `tools/ue4ss/output/CXXHeaderDump/CommonUI.hpp:203,210`
+ `BPUI_MainMenu.hpp:17` per-widget `BP_GetDesiredFocusTarget` (also
`extracted/json/UI/Frontend/BPUI_MainMenu.json:361,1534`) — no neighbour ring/grid table in UE. |
Action: delete dead trio (or wire `link_grid` to real grid screens); RE per-screen
desired-focus targets where pad navigation matters.

`C2-02-41` | UIH-36 | `VERIFIED_EXACT` | Godot `hud.gd` = 6852 lines (`wc -l` live), 228
funcs, no `class_name`, consolidating ~15 UE `BPUI_*` widgets. | UE5.5: tracked upstream in
open #458 (`docs/REWRITE_SUMMARY.md:327`; audit `02_ui_hud.md:56`) — no new UE dispute. |
Action: keep tracked under #458; do not file a duplicate (see `C2-02-64`).

`C2-02-42` | UIH-37 | `VERIFIED_EXACT` | Godot `loading_screen.gd:47-48,307-326`
`_progress_value`/`_status_text` written by live-called `start_loading/set_progress`
(`mission_controller.gd:1195-1251`, `main_menu.gd:954-957`) but read by zero src files;
only test readers (`e2e_tier1:2092`, `e2e_tier2:1338-1340`, `bughunt_m08:369,374`); code
admits "No widget paints progress" (`:316-317`). | UE5.5 exact:
`extracted/json/UI/BPUI_LoadingScreen.json` (22 objects: CanvasPanel, 3×Image, Overlay,
ScaleBox/SizeBox spinner, `TextBlock_88`, VerticalBox — **no ProgressBar/status widget**). |
Action: prune the cache (or keep as documented no-op API); update the three test readers to
assert `visible`/spinner state.

`C2-02-43` | UIH-38 | `MISSING_IN_PORT` | Godot `tutorial_ui.gd:37-39` "Playback stays
blocked (no VideoStreamPlayer in the port yet)"; `:81-90` `UNBOUND_VIDEOS` = 8 ids (#263),
`:97-99` SplashScreen (#264); only 6 inferred `VIDEO_ROW_IDS` (`:68-75`) consumed as
`[ VIDEO ]` marker (`:470`); grep `VideoStreamPlayer game/` = comments/test constants only. |
UE5.5 exact: `extracted/json/UI/HUD/FTUE/Infographics/BPUI_Tutorial_Video_Infographic_{Lean_and_Turret,SmokeBombMagicEye,StealthOrbIntro,StealthOrb_Cont,StealthOrb_Cont1,Takedown,Lockpicking}.json`
(+`_Base`) each bind `FileMediaSource`+`MediaPlayer` (Cont1 →
`/Game/Movies/Tutorial/FTUE/shadoworb_tutorial_03`) — covering the 6 port-bound rows plus
`ShadowStealth_03_Stims_Video`; no video BP for the other 7 unbound (only text infographics)
and `BP_TutorialAction_ShowInfographic.json` has no video refs → their UE triggers =
**NEEDS UE5 DUMP**; media present (`game/data/generated/videos.json` 15 ids; all 8 unbound
`.ogv` under `game/assets/ue/videos/Tutorial/FTUE/`); KF clean has no tutorial frames. |
Action: add a `VideoStreamPlayer` infographic surface, bind the 7 UE-proven video BPs to
their `.ogv` files, dump UE triggers for the remaining 7 before binding.

`C2-02-44` | LEAF-C wardrobe press (slot/candidate) | `STILL_UNVERIFIED` | Godot
`wardrobe_ui.gd:1210-1262` sig-hint split (primary vs vistara ST), candidate
sig-guard+owned-guard+swappable-duplicate-swap; wired `:608,654`. | UE5.5: BPUI
clicked-delegates for all 4 buttons proven (`C2-02-08`); pickers
`LoadoutPickerTools_primary/slot1/slot2` start `Collapsed` — exact open/expand BP graph not
decoded (searched JSON strings only) = **NEEDS UE5 DUMP**. | Action: decode BPUI slot/picker
click graphs before promoting press semantics to authored.

`C2-02-45` | LEAF-C wardrobe press (thief/outfit) | `STILL_UNVERIFIED` | Godot
`wardrobe_ui.gd:1180-1196,556-567` thief switch gated `SaveSystem.is_thief_unlocked:1202`;
`:1348-1385` outfit cards `_cycle_outfit` cycles **all** sorted DT keys mod-n, ungated (vs
owned-gated tools). | UE5.5: BPUI has `BPUI_CharacterSwitcher`/outfit buttons (names
searched); outfit-picker ownership gating in BP bytecode not decoded = **NEEDS UE5 DUMP**. |
Action: verify UE outfit-picker gating or gate `_cycle_outfit` by catalog ownership like tools.

`C2-02-46` | LEAF-C wardrobe resolve | `MISMATCH_CONFIRMED` | Godot `wardrobe_ui.gd:1627,1645,1700`
substring resolvers (`patternb/alta/thiefmaska/bob…` + `exists` fallback); `:34-85` hardcoded
`BODY_*/CARD_*/COTTER_HEAD_MESHES[18]` + Spider candidate filenames; **0** consumers of mesh
fields in `game/src`. | UE5.5 exact: generated `DT_CharacterOutfitsMetadata.json` rows carry
`OutfitSkeletalMesh/OutfitStaticMesh.AssetPathName` per row (e.g.
`TopHatA.MonocleA→SK_ThiefCotter__Head_TopHatA_MonocleA_BeardA`, currently coincidentally =
code dict). | Action: consume row `AssetPathName` (UE→`res://…glb`) in resolvers; delete
duplicated constants/candidate lists.

`C2-02-47` | LEAF-C wardrobe GameState writes | `MISMATCH_CONFIRMED` | Godot
`wardrobe_ui.gd:1891-1919` live: `GameState.thief_id/outfit_body/outfit_head/calling_card`
(`game_state.gd:41,51-53` exist) + `SaveSystem.set_loadout/erase/write_save`; dead:
`:1914-1917` `_set_game_state_if_present(loadout*)` no-ops (`game_state.gd` grep `loadout`=0,
helper `:1936-1940`). | UE5.5: port-internal (no UE `GameState` counterpart); player read-back
`thief_character.gd:841-854` proves the SaveSystem path live. | Action: delete 4 dead
`loadout*` writes or add props+consumers; keep SaveSystem as sole loadout source.

`C2-02-48` | LEAF-C wardrobe reset | `STILL_UNVERIFIED` | Godot `wardrobe_ui.gd`: no
`reset_defaults` (grep=0); defaults only via `_default_slots:247` in normalize/refresh
(`:1272,1852`). | UE5.5: **NEEDS UE5 DUMP** searched: BPUI widget inventory shows
loadout/outfit/picker buttons only; no reset widget identified in strings searched. |
Action: decode full BPUI button inventory before adding any wardrobe reset surface.

`C2-02-49` | LEAF-C outfit-JSON internal dup | `VERIFIED_EXACT` | Godot `wardrobe_ui.gd:32,1742-1755`
reads generated `DT_CharacterOutfitsMetadata.json` `rows` only. | UE5.5/generated exact:
54 rows (Head38/Body6/Card10), 54 distinct Skeletal/Static mesh paths, **0 duplicates**;
extracted form same 54 rows (list envelope; files differ by normalization);
`game/data/expansion/**` (7 json) holds no outfit table. | Action: none for JSON; producer
owns envelope diff vs extracted.

`C2-02-50` | LEAF-C settings CR-M6 revert | `VERIFIED_EXACT` | Godot `settings_ui.gd:348-356`
snapshot dict restore (snapshot `:207`, fallback `:121`); `:363`
`overrides_from_settings(_open_snapshot)` → `input_context.gd:114-118`
`set_overrides(…,false)`, persisted by `_apply_live(true)` `:371`; `:366-368` mobile-gated
`set_tier(tier_from_key(...))`+`apply_runtime` (cache invalidated `mobile_profile.gd:123`) —
CR-M6's three fixes proven as **port-internal** snapshot logic. | UE5.5: `BPUI_SettingsMenu.hpp:24-25`
declares `RevertSettings/ApplySettings`; body **NEEDS UE5 DUMP** (header+JSON searched, no
graph body); no mobile tier in any UE source searched. | Action: none — UE revert semantics
remain unverified; do not cite CR-M6 as UE-proven.

`C2-02-51` | LEAF-C settings revert residues | `MISMATCH_CONFIRMED` | Godot: only
`_cycle_quality` exists (`settings_ui.gd:716-721`); other live paths (`_apply_live` via
`:980/:1033/:1305/:1344`, `_on_graphics_quality_selected:748`, `_commit_rebind:1199`,
`_on_language_selected:818`) are re-applied by revert (`:370-371`), **but** `_controls_device:1150`,
`_rebind_token:1188`, and rebind labels (`_refresh_rebind_buttons` absent from `:348-371` /
`_load_from_save:374-420`; text source `input_glyphs.gd:184`) are **not** restored — audit's
"no other `_cycle_*` paths" is literally true, substantively partial. | UE5.5: **NEEDS UE5
DUMP** searched (no settings bodies decoded). | Action: in `_revert_changes` add
`_cancel_rebind()` + `_refresh_rebind_buttons()` and restore glyph device.

`C2-02-52` | LEAF-C settings `reset_defaults` (unwired) | `VERIFIED_EXACT` | Godot
`reset_defaults` def `settings_ui.gd:313`, **zero callers** src+tests (grep); Revert button
wired to `_revert_changes:701`. | UE5.5 exact: no reset-to-defaults func in
`BPUI_SettingsMenu.hpp:24-36` (`Reset`×0 in `BPUI_SettingsMenu.json` besides
`RevertSettings×4/RevertAndClose×4/ApplySettings×4`) — unwired state matches UE surface. |
Action: keep unwired or delete; fix `C2-02-53` before any wiring.

`C2-02-53` | LEAF-C settings `reset_defaults` (defects) | `MISMATCH_CONFIRMED` | Godot
`settings_ui.gd:313-343`: sets `mobile_quality="balanced":336` but never `set_tier` → tier
cache stale (`mobile_profile.gd:42,123`); bindings reset only if InputContext present
(`:339-341`); extra keys retained. | UE5.5: **NEEDS UE5 DUMP** searched. | Action: mirror
`C2-02-50` tier+bindings handling in `reset_defaults`, or delete the dead func.

`C2-02-54` | LEAF-C settings defaults (FOV/window/invert) | `VERIFIED_EXACT` | Godot
`settings_ui.gd:280,323` fov `54.54` (derivation `thief_character.gd:42`);
`:296,330` `windowed_fullscreen`; `:271-278` invert_y/gamepad_invert_y/
reduced_camera_bounce=false. | UE5.5 exact: `DefaultGameUserSettings.ini`
`[Settings.Video] FOV=85` (KF026 shows 85), `WindowMode=WindowedFullscreen`,
`MouseInvertYAxis=False`, `GamepadInvertYAxis=False`, `ReducedCameraBounce=False`;
KF026/KF027 are a dirty user profile (usable for surface values, not defaults). | Action: none.

`C2-02-55` | LEAF-C settings sensitivity bridge | `INVENTED_IN_PORT` | Godot steps `Normal`
`settings_ui.gd:264-270`; absolute `0.0025` self-admitted invented bridge
`input_actions.gd:122-127`. | UE5.5: steps exact vs ini (`MouseSensitivity/GamepadSensitivity=Normal`);
ini `*Rel=0.862345/0.866665` unmapped — UE absolute sensitivity **NEEDS UE5 DUMP** (RE-H-08
measurement pending). | Action: keep labelled invented bridge pending RE-H-08 measurement.

`C2-02-56` | LEAF-C settings default SprintToggle | `MISMATCH_CONFIRMED` | Godot
`settings_ui.gd:275-276` (also `:321`, save defaults) `sprint_toggle=false`. | UE5.5 exact:
`DefaultGameUserSettings.ini` `SprintToggle=True`. | Action: flip default to `true` at all
three sites (check existing-save migration).

`C2-02-57` | LEAF-C settings default volumes | `MISMATCH_CONFIRMED` | Godot
`settings_ui.gd:283-290,325-328` volumes `0.8` (unit 0–1, `:25-27`). | UE5.5 exact: ini all
volumes `100` (percent; KF027 SFX/Dialogue 100 corroborate scale). | Action: default all
four buses to `1.0` in `_ensure_settings`/`reset_defaults`/save defaults.

`C2-02-58` | LEAF-C settings default MotionBlur | `MISMATCH_CONFIRMED` | Godot
`save_system.gd:492-493` `motion_blur=false`; no UI row (`settings_ui.gd:630-631` admits
omission). | UE5.5 exact: ini `MotionBlur=True`; KF026 shows it checked. | Action: flip save
default to `true`; row stays documented no-op (H-M06, `save_system.gd:486-491`).

`C2-02-59` | LEAF-C settings other defaults | `STILL_UNVERIFIED` | Godot `settings_ui.gd:281-310`
vsync `true`, resolution `1920x1080:45`, fps `unlimited`, quality `high`, scale `1.0`,
locale `en`, touch `2.5`, mobile `balanced`. | UE5.5: absent from ini (searched); KF026/027
profile-dirty; scalability ini shows 5 perf groups vs port 3+custom — engine-default parity
**NEEDS UE5 DUMP**. | Action: tag these defaults `PORT_DECISION` in-code with ini-absent note.

`C2-02-60` | LEAF-C settings Analytics row | `MISSING_IN_PORT` | Godot: no `analytics`
key/row anywhere under `game/src/ui/` (grep 0); General tab `settings_ui.gd:607-620`. |
UE5.5 exact: `BPUI_Settings_General.hpp` has `Analytics` toggle +
`OnAnalyticsChanged/RefreshAnalytics`; UE default value **NEEDS UE5 DUMP** (no ini key). |
Action: add analytics toggle + persisted key once UE default is dumped.

`C2-02-61` | prep verified-clean 792d542 | `VERIFIED_EXACT` | Godot `mission_prep_ui.gd:780`
`offset_bottom=maxf(size.y-12,0)` under `PRESET_TOP_LEFT` pos(28,34) (`:595-596`) → 674px
@720p, bottom 708 (static math; test `test_prep_scroll_visibility.gd:48-55` exists, **not
run** — runtime leg UNVERIFIED). | UE5.5: `BPUI_MissionLobby.json:6284-6293` BriefingPanel
1250-wide; KF030 viewed (Location+Mission+Contract all at once — port scroll is bounding
mechanism, fix geometry correct). | Action: keep fix; run `test_prep_scroll_visibility.gd`
in Gate wave to close runtime leg.

`C2-02-62` | prep verified-clean 25aabb6 hidden-header | `STILL_UNVERIFIED` | Godot trims
present: sep 10→8 (`mission_prep_ui.gd:587`), art 152→132 (`:634`), selector 28→26 (`:676`),
card-sep 5→4 (`:821`); hidden-header charge unresolved: `_make_card` adds `hdr`
unconditionally (`:831`), loc card passes `""` (`:608`), hides it (`:613-615`) — charge
depends on BoxContainer/empty-Label semantics, not decidable statically; settling test
`test_prep_compact_720p.gd:68-72` not run (no Godot this wave). | UE5.5 exact for kicker
absence: `BPUI_MissionLobby.json` `LOCATION` count = 0, `MapNameText:1120` Text=`{MapName}`;
KF030 title is map name (`CONSTABLES' GUILDHALL`), no LOCATION kicker. | Action: run
`test_prep_compact_720p.gd` in Gate wave; if stack>scroll, skip adding `hdr` when header
empty instead of hide-after-add.

`C2-02-63` | LEAF-C dash 0-stamina spot-check | `STILL_UNVERIFIED` | Godot: audit recorded
Leaf A's fragment only (`thief_character.gd:1821`); dash seat/stamina is out of UI scope and
was **not re-checked this wave** (no leaf assigned; `thief_character.gd` read only for
wardrobe seat legs `C2-02-09/10`). | UE5.5: **NEEDS UE5 DUMP** routed via 05_player_gadgets
owner; nothing searched in-domain this wave. | Action: route to 05_player_gadgets to prove
Dash spends 0 stamina from cooked data or record the gap as `STILL_UNVERIFIED` there.

`C2-02-64` | DESIGN-CALL placeholder (in-domain) | `STILL_UNVERIFIED` | Godot/doc:
`docs/audit_post_rewrite/CR457_MINOR_TRIAGE.md:58-60` DESIGN-CALL section still unfilled
placeholder ("_(filled live; …test-strengthening philosophy)_"); in-domain candidates:
test-strengthening philosophy (ties `C2-02-11` pin tightening) and HUD monolith split scope
#458 (`C2-02-41`); alarm-eye/slip-knockdown rows are out-of-domain (06_ai_devices). |
UE5.5: no dump resolves an owner decision — **NEEDS owner**, not a UE dump. | Action:
escalate to owner to fill triage `:58-60` deciding pin-tightening scope and #458 split
boundaries; no edits until decided.

## Notes for Phase C (fix wave entry points, not decided here)

- Cheapest proven fixes: `C2-02-01/02/03` fail-closed post-match (P1×3, UE contract exact),
  `C2-02-04` stale-header cleanup (P1 already fixed by producer), `C2-02-06` spectate ESC stamp,
  `C2-02-10/56/57/58` one-line authored defaults, `C2-02-12/16/21` dead-code deletes.
- Refuted audit sub-claims to not re-litigate: UIH-14 dead setters (`C2-02-17`), UIH-11
  review_mode live risk (`C2-02-14`), UIH-32 "`loc()` missing = blank" (`C2-02-36`),
  UIH-23 "no DT_PlayerStats" (`C2-02-26`), UIH-29 first-wins impact today (`C2-02-32`),
  UIH-09 absolute never-read (`C2-02-13`), UIH-02 producer-pending premise (`C2-02-04`).
- All runtime behaviour (ESC paths, SubViewport rendering, prep tests, ST row presence) is
  **UNVERIFIED** — no Godot run this wave by contract; Gate wave owns the settling tests
  named in `C2-02-61/62`.
