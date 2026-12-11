# Audit A6 — UI / HUD / Den (cycle 4 correctness)

- **Scope:** `game/src/ui/**`, Den hub + interactables, main menu, prep/wardrobe/ledger/settings flows, FTUE surface.
- **Method:** 5 read-only leaves (STR strings, LAYOUT prep/ESC/pause, DEN hub/lamps/contracts, FTUE overlay+menu predicate, VIS proof-boards/docs cross-check); lead re-verified headline anchors with live greps below. No Godot runs, no edits; `/tmp/opencode/dump2` paged (3 PNGs viewed), untouched.
- **HEAD caveat:** tasked `aee166a0`; live checkout during audit was `4acab3c2` (parent = tasked HEAD) with other lanes' dirty files. All `file:line` below are live-tree lines at audit time; re-grep before fixing.
- **Ground truth:** `docs/reference/clip_20261203_steam_full/clean/` (110 KF JPGs + `KEYFRAME_INDEX.md`/`BREAKDOWN.md`/`PORT_FINDINGS.md`), `extracted/json/**` CDOs/bytecode, generated `*.tatlevel.json` censuses, dump2 D2E10/D2E11 PNGs (FTUE only).

## Counts

| Severity | Count |
|---|---|
| P0 | 2 |
| P1 | 11 |
| P2 | 16 |
| P3 | 9 |

## Findings

### P0

**A6-01 [P0] `ftue_state` never transitions in production — fresh profiles can never unlock Play.**
`set_ftue_state()` defined `game/src/core/save_system.gd:1767-1769`, **zero production callers** (lead grep `game/src`: definition only; the menu *reads* at `main_menu.gd:945-946`). Comment admits it (`save_system.gd:1759-1762` "No transition is wired here"). Chain: fresh save `ftue_state=0` (`save_system.gd:453`) → predicate collapses Play (`main_menu.gd:963-965`, shipped flags both False) → completing the port FTUE map changes nothing → Play collapsed forever (only escape: in-mission pause "Return to Thief's Den", `hud.gd:3414`). UE: native `OnlyIfLower` sets 1; `DA_Tutorial_ThievesDen` Step 10 `TATTutorialAction_SetSavedFtueState(Complete)` sets 2 (`extracted/json/Gameplay/Tutorial/DA_Tutorial_ThievesDen.json` exports 31; `BP_ThievesDenFTUELoader` bytecode gates `FtueState == 1`). Port even derives FTUE-ness for XP money from a different signal (`cc.is_empty()`, `save_system.gd:1504`), never touching the enum the menu reads.

**A6-02 [P0] Entire Thieves' Den FTUE sequence missing from the port.**
UE (`DA_Tutorial_ThievesDen.json`, 57 exports): 14 steps (Initial → … → Mark Tutorial Complete → mirror intro), 1× `ShowModalPopup` (export 20, `Tut_TD_Intro`), 9× `ShowPrompt` (exports 21–29), 9× `PlayFairyVO` (exports 11–18), `MoveFairy`/`MakeFairyAnnoying`, `EnableBlackMarketTutorialGlow`, `SetContractState Contract.Main.1→Outro` (30), `UnlockContent Map.Guildhall` (34), condition-gated (exports 41–55). Port: grep `Tut_TD_|ShowPrompt|ShowModalPopup` over `game/src` = **0 hits** (lead-verified); `thieves_den_hub.gd` (203 lines) has zero ftue/tutorial refs; no loader gate on `ftue_state==1`. Dump2 PNGs (`D2E10/shot_s125.png` translucent modal + teal `[SPACE] CONTINUE` pill; `D2E11/shot_s225.png` bottom-centre auto pill "Looks like there's a note for ye.") have **no port surface**: HUD offers only the parchment mission letter (`hud.gd:4160`, non-Den only `mission_controller.gd:1430-1431`). No fairy subtitle pill, modal box, fairy motion, or Den VO (only generic `fairy_intro`, `mission_controller.gd:1426`).

### P1

**A6-03 [P1] FTUE alley-map objective/control prompts never shown in-mission.**
UE `ST_Tutorial` (75 rows `Tut_Objective_*`/`Tut_Use_*`/`Tut_Equip_*`/`Tut_Fey_*`) drives Kilcairn tutorial via `FTUE_TutorialRunner`. Port loads FTUE sublevels as geometry only (`mission_controller.gd:1747-1752`, `game_data.gd:703-714`); `Tut_Objective` in `game/src` hits only the browser classifier (`tutorial_ui.gd:348`). In-mission objectives come from the generic contract plan (`hud.gd:5053` ← `game_data.gd:1728`); FTUE entry fires the standard mission-start letter.

