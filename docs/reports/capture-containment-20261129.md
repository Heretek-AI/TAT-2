# Capture containment + tracked-manifest path hygiene — 2026-11-29

| | |
|---|---|
| wave | W12 open-issue burn-down, lane A (`distributed-coding`, strict) |
| issues | **#42** fixed · **#47** fixed · **#48** fixed · **#49** accepted residual |
| base | `070b1d9` (`070b1d9c9d1ce5111c9d3d4036b9ce745108ea4d`, `main` after the W0 salvage) |
| branch | `burndown/lane-a` (single worker commit) |
| files changed (code) | `build/qa/p0b_capture.gd`, `build/qa/p0b_capture.sh`, `build/qa/p0b_route.gd`, `build/qa/p0b_route.sh`, `build/qa/route_driver.gd`, `build/qa/route_driver.sh` |
| files regenerated (real writer) | `docs/reports/logs/p0b/dry-run/{manifest.json,dry-run.log}`, `docs/reports/logs/p0b-route/dry-run/{manifest.json,dry-run.log}` |
| engine | `4.7.2.stable.official.ed1daf0bf`, headless, one Godot at a time under `/tmp/opencode/tat2-godot.lock` |

Nothing in `game/`, `tools/` or `game/data` changed. The p0b `POSES` / `POSE_IDS`
tables are untouched (the KF27 lane owns them) and the `P0B_ROUTE_SELFTEST
checks=62` / `P0B_SELFTEST checks=23` markers are unchanged.

## #42 — caller-controlled capture paths fail closed before any write

`build/qa/p0b_capture.gd` now mirrors the `p0b_route.gd` backstop, but for the
capture script:

* `_safe_component()` (`p0b_capture.gd:585`) — one path component: non-empty,
  `[A-Za-z0-9._-]+`, **no leading `-`**, **not all dots** (`.`, `..`, `...`).
* `_contained_path()` (`p0b_capture.gd:614`) — textual containment under the
  repository root (`simplify_path`, rejects `..` escapes), the same policy as
  `p0b_route.gd:1045`.
* `_setup_paths()` (`p0b_capture.gd:625`) validates, in order, `--tag`,
  `--run-id`, `P0B_OUT` and `P0B_MANIFEST` (explicit and derived paths) and
  `quit(2)`s on the first failure. `_run()` (`p0b_capture.gd:1180`) returns when
  it returns false.

Because `_setup_paths()` runs before `_dry_run()` / `_self_test()` /
`_capture()`, the rejection happens before any `DirAccess.make_dir_recursive_absolute`
or `FileAccess.open`. Previously `P0B_OUT`, `P0B_MANIFEST` and `--run-id` were
taken verbatim: `P0B_OUT=/tmp/x` put the capture outside the checkout and
`--run-id=../x` escaped the per-run evidence directory.

## #47 — tracked manifests carry repo-relative paths, not machine paths

Both dry-run writers now sanitize every value that could be a machine-local
absolute path before it reaches the tracked JSON (or the tracked log line):

* `_repo_rel()` / `_scrub_path()` (`p0b_capture.gd:271`, `:286`;
  `p0b_route.gd:385`, `:399`) — a path inside the checkout becomes
  repo-relative (`"."` for the root itself), an out-of-tree absolute path is
  replaced with the stable placeholder `<outside-repo>`.
* `repo_root` records `"."` and `out_dir` records e.g.
  `build/qa/p0b-route/dry-run` (`p0b_capture.gd:393-394`,
  `p0b_route.gd:575-576`).
* `env` (`p0b_capture.gd:353`, `p0b_route.gd:467`): an absolute
  `P0B_*`/`XDG_*`/`VK_ICD_FILENAMES` value is relativized when contained and
  otherwise withheld; the withheld key names are listed under
  `env.omitted_absolute_paths`, so the omission is explicit rather than silent
  or fabricated.
* `engine.cmdline` scrubs each argument (`p0b_capture.gd:338`,
  `p0b_route.gd:451`); the absolute `--script` path is now
  `build/qa/p0b_capture.gd` / `build/qa/p0b_route.gd`.
* `store.path` in `p0b_route.gd:499` records the engine-relative
  `user://tat2_save.json` instead of the globalized
  `/home/.../app_userdata/...` form (the `exists`/`sha256`/`profile` fields are
  unchanged, and the manifest validator still requires a non-empty
  `store.path`).

