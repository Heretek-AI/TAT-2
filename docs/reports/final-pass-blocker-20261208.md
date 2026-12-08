# Final-pass blocker: string-audit floors are stale against the current tree (2026-12-08)

## Status

`build/qa/run_final_gates.sh` at `08f56f3` on `feat/sprint-wave-3`:
**71 of 72 gates exit 0**, then `FINAL_GATES FAIL gate=gate_ratchet`.

```
FINAL_GATES start head=08f56f3f0340a3d8f5504d03b32b79153e1b5e2b branch=feat/sprint-wave-3
FINAL_GATES FAIL gate=gate_ratchet exit=1
```

`build/qa/poststamp_gate_ratchet.sh` and `check_gate_ratchet.py --require-logs` then fail on
the same two conditions:

```
FAIL: string_audit.log records string_audit.routed=373, below the floor 397
FAIL: string_audit.log records string_audit.authored=271, below the floor 292
FAIL: gate_ratchet_poststamp.log does not contain 'GATE_RATCHET: PASS'
```

(The third line is downstream of the first two; the poststamp cannot contain PASS while the
floors fail.)

## What is actually measured

| Source | routed | authored | invented |
|---|---|---|---|
| Floor in `tools/gate_ratchet.json` | **397** | **292** | ≤112 |
| Current tree (`make string-audit`) | 373 | 271 | 104 |
| **Base commit `00c1e58b`, measured today** | **376** | **271** | 107 |

The base commit measures **376 / 271** with the same generated data, so **the shortfall is
not introduced by Wave-3**. Wave-3's own contribution is exactly **−3 routed** (from 376 to
373) and it comes from deleting three dead `JASPERING HALL` strings in the #446 cleanup —
dead copy that was never user-reachable.

## Why it cannot be "fixed" in code

- Every `st_text` / `st_upper` call in `game/src` resolves: the per-literal TSV contains
  **zero** `st_text` rows with `authored=0`.
- `authored=271` is therefore the number of authored-table call sites that exist in the
  tree, not a resolution failure.
- Reaching the 292 floor would require **21 more authored-table call sites** that the
  current code does not contain. The floor was measured on an older tree state
  (`measured_on=8c51c107`), and later merges reduced the count.
- `routed=397` is likewise a count of call sites; 373 is what the tree has today.

So this is a **stale ratchet floor**, not a regression and not a parser defect.

## Why it was not lowered

The session objective states floors must not drop, and `AGENTS.md` rule 3 forbids weakening
an expectation to go green. Lowering `397/292 → 373/271` is a drop and needs an explicit
owner decision, not an agent edit.

## Options (owner decision)

1. **Re-baseline the two string floors** to the measured values (373 / 271) with
   `measured_on` set to the merge commit, recording in the refresh log that the reduction is
   dead-copy removal plus earlier merges. This unblocks the PR immediately and is the only
   option that accepts today's tree as the reference.
2. **Restore the older generated/tree state** that produced 397/292. Generated data is
   gitignored and not versioned, so this means recovering the machine state from
   `measured_on=8c51c107` — not reproducible from the repo.
3. **Investigate whether 21 authored call sites were lost unintentionally** by earlier
   merges. The TSV shows no unresolved calls, so this would be about deleted call sites,
   which is a content decision rather than a fix.

Everything else in the final pass is green and unaffected by this decision:

- `make check-fast`: `scripts checked: 358, broken: 0`, `SUMMARY: fails=0`,
  `CONSUMER AUDIT PASS`, `GENERATED_SCHEMAS PASS files=20 allowed=23`, `AUDIT PASS`,
  `PORT_COPY OK keys=59 sites=66`.
- 71/72 final gates exit 0, including `run_tests`, `m2`, `e2e` (`311/311`), `e2e_a2`,
  `e2e_p2`, `producer_tests`, `nav_runtime_probe`, `probe_niagara` (`3695/3695`),
  `string_audit`'s own gate body (it passes at 373/271; only the ratchet floor rejects it).
- `make run` with a human watching: **not verified** (no watcher).
- `make linux-build` / `linux-stamp-verify`: not run.

## Not verified

- `make run` (human watcher required).
- Linux export build and stamp verification.
