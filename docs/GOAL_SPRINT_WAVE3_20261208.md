# Sprint Wave-3 — Session Goal Message

Paste the fenced block below as the session goal. It is under 4000 characters
and points at the full spec instead of repeating it.

```text
Execute TAT-2 Sprint Wave-3 from origin/main 00c1e58b (PR #411 merged).

READ FIRST: docs/PROMPT_SPRINT_WAVE3_20261208.md (full spec, lanes, file
ownership), docs/reports/bughunt-evidence-20261208.md (six verified P1s),
docs/reports/sprint-wave3-plan-20261208.md (issue triage), AGENTS.md, GOALS.md.
Re-read tools/gate_ratchet.json live; floors must not drop.

DELIVER four file-disjoint lanes plus one serial lane, shipped as one PR:
- Lane A traversal: H1-1 any loot in the bag blocks dash/dodge (gate on
  carried_prop only, keep the x0.6/x0.3 large-carry penalties); H1-4 grounded
  crank mints grapple charges (refund only while hanging); #254 Guildhall
  stairs invisible ceiling with a new 1.82 m headroom probe (stop at owned
  files, Refs if masks are needed).
- Lane B devices: H4-F1 one power policy, "only explicit require=true gates,
  null is ungated", for alarm_eye/noise_alarm/pressure_plate/security_beam;
  H2-1 dead foyer beams _17/_18/_20 (no invented source id — search extracted
  data, else record the gap); H2-2 drop the invented per-shot cyan arc, keep
  the KF051 muzzle flash.
- Lane C HUD: #225 crank-gem repro probe first; fix only if reproduced, else
  report not-verified and change nothing.
- Lane D VFX/abilities: #279 honour at most two non-sprite renderer kinds
  (niagara 3695 floor must hold); #276 ability-gap probe and reconcile the
  four invented tools only.
- Serial (orchestrator): H3-2 tag the 480 s endgame fallback PORT_DECISION
  and pin precedence; H3-8 align the windowed default; verify-close #81 and
  #258 with live suite output; register new suites; normalize only on the main
  checkout; file the deduped NEW issues; one serial 72-gate run pre-merge.

RULES: parser truth over invention, PORT_DECISION/EXPANSION tags with cites;
fail-pre then pass-post for every fix; no test weakening, NOSONAR or skips;
lanes run targeted checks only (no run_final_gates.sh, no GPU, no normalize);
one headless Godot job at a time; never wrap a gate runner in an outer flock;
body-carry #412 is Refs-only; PARTIAL bug-hunt items are not defects.

GATES: re-read tools/gate_ratchet.json; today compile 343, run_tests 427,
manifest 205/167/38/0, string 397/292 invented <=112, niagara 3695,
e2e 311/311. FINAL_GATES PASS required before the PR.

LINKAGE: Closes #81 #258; Closes #254 only if the stairs probe proves the
full fix; Refs #225 #276 #279.

REPORT: commit SHA, per-fix root cause and file:line, fail-pre and pass-post
output, files touched, PORT_DECISIONs, deferred items marked not-verified,
lane check-fast tails.
```

## Character count

The block above is 2,563 characters (verified with `python3`), well under the
4000-character limit. Count includes newlines, excludes the fence lines.

## Notes for the next session

- `main` is at `00c1e58b`; the two source reports are untracked working-tree
  files (commit them with the sprint's first PR).
- PR #411 merged with all CodeRabbit threads at zero; the six U1–U6 fixes and
  the 72-gate PASS are recorded in `docs/reports/wave-review-fixes-20261207.md`.
- Do not restate the lane spec in chat: it lives in
  `docs/PROMPT_SPRINT_WAVE3_20261208.md`.