**A6-04 [P1] Invented tutorial *browser* replaces direct Play Tutorial entry; videos dead.**
`tutorial_ui.gd:5` itself states "The shipped game has no standalone tutorial index screen," yet `main_menu.gd:971-982` opens a 1100×660 tabbed browser (`tutorial_ui.gd:30`) + second START TUTORIAL click (`tutorial_ui.gd:247-253`). UE `BPUI_MainMenu` PlayTutorial (slot `_7`, before Play `_8`, no Visibility property → Visible) goes direct. Invented: labels `Objectives / Infographics / Thieves' Den` (`tutorial_ui.gd:52-54`), `[ VIDEO ]` markers (`:58`), raw `Tut_Fey_Intro` id lines (`:448`). Videos dead: no VideoStreamPlayer (`:36-37`), 6 inferred + 8 unbound (`:63-84`), SplashScreen unbound (`:90-92`). Den rows render verbatim (`:344-345`, matches dump2 `shot_s125.png` word-for-word) but as a reference list — wrong placement, no keycap pill, no fairy/VO sync, no timing.

**A6-05 [P1] Makefile `string-audit` gate 41/78/36 below ratchet — daily gate cannot catch string regression.**
`Makefile:201-202` pins `--min-routed 306 --min-authored 195 --max-invented 112` (lead-verified) vs ratchet `tools/gate_ratchet.json:287-291` `347/273/76` and live recount `total=349 routed=347 authored=273 invented=76` (`build/qa/w9/p3_string_audit.py`, print `:472-475`). `make audit` (`Makefile:166`) ⊂ `check-fast` (`:330-334`) passes with up to 41 fewer routed / 78 fewer authored / 36 more invented; only `run_final_gates.sh` + `check_gate_ratchet.py --require-logs` enforces the real floor. Corroborated: cycle-2 `08_gates_ci` 08-05/C2-08-4. (Gate-side; no dump counterpart.)

**A6-06 [P1] `build_port_copy_table.py --check` fails at HEAD; `st_port.json` stale + phantom row.**
Executed in-leaf: `PORT_COPY FAIL … expected 99 keys / 115 sites` vs file `count:100, sites:116` (`game/data/expansion/st_port.json:4-5`); `make check-fast` includes it (`Makefile:334`). Diff: 24 keys differ only by site line + one file-only phantom `mission_prep_ui.location = "Location"` @ `mission_prep_ui.gd:608` (at HEAD inside comment block `:605-614`; no generated StringTable value `Location`). Leaf site scan: **81/116 recorded sites** no longer contain text/marker — `w3.` sites preserved verbatim by design (`build_port_copy_table.py:343-377`), never re-validated. Text census itself clean (0 unrouted; see A6-11).

**A6-07 [P1] Pad MENU (`pause` joypad 6) pauses *over* open wardrobe/ledger/settings/prep.**
Poll cascade `hud.gd:4951-4970` (lead-verified `_toggle_pause()` at `:4970`, spectate elif `:4965`) peels dialogue/letter/clue/lockpick/map/ping/spectate but has **no elif for wardrobe/ledger/settings/prep/post_match**. Those closers bind only `ui_cancel`/pad-B/raw ESC (`wardrobe_ui.gd:329-365`, `ledger_ui.gd:107-137`, `settings_ui.gd:150-153`, `mission_prep_ui.gd:321-345`). `pause` = ESC + joypad 6 (`game/project.godot:271-273`); `ui_cancel` not in InputMap. KBM ESC is stamp-guarded; pad MENU bypasses every modal → `_toggle_pause`. Authored pad-back is `[B]` (KF025 `KEYFRAME_INDEX.md:117`, KF031 `:123`); MENU-over-modal is not an authored shape.

