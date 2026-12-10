# UNMAPPED disposition (§3c — 232 rows, lines 1458-1694, + §3d appendices + §4b clusters)

Depth-1 UNMAPPED-disposition lead. STRICT read-only except this file: no `make`, Godot, gate, or production edit was run; producers/gates/shaders were inspected by `grep`/`read` only, never executed. Source: `docs/re_validation/_coverage_matrix.md` §3c (232 rows, lines 1458-1694) + §3d (1695-1699) + §4b (1754-1757), closed against `docs/re_validation/_gap_closure.md` (live at write time, 160 lines, 83 GAP tickets + 1 WAIVED). All paths repo-relative.

**Status: FINAL — 232/232 dispositioned, zero rows undispositioned.** Leaves: A `ses_da31cc0f6ffe9NXg1uaOBh2TIF` (PR-08/LBL-08) RETURNED · B `ses_da31cc0f7ffezCrsVeTygfllGo` (PR-01/LBL-01) RETURNED · C `ses_da31cc0f7ffdI7GIJj8Tn6M6Yp` (PR-02/03/04/05+LBL-02/03/04/05) RETURNED after lead's interim write — verdicts amended in this revision: PR-03:20/PR-04:77 become STRUCTURAL-WAIVER (audit-process/repo-state rows per `docs/audit_post_rewrite/03_den_hub.md:20` / `04_levels_lighting_weather.md:77`), PR-05:52 becomes NEW `UNMAPPED-thief_character-1` (FOVBoost production half), LBL-04:116 becomes NEW `UNMAPPED-level_niagara-1` (pulse/hdr_gain constants, not RE-closed), LBL-02:506 ticket renamed `UNMAPPED-wardrobe_ui-1` with `wardrobe_ui.gd:379-431` anchor, LBL-04:123 splits into smoke/xray/npr tickets. Lead's interim grep completions are superseded by leaf C where they differ; counts below are leaf-C counts (8/36/18). · D `ses_da31cc0ebffe3i4nmgZE7Ot1Az` (PR-06/07/09+LBL-06/07) RETURNED.

Disposition key: `(1) STRUCTURAL-WAIVER` — no UE5 asset exists to validate against (test-tree/gate/diff-provenance/doc-claim rows; per-cluster reason, every row listed). `(2) GAP-CLOSED:<GAP ids>` — covered by a `docs/re_validation/_gap_closure.md` ticket on the same path/constant. `(3) NEW:<UNMAPPED-… ticket>` — uncovered production behaviour, ticket in prescribed format below.

## Counts (FINAL)

| Disposition | Rows |
|---|---:|
| (1) STRUCTURAL-WAIVER | 132 |
| (2) GAP-CLOSED | 69 |
| (3) NEW (27 tickets, 31 rows) | 31 |
| **Total** | **232** |

Per-slice: A (71) = 71 waiver · B (33) = 9 waiver + 22 GAP + 2 NEW · C (62) = 8 waiver + 36 GAP + 18 NEW (leaf C) · D (66) = 44 waiver + 11 GAP + 11 NEW-rows. Grand: waiver 71+9+8+44 = 132 · GAP 22+36+11 = 69 · NEW-rows 2+18+11 = 31 · 132+69+31 = 232 ✓. §3d adds 104 appendix rows dispositioned wholesale — see §3d section.

## Per-row table (232 rows)

### Slice A — PR-08 (47) + LBL-08 (24) = 71, all (1) STRUCTURAL-WAIVER [leaf A]

- [TEST] `game/tests/*` rows (34): PR-08:20,21,132,133,190,191,192,194,195,197,199,201,202,205,207,208; LBL-08:13,15,16,25,27,439,440,441,442,443,444,445,446,447,448,449,450,451 — test assertions, suite registration/census, runner aggregation and probe instruments are port-internal QA contracts; no UE5 asset validates test code; underlying production behaviour is owned by production RE/GAP tickets.
- [DOC] `docs/REWRITE_SUMMARY.md` / `docs/FIDELITY_GAPS.md` claim rows (9): PR-08:124,128,130,131,134,135,136,137,138 — doc-vs-HEAD/git provenance; adjudicated by diff/pin comparison, no UE5 dump property describes doc accuracy. (PR-IDX:21 + PR-09:232/303/426/510 doc-claim rows are NOT waived — see slice D NEW/W-DOCS split: PR-09 doc rows waived as prose-provenance, PR-IDX:21 ticketed because the claim asserts landed fail-closed test work absent at HEAD.)
- [GATE] `build/qa/*` shell/capture/perf scripts + `build/qa/retired_tests.txt`/`build/qa/gate_manifest.py` + `Makefile` + `.github/workflows/*` + `game/export_presets.cfg` + `game/project.godot` config rows (28): PR-08:22,200,250,306,307,311,312,313,314,315,316,317,320,323,324,325,405,406,407,408,409,410; LBL-08:29,31,34,35,36,37 — Shell/CI/make/export plumbing whose correctness is internal consistency; no UE5 counterpart asset exists.

