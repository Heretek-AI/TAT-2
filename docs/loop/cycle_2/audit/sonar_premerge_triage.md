# SonarCloud pre-merge triage — PR #457 @ `67d74d26`

READ-ONLY triage, 2026-12-10. No edits, no gate launches, no commits.
HEAD: `67d74d2694fc761807ec3c58d201c75f68e1cce5` (branch `rewrite` → `main`).

## 1. Exact failure cause — quality gate, not scanner error

`gh pr checks 457` (verbatim, head):

```
SonarCloud Code Analysis    fail    52s    https://sonarcloud.io/dashboard?id=Heretek-AI_TAT-2&pullRequest=457
SonarCloud scan             pass    13s    .../actions/runs/48631785798/job/149457373546
```

Check-run `149458438603` ("SonarCloud Code Analysis", failure, started
2026-12-10T19:45:31Z) output summary verbatim:

> Failed conditions
> ❌ C Reliability Rating on New Code (required ≥ A)
> ❌ D Security Rating on New Code (required ≥ A)

SonarQube MCP `get_project_quality_gate_status({projectKey:"Heretek-AI_TAT-2",
pullRequest:"457"})` — project key from `.sonar-project.properties:21`
(`sonar.projectKey=Heretek-AI_TAT-2`; note: file is `.sonar-project.properties`,
not `sonar-project.properties`):

| metricKey | status | threshold | actual |
|---|---|---:|---:|
| `new_reliability_rating` | **ERROR** | 1 (A) | **3 (C)** |
| `new_security_rating` | **ERROR** | 1 (A) | **4 (D)** |
| `new_maintainability_rating` | OK | 1 | 1 (A) |
| `new_duplicated_lines_density` | OK | 3% | 0.0% |
| `new_security_hotspots_reviewed` | OK | 100% | 100.0% |

Gate status: `ERROR`. This is a **new-code quality-gate failure**
(Reliability C, Security D), not a scanner crash and not coverage/duplication.

### Why "SonarCloud scan" PASSes while "SonarCloud Code Analysis" FAILs

Two different things:

- GHA job `SonarCloud scan` (run `48631785798`, job `149457373546`) is
  **green but skipped**: `gh run view 48631785798 --log-failed` is empty
  (exit 0), and the job log shows step 3 detect → `SONAR_TOKEN is not set;
  skipping SonarCloud (fork or fork-like PR)` → step 4 "SonarCloud scan"
  `skipped`. Per `.github/workflows/sonar.yml:36,73-74` the scan step only
  runs when the `SONAR_TOKEN` secret is present; it is not set in this
  runner context, so the job passes vacuously.
- "SonarCloud Code Analysis" is the **SonarCloud-side PR decoration check**
  posted back to GitHub (details_url `sonarcloud.io/dashboard?id=
  Heretek-AI_TAT-2&pullRequest=457`, 50 annotations). It reflects the last
  completed SonarCloud analysis of PR 457 (automatic/previous analysis),
  independent of the skipped GHA step. Its failure is real gate state.

Do not read the GHA green as "scan clean" — no scan ran in that job.

## 2. Since when — predates Cycle 2 by ~18h; Cycle 2 only added more

Per-commit `SonarCloud Code Analysis` check-run history on PR 457
(`gh api repos/Heretek-AI/TAT-2/commits/<sha>/check-runs`, first 15 commits):

- `8dffef08`…`73fceb0f` (2026-12-09): **success** (9 consecutive).
- `42e87f59` (2026-12-10T01:36Z, "fix(waves1-4): … parallel gate rewrite"):
  no check-run recorded (NONE).
- **`54f1e527` (2026-12-10T02:08:22Z): FIRST failure** — docs-only commit
  ("record Waves1-4 commit hash") inheriting the failing new-code period
  from `42e87f59`, which introduced `build/qa/run_gates_parallel.sh`
  (shell:S7688 `[`→`[[`, shell:S131) that still fails at HEAD.

Every reported check-run since is `failure`. (Commits with no check-run —
e.g. `32fd0e15`, `6f89f76b` — are gaps where SonarCloud posted no run for
that SHA, not passes.)