**A6-08 [P1] Spectate ESC inert-consumed; strip advertises "Escape"; confirm-advance diverges from KF103 auto-fade.**
`escape_gate.gd:283-338` state-only (zero input callbacks). HUD KBM ESC stamped+swallowed, stays spectating (`hud.gd:4614-4623`); pad B same (`:4777-4782`). Strip renders `ViewNext · ViewPrev · Escape` (`hud.gd:3691-3695,3760-3761`) but ESC visibly does nothing; advance needs ENTER/SPACE (`:4632-4637` → `_advance_spectate_to_postmatch` `hud.gd:3725`, lead-verified). Dump/KF: KF103 is a brief black **auto-transition** 37:03–37:05 → LOADING (`BREAKDOWN.md:218`, `KEYFRAME_INDEX.md:195`) — no Escape token, no confirm step. UE `BPUI_HUD.json:495-509` mounts name-only `BPUI_SpectatorFollowedPlayerInfo` (`Text_PlayerName`, `:35-36`); `Spectator.Escape` is string-table only (`PARITY_SPEC.md:166,339`). **No KF found for spectate-ESC behaviour** (searched BREAKDOWN/KEYFRAME_INDEX/SEGMENTS/PARITY_SPEC).

**A6-09 [P1] Visual parity wholly ungated; all 13 proof rows below floor; HUD + spectate unscored entirely.**
Proof bars: composite ≥0.85 (`visual_proof_boards.md:10-11,63-64`, "zero rows pilot-pass" `:144`). All 13 rows below (`:47-61`): menu 0.686, loading 0.506, Den wide 0.341, prep 0.514–0.535, briefing 0.713, wardrobe 0.453/corr −.049, ledger journal 0.436, pause 0.431. Grep `spectate|visual_proof|parity_score|prep_720` over `tools/gate_ratchet.json` + `tools/audit_baseline.json` = **0 hits** (lead-verified on ratchet). HUD has no row (only HUD-hidden safe room, `:61`); spectate = "No capture" (`visual_parity_plan.md:88`). Any layout/colour regression ships green. Caveat in-file: scores measured on gitignored mixed-age 720p files (`:33-35`).

**A6-10 [P1] Scorer cannot enforce NOREF=FAIL by construction.**
`SHOT_MAP` covers only 6 captures (`parity_score.py:165-175`); `batch()` returns 0 with unmapped rows unreported (`:179-228`). NOREF=FAIL (`visual_proof_boards.md:10`) cannot fire for prep/wardrobe/ledger/settings/briefing/pause.

**A6-11 [P1] String-completeness claim unenforced and currently false; two "authored" rulers disagree.**
REWRITE claims "census now 0 unrouted" (`REWRITE_SUMMARY.md:207`), but ratchet pins only `routed/authored/invented` with **no total/unrouted floor** (`gate_ratchet.json:287-291`); its own note records live `total=349 routed=347` (`:334`) — 2 unrouted already. Ruler split: `p3_string_audit.py` credits locres `sources.json` + caps-normalisation, does **not** credit st_port (`:175-198,224-243,301-315`); `build_port_copy_table.py` credits st_port + extracted StringTable values, rejects locres (`:161`). Today: audit invented=76, port census 0 unrouted, only 4 truly uncovered sites (A6-12) — definitions defect, not data defect.

**A6-12 [P1] Producer name-dedupe write-only: `deco_actor_names` never read as append gate.**
Lead-verified: writes at `level_loader.gd:4641-4647` and `:4992-4996`; **no `has()` read anywhere** (grep hits: init `:3524`, writes only). Append at `:5003-5004` gates only on position (`mesh_only`). Latent on current data (authored names unique `_C_0.._C_3`, `ThievesDenTest_P.tatlevel.json:1`), but a duplicate actor record across sublevels double-appends → count 5 → A6-13 refusal wipes all four pedestals. Test `test_cycle3_guards_sky_regressions.gd:226,259-267` claims "dedupe by name" — the gate it describes does not exist.

**A6-13 [P1] Deco displays are a labelled EXPANSION stand-in, not the authored inventory-driven manager wall.**
`thieves_den_hub.gd:15-18` admits EXPANSION stand-in; `den_decoration_pedestal.gd` cycles a fixed 3-item tableau. Dump: `BP_ThievesDenLootDecoMgr.json:42` `Request Next Major Loot Actor Class`, `:46` `Get Next Available Loot Index`, `:94/:115/:136` `MajorLootActorClasses`/`MinorLootActorClasses`/`DecoActorMajorLootMap` (values not serialized, CDO `:11` UberGraphFrame only). KF005/KF006 (`KEYFRAME_INDEX.md:97-98`) show multiple simultaneous displays. Honest labelling mitigates; behaviour substituted.

