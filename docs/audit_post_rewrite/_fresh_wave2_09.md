# Fresh Wave-2 09 — adversarial verification of `_fresh_09_rewrite_diffs_tech_debt.md` (zero-trust, read-only)

- Verifier: fresh Depth-1 (this lane), HEAD `1c8dc3ca` on `rewrite`, base `db3ee7f2`. STRICT read-only: no edits, no make/Godot/CI runs; `gh` read-only only. This file is the sole write.
- Method: Depth-2 Leaf A (`ses_da1fa51c2ffekwc5jiJblYWhRG`, P0s/commits/ratchet) + Leaf B (`ses_da1fa51c4ffeFfNm6eCuqD3mk8`, issues/claims/fabricated) returned; lead re-derived every load-bearing anchor independently (`git show`/`diff`/`ls-files`/md5, live greps). Where leaf and lead agree, marked CONFIRMED; where the target overstates, PARTIAL/REFUTED below.
- Addendum (second Leaf-A return `ses_da1f98703ffeVHecK9xZSV5nry`, lead re-verified): (i) dead `pass` block at `thief_character.gd:1987-1990` is **pre-existing context** in the `1c8dc3ca` diff (present at `42e87f59`), not a new defect — row-11 CONFIRMED on the wrong-seat mechanism only; (ii) `.gitignore:64 docs/reports/logs/*` **broadened** the pre-existing `:47 final/` ignore, did not originate it (target row 9 already concedes); (iii) `measured_on=865c2cfe` (2026-12-08) is **not an ancestor of base `db3ee7f2`** (`git merge-base --is-ancestor` = false) — "predates base" is temporal, provenance is a parallel line; (iv) target's "113 tasks" and "subset `fails=4`" sub-clauses are **UNVERIFIED statically** (31 literal `add_task` + glob loops); (v) FINAL's local `--require-logs` exit-0 notes do not cure the CI break. None change any verdict below.
- Repo-relative paths only. Machine-local paths in the target/range are described generically, never quoted.

## Headline verdict

**The `_fresh_09` report is substantially accurate: CONFIRMED on all three P0 mechanisms, both last-commit verdicts, the claim table's FALSEs, and the sampled issue dispositions. NOT merge-ready stands.** Its defects are calibration, not fabrication: (1) door prompt/outcome-split (row 5b) overstates a narrower dead-fallback defect; (2) C11 "FALSE (floors)" contradicts its own row-2 correction; (3) "zero tracked log files" is over-broad (scoped `final/`=0 is true; 515 tracked elsewhere); (4) its `P0×3 / P1×15 / P2×32 / 50 rows` tally does not reconcile with its own 53 labelled rows (see §Counts); (5) p0b "race" is redundant-overwrite, not a live concurrent race. No fabricated anchors found in either leaf slice or lead re-derivation.

## P0 verification

### P0-1 CI `--require-logs` flip — CONFIRMED

- `git show 42e87f59`: `.github/workflows/sonar.yml` plain → `--require-logs` (HEAD `:97`); `Makefile` `gate-ratchet` plain → `--require-logs` (HEAD `Makefile:228-231`). Lead + Leaf A + Leaf B all re-derived.
- `git ls-files docs/reports/logs/final` = **0** files (pre- and post-flip); `.gitignore:64 docs/reports/logs/*` added by `1c8dc3ca` (`.gitignore:47` already ignored `final/`).
- Checker: `tools/check_gate_ratchet.py:1465 verify_logs = require_logs or … or has_logs`; `:1467-1475` fail missing-directory; `:1496-1501` fail missing-log per gate. Logless CI cannot pass. `STATIC_BINDINGS` at `:1031-1036` confirmed.
- Docs stale as charged: `docs/REWRITE_SUMMARY.md:319,358-360` and `docs/FINAL_FIX_SUMMARY.md:167,200,378-379` still describe the gap as open/unchanged. **CONFIRMED P0.**
- Calibration: headline "zero tracked log files" over-broad — `git ls-files docs/reports/logs` = **515** tracked files in other subdirs (Leaf B). Scoped `final/`=0 and the break mechanism are exact; wording should be scoped.

