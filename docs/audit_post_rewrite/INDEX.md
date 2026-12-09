# Post-Rewrite Audit — INDEX (Wave 3 synthesis; Wave-2 Depth-0 verification complete, swarm files outstanding)

- **Repo:** `heretek-ai/tat-2`, branch `rewrite`, HEAD `18d721b8`, audit base `db3ee7f2` (`docs/audit_line_by_line/`).
- **Mode:** read-only audit. No game code/scenes/configs edited; no `make`/CI/QA/Godot run. Writes only under `docs/audit_post_rewrite/`.
- **Scope inventory:** `_scope.md` (218 lines; HEAD, 3 committed rewrite commits, worktree diff 73 files +7325/−1678, staged 50, untracked incl. `game/addons/breakpoint_mcp/`).
- **Wave-1 reports:** `01_ue5_parsers_tools.md` (105L), `02_ui_menus_hud.md` (94L), `03_den_hub.md` (111L), `04_levels_lighting_weather.md` (151L+lane merges pending), `05_player_gadgets.md` (48L), `06_turrets_evileyes_npcs.md` (118L), `07_interactables_loot.md` (95L), `08_tests_gates_build.md` (174L), `09_rewrite_diffs_tech_debt.md` (175L).
- **Wave-2 status:** COMPLETE on disk (244L parsers/gates: 01 PARTIAL — producer fixes committed in `eb4d2b0f` incl. `EXPECTED_FILE_DECREASES` plumbing staged-only; `Program.cs:92` audio gap CONFIRMED P1; suite-96 + 9/10 unbounded CONFIRMED-open at HEAD; ratchet zero-movement PARTIAL + string floors lowered pre-base; **p0a/p0b migration CONFIRMED complete** (27+1/39+1 enumerated, supersedes 08-UNVERIFIED and INDEX P2); staged 17-marker P0 CONFIRMED; `parse_vfx` “opcode” REFUTED, TEX_PREFERENCE direction proven by `sprite_tokens.gd:30`). No Wave-1 P0 REFUTED; corrections: 04-F8/F10, 05 fairy/moth, 06 turret scope, 01 Claim-1 scope, 08 p0a/p0b.
- **RE checks:** UE5 dumps spot-checked (`tools/ue4ss/output/CXXHeaderDump/`, `.usmap`, `/tmp/tat2_re_tools/` present; no Ghidra run needed — findings are GDScript/C# + dump greps).

## Headline verdict

**The rewrite is mostly NOT on the branch it claims to be on.** Committed HEAD (`18d721b8`) contains 3 feature commits and *zero* UI rewrite, while `docs/REWRITE_SUMMARY.md` (itself staged-only/unstaged, naming the wrong branch `feat/sprint-wave-3`) presents Wave-1/2/3 fixes as landed and issues #449–#456 as Fixed. Live `gh` shows **#449–#456 all OPEN**. The bulk of the claimed fixes exist only in a 73-file uncommitted working tree (50 staged, 29 unstaged). At committed HEAD the tree **does not load**: `18d721b8` deleted `lockable_door.gd` while 3 production + ≥6 test files still preload it.

Genuinely fixed at their original sites (disk/HEAD, per 04/06/03 verified-clean): single `BLOOM_TO_GLOW` scale, mission-path `fog_sky_affect=0`, `sky_radiance_scale=1.0` (no 650× lift), `C_Sky_Gradient` plumbing, StateTree shadow-only `PORT_DECISION`, turret/Evil-Eye sweep rotation, ward direct activation, Den lamp-off reachable, multi-slot loot `#451` containers, display-case bypass on containers, free-play haul banking (KF104).

## Confirmed P0 (deduplicated — one root cause, four reporters)

| # | Location | Tag | Evidence |
|---|---|---|---|
| P0-A | `game/src/missions/mission_controller.gd:24`, `game/src/interact/loot_container.gd:26`, `game/src/interact/swinging_door.gd:25` (+ 11 test files at HEAD: 3 direct, 5 via `LOCKABLE_SCRIPT`, 3 via e2e helpers) at HEAD `18d721b8` | REWRITE_REGRESSION / BROKEN | Orchestrator + Wave-2 (`_wave2_interact_rewrite`, `_wave2_den_world`) re-verified: `git show HEAD:` preloads `res://src/interact/lockable_door.gd` in all 3 production files; `git ls-tree HEAD` shows the file deleted by `18d721b8`. Fix (`lockpick_table.gd` repoint) exists only in staged worktree. Reported independently by 03 F-07, 07 P0, 08 Leaf-D, 09. |
| P0-B | `docs/REWRITE_SUMMARY.md:3,246-256,283` vs HEAD (`08` Leaf-D) | CLAIM_FALSE_AT_HEAD | Summary presents suite-96 fail-closed / 9 bounded launches / SKIP-flips / regex markers as landed; at HEAD none are (`git show HEAD:run_tests.gd \| grep -c _exec_bounded` = 0; summary file absent at HEAD). |
| P0-C | `build/qa/run_final_gates.sh` staged conversion (`08`) | BAD_TEST_OR_GATE | Staged ~15 `gate_marker` calls converted to regexes but fed to literal `grep -Fq` (`:280-292`) — every converted gate would fail. Staged-only; must fix before commit. |

Near-P0 false-claim P1s that gate any merge are listed under P1 below (tracker #449–456, UI Wave-3, tools Wave-1).

## Surviving P1 (prioritized; full rows in domain files)

### Merge blockers / false claims
1. **09 + 02 + 01 + 08:** `REWRITE_SUMMARY.md` marks #449–#454/#456 Fixed; all OPEN. UI committed diff `db3ee7f2..HEAD -- game/src/ui/` = **0 lines** (worktree 586). Tools Wave-1 fixes (`parse_tables.py` +139 etc.) worktree-only. Fix: commit-or-revert the worktree deliberately, correct the summary, keep issues open until merged evidence exists.
2. **01:** `tools/tat-extract/Program.cs:92` — `audio` omitted from fail-closed usmap list while `Exporter.Audio()` decodes; without usmap exits 0 empty. Directly contradicts summary `:43` claim.
3. **08:** Ratchet floors claimed 222/186/36; `tools/gate_ratchet.json` unchanged since base: 205/167/38. Den/T07 PASS counts unproven (only stale `probe_den_ui.log checks=15` present). Cap-as-level flips at HEAD lack KF109 cites at pin. `exp_haze_lum >= 0.0` stealth weakening in `run_tests.gd`.
4. **09:** Untracked `game/addons/breakpoint_mcp/` (MCP bridge autoload+plugin in WT `project.godot`) + 10 probe shrapnel files must not be committed as-is.

### World / weather (04)
5. `mission_controller.gd:1083-1096` fallback env = second invented fog/ambient/glow owner (0.38/0.008/0.65), unlabelled/uncounted (P1 F3).
6. `level_loader.gd:6131-6155` `check_collider_budget` predicate is log-only (caps ARE enforced at creation `_add_collider:5917-5947` per Wave-2 den_world — Wave-1 F10 headline REFUTED for loader path, PARTIAL for predicate/gate); lane-A upgrades: tier-3 header lie, fail-open DB loads, budget double-spend, invented saferoom slab.
7. `tat_sky.gdshader:150-163` — `HorizonFalloff` dead on shipped sky (curve-as-RGB unverified, P1 F8/F8b). Menu env `main_menu.gd:458-512` reintroduces 1.8× lift + `fog_sky_affect=0.5` (P1 F6). Glow still triple-written (P1 F5 upgraded). RectLight mapping lies (P1 F12). Niagara additive collapse + invented tables, #279 unaddressed (P1 F13, lane D pending).
8. `weather_profile.gd:102,1134` `VOLUMETRIC_FOG_SKY_AFFECT_FLOOR := 0.15` vs "0.0 everywhere" (P2 F1); veil plumbing dead-but-present (P2 F2); `FOG_DENSITY_SCALE 0.03` unauthored (P2 F14).

### Player / gadgets (05)
9. Moth identity survives "deleted" claim: `net_manager.gd:527,546-547`, `hud.gd:2059,2064`, `mobile_touch_ui.gd:554`, `audio_manager.gd:2935` (mechanic dead, identity live) — 05-03 P1.
10. Fairy provenance false/unverified: `pickpocket_fairy.gd:5,18-20` cites nonexistent `BP_PickpocketFairy_FollowActor` CDO (no header in CXXHeaderDump; 0 hits in generated tables); `FAIRY_FAIL_RADIUS_M=8.0` self-admitted invented (`thief_character.gd:182`); hold-to-acquire located in wrong file; `_toggleableByFairy` verb missing — 05-01/02, R01/R02 P1.
11. No per-character roster gate: `is_tool_available()` (`thief_character.gd:1902-1907`) is category-only despite comment (05-05 P1); Dash slot-5 emission vs DT_GearMetadata unverified (05-06); slithersap/fairy seat-3 conflation (R03); legacy `ability_cooldown` merge-gate still live (05-09).

### AI / devices (06)
12. Turret `starts_on` null→ON at `security_turret.gd:275,283` + `parse_devices.py:2484-2490` — #428 still live in code (Wave-2 `_wave2_player_ai`: scope PARTIAL, live blast radius 1/478 turrets; severity overstated in 06). **New P1 (06 Leaf-2):** `reaction_roles.gd:221-224` prune/recreate reopens the 1-chaser/5 s combat cap every ~6 s forever mid-fight (never expire while a claim exists); guard_alert cap-bypass upgraded to P1. Evil Eye sweep present (`alarm_eye.gd:224`; baseline "never rotates" stale); rotate-to-target (authored 1.0 s) still missing (P2, recorded). StateTree shadow-only confirmed (`guard_ai.gd:5-12`).

### Den (03)
13. Gramophone prompt stale after 30 s auto-off (F-01 P1); candelabra shared-system toggle flips both fixtures + silent partial toggle (F-04, L1-F03 P1); 4 pedestals share one `active_decoration` key (L1-F08 P1); silent invented gramophone placement fallback (L1-F12 P1); contract opener overwrites gazed map (L2-F01 P1); map-restore dead code — `reset_run()` clobbers `active_map_id` (L2-F02 P1, downgrades summary C9 to PARTIAL).

### Interactables / loot (07)
14. KF104 £1,000 reward still gated out for free play (`loot_inventory.gd:476-477`) (P1); **co-op client pause→Den abandon double-banks** — HUD settle (`hud.gd:6592-6611`) has zero NetManager routing, host record banks again under a different `loot_run_id` (07 Lane-4 F2, P1; latent `_on_extracted` bypass wrapper `mission_controller.gd:6874-6875` P2); keep-ratios producer-hard-coded unsourced (P1); goo-pipe puddles spawn with `light_probe=null` → inhibitor dead (`goo_pipe.gd:382`) (P1); unpickable doors without KeyTag stay open — containers fixed, doors not (`swinging_door.gd:215-219`) (P1). Verified-clean: #451 multi-slot, container bypass, cap-as-level (containers), #452 timeout routing, payout idempotency, KF104 haul banking.

### UI (02)
15. Ten `REWRITE_REGRESSION` P1s at HEAD (rows 1-10): glyph sheet returned whole (`input_glyphs.gd:392-398`), unreachable mobile stash branch (`hud.gd:4770`), absent `Settings.Header` masked by fallback (`settings_ui.gd:540`), legacy teal Tactical Map panel (`hud.gd:3007-3087`), lockpick one-hit strike (`hud.gd:6086-6093`), invented `FALLBACK_CONTRACTS` (`ledger_ui.gd:24-61`), `st_port.json` 59→90 not 92 with **9 real unrouted `loc()` literals remaining** (HEAD 41) — #445 open. Plus invented Host/Join/IP chrome (`contract_table_ui.gd:261-326`, P1 row 17) and loading-overlay leak (P1 row 19; corroborated by untracked `probe_loading_overlay_stuck.gd`).

## Verified-clean (do not regress)
- 04: no 650×/700 lift, no veil resurrection on mission path; `BLOOM_TO_GLOW` single scale; RectLight quad energy single variable; collider gate wired (predicate caps aside).
- 06: StateTree shadow-only + default-off; timer single-owner (`guard_ai.gd:1543-1551`); Evil Eye sweep; ward activation; flicker constants.
- 03: lamp-off reachable (lamp+shade+parchment park); deco roots authored (no floor snap in committed code); `ftue` removed from roster.
- 05: Dash 0 stamina; Vistara not a seat; zipwire-equipped ability gate; bottle authored (`BP_Throwable_Bottle1*.hpp`).
- 07: payout single-finisher idempotency; escape-gate core; client-timeout host routing.
- 08 (Leaf-D): KF104-cited £0 flips at HEAD; veil numeric pins; staged-logic correctness (once committed).

## UNVERIFIED — NEEDS UE5 DUMP (never guess)
- `parse_vfx.py:68` opacity-before-albedo slot preference; `FOG_DENSITY_SCALE`/volumetric sky-affect values; HorizonFalloff curve semantics; RectLight→Omni mapping; Dash duration/boost + noise radii (dash/wire/slithersap); fairy CDO values (450 cm/s, 20 s, 30°); Den KF004–017/022–033 visuals incl. KF020/KF021 filename-vs-content mismatch (03 L4 partial: KF020 still Zipwire, KF021 reads Pickpocket Fairy); `BP_ThievesDenLootDecoMgr` manager contract; nav agent-dimension fallback (01`).

## Remaining tech debt (theme roll-up)
- **Committed-vs-worktree split** is the master debt: every domain file. Any fix not staged+committed is not a fix.
- **Dead plumbing kept one knob from resurrection:** sky veil (`weather_visuals.gd`/`tat_sky.gdshader`), legacy `ability_cooldown`, astral gates, moth branches, `FALLBACK_CONTRACTS` (WT-deleted only).
- **Invented constants admitted in comments** without dump cites (fog floors/scales, fairy 8.0 m, keep-ratios, Den glow caps 0.32/0.10).
- **Gate theatre:** decorative collider caps, `push_error`-only "gating", ratchet floors never re-raised, staged regex-vs-`grep -Fq` bug.
- **Untracked shrapnel:** `breakpoint_mcp/`, 10 probes (4 near-duplicate candle/wick), stranded `tools/test_build_port_copy_table.py`.
- **Coverage:** FINAL — all Depth-2 lanes returned or lead-completed in every domain (`grep -c PENDING-LEAF` = 0 in all `0*.md`, verified at closure). Residual `UNVERIFIED — NEEDS UE5 DUMP` / KF-not-viewed items remain explicitly marked per row (runtime behaviour never executed: read-only brief). Final domain counts in table at end.

## Prioritized fix order
1. **Make HEAD load:** commit the staged `lockable_door.gd`→`lockpick_table.gd` repoint (3 prod + test files) or revert the deletion. *(P0-A)*
2. **Truth-in-summary:** correct `REWRITE_SUMMARY.md` branch/counts/tracker claims; decide commit-vs-revert for the 73-file worktree (incl. tools/UI/tests); exclude `breakpoint_mcp/` + probe shrapnel. Reopen/keep #449–#456 until merged evidence. *(P0-B, P1-1/4)*
3. Fix staged `gate_marker` regex/`grep -Fq` mismatch before committing gates. *(P0-C)*
4. `Program.cs:92` add `audio` to fail-closed list (+ test exit codes). *(01 P1)*
5. Turret `starts_on`: null/absent → variant-or-OFF, emit per-variant in `parse_devices.py`. *(06 P1, #428)*
6. Weather: kill/route `_apply_fallback_environment`; enforce collider partition caps + regression test; resolve HorizonFalloff + volumetric floor vs dump. *(04 P1s)*
7. Player: purge-or-shim `moth`; implement real roster gate; source-or-remove fairy constants/verbs. *(05 P1s)*
8. Den: per-instance candelabra culling; gramophone prompt resync; per-pedestal keys; fix map-restore ordering. *(03 P1s)*
9. Loot: KF104 reward gate; door KeyTag fail-closed; goo-pipe probe wiring. *(07 P1s)*
10. UI: register remaining 9 `loc()` literals + gate census; glyph-per-action; remove `FALLBACK_CONTRACTS`/Host-IP chrome at HEAD. *(02 P1s, #445)*
11. Re-run full gates only after 1–3 (none run in this audit).

## Domain file map (FINAL counts as written in domain files)
| File | Lines | P0 | P1 | P2/P3 | State |
|---|---|---|---|---|---|
| `01_ue5_parsers_tools.md` | 273 | 1 | 27 | 61 P2 | FINAL — all 6 lanes; P0 = port-copy scanner bypass (#445) |
| `02_ui_menus_hud.md` | 152 | 1 | 17 | 75 P2 | FINAL — rows 1–93 incl. Lane A; P0 = preload-overlay leak (row 19) |
| `03_den_hub.md` | 128 | 1 | 7+ | 9+ | FINAL — L4 closure; 42 findings |
| `04_levels_lighting_weather.md` | 236 | 1 | 36 | 22 P2 | FINAL — 59 rows machine-checked; P0 = F13 vfx; blockers F1/F3/F5/F8/F10/F14/F27 |
| `05_player_gadgets.md` | 108 | 0 | 16 | 28 P2, 4 P3 | CLOSED — 48 rows incl. correction pass 4 (R27–R31) |
| `06_turrets_evileyes_npcs.md` | 394 | 0 | 8 distinct | ~70 P2 | CLOSED — 3 scopes + Leaf-1 adjudicated |
| `07_interactables_loot.md` | 310 | 1 | ~16 | ~45 P2 | FINAL — ~62 unique (87 raw deduped) |
| `08_tests_gates_build.md` | 432 | 3 | 8 | 18 P2, 9 P3 | FINAL — all 5 leaves A–E; sign-off BLOCKED |
| `09_rewrite_diffs_tech_debt.md` | 534 | 4 roots | ~18 | ~49 P2 | FINAL — §8–§12 closures; INDEX FIXED 5/PARTIAL 5 reconciled |

*Counts are as-written in domain files (rows, not deduplicated across domains except P0-A and 09's root-cause dedupe). P0 roots are noted in the Confirmed P0 table + 09 §11.5. Wave-2 appends adjudicated in `_wave2_depth0_verification.md` + swarm files.*
