# 09 — Rewrite diffs & technical debt (post-rewrite audit, FINAL)

**Scope:** (a) committed rewrite `db3ee7f2..HEAD` on branch `rewrite` @ `18d721b8`
(3 commits: `eb4d2b0f`, `8dffef08`, `18d721b8`); (b) working-tree diff vs HEAD +
staged subset + untracked; (c) `docs/REWRITE_SUMMARY.md` + `docs/FIDELITY_GAPS.md`
claims vs live diffs; (d) P0/P1 in `docs/audit_line_by_line/INDEX.md` + issues
#449–#456: fixed / partial / regressed / still open.

**Method / honesty:** ZERO-TRUST, read-only. No make/CI/QA/Godot was run by
any lane, so all runtime/test numbers quoted from `REWRITE_SUMMARY.md` remain
*unverified claims*, not measurements of this audit. Originally a deadline
compile; closed in §11 (Lead-direct claims/FIDELITY/INDEX/#449–#456
cross-check). The `18d721b8` leaf returned only a fragment; its core finding
was independently re-verified live by the lead (`git grep` at HEAD, below).
Sections 0–7 preserve the compile-time record; §§8–11 supersede their
UNVERIFIED/pending judgments. Survivors still marked UNVERIFIED in §11.5.

## 0. Live anchors (verified this session, verbatim)

```
$ git log --oneline db3ee7f2..HEAD
18d721b8 refactor: remove lockable_door script and related test; extract lock...
8dffef08 feat: implement bottle throwing mechanic and adjust loot collection ...
eb4d2b0f Add interactive light fixtures and pickpocket fairy mechanics
$ git diff db3ee7f2..HEAD --shortstat
 86 files changed, 4370 insertions(+), 4691 deletions(-)
eb4d2b0f: 69 files changed, 4468 insertions(+), 1633 deletions(-)
8dffef08:  3 files changed, 66 insertions(+), 5 deletions(-)
18d721b8: 20 files changed, 103 insertions(+), 3320 deletions(-)
$ git status --porcelain=v1  (counts)
A 1, M 66, MM 6, ?? 13        (porcelain entries; ?? collapses dirs)
$ git diff HEAD --stat | tail -1
 73 files changed, 7325 insertions(+), 1678 deletions(-)
$ git diff --cached --name-only | wc -l   → 50 staged files
$ git diff --name-only | wc -l            → 29 unstaged files
$ gh issue list …  → #449, #450, #451, #452, #453, #454, #455, #456 all OPEN
```

## 1. Claim-verification table — `docs/REWRITE_SUMMARY.md` P0/P1 claims

`REWRITE_SUMMARY.md` is itself **staged-only (`A`), not in HEAD**
(`git show HEAD:docs/REWRITE_SUMMARY.md` → NOT_IN_HEAD), and it names the wrong
branch (`feat/sprint-wave-3`, line 3, vs live `rewrite`). Verdicts:

| # | Claim (REWRITE_SUMMARY) | Verdict | Evidence |
|---|---|---|---|
| C1 | Parsers fail closed: usmap exit 2, `_load_dump()` counters, scan-by-type, `basis_repaired=35` (lines 14–17, 41–46) | UNVERIFIED | Leaf pending; no producer re-run permitted in this lane. `parse_tables.py` is unstaged-modified in WT (+139), so the committed state is not even the latest producer. |
| C2 | Tier-3 albedo dropped to `none`; caps ranked 241 / stem-direct 27 fail closed (lines 18–20, 46) | UNVERIFIED | Census quoted, not re-run; `parse_materials.py` WT-modified (+14/−?). |
| C3 | `extract_audio.synth()` deleted; 9 tags verified bank clips (line 49) | CONFIRMED (diff) | `git show eb4d2b0f -- tools/extract_audio.py`: `synth()`/`_sine()`/`_noise()`/`_write_wav()` block deleted (−177 lines), docstring rewritten to “no synthesized fallback SFX”. Runtime tag seating not re-verified (no Godot run). |
| C4 | Weather single owner; sky samples `C_Sky_Gradient`, no 650× lift/veil; fog authored (lines 59–75; #449/#450) | PARTIAL / UNVERIFIED | Files touched in `eb4d2b0f` (`weather_profile.gd` 432 lines changed, `tat_sky.gdshader`, `weather_visuals.gd`), consistent with a rewrite attempt, but per-hunk verdict pending leaf; #449/#450 still OPEN on GitHub. |
| C5 | Den hub extracted; deco exported; candelabra/wall-light toggles wired; lamp-off reachable (#456, lines 85–107) | PARTIAL / UNVERIFIED | `thieves_den_hub.gd` + new `den_candelabra_area.gd`/`den_wall_light_area.gd` added in `eb4d2b0f`, and further WT-modified; #456 still OPEN. |
| C6 | Authored loadout 1P+2S+Movement, Dash 0 stamina, no Moth; FOVBoost authored (#454, lines 111–147) | UNVERIFIED | `thief_character.gd` heavily changed in `eb4d2b0f` (+ further in `8dffef08` and WT `MM`); leaf pending; #454 OPEN. |
| C7 | StateTree shadow-only `PORT_DECISION`; timer single-owner; Evil Eye rotates; ward direct (#453, lines 152–161) | PARTIAL | Summary itself records rotate-to-target unimplemented (line 159); `guard_ai.gd` changed in `eb4d2b0f`, `coverage.gd` 6 lines. #453 OPEN; #442 (event bus) admitted OPEN (line 286). |
| C8 | Multi-slot containers; display-case bypass closed; cap-as-level refuted; payout KF104 / Original=gross-ever (#451/#452, lines 167–186) | UNVERIFIED | Leaf pending; `loot_container.gd`/`mission_controller.gd` are WT `MM`-adjacent (staged + unstaged edits), so HEAD alone does not carry the final claimed state. #451/#452 OPEN. |
| C9 | UI: dual map deleted, KBM glyphs cropped, settings title authored, 33 loc literals registered 59→92 (lines 195–217) | PARTIAL | `st_port.json` is `MM` in WT (staged + unstaged); “0 unrouted” is a quoted census, not re-run. |
| C10 | `lockable_door.gd` statics extracted to `lockpick_table.gd`; “Instance consumers repointed to `swinging_door.gd`” (lines 235–240) | **FALSE at HEAD** | See F-01/F-02: HEAD still preloads the deleted file in `loot_container.gd:26`, `swinging_door.gd:25`, `mission_controller.gd:24`. Repoint exists only in the staged WT subset. |
| C11 | Tests: SKIP→FAIL flips, timeout bounds, marker regexes, pin flips with evidence (lines 242–264) | PARTIAL | Many flips are in staged WT (`run_tests.gd` is `MM`, `t08_material_checks.gd`, `probe_lock_inventory.gd`, `probe_auto_exposure.gd`, `probe_p1_safe.gd`, `test_parity_only.gd` staged), i.e. not committed; HEAD `run_tests.gd:207,4044` still loads the deleted `lockable_door.gd`. Summary admits full gates “not verified here” (lines 33–35). |
| C12 | Purge list incl. `run_p0a_gates.sh`/`run_p0b_gates.sh` “superseded” (lines 226–233) | PARTIAL / UNVERIFIED | Deletions are real in `18d721b8` (−233/−507), but no HEAD evidence was checked that `run_final_gates.sh` covers their pins (WT leaf + its `M` edit to `run_final_gates.sh` pending). |
| C13 | Issue map: #449–#454, #456 “Fixed”, #455 “Fixed locally” (lines 275–289) | **FALSE as tracker disposition** | Live `gh issue list`: #449–#456 **all OPEN**. Code may be partially fixed, but no issue was closed/commented per this evidence. #455 summary itself admits the CI `--require-logs` gap remains (lines 283, 302–304) → PARTIAL at best. |
| C14 | Verification numbers: “scripts checked: 369/370, broken: 0”, gate manifests, probe PASS counts (lines 12–35) | UNVERIFIED | No Godot/make run permitted here; HEAD cannot compile as-is (F-01), so “broken: 0” cannot hold at HEAD. |

`docs/FIDELITY_GAPS.md`: staged-modified (`M`) in WT, **not committed**. Its
stale-vs-live disposition is owned by the pending claims leaf; this compile
only records that the committed HEAD copy predates the rewrite claims about it
(summary line 268: “README/FIDELITY_GAPS refs repointed” — those repoints are
staged WT, not HEAD).

## 2. Findings — committed rewrite `db3ee7f2..HEAD`

Format: `path:lines | TAG | Severity | Evidence | Fix`.

| Location | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `HEAD:game/src/interact/loot_container.gd:26`, `swinging_door.gd:25`, `mission_controller.gd:24` | REWRITE_REGRESSION | **P0** | `18d721b8` deletes `game/src/interact/lockable_door.gd` (368 lines) but HEAD still contains `const LockableDoorScript := preload("res://src/interact/lockable_door.gd")` (loot/swinging) and `const DoorScript := preload("res://src/interact/lockable_door.gd")` (`mission_controller.gd:24`). `git grep HEAD` verified. HEAD therefore fails to load these scripts. The repoint to `lockpick_table.gd` exists only staged in WT (`loot_container.gd:26`, `swinging_door.gd:25` WT). | Land the staged repoint (loot/swinging/mission_controller) **in the same commit** as the deletion, or revert the deletion until consumers are repointed; add a compile gate on the committed HEAD. |
| `HEAD:game/tests/run_tests.gd:207,4044`; `e2e_tier1_features.gd:1801`; `e2e_tier2_boundaries.gd:935,1282`; `e2e_tier3_pairwise.gd:372`; `test_batch2_b1_vault_goo_keys.gd:36`; `test_interact_devices_wave4.gd:17`; `test_jam_damage.gd:30` | REWRITE_REGRESSION | **P0** | All HEAD test files still `load()`/`preload` the deleted `lockable_door.gd`. WT staged fixes some (`run_tests.gd` MM, `test_t10_gameplay.gd` → `lockpick_table.gd`), proving the committed commit is incomplete. Depth-2 `18d721b8` leaf fragment concurs: “HEAD itself cannot compile its preloads.” | Commit the full staged repoint set together; until then HEAD is not a runnable baseline. |
| `docs/REWRITE_SUMMARY.md:235–240` | FALSE_CLAIM | **P0** | “They now live in `lockpick_table.gd`… Instance consumers repointed” — false at HEAD (above); true only of uncommitted WT. | Correct the summary to state the repoint is staged-not-committed, or commit it; never claim a fix from WT state. |
| `18d721b8` (whole commit: 20 files, +103/−3320) | HALF_FINISHED | **P1** | Deletes `lockable_door.gd`, `probe_t08_red.gd`, `run_p0a/p0b_gates.sh`, 10 handoff/prompt docs, `package-lock.json`, while its required consumer/test repoints and `build/qa/retired_tests.txt` cleanup remain staged WT. A deletion commit that does not compile standalone. | Split or amend: deletion + repoint + retired-list cleanup in one coherent, compiling commit. |
| `eb4d2b0f` (69 files, +4468/−1633) | HALF_FINISHED | P2 | Title proclaims light fixtures + fairy, but the commit also rewrites parsers (`parse_tables.py` 379, `parse_materials.py`, `parse_weather.py`), audio producer, `guard_ai.gd` (356), `mission_controller.gd` (259), `weather_profile.gd` (432) and 15+ test suites. One mega-commit defeats bisect/review. | Record as tech debt; future waves: one coherent commit per change (repo rule 8). |
| `eb4d2b0f` → `18d721b8` doc churn | DEAD_CODE | P2 | `eb4d2b0f` adds `docs/GOAL_SPRINT_WAVE3_20261208.md`, `PROMPT_SPRINT_WAVE3_20261208.md`, `reports/bughunt-evidence-…`, `sprint-wave3-plan-…`; `18d721b8` deletes the first two (−65/−202) in the same rewrite. Dead-on-arrival docs. | Do not commit ephemeral prompt/goal docs to the tree; keep sprint scaffolding out of history. |
| `18d721b8:build/qa/run_p0a_gates.sh`, `run_p0b_gates.sh` | OTHER (UNVERIFIED supersession) | P1 | 740 lines of gates deleted as “superseded; stale exact pins” (summary line 229). No HEAD-side proof in this compile that `run_final_gates.sh` subsumes them; its update is WT-staged. | Point to the superseding pins in `run_final_gates.sh` at HEAD, or restore the scripts until coverage is proven. |
| `8dffef08:game/src/interact/loot_item.gd` `prop_scale_kept_large` | DEAD_CODE (suspected, UNVERIFIED) | P2 | Diff shows `var prop_scale_kept_large: int = 0` incremented in `_fit_prop_scale` (`elif max_dim > 1.6: prop_scale_kept_large += 1`). No reader was seen in the diff; full-file confirmation pending `8dffef08` leaf. The never-downscale behaviour itself matches audit 07 #18 (CONFIRMED_FIX direction). | If unread, delete the counter or surface it in a diagnostic/audit counter; confirm via grep before closing. |
| `8dffef08:game/src/player/thief_character.gd` `_is_carried_bottle()` / `_throw_carried_bottle()` | OTHER (UNVERIFIED) | P2 | New logic: meta `pickup_kind == "throwable"` else `kind == 0` fallback; throw detaches, re-adds, `ThrownBottleScript.throw_from(...)`, `queue_free()`s the prop, emits `tool_used("bottle", charges)`. Direction matches audit 07 #19 (carried bottle was unthrowable). Edge cases (charges accounting, `_carried_prev_*` validity, `kind==0` brittleness) pending leaf. | Leaf to verify charge accounting and fallback-kind contract against `world_pickup` source; pin with a regression test. |
| `eb4d2b0f:tools/extract_audio.py` | CONFIRMED_FIX | P2 | `synth()` sine/noise fallbacks deleted (−177); matches C3. | None; verify stale WAV pruning in generated tree separately (gitignored, not auditable here). |

## 3. Findings — working tree vs HEAD (73 files) + staged + untracked

Live counts: **73 files** `git diff HEAD` (+7325/−1678); **50 staged**; **29
unstaged**; **6 `MM`** (both staged and unstaged): `game/data/expansion/st_port.json`,
`game/src/core/level_loader.gd`, `game/src/interact/swinging_door.gd`,
`game/src/player/thief_character.gd`, `game/tests/run_tests.gd`,
`game/tests/test_batch2_b1_vault_goo_keys.gd`. Untracked porcelain `??` = 13
entries expanding to 27 files (`docs/audit_post_rewrite/_scope.md`, 15 files
under `game/addons/breakpoint_mcp/`, 10 `probe_*.gd`, `tools/test_build_port_copy_table.py`).

| Location | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `game/project.godot:29,41` (WT unstaged) + `game/addons/breakpoint_mcp/` (untracked) | HYGIENE / AI_LEFTOVER | **P1** | Untracked third-party addon “Breakpoint MCP” v1.24.0 (author James Livingston, `plugin.cfg`) is wired in WT `project.godot`: autoload `BreakpointRuntimeBridge="*res://addons/breakpoint_mcp/runtime_bridge.gd"` and plugin enabled. Its own `bridge_secret.gd` header describes an MCP-driven editor/game bridge (scene CRUD, method calls, input injection, loopback 127.0.0.1:9081). If committed as-is, an AI-driving autoload ships in every export. Secret is minted to `res://.godot/breakpoint_mcp.secret` (gitignored by convention) — but the *autoload enablement* is the risk, not the secret file. | Do not commit. Either delete the addon + revert `project.godot` lines 29/41, or make a recorded PORT_DECISION with export-exclusion proof and a `.gitignore` entry (currently none: `grep breakpoint .gitignore` → empty). |
| 6 × `MM` files (above) | HALF_FINISHED | **P1** | Staged halves and unstaged halves of the same files will diverge if only the staged 50 are committed (e.g. `swinging_door.gd` repoint staged, further edits unstaged; `run_tests.gd` suite fixes split). | Commit per-file coherent units; stage the full file or none; re-verify HEAD compiles after each commit. |
| `game/tests/probe_wick2.gd`, `probe_wick_geom.gd`, `probe_wick_measure.gd`, `probe_mirror180.gd` | DUPLICATED_LOGIC / WT_JUNK | P2 | Four untracked probes iterate the same hypothesis (candelabra wick tips vs flame origins, fixture `Vector3(6.0089, 40.7135, 275.3125)` repeated verbatim) across `probe_candle_capture.gd`, `probe_compose_check.gd` too. Near-duplicate shrapnel from one investigation. | Collapse to one retained probe (or promote the surviving contract into a registered suite); delete the rest before any commit. |
| `game/tests/probe_loading_overlay_stuck.gd:1-…` (untracked) + `main_menu.gd`/`loading_screen.gd` (unstaged ` M`) | HALF_FINISHED | P1 | Probe pins a real root-cause: menu preload overlay added to tree ROOT is never freed by `change_scene_to_file` and nothing calls `finish_loading()` on it. The consumer fixes are unstaged; the probe is untracked. Committing either alone leaves the bug or an orphan probe. | Land fix + registered regression test together; delete the ad-hoc probe once promoted. |
| `game/tests/probe_shift_tap_hold.gd:1-…` (untracked) | HALF_FINISHED | P2 | Pins Shift double-bind (`sprint`+`dodge`) tap/hold contract — a genuine authored-vs-Godot input conflict. Same split-state risk as above. | Promote to a registered suite with the tap/hold fix in one commit. |
| `game/tests/probe_candle_capture.gd:7` | HYGIENE | P2 | Hard-coded `const OUT_DIR := "/tmp/opencode/candle_ab"` and GPU/Vulkan capture instructions in a tracked-tree probe path. | Keep probes out of `game/tests/` or parametrize output; never commit capture shrapnel. |
| `tools/test_build_port_copy_table.py:1-60` (untracked) | HYGIENE | P2 | Appears to be a real, well-formed regression test for `build_port_copy_table.py` `w3.` hand-entry preservation (not junk). Risk is the opposite: a real test stranded untracked, so the producer change (`tools/build_port_copy_table.py` WT-modified) ships without its guard. | Commit it with the producer change, wired into whatever runs `tools/test_*.py`. |
| `game/addons/breakpoint_mcp/LICENSE`, `README.md` (untracked) | HYGIENE | P2 | Vendored third-party code with no recorded provenance/licence decision in repo docs; `.godot/breakpoint_mcp.secret` convention relies on every contributor’s `.godot/` staying ignored. | Record vendor decision or remove; see P1 row above. |
| Staged set (50 files incl. `docs/REWRITE_SUMMARY.md` A, `AGENTS.md`, `docs/FIDELITY_GAPS.md`, `build/qa/run_final_gates.sh`, `build/qa/retired_tests.txt`) | OTHER | P2 | The staged subset is effectively “the rest of the rewrite” (repoints, doc rewrite, gate changes). HEAD + staged ≠ HEAD alone; reviewers reading only `db3ee7f2..HEAD` see a broken intermediate. | Land staged set as coherent follow-up commit(s) promptly, or revert HEAD’s deletion until then (F-01). |

No machine-local `/home/<user>/…` paths or secrets were observed in the
untracked files inspected this compile (probe outputs go to `/tmp/opencode/…`);
a full WT secret/path sweep is owned by the pending WT leaf.

## 4. Issues #449–#456 & INDEX P0/P1 disposition (deadline state)

Live GitHub (this session): **#449 OPEN, #450 OPEN, #451 OPEN, #452 OPEN,
#453 OPEN, #454 OPEN, #455 OPEN, #456 OPEN** — all `[P0/P1][audit]` titles
verbatim in `gh issue list` output. `REWRITE_SUMMARY.md:275-289` nevertheless
labels #449–#454/#456 “Fixed” and #455 “Fixed locally”.

| Issue | Summary claim | This audit |
|---|---|---|
| #449 fog/ambient dual writers (P0) | Fixed — single owner | PARTIAL/UNVERIFIED (C4); tracker OPEN |
| #450 sky 650× lift (P0) | Fixed — authored gradient | PARTIAL/UNVERIFIED (C4); tracker OPEN |
| #451 multi-slot/cap/smash | Fixed | UNVERIFIED (C8); tracker OPEN |
| #452 client timeout/stale flags | Fixed — host routing | UNVERIFIED (C8); tracker OPEN |
| #453 StateTree/timer/Evil Eye/ward | Fixed/decision | PARTIAL (C7; rotate-to-target admitted unimplemented); tracker OPEN |
| #454 loadout/stamina | Fixed | UNVERIFIED (C6); tracker OPEN |
| #455 gates | Fixed locally | PARTIAL by summary’s own admission (CI `--require-logs` gap, lines 283/302–304); tracker OPEN |
| #456 Den deco/toggles | Fixed | PARTIAL/UNVERIFIED (C5); tracker OPEN |
| #442 event bus | Open (admitted, line 286) | CONFIRMED OPEN — honest negative in summary |
| #445 PORT COPY debt | Reduced 94→registered 33 | PARTIAL (C9); numerics unverified |

INDEX P0/P1 → fix mapping is asserted wholesale by `REWRITE_SUMMARY.md`
(lines 5–8: “maps every audit P0/P1 finding…”). Per-item disposition beyond the
grouped rows above was UNVERIFIED at compile time; per-item disposition is
now §11.2, with C10/C13 affirmatively FALSE as written.

## 5. Counts

| Class | Count |
|---|---|
| Committed files `db3ee7f2..HEAD` | 86 changed (+4370/−4691) |
| WT vs HEAD | 73 files (+7325/−1678); 50 staged, 29 unstaged, 6 MM, 27 untracked files |
| Findings P0 | 3 (F: HEAD preload regression ×2 rows, FALSE_CLAIM C10) |
| Findings P1 | 7 (incomplete deletion commit, 18d7 supersession unverified, breakpoint_mcp, MM split, loading-overlay split, C13 false tracker claim, staged-rest-of-rewrite) |
| Findings P2 | 7 (mega-commit, doc churn, dead counter suspect, candle-probe duplication ×2, shift probe, tools test stranded, vendor licence) |
| Claims table | 14 rows: 1 CONFIRMED (diff-level), 2 FALSE, 4 PARTIAL, 7 UNVERIFIED |
| Issues #449–#456 | 8/8 OPEN live; 0 closed by rewrite evidence |

(Compile-time counts only — superseded by de-duplicated final counts in §11.5.)

## 6. Top remediation order

1. Make HEAD compile: commit the `lockpick_table.gd` repoint set (or revert `18d721b8`’s deletion).
2. Correct `REWRITE_SUMMARY.md` C10/C13 (FALSE rows) and commit the file from `rewrite`, not `feat/sprint-wave-3`.
3. Remove/decide `breakpoint_mcp` + `project.godot` autoload before any WT commit.
4. Collapse candle/wick probes; promote loading-overlay and shift-tap-hold contracts into registered suites with their fixes.
5. Reconcile #449–#456 tracker state only after gates run on a compiling HEAD.

## 7. Coverage (compile-time record; lanes closed in §§8–11)

**Inspected by lead this compile:** commit stats for all 3 commits; `8dffef08`
full diff; `eb4d2b0f:tools/extract_audio.py` diff; HEAD-wide `lockable_door`
grep; WT status/diff-stat counts; untracked probe headers (10), `tools/test_build_port_copy_table.py` head, `breakpoint_mcp/plugin.cfg` + `bridge_secret.gd` head; `REWRITE_SUMMARY.md` in full; INDEX/FIDELITY headings; live `gh issue list` for #449+.

**Depth-2 leaves dispatched at compile time (all since landed as §§8–11; the claims leaf never returned — Lead-direct in §11):**
- `eb4d2b0f` per-commit deep review (session `ses_da351d8e0ffedjAPtLoLfA4Eg4`)
- `8dffef08` per-commit deep review (session `ses_da351d8e2ffeAzBOAc2SPLjIYA`)
- `18d721b8` leaf — returned fragment only (“repoint and retired-list cleanup are staged but not in HEAD, so HEAD itself cannot compile its preloads”), corroborated by lead grep above (session `ses_da351d8e2ffdcQTiDvoMiH2s1T`)
- Working-tree 73-file deep review (session `ses_da351d8e0ffdxGtQ8qEkQ89FiU`)
- Claims/FIDELITY_GAPS/#449–#456 cross-check (session `ses_da351d8d1ffeExhe0CKpFuxctS`)

**NOT INSPECTED / not verified:** no Godot/make/CI runs (prohibited); per-hunk
verdicts for `eb4d2b0f` weather/loadout/payout hunks; INDEX P0/P1 item-by-item
disposition; full WT per-file hunks; generated-tree contents (gitignored).
Append leaf results as a follow-up pass; revise UNVERIFIED rows then.

## 8. Follow-up pass — Depth-2 leaf `8dffef08` (returned post-compile)

Leaf verdict for `8dffef08` (`feat: bottle throwing + loot tracking`, 3 files
+66/−5): **P0 0 · P1 5 · P2 7** (incl. 2 `CONFIRMED_FIX` rows). No secrets,
machine-local paths, test deletions, or `.skip/.only` in the diff. This
supersedes the UNVERIFIED rows for `_is_carried_bottle` / `prop_scale_kept_large`
in §2.

| Location | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `game/src/player/thief_character.gd:1589-1601` vs `:3790-3795` | REWRITE_REGRESSION | **P1** | `secondary_action` now throws a carried bottle, but unchanged `get_look_secondary_prompt()` still returns `[RMB] DROP` (also pinned `test_batch3_c3_carry_ping_ui.gd:217`). Player told DROP, press consumes/throws the bottle. | Branch prompt on `_is_carried_bottle()` → `Throw Bottle`; update batch3 pin. |
| `game/src/player/thief_character.gd:4246-4269` | REWRITE_REGRESSION | **P1** | Hand-thrown path spawns fresh `ThrownBottle` (`thrown_bottle.gd:17-20` loads `SM_BottleWineB/A.glb` scale 1.0) and `queue_free()`s the carried prop — visual pop + identity swap; old `drop_carried_prop()` threw the actual prop. | Launch detached prop itself (unfreeze+impulse) or record mesh-swap `PORT_DECISION` with parity evidence. |
| `game/src/player/thief_character.gd:4246-4269` | REWRITE_REGRESSION | **P1** | Restore-collision-then-reparent is moot: prop restored to `_carried_prev_parent/layer/mask` then freed same frame (deferred to end-of-frame); `_carried_prev_parent` never cleared (cf. `drop_carried_prop():4333` sets null) — one physics tick solid at camera origin, stale ref until next pickup. | `remove_child` + `queue_free()` directly; clear prev-fields after throw. |
| `game/src/player/thief_character.gd:4246-4269` vs `_throw_bottle():4169-4184` | CONTRACT_BREAK | **P1** | Carried variant has no `can_act()`, no `_fp_play_swing()`, no `cam==null` early-out — improvises `global_position+UP*1.3` when `cam==null` (`:4261-4264`); `_throw_bottle()` refuses in all those cases. | Add `can_act()` guard + swing; share origin/fwd computation with `_throw_bottle()`. |
| `game/src/player/thief_character.gd:1589-1601` + `game/tests/*` (absence) | TEST_WEAKENING | **P1** | No regression test: audit `07:196` requires pickup→throw→impact pin; `git grep _throw_carried_bottle 8dffef08 -- game/tests/` → NONE. Existing pins encode pre-fix bug (`test_interact_devices_wave4.gd:326-331` asserts `drop_carried_prop`; batch3 DROP pin) and still pass — a revert stays green. | Add pickup→secondary→assert (prop freed, bottle live, charges unchanged, prompt=Throw); update pins. |
| `game/tests/probe_contracts_runtime.gd:526-552,575-645` | TEST_WEAKENING | **P1** | `_stage_run` sets `gross_ever_collected` unconditionally, masking `build_payout` legacy fallback (`loot_inventory.gd:458-460` `original_src<=0 and not carried_tracking_active` — also staged `carried_tracking_active=true` at `:548`); `_snapshot_state/_restore_state` never save/restore `gross_ever_collected`, leaking fixture state (1750/1500) into later in-process suites. | Snapshot/restore `gross`; add control stage `gross=0`+tracking off asserting `loot_value` fallback. |
| `game/src/player/thief_character.gd:4235-4241` | HALF_FINISHED | P2 | Dead branch: `pickup_kind` meta never set anywhere in `game/src` at this commit (only readers here); live path is `world_pickup.gd:16 enum Kind{THROWABLE,…}` + `:64-67 setup()` int `kind`, no meta. Speculative AI-leftover API; a future meta could short-circuit wrongly. | Delete `has_meta` branch; use `WorldPickupScript.Kind.THROWABLE` not magic `0`, or emit meta in `setup()`. |
| `game/src/player/thief_character.gd:4268` (cf. `:4184`) | DUPLICATED_LOGIC | P2 | Verbatim `tool_used.emit("bottle", charges)` tail duplicated without decrement (correctly — prop IS the charge per `world_pickup.gd:160-162`); two throw paths (swing/guards/host) drifting apart. | Extract shared `_do_throw_bottle(origin,fwd,spend_charge)`. |
| `game/src/interact/loot_item.gd:11-12,277-278` | DEAD_CODE | P2 | `prop_scale_kept_large` written, never read (`git grep` → def+increment only); comment “counted below” (`:267`) is false. Confirms §2 suspicion. | Wire to audit/log/test or delete field+`elif`. |
| `game/src/player/thief_character.gd:4235-4269` | FALSE_CLAIM | P2 | Comments overclaim: “launch via ThrownBottle” — a *different* bottle is spawned, carried prop is freed; “same authored +1 rate” irrelevant (no grant in either fn). | Rewrite comments to state mesh-swap/deferred-free, or implement true-prop launch. |
| `game/src/player/thief_character.gd:4265` | HYGIENE | P2 | `throw_from(get_parent() if get_parent()!=null else self,…)` evaluates `get_parent()` twice, diverges from sibling `:4180-4183` named `host` local. | Mirror `host` local (folds into extraction above). |
| `game/src/interact/loot_item.gd:250-278` | CONFIRMED_FIX | P2 | `>1.6` downscale branch removed (`if max_dim<0.08` only grows tiny props) — matches audit `07:36` (throne/painting shrunk to 0.55 m). Tiny-growth targets (0.35/0.55/0.45) remain invented (audit 07) but now honestly labelled. | Behaviour correct; drop dead counter; cite `PORT_DECISION` for retained targets if kept. |
| `game/tests/probe_contracts_runtime.gd:549-552` | CONFIRMED_FIX | P2 | Fixture stages `gross_ever_collected = stashed+carried`, matching `loot_inventory.gd:454` / `game_state.gd:1124 add_loot += maxi(value,0)` and summary KF100→101 / 1750 pin (`:476-478`). Direction right (masking flaw is separate row above). | None. |

**Honest negatives from leaf:** no weather/loadout/payout/StateTree/parser
lines touched by `8dffef08` (nothing there to regress); charge accounting
correct (no decrement — no double-spend); no hygiene violations in diff.
**Not verified by leaf (no Godot run):** one-frame solid prop blocking a
physics query; DROP-prompt mismatch reachability in shipped bottle spawns.

At this pass `eb4d2b0f`, working-tree, and claims leaves were outstanding;
all closed in §§9–11.

## 9. Follow-up pass — Depth-2 leaf working tree (returned post-compile)

Leaf re-derived counts live and **confirms the brief exactly**: 73
tracked-modified (43 staged-only `M `, 1 staged `A `, 23 unstaged-only ` M`,
6 `MM`) + 13 untracked collapsed entries = **26 untracked files**;
`git diff HEAD` 73 files +7325/−1678; staged 50 files +1285/−368; unstaged
29 files +6201/−1471. `MM` set matches §3. Secret/generated scan clean: no
machine-local absolute paths, file-scheme URLs, API keys or passwords in diff or untracked;
no `extracted/`, `game/assets/ue/`, `game/data/generated/` paths;
`game/.godot/breakpoint_mcp.secret` exists on disk but is gitignored
(`.gitignore:10:game/.godot/`). **P0 3 · P1 5 · P2 ~8 clusters · CONFIRMED_FIX 4 clusters.**
This supersedes §3 rows for `project.godot`, `run_final_gates.sh`, probes,
`st_port.json`, and `tools/test_build_port_copy_table.py`.

| Location | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `build/qa/run_final_gates.sh:343,352,360,409,414,419,450,614,627,638,643,648,660,682,704,1061,1147` | CONTRACT_BREAK | **P0** | 17 gates converted literal `gate_marker` (`grep -Fq` at L289) → regex `"checks=[0-9]+ fails=0"`; proven live: `printf 'P1_SAFE PASS checks=99 fails=0\n' \| grep -Fq "checks=[0-9]+ fails=0"` FAILS, `grep -E` passes. Only 5/22 conversions correctly use `gate_marker_re`. Guaranteed 17-gate false-fail when staged set lands. | Switch other 17 sites to `gate_marker_re` (or revert to pinned literals). |
| `game/project.godot:1-41,281-292` (unstaged) | WT_JUNK / REWRITE_REGRESSION | **P0** | Verbatim visible-editor rewrite: header comment replaced, locale/fallback, `window/size/resizable`, `physics_ticks_per_second`, `rendering_method="forward_plus"` deleted, all `[input]` reflowed (+94/−95), **plus** `BreakpointRuntimeBridge` autoload (L29) and `enabled=…breakpoint_mcp/plugin.cfg` (L41). Repo AGENTS.md explicitly warns to revert these. | `git checkout HEAD -- game/project.godot`; re-apply only intentional keys. |
| `game/addons/breakpoint_mcp/` (14 files, 9,340 GDScript lines, 480K) | WT_JUNK / HYGIENE | **P0** | Third-party Breakpoint MCP v1.24.0 (James Livingston, MIT): loopback TCP 127.0.0.1:9080 editor+runtime CRUD/screenshots/input-injection. Not gitignored (`git check-ignore` → NOT IGNORED), not tracked at HEAD (only `tat2_review/`). No secret committed, no `/home/` paths. | Delete from tree (or `.gitignore` + local-dev-only doc); ship only with explicit PORT_DECISION. |
| 10 untracked `game/tests/probe_*.gd` | WT_JUNK / HYGIENE | **P1** | Live `python3 build/qa/gate_manifest.py` → `tracked=232 reachable=186 retired=36 orphans=10 FAIL` (exit 1); all 10 orphans (in neither run_tests/E2E/gates/retired list). 4 are real pins (`probe_candle_subuv`, `probe_den_align`, `probe_loading_overlay_stuck`, `probe_shift_tap_hold`, each `PROBE_*_SUMMARY`+`quit(1 if fails)`); 6 print-only shrapnel (`probe_candle_capture` writes PNGs to `/tmp/opencode/candle_ab`, `probe_compose_check`, `probe_mirror180`, `probe_wick2`, `probe_wick_geom`, `probe_wick_measure`). | Register the 4 pins; delete the 6 print-only probes. Committing as-is breaks the first final gate. |
| `game/tests/run_tests.gd` (MM; unstaged +5,671 of 5,724-line HEAD diff) | HALF_FINISHED | **P1** | ~1,190/4,828 added lines are pure gdformat reflow (same churn in `niagara_library/sprite_masks/sprite_tokens/hud/thieves_den_hub/den_*_area/main_menu/e2e_helpers/probe_niagara`); substance = `_exec_bounded`, suite-96 fail-closed, suite 6/46 `lockable_door→swinging_door` rewrites. Real pins buried in unreviewable blob. | Split: semantic pins commit vs formatter commit (or revert formatter hunks). |
| `game/data/expansion/st_port.json` (MM; staged 92, WT 90 keys) | HALF_FINISHED | **P1** | WT drops staged keys `w3.ledger_ui.insufficient_funds_have_s_need_s`, `w3.settings_ui.press_any_key_esc_cancel`; unstaged diff mostly hud.gd site-line renumbering (+2 dropped, 92→90). Staged blob ships stale line refs. | Regenerate via `build_port_copy_table.py` at final HEAD, restage; resolve 2 dropped keys. |
| `docs/reports/w5e-guard-state-tree.md:276-295` (unstaged) | FALSE_CLAIM | **P1** | Claims `_search_goal→11 (was 9)`, `focus\|voice\|vo_→7 (was 6)`, `knowledge→1 (was 0)`. Live: HEAD and WT `guard_ai.gd` **both** return 11/7/1 (file not in WT diff) — presents pre-existing HEAD state as new findings. | Revert file or re-derive “was” from original commit. |
| `docs/REWRITE_SUMMARY.md:29` (staged) | FALSE_CLAIM | P2 | “`tracked=222 … orphans=0 PASS`” vs live WT `tracked=232 orphans=10 FAIL` (the 10 probes). Figure predates them; false on final tree. | Update after probe disposition or mark “pre-probe count”. |
| `tools/audit_baseline.json` (unstaged, 212 lines) | HYGIENE | P2 | ~86 newest_mtime-only churn lines + real updates (texture_refs 1529→1533, audio 5028→5019, gameplay 25→23, extractor SHAs); attestation `.jsonl` chain intact (prev_sha links, 2 new rows). | Regenerate once at freeze; commit alone. |
| `tools/test_build_port_copy_table.py` (untracked, 100 lines) | WT_JUNK (low) | P2 | Real test (hand-entry preservation/dedup/idempotence), `python3` run → **8 PASS, exit 0** (leaf ran read-only) — but wired nowhere (no Makefile/gates/CI ref). | Wire into Makefile/gates or it rots; do not delete. |
| `docs/audit_post_rewrite/_scope.md` (untracked) | WT_JUNK (low) | P2 | Orchestrator scope scaffolding dated 2026-12-09, not a repo artifact. | Delete or move under `docs/reports/` with commit. |
| `game/src/interact/swinging_door.gd:627` (unstaged MM hunk) | OTHER | P2 | `if pivot==null or _tweening:` → `if _tweening:` drops null-pivot guard in `interact()`; possibly intentional, but unstaged/untested and in different lane than staged lockpick swap in same file. | Confirm owner intent; keep MM hunks in one commit. Crash-regression risk if pivot null pre-`_ready`. |
| `game/tests/probe_niagara.gd` (unstaged) | TEST_WEAKENING-adjacent | P2 | Substance fine (adds `NS_Candelabras_Flame/_Out`, SubUV branch, re-pin `changed>=2`→candle density proof) but ~140 lines gdformat reflow bury it; widened `changed>=2 or candle…` needs split to review. | Formatter split (see run_tests row). |
| W5 candle cluster unstaged: `level_loader.gd:9034-9136`, `level_niagara.gdshader`, `niagara_library.gd`, `sprite_masks/tokens.gd`, `parse_tables.py:4254-4324`, `parse_materials/vfx.py` | HALF_FINISHED (coherent) | P2 | Internally consistent feature (wick_lift_y producer→loader→SubUV shader→luminance mask→DensityMap→opacity `TEX_PREFERENCE`) but **entirely unstaged** while its probe is untracked/unregistered; landing half ships dead shader uniforms, no gate. | Stage atomically with probe registered; verify GLB-picker bounds on second fixture. |
| `tools/parse_tables.py:48-110` (`_glb_wick_tips`) | OTHER | P2 | Bare `except Exception: tips=[]` swallows all GLB failures silently (no log); hardcodes y≥0.25 / 0.08 m tuned to one candelabra mesh. | Log once (path+error); note mesh-specific tuning. |
| ~15 files gdformat reflow mixed with substance | HYGIENE | P2 | `niagara_library.gd`(106), `sprite_masks.gd`(101), `sprite_tokens.gd`(61), hub/areas, `main_menu`, `e2e_helpers`(65), `lockpick_table` class_name swap — ~70% whitespace; semantics real (SubUV bind, luminance table, ratchet-regex fix). | Separate formatter commit. |
| `game/src/ui/hud.gd:3030,3039-3040` | CONTRACT_BREAK (latent) | P2 | `_map_panel = _map_draw` (Control-typed var holds canvas) + `_map_title_lbl/_map_foot_lbl` aliased via `.get()`; works today, type-lie/stringly alias breaks silently on rename (comment admits aliasing-for-tests). | Rename members properly or compile-time check; track as debt. |
| `tools/manifest_audit.py`, `tools/generated_key_contracts.json` | CONFIRMED_FIX | P2+ | Documented decreases (`devices/state_speeds` removal 25→23, 9 synth WAVs 5028→5019) with floor+rationale; contracts pruned consistently. | None — preserve (ship with baseline regen). |
| SKIP→FAIL family (`probe_auto_exposure`, `probe_lock_inventory`, `probe_p1_safe`, `t08_material_checks`, `test_parity_only`, suite-96) | CONFIRMED_FIX | — | Genuine strengthening, evidence-cited per site (opposite of silencing). `probe_p1_safe` keeps cosmetic `skips` counter. | Preserve. |

**Per-file disposition (leaf):** KEEP staged-coherent set incl. `.gitignore`
dedup, README/FIDELITY repoints, `retired_tests.txt` (2 un-retires — note:
paired with `run_final_gates.sh` REVIEW below), lockpick_table⇄consumers
preload swaps + all test-pointer swaps, SKIP→FAIL probes, `probe_w1c_void`,
`probe_abilities_census_276`, dash-fixture suites. KEEP-unstaged-coherent:
SubUV shader/masks/tokens/library, loading-overlay watch
(`loading_screen.gd`+`main_menu.gd`), thief tap/hold+dodge gate, fairy/slithersap
renames, wardrobe `slither_sap`, ledger FALLBACK_CONTRACTS deletion, hud
teal/stash/gem/lockpick changes, glyph atlas regions, pedestal AABB lift,
`parse_materials/vfx`, `build_port_copy_table` preservation. REVIEW:
`run_final_gates.sh` (P0), `run_tests.gd` split, `st_port.json` regen,
`audit_baseline.json` regen, `REWRITE_SUMMARY.md` gate numbers, `AGENTS.md`
(land with refs), `probe_niagara.gd`, `swinging_door.gd` pivot hunk, manifest
ship-with-baseline. REVERT: `project.godot`, `w5e-guard-state-tree.md`.
DELETE: `breakpoint_mcp/` whole dir, 6 print-only probes, `_scope.md`;
REGISTER (don't delete): 4 pin-probes; WIRE (don't delete):
`tools/test_build_port_copy_table.py`.

**Leaf bottom line:** staged 50 largely commit-ready *except*
`run_final_gates.sh`; unstaged 29 hold two genuine features (W5 candle SubUV,
loading-overlay) + two must-reverts. “Do not `git add -A`: the breakpoint
addon + 6 shrapnel probes + editor-rewritten project.godot will ride along.”

**Revised counts (§5 addendum):** working-tree P0 +3 (gate markers,
`project.godot`, breakpoint addon), P1 +5 — superseding the §3 provisional
verdicts. §5 committed-side counts unchanged.

At this pass `eb4d2b0f` and claims leaves were outstanding; closed in §§10–11.

## 10. Follow-up pass — Depth-2 leaf `eb4d2b0f` (returned post-compile)

Leaf stat: 69 files, +4468/−1633, parent `db3ee7f2`. **P0 0 · P1 6 · P2 24**
(30 defect findings; positive confirmations separate, uncounted). All
runtime claims code-read only — NOT verified by execution. This supersedes
C1/C2/C4/C6/C7/C8 verdicts in §1 from UNVERIFIED → PARTIAL/CONFIRMED as below,
and §2 CONFIRMED/dead-counter context for the big commit.

**Claim verdicts for `eb4d2b0f`** (vs `REWRITE_SUMMARY.md` at HEAD/WT):
parsers fail-closed PARTIAL (code confirmed; `parse_weather` gradient helper
still silently `None`; census unverified) · weather/sky PARTIAL (650×/veil/
`fog_sky_affect=0` deletions confirmed; enabled-gradient path still invented
normalize + zenith mix, ignores falloff) · loadout PARTIAL (seats/Moth/
Dash-0 present; roster gate global not per-thief; Dash still slot-5 equipable)
· free-play/gross PARTIAL (banking confirmed; gross double-counts KO-drop
re-collects) · StateTree shadow-only **CONFIRMED** · Den hub PARTIAL
(hub/wall-light/desk-lamp confirmed; candelabra swap shared-system, cues
never played) · slithersap/fairy PARTIAL/FALSE (projectile real; fairy cannot
find a real guard's carried item) · payout/host/cap PARTIAL (dedupe/resets/
level=1 confirmed; swinging-door fail-open remains) · pin flips PARTIAL (most
cite evidence; 4 weakenings below).

| Location | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `game/src/player/pickpocket_fairy.gd:141-151` | HALF_FINISHED | **P1** | `_find_mark_inventory_item` scans only `mark.get_children()` for group `loot`, but `guard_ai.gd:3233` parents carried node under `visual_root` (grandchild, never found); `is_major_loot` meta never set on that node → always 1.0% minor roll (`:123-126`). Title feature cannot steal from a real guard. | Scan descendants / call `steal_carried_item()` on mark; derive major/minor from carried row; regression test on real guard fixture. |
| `game/src/interact/swinging_door.gd:222-225` | CONTRACT_BREAK | **P1** | `elif not can_pick: if key_tag!="": key_locked=true` — unpickable door without KeyTag silently stays open; fail-closed fix applied only to `loot_container.gd`. Summary “fails closed shut” false for doors; `test_batch2` still pins door open. | Mirror container branch (push_error + locked shut) or correct claim; flip pin with evidence. |
| `game/src/core/tat_sky.gdshader:150-163` | FALSE_CLAIM | **P1** | Enabled path: `col = h_scaled*curve_rgb/denom` (invented horizon renormalization) + `mix(col,z_scaled,smoothstep(0.55,1.0,up))` (invented 0.55) over hardcoded `mix(-0.788811,0.813163,gt)`; `horizon_falloff` consumed only in disabled fallback. Does not evaluate authored `C_Sky_Gradient` as claimed (#450). | Implement M_Sky evaluation as cited, or downgrade claim to “authored-shape approximation”; cite/remove magic zenith mix. |
| `game/src/core/game_state.gd:1124` | CONTRACT_BREAK | **P1** | `gross_ever_collected += maxi(value,0)` unconditional in `add_loot`; `drop_carried_loot_for_knockout` deliberately does not subtract → collect 2600 → KO drop → re-collect 2600 = gross 5200. Header (`:116-119`) states both definitions contradictorily; KF101 re-collect must not double-count Original. | Advance gross only for not-previously-counted entries; pin drop+recollect sequence. |
| `game/tests/probe_p1_beams.gd:560-567` | TEST_WEAKENING | **P1** | Exact bulb assertions (`SHADING_MODE_UNSHADED`, `Color(1.0,0.6892,0.2661)*2.0`) replaced with `bulb_mat!=null and bulb_mat!=null and bulb_db_bound==1` — duplicated null check, pass flag set by code under test; any material passes. | Assert bound material identity/params (`MI_LightBeam` from loader DB), not producer-set stats flag. |
| `docs/reports/sprint-wave3-plan-20261208.md:11` | HYGIENE | **P1** | Committed machine-local path (machine-local Videos path, see sprint-wave3-plan-20261208.md:11) — violates never-commit-machine-local-paths rule (repo hygiene gate). | Repo-relative/KF citation; scrub before merge. |
| `game/src/player/slithersap_projectile.gd:82-87` | HALF_FINISHED | P2 | Below `MIN_EXPLOSION_VELOCITY_M_S` (5.0) impacts set `_settled=true` and return — no detonation/TTL/`queue_free` (only `_detonate` frees, `:114`); slow throw leaks permanent sphere. | Settle lifetime/despawn for unfused path; count it. |
| `den_candelabra_area.gd:82-84,51` | HALF_FINISHED | P2 | Flame swap by shared system name toggles **both** fixtures (header admits seam `:17-22`); `last_sfx_cue="on"/"off"` never plays authored `Play_Prop_Interact_Candleabra_On/Off`; bind miss (<0.6 m) silent. | Per-instance culler; play cues; `push_warning` on bind miss. |
| `game/src/core/weather_visuals.gd:386-402` | OTHER | P2 | Gradient upload silently pads/truncates (`while _times.size()<6: append(1.0)`, values `0.0`); shader defaults (`tat_sky.gdshader:43-56`) hardcode one preset's keys. Malformed data ships invented keys, no warning. | Fail loudly (count+warning, gradient disabled) on !=6 keys/divergent times. |
| `game/src/core/weather_profile.gd:102,1134` | OTHER | P2 | `VOLUMETRIC_FOG_SKY_AFFECT_FLOOR := 0.15` still applied outdoors — residual sky-veil term beside “no veil” rewrite. | Cite authored source or set 0.0 with veil stack. |
| `game/src/core/weather_visuals.gd:126-151` | DEAD_CODE | P2 | `MIDNIGHT_CLEAR_HAZE_COLOR/ENERGY`, `SKY_VEIL_AMOUNT`, `OUTDOOR_HORIZON_HAZE` zero usages at `eb4d2b0f`; `horizon_haze_color()` computes tint while `horizon_haze_strength()` always 0.0. | Delete dead constants/helpers or wire with dated removal note. |
| `tools/parse_weather.py:187-193` | CONTRACT_BREAK | P2 | `_sky_gradient_keys()` returns `None` on missing/corrupt/non-list/empty channels — silent producer drop in the fail-closed-parsers commit (only uncounted payload-null signal). | Count/print + fail run (or explicit `gradient_missing` metric) like `parse_tables._load_dump`. |
| `tools/parse_tables.py:416,1299,1349` (+7 sites) | OTHER | P2 | 10 `except Exception` remain (was 20): JSON-loads now counted, but conversion helpers still silently default (euler→`[0,0,0]`, color→`0.0`, extent→`None`, RectLight→`0.0`). “14 silent excepts” covers only parse failures. | Count/warn remaining defaults or narrow claim. |
| `tools/extract_audio.py:18-19,296` | DEAD_CODE | P2 | Post-`synth()`-deletion leftovers: unused `import wave/math`; `verify_wav()` has no caller. | Remove unused imports + dead verifier. |
| `tools/parse_materials.py:557,1186-1193` | DEAD_CODE | P2 | `CATEGORY_FALLBACK_STEMS` kept with zero consumers (“kept as documentation”) — re-wireable dead data. | Delete; rationale lives in comment/history. |
| `game/src/player/thief_character.gd:181,613,623` | DEAD_CODE | P2 | Retired constants live: `SAP_ARM_DELAY_SEC`, `SLITHERSAP_AIM_DISTANCE` (“RETIRED (W2)”), `FAIRY_STEAL_RADIUS` (“retained: no UE source” — the invented radius fairy rewrite claims to retire), `_slot3_subtool`, no-op `_tick_astral` seam. | Delete retired constants; keep only seams with named live caller/test. |
| `game/src/player/thief_character.gd:1834-1854` | HALF_FINISHED | P2 | Dead empty branch `if tool_id==_loadout_primary or …: pass`; `is_tool_available()` true for any primary/secondary port tool for any thief — “per-character roster” comment overstates global category list; no wardrobe writer updates `_loadout_*` seats in this commit. | Implement per-thief roster (or relabel category gate); remove empty branch. |
| `game/src/player/thief_character.gd:4765-4770,2305-2320` | CONTRACT_BREAK | P2 | `_spend_stamina` does `absf(eval_curve(...))` with no sign check (sprint `:2313` has assert; summary claims fail-closed sign check mirrors sprint); sprint drain never sets `_stamina_regen_delay_s` (regen instant); Dodge comment “−5/s” vs flat 5.0 spend. | Sign guard; set regen delay on every spend incl. sprint; per-second Dodge or relabel. |
| `game/src/interact/loot_container.gd:306-313` | OTHER | P2 | Unpickable/no-KeyTag: `set_locked(true,1); key_locked=true` with `key_tag==""` → prompt “Requires {Key} to Unlock” with empty key name (`key_display_name_for_tag("")==""`); loot permanently sealed. | Distinct prompt/error surface for no-opener branch. |
| `game/src/interact/slip_puddle.gd:36,158-164` | DEAD_CODE | P2 | `_hit_ids` now write-never/read-never (replaced by `_inside`); NPC `knockdown_done` latches whole entry, no 2.0 s re-arm despite authored-interval comment. | Delete `_hit_ids`; re-arm on authored interval while inside. |
| `game/src/devices/turret_projectile.gd:306-317,255-263` | DUPLICATED_LOGIC | P2 | Both lifetime branches assign identical `_stuck=true`, both constants 2.0; stuck → `_physics_process` returns before motion, pawn-hit bolt hangs frozen mid-air 2 s. | Collapse assignment; attach/decay with victim or PORT_DECISION the freeze. |
| `game/src/devices/ward_zone.gd:111-114` | HYGIENE | P2 | Hardcoded English prompts (`"Activate Slow Ward"`, `"Deactivate Ward"`), uppercased in `get_interact_prompt` — no `UIStrings`/`loc()` routing, new invented-string ratchet debt. | Route via authored `WardActivate/Deactivate` rows. |
| `game/src/core/audio_manager.gd:21,2746,2723-2725,2939` | FALSE_CLAIM | P2 | Header cites nonexistent `_has_real_or_seated`; gramophone cites nonexistent `_gramophone_disc_spin`; `start_gramophone()` returns true for valid-but-stopped player without playing; `_resolve_tag` still maps `"moth"→"fairy"`. | Fix references/behaviour; delete moth alias with deleted thief. |
| `tools/manifest_audit.py:1005-1014` | TEST_WEAKENING | P2 | `_check_devices` weakened: exact `families==21`, `summed==total` deleted; only `total==2095` + `family_count!=0` — drift caught only if external baseline compare runs. | Pin `devices_families==14` + family sum in check itself. |
| `game/tests/test_batch2_b1_vault_goo_keys.gd` (census hunk) | TEST_WEAKENING | P2 | `devices.json` pins escape 25/stashes 57/secret_switches 12 deleted; replacement pins only goo 135/vault 12/junction 11. Secret-switches pin has no replacement. | Re-pin secret_switches (+escape/stash) vs `devices_runtime`. |
| `game/tests/probe_den_spawn.gd:255-263` | TEST_WEAKENING | P2 | S06 dropped from `near==ledger and prompt==LEDGER_PROMPT` to reachability + `(near==ledger or deco)`; prompt only in failure message, never asserted — ledger prompt contract unpinned. | Assert prompt when ledger is resolved interactable (or pin deco prompt). |
| `game/tests/e2e/e2e_tier4_scenarios.gd:429` | TEST_WEAKENING | P2 | `no_currency` flipped `currency==before` → `currency>before` — any wrong increase (double-bank/wrong amount) passes; name inverts meaning. | Assert exact `before+money_taken` (as `e2e_s2_loot` does in same commit). |
| `game/src/missions/mission_controller.gd:338-345` | OTHER | P2 | `_on_coop_run_request` gets only outcome string → client timeout/door-collapse both render TIME EXPIRED; comment admits reason dropped (host-side only). | Carry reason enum through protocol or name as residual (claimed fully routed). |
| `den_desk_lamp_area.gd:22-23,87-95` | DEAD_CODE | P2 | `_glass_bind_ok` written true both paths, `_glass_bind_miss` incremented — neither ever read; “counted, never silent” is write-only. | Surface counters (warning/stats) or delete. |
| `weather_profile/guard_ai/audio_manager/test_batch2…` whole diffs | HYGIENE | P2 | Mass formatter churn (rewraps, moved constants, `0x3FFFFFFF→0x3fffffff`) inflates semantic hunks (test_batch2: 839 lines, mostly `_check(` rewraps, identical assertions). | Separate mechanical formatting commit. |
| `eb4d2b0f` metadata | HYGIENE | P2 | Placeholder author `John Smith <you@example.com>`, no `Signed-off-by`, 5-bullet message names only den/fairy while diff rewrites parsers/weather/AI/payout/audio + 23 test files + 512 lines sprint docs. | Amend author/signoff; split or accurately describe in PR body. |

**Positive confirmations (leaf, uncounted):** `_apply_level_atmosphere` no
longer stomps fog/ambient; MIDNIGHT_CLEAR stomps deleted; bloom unified on
`BLOOM_TO_GLOW`; `_enter_alerted` owns `state_timer=6.0`, 4 clobber sites
gone; free-play banks `money_taken` (KF104) with dedupe + `start_contract`
resets; power-source reset armed before `broken`; `coverage._parity` fix;
Tier-3 bind deleted, caps dict present; corrupt-dump counter+`SystemExit`;
usmap exit 2 + `--read-script-data`; turret flicker/lifetimes; smoke silence +
`(2.5,2.5,2.0)`; swinging-door 90°/0.4 s relabel-only; cap-as-level→level 1
(containers); desk-lamp dual-material surface binding correct; gramophone
positional 30 s auto-off. **Clean areas:** no secrets, no TODO/FIXME/`.skip`
added; no HUD/ESC/NavigationLink files touched; no surface-binding regression;
save atomicity intact; `synth()` + 9 WAV preloads genuinely deleted.

## 11. FINAL — claims / FIDELITY_GAPS / INDEX / #449–#456 cross-check (Depth-1 Lead, direct)

The claims leaf never returned; per final closure directive the Lead performed
this cross-check directly (read/grep/`gh` read-only, 2026-12-09). **No lane
remains pending.** Verdicts below are code/summary/tracker reads on the live
working tree (which mixes committed HEAD + staged + unstaged — flagged where
the fix is not yet committed); no gates/Godot were run, so runtime behaviour
remains *not verified* even where code reads CONFIRMED.

### 11.1 Mechanical anchors first

```
$ gh issue view 449..456 → all 8 OPEN (titles = audit P0/P1 titles verbatim)
$ git ls-files 'build/qa/*.sh' | wc -l → 47   (INDEX closure said 49/49 at
  audit HEAD 4780b4c7; 18d721b8 deleted run_p0a_gates.sh + run_p0b_gates.sh
  → 49−2=47. Count reconciles; supersession coverage still UNVERIFIED, §9 P0.)
$ git diff HEAD -- docs/FIDELITY_GAPS.md → 2 insertions / 2 deletions ONLY
  (HANDOFF_NEXT_AGENT.md → REWRITE_SUMMARY.md ref repoints at :924,:1450)
$ python3 gates-ratchet read → measured_on=865c2cfe… (4 commits behind HEAD:
  db3ee7f2 squash + eb4d2b0f + 8dffef08 + 18d721b8); floors: compile.checked=361,
  run_tests.passes=444, gate_manifest tracked=205 reachable=167 retired=38
$ st_port.json (WT) → count=90 strings (summary claims 92; §9 MM drift −2)
```

### 11.2 INDEX prioritized fix order (INDEX:327-352) — disposition

| INDEX item | Verdict | Evidence (live code) |
|---|---|---|
| 1. P0 single fog/ambient writer (04) | **FIXED (code) / tracker OPEN** | `mission_controller.gd:1572-1605` `_apply_level_atmosphere` now logs fog/sky_light “recorded only (WeatherProfile owns…)” and applies only post-process/bloom; `weather_profile.gd:90,128` FOG_DENSITY_SCALE=0.03/AMBIENT 0.08 retained as sole owner; `fog_sky_affect` set from `FOG_SKY_AFFECT_FLOOR` (`:1103`, comment `:1098` UE fog never occludes dome). Residual: `VOLUMETRIC_FOG_SKY_AFFECT_FLOOR=0.15` outdoors (`:102,1134`, §10 P2) — veil claim overstated. |
| 2. P0 port the sky (04) | **PARTIAL** | 650× lift deleted (only comments remain: `weather_visuals.gd:117,364`, `weather_profile.gd:1100`); `SKY_VEIL_AMOUNT:=0.0` (`weather_visuals.gd:129`). But enabled-gradient path `tat_sky.gdshader:150-163` still does invented horizon renormalization `col=h_scaled*curve_rgb/denom` + `smoothstep(0.55,1.0,up)` zenith mix over hardcoded domain `mix(-0.788811,0.813163,gt)`; `horizon_falloff` used only in disabled fallback (`:165`). §10 P1 stands. |
| 3. P1 fail-closed parsers (01) | **PARTIAL** | `parse_tables` counters+`SystemExit`, `parse_materials` Tier-3 bind deleted/caps dict, `Program.cs` usmap exit 2 — code-confirmed (§10 positives). Against: `parse_weather.py:187-193` silent `None`, 10 remaining silent `except` defaults (§10 P2s); census numbers (241/27, basis_repaired=35) quoted, not re-run. |
| 4. P1 consumer slot reads (07) | **PARTIAL** | Multi-slot loop CONFIRMED `loot_container.gd:725-730` (`for si in range(slot_count)` + extras); DisplayCase smash bypass closed (`:509-527` locked/key_locked early-return, `authored_breakable` gate); cap-as-level→level 1 (`:325-326 clampi(mini(1,cap_lvl),0,6)`). Exceptions: `swinging_door.gd:222-225` fail-open (§10 P1), empty-key prompt `loot_container.gd:306-313` (§10 P2). |
| 5. P1 shipped AI = authored AI (06) | **PARTIAL (decision, not cutover)** | Hand FSM permanent `PORT_DECISION` header `guard_ai.gd:5`; shadow still `DEFAULT_MODE=MODE_OFF` (`shadow_runner.gd:48`) — by design; `coverage.gd:251-260` `_parity` now counts `bound-port-fallback` as unknown (fix CONFIRMED); timer clobber FIXED (`_enter_alerted:1543-1551` owns `state_timer=6.0` after `_set_state`); Evil Eye swivel rotates (`alarm_eye.gd:224 rotation.y=_base_yaw+_swivel_offset_rad()`) but rotate-to-target 1.0 s admitted unimplemented (`REWRITE_SUMMARY:159`, no `rotate_to` in eye); ward direct activation present (`ward_zone.gd:177 add_to_group("interactables")`, holds `:112-113`) with hardcoded-English P2 (§10). #442 event bus OPEN (summary `:286,301` honest). |
| 6. P1 authored loadout (05) | **PARTIAL** | `get_tool_slots()` authored seats `thief_character.gd:1973-1988` (1 Primary + 2 Secondary + dash seat); Moth/astral deleted as thief (comments `:5,790,4019`; residual `"moth"→"fairy"` audio alias `:2935` §10 P2); Dash spends 0 (no `_spend_stamina` on dash path; `_spend_stamina:4898-4903` dodge/blackjack only); FOVBoost CONFIRMED `:2383-2384` `5.0*pow(clamp01((vel-350)/350),1.5)`; stamina spend wired dodge/blackjack (`:4571,4584,4911`) BUT `absf()` with no sign check + flat-5 dodge (§10 P2). Roster gate is global-category not per-thief (`is_tool_available:1898-1904` returns true for any Primary/Secondary tool; per-thief differs only in `_loadout_primary` default `:790-795`); Dash still equipable secondary via `tool_5→equip_tool("dash")` (`:514,1605`), not a distinct MovementAbility seat. |
| 7. P1 Den toggles (03) | **PARTIAL** | Deco actors-loop export CONFIRMED `level_loader.gd:4842-4849` (and markers branch `:4919-4922` retained — see new row N3); desk-lamp parks `DenShadeFill`+parchment CONFIRMED `mission_controller.gd:6472-6483` (`visible=lamp_lit`); gramophone 30 s auto-off CONFIRMED `audio_manager.gd:2747,2778`; map restore via `active_map_id` (`mission_controller.gd:289-294`). Candelabra toggle shared-system both-fixtures + cues never played (§10 P2) — half-wired. |
| 8. P1 gates that can fail (08) | **PARTIAL, one leg REGRESSED in WT** | Suite-96 fail-closed CONFIRMED WT `run_tests.gd:10930` (“suite 96 returned no problem list (script error; fail closed)”); `_exec_bounded` `timeout 180` wraps 9 child launches (`:10347,11053,11117,11175,11223,11337,11416,11444,11476`; def `:17-20`, plus W2 site `:12096` also `timeout`); suite-135 now assertion-bearing CONFIRMED `probe_w1c_void.gd:78-86` (`_check` fog/ambient/sky/transmittance). BUT CI leg STILL OPEN: `.github/workflows/sonar.yml:97` and `Makefile:226` run `check_gate_ratchet.py` **without** `--require-logs` (only local `run_final_gates.sh:1163` passes it) — exactly summary’s admitted residual (`:302-304`). And staged WT `run_final_gates.sh` introduces 17 literal-marker breaks (§9 P0) — landing it would regress the local gate. |
| 9. P2 string/glyph hygiene (02) | **PARTIAL** | §9 KEEP: `input_glyphs.gd` KBM atlas regions, `ledger_ui` FALLBACK_CONTRACTS deletion, hud dual-map aliasing (latent type-lie §9 P2). `st_port.json` WT count=90 ≠ summary 92 (§9 MM drift, 2 keys dropped). Settings-title claim unre-verified this pass. |
| 10. P2 producer completeness (01/04) | **PARTIAL** | `parse_weather` claim (SecondFogData/HorizonFalloff/C_Sky_Gradient/`preset_source`) is summary-quoted only; §10 finds its gradient helper still silently drops (`parse_weather.py:187-193`). `parse_tables.py` WT-unstaged (+139, §3) — committed producer ≠ latest producer. |

### 11.2b Issues #449–#456 — element disposition (all still OPEN on GitHub)

| Issue | Elements | Verdict |
|---|---|---|
| #449 (P0 fog dual writers) | single writer; producer SecondFog note | **FIXED(code)/OPEN** — see INDEX-1; residual volumetric floor 0.15. |
| #450 (P0 sky 650×/veil) | sample authored curve+falloff; delete lift/veil | **PARTIAL/OPEN** — lift/veil deleted, enabled path still invented normalize+0.55 mix, falloff fallback-only (INDEX-2). |
| #451 (P1 slots/smash/cap) | slots[0]; lock→smash; cap-as-level (26/33 unpickable) | **PARTIAL/OPEN** — slots+smash+container-cap fixed; door fail-open + empty-key prompt remain (INDEX-4). |
| #452 (P1 client banking/flags/revive/capture) | host guard on timeout/collapse; `start_contract` resets; ally-revive producer; capture precedence | **PARTIAL/OPEN** — host routing CONFIRMED (`mission_controller.gd:6704-6705` escape, `:6867-6868` door-collapse→`"timeout"`, `:7338-7339` time-expired→`"timeout"` via `request_run_resolved`); resets CONFIRMED (`:1130-1132 _payout_applied/_respawn_pending/_dropped_cache`); ally-revive: only `player.call("revive")` caller is safe-room respawn (`:7139`), guard ally-revive logic exists (`guard_ai.gd:1513,2639,2676` comments/logic) — producer presence PARTIAL; capture/coop reason still collapsed to TIME EXPIRED copy (§10 P2, `mission_controller.gd:338-345`). |
| #453 (P1 StateTree/timer/eye/ward) | shadow-only+parity count; timer clobber; eye rotation; ward direct | **PARTIAL/OPEN** — decision+parity+timer+swivel+ward CONFIRMED; cutover not done (#442), rotate-to-target unimplemented (INDEX-5). |
| #454 (P1 loadout/stamina/FOV/slithersap/fairy) | 5-slot→authored; stamina GE dodge/blackjack, dash free; FOVBoost; projectile/fairy verbs | **PARTIAL/OPEN** — seats/FOV/dash-0 CONFIRMED; roster-gate global, dash-as-secondary, stamina sign/flat-dodge, fairy child-scan (§10 P1), slithersap slow-leak (§10 P2) remain (INDEX-6). |
| #455 (P1 gates) | suite-96 fail-open; unbounded launches; suite-135 vacuous; CI `--require-logs`; stale floors/markers | **PARTIAL/OPEN** — first three FIXED in WT code; CI leg STILL OPEN verbatim (`sonar.yml:97` no flag); floors stale-but-minimum (measured_on 865c2cfe, 4 commits back; floor values 205/361 vs summary-claimed live 222/369 — floors pass by `>=` design, summary numbers are not floors). WT `run_final_gates.sh` marker regression (§9 P0) would re-break local leg. |
| #456 (P1 Den) | deco markers-vs-actors; toggles unwired; lamp fill; gramophone/map restore | **PARTIAL/OPEN** — deco/lamp/gramophone/map CONFIRMED; candelabra shared-system + cues unplayed (INDEX-7). |

No issue #449–#456 was closed, commented, or relabelled by the rewrite
evidence: `REWRITE_SUMMARY:277-284` “Fixed” ≡ code-present-in-WT at best;
tracker disposition FALSE_CLAIM (C13, §1) stands.

### 11.3 `docs/FIDELITY_GAPS.md` claim-by-claim (vs live diffs)

- **Not a rewrite artifact:** HEAD already carries the “Sprint Wave-3 —
  bug-hunt P1 remediation (2026-12-08)” section (base `00c1e58b`,
  `feat/sprint-wave-3`) — a *prior* wave, predating `db3ee7f2`. Neither
  `eb4d2b0f`, `8dffef08`, nor `18d721b8` touches the file (absent from all
  three stats in §0). WT diff is exactly 2 ref repoints (`:924,:1450`
  HANDOFF→REWRITE_SUMMARY). Summary `:268` “README/FIDELITY_GAPS refs
  repointed” is therefore **WT-staged truth, not committed truth** — same
  class as C10.
- **Spot-claims hold in code (sampled, not exhaustive):** H1-1 `_is_carrying`
  gate-on-prop-only CONFIRMED semantically (`thief_character.gd:4433-4441`,
  GA_Dash carrying-tag cite); FIDELITY census = 96×RESOLVED / 13×OPEN
  mentions (historical ledger, not rewrite-scoped). Full 2,705-line
  claim-by-claim re-verification is **not** done here — marked UNVERIFIED
  beyond spot checks; do not cite this pass as covering it.
- **Ratchet cross-check:** summary’s live numbers (`compile 369/370`,
  `gate_manifest 222/186/36/0` at `:12-29`) match neither committed floors
  (`361`, `205/167/38` at measured_on `865c2cfe`) nor WT live manifest
  (`232/186/36/10 FAIL`, §9). Floors being lower is legitimate (`>=`
  semantics, ratchet note verbatim: “Floors, not exact counts”); presenting
  summary numbers as the gate state is not.

### 11.4 New findings from this cross-check

| Location | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `docs/FIDELITY_GAPS.md:1447` (WT) + `18d721b8` deletions | STALE_DOC | P2 | Still cites “run by `build/qa/run_p0a_gates.sh` (28 gates)” after `18d721b8` deleted that script; WT repoint fixed HANDOFF refs only. Dangling gate reference. | Repoint to `run_final_gates.sh` successor pins or annotate deleted; sweep FIDELITY for `run_p0a/run_p0b` refs. |
| `game/src/core/level_loader.gd:4842-4849` + `:4919-4922` | OTHER (UNVERIFIED) | P2 | Deco anchors appended in **both** actors branch and markers branch (`elif cls=="BP_TestDecoArea_Interactable_C"`). If an area appears in both record sets, `deco_positions` double-counts; hub dedup not verified this pass. | Confirm record sets disjoint or dedup by actor name/pos; pin count==4 in a test. |
| `.github/workflows/sonar.yml:97`, `Makefile:226` vs `tools/check_gate_ratchet.py:1273,1374` | STILL_OPEN (#455) | **P1** | CI+make invoke ratchet without `--require-logs`; checker itself warns logless mode skips evidence checks (`:1374`). Summary admits it (`:302-304`) but issue map still says “Fixed locally” (`:283`) — local leg also currently broken by §9 P0 markers. | Pass `--require-logs` in CI with committed/self-hosted logs, or rename CI step to ratchet-schema-only honestly. |
| `tools/gate_ratchet.json` (`measured_on=865c2cfe`, floors 205/361) vs `REWRITE_SUMMARY.md:12-29` (369/370, 222/186/36) | FALSE_CLAIM (presentation) | P2 | Summary presents session numbers as verification; committed floors were never re-raised for the rewrite (WT `audit_baseline` churn §9 P2, ratchet untouched by 3 commits). “0 broken” also impossible at HEAD (F-01 preload break). | Re-raise floors from a compiling HEAD gate run, or label summary numbers “session WT, pre-commit”. |

### 11.5 Final counts (de-duplicated headline; overlaps noted)

| Lane / source | P0 | P1 | P2 |
|---|--:|--:|--:|
| §2 committed prescreen (lead+18d7 fragment) | 3 rows = **2 root causes** (HEAD preload break incl. tests; FALSE_CLAIM C10) | 7 | 7 |
| §8 leaf `8dffef08` | 0 | 5 | 7 |
| §9 leaf working tree | 3 | 5 | ~8 clusters |
| §10 leaf `eb4d2b0f` | 0 | 6 | 24 |
| §11 Lead cross-check (new rows only) | 0 | 1 (#455 CI leg, also in §11.2b) | 3 |

De-duplicated P0 **root causes = 4**: (1) HEAD does not compile
(`lockable_door` deletion without committed repoint) — committed side;
(2) staged `run_final_gates.sh` 17 literal-marker breaks — WT side;
(3) WT `project.godot` editor rewrite — WT side (commit-blocker);
(4) WT `breakpoint_mcp` vendored bridge + autoload — WT side
(commit-blocker). §2’s third P0 row (FALSE_CLAIM C10) is the documentation
face of (1), counted once here. P1 total ≈ 6+5+5+1 = 17 lane-rows before
dedup (#455 CI leg appears in both leaf and Lead counts; sky/gross/door
P1s appear in §10 and §11.2 — counted once in substance). P2 ≈ 49 rows/
clusters. **UNVERIFIED survivors:** all runtime numbers (no Godot/make run
by any lane), census counts, full FIDELITY 2,705-line re-verification,
deco double-append (N2), `run_p0a/b` supersession coverage.
[§12 reconciliation below — late claims leaf landed after this closure.]

## 12. Reconciliation — late claims leaf (returned after §11 closure)

The dispatched claims/FIDELITY/INDEX/#449–#456 leaf
(`ses_da351d8d1ffeExhe0CKpFuxctS`) returned **after** §11 was written.
§11's Lead-direct cross-check stands as the operative verdict; this section
records the leaf's independent 62-row table, agrees/downgrades where the
leaf's code-presence standard is weaker than contract review, and adds its
new findings (Lead spot-verified: AUTO-floor, nested OS.execute, stale
comments).

**Leaf headline:** 62 claim rows — CONFIRMED(committed) 34, CONFIRMED_WT 9,
PARTIAL 8, FALSE 3 (C3 gate_manifest numbers, C47 st_port count, C52
AUTO-floor), UNVERIFIED 3, honest 2; INDEX: FIXED 5 / PARTIAL 4 /
PARTIAL_WT+STILL_OPEN 1; issues code-FIXED 5 / PARTIAL 3, GH OPEN 8/8.
**No REGRESSED code defect proven statically; runtime regressions
UNVERIFIED, not absent** (leaf ran no Godot either).

### Agree (leaf code evidence strengthens §11)

- Parser/weather/Den/loadout/payout code-presence CONFIRMED with precise
  refs the Lead adds: `Exporter.cs:52-54,212-214,460,1511` mounts;
  `Program.cs:86-98` exit 2; `parse_tables.py:265,4609` basis counter;
  generated `gloomy.json:213 second_fog`, `:51 horizon_falloff 0.848437`;
  allowlist 19→17 exact; `save_system.gd:1703-1722` banks free-play haul.
- WT-only Wave-3/4 confirmed as staged (`C43–C51,C55–C59` CONFIRMED_WT):
  dual-map aliases, touch hoist, glyph crops, settings title, suite-96
  else (`run_tests:10926-10930`), SKIP→FAIL texts — consistent with §9 KEEP
  and §11.2 INDEX-8 (fixes exist, uncommitted).
- Honest residuals confirmed (`C53` HUD monolith not split, `C62` final
  gates not run, disc spin admitted unimplemented).
- FIDELITY spots CONFIRMED not-regressed: #91 cap 193
  (`mobile_profile.gd:23`), H1-1 (`:4433-4442`), devices baseline
  2095/14/2376.

### Downgrade (leaf CONFIRMED → PARTIAL; contract evidence in §§8–10 governs)

| Leaf row | Leaf verdict | This audit (final) | Why |
|---|---|---|---|
| C14 sky (#450) | CONFIRMED (code) | **PARTIAL** | `tat_sky:150-163` invented normalize + `smoothstep(0.55,1.0)`; falloff fallback-only (§10 P1, §11 INDEX-2). Presence of `_sky_gradient()` ≠ authored M_Sky evaluation. |
| C22/C25 loadout+stamina (#454) | CONFIRMED | **PARTIAL** | Roster gate global not per-thief; Dash equipable secondary (`tool_5`, `:514`); stamina `absf` no sign check, flat-5 dodge (§10 P2, §11 INDEX-6). |
| C26 fairy | CONFIRMED | **PARTIAL/FALSE in practice** | Child-scan cannot find grandchild carried item (§10 P1) — mechanism present, target unreachable. |
| C37 containers (#451) | CONFIRMED | **PARTIAL** | Door fail-open (`swinging_door:222-225`) + empty-key prompt remain (§10 P1/P2). |
| C40 gross | CONFIRMED (code) | **PARTIAL** | KO-drop re-collect double-counts gross (`game_state:1124`, §10 P1). |
| C17–C19 Den (#456) | CONFIRMED | **PARTIAL** | Candelabra shared-system both-fixtures + cues never played (§10 P2); deco double-append UNVERIFIED (§11.4 N2). |
| P1-6/P1-7/P1-4 disposition | FIXED | **PARTIAL** | Same downgrades propagate. |

### Add (leaf FALSE/new findings; Lead spot-verified ✓)

| Location | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `docs/REWRITE_SUMMARY.md:215-217` vs `map_clues_overlay.gd:31,211-218` ✓ | FALSE_CLAIM | **P1** | Summary: AUTO claim “does not reproduce; no change needed”. Live: `FLOOR_TABS` (`:31`) + `loc("First Floor")…` key comparison (`:211-218`) — exactly INDEX:130-134. Audit claim stands; summary dismissal refuted. | State-id based AUTO incl. Old Manor; test both maps. |
| `game/tests/test_review_baker.gd:150`; `test_shaders_wave2.gd:182` ✓ | STILL_OPEN (#455 item 2) | P2 | Bare `OS.execute(OS.get_executable_path(),…)` — no timeout wrapper; `run_tests` bounded sites fixed, nested sites from #455 not. | Wrap `timeout 180` like `_exec_bounded`. |
| `game/src/interact/loot_inventory.gd:441-442` ✓ | STALE_DOC | P2 | Comment “`bank_payout` banks 0” vs `save_system.gd:1703-1722` banks haul (KF104). | Update comment citing KF104. |
| `game/src/core/audio_manager.gd:2745` | FALSE_CLAIM (minor) | P2 | Comment claims disc spins via `_gramophone_disc_spin`; summary `:103-104` admits unimplemented; no spin code located (§10 P2 concurs). | Implement or correct comment. |
| `docs/FIDELITY_GAPS.md:278` ✓ (SF-02 `lockable_door.gd:24-27`) | STALE_DOC | P2 | Cites file deleted in `18d721b8`; pairs with §11.4 dangling `run_p0a` ref (`:1447`). | Supersede SF-02/floor sections → `lockpick_table.gd` + ratchet. |
| `REWRITE_SUMMARY:205-206` (st_port 59→92) | FALSE_CLAIM (numeric) | P2 | WT count=90, HEAD=59 → +31 ≠ +33/92 (leaf + §9 MM drift agree). | Recount via `build_port_copy_table`; correct summary/file. |

Leaf agrees with §11 on: C10/C13-class false claims, §9 P0 markers
(leaf: `run_final_gates` regex texts CONFIRMED_WT — note leafs’ static
presence standard does not catch the literal-vs-regex runtime break proven
in §9; §9 P0 stands), CI `--require-logs` STILL_OPEN, ratchet staleness
(leaf C3 FALSE + §11.4), untracked-hygiene P2.

### Final counts (update §11.5)

Add leaf §12 rows: P1 +1 (AUTO-floor FALSE_CLAIM; NOT_COMMITTED/NUMERIC/
UNVERIFIED already counted in §11.4/§9), P2 +5. **No change to §11.5
de-duplicated P0 root causes (=4)**; P1 lane-rows 17→18 before dedup
(AUTO-floor new, not previously counted). UNVERIFIED survivors stand
(runtime numbers/censuses; deco dedup; p0a/b supersession) plus leaf
C28 interp-10.0 and C31 ivy-producer sub-items.

**Supersession note:** §11 remains operative; §12 downgrades leaf
CONFIRMED rows C14/C22/C25/C26/C37/C40/C17–19 and INDEX P1-4/P1-6/P1-7
to PARTIAL per §§8–10 contract evidence. No further lanes outstanding.

**Closure:** lanes `eb4d2b0f` §10, `8dffef08` §8, `18d721b8` fragment+§2
lead grep, working-tree §9, claims/FIDELITY/INDEX/#449–#456 §11 (Lead
direct). All scope items (a)–(d) dispositioned. Pending markers removed;
remaining UNVERIFIED items are listed above, not hidden.