### P2

**A6-14 [P2] Wardrobe/ledger panels neither viewport-capped nor scroll-bounded; settings is (the pattern exists).**
Settings (good): cap `art_nouveau_theme.gd:700-709`, interior scroll `settings_ui.gd:598-602`. Wardrobe: full-rect margins `wardrobe_ui.gd:387-392`, fixed cells 78×78 (`:597,604`), **zero `ScrollContainer` in file**, no cap/resize. Ledger: fixed `custom_minimum_size=(1100,660)` (`ledger_ui.gd:175`, lead-verified) — 60px slack at 720p, panel never capped; overflows horizontally under `aspect=expand` 4:3. Interior scrolls (`:314-335`) don't bound the panel.

**A6-15 [P2] 720p prep handling is fixed-pixel, not scaled; no 720p KF ref exists.**
Port: `mission_prep_ui.gd:598-608` (492-min scroll `:602`, h-scroll off `:605`), height rebind `:782-785`, card min 468 (`:814,850`), stage floor 1280×720 (`:181,502`). UE: `ScaleBox` + `BriefingPanel` WidthOverride 1250 (`BPUI_MissionLobby.json:6200ff,6284`, `CommonHierarchicalScrollBox_48` `:6218,6238,6261`). All 110 KFs are 1080p (`visual_proof_boards.md:22,39`); **no 720p ref in `clean/`**. Below ~520px logical width the 492-min scroll overflows with h-scroll disabled. Pin test `test_prep_compact_720p.gd:2-5,31,73-83` read, **not run** (read-only brief).

**A6-16 [P2] Map overlay close can skip the stamp (ordering-fragile race).**
Overlay self-stamps correctly (`map_clues_overlay.gd:111-135,188-194,422-425`). HUD map branch `hud.gd:4697-4709` calls `close_overlay()` at `:4702-4703` **without stamping** (stamp only in else `:4705-4706`, lead-verified). Safety depends on child-before-parent `_input` order + `is_input_handled()` guard (`:4700-4701`); if HUD runs first, poll `:4935` falls through to `_toggle_pause`. Reparent/refactor breaks silently.

