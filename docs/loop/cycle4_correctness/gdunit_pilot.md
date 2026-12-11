# gdUnit4 pilot — cycle4 (lane 09, tooling)

## What was installed

- Absent before: no `game/addons/gdUnit4`. Cloned shallow
  `https://github.com/godot-gdunit-labs/gdUnit4` to
  `/tmp/opencode/gdUnit4-src`; HEAD `74af940` "TASK-1563: Updating the
  Godot versions of the CI matrix (#1564)", plugin.cfg version **7.0.0**,
  MIT licence. Its README compatibility table lists master v7.0.0 for
  Godot v4.7/v4.7.1; project binary is `tools/godot` 4.7.2.stable.
- Installed to `game/addons/gdUnit4/`: `bin/`, `src/`, `plugin.cfg`,
  `plugin.gd`, `runtest.sh`, `runtest.cmd`, `LICENSE` — **1.8M, 275 files**.
  Upstream `addons/gdUnit4/test/` (2.2M of its own fixtures/suites) was
  deliberately excluded; the cmdline runner does not need it.
- `game/project.godot`: **unchanged** (no diff). Headless runs use
  `GdUnitCmdTool.gd` directly (upstream `documentation/doc/_advanced_testing/cmd.md`,
  "Headless Mode": `godot --headless --path . -s -d --remote-debug
  tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://test`).
  The editor plugin (`res://addons/gdUnit4/plugin.cfg`) is therefore NOT
  registered; enabling it is optional editor UX and would need the
  `--import` editor pass to rewrite `project.godot`. CI must not depend on it.

## Pilot suite

`game/tests/gdunit/test_hearing_port_tags.gd` (4 cases, pure static data —
`src/ai/hearing_data.gd` `PORT_TAG_TO_STIM`, no world/physics, not an
active-lane file):

- `gramophone` -> `AI.Stim.Hearing.Device.Phonograph`, severity Light,
  behaviour short, max_range 20.0 m (authored 2000 cm).
- `break` -> `AI.Stim.Hearing.BreakObject.Default`, severity Heavy,
  behaviour long, max_range 25.0 m (authored 2500 cm).
- Case-insensitivity; legacy tags (`guard_alert`, `smoke`) stay unmapped.

Run (serialized, per repo rules):

```bash
tools/godot_locked.sh --headless --path game \
  --script res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://tests/gdunit/test_hearing_port_tags.gd
```

Prerequisite: one `tools/godot_locked.sh --headless --path game --import`
after install (registers the addon's `class_name`s in `.godot/` cache).

Results on HEAD `08415d5b` (median lane-09 run):

- PASS: `Statistics: 4 test cases | 0 errors | 0 failures | 0 flaky |
  0 skipped | 0 orphans | PASSED`, `Exit code: 0`.
- Discrimination proof: scratch copy with expected tag mutated to
  `AI.Stim.Hearing.Device.WrongMutated` -> `test_gramophone... FAILED`,
  `Statistics: 1 test cases | 0 errors | 1 failures ... FAILED`,
  `Exit code: 100`. Scratch copy deleted; committed suite is the correct one.
- gdstyle: `/tmp/opencode/bin/gdstyle check
  game/tests/gdunit/test_hearing_port_tags.gd` -> "1 file checked, no
  issues found."

Side effects to know about:

- GdUnit writes `game/reports/report_N/` (XML+HTML) on every run — gitignore
  it (or pass `-rd` to a gitignored dir) before wiring into gates.
- `HearingData` emits its pre-existing 5-anomaly `push_warning` on first
  load in any headless run; gdUnit reports it but does not fail on it.

## Wiring into `build/qa/run_gates_parallel.sh` (spec for lane 08 — not edited here)

The runner fans out via `add_task <shard> <name> <timeout> <expect-regex>
<cmd>` (line ~135) and selects subsets with `--only=`. Add one GODOT-shard
task after the existing probe tasks:

```bash
add_task godot gdunit_pilot 180 "R:Exit code: 0" \
  "flock \$LOCK \$GODOT --headless --path game --script res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests/gdunit"
```

Notes for 08:

1. `-a res://tests/gdunit` (directory) so future suites are picked up
   automatically; keep new suites headless-safe (no rendering/physics-world
   deps), or split display suites into a separate xvfb task.
2. Fail-fast is the default (`-c` continues); for a gate, default abort +
   non-zero `Exit code: 100` on failure is the desired signal. The
   expect-regex above keys on `Exit code: 0`, same style as other tasks.
3. Add `game/reports/` to `.gitignore` (or `-rd build/qa/gdunit-reports`).
4. The `--import` prerequisite runs once on a fresh checkout/worktree
   (the runner's `compile` task already imports via `check_scripts_compile`,
   but a gdunit-only `--only=gdunit_pilot` run needs it — either depend on
   `compile` or add an import step to the gdunit task).
5. Do NOT enable the gdUnit4 editor plugin in `project.godot` for CI;
   headless cmdline works without it.