Cycle 2 boundary: `f25e4b39` (2026-12-10T18:49Z, "CYCLE_1_STATE") already
`failure`; Cycle-2 commits `9e323935`…`67d74d26` only grow the pile
(`8d7ee66b` Cycle-2 Phase C added the `tools/re/offline_dump/lane{A,B,C}/*.sh`
shell:S7688 cluster). **Verdict: predates Cycle 2; not introduced by the
current HEAD commit** (`67d74d26`, "disguise dispatch + TATRETracing unwrap").

## 3. Affected files / rules (new code, PR 457, OPEN+CONFIRMED)

MCP `search_sonar_issues_in_projects` (project `Heretek-AI_TAT-2`, PR 457,
new code): **147 total** — Reliability 84, Maintainability 62, Security 1.

By rule (both pages):

| rule | count | quality |
|---|---:|---|
| `shell:S7688` "Use `[[` instead of `[`" | 75 | Reliability (MAJOR) |
| `csharpsquid:S6966` "Await …Async instead" | 21 | Reliability (MAJOR) |
| `python:S3776` cognitive complexity >15 | ~13 | Maintainability (CRITICAL) |
| `python:S1244` float equality | 6 | Reliability |
| `shell:S131` switch default case | 3 | Maintainability |
| `python:S1192`/`csharpsquid:S1192` duplicated literal | 5 | Maintainability |
| `python:S6035`,`python:S5843`,`python:S3358`,`shell:S7679`,`python:S5754`,`python:S1871`,`python:S9073`,`csharpsquid:S1104`,`python:S1172` | 1 each | Maintainability |
| **`python:S4790` "Make sure that hashing data is safe here"** | **1** | **Security (CRITICAL)** |

The single Security issue (`AaJeiLxcKgObk6HNSlmk`) is
`tools/re/shader_archive/dxbc_oracle.py:80` — the sole cause of Security D.
Any one CRITICAL security issue drops the rating below A.

Top files by reliability count: `build/qa/run_gates_parallel.sh`,
`tools/re/offline_dump/laneC/laneC_snapshot.sh`,
`tools/re/offline_dump/laneB/launch_headless.sh`,
`tools/re/offline_dump/laneA/launch_snapshot.sh`,
`tools/re/shader_archive/cue4parse_probe/Program.cs`,
`tools/re/tat_dump/Program.cs`, `tools/build_port_copy_table.py:226`
(complexity 38), `tools/parse_devices.py:1001` (33), `tools/re/st_dumper.py`.

GitHub annotations on check-run `149458438603`: 50 total
(32 failure / 18 warning) across 19 files — a subset view of the 147.

Inherent scope note (`.sonar-project.properties:11-19`): SonarCloud analyzes
Python/Shell/C# in `tools/` + `.github/` only; GDScript (`game/`) is
invisible to it. This gate says nothing about game-runtime quality.

## 4. Is it merge-blocking?

- Branch ruleset `keep summer safe` (28039471, active) requires only
  `hygiene / No machine-local paths` — **"SonarCloud Code Analysis" is NOT
  a required status check**, and `main` has no classic branch protection
  (404). `gh pr view 457` reports `mergeStateStatus: BLOCKED` today, but
  that block is the Phase-D gates / other pending checks, not this check.
- So: **not GitHub-enforced blocking**. Blocking only if the coordinator
  chooses to treat the authored "TAT-2 New Code" gate
  (`.sonar-project.properties:42-43,47-51`: Reliability A + Security A +
  dup ≤3%, `sonar.qualitygate.wait=true`) as a merge rule.

## 5. Disposition options, ranked

1. **Fix-now, small & in-scope (recommended first move).** Two surgical fixes
   restore both ratings without touching game code:
   - Security D→A: resolve/review the one `python:S4790` at
     `tools/re/shader_archive/dxbc_oracle.py:80` (safe-hash or mark reviewed).
   - Reliability C→A: clear the 62 `shell:S7688` `[`→`[[` hits in just 4
     files — `build/qa/run_gates_parallel.sh`,
     `tools/re/offline_dump/lane{A,B,C}/*.sh` — plus `csharpsquid:S6966`
     async awaits in `tools/re/tat_dump/Program.cs` /
     `tools/re/shader_archive/{cue4parse_probe,oodle_decompress}/Program.cs`
     if needed to reach A. All are `tools/`/`build/qa/` scripts, mechanically
     fixable, no GDScript/gameplay risk. Re-scan after; complexity smells
     (S3776) are Maintainability-only and do **not** block this gate.