**A6-17 [P2] Most modals stamp FocusNav only, never `_pause_consumed_frame` (single-protocol dependency).**
Protocol `focus_nav.gd:32-41,177-183`; poll checks `hud.gd:4941-4947`. FocusNav-only: contract_table (`:72,87,117`), ledger (`:108,118,135`), wardrobe (`:330,354,363`), settings (`:135,151,175`), prep (`:322,341`), `post_match_ui.gd:92`, `progression_ui.gd:70`, `tutorial_ui.gd:163`. Dual-stamping (robust): clue_reader (`:180-183`), map_clues, all HUD-internal closes. Any missed path = pause opens behind the closing screen (`set_input_as_handled()` doesn't clear `pause` state, `hud.gd:4938-4939`, `post_match_ui.gd:87-89`).

**A6-18 [P2] Latent dead-ESC: ledger/post_match/progression/tutorial lack `PROCESS_MODE_ALWAYS`.**
Present: wardrobe `wardrobe_ui.gd:152`, settings `:111`, contract_table `:56`, prep `:238`, clue_reader `:31`, map_clues `:97`. Absent (rg zero): `ledger_ui.gd`, `post_match_ui.gd`, `progression_ui.gd`, `tutorial_ui.gd` — `_unhandled_input` won't fire under a paused tree (opened-over-pause paths) while HUD poll still runs.

**A6-19 [P2] ESC double-fire is structural: one physical key feeds `pause` poll + every modal's `ui_cancel`.**
Poll `is_action_just_pressed("pause")` in `_process` (`hud.gd:4935`, runs after `_input`/`_unhandled_input`, comment `:409`); handled-marking doesn't clear action state (`:4938`). Elif cascade (`:4951-4970`) peels exactly one layer per press (dialogue>letter>clue>lockpick>map>ping>spectate>toggle) — stacked overlays need repeated presses, port-invented, no KF ref. A6-07/16/17/18 are faces of this one poll.

**A6-20 [P2] Menu predicate core verified-exact; corrupt-save edge lets Play skip FTUE gate that boot.**
Pure predicate `main_menu.gd:957-965` matches decoded `UpdatePlayButtonVisibility` bytecode (invalid-save jump-return; tutorial iff state==0 OR ShowTutorialMapAfterComplete; play iff state!=0 OR ShowNormalPlayIfTutorialUnstarted — `cycle3_hud_payout.md:29`, `BPUI_MainMenu.json`); shipped flags default False (`progression.gd:429-450`); fresh/missing → Tutorial-only (`save_system.gd:1213-1219,:453`); runs before FocusNav (`main_menu.gd:821-828`). Edge: corrupt save → `has_load_failure()` early-return (`main_menu.gd:940-943`; failure `save_system.gd:1279`, quarantine `:1302-1329`) leaves both rows visible (creation default) and `_launch()` (`main_menu.gd:1037-1054`) never checks failure → Play skips FTUE gate that boot (writes blocked `:1343-1345`). Pinning test presets `tut=false` artificially (`test_cycle3_hud_cluster.gd:408-417`); the both-visible build path is unpinned.

**A6-21 [P2] Only true routing holes: stash-confirm template + `☠ %dm` KO marker; stash verbs bypass rebind.**
Unrouted (347/349): `hud.gd:1612` template (`"%s: %s\n%s: %s\n%s    %s"`, components routed) and `hud.gd:5804` `☠ %dm` (lead-verified; grep `☠` over en.csv + generated StringTables = 0). KBM stash branches hardcode `"[F] %s"` / `"[ESC] %s"` instead of `InputGlyphs.bracket("interact"/"pause")` (pad branch uses `InputGlyphs.prompt`). Fix: `loc()`+st_port rows or glyph brackets.

**A6-22 [P2] All 100 st_port rows translation-empty (0 locales); PORT COPY English-only everywhere.**
Measured 0/100 rows carry any `translations` entry (file header promises per-locale translation, `st_port.json:3`; first row `"translations": {}"`, `:9`). `UIStrings.t()` falls through to English on miss (`ui_strings.gd:112-124`, `localization.gd:142-149`). ~72 invented texts render English under de/es/fr/ja/pt/zh.

**A6-23 [P2] `[HOLD] ` hand-rolled instead of authored `Interact.HoldAction`.**
`loot_container.gd:541,551` (lead-verified) build `"[HOLD] " + st_upper(…)`; no st_port row. Authored `ST_HUD Interact.HoldAction = "[Hold] {action}"` (`ST_HUD.json:17` generated, `:22` extracted; used `hud.gd:4023`, `loot_item.gd:323`). Casing divergence will surface on any authored change.

**A6-24 [P2] Exactly-4 deco gate census-correct, but empty→fallback-1 vs non-4→refuse-0 asymmetry.**
Lead-verified: `thieves_den_hub.gd:70` reads `deco_positions`; `:85` `size() != 4` → `:91` REFUSED, stats 0 (`:93-94`); empty `:71-84` spawns **1** fallback pedestal. Dump census: exactly 4× `BP_TestDecoArea_Interactable_C` majors (`ThievesDenTest_P.tatlevel.json:1`). The `==4` contract matches; the 0-special-case is a port fail-closed asymmetry, not dump-derived.

**A6-25 [P2] Map prompt provenance false; tokens are gaze proxies, not authored `BP_MapNode` interactables.**
Port header claims no authored row (`den_map_table_area.gd:5-6`); actually `BP_MapNode.json:642` `"SourceString": "Enter Match"` (`:639-644`, `:66` `GetInteractPrompt`; KF010 verbatim `KEYFRAME_INDEX.md:102`). Tokens: gaze-only `MeshInstance3D` miniatures (`mission_controller.gd:2250,2254,2267,2318`), selection by gaze ray (`:3411-3433`), roster `:2395-2400`; **no place-token mechanic**. Authored `BP_MapNode` is itself the interactable (`PopulateInfoFromMapPreviewData :122`, `SelectedMeshScale 1.5 :612`, timeline `:3865`). Grow magnitude/duration now authored (`mission_controller.gd:2355-2356`); gaze thresholds/offsets invented.

**A6-26 [P2] Missing-token-mesh path hard-asserts and desyncs the selectable roster.**
`mission_controller.gd:2289-2294`: mesh miss → `push_error; assert(false); continue`, map absent from `_den_tokens` while `is_selectable_den_map` (`:2395`) still approves it (gaze can never select; table defaults `old_manor` `:226`). Degraded-path only (both meshes exist in extracted JSON).

**A6-27 [P2] Non-English localization coverage ~60%; 458 en keys shadowed by reverse map.**
en.csv 3404 keys / 2946 distinct sources → 458 keys shadowed by first-key-wins (`localization.gd:46-47,231-232`); shadowed GUIDs unreachable via `t()` (`:147`). de/es/fr/ja/pt/zh-Hant hold 2053–2107 keys (60.3–61.9%). Referenced-but-absent = **0** (103 loc literals covered; 98 `st_*` pairs, 0 missing rows) — hygiene clean, coverage is the limit. Runtime `t_stats()` ratio **not verified** (no Godot run).

**A6-28 [P2] FIDELITY_GAPS UI items stale against live code (×3).**
SF-05 (doc `:281` "inline PostMatchPanel only") vs live spectate→LOADING→PostMatch (`hud.gd:3725,4635,4792` lead-verified; `mission_controller.gd:6948`). SF-03 (doc `:279` per-major toast only) vs wired value toast (`ui_toast.gd:123-131,226-234`; `loot_stash.gd:157-159`; `hud.gd:1599-1600`). Audio replay (doc `:1118-1121` "still open") vs deferral fixed (`mission_controller.gd:1416-1427`, `audio_manager.gd:1739-1760`). Misdirects future work; SF-01 respawn HUD verified true (`hud.gd:3923-3944`).

**A6-29 [P2] Prompt presentation mismatched even where copy is authored-verbatim.**
Dump2 `s125`: scene-visible translucent box, fairy above, teal `[SPACE] CONTINUE` pill; `s225`: bottom-centre black pill auto-stepped by conditions (contract state/widget/volume, `DA_Tutorial_ThievesDen` exports 41–55). Port nearest glyph source `"[%s]  CONTINUE"` (`hud.gd:1818,3247`) sits on opaque parchment for a different trigger; browser cards (`tutorial_ui.gd:430-479`) are teal list items. Copy authored; container/placement/advance/fairy/timing all non-authored.

### P3

**A6-30 [P3] Spectate strings authored+used, but strip text-only: no glyph brackets, no KF103 player line.**
`hud.gd:3687-3695,3756-3761` joins `Spectator.ViewNextPlayer/ViewPreviousPlayer/Escape` (match `ST_HUD.json:22`). Gaps: no `InputGlyphs.prompt` brackets on cycle/confirm verbs; no followed-player name/haul line vs KF103's "2,845 Johnny Cipher". Visual confirm needs a run — **not verified**.

**A6-31 [P3] PS glyphs absent from authored corpus (faithful parity) — do not "fix".**
`DT_InputKeysToGlyphs.json`: 132 rows, 0 PS/Sony sprites (12 Xbox); 126 files in extracted Icons, none PS; shipped pak Windows-only (`input_glyphs.gd:23-27`). Port maps all `Gamepad_*` to Xbox sheet (`:527-528`) = shipped UE behaviour. Recorded so nobody invents PS sprites. GOALS' "port-unused procedural badges" claim is stale (authored atlases resolved `:432-534`).

**A6-32 [P3] Settings row unverifiable + Controls tab NOREF; no 720p-prep floor.**
Settings diagnostic-only 0.666/0.601/0.550, tab identity unverified, Controls NOREF=FAIL (`visual_proof_boards.md:57`); KFs cover general/video/audio only (`KEYFRAME_INDEX.md:117`). No floor despite historical 720p-prep fix claim (`FIDELITY_GAPS.md:1834`) and prep scores 0.514–0.535 (`visual_proof_boards.md:51-52`).

**A6-33 [P3] At-rest prep countdown digit port-invented.**
`MISSION STARTING IN 6...` at rest (`mission_prep_ui.gd:1779-1797`, comment admits intent). KF030 lists only `[X] READY` (`KEYFRAME_INDEX.md:122`); countdown appears post-READY in KF031 (`:123`).

**A6-34 [P3] Predicate residual edges (defensive, diverging from UE).**
(a) `ss==null` → both rows visible (`main_menu.gd:938-939`) vs missing `get_ftue_state` → state 0 Tutorial-only (`:944-946`): two invented fallbacks pointing opposite ways. (b) Future-version saves: `_migrate_save_schema` only stamps `<8` (`save_system.gd:1170-1171`); `get_ftue_state` clamps to 0..2 (`:1764`) → hypothetical enum 3 reads Complete; UE `FTATSavedFtueState{State,Version}` gate not mirrored. (c) Predicate runs once at build (`main_menu.gd:823`); UE re-runs via `OnSaveStateChanged` — port `_on_modal_closed` (`:920-922`) re-rings focus without re-evaluating (cosmetic only).

**A6-35 [P3] REWRITE_SUMMARY stale UI claims (×3).**
Wardrobe "Primary + slot1 + slot2 pickers" (`:214-215`) vs pickers-only slot1/2, Primary fixed (`wardrobe_ui.gd:10-12,93`). Stealth-ball "nearest-lit picker replaced" (`:210-211`) vs picker still shipping as fallback (`hud.gd:5428-5442`). st_port "59 → 92" (`:207`) vs live `count: 100` (`st_port.json:4`). Verified true: dual-map deletion (`hud.gd:3028-3033`), settings title (`main_menu.gd:782`), FALLBACK_CONTRACTS deletion (`ledger_ui.gd:28-35`), loadout seats (`thief_character.gd:2248-2285`), FTUE roster (`mission_controller.gd:2395-2400`), loading-overlay fix (`loading_screen.gd:96-102`).

**A6-36 [P3] Misc ESC consumers + audit blind spots.**
`review_mode.gd:323-324` ESC → `quit()` unstamped (dev scene, harmless today); `main_menu.gd` has no `_unhandled_input` (ESC dead, no conflict); mobile pause bypasses cascade (`mobile_touch_ui.gd:472-474`). String audit `is_copy()` drops symbol/format literals (`£ %s`, `∞`, `↺` — 75 `.text=` lines without helper in `game/src/ui`); `review_mode.gd` excluded from census by filename (`p3_string_audit.py:52`). GOALS quotes pre-restamp census 389/285/104 (`GOALS.md:100,126,131`) vs live 349/347/273/76.

**A6-37 [P3] Duplicate greeting texts will drift in translation.**
`hud.gd:3221` truncated `'Esteemed Colleague -'` vs full line in `mission_controller.gd` — two tracked texts, one greeting.

**A6-38 [P3] Lamp fixtures hard-coded coordinates (census exact, binding fragile).**
Census matches dump exactly: 2× `BP_CandelabraTableA` + desk + wall (`ThievesDen_Geo.tatlevel.json:1`; port `mission_controller.gd:1965,1974`, `thieves_den_hub.gd:36,167,186,191-200`). Bind guards fixed to candelabra pattern (`den_desk_lamp_area.gd:137`, `den_wall_light_area.gd:142`, `den_candelabra_area.gd:112`). Residual: hard-coded coords (`thieves_den_hub.gd:36-44`) with no `ue_level_data` presence gate — producer change desyncs silently.

## Verified clean (no action)

- **Lamp census/bind:** exact dump match (A6-38); KF008 banker's lamp (`KEYFRAME_INDEX.md:100`), KF010 lamp-off darkness (`:102`).
- **Menu predicate core:** bytecode-exact (A6-20).
- **String references:** 0 dangling (98 `st_*` pairs keyed; 103 loc literals covered) — A6-27.
- **PS-glyph absence:** faithful (A6-31).
- **REWRITE verified-true items:** dual-map deletion, settings title, FALLBACK_CONTRACTS, loadout seats, FTUE roster, loading-overlay fix (A6-35); SF-01 respawn HUD (`hud.gd:3923-3944`).

## Not verified (read-only brief — no Godot run)

- `test_prep_compact_720p.gd`, `test_cycle3_hud_cluster.gd` verdicts (read only).
- Runtime `t_stats()` translation ratio; spectate strip visuals (A6-30).
- Cold-boot pixel scores in `visual_proof_boards.md` (mixed-age gitignored PNGs, `:33-35`).

## BLOCKERs

- **A6-01/A6-02 (P0):** FTUE state machine unwired + Den FTUE runner missing → menu Play deadlock for fresh profiles. Fix requires wiring `set_ftue_state` transitions (loader step 1, Complete step 10) and porting `DA_Tutorial_ThievesDen` prompts/conditions — a feature port, not a patch. *This audit made no edits.*
- **`st_port --check` red at HEAD (A6-06):** `make check-fast` fails its port-copy step until `st_port.json` is regenerated; do not commit the regen without reviewing the phantom `Location` row.