The two tracked dry-run manifests were regenerated with the real writers, not
by hand:

```bash
build/qa/p0b_capture.sh --dry-run     # -> docs/reports/logs/p0b/dry-run/
build/qa/p0b_route.sh --dry-run       # -> docs/reports/logs/p0b-route/dry-run/
```

The capture manifest was stale in another way and the regeneration corrects it:
it listed 6 poses, while the current table has 9 (`foyer_beam`,
`foyer_beam_wide`, `gap_view` were added after it was last written). The
regenerated file matches the ratchet floor (`p0b_capture_dry_run.poses = 9`).
Both manifests record `git.dirty = true` and the base SHA because the writer ran
in the lane worktree before the single commit; that is the honest provenance of
the run, not a hand edit.

`python3 build/qa/p0b_roi_stats.py --validate-manifest
docs/reports/logs/p0b/dry-run/manifest.json` still returns
`P0B_MANIFEST_OK ... poses=9 dry_run=true` (exit 0).

## #48 — tags are never option-looking or all-dot, checked before flock/Godot

| file | guard | now rejects |
|---|---|---|
| `build/qa/route_driver.sh:66-89` | shell `case` before `mkdir`/`flock`/Godot | empty, out-of-class, `.`, `..`, any all-dot value, leading `-` |
| `build/qa/route_driver.gd:240` (`_safe_tag`) | in-process backstop, `quit(2)` before any path join/mkdir | same set (leading `-`, all-dot) |
| `build/qa/p0b_route.sh:67-86` | shell `case` before `mkdir`/`flock`/Godot | same set when `--tag` is non-empty |
| `build/qa/p0b_route.gd:1016` (`_safe_component`) | in-process backstop | same set |
| `build/qa/p0b_capture.sh:82-86` | shell `case` (the all-dot guard already existed) | leading `-` |

`--tag=-n` and `--tag=--help` used to pass the character-class check and reach
`flock`/Godot (the wrapper's own `--help` only matched the bare `-h|--help`
token, so `--tag=--help` was a *value*), and `--tag=...` passed the `.`/`..`
exact patterns. All three now exit 2 before any `mkdir`, `flock` or Godot
process.

## #49 — accepted residual (not fixed by design)

The in-process checks (`_contained_path`, and the `p0b_capture.gd` backstop) are
*textual*: they `simplify_path` but do not resolve symlinks, and validate-then-use
is not atomic. A **direct** `tools/godot --script build/qa/p0b_*.gd` invocation
is operator-only (same privilege as the shell) and could still pass a path whose
containment changes between the check and the write (TOCTOU). This is the
narrowed remainder of #29/#49 and is accepted as Low, with the t29 mitigation in
place: each shell wrapper re-resolves the evidence/write root with `realpath`
**after** `mkdir` and aborts if it no longer sits under the repo root
(`p0b_capture.sh:138-191`, `p0b_route.sh:100-153`, `route_driver.sh:94-143`).
Raising `P0B_EVIDENCE_DIR`/`P0B_ROUTE_EVIDENCE_DIR` outside the checkout was
verified to exit 2 before anything is created.

## Local checks (exact commands, real output)