Row-level (leaf A verbatim paths): PR-08:20 `game/tests/test_review_baker.gd:150`,`game/tests/run_tests.gd:10911-10914` · 21 `run_tests.gd:10911-10914`,`t08_material_checks.gd` · 22 `build/qa/retired_tests.txt` · 124 `docs/REWRITE_SUMMARY.md:3,246-256,283` · 128 `:26-28` · 130 `:30-35` · 131 `:258-264` · 132 `run_tests.gd` HEAD diff · 133 `probe_den_spawn.gd`,`probe_den_ui.gd`,`probe_p1_beams.gd` · 134 `:24-25,244-246` · 135 `:285` · 136 `docs/FIDELITY_GAPS.md:924,1450` · 137 `:9-91,287-299` · 138 `:283` (#455) · 190 `t08_material_checks.gd:61-81`+`run_tests.gd:7832-7856` · 191 `run_tests.gd:7302,7969,7997,8024,8051,8094,8132,8149,8183` · 192 `run_tests.gd:8204`+`probe_w1c_void.gd:43-62` · 194 `run_tests.gd:8317-8322` · 195 `:8209-8210` · 197 `probe_lock_inventory.gd:112-113` · 199 `probe_auto_exposure.gd:81,136,437,509-515` · 200 `retired_tests.txt:32` · 201 `probe_statetree_shadow.gd:2,106-129` · 202 `test_review_baker.gd:150`+`test_shaders_wave2.gd:167` · 205 `e2e/run_e2e_tests.gd:27-154` · 207 `run_tests.gd:30-57` · 208 `e2e/e2e_p2_parity.gd:77-112` · 250 `retired_tests.txt:32` vs `18d721b8` · 306 `retired_tests.txt:32` · 307 `.github/workflows/sonar.yml:97` vs `build/qa/run_final_gates.sh` · 311 `capture_landscape.sh:105,110`,`capture_lighting.sh:105,110` · 312 `capture_e2e_parity.sh:36-38,41-42,79-94` · 313 `capture_mp_only.sh:14-16`,`capture_track_c.sh:23-25` · 314 `session_start.sh:14-15,37,44`,`session_stop.sh:53-54` · 315 `nav_runtime_probe.sh:37-42` · 316 `run_wave2_probes.sh:56-57` · 317 `test_gamma74_evidence_failclosed.sh:17-18` · 320 `measure_fps.sh:11`,`measure_fps_focus.sh:10,12-20` · 323 `Makefile:310-314` · 324 `run_perf_matrix.sh:78,390-405` · 325 `p0b_live_capture.sh:567-576,676`,`pixel_stats*.sh` · 405 `sonar.yml:79-119` vs `Makefile:310-314,223-226` · 406 `Makefile:310-314,372-376`+`check_export_presets.gd` · 407 `export_stamp.sh:73-94`+`game/export_presets.cfg:24` · 408 `Makefile:379-380`+`export_stamp.sh:29,205-208` · 409 `code-quality.yml:23-25`,`dead-code-and-deps.yml:30` · 410 `sonar.yml:36,59-77` · LBL-08:13 `run_tests.gd:8202`+`probe_w1c_void.gd:57-62` · 15 `run_tests.gd:7300,7967,7995,8022,8049,8092,8130,8181` · 16 `:8314-8320` · 25 `probe_t08_red.gd:2-5,89` · 27 `e2e_p2_parity.gd:77-96` · 29 `run_perf_matrix.sh:78` · 31 `export_presets.cfg`+`check_export_presets.gd`+`Makefile` · 34 `Makefile:310-314` vs AGENTS.md · 35 `sonar.yml:36,59-69` · 36 `retired_tests.txt`+`gate_manifest.py` · 37 `game/project.godot` (no GUT) · 439 `run_tests.gd:7844-7854` · 440 `:7300,7967,7995,8022,8049,8092,8130,8147,8181` · 441 `:8315-8320` · 442 `:8328`+aggregation · 443 `:9137-9138,:9176,:9254` · 444 `:8207-8208`+inline censuses · 445 `:4662-4666` · 446 `:8480,:8810,:9043` · 447 `:8083` vs `:8184,:8187` · 448 block order `:5366`/`:5492`/`:7059` · 449 `:194,:7188-7189,:4873/:4881/:4913,:3043` · 450 `:493-501` · 451 `:7133-7135`. All (1) STRUCTURAL-WAIVER with cluster reason above. No GAP ticket in `docs/re_validation/_gap_closure.md` adjudicates a test/gate/doc/config line (production tickets mention consumers/wiring only).

### Slice B — PR-01 (9) + LBL-01 (24) = 33 [leaf B]

| Row | Disposition | Evidence |
|---|---|---|
| PR-01:81 | (1) STRUCTURAL-WAIVER | `tools/test_wave3_parser.py`,`tools/test_parse_tables_lockdown_ambient_262.py` test-tree; no UE5 asset for a Python unit test |
| PR-01:131 | (1) STRUCTURAL-WAIVER | `docs/REWRITE_SUMMARY.md:206,285` doc claim, empty Paths |
| PR-01:173 | (2) GAP-CLOSED:GAP-usd_to_gltf-2 | `tools/usd_to_gltf.py:96,103,166,175,216,224`; ticket `docs/re_validation/_gap_closure.md` GAP-usd_to_gltf-2 (header fallback `:21-39` + duration `:238,368`) -- CR457: defect is the silent header fallback, ticketed as -2 (MISMATCH_CONFIRMED), not the -1 authored-length preference (VERIFIED_EXACT) |
| PR-01:199 | (2) GAP-CLOSED:GAP-check_consumers-1 | `tools/check_consumers.py:179-186,391-425`; ticket `:126` names both soft spots |
| PR-01:203 | (2) GAP-CLOSED:GAP-check_anim_meta-1 | `tools/check_anim_meta.py:51-76`; ticket `:124` gate asserts `:127-386` |
| PR-01:205 | (2) GAP-CLOSED:GAP-check_content_overrides-1 | `tools/check_content_overrides.py:411-436`; ticket `:127` `--table-only` guard `:433` |
| PR-01:211 | (1) STRUCTURAL-WAIVER | `tools/test_census.py:19-40` test-tree |
| PR-01:221 | (1) STRUCTURAL-WAIVER | `docs/REWRITE_SUMMARY.md:1-305` doc claim |
| PR-01:239 | (1) STRUCTURAL-WAIVER | `docs/REWRITE_SUMMARY.md:16-17,45` doc claim |
| LBL-01:40 | (2) GAP-CLOSED:GAP-parse_quests-1 | `tools/parse_quests.py:1250-1287`; ticket `:119` recount + fallbacks |
| LBL-01:42 | (2) GAP-CLOSED:GAP-parse_spawners-1 | `tools/parse_spawners.py:297-357`; ticket `:120` bucket census |
| LBL-01:43 | (2) GAP-CLOSED:GAP-parse_unlocks-1 | `tools/parse_unlocks.py:150-162,94-111`; ticket `:122` `EXPECTED_ENTRIES=68` + Fail guards |
| LBL-01:47 | (2) GAP-CLOSED:GAP-parse_nav-1 | `tools/parse_nav.py:79-92,27-52`; ticket `:117` VERIFIED_EXACT input contract |
| LBL-01:48 | (2) GAP-CLOSED:GAP-parse_collision-1 | `tools/parse_collision.py:653-674`; ticket `:114` fail-closed core `:720-775` |
| LBL-01:49 | (2) GAP-CLOSED:GAP-parse_stealthball_array-1 | `tools/parse_stealthball_array.py:265-279,186`; ticket slice-index + except sites |
| LBL-01:51 | (2) GAP-CLOSED:GAP-parse_anim_meta-1,GAP-check_anim_meta-1 | `tools/parse_anim_meta.py:114-131`; tickets `:123-124` |
| LBL-01:54 | (2) GAP-CLOSED:GAP-check_parser_coverage-1 | `tools/check_parser_coverage.py:59-80`; ticket `:130` gate body `:46-191` |
| LBL-01:57 | (2) GAP-CLOSED:GAP-usd_to_gltf-2 | `tools/usd_to_gltf.py:21-39,143-200`; ticket GAP-usd_to_gltf-2 (CR457: same header-fallback row as PR-01:173) |
| LBL-01:59 | (3) NEW:UNMAPPED-png_rgba-1 | `tools/png_rgba.py:86-175`; no GAP ticket (grep)=0; spot-read fail-closed branches `:87-105,139-148` — ticket §NEW below |
| LBL-01:62 | (2) GAP-CLOSED:GAP-parse_state_tree-1..4 | `tools/parse_state_tree.py:421-560,81-93`; tickets `:51-54` all VERIFIED_EXACT |
| LBL-01:66 | (2) GAP-CLOSED:GAP-check_consumers-1 | `tools/check_consumers.py`+`tools/consumer_allowlist.json`; ticket `:126` |
| LBL-01:68 | (3) NEW:UNMAPPED-prepare_mobile_project-1 | `tools/prepare_mobile_project.py:35-44`+`tools/prebake_texture_cap.py`; no GAP ticket — ticket §NEW below |
| LBL-01:158 | (1) STRUCTURAL-WAIVER | `tools/test_parse_umg.py:27-38` test-tree |
| LBL-01:159 | (1) STRUCTURAL-WAIVER | `tools/test_parse_materials.py` test-tree |
| LBL-01:160 | (1) STRUCTURAL-WAIVER | `tools/test_check_consumers.py` test-tree (subject gate GAP-closed) |
| LBL-01:161 | (1) STRUCTURAL-WAIVER | `tools/test_parse_collision.py`,`test_parse_input.py`,`test_manifest_*` test-tree |
| LBL-01:163 | (2) GAP-CLOSED:GAP-check_parser_coverage-1 | `tools/check_parser_coverage.py:59-81,132-148`; ticket `:130` |
| LBL-01:164 | (2) GAP-CLOSED:GAP-check_generated_schemas-1 | `tools/check_generated_schemas.py:108-127,138-207`; ticket `:128` (action: read `:190-198`) |
| LBL-01:165 | (2) GAP-CLOSED:GAP-check_consumers-1 | `tools/check_consumers.py:189-215,349,363-365`; ticket `:126` |
| LBL-01:166 | (2) GAP-CLOSED:GAP-check_literal_greps-1 | `tools/check_literal_greps.py` whole file; ticket `:129` |
| LBL-01:169 | (2) GAP-CLOSED:GAP-check_clue_quests-1 | `tools/check_clue_quests.py` whole file; ticket `:125` |
| LBL-01:170 | (2) GAP-CLOSED:GAP-check_content_overrides-1 | `tools/check_content_overrides.py` whole file; ticket `:127` |
| LBL-01:172 | (2) GAP-CLOSED:GAP-check_anim_meta-1 | `tools/check_anim_meta.py` whole file; ticket `:124` (consumer `animation_library.gd` separately GAP-animation_library-1..3 `:60-62`) |

Counts B: waiver 9 · GAP 22 · NEW 2 · sum 33.

### Slice C — PR-02 (8) + PR-03:20 + PR-04:77 + PR-05:52 + LBL-02 (13) + LBL-03 (3) + LBL-04 (32) + LBL-05 (3) = 62 [leaf C RETURNED; interim lead grep completions superseded where they differ — see header note]

Leaf C resolved the bare PR-02/PR-03/PR-04/PR-05 finding numbers against `docs/audit_post_rewrite/02_ui_menus_hud.md`, `03_den_hub.md`, `04_levels_lighting_weather.md`, `05_player_gadgets.md` (line-exact). Key flips vs interim: PR-03:20 F-08 = git-topology audit-process row (`03_den_hub.md:20`) → WAIVER; PR-04:77 F15 = dirty-tree-vs-HEAD process row (`04_levels_lighting_weather.md:77`) → WAIVER; PR-05:52 05-R12 splits — issue-state half process, FOVBoost half production → NEW `UNMAPPED-thief_character-1`; LBL-04:116 level_niagara whole → NEW `UNMAPPED-level_niagara-1` (pulse/hdr_gain constants unticketed; RE 04-67..04-77 cover behaviour plumbing, not the shader's default scalar lift); LBL-04:109 own_world_3d = grep-verified absence in core/missions (`04_levels_lighting_weather.md:109`) → NEW census-pin ticket (no code change expected); LBL-02:506 anchor = `game/src/ui/wardrobe_ui.gd:379-431`.

| Row | Disposition | Evidence |
|---|---|---|
| PR-02:37 | (1) STRUCTURAL-WAIVER | Bare `11` finding-number row, empty Paths (`_coverage_matrix.md:1471`); no path/constant to ticket — unidentifiable claim row, no UE5 asset |
| PR-02:46 | (2) GAP-CLOSED:GAP-post_match_ui-1,GAP-post_match_ui-3 | `game/src/ui/post_match_ui.gd` (`:1472`); tickets `:11` (two-page rackup `set_page` `:152-179,304-391`) + `:13` (haul arithmetic `:483-509`) |
| PR-02:101 | (2) GAP-CLOSED:GAP-unlock_catalog-1..3 | `game/src/ui/unlock_catalog.gd` (`:1473`); tickets `:15-17` (`EXPECTED_ENTRIES=68` `:19-27,84-121`, dead `can_purchase` `:304-328`, auto-own `:272-292`) |
| PR-02:102 | (2) GAP-CLOSED:GAP-unlock_catalog-1..3 | as PR-02:101 |
| PR-02:104 | (2) GAP-CLOSED:GAP-post_match_ui-1,GAP-post_match_ui-3,GAP-post_match_ui-4 | `game/src/ui/post_match_ui.gd` (`:1475`); tickets `:11,:13,:14` (`_xp_rows` VERIFIED_EXACT `:584-585,649-722`) |
| PR-02:105 | (2) GAP-CLOSED:GAP-post_match_ui-1,GAP-post_match_ui-3,GAP-post_match_ui-4 | as PR-02:104 |
| PR-02:111 | (2) GAP-CLOSED:GAP-clue_reader_ui-1..3 | `game/src/ui/clue_reader_ui.gd` (`:1477`); tickets `:18-20` (`resolve_body` `:32-44`, hidden title `:253-264`, sheet/pill `:216-219,279-307`) |
| PR-02:114 | (2) GAP-CLOSED:GAP-review_mode-1,GAP-review_mode-2 | `game/src/ui/review_mode.gd` (`:1478`); tickets `:28-29` (FOV 54.54 `:229`, header drift `:31-35,47-48,155-163`) |
| PR-03:20 | (1) STRUCTURAL-WAIVER | F-08 = git topology/diff-range direction `18d721b8→8dffef08→eb4d2b0f→db3ee7f2` (`docs/audit_post_rewrite/03_den_hub.md:20`); audit-process row, no production file, no UE5 asset |
| PR-04:77 | (1) STRUCTURAL-WAIVER | F15 = process dirty-tree vs HEAD `18d721b8` (+292/−58) unverifiability (`docs/audit_post_rewrite/04_levels_lighting_weather.md:77`); repo-state row, no UE5 asset |
| PR-05:52 | (3) NEW:UNMAPPED-thief_character-1 | 05-R12: issue-state half is process, FOVBoost half is production — `game/src/player/thief_character.gd:2376-2385` `5.0*pow(t,1.5)`, VelocityMin 350 (`docs/audit_post_rewrite/05_player_gadgets.md:52`) — ticket §NEW |
| LBL-02:53 | (2) GAP-CLOSED:GAP-review_mode-2 | `game/src/ui/review_mode.gd:437,458,469,496` hardcoded HUD strings; ticket `:29` header/HUD-string drift family `:31-35,47-48,155-163` (string constants :437-496 inside ticketed header-drift scope; line-exact census is ticket Action) |
| LBL-02:57 | (2) GAP-CLOSED:GAP-focus_nav-1,GAP-focus_nav-2 | `game/src/ui/focus_nav.gd:21-25`; tickets `:21-22` (`link_grid` dead, ring `:75-94` labelled reconstruction) |
| LBL-02:70 | (2) GAP-CLOSED:GAP-clue_reader_ui-2 | `game/src/ui/clue_reader_ui.gd:258-264` hidden title label; ticket `:19` `_title_lbl visible=false` `:261-264` |
| LBL-02:273 | (2) GAP-CLOSED:GAP-post_match_ui-1 | `game/src/ui/post_match_ui.gd:29-31,291-391` two-page rackup; ticket `:11` |
| LBL-02:274 | (2) GAP-CLOSED:GAP-post_match_ui-3,GAP-post_match_ui-4 | `post_match_ui.gd:483-537,649-722` haul arithmetic; tickets `:13-14` |
| LBL-02:275 | (2) GAP-CLOSED:GAP-post_match_ui-2 | `post_match_ui.gd:36,537` XP earned label; ticket `:12` `PORT_XP_EARNED` INVENTED_IN_PORT |
| LBL-02:280 | (2) GAP-CLOSED:GAP-unlock_catalog-1..3 | `unlock_catalog.gd:21-27,84-121,319-328,292`; tickets `:15-17` |
| LBL-02:281 | (2) GAP-CLOSED:GAP-map_boundaries-1,GAP-map_boundaries-2 | `map_boundaries.gd:96,175-199`; tickets `:33-34` (`:96` fallback size MISMATCH, uncited Y offsets) |
| LBL-02:283 | (2) GAP-CLOSED:GAP-tutorial_ui-1,GAP-tutorial_ui-2,GAP-tutorial_text-1..3 | `tutorial_ui.gd:343-357,444-451`+`tutorial_text.gd:152-165`; tickets `:23-27` |
| LBL-02:284 | (2) GAP-CLOSED:GAP-review_mode-1,GAP-review_mode-2 | `review_mode.gd:31-35,155-163,229`; tickets `:28-29` |
| LBL-02:500 | (2) GAP-CLOSED:GAP-post_match_ui-4 | `extracted/json/UI/XP/BPUI_EndMatchXPScreen.json` (94) vs `post_match_ui.gd`; ticket `:14` VERIFIED_EXACT `_xp_rows` vs `ST_PostMatch` keys (count 94 vs ticket census is Action) |
| LBL-02:501 | (2) GAP-CLOSED:GAP-post_match_ui-4 | `BPUI_EndMatchXPScreen` Default + `BPUI_XPBa…`; ticket `:14` |
| LBL-02:506 | (3) NEW:UNMAPPED-wardrobe_ui-1 | `game/src/ui/wardrobe_ui.gd:379-431` MarginContainer margins vs `extracted/json/UI/CharacterCustomization/BPUI_CharacterCustomization.json` (159), ~30 sub-slots uncertified (`docs/audit_line_by_line/02_ui_menus_hud.md:506`); no GAP ticket covers `wardrobe_ui.gd` — ticket §NEW |
| LBL-03:77 | (1) STRUCTURAL-WAIVER:W-TEST | `game/tests/probe_den_ui.gd:81-108` probe assertions; no UE5 asset owns probe code |
| LBL-03:78 | (1) STRUCTURAL-WAIVER:W-TEST | `game/tests/test_den_station_chain.gd:73-76` test assertions |
| LBL-03:79 | (1) STRUCTURAL-WAIVER:W-TEST | *(missing)* candelabra/wall-light/deco-anchor tests — absence of port tests; no UE5 asset owns test coverage (production anchors are RE-03 tickets, not this row) |
| LBL-04:62 | (3) NEW:UNMAPPED-tat_sky-1 | `tat_sky.gdshader:116-132` cloud scatter `pow(dot,4)*1.4`; RE ticket 04-7 adjudicates moon halo/star attenuation (`04_world_lighting.md:47`) — cloud constants uncited there; no GAP ticket (shaders outside §4a census) — ticket §NEW |
| LBL-04:63 | (3) NEW:UNMAPPED-tat_sky-1 | `tat_sky.gdshader:161-181` moon disc shading; same ticket (halo part RE-04-7-covered, disc shading not) |
| LBL-04:100 | (2) GAP-CLOSED:GAP-foyer_dressing-1,GAP-foyer_dressing-2 | `foyer_dressing.gd:110-122,125-160` `material_override` on collected items; tickets `:72-73` (bulbs via `get_material_for_ue` `:120-123`, cyan node `:141-184`) |
| LBL-04:101 | (2) GAP-CLOSED:GAP-foyer_dressing-2,GAP-foyer_dressing-3,GAP-foyer_dressing-4 | `foyer_dressing.gd:36-51,163-229` invented placements/text; tickets `:73-75` (cyan composition, floor plate POS/scale `:52-53`, plaque Label3D `:206-210`) |
| LBL-04:103 | (3) NEW:UNMAPPED-tat_landscape-1 | `tat_landscape.gdshader:167-175` roughness/specular; no RE ticket, no GAP ticket — ticket §NEW |
| LBL-04:104 | (2) GAP-CLOSED:GAP-authored_collision-1 | `collision/authored_collision.gd:16-20,637` AggGeom extent convention; ticket `:76` VERIFIED_EXACT half-vs-full `:543-555` |
| LBL-04:105 | (2) GAP-CLOSED:GAP-authored_collision-2 | `authored_collision.gd:185-197` non-uniform scaled variants; ticket `:77` mean-axis approximation MISMATCH |
| LBL-04:109 | (3) NEW:UNMAPPED-own_world_3d-1 | `own_world_3d` usage (core/missions): grep live = `status_icon.gd:165`,`ledger_ui.gd:438`,`main_menu.gd:247`,`mission_prep_ui.gd:494`,`wardrobe_ui.gd:777,838` — only status_icon ticketed (GAP-status_icon-2 `:31`); others unticketed — ticket §NEW |
| LBL-04:113 | (3) NEW:UNMAPPED-tat_glass-1 | `tat_glass.gdshader` whole; no RE-04 ticket cites it (04 file tickets cover sky/niagara/loader), no GAP ticket — ticket §NEW |
| LBL-04:114 | (3) NEW:UNMAPPED-tat_hdr_emissive-1 | `tat_hdr_emissive.gdshader`; unticketed — ticket §NEW |
| LBL-04:115 | (3) NEW:UNMAPPED-tat_beam-1 | `tat_beam.gdshader:158` halo/beam; §4b says RE adjudicates `tat_beam` (matrix `:1757`) but no 04 ticket line cites `:158` halo constant (grep `tat_beam` has 0 hits in `04_world_lighting.md`) — ticket §NEW narrowed to halo constant |
| LBL-04:116 | (3) NEW:UNMAPPED-level_niagara-1 | `level_niagara.gdshader` whole: billboard basis rewrite, `pulse_speed 2.4`/`pulse_amount 0.35`/`hdr_gain 2.0`/shimmer 0.82/0.18 (`docs/audit_line_by_line/04_levels_lighting_weather.md:116`); RE 04-67..04-77 ticket render/blend/alignment/culler plumbing, the shader's default scalar lift is unticketed INVENTED_LOGIC — ticket §NEW |
| LBL-04:117 | (3) NEW:UNMAPPED-tat_lens_rain-1 | `tat_lens_rain.gdshader`; unticketed — ticket §NEW |
| LBL-04:118 | (3) NEW:UNMAPPED-tat_storefront_decal-1 | `tat_storefront_decal.gdshader` + loader `:1942-1960`; unticketed — ticket §NEW |
| LBL-04:119 | (3) NEW:UNMAPPED-tat_alarm-1 | `tat_alarm.gdshader`; unticketed — ticket §NEW |
| LBL-04:120 | (3) NEW:UNMAPPED-tat_vine_lock-1 | `tat_vine_lock.gdshader`; unticketed (GAP-vine_lock-1..4 ticket the `.gd` barrier, not the shader) — ticket §NEW |
| LBL-04:121 | (3) NEW:UNMAPPED-tat_ward-1 | `tat_ward.gdshader`/`tat_ward_shard.gdshader`; unticketed — ticket §NEW |
| LBL-04:122 | (3) NEW:UNMAPPED-tat_escape_portal-1 | `tat_escape_portal.gdshader`; unticketed — ticket §NEW |
| LBL-04:123 | (3) NEW:UNMAPPED-tat_smoke-1,UNMAPPED-tat_xray-1,UNMAPPED-tat_npr-1 | Three wholes, one row (`docs/audit_line_by_line/04_levels_lighting_weather.md:123`): smoke alpha ceiling 0.95 KF042; xray fresnel 5.0/base 0.58/max_dist 25 HDR `(5,0,0)`; NPR MPC HSV 0.65/Depth 1.25/Hue 0.55 distances 12.5/35 m, `npr_enabled` default false (enable path untraced) — three tickets §NEW |
| LBL-04:124 | (3) NEW:UNMAPPED-tat_emissive_cpd-1 | `tat_emissive_cpd.gdshader`; unticketed — ticket §NEW |
| LBL-04:284 | (2) GAP-CLOSED:GAP-foyer_dressing-1 | `foyer_dressing.gd:34-37,110-122` bulb emissive vs `MI_LightBeam`; ticket `:72` VERIFIED_EXACT `BULB_EMISSIVE×2.0` flattened note |
| LBL-04:285 | (2) GAP-CLOSED:GAP-foyer_dressing-2 | `foyer_dressing.gd:125-160` cyan node; ticket `:73` (colour `82A7FF` cited `foyer_dressing.gd:40`) |
| LBL-04:417 | (2) GAP-CLOSED:WAIVED audio_capture | `audio_capture.gd:83-199,248-316`; `_gap_closure.md` §(c) WAIVED proven by grep=0 consumers outside the file (definition/docstring/own warnings only) — disposition: waived in gap-closure, not a UE5 gap |
| LBL-04:418 | (2) GAP-CLOSED:GAP-audio_control-1 | `audio_control.gd:556-586` `evaluate_curve`; ticket `:63` MISMATCH (Exp/Log/SCurve linear) |
| LBL-04:419 | (2) GAP-CLOSED:GAP-audio_control-2 | `audio_control.gd:833-893` `select_media`; ticket `:64` VERIFIED_EXACT |
| LBL-04:438 | (2) GAP-CLOSED:GAP-auto_exposure_controller-1,GAP-auto_exposure_controller-2 | `auto_exposure_controller.gd:54-107`; tickets `:68-69` |
| LBL-04:439 | (2) GAP-CLOSED:GAP-auto_exposure_meter-1,GAP-auto_exposure_meter-2 | `auto_exposure_meter.gd:58-121`+`.glsl:37-68`; tickets `:70-71` (CPU mirror VERIFIED_EXACT, GPU path STILL_UNVERIFIED) |
| LBL-04:543 | (2) GAP-CLOSED:GAP-vo_director-1,GAP-vo_director-2 | `vo_director.gd` full; tickets `:66-67` |
| LBL-04:547 | (1) STRUCTURAL-WAIVER:W-GATE | Merge A/B capture artifacts (scope item 4), `build/qa/w9_perf_ab.sh`; QA capture plumbing, no UE5 asset |
| LBL-04:548 | (1) STRUCTURAL-WAIVER:W-GATE | Curb ribbon frames (scope item 4); capture-artifact row, no UE5 asset |
| LBL-04:550 | (2) GAP-CLOSED:GAP-foyer_dressing-2 | POI cyan node `82A7FF` (scope item 5); ticket `:73` + in-file cite `foyer_dressing.gd:40` |
| LBL-04:551 | (2) GAP-CLOSED:GAP-foyer_dressing-1 | `foyer_dressing.gd:110-122` bulb repair companion re-verification; ticket `:72` |
| LBL-05:55 | (2) GAP-CLOSED:GAP-animation_library-2 | `animation_library.gd:190-261,430-433` montage sections never honoured; ticket `:61` `get_sections` zero consumers `:430-433` |
| LBL-05:56 | (2) GAP-CLOSED:GAP-animation_library-3 | `animation_library.gd:1093-1125` retarget clip pick silent wrong-side; ticket `:62` `_pick_named_animation` fallback MISMATCH |
| LBL-05:172 | (2) GAP-CLOSED:GAP-input_actions-1,GAP-input_actions-2,GAP-input_actions-3 | `input_actions.gd:38-52,127-133,146-155`; tickets `:78-80` (deadzones VERIFIED_EXACT — matrix itself notes "LBL-05:172 settled") |

Counts C (leaf C): waiver 8 (PR-02:37; PR-03:20; PR-04:77; LBL-03:77,78,79; LBL-04:547,548) · GAP-closed 36 · NEW 18 rows (PR-05:52; LBL-02:506; LBL-04:62,63,103,109,113,114,115,116,117,118,119,120,121,122,123,124). NEW tickets in C (19 incl. smoke/xray/npr split): UNMAPPED-thief_character-1, -wardrobe_ui-1, -tat_sky-1, -tat_landscape-1, -own_world_3d-1, -tat_glass-1, -tat_hdr_emissive-1, -tat_beam-1, -level_niagara-1, -tat_lens_rain-1, -tat_storefront_decal-1, -tat_alarm-1, -tat_vine_lock-1, -tat_ward-1, -tat_escape_portal-1, -tat_smoke-1, -tat_xray-1, -tat_npr-1, -tat_emissive_cpd-1. PR-02 GAP lines (leaf C, line-exact): 46→post_match_ui-2, 101→unlock_catalog-2, 102→unlock_catalog-1, 104→post_match_ui-1+4, 105→post_match_ui-3, 111→clue_reader_ui-2, 114→review_mode-1+2+status_icon-2.

### Slice D — PR-06 (15) + PR-07 (4) + PR-09 (25) + PR-IDX:21 + LBL-06 (3) + LBL-07 (18) = 66 [leaf D]

| Row | Disposition | Evidence |
|---|---|---|
| PR-06:85 | (3) NEW:UNMAPPED-device_geometry-1 | `device_geometry.gd:23-27` scale discarded; `tools/parse_devices.py:2055-2056` emits scale flag, no GAP ticket |
| PR-06:91 | (3) NEW:UNMAPPED-junction-1 | `junction.gd:49-51`,`magnetic_lock.gd:51-52`,`acoustic_portal.gd:53-54` `tick()->pass` families; `tools/parse_devices.py:189-190,1790-1792` data_only, census `:218-220` |
| PR-06:194 | (2) GAP-CLOSED:GAP-interpreter-2 | `interpreter.gd:50-72`; ticket `_gap_closure.md:41` (stale line cite — live §(b) interpreter tickets; IDs authoritative) |
| PR-06:196 | (2) GAP-CLOSED:GAP-interpreter-3 | `interpreter.gd:1005-1027` vs `:346-359,1035-1069` |
| PR-06:198 | (2) GAP-CLOSED:GAP-interpreter-4 | `interpreter.gd:195-203,850-865` single pending slot |
| PR-06:200 | (2) GAP-CLOSED:GAP-tree_model-3 | `tree_model.gd:656-658,906-920` utility never evaluated |
| PR-06:210 | (2) GAP-CLOSED:GAP-trace-1,GAP-trace-2,GAP-trace-3 | `trace.gd:79-93,113-141,163-204` |
| PR-06:216 | (2) GAP-CLOSED:GAP-tree_model-4 | `tree_model.gd:431-435,466-473` unreferenced-key seeding |
| PR-06:218 | (1) STRUCTURAL-WAIVER:W-TEST | `run_tests.gd:12920-12921` test assertion |
| PR-06:256 | (1) STRUCTURAL-WAIVER:W-TEST | `test_hearing_ranges.gd:1-386`+`retired_tests.txt` |
| PR-06:260 | (1) STRUCTURAL-WAIVER:W-TEST | `test_hearing_ranges.gd:221-224,234-240` |
| PR-06:262 | (1) STRUCTURAL-WAIVER:W-TEST | `test_w7h_surface_hearing.gd:43,337-354,459-460` |
| PR-06:264 | (1) STRUCTURAL-WAIVER:W-TEST | `test_light_once.gd:97-105` |
| PR-06:266 | (1) STRUCTURAL-WAIVER:W-TEST | `test_w9p4_shadow.gd:18-24,45-47` |
| PR-06:316 | (3) NEW:UNMAPPED-junction-1 | `junction.gd:1-15,49-51`+companions (same ticket) |
| PR-07:190 | (3) NEW:UNMAPPED-lockable_door-1 | HEAD suites preload deleted `lockable_door.gd` (`run_tests.gd:207,4044`; `test_t10_gameplay.gd:22`) — BROKEN hypothesis, proof is HEAD-tree absence |
| PR-07:230 | (3) NEW:UNMAPPED-junction-1 | `magnetic_lock.gd:51-52`,`junction.gd:50-51` (same ticket) |
| PR-07:234 | (2) GAP-CLOSED:GAP-parse_loot-2 | `tools/parse_loot.py:200-210,342`; ticket GAP-parse_loot-2 (CR457: quest-side invented defaults, cf. PR-07:234) -- not the bucket-side -1 (VERIFIED_EXACT) |
| PR-07:235 | (1) STRUCTURAL-WAIVER:W-DOCS | REWRITE_SUMMARY claims prose |
| PR-09:77 | (1) STRUCTURAL-WAIVER:W-DIFF | `18d721b8` whole commit (+103/−3320) git provenance |
| PR-09:79 | (1) STRUCTURAL-WAIVER:W-DIFF | `eb4d2b0f`→`18d721b8` doc churn |
| PR-09:80 | (1) STRUCTURAL-WAIVER:W-DIFF | `18d721b8:build/qa/run_p0a_gates.sh`,`run_p0b_gates.sh` at-commit state |
| PR-09:81 | (1) STRUCTURAL-WAIVER:W-DIFF | `8dffef08:loot_item.gd prop_scale_kept_large` introduction (behaviour GAP-loot_item-1) |
| PR-09:97 | (1) STRUCTURAL-WAIVER:W-SHRAPNEL | `project.godot:29,41` WT unstaged + `game/addons/breakpoint_mcp/` untracked |
| PR-09:99 | (1) STRUCTURAL-WAIVER:W-SHRAPNEL | `probe_wick2.gd`,`probe_wick_geom.gd`,`probe_wick_measure*` |
| PR-09:101 | (1) STRUCTURAL-WAIVER:W-SHRAPNEL | `probe_shift_tap_hold.gd` untracked |
| PR-09:102 | (1) STRUCTURAL-WAIVER:W-SHRAPNEL | `probe_candle_capture.gd:7` |
| PR-09:104 | (1) STRUCTURAL-WAIVER:W-SHRAPNEL | `breakpoint_mcp/LICENSE`,`README.md` untracked |
| PR-09:194 | (2) GAP-CLOSED:GAP-loot_item-1 | `loot_item.gd:11-12,277-278` `_fit_prop_scale` `:254-278` |
| PR-09:226 | (1) STRUCTURAL-WAIVER:W-DIFF | `project.godot:1-41,281-292` unstaged |
| PR-09:227 | (1) STRUCTURAL-WAIVER:W-SHRAPNEL | `game/addons/breakpoint_mcp/` 14 files, 9,340 lines |
| PR-09:228 | (1) STRUCTURAL-WAIVER:W-SHRAPNEL | 10 untracked `probe_*.gd` |
| PR-09:229 | (1) STRUCTURAL-WAIVER:W-DIFF | `run_tests.gd` MM unstaged +5,671 of 5,724-line HEAD diff |
| PR-09:232 | (1) STRUCTURAL-WAIVER:W-DOCS | `REWRITE_SUMMARY.md:29` staged |
| PR-09:235 | (1) STRUCTURAL-WAIVER:W-DOCS | `docs/audit_post_rewrite/_scope.md` untracked |
| PR-09:243 | (1) STRUCTURAL-WAIVER:W-TEST | SKIP→FAIL family gate policy |
| PR-09:302 | (1) STRUCTURAL-WAIVER:W-TEST | `probe_p1_beams.gd:560-567` |
| PR-09:303 | (1) STRUCTURAL-WAIVER:W-DOCS | `docs/reports/sprint-wave3-plan-20261208.md:11` |
| PR-09:323 | (1) STRUCTURAL-WAIVER:W-TEST | `probe_den_spawn.gd:255-263` |
| PR-09:327 | (1) STRUCTURAL-WAIVER:W-DIFF | whole-file diffs provenance |
| PR-09:328 | (1) STRUCTURAL-WAIVER:W-DIFF | `eb4d2b0f` metadata |
| PR-09:426 | (1) STRUCTURAL-WAIVER:W-DOCS | `FIDELITY_GAPS.md:1447` WT + `18d721b8` deletions |
| PR-09:506 | (1) STRUCTURAL-WAIVER:W-TEST | `test_review_baker.gd:150`,`test_shaders_wave2.gd:182` |
| PR-09:510 | (1) STRUCTURAL-WAIVER:W-DOCS | `REWRITE_SUMMARY:205-206` st_port 59→92 claim |
| PR-IDX:21 | (3) NEW:UNMAPPED-rewrite_summary-1 | `REWRITE_SUMMARY.md:3,246-256,283` P0-B: suite-96 fail-closed claims absent at HEAD (`grep -c _exec_bounded`=0) — CLAIM_FALSE_AT_HEAD hypothesis |
| LBL-06:72 | (3) NEW:UNMAPPED-device_geometry-1 | `device_geometry.gd:23-27` (same ticket as PR-06:85) |
| LBL-06:77 | (3) NEW:UNMAPPED-junction-1 | `junction.gd:49-51`+companions (same ticket) |
| LBL-06:162 | (2) GAP-CLOSED:GAP-trace-1,GAP-trace-2 | `trace.gd:113-141,79-93` |
| LBL-07:36 | (2) GAP-CLOSED:GAP-loot_item-1 | `loot_item.gd:249-266` `_fit_prop_scale` tier targets |
| LBL-07:58 | (3) NEW:UNMAPPED-power_source-1 | `power_source.gd:119-139` `take_damage`/`tick`, `DEFAULT_HEALTH=20.0` `:15`, in-file absence admission `:8-9` |
| LBL-07:60 | (3) NEW:UNMAPPED-junction-1 | companions (same ticket; ~285 acoustic actors in dumps) |
| LBL-07:65 | (2) GAP-CLOSED:GAP-personal_quest-1 | `personal_quest.gd:27-37`+spawner vs `CLS_Personal_Spider_01..04` |
| LBL-07:192 | (1) STRUCTURAL-WAIVER:W-TEST | `test_w7s_loot_save.gd:176-187` |
| LBL-07:193 | (1) STRUCTURAL-WAIVER:W-TEST | `test_t02_state_lifecycle.gd:14-15,537-565` |
| LBL-07:194 | (1) STRUCTURAL-WAIVER:W-TEST | `test_w7s_loot_inventory.gd:139,142-143,355-357,385,390-397` |
| LBL-07:195 | (1) STRUCTURAL-WAIVER:W-TEST | `test_t10_gameplay.gd:266-280`+`test_w9p2_locks.gd:80-91` |
| LBL-07:196 | (1) STRUCTURAL-WAIVER:W-TEST | `test_interact_devices_wave4.gd:154-157,162-169,326-350` |
| LBL-07:200 | (1) STRUCTURAL-WAIVER:W-TEST | `probe_p1_doors.gd:312-318`+`run_tests.gd:175-…` |
| LBL-07:201 | (1) STRUCTURAL-WAIVER:W-TEST | `run_tests.gd:6537-6568` (70.5 power) |
| LBL-07:202 | (1) STRUCTURAL-WAIVER:W-TEST | `test_steam_parity_333.gd:104-146` |
| LBL-07:203 | (1) STRUCTURAL-WAIVER:W-TEST | `e2e_p2_parity.gd:413-442` P2 census |
| LBL-07:204 | (1) STRUCTURAL-WAIVER:W-TEST | `test_batch2_b2_endgame_postmatch.gd:274-291` |
| LBL-07:205 | (1) STRUCTURAL-WAIVER:W-TEST | `test_followup_341.gd:113-153` |
| LBL-07:206 | (1) STRUCTURAL-WAIVER:W-TEST | absence-sweep grep meta-row, no production constant |
| LBL-07:207 | (1) STRUCTURAL-WAIVER:W-TEST | `test_respawn_wave1.gd:102-214` |
| LBL-07:223 | (3) NEW:UNMAPPED-vault_door-1 | Footage S27 locked door 20:05 (KF082); anchors `vault_door.gd:357`,`game_state.gd:158` `key_vault` — STILL_UNVERIFIED |

Counts D: waiver 44 (W-TEST 23, W-DIFF 8, W-SHRAPNEL 7, W-DOCS 6) · GAP 11 (PR-06:194,196,198,200,210,216; PR-07:234; PR-09:194; LBL-06:162; LBL-07:36,65) · NEW 11 rows / 6 tickets (device_geometry×2, junction×5, lockable_door, rewrite_summary, power_source, vault_door) · sum 66.

## §3d appendices (104 rows, folded wholesale)

Per `_coverage_matrix.md:1697-1699`: `appendix_file_inventory.md` 91 rows = Pass/OK inventory verdicts (not defects) — **STRUCTURAL-WAIVER (inventory, not findings)**; RE lanes do not re-adjudicate non-GDScript inventory rows, counted for completeness, mapped=N/A-by-design. `appendix_native_door.md` 0 rows — nothing to disposition. `appendix_re_extracts.md` 13 blocker rows fold into RE-04 (sky/fog 3a/3b), RE-05 (dodge/smoke/fairy), RE-06 (turret projectiles), RE-08 (FOVBoost/replication) — **RE-CLOSED by topic** (pre-RE extract log superseded). Exact appendix row→ticket pairs are not machine-asserted (matrix honesty note retained); disposition is folded-by-topic, not line-proven. 91+0+13 = 104 ✓.

## §4b clusters (42 WEAK not in scope; UNMAPPED cluster summary rechecked)

- PR-08/LBL-08 test-tree/gate/doc cluster (71) — structural, RE has no test-tree lane: **confirmed above (slice A, all waiver)**.
- PR-09 rewrite-diff/claim cluster (25) — no RE lane owns diff-provenance: **confirmed (slice D: 21 waiver [W-DIFF/W-SHRAPNEL/W-DOCS], 1 GAP, 1 NEW in-slice [PR-09:194 GAP], plus PR-IDX:21 NEW)**.
- LBL-01 producer/gate residue (24+9): **22 GAP-closed, 9 waiver (test/doc), 2 NEW (png_rgba, prepare_mobile_project)**.
- LBL-02 UI residue (13): **12 GAP-closed, 1 NEW (wardrobe_ui)** + PR-02 bare rows 7 GAP / 1 waiver (PR-02:37 loc()-census gate tooling, `docs/audit_post_rewrite/02_ui_menus_hud.md:37`).
- LBL-04 shader-inventory (32): **11 GAP-closed (foyer/collision/audio/exposure/vo), 2 waiver (capture artifacts), 19 NEW rows (shader wholes + sky cloud/moon + landscape + level_niagara scalars + own_world_3d census)** — shader files outside the `.gd`+.py+.cs census (matrix §6); RE-04 adjudicates sky halo (04-7) + niagara plumbing (04-67..04-77), not the wholes' default constants.
- StateTree interpreter/model/trace (PR-06/LBL-06): **all GAP-closed** (live `_gap_closure.md` §(b) 15 tickets) — matrix WEAK note resolved upward to GAP.

## NEW tickets (prescribed format: `UNMAPPED-<stem>-<n> — path:start-end | VERDICT | Godot/code | UE5/input proof | Action`)

- `UNMAPPED-png_rgba-1` — `tools/png_rgba.py:86-175` | STILL_UNVERIFIED | signature/CRC/IHDR/unknown-critical fail-closed `:87-105,139-140`, 8-bit non-interlaced gate `:145-148`, types 0/2/4/6 `:149-175`, gamma/iCCP skipped `:121-135` | No UE5 dump carries a PNG-decoder spec; proof scope = consumer census + fixture behaviour | Census consumers; pin truncated-CRC path (`:102`) + gamma-skip vs one known PNG fixture before any VERIFIED claim. (Rows: LBL-01:59)
- `UNMAPPED-prepare_mobile_project-1` — `tools/prepare_mobile_project.py:35-44` | STILL_UNVERIFIED | `USED_LEVEL_ROOTS` hardcode consumed by `used_level_files()` rglob `:61-68`; paired `tools/prebake_texture_cap.py` unticketed | No UE5 dump for Android export glue; proof = generated-levels census + mission/menu consumers | Enumerate generated roots vs hardcode; disposition `prebake_texture_cap.py` same ticket; label skip-token list (`:47-54`) port plumbing or source it. (Rows: LBL-01:68)
- `UNMAPPED-thief_character-1` — `game/src/player/thief_character.gd:2376-2385` | STILL_UNVERIFIED | FOVBoost `5.0*pow(t,1.5)`, VelocityMin 350 (`docs/audit_post_rewrite/05_player_gadgets.md:52` states no dump in-tree) | `extracted/json/**/UOSECameraModifier_VelocityFOV*` Amount/VelocityMin/VelocityMax + `tools/ue4ss/output/CXXHeaderDump/*VelocityFOV*` (audit states header empty; ABSENCE scope = those two trees) | Cite bytecode/native source for +5°/350/700/1.5/10.0 or downgrade to PORT_DECISION; reconcile OPEN #454/#421/#276/#420/#419 vs summary. (Rows: PR-05:52)
- `UNMAPPED-wardrobe_ui-1` — `game/src/ui/wardrobe_ui.gd:379-431` | STILL_UNVERIFIED | MarginContainer margins vs `extracted/json/UI/CharacterCustomization/BPUI_CharacterCustomization.json` (159); ~30 sub-slots uncertified, port tree preserves no authored slot/widget names (`docs/audit_line_by_line/02_ui_menus_hud.md:506`) | Dump `CanvasPanelSlot` Anchor/Offset/Padding per named slot (`CosmeticOverlay`, `LoadoutOverlay`, `Overlay_76`, picker SizeBoxes) vs port nodes `:381-384` | Give port nodes authored names or a pinned mapping table in test, then re-audit pads slot-by-slot; no GAP ticket covers `wardrobe_ui.gd`. (Rows: LBL-02:506)
- `UNMAPPED-tat_sky-1` — `game/src/core/tat_sky.gdshader:116-132,161-181` | STILL_UNVERIFIED | Cloud scatter `pow(dot,4)*1.4` + moon disc shading | UE5 counterpart: authored sky material (`C_Sky_Gradient`/`HorizonFalloff` per AGENTS.md settled contract) + KF057/KF058 horizon patches; RE 04-7 (`docs/re_validation/04_world_lighting.md:47`) covers halo/star constants only | Pin cloud/moon-disc constants vs authored sky dump + KF frames, or label port shader reconstruction. (Rows: LBL-04:62,63)
- `UNMAPPED-tat_landscape-1` — `game/src/core/tat_landscape.gdshader:167-175` | STILL_UNVERIFIED | Roughness/specular constants | UE5 landscape material dump (exact material path unrecovered this pass — ABSENCE: no RE/GAP ticket cites `tat_landscape`) | Locate authored landscape material dump; pin or label. (Rows: LBL-04:103)
- `UNMAPPED-own_world_3d-1` — `game/src/ui/ledger_ui.gd:438`,`game/src/ui/main_menu.gd:247`,`game/src/ui/mission_prep_ui.gd:494`,`game/src/ui/wardrobe_ui.gd:777,838` | STILL_UNVERIFIED | `own_world_3d=true` on HUD SubViewports (status_icon's is ticketed GAP-status_icon-2) | Godot contract has no UE5 UMG counterpart (UE5 HUD is same-world); proof = port-internal: isolation vs main-world leak per viewport | Verify each viewport needs isolation (AGENTS.md contract) or drop flag; ticket is the census, not a UE5 diff. (Rows: LBL-04:109)
- `UNMAPPED-tat_glass-1` — `game/src/core/tat_glass.gdshader` (whole) | STILL_UNVERIFIED | Whole-shader reconstruction | Authored glass material dump unrecovered (ABSENCE scope: 0 RE-04/GAP citations) | Pin constants vs authored material or label PORT_DECISION. (Rows: LBL-04:113)
- `UNMAPPED-tat_hdr_emissive-1` — `game/src/core/tat_hdr_emissive.gdshader` | STILL_UNVERIFIED | Whole-shader | ABSENCE scope as tat_glass-1 | as tat_glass-1. (Rows: LBL-04:114)
- `UNMAPPED-tat_beam-1` — `game/src/core/tat_beam.gdshader:158` | STILL_UNVERIFIED | Halo/beam constant at `:158` | Matrix §4b asserts RE adjudicates `tat_beam`, but grep `tat_beam` over `docs/re_validation/04_world_lighting.md` = 0 hits (verified this pass) — if adjudicated, cite is wiki-only; authored `MI_LightBeam` dump is the proof anchor | Pin `:158` vs `MI_LightBeam` dump or cite the RE ticket line; do not claim coverage by assertion. (Rows: LBL-04:115)
- `UNMAPPED-tat_lens_rain-1` — `game/src/core/tat_lens_rain.gdshader` (whole) | STILL_UNVERIFIED | Whole-shader | No UE5 lens-rain material expected (port camera effect) — ABSENCE scope: authored FPV rain/overlay dump search outstanding | Search dumps for lens-rain counterpart; else label INVENTED_IN_PORT effect. (Rows: LBL-04:117)
- `UNMAPPED-tat_storefront_decal-1` — `game/src/core/tat_storefront_decal.gdshader` + `game/src/core/level_loader.gd:1942-1960` | STILL_UNVERIFIED | Decal shader + loader slot `:1942-1960` | Authored decal material dump unrecovered | Pin vs dump or label. (Rows: LBL-04:118)
- `UNMAPPED-tat_alarm-1` — `game/src/core/tat_alarm.gdshader` | STILL_UNVERIFIED | Whole-shader | Authored alarm material dump unrecovered | Pin vs dump or label. (Rows: LBL-04:119)
- `UNMAPPED-tat_vine_lock-1` — `game/src/core/tat_vine_lock.gdshader` | STILL_UNVERIFIED | Whole-shader | `BP_OneWayBarrier` dump exists (`extracted/json/Gameplay/Interactables/Doors/BP_OneWayBarrier.json`, GAP-vine_lock-1) but shader visuals unticketed | Pin shader colours/cutout vs barrier materials or label. (Rows: LBL-04:120)
- `UNMAPPED-tat_ward-1` — `game/src/core/tat_ward.gdshader`,`game/src/core/tat_ward_shard.gdshader` | STILL_UNVERIFIED | Whole-shaders | Authored ward materials unrecovered; GAP-vine_lock-2 names `MI_DoorWard_OneSided` as anchor | Pin vs `MI_DoorWard_*` dumps or label. (Rows: LBL-04:121)
- `UNMAPPED-tat_escape_portal-1` — `game/src/core/tat_escape_portal.gdshader` | STILL_UNVERIFIED | Whole-shader | Authored escape-portal material unrecovered | Pin vs dump or label. (Rows: LBL-04:122)
- `UNMAPPED-level_niagara-1` — `game/src/core/level_niagara.gdshader` (whole) | INVENTED_LOGIC (hypothesis) | Billboard basis rewrite; `pulse_speed 2.4`/`pulse_amount 0.35`/`hdr_gain 2.0`/shimmer 0.82/0.18 defaults (`docs/audit_line_by_line/04_levels_lighting_weather.md:116`); per-instance scale/tint plumbing authored, global lift unlabelled | `extracted/json/**/*NS_*.json` Niagara scalar params + `game/data/generated/niagara_overrides.json` per-system scalars; ABSENCE scope for default pulse/hdr_gain 2.0 in authored scalars | Label pulse/hdr_gain PORT_DECISION or bind per-system authored scalars. (Rows: LBL-04:116)
- `UNMAPPED-tat_smoke-1` — `game/src/core/tat_smoke.gdshader` (whole) | STILL_UNVERIFIED | Alpha ceiling 0.95 KF042 (`docs/audit_line_by_line/04_levels_lighting_weather.md:123`) | `extracted/json/Art/**/*Smoke*.json` smoke material params | Keep labelled with KF042 cite or pin vs dump. (Rows: LBL-04:123)
- `UNMAPPED-tat_xray-1` — `game/src/core/tat_xray.gdshader` (whole) | STILL_UNVERIFIED | Fresnel 5.0/base 0.58/max_dist 25 HDR `(5,0,0)` | `extracted/json/Art/**/*Xray*.json` xray material params | Pin vs dump or label approximation. (Rows: LBL-04:123)
- `UNMAPPED-tat_npr-1` — `game/src/core/tat_npr.gdshader` (whole) | STILL_UNVERIFIED | MPC HSV 0.65/Depth 1.25/Hue 0.55 distances 12.5/35 m; `npr_enabled`/`snn_enabled` default false, enable path untraced (possible dead code) | MPC_NPR defaults (1250/3500 cm) + grep `npr_enabled` setters in `game/src/**` | Confirm enable path or delete shader branch. (Rows: LBL-04:123)
- `UNMAPPED-tat_emissive_cpd-1` — `game/src/core/tat_emissive_cpd.gdshader` | STILL_UNVERIFIED | Whole-shader | Authored emissive-CPD material unrecovered | Pin vs dump or label. (Rows: LBL-04:124)
- `UNMAPPED-device_geometry-1` — `game/src/devices/device_geometry.gd:23-27` | STILL_UNVERIFIED | Authored scale silently discarded (`[1,1,1]` invariant asserted in comment only) | `tools/parse_devices.py:2055-2056` emits `authored_scale`+`scale_non_unit`; no UE5 dump row cited in-file | Apply record scale or assert/warn when scale != 1. (Rows: PR-06:85, LBL-06:72)
- `UNMAPPED-junction-1` — `game/src/devices/junction.gd:49-51`,`game/src/devices/magnetic_lock.gd:51-52`,`game/src/devices/acoustic_portal.gd:53-54` | STUB_OR_NOOP | `tick()->pass` families registered in `device_layer` ACTION_FAMILIES (`device_layer.gd:53`), edges dead-end silently | `tools/parse_devices.py:189-190,1790-1792` declares `data_only`; census `:218-220` (junction 11/acoustic 285/magnetic 12); UE dumps exist (e.g. `extracted/json/Maps/ThievesDenTest/ThievesDenTest_P.json:711-716` `BP_TATAcousticPortal_C`) — behaviour absent in port | Warn once per family at spawn on no-op targets or deregister families until behaviour lands. (Rows: PR-06:91,316; PR-07:230; LBL-06:77; LBL-07:60)
- `UNMAPPED-lockable_door-1` — `game/tests/run_tests.gd:207,4044`,`game/tests/test_t10_gameplay.gd:22` | BROKEN (hypothesis) | HEAD suites preload deleted `lockable_door.gd` (whole-suite parse fail) | Proof is HEAD-tree absence: `docs/audit_post_rewrite/INDEX.md:20-21` (`18d721b8` deleted `game/src/interact/lockable_door.gd`); no UE5 asset owns preload paths | Repoint WT tests to `lockpick_table.gd`; add no-deleted-path grep gate. (Rows: PR-07:190)
- `UNMAPPED-rewrite_summary-1` — `docs/REWRITE_SUMMARY.md:3,246-256,283` | CLAIM_FALSE_AT_HEAD (hypothesis, P0-B) | Summary presents suite-96 fail-closed/bounded launches as landed | `docs/audit_post_rewrite/INDEX.md:21` (`git show HEAD:run_tests.gd` grep `_exec_bounded`=0; summary file absent at HEAD) — proof is HEAD absence, STILL_UNVERIFIED for any UE5 counterpart | Correct summary or land claimed work; keep #449-#456 open until merged evidence. (Rows: PR-IDX:21)
- `UNMAPPED-power_source-1` — `game/src/devices/power_source.gd:119-139` | STILL_UNVERIFIED | `take_damage`/`tick`: `DEFAULT_HEALTH=20.0` (`:15`) + auto-reset arming `:124-131`; in-file admission `:8-9` (cooked breakable not in runtime export), `_configTimeUntilAutoReset` 10/30 s claimed `:6-7` uncited | `BP_PowerSupply_Wall_C` dump properties are the recovery target | Pin health/auto-reset vs dump or label PORT_DECISION runtime-only values. (Rows: LBL-07:58)
- `UNMAPPED-vault_door-1` — footage S27/KF082 (no single production line in row) | STILL_UNVERIFIED | Locked vault door gating/prompt parity | `docs/reference/clip_20261203_steam_full/KEYFRAME_INDEX.md:174` KF082 20:05 "Requires Vault Key to Unlock"; anchors `game/src/devices/vault_door.gd:357`,`game/src/core/game_state.gd:158` `key_vault` | Verify prompt + key-gating/toast (KF096) on `vault_door.gd`/`has_stolen_key` path or close info-only with frame cites; never claim swing duration from KF082. (Rows: LBL-07:223)

NEW ticket count: B 2 tickets/2 rows + C 19 tickets/18 rows + D 6 tickets/11 rows = 27 tickets / 31 rows. (C row count 18 < ticket count 19 because LBL-04:123 carries 3 tickets on 1 row; D rows 11 > tickets 6 because junction/device_geometry tickets carry multiple rows.)

## Final counts (machine-checked)

- Rows dispositioned: 232/232, undispositioned 0 (independent census this pass: 232 unique §3c row IDs, per-set PR-01:9 PR-02:8 PR-03:1 PR-04:1 PR-05:1 PR-06:15 PR-07:4 PR-08:47 PR-09:25 PR-IDX:1 LBL-01:24 LBL-02:13 LBL-03:3 LBL-04:32 LBL-05:3 LBL-06:3 LBL-07:18 LBL-08:24).
- Slice sums: A 71 + B 33 + C 62 + D 66 = 232 ✓.
- Disposition sums: waiver = A71 + B9 + C8 + D44 = 132 · GAP-closed = B22 + C36 + D11 = 69 (incl. LBL-04:417 WAIVED-audio_capture under GAP-CLOSED; dual-cited GAP rows counted once by primary disposition) · NEW rows = B2 + C18 + D11 = 31 · 132+69+31 = 232 ✓. Slice-C interim lead waiver flips (PR-03:20, PR-04:77 → waiver; PR-05:52 → NEW thief_character; LBL-04:116 → NEW level_niagara) are reflected above via leaf C tallies.
- §3d: 104 appendix rows dispositioned (91 waiver-inventory + 13 RE-fold) outside the 232.

## Method / limits (honest)

- No producer, checker, gate, Godot, or `make` target was executed; dispositions rest on `grep`/`read` evidence quoted above. `_gap_closure.md` was rewritten concurrently during this pass (113→160 lines, ticket IDs stable, §(e) tickets now at `:114-131`); all GAP cites re-verified against the live file before writing.
- Slice C: lead wrote interim grep-verified completions, then leaf C returned (8/36/18) and this revision amended the file to leaf-C verdicts (PR-03:20/PR-04:77 waiver, PR-05:52 NEW thief_character, LBL-04:116 NEW level_niagara, LBL-02:506 wardrobe_ui anchor, LBL-04:123 triple split). Interim tallies (6/40/19) were superseded, not silently absorbed.
- Two slice-D GAP cites carry stale `_gap_closure.md` line numbers from leaf D's read (interpreter/trace lines 41-50,83); ticket IDs and file paths were re-verified live, line cites in slice D rows should be read as ticket-ID references.
- PR-03:20 F-08 and PR-04:77 F15 resolved by leaf C against `docs/audit_post_rewrite/` as audit-process/repo-state rows — waived, no identification ticket needed. PR-05:52 split: process half waived by the same logic, production FOVBoost half ticketed as `UNMAPPED-thief_character-1`.