### P0-3 REWRITE issue-map vs FINAL B1/B2 — CONFIRMED

- `docs/REWRITE_SUMMARY.md:313-324` marks #449/#450/#451/#452/#453/#454/#456/#421 "Fixed" (Leaf A line-exact).
- `docs/FINAL_FIX_SUMMARY.md:79-111` B1/B2 at `42e87f59` admit the same areas red: banking 89/91, lock 94, traversal 116, 197; e2e T1-09, T1-11-E, T1-01/T2-03-B/T4-04, T3-03, T3-25 (`:368-372` blockers). FINAL's own issue table (`:161-174`) says "staged … FAILs remain".
- Live `gh`: #449 #450 #451 #452 #453 #454 #455 #456 #458 #445 #442 #437 #421 #428 #424 #415 #412 all OPEN (lead list + Leaf A per-issue). GitHub sides with FINAL. **CONFIRMED P0 (false claim).**

### Ratchet (target row 2, P2; claim C11) — CONFIRMED as corrected; C11 wording REFUTED

- md5 `tools/gate_ratchet.json`: `db3ee7f2=ee15312d…`, `73fceb0f=42e87f59=HEAD=1a3d886e…`. FINAL leg "no floor raised or lowered" **TRUE** for `73fceb0f→42e87f59→HEAD` (lead + Leaf A). Vs base, diff = 3 lines, only `gates.gate_manifest` 205/167/38→227/190/37; `compile.checked=361`, `run_tests.passes=444` unchanged. `measured_on=865c2cfe…` predates base — stale provenance stands.
- Target C11 verdict "FALSE (floors)" is therefore **overstated against its own row-2 correction** (Leaf A). Correct verdict: FALSE only vs-base on the manifest key; leg-claim TRUE. Target row 2 itself is CONFIRMED.

## Per-commit verdicts: `42e87f59`, `1c8dc3ca` (git show/diff spot-checks)

### `42e87f59` waves1-4 mega-fix (126 files) — MOSTLY HONEST verdict CONFIRMED-with-overclaim-caveats

| Target claim | Verdict | Evidence |
|---|---|---|
| 126-file stat; EXPECTED_GATES 72→73 (`run_final_gates.sh:197→198`, check `:1168`) | CONFIRMED | `git show` parent vs commit (lead+Leaf A) |
| CI/Makefile `--require-logs` flip | CONFIRMED | above, P0-1 |
| Parallel header usmap hide/restore nonexistent (row 7/37) | CONFIRMED | `build/qa/run_gates_parallel.sh:28-36` comment only; `grep usmap` = comment lines; serial hides `run_final_gates.sh:1098-1107` |
| p0b dry-run double-write `:210/:219` (row 35) | CONFIRMED-mechanism / PARTIAL-"race" | `:210` py task runs dry-run+validate itself; `:219` godot task re-runs dry-run to same `$OUT/dry-run/manifest.json`. Shards run in phases (`:338` py, `:344` godot 1) — redundant overwrite/no interlock, not a live concurrent race (Leaf A). Row 7's "same manifest with no interlock" is accurate; "race" framing in row 35 overstates |
| Tail lacks `e2e_errscan` + `gate_ratchet --require-logs` (`:205-207` only run_tests/e2e/e2e_a2) | CONFIRMED | header `:25-27` promises them; serial has `run_final_gates.sh:612-613,1164`. e2e marker `310\|311` without serial `e2e_310_unproven` conjunct (`run_final_gates.sh:591`) CONFIRMED |
| Commit message self-discloses `fails=5`/remainders | CONFIRMED | body: "remaining BLOCKERs (run_tests fails=5, e2e remainders)" — honest where summaries are stale |

### `1c8dc3ca` final-fix #2 (14 files, +248/−64) — MIXED verdict CONFIRMED, row-5b formulation corrected

