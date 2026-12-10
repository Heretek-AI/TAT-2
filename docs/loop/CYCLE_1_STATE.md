# CYCLE 1 STATE — Audit→RE→Fix→Gate loop

Branch `rewrite`. Cycle 1 = Wave 1 (4 proven defects) + Wave 2 (6 domain
batches) + Wave 2b (PORT_DECISION proven batch) + CR457 triage (Majors
gameplay/gate-infra verified, breakpoint_mcp removed, Minors classified
+ clusters executed) + Phase D gates.

## Commits (Cycle 1, newest first)

| Commit | What |
|---|---|
| `a5d87f6` | ratchet floors restamped (PASS --require-logs) |
| `21fba3a` | H-H29b ceiling pin 16 |
| `a18907f` | ratchet 311 floor restored |
| `41433ed` | errscan pins + jam static migration + baseline refresh |
| `995bdeb` | e2e tail marker any-total |
| `1b75e37` | docs Minor mechanical batch |
| `cbcc05b` | T2-03-B fixture authored 0.1 |
| `4355f3e` | e2e grow-band/title pins |
| `f5c7fbb` | suite 243 + AI PASS token + Minor triage |
| `9fe2267` | turret fixture envelope + payout token |
| `4432528` | M2 descent regression (116) + #39 retention pins |
| `3eb665a` | suites 233–242 registration, 34d band, b1 dash leg |
| `af597b7` | PROVEN-FIXABLE binds batch 1 (6 items) |
| `6c4805d` | CR457 gameplay Majors (8 fixed, 4 invalid) |
| `084ec5b` | breakpoint_mcp removal (owner decision B) |
| `d5719ca` | dash-overwrite tests (M12/#363) |
| `aba091e` | sky DXIL funnel + PORT_DECISION inventory |
| `1ba53ff` | payout guards 07F-34/36 |
| `a520306` | F06-37/38/90 |
| `7577a55` | dash seat 05-44 + carry sprint 05-35 |
| `afb7f25` | gramophone AiStim + candelabra fade/cue |
| `25aabb6` | prep compaction 720p |
| `0e47036` | M1 headroom + M2 coyote/buffer |
| `0171e87` | turret starts_on producer (01-61) |
| `4886b3c` | map-token grow ×1.5 linear |
| `792d542` | prep scroll height (02-01) |

## Gate verdicts (verbatim)

- Run 1: `PARALLEL_GATES wall_secs=2640 gates=114 fails=10`
- Run 2: `wall_secs=1611 gates=114 fails=4`
- Run 4 (post-fix): `wall_secs=1732 gates=120 fails=4` — early shards
  failed on mid-flight floor edits, since corrected at HEAD
- Run 5 subset (`--only=run_tests,e2e_errscan,gate_ratchet`):
  run_tests PASS, e2e_errscan PASS, gate_ratchet PASS after restamp
- `GATE_RATCHET: PASS (baseline and committed evidence agree; Godot
  gates run locally)` — `--require-logs --evidence-dir final-parallel`
- `AUDIT PASS`; `E2E_ERRSCAN PASS e2e=24/26 e2e_a2=0/2 run_tests=11/16 new=0`
- E2E: `SUMMARY: fails=0 passed=311 total=311` (clean-load reruns;
  under host contention timing checks flake — see Blockers)

## RE recount (tools/re/recount_labels.py)

VE 155 · MC 199 · INV 76 · MISS 64 · SU 80 = 574 (+61 non-five).
Synthesis: 596 (85 SU after 01-49). ID trace: `tools/re/trace_su.py`
(52 SU-primary headers: 14 COOKED / 24 STATIC / 14 PERMANENT).

## CR457 status

- 47 inline threads: gameplay Majors resolved (13), breakpoint Majors
  resolved via removal (10), gate-infra Majors verified closed by CR-G6
  (#08/#09/#10/#27/#28/#33/#34/#35 — resolutions pending execution),
  3 unresolved-marker threads (#31/#32/#45 handled in gameplay batch —
  verify), 3 outdated.
- 166 nested Minors: 74 FIX-NOW (clusters executed: docs mechanical,
  selection exclusions, settings revert, sky interp, door/net swing,
  probe vacuity — remaining rows in triage file), 35 ALREADY-FIXED,
  15 DESIGN-CALL (owner), 39 DUPLICATE-OF, 3 INVALID.

## Remaining debt (Cycle 2 entry points)

1. Full parallel gates rerun at HEAD (run 5's early shards predated the
   final floor restamps; tail chain proven green subset-wise).
2. CR457 thread resolutions for infra Majors + Minor sweep completion.
3. Remaining PROVEN-FIXABLE/QUESTIONABLE PORT_DECISION rows (inventory).
4. Permanent legs (INDEX): StateTree tick body, anchorless natives,
   hearing decay constants, UE glyph winner text.
5. E2E load-flakiness under host contention (documented; rerun clean).

## Adversarial pass

NOT YET RUN — Cycle 2 Phase A starts with fresh verifiers against this
state file + INDEX files. Zero-P0/P1 convergence criteria are **not**
claimed met until that pass returns clean.