2. **Rebut / wontfix-with-evidence (acceptable fallback).** Mark the RE-tool
   scripts (`tools/re/**` one-off dump probes, `dxbc_oracle.py` offline
   shader oracle) as wontfix/FP in SonarCloud with a recorded rationale
   (offline, local-only, no shipped surface), or exclude `tools/re/offline_dump/**`
   + probe `Program.cs` trees via `sonar.exclusions` in
   `.sonar-project.properties` — but that also changes gate scope; requires
   coordinator sign-off, not a silent silencing of a real finding.
3. **Treat as merge-blocking must-fix (only by coordinator fiat).** Defensible
   if pre-merge hygiene demands a green gate, but it is not currently
   GitHub-required (§4) and the bulk (75× `[`→`[[`, 21× async) is cosmetic
   churn on offline RE tooling — blocking the Phase-D merge on it trades
   real gate risk for style debt. If chosen, scope it to option 1 only
   (Security + Reliability), not all 147 issues.

**Recommended path:** Option 1 now (fix `dxbc_oracle.py:80` S4790 + the four
shell files' S7688), verify gate returns to A/A via MCP, then merge; park
S3776/S6966 maintainability debt as follow-up. Do not merge on the
vacuous GHA green alone — wait for the SonarCloud-side check to go green.

## Evidence log

- `gh pr checks 457` — SonarCloud Code Analysis fail 52s; SonarCloud scan pass 13s.
- `gh run list --branch rewrite --limit 15` — sonar runs `48631785798` (67d74d26),
  `48628596719` (8d7ee66b), `48624998271` (06bd3526) all `success` (vacuous, see §1).
- `gh run view 48631785798 --log-failed` — empty (no failed steps); job log shows
  `SONAR_TOKEN is not set; skipping SonarCloud`.
- `gh api .../check-runs/149458438603` — summary: C Reliability / D Security.
- Annotations `149458438603`: 50 (32 failure / 18 warning), 19 files.
- MCP quality gate (quoted §1) + new-code issues: 147 total (Rel 84 / Maint 62 / Sec 1).
- First-failure bracket: success through `73fceb0f` (2026-12-09T22:45Z),
  failure from `54f1e527` (2026-12-10T02:08Z) inheriting `42e87f59`.
- Ruleset 28039471 required checks: only `hygiene / No machine-local paths`.

## Appendix — fix-now execution 2026-12-10 @ `9d109db1` (deferred window)

Executed per coordinator dispatch on clean tree @ `9d109db1`. Edited only:
`tools/re/shader_archive/dxbc_oracle.py`, the four lane scripts below, and
this appendix. `build/qa/*` untouched (Phase D gates live).

### python:S4790 disposition — false positive, protocol-mandated MD5 (justified, not silent)

- Deciding code (pre-fix @ `9d109db1`): `md5hash16()` (`dxbc_oracle.py:79-80`)
  has exactly one caller — trial N11 at `:173-179`
  (`build_container(..., md5hash16(c6))` → `N11_minDXIL_ctrlhdr_md5`).
  `build_container` (`:46-65`) places that digest in the DXBC header's
  fixed 16-byte hash field at offset 4 (`hdr = b"DXBC" + hash16 + ...`;
  zero placeholder default at `:60`), the same field spliced from real
  containers as `blobhash = blob[65+4:65+20]` (`:136`). The DXBC/DXIL
  container format defines this field as the MD5 of the zero-hash
  container and `dxv` validates it (positive control in `main()` must
  pass before any trial counts). A SHA-256 digest (32 B) cannot fit the
  16-byte field; switching would corrupt every container the oracle
  builds. Post-edit live check: `md5hash16(data) == hashlib.md5(data).digest()`
  PASS, length 16.
- Action: in-code justification comment citing the format requirement +
  `hashlib.md5(..., usedforsecurity=False)` (Python ≥3.9 non-security
  marker; digest unchanged) + trailing `# NOSONAR` on the flagged line.
  No `sonar.exclusions` change — `.sonar-project.properties:38` carries
  tree exclusions only, and a line-scoped, reviewable suppression with
  recorded reasoning is the narrower disposition.

### shell:S7688 — lane scripts converted (`[` → `[[`, semantics preserved)

All four scripts are `#!/usr/bin/env bash`. Every converted test is a
string/file/integer comparison with quoted operands; the operators in
use (`=`, `!=`, `-eq`, `-gt`, `-le`, `! -d`, `-n/-z/-x/-r/-f`) are valid
unchanged inside `[[`, so the conversion is bracket-only.

| file | converted lines (@ `9d109db1`) |
|---|---|
| `tools/re/offline_dump/laneA/launch_snapshot.sh` | 37, 42, 44, 46, 62 (×2 tests), 67 (×2), 77 |
| `tools/re/offline_dump/laneA/batch_export.sh` | 15 (`[[ ${#ASSETS[@]} -eq 0 ]]`) |
| `tools/re/offline_dump/laneB/launch_headless.sh` | 26, 46, 82, 112, 121, 126, 133, 143 (×2) |
| `tools/re/offline_dump/laneC/laneC_snapshot.sh` | 38, 56, 60, 65, 74, 95, 96, 99, 102, 121, 123, 139 (×2), 174, 182, 202, 247 |

Verification (verbatim): `bash -n` OK on all four files;
`shellcheck` on the four files exit 0 with no findings; post-edit
rescan finds 0 single-`[` test lines remaining in the four files.
Semantics probes replicating the non-obvious lines behaved identically
to the `[` forms: empty/non-empty `${#ASSETS[@]}` length test, quoted
`-gt`/`-le` operands, literal `=` comparison with glob characters in
the values (`a*b` vs `axb` → false), the `$#` while-loop, and the
`!= "1"` shared-host guard.

### DEFERRED (next window; gates-live constraint) — `build/qa/run_gates_parallel.sh` shell:S7688

Not edited: the Phase D gate suite is running from this file. Exact
single-`[` test lines @ `9d109db1` (20 lines, 21 tests — line 272 holds
two tests):

`98, 198, 252, 256, 272, 291, 306, 307, 309, 327, 334, 350, 375, 378, 384, 387, 392, 410, 440, 445`

Lines 387/392 (`${#pids[@]}` under `[ ]`) convert safely to `[[ ]]` —
same pattern verified live at `batch_export.sh:15` above. Re-verify
line numbers at conversion time (file is under active gate work).

### DEFERRED — `csharpsquid:S6966` async-await sites

Live-verified @ `9d109db1` (`GetAwaiter().GetResult()` in
`tools/tat-extract`; broader `.Result`/`.Wait()` grep also run):

- `tools/tat-extract/Exporter.cs:650` — `session.RunAsync(outDir, opts).GetAwaiter().GetResult()` in `Meshes()`
- `tools/tat-extract/Exporter.cs:699` — same call in `Anims()`
- `tools/tat-extract/Program.cs:266` — `http.GetByteArrayAsync(OodleZipUrl).GetAwaiter().GetResult()` in `FetchOodleVerified(...)`
- `tools/re/tat_dump/Program.cs`, `tools/re/shader_archive/cue4parse_probe/Program.cs`,
  `tools/re/shader_archive/oodle_decompress/Program.cs`: **zero** hits at
  HEAD — §3's repo-wide count (21 @ `67d74d26`) is not reproduced live;
  recount on the next SonarCloud analysis before scheduling work.

Why deferred rather than fixed here: baseline
`/usr/lib64/dotnet/dotnet build tools/tat-extract/tat-extract.csproj`
@ `9d109db1` PASSes (0 errors, 21 pre-existing warnings), so the tree
builds — but propagating `async` through `Main` / `Meshes` / `Anims` /
`EnsureOodle` / `FetchOodleVerified` breaks the security-pin text
assertions at `tools/test_toolchain_pins.py:128-131`
(`"static string EnsureOodle()"`,
`"OodleHelper.Initialize(EnsureOodle())"`). Retargeting those pins is a
test change, not a mechanical fix, and the `Meshes`/`Anims` runtime
paths cannot be exercised without a game install in this environment.
(Note: `dotnet` on `$PATH` is SDK 8.0.134 → NETSDK1045 against
`net10.0`; use `/usr/lib64/dotnet/dotnet`, SDK 10.0.115.)

### Expected gate effect of this commit

python:S4790 resolved (justified suppression) → Security rating should
return to A on the next SonarCloud analysis of PR 457. Reliability
improves (34 lane tests converted) but stays below A until the deferred
`run_gates_parallel.sh` S7688 lines and the three S6966 sites above are
converted — that sequencing is intentional while gates are live.