Genuine (cited, code-checked; all GATE-UNVERIFIED — no rerun in range):
- 70.7 `run_tests.gd:9706` `w3_g20_state == 1` (was 2), DT cite `:9698-9705`, anchor `guard_ai.gd:2559-2561` — CONFIRMED (cite is comment-block start, code 8 lines later; minor drift only).
- Turret 3.0→1.98 s (`probe_turret_120_122.gd:184`, 06-95) and lamp→(0,0,0,0) (`probe_turret_tracking.gd:315`, 06-67; `security_turret.gd:94`) — CONFIRMED.
- T3-03 smoke-silence inversion (`e2e_tier3_pairwise.gd`, authored-silent cite ~`thief_character.gd:4372-4374`) — CONFIRMED (target cites 4375-77, ~2-line drift).
- 94 mesh swap `SM_VaultDoorA→SM_DoorInaccessibleA` (`run_tests.gd` w6 fixture) with null-loader bail untouched at `swinging_door.gd:475-477` — CONFIRMED papered/root-cause-untouched.

Papered:
- 116 cadence ≤18→≤23 baked as measured constant + D2 conjunct drop (`test_traversal_routes.gd:378`) — CONFIRMED (lead read diff directly; commit comment itself says "the cadence bound is the measured value").

New defects:
- **Dash wrong-seat (row 11) — CONFIRMED.** `_slot_for_tool` fallback for dash returns 2 unconditionally (`thief_character.gd:1811-1812`); equip block `:1980-1986` therefore always takes `_loadout_secondary_a = "dash"`, evicting the smoke_bomb seat (default `:533`); `else` Secondary-B branch unreachable, contradicting its own "empty Secondary-B" comment (`:1977-1979`); dead `pass` block `:1987-1990`. Comment says seat in empty B; code seats in A. Lead + Leaf A concur.
- **Door (row 5) — PARTIAL; target formulation REFUTED in part.** CONFIRMED parts: `_actor_has_incorrect_key` (`swinging_door.gd:692-695`) has **zero callers** repo-wide; `incorrect_key_message` never read by the door (only carried in `level_loader.gd:618` MARKER_LOCK_KEYS; "captured" is loose — loader carries it, door doesn't); units mismatch structural (`game_state.gd:953-955` exact-match vs class-name producer emit). REFUTED part: row 5(b) claims prompt (`:636,652`, "unconditional `_actor_has_key()`") may promise unlock while `interact():992` conjuncts `key_tag != ""`. Lead re-read: prompt `:652` carries the **same** `key_tag != "" and _actor_has_key()` conjunct, and the `key_locked` prompt branch (`:636-651`) mirrors the unconditional `key_locked` outcome branch (`:982-986`). Prompt and outcome **agree**. Real defect is narrower and still P1: the new `key_item_info` fallback (`:685`) is unreachable for pickable (non-`key_locked`) doors with empty `key_tag` in both paths — dead fallback despite the ":990-991 blind spot closed" comment. Severity P1 stands; mechanism in target row 5b does not.

## Claim table (C1–C16) — sampled re-verification

| Claim | Target verdict | Wave-2 verdict |
|---|---|---|
| C1 parsers fail-closed / caps | PARTIAL | PARTIAL stands — producer edits in range CONFIRMED (stats); census numbers not rerun (read-only) → UNVERIFIED-NOT-RUN |
| C2 weather/sky "Fixed" | PARTIAL ("Fixed" FALSE) | CONFIRMED — FINAL admits T1-01/T2-03-B/T4-04 FAIL remain |
| C3 loadout / FALLBACK deleted | PARTIAL | CONFIRMED — `FALLBACK_CONTRACTS` absent code (`ledger_ui.gd:28` comment only; `FALLBACK_CONTRACTS_XP` `progression.gd:32` unrelated); astral 5 reads / 0 writes in `game/src` (lead+Leaf B grep); suite-197 red admitted |
| C4 Den "Fixed" | PARTIAL | CONFIRMED-code (see #456 below); probe PASS GATE-UNVERIFIED |
| C5 StateTree/timer/eye/ward | PARTIAL | PARTIAL stands (decision documented; T3-25 fixture-side in `1c8dc3ca`) |
| C6 KF104 banking | PARTIAL | PARTIAL stands — suites 89/91 FAIL admitted in FINAL B1; `1c8dc3ca` does not rerun them |
| C7 st_port 59→92 | PARTIAL/FALSE(count) | CONFIRMED correction — live file count=100, sites=116, strings=100 (lead python read + Leaf B). REWRITE count FALSE |
| C8 lockpick extraction | CONFIRMED-code | CONFIRMED — `loot_container.gd:27`, `swinging_door.gd:25` preload `lockpick_table.gd` as `LockableDoorScript`; HEAD clean |
| C9 SKIP→FAIL, no skips | CONFIRMED-code | CONFIRMED-code — diff grep finds `.skip(`/`.only(`/`xit(` only in added markdown prose; `game/tests` strict grep clean (lead+Leaf B). PASS numbers GATE-UNVERIFIED |
| C10 Wave-5 probes | PARTIAL | PARTIAL stands — probe files exist in `983c06c6`; seating admitted open |
| C11 FINAL gate numbers | FALSE(floors)/UNVERIFIED(counts) | PARTIAL (wave-2): floors FALSE only vs-base manifest key (see Ratchet); counts `fails=32→7`, poststamp exit 0, 424 PASS lines exist verbatim in `FINAL_FIX_SUMMARY.md:23,34-46,226-238` but are scratch-logged (scratch dir cited `:238`, generically described), final bundle = 0 tracked files → UNVERIFIED-NOT-RUN. Target row 8/29 correct; C11 summary line overstates |
| C12 F1–F5 | PARTIAL | PARTIAL stands (code present; PASS verdicts not rerun) |
| C13 producer emits | CONFIRMED/PARTIAL | CONFIRMED producer / PARTIAL consumer (door capture dead per row-5 correction above) |
| C14 CI gap "unchanged" | FALSE | CONFIRMED FALSE (P0-1) |
| C15 breakpoint "untracked" | FALSE | CONFIRMED FALSE — 14 tracked files (`git ls-files` = 14, lead+Leaf B), enabled `game/project.godot:294`, ships `export_presets.cfg:8,10` all_resources; strict-unset autoload inject (`plugin.gd` else-branch) CONFIRMED |
| C16 369/370 scripts | UNVERIFIED+STALE | CONFIRMED stale — `git ls-files '*.gd'` = 430 at HEAD (lead+Leaf B) |

CODE-CONFIRMED tally in target (~50 incl. leaf rows): **verified in substance** — code/diff anchors check out at HEAD; every claim relying on a gate/probe PASS is necessarily UNVERIFIED-NOT-RUN in a read-only lane and the target labels them so. FALSEs (C7-count, C14, C15, REWRITE "Fixed" verbs) all re-derived live.

## Issue dispositions (live greps)

| Issue | Target | Wave-2 |
|---|---|---|
| #428 starts_on | FIXED-COMMITTED(code) | CONFIRMED-code — producer `parse_devices.py:259-264` fail-closed None+counted (never invented OFF), `:1191,1355`; consumer `security_turret.gd:10-13,144,278-296` else-OFF+warn. No committed generated data (`game/data/generated` ignored, 0 tracked) — WT caveat stands |
| #424 SearchCone | FIXED-COMMITTED(code) | CONFIRMED — `security_turret.gd:87,96-101,421,892,934` "NO volumetric SearchCone is built"; no `_cone =` construction (only null-guards). 5 `SearchCone` mentions are comments/guards |
| #456 Den deco/hub | FIXED-COMMITTED(code) | CONFIRMED-code — `thieves_den_hub.gd:5-31,54-65,68-96,121-196`; toggles `den_candelabra_area.gd:52-55`, `den_wall_light_area.gd:54-56`, `den_decoration_pedestal.gd:68`. Probe PASS GATE-UNVERIFIED (target scopes correctly); seating residual → #458 |
| #449/#450 fog/sky | PARTIAL | CONFIRMED PARTIAL — single-owner code present; FINAL admits e2e FAILs remain; REWRITE "Fixed" REFUTED |
| #454 loadout | PARTIAL | CONFIRMED PARTIAL (above; dash wrong-seat is the live regression) |
| #421 slithersap | PARTIAL | CONFIRMED PARTIAL — `slithersap_projectile.gd:1-130`, wired `thief_character.gd:20,4299-4328`; T1-11-E FAIL admitted |
| #451/#452/#453/#455 | PARTIAL/PARTIAL/PARTIAL/FALSE-doc | Stand as targeted — #455 FALSE-doc CONFIRMED (P0-1 flip); suites 89/91 red admitted |
| #445/#442/#437/#415/#412/#254 | PARTIAL/OPEN-ACCURATE/OPEN/PARTIAL/OPEN-ACCURATE/OPEN | Stand — all OPEN on GitHub (lead `gh` list); none closable on current evidence |

## Other target rows spot-checked

- Row 40 (`18d721b8` tree-not-load) CONFIRMED: at-commit `loot_container.gd:26`, `swinging_door.gd:25`, `mission_controller.gd:24` all `preload(lockable_door.gd)` after same-commit deletion; repoint lands `983c06c6`. HEAD clean.
- Row 41/43/44 (eb4 usmap-set, roster gate; 983 EXPECTED 72-vs-73) CONFIRMED at-commit via `git show` (Program.cs needsUsmap set lacks `audio` at eb4; `EXPECTED_GATES=72` at 983 vs checker 73) — all fixed by HEAD.
- Row 45 (gramophone tautology probe), 46/47 (bottle dead paths: queue_free+respawn, zero-setter `pickup_kind` reader — lead read `_throw_carried_bottle`/`_is_carried_bottle` directly) CONFIRMED-plausible; not exhaustively re-derived (leaf evidence accepted).
- Rows 19–22 (08 verdict inversion, recount arithmetic) — NOT independently re-derived this pass (Leaf A scope was rows 1–11/35–39 + commits). Marked UNVERIFIED here; no contradiction found in sampled headers.
- Row 50 machine-local path: CONFIRMED present — `docs/reports/sprint-wave3-plan-20261208.md` cites a video under the committer home Videos dir with "exists" claim. Hygiene defect stands (described generically here per instructions; literal not reproduced).

## Counts — target tally REFUTED as stated

Target claims "50 rows — P0×3, P1×15, P2×32" (line 138). Lead parse of the file: **53 labelled rows** (lead 1–18 + 6a/6b/6c + 19–50, minus unnumbered 34/38 severity-less rows counted as rows). Severity-field parse: P0-field rows = #1, #3, #40(at-commit) = 3 live-at-commit P0s ✓; P1-field ≈ 21 rows, P2-field ≈ 29 rows (rows 34/38 carry no severity field). The stated `P1×15/P2×32` does not reconcile under any obvious counting (including/excluding at-commit rows: at-commit P1s #41/#43/#44 move the count by 3, still ≠15). **Verdict: row/severity arithmetic in target line 138 is PARTIAL/REFUTED — recount before citing.** The `P0x3` headline (2 live P0s + 1 at-commit-resolved) is defensible only with that qualification, which line 138 does state.

## Fabricated sweep

No fabricated anchors found. All spot-cited lines exist at HEAD within ±2-line drift (Leaf A enumerated: sonar.yml:97, check_gate_ratchet.py:1465/1496-1501/1031-1036, REWRITE:309-326, FINAL:79-111/363-379, run_gates_parallel.sh:206/210/219, thief_character.gd:1812/1973-1991, swinging_door.gd:612-695/987-992, run_tests.gd:9698, guard_ai.gd:2559-2561, security_turret.gd:94, game_state.gd:953-955). TODO/FIXME/HACK in `game/src` = 0; astral never assigned true; 430 tracked `.gd`; 267 files / +44,810/−9,502; 16 commits; authorship placeholder on all 16, Signed-off-by on exactly 3 (`983c06c6`, `42e87f59`, `54f1e527`) — all re-derived live. Imprecisions are characterization/drift (rows 5b, 7-race, C11, counts, "zero tracked logs"), not invention.

## Closure

NOT merge-ready — concur with target. Unblock order stands, with two amendments from this verification: (a) door fix = make the `key_item_info` fallback reachable symmetrically in prompt+interact (or delete it) — not a prompt/outcome divergence hunt; (b) correct REWRITE issue map + FINAL #455 wording together with the P0-1 resolution (bundle-or-revert), and recount target's own severity tally. Gate numbers remain UNVERIFIED-NOT-RUN in every read-only lane; close issues only on green reruns at a committed SHA. This file is the sole write of this lane.