| command | result |
|---|---|
| `bash -n build/qa/p0b_capture.sh build/qa/p0b_route.sh build/qa/route_driver.sh` | exit 0 |
| `build/qa/p0b_capture.sh --dry-run` | exit 0, `P0B_DRY_RUN ... poses=9 schema=tat2.p0b_capture/1` |
| `build/qa/p0b_route.sh --dry-run` | exit 0, `P0B_ROUTE_DRY_RUN beats=27 planned=13 deferred=14` |
| `P0B_EVIDENCE_DIR=/tmp/opencode/evil build/qa/p0b_capture.sh --dry-run` | exit 2, `ABORT: P0B_EVIDENCE_DIR must stay under the repo root`, `/tmp/opencode/evil` not created |
| `P0B_ROUTE_EVIDENCE_DIR=/tmp/opencode/evil build/qa/p0b_route.sh --dry-run` | exit 2, same message for the route root, nothing created |
| `build/qa/route_driver.sh --tag=-n` / `--tag=--help` / `--tag=...` | exit 2 each, before `mkdir`/`flock` (no `docs/reports/logs/p0b-route-driver/{-,...}` created) |
| `P0B_EVIDENCE_DIR=build/qa/p0b/lane-a-evidence build/qa/p0b_capture.sh --self-test` | `P0B_SELFTEST PASS checks=23 fails=0`, exit 0 (the ignored evidence override keeps the tracked `self-test.log` out of this lane's diff) |
| `P0B_ROUTE_EVIDENCE_DIR=build/qa/p0b_route/lane-a-evidence build/qa/p0b_route.sh --self-test` | `P0B_ROUTE_SELFTEST PASS checks=62 fails=0`, exit 0 (marker unchanged) |
| `grep -REn '/home/\|\.teamwork-worktrees' docs/reports/logs/p0b/dry-run docs/reports/logs/p0b-route/dry-run` | exit 1, no matches (manifests and logs) |
| `python3 build/qa/p0b_roi_stats.py --validate-manifest docs/reports/logs/p0b/dry-run/manifest.json` | `P0B_MANIFEST_OK ... poses=9 dry_run=true`, exit 0 |

Direct (in-process) backstops, run under the shared flock against the lane's
`res://` tree:

| command (headless, `--` user args) | result |
|---|---|
| `P0B_OUT=/tmp/opencode/evil p0b_capture.gd --mode=dry-run` | exit 2, `P0B bad P0B_OUT=... (must stay under the repo root)` |
| `P0B_MANIFEST=/tmp/opencode/evil.json p0b_capture.gd --mode=dry-run` | exit 2, `P0B bad P0B_MANIFEST=...` |
| `p0b_capture.gd --mode=dry-run --tag=../x` | exit 2, `P0B bad --tag=../x` |
| `p0b_capture.gd --mode=dry-run --tag=-n` | exit 2, `P0B bad --tag=-n` |
| `p0b_capture.gd --mode=dry-run --run-id=...` | exit 2, `P0B bad --run-id=...` |
| `p0b_route.gd --mode=dry-run --tag=...` | exit 2, `P0B_ROUTE bad --tag=... (one [A-Za-z0-9._-]+ component)` |
| `p0b_route.gd --mode=dry-run --run-id=-n` | exit 2, `P0B_ROUTE bad --run-id=-n` |
| `P0B_ROUTE_OUT=/tmp/opencode/evil p0b_route.gd --mode=dry-run` | exit 2, `P0B_ROUTE bad P0B_ROUTE_OUT=... (must stay under the repo root)` |
| `route_driver.gd --tag=...` / `--tag=-n` | exit 2, `ROUTE_DRIVER FAIL: --tag must be one [A-Za-z0-9._-]+ component, not all dots and not start with '-'` |

Every in-process backstop above exits 2 *before* `_dry_run()`/`_capture()`; the
tracked manifests' mtimes confirm the earlier dry-run regeneration was the last
write to them.

## What the verifier should check independently

1. Re-read the diff: every validation call sits before any
   `make_dir_recursive_absolute` / `FileAccess.open` in the capture script, and
   no check/test was weakened.
2. Re-run the regeneration and every shell/in-process negative control above;
   confirm the exit codes and that `/tmp/opencode/evil` is never created.
3. Grep the two tracked dry-run manifests for `/home/` and
   `.teamwork-worktrees` (must be absent) and re-run the capture manifest
   validator.
4. `build/qa/p0b_route.sh --self-test` must stay `checks=62 fails=0` and
   `build/qa/p0b_capture.sh --self-test` stay `checks=23 fails=0`.
5. Confirm `game/`, `tools/`, `POSES`/`POSE_IDS` and the t29 evidence-dir
   `realpath` rechecks are untouched.

## Post-audit completion (2026-11-29)

The security audit found that the first pass scrubbed `repo_root`/`out_dir`/`env`/
`cmdline`/`store.path` but copied the audio sub-document verbatim, so a real
capture could still write absolute `/home/...` media paths into a tracked
manifest. `_scrub_audio()` now walks the audio dictionary/array and relativizes
or withholds every string; `route_driver.gd` records `repo_root="."`.

The `#49` residual now also names the non-atomic manifest write
(`FileAccess.open(WRITE)` truncates in place), not only the check-to-use
TOCTOU: a killed run can leave a truncated tracked manifest. Both are recorded
as accepted operator-only Lows with the wrapper `realpath` recheck as the
mitigation for the symlink half.
