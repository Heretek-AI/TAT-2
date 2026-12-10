# Cycle 2 Phase A audit — 02_ui_hud (Depth-1 lead)

Branch `rewrite`, HEAD `6ff4bff5`. READ-ONLY wave: no `game/` edits, no Godot run
(full-gate lock held) — all runtime claims UNVERIFIED this wave. Evidence =
live `file:line` at HEAD (lead-verified = re-read/grepped by lead; leaf-claimed =
Depth-2 leaf report, spot-checked where noted) + git diffs for Cycle-1 touches +
`tools/ue4ss/output/CXXHeaderDump/` (present; `BPUI_*` widgets, zero `WBP_*`) and
`extracted/json/UI/**` where cited.

Leaves dispatched: A prep/loadout (`mission_prep_ui.gd`), B HUD/SubViewport/ESC
(`hud.gd`, `tool_preview.gd`), C settings/wardrobe, D menus/ledger/progression/
post-match, E small UI files, F remaining UI files — 6 parallel Depth-2 leaves,
1–3 files each, no subagents/Godot for leaves. A/B/D/E/F returned full reports;
C returned partial (slot-enum + CR-M6 paths, final report not received this
session — C-only items marked UNVERIFIED below).

## Findings

| ID | Sev | Tag | file:line | Claim | Evidence | Action |
|---|---|---|---|---|---|---|
| UIH-01 | P2 | INVENTED_LOGIC | game/src/ui/wardrobe_ui.gd:93-94,247-259 | Wardrobe 4-seat array `[primary,slot1,slot2,vistara]` has no MovementAbility seat; authored contract is 1 Primary + 2 Secondary + 1 MovementAbility (`thief_character.gd:8-11`, seat ships empty :1711). Comment (:10-14) cites BPUI seats instead | Lead-verified port side: `SIGNATURE_SLOTS=[0,3]`, `SLOT_COUNT=4`, `_normalize_slots` (:1851+) caps swappable at 2. UE side UNVERIFIED: no `BPUI_CharacterCustomization` header in CXX dump (Leaf C); prep has zero loadout surface (Leaf A grep) | RE: prove wardrobe seat set from cooked BPUI JSON; add MovementAbility seat or record proven PORT_DECISION |
| UIH-02 | P1 | PARSER_DEFECT | game/src/ui/map_boundaries.gd:22-27,54-70 | `for_map()` returns `[]` today — producer `map_boundaries` array not emitted (pending `build/qa/w9/parse_tables-map-boundaries.patch`); HUD substitutes invented player-centred 64 m window | Lead-verified header comment + `parse()` consuming array "as soon as it exists"; Leaf F. HUD fallback consumer: hud.gd:1005-1009 (UIH-10) | Producer fix via 01_parsers lead; UI keeps fail-closed `fallback` label until then |
| UIH-03 | P1 | BROKEN | game/src/ui/hud.gd:4614-4628 | Spectate branch consumes RIGHT/LEFT/ENTER/SPACE but not ESC; ESC falls through to `_process:4948` `_toggle_pause()` over live spectate overlay, unlike letter/lockpick/ping which consume ESC first | Lead-verified live read; no spectate widget in CXX dump to justify (Leaf B) | Consume ESC in spectate branch (stamp `_pause_consumed_frame`) in Fix wave |
| UIH-04 | P1 | STUB_OR_NOOP | game/src/ui/main_menu.gd:806,916 | Tutorial button hard-hidden (`visible=false`); `_on_tutorial_pressed` unreachable via UI. UE gates via `UpdatePlayButtonVisibility` (FTUE predicate) | Lead-verified (:806 + comment admits no FTUE-complete flag exists). UE predicate UNVERIFIED (body not decoded) | RE FTUE predicate; ship gate or remove dead handler with proof |
| UIH-05 | P1 | INVENTED_LOGIC | game/src/ui/post_match_ui.gd:889-892 | Fabricated payout fallback `{kept:_score, original:_score, money_taken:_score}` when `get_last_match()` lacks `match_id`; `original=_score` contradicts Original=gross-ever-collected contract if displayed | Lead-verified live read. Banking idempotency itself out of scope — UNVERIFIED (save layer) | Show no payout / fail-closed when match_id absent; add regression test |
| UIH-06 | P1 | INVENTED_LOGIC | game/src/ui/post_match_ui.gd:832,519-529 | UI recomputes expected XP (`_expected_xp`) to infer FTUE remainder row; own comment (:837-839) documents this bogus-row bug class for loot/coop | Lead-verified live read :519-529,:832-845 (mirrors save pricing by hand) | Display banked award rows only; delete remainder inference |
| UIH-07 | P2 | BAD_TEST_OR_GATE | game/tests/e2e/e2e_tier1_features.gd:2222 | Grow-band pin `[0.99,1.51]` accepts any scale base→peak; cannot distinguish authored 1.5x grow from no-grow/wrong-ease (tier2 same shape :1430-1431) | Lead-verified. 4886b3ce semantics themselves sound: mission_controller.gd:2334 `MINIS_SELECT_GROW=1.5`, :2351 TRANS_LINEAR 0.25s | Tighten: selected token must reach ~1.5 post-tween |
| UIH-08 | P2 | TECH_DEBT | game/src/ui/mission_prep_ui.gd:1807 | Dead helper `_loc_fmt` (definition only) | Lead-verified: repo grep = def only; Leaf A concurs | Delete in Fix wave |
| UIH-09 | P2 | TECH_DEBT | game/src/ui/mission_prep_ui.gd:220-221,1292,1304 | Write-only `_thief_body_node`/`_thief_head_node` (assigned, never read) | Lead-verified grep (decl + 2 assigns only); Leaf A | Delete vars+assigns in Fix wave |
| UIH-10 | P2 | INVENTED_LOGIC | game/src/ui/hud.gd:1005-1009 | Shipped diagnostic string `FALLBACK BOUNDS - NO AUTHORED TATWorldMapBoundary` visible in-game when boundary data missing (ties to UIH-02) | Lead-verified live read; self-labelled PORT COPY | Dev-only gating or authored-row routing in Fix wave |
| UIH-11 | P2 | TECH_DEBT | game/src/ui/hud.gd:4917-4929 | Pause poll checks only two frame stamps, never `get_viewport().is_input_handled()`; any ESC consumer not stamping double-triggers pause (all shipped screens stamp today; review_mode.gd:296-298 does not) | Leaf B (stamp census ~11 screens); lead-verified poll code :4917-4948 | Add `is_input_handled()` guard or centralize ESC consumption |
| UIH-12 | P2 | TECH_DEBT | game/src/ui/tool_preview.gd:57-74,88-90 | `setup()` injects WorldEnvironment/lights/camera into passed viewport with no `own_world_3d` assert; safe only because callers pre-set it (ledger_ui.gd:454, wardrobe_ui.gd:777) | Leaf B; lead-verified all 6 creation sites set flag before add_child | Assert/guard `own_world_3d` in `setup()` |
| UIH-13 | P2 | STUB_OR_NOOP | game/src/ui/hud.gd:4098-4101 | `set_lockpick_progress()` bare `pass` stub (legacy bar removed; zero callers claimed) | Lead-verified live read | Delete stub (recheck callers incl. tests) |
| UIH-14 | P2 | STUB_OR_NOOP | game/src/ui/hud.gd:3966,3972 | `set_knockout_count/positions` unused-arg setters; getters read GameState directly (:3991) | Leaf B — body UNVERIFIED by lead | Remove or wire; verify callers |
| UIH-15 | P2 | UNVERIFIED_PORT_DECISION | game/src/ui/hud.gd:79,86,90,97,133 | StealthBall facts cite `BPUI_UniversalStealthBall` — header absent from CXX dump; `STEALTH_ORB_SHADER` PORT_APPROX fallback fires when 21-slice payload absent (payload presence UNVERIFIED, gitignored data) | Leaf B dump inventory; not lead-reverified | RE: locate StealthBall BP bytecode/payload; replace fallback or prove PORT_DECISION |
| UIH-16 | P2 | INVENTED_LOGIC | game/src/ui/hud.gd:6295-6303 | Ping TTL 15.0s + cap 6 hard-coded; no dump counterpart for values (`GA_PingSystem_Trigger` exists, constants UNVERIFIED) | Leaf B | RE ping constants from cooked data |
| UIH-17 | P2 | UNVERIFIED_PORT_DECISION | game/src/ui/hud.gd:1606 | `show_stash_confirm` reimplements `BPUI_StashModal` behaviour in HUD with no PORT_DECISION tag at site | Leaf B | Tag decision with proof or rebind to modal widget |
| UIH-18 | P2 | TECH_DEBT | game/src/ui/main_menu.gd:653 | `_loc_upper` defined, zero callers | Lead-verified grep: def only | Delete in Fix wave |
| UIH-19 | P2 | INVENTED_LOGIC | game/src/ui/main_menu.gd:245,431,443,520,532,564,571,582 | 3D backdrop/rain/trim-material clamp (specular ≤0.30, roughness ≥0.55 at :63-64) — no counterpart in `BPUI_MainMenu.hpp`/`MainMenu.hpp`; level BP graph not decoded → UNVERIFIED | Leaf D; lead-verified `_build_3d_backdrop` exists :245 | RE level BP; keep clamps only with proof |
| UIH-20 | P2 | INVENTED_LOGIC | game/src/ui/main_menu.gd:155,170 | QA autostart (`--qa-free-play`, `tat2/debug_autostart_contract`) boot path in shipping menu | Leaf D | Gate behind debug flag/env already used elsewhere, or remove |
| UIH-21 | P2 | INVENTED_LOGIC | game/src/ui/ledger_ui.gd:615; game/src/ui/progression_ui.gd:29 | Standalone ProgressionUI CanvasLayer (layer 25) over ledger; UE has Progression as in-widget tab (`BPUI_Ledger.json` ProgressionTab/TATTabSwitcher). Admitted EXPANSION | Leaf D (extracted JSON inventory); lead-verified spawn :615-620 | Record EXPANSION decision formally or rebuild as tab |
| UIH-22 | P2 | INVENTED_LOGIC | game/src/ui/progression_ui.gd:362,394 | Invented "next unlocks" ladder (`UNLOCK_LADDER_COUNT=5` :33); UE `BPUI_Progression.json` tree is XPBar+ContractList+StatList only | Leaf D; lead-verified `_refresh_unlocks` header comment | RE: remove ladder or prove authored placement |
| UIH-23 | P2 | INVENTED_LOGIC | game/src/ui/progression_ui.gd:298-308 | Stats hardcoded to 3 GameState props; authored GuardKOs/LocksPicked/Stashes omitted (no DT_PlayerStats, admitted :295-297) | Lead-verified live read | Producer (01_parsers) supplies stats table; UI consumes it |
| UIH-24 | P2 | INVENTED_LOGIC | game/src/ui/post_match_ui.gd:649,720-737 | `_xp_rows` recomputes awards via `xp_award` when save detail missing — UI duplicates save accounting instead of displaying banked record | Leaf D (lead-verified `_xp_rows` head :649) | Fail-closed blank when detail absent |
| UIH-25 | P2 | INVENTED_LOGIC | game/src/ui/ledger_ui.gd:1097-1123 | Buy path: no in-flight button disable; double-charge safety depends entirely on `purchase_item` rechecking ownership with caller-supplied price | Leaf D — UNVERIFIED in save layer | Disable during purchase; verify save-side recheck (05/07 domain) |
| UIH-26 | P2 | TECH_DEBT | game/src/ui/umg_layout_builder.gd:1-32 (whole file) | Dead in product: zero `game/src` callers (only `game/tests/probe_umg_441.gd`); 66/225 layouts consumable, shipped UI never builds from it. Builder also drops padding/alignment/zorder/brushes (:121-145) | Lead-verified grep (test-only caller); Leaf E census | Decide: wire builder into menus or retire to test-only with label |
| UIH-27 | P2 | STUB_OR_NOOP | game/src/ui/ui_toast.gd:243,259,273,286,304 | Typed helpers (`show_dropped_loot/show_knocked_out/show_vault_opened`…) zero src/test callers; live KO path bypasses them (mission_controller.gd:7098-7104 → hud show_text), so authored atlas icons/cues never reach player | Leaf E; lead-verified zero callers for 3 sampled names | Wire live path through helpers or delete helpers |
| UIH-28 | P2 | INVENTED_LOGIC | game/src/ui/mobile_touch_ui.gd:16-23,122-349 | Entire touch overlay invented (no UE counterpart found; `input_glyphs.gd:23-27` admits Windows-pak-only joysticks); all layout hardcoded fractions/offsets | Leaf E; lead-verified func inventory. UE mobile build UNVERIFIED | Label EXPANSION with proof search, or scope to mobile tier only |
| UIH-29 | P2 | TECH_DEBT | game/data/expansion/st_port.json (100 entries) | All 100 entries `translations:{}` (untranslated); stale site `w3.mobile_touch_ui.skill`→mobile_touch_ui.gd:557 (no such line), duplicate SKILL/Skill texts; `_port_by_text` first-wins collisions (ui_strings.gd:73-80) | Leaf E (lead-verified `raw()`/`t()` fallback shape ui_strings.gd:42-46,110-126: missing row = English fallback or silent blank, never raw ST_ key) | Prune/rekey st_port; collision-check in audit gate |
| UIH-30 | P2 | INVENTED_LOGIC | game/src/ui/contract_table_ui.gd:375 | Bare invented copy `"• Reconnoiter the landmark for clues."` not wrapped in `loc()`, absent from st_port.json; shows when `clue_facts` empty | Lead-verified live read :372-375 (Leaf F) | Route via UIStrings/st_port or drop line |
| UIH-31 | P2 | INVENTED_LOGIC | game/src/ui/unlock_catalog.gd:319-328 | `lock_reason()` bare English `"Requires Level %d and Contract %d"` bypassing UIStrings/st_port (consumed ledger_ui.gd:1063); authored sentence exists via `condition_text()` :244-245 | Lead-verified live read (Leaf F) | Route through UIStrings in Fix wave |
| UIH-32 | P2 | INVENTED_LOGIC | game/src/ui/{main_menu,ledger_ui,post_match_ui}.gd (census) | Cluster: PORT COPY `loc()` literals + bare `£` format literals + English `st_text` fallbacks bypassing ST keys (e.g. ledger_ui.gd:640,776,994; post_match_ui.gd:36 `PORT_XP_EARNED`, :471-496; main_menu.gd:1012,1061-1063); missing-key silent-blank rows undetectable (post_match label!="" gates) | Leaf D census (spot-verified hud/ledger PORT COPY density by lead grep); relates to open #445 (94 strings) | Route through st_port/ST keys; add missing-key flag |
| UIH-33 | P2 | STUB_OR_NOOP | game/src/ui/mission_prep_ui.gd:174,1037-1038 | Dormant mechanism: `LOBBY_STAGE_EXCLUDE_TOKENS=[]` → `_stage_exclusion_token()` always `""` | Lead-verified (:174 empty, :1038 early-return); Leaf A | Populate from RE evidence or delete |
| UIH-34 | P2 | UNVERIFIED_PORT_DECISION | game/src/ui/mission_prep_ui.gd:180,482,162 | Ship-code PORT_DECISION hooks: 1280×720 stage floor, `TAT2_UI_NO_STAGE` env skip, legacy bypass `TAT2_PREP_STAGE` (:991) | Leaf A; comments self-declared. No `BPUI_MissionLobby` header in CXX dump (Leaf A visible-portion grep; exhaustive absence UNVERIFIED) | RE MissionLobby sizing; keep hooks test-only |
| UIH-35 | P2 | TECH_DEBT | game/src/ui/focus_nav.gd:99-147,213-214,235-244 | Dead `link_grid`/`ring_map`/`remembered` (zero callers src+tests); ring invented vs authored `BP_GetDesiredFocusTarget` (admitted :21-25), left/right=prev/next wrong for multi-column | Leaf E | Delete dead funcs; RE focus targets per screen |
| UIH-36 | P2 | TECH_DEBT | game/src/ui/hud.gd (6852 lines) | HUD monolith consolidates ~15 UE `BPUI_*`/`BPI_*` widgets; split tracked by open #458 | Lead-verified `wc -l` 6852 + `gh issue list` #458 OPEN; Leaf B inventory | Tracked upstream |
| UIH-37 | P2 | TECH_DEBT | game/src/ui/loading_screen.gd:43-48,303-320 | Dead API cache `_progress_value`/`_status_text` retained unused ("No widget paints progress (02-24)"); documented BPUI_LoadingScreen compat | Leaf F | Prune arg surface or keep with decision note |
| UIH-38 | P2 | TECH_DEBT | game/src/ui/tutorial_ui.gd:37-39,77-99 | 8 tutorial videos unbound (no VideoStreamPlayer; #263/#264 documented) | Leaf F | Tracked upstream; RE authored video paths |

## Verified-clean contracts (lead-checked, no finding)

- **792d542 prep scroll fix correct**: `mission_prep_ui.gd:780` `offset_bottom=maxf(size.y-12,0)`
  under PRESET_TOP_LEFT/`position=(28,34)` (:595-596) → 674px @720p, bottom edge 708=720−12.
  Static math verified (lead + Leaf A). Test `test_prep_scroll_visibility.gd` exists; run UNVERIFIED.
- **25aabb6 compaction sound (static)**: separation 10→8 (:587), art 152→132 (:634), selector
  28→26 (:676), card separation 5→4 (:821) all present. Hidden-header layout charge
  (visible=false child at :831 vs :613-615) UNVERIFIED — settle in Gate wave via
  `test_prep_compact_720p.gd` (see UIH-11 note in leaf A report; tracked under UIH-07 cluster
  companions — if charged ~20px the fit claim fails).
- **4886b3ce map-token grow**: x1.5 LINEAR 0.25s at mission_controller.gd:2334,2351 as claimed;
  only the e2e pin weakness is finding UIH-07. No stale `1.15` pin in UI files (Leaf F grep).
- **SubViewport own_world_3d**: all 6 creation sites in `game/src/ui/` set it before add_child —
  ledger_ui.gd:454, main_menu.gd:252, mission_prep_ui.gd:503, status_icon.gd:165,
  wardrobe_ui.gd:777,838 (lead grep-verified). HUD/tool_preview create none. Latent guard
  gap only (UIH-12).
- **ESC focus-vs-pause protocol (shipped path)**: dual same-frame stamps — HUD
  `_pause_consumed_frame` (hud.gd:532; stamped :4657,4667,4682,4697,4706…) +
  FocusNav `escape_consumed_this_frame` (focus_nav.gd:178-184, checked hud.gd:4923) +
  dialogue stamp (:4930); poll before paused-return (:4917 vs :4950) so ESC toggles while
  paused. Coherent today; fragilities are UIH-03/UIH-11.
- **ST_ leakage**: no raw-key path — `ui_strings.gd:42-46` `raw()` returns caller fallback,
  never table/key (lead-verified + Leaf F). Missing row = English fallback or silent blank.
- **CR457 CR-M6 (settings) live**: `_revert_changes` settings_ui.gd:348-368 restores snapshot
  overrides (:363 `overrides_from_settings(_open_snapshot)`) + mobile tier (:367-368
  `set_tier(tier_from_key(...))` + `apply_runtime`). No other `_cycle_*` live-mutation paths
  found by lead grep beyond `_cycle_quality` (:716) which revert now covers.

## Entry debt (CR457)

In-domain rows in `docs/audit_post_rewrite/CR457_MINOR_TRIAGE.md`: CR-M6 settings revert
(:361) FIXED + CR-M6 mobile tier (:363) FIXED — both re-verified live above (Lead C partial
report concurs on slot-enum; settings paths lead-verified). **Remaining FIX-NOW in-domain:
none.** DESIGN-CALL section (triage :58-60) is an unfilled placeholder — in-domain
DESIGN-CALL candidates to owner (list only, not decided): test-strengthening philosophy
(ties UIH-07 pin tightening); HUD monolith split scope (#458). Alarm-eye/slip-knockdown
rows are out-of-domain (06_ai_devices).

## UNVERIFIED (explicit)

- Leaf C final report (wardrobe press/resolve/GameState writes, reset_defaults paths,
  outfit-JSON mesh-path duplication check) — session ended before consolidation.
- Dash 0-stamina spot-check (`thief_character.gd` out of UI scope; Leaf A saw :1821 fragment only).
- All runtime behaviour: prep tests, ESC paths, SubViewport rendering, ST row presence —
  no Godot this wave by contract.
- UE-side proofs needing RE wave: wardrobe seat set (UIH-01), StealthBall payload (UIH-15),
  ping constants (UIH-16), MissionLobby sizing (UIH-34), FTUE predicate (UIH-04),
  main-menu level BP (UIH-19), mobile build existence (UIH-28).

Severity tally: P0×0 · P1×5 (UIH-02..06) · P2×33 (UIH-01,07..38) = 38 findings.
Worst: UIH-05 fabricated payout (post_match_ui.gd:892).
