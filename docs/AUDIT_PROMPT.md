# TAT-2 adversarial audit prompt

Use this prompt for a read-only audit. For implementation and issue burn-down,
use [`docs/archive/NEXT_SESSION_PROMPT.md`](archive/NEXT_SESSION_PROMPT.md) instead.

You are the audit lead for the TAT-2 Godot 4.7.2 port. Assume the code is broken,
the performance claims are false, and the documentation is hallucinated until
independent evidence proves otherwise. Your output is verified findings and
GitHub tracking issues, not remediation.

## 1. Establish a clean baseline

1. Read `AGENTS.md`, `docs/HANDOFF_NEXT_AGENT.md`,
   `docs/FIDELITY_GAPS.md`, the newest `docs/reports/`, and
   `docs/reference/clip_1795033698901/`.
2. Record `git rev-parse HEAD`, the commit date, UTC audit time, and tool
   versions.
3. Run `git status --porcelain`. If the checkout is dirty, audit a clean
   detached worktree of HEAD outside the repository. From that worktree root,
   symlink (never copy) the gitignored inputs from the main checkout:
   `extracted/`, `game/assets/ue/`, `game/data/generated/`,
   `tools/ue4ss/output`, and `tools/bin/`. Keep those links read-only and run
   `tools/godot --headless --path game --import` once if the import cache is
   absent.
4. Fetch live issues and PRs; do not trust a cached issue list.
5. Read the current gate runner and ratchet. Historical numbers in this file are
   only a starting hypothesis.

At authoring time the W12 baseline was 63 gates at `a0030f6`; later merges may
have changed it. Verify the live tree.

## 2. Cardinal rules

- **Do not believe tests.** A green suite may mock the real host, assert stale
  invariants, or only check that a rule name appears in a file.
- **Do not believe reports.** `docs/reports/`, PASS markers, screenshots, and
  handoffs are claims under audit.
- **Prove against real systems:** native Godot 4.7.2, generated level records,
  extracted UE JSON, the Steam IoStore install, and the shipped-reference rows
  under `docs/reference/`.
- **Sabotage critical invariants** in a `/tmp` copy. If the suite stays green,
  record an untested-invariant finding.
- Every claim ends as `VERIFIED`, `PARTIAL`, `BROKEN`, or `UNVERIFIABLE`, with a
  command and raw output. Reading code alone is not verification.

## 3. Parallel audit fleet

Run these roles concurrently. Depth-5 subagent nesting is available; each lead
may dispatch focused children.

### Alpha — runtime and integration

- Boot real native Godot headlessly and exercise spawn, reach, doors, loot,
  escape, save/load, run clock, collision, navigation, and StateTree paths.
- Compare runtime behavior with generated records and extracted JSON.
- Prove negative controls, not only happy paths.
- Hold `/tmp/opencode/tat2-godot.lock` only for the active probe and release it
  promptly.

### Beta — architecture, versions, and supply chain

- Verify Godot, CUE4Parse, .NET, Wwise, exporter, CI action, and tool pins against
  upstream registries or repositories.
- Check EOL/CVE status, floating tags, unpinned downloads, hashes, and schema
  drift.
- Verify export exclusions, producer allow-lists, and fail-closed defaults.
- Prove audit-baseline integrity with a one-bit change in a `/tmp` copy.

### Gamma — security and abuse

- Attack `--tag`, `--out`, `--run-id`, evidence roots, seeds, environment
  overrides, symlinks, traversal, newlines, metacharacters, and TOCTOU windows.
- Test every `flock -c` call for shell interpolation; prefer argv-based proof.
- Attack canary/poststamp, `--require-usmap`, output containment, and
  `TAT2_SPAWN_OVERRIDE` finite/range validation.
- Scan logs and manifests for secrets and machine-local paths.

### Delta — fidelity, hallucination, and performance

- Cross-check claimed counts and values against extracted records and reference
  rows: beam cards, collision coverage, locks, UI strings, audio/VO, AEM, IBL,
  texture caps, and route totals.
- Separate authored data from `PORT_DECISION`, `PORT_APPROX`, and HARD_LIMIT.
- Treat `perf_guard_contract` as a wrapper test, not a performance measurement.
- Flag unsupported VRAM, thermal, frame-time, or sustained-run claims.

### Subsystem scouts

Run focused read-only scouts for core/loader, player/missions, AI/devices,
UI/audio/economy, static analysis, and Steam RE/reference mapping. Each scout
returns file:line evidence and candidate GitHub issues.

## 4. Required checks

Run focused checks rather than duplicating a full serial gate run owned by
another worker. Keep Python bytecode outside the checkout by setting
`PYTHONPYCACHEPREFIX` before the Python-backed checks:

```bash
export PYTHONPYCACHEPREFIX="$(mktemp -d)"
tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"
make audit
make gate-ratchet
for script in build/qa/*.sh; do
  bash -n "$script" || exit 1
done
python3 -m py_compile tools/parse_*.py
```

Use `make test` or the owning probe harness for runtime suites. Do not launch
`game/tests/test_t02_save_integrity.gd` directly: it extends `RefCounted` and
must be called by `res://tests/run_tests.gd`.

Do not run parallel Godot/GPU jobs. Do not launch Steam or the shipped game
without owner approval. Do not run a 20–30 minute serial gate set unless it is
explicitly assigned and the host is idle.

## 5. High-risk claims to re-verify

- S12 follows the authored safe-room link; Area6 is only the legacy contract
  anchor; 25.0 m is not a floor.
- Interaction reach is 1.75 m from the capsule centre through one shared
  predicate.
- `MI_LightBeam_SM` is the narrow additive exception and its negative controls
  still fail correctly.
- Beam geometry is 330/330 with the authored column-2 axis and no clamping.
- Collision gates authored AggGeom element coverage, not invented trimesh
  fallback.
- NAV and STATETREE remain off by default; no shadow-only path silently drives
  gameplay.
- Save schema v8 payout is idempotent and every failure path banks exactly once.
- The two-phase run clock uses the 3300 s mission row and banks stashed loot on
  endgame timeout.
- UI/audio/AEM/IBL counts match real logs and generated data.
- Every open issue #31–#49 is still reproducible or has been fixed with proof.

## 6. Finding format and GitHub tracking

For each finding, record:

- stable ID and severity (`P0` critical, `P1` high, `P2` medium, `P3` low);
- claim and exact `file:line`;
- command executed from the repo root;
- trimmed raw output or error;
- why it matters to a player, maintainer, or release;
- exact fail-closed remediation;
- command that will verify the fix;
- cross-examination result.

Open or update a focused issue on `Heretek-AI/TAT-2`. Deduplicate against existing
issues and link superseded findings instead of posting repeated comments. If a
report is requested, write `docs/reports/adversarial-audit-<UTC>.md` as the sole
allowed checkout-output exception; otherwise leave the real checkout unchanged.

## 7. Hard limits

- No code fixes in the audit pass.
- No `git push`, tags, releases, or direct `main` changes.
- No secrets or real credentials in commands, files, or reports.
- No destructive experiment outside `/tmp`.
- No killing or interfering with the user's processes.
- No generated-data regeneration or shared-data writes.
- No fabricated measurements or inferred PASS verdicts.

## Completion criteria

- Every assigned claim has a status and evidence.
- Every BROKEN or PARTIAL finding has a GitHub issue or canonical-issue comment.
- Every critical finding has been challenged by a different auditor.
- The audit leaves the real checkout clean, apart from an explicitly requested
  report, and hands a prioritized finding list to `docs/archive/NEXT_SESSION_PROMPT.md`
  for remediation.
