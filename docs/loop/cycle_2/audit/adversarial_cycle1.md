# Adversarial audit of CYCLE_1_STATE (Cycle 2 Phase A)

Verifier stance: read-only, hostile. HEAD `f25e4b39` (LOCAL branch `rewrite`).
No Godot run by this audit (full gates pid 364736 held the lock; run 6 started
13:49 and began overwriting `final-parallel` logs at 13:50 mid-audit — the
ratchet rerun below completed before that, bound to the 13:48:46 poststamp).

Overall: **FAIL** — claims 2 and 5 are refuted/stale at P1. Claims 1/3/4/6 hold.

## Claim 1 — each cited fix landed as described: HOLDS (with notes F4/F6)

All 13 cited commits exist; `git show --stat` + core diffs match subjects:

- `792d5423` prep scroll: `lc.offset_bottom = -maxf(...)` → `maxf(size.y - 12.0, 0.0)` (+75-line test). ✓
- `4886b3ce` grow: `MINIS_SELECT_GROW 1.15→1.5`, `TRANS_SINE→TRANS_LINEAR` (+142-line test). ✓
- `0171e878` turret starts_on: producer-only fix + `tools/test_turret_base_startson.py`; msg admits "Data regen NOT run" — claim "fix" is producer-side only until a normalize at merged HEAD. ✓-as-described, effect pending.
- `0e470361` M1/M2: headroom raycast + `COYOTE_SEC/JUMP_BUFFER_SEC 0.10` (+216-line test). ✓
- `4432528` 116-fix: buffer arms grounded/coyote/falling only; gravity elif restored. ✓ (plus #39 pin flip, see F6)
- `7577a55` dash: empty-secondary-only seat (prefer B) else refuse; carry-sprint cap via `effective_speed(base, sprinting)`. ✓
- `a5203064` F06-37/38/90: latch-after-read, `LEGACY_TAGS` gate, `_last_seen_pos` aim (+142-line test). F06-90 proof is a source-line diff, msg admits "behavioural probe degenerate". ✓-weak.
- `1ba53ff` payout: blank match_id reject + zero-settle clear (+251-line test). ✓
- `aba091e` sky funnel: DXIL `t/w` funnel replaces `h_scaled*curve/denom` + pow weights. ✓
- `af597b7` proven binds: 6 items, 4 src files + 203-line test. ✓ (spot: msg vs stat agree)
- `6c4805d` gameplay Majors: 8 fixes / 4 invalid, msg enumerates; 11 src files + 298-line triage test. ✓
- `084ec5b` breakpoint removal: tracked files 0 remain (`git ls-files` clean), `project.godot` plugin list pruned. `.uid` sidecars linger on disk (F9).
- `ec492eb` runner tails: tail chain `e2e_errscan→producer_tests→audit→gate_ratchet --evidence-dir $OUT` + setsid process-group watchdog. ✓
- `41433ed` errscan/baseline: jam→`lockpick_table` static migration ✓, baseline refresh ✓, **but also** errscan ceiling 8→16 + completion-regex loosening + ratchet e2e floor 311→310 (F4; floor restored by `a18907f`).

## Claim 2 — ratchet PASS at HEAD: STALE-EVIDENCE (checker passes; proof does not bind HEAD)

Rerun verbatim (pre-run-6 evidence snapshot):

```
$ python3 tools/check_gate_ratchet.py --require-logs --evidence-dir docs/reports/logs/final-parallel
...
PASS: gate_ratchet_poststamp.log carries real checker output bound to measured_on=21fba3a0bd99314ca6fb8a8301bb700f1bc79957 (433 lines, 422 PASS, exact bindings)
PASS: runner/binding self-check 73 gates, 67 ratchet bindings
GATE_RATCHET: PASS (baseline and committed evidence agree; Godot gates run locally)
EXIT:0
```

Why this is NOT proof at HEAD `f25e4b39`:

- `tools/gate_ratchet.json` `measured_on=21fba3a0…` ≠ HEAD. The checker validates *committed floors vs log files*; it reruns zero Godot gates.
- Log ages (STARTED stamps): compile/m2 12:59 (pre-`41433ed`+`a18907f` code), e2e 13:20 (pre-`21fba3a`), producer/audit 13:26–13:29, run_tests 13:33, errscan/ratchet 13:42, poststamp 13:48. Post-log code deltas are mostly floors/docs/test-integrity, so damage is limited — but no single HEAD tree ever ran the full 114-gate suite green. Run 5 was a 3-gate subset (`--only=run_tests,e2e_errscan,gate_ratchet`); Run 4 ended `fails=4`.
- STATE itself lists "Full parallel gates rerun at HEAD" as remaining debt #1 — the PASS headline overstates its own fine print. `a5d87f6` msg: floors "restamped at measured values" from these same mixed-age logs.

## Claim 3 — no test weakening: HOLDS mechanically, pin-flip ledger below

`git diff 32fd0e15..HEAD`: 42 commits, 191 files. Deleted files = breakpoint_mcp + `.mcp.json`/`opencode.json` only (the removal). Added `.skip(`/`.only(`/`xit(` in code: **0** (grep hits are markdown prose + `sys.exit` false positives).

Pin flips (verdict per hunk):

| Site | Change | Verdict |
|---|---|---|
| `probe_player_ai_wave5.gd` M12, `test_bughunt_m04` #363 (`d5719ca9`) | dash-equips → dash-REFUSED beside 2 occupied | Justified-by-decision (05-44/`7577a55`); strictness kept, refusal asserted |
| M15 (`4432528`), `test_bughunt_m03` #360 | prune-expires-downed → RETAINED until `release_body_event`; late witness `standby→investigator` | **Decision flip, not RE-proof** (F6): supersedes 06-08 expiry on CR457#39 adjudication |
| `probe_turret_tracking.gd` legs 5–6 (`9fe2267d`) | 30° sidestep/`shots==shots1` → 12°/`shots==shots1+1` | Fixture-bug fix, strictly stronger expectation ✓ |
| e2e grow band (`4355f3ea`) | `<=1.16`/`<=1.15x` → `<=1.51`/`<=1.5x` | Justified-by-RE (`4886b3ce` Timeline peak) ✓ |
| T2-16-C (`4355f3ea`) | `find("Elway")>=0` → `== "In the Eye of the Beholder"` | Justified-by-bind (09b), stronger ✓ |
| T2-03-B (`cbcc05ba`) | fixture intensity `15.0→0.1`, `authored_e>0.1`→`>=0.01` | Justified: authored 0.1 cited (`BeautifulCorner_Startscreen_Lighting.json`); equality at 1e-5 kept ✓ |
| errscan ceiling (`41433ed`+`21fba3a`) | run_tests ceiling `8→16`, +8 allowlist lines (RID/teardown leaks) | **Loosening** (F4): measured-undocumented classes allowlisted instead of fixed |
| errscan/parallel completion (`995bdebf`,`41433ed`) | `passed=(310\|311) total=311` → any `fails=0` total | **Loosening**, compensated only by ratchet 311 floor |
| `probe_shift_tap_hold.gd` (`266e7e3c`) | mid-tap `is_sprinting==false` → `==true` | Borderline (F8): hold-poll reading is code-sound, but tap/hold discrimination assertion deleted |
| `probe_candle_capture.gd` (`266e7e3c`) | headless → `SKIP … quit(0)` | Soft-skip exit-0 (F7); probe is manual/GPU-retired, low impact |

## Claim 4 — RE recount integrity: HOLDS EXACTLY

```
$ python3 tools/re/recount_labels.py
mapped5: {'INVENTED_IN_PORT': 76, 'MISMATCH_CONFIRMED': 199, 'MISSING_IN_PORT': 64, 'STILL_UNVERIFIED': 80, 'VERIFIED_EXACT': 155} sum= 574
nonfive: {'CLAIM-DRIFT': 6, 'PARTIAL': 13, 'REFUTED_PRIOR': 17, 'TECH_DEBT': 25} sum= 61
EXIT:0
```

Matches STATE line 55 verbatim (VE 155 · MC 199 · INV 76 · MISS 64 · SU 80 = 574, +61 non-five).

## Claim 5 — thread resolutions: REFUTED

Live GraphQL (`reviewThreads(first:100)`, PR #457; numbering below is 1-based live order = STATE's numbering):

```
pages 1 total 54
resolved Counter({False: 27, True: 27})
outdated Counter({False: 33, True: 21})
unresolved_not_outdated 23
```

- STATE says **47** inline threads, **3 outdated**. Live: **54** threads, **21 outdated**. STATE's own arithmetic (13+10+8+3+3=37) doesn't sum to 47 either.
- Infra Majors claimed "verified closed by CR-G6": **all 8 still UNRESOLVED on GitHub** — #08 `audit_baseline.json:19` (unresolved, not outdated), #09 `parse_gameplay.py:715`, #10 `parse_weather.py:513`, #27 `audit_baseline.json` (outdated), #28 `manifest_audit.py` (outdated), #33 `sonar.yml` (outdated), #34 `run_gates_parallel.sh:217`, #35 `run_gates_parallel.sh:348`. Code-fixes exist for parts (#34/#35 in `ec492eb`, #08/#27 baseline in `41433ed`) — **code-fixed-but-unresolved = finding**; PR457 cannot merge Tier-1 with 23 open non-outdated threads.
- STATE: "#31/#32/#45 handled in gameplay batch — verify". #31 (`vfx_manager` smoke extents) and #32 (secondary charges) ARE resolved ✓. **#45 (`test_batch2_b1_vault_goo_keys.gd:1125`) is UNRESOLVED** ✗.
- Breakpoint Majors via removal: 10 resolved ✓ (seed `bridge_server/runtime_bridge/variant_json/bridge_secret` threads all `isResolved=true`).
- STATE omits 7 newer unresolved Majors (#48–#54: runner results-file, guard hearing, loot Major-slot, fairy roll order, disguise primary, 2× UE4SS Lua) that postdate its 47-count.
- The 166-Minor nested count was NOT re-derivable from `reviewThreads` (top-level only) — **not verified** here; triage file itself flags the 166 as "prior pass, unverified".
- Remote PR head `266e7e3c` lags local HEAD `f25e4b39` by 6 commits (`41433ed…f25e4b39` unpushed): GitHub thread anchors predate the final fixes (F3).

## Claim 6 — forbidden paths untouched: HOLDS

```
$ git log 32fd0e15..HEAD --name-only --format='' | sort -u | grep -E '^(extracted/|game/data/generated/|game/assets/ue/|game/\.godot/)'
DONE            # (no hits)
```

Only `.png` hit: `game/addons/breakpoint_mcp/icon.png` **deletion** (the removal itself). `41433ed` updated `tools/audit_baseline.json` hashes + attestation for regenerated outputs — outputs stay gitignored, correct per AGENTS rule 5. Working tree: `?? temp.md` only (pre-existing, untracked, documented in triage file).

## Findings by severity

**P1**
1. Ratchet PASS binds `measured_on=21fba3a0`, not HEAD; full-suite green at HEAD never demonstrated (Run 5 = 3-gate subset on mixed-age logs). Claim 2 = STALE-EVIDENCE.
2. PR457: 27 unresolved threads (23 non-outdated); all 8 CR-G6 infra Majors + #45 open on GitHub despite "verified closed"/"handled" claims. Claim 5 REFUTED; merge blocked.
3. Local HEAD is 6 commits ahead of the PR's remote head — review surface doesn't contain Cycle-1's final fixes.

**P2**
4. Errscan loosening stack (one day): ceiling 8→16, teardown/RID leak classes allowlisted rather than fixed, completion regex dropped the pinned 311 total; H-H29b integrity pin followed (`21fba3a`). Net error budget doubled; only the ratchet floor still pins counts.
5. `a5d87f6` restamp lowered `string_audit.routed` floor 373→347 (authored 271→273, invented ceiling 104→76) with "at measured values" as sole justification — contradicts the ratchet note's "must never lower a floor" absent a wave note.
6. #39-retention and dash-seat contracts rest on CR/owner adjudication (06-08 expiry superseded), presented in STATE as settled; no RE re-derivation cited. Label PORT_DECISION or re-prove.

**P3**
7. `probe_candle_capture.gd` headless path exits 0 with `skipped=headless` — vacuous-pass pattern if ever gate-invoked headless.
8. Shift-tap probe lost its tap-vs-hold discrimination assertion (`is_sprinting==false` mid-tap flipped to `==true`).
9. Breakpoint removal leaves 9 untracked `.uid` sidecars under `game/addons/breakpoint_mcp/`; STATE thread arithmetic (47 vs 37) and Minor counts unverified/stale.

## What would change this verdict

- A full `run_gates_parallel.sh` green run whose logs' STARTED stamps all postdate HEAD, with `measured_on` == that HEAD (run 6 in flight may supply this).
- `resolveReviewThread` executed (or explicit wontfix replies) for the 23 non-outdated threads, and a push of `f25e4b39` so anchors match code — then re-count via GraphQL.
- Per-item justification for the routed-floor drop, or root-cause fix of the allowlisted teardown leaks with ceiling restored to 8.
