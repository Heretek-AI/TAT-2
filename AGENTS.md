# AGENTS.md — operating rules for this repository

Applies to every coding agent working in `<repo>`, whatever the harness
(OpenCode, Claude Code, Codex).

**Default stance: treat the codebase as broken until proven live on `HEAD`.**
Never assume a subsystem works, a test passes, a bug is closed, or a doc is
accurate without running the code and inspecting the live files yourself.
At the start of every session, loop adversarially against `GOALS.md` using
the read-only Steam build
(`$HOME/.steam/steam/steamapps/common/Thick As Thieves/`) and
`docs/reference/clip_20261203_steam_full/clean/` as ground truth.
Current numeric floors live in `tools/gate_ratchet.json` and
`tools/audit_baseline.json` — read them directly rather than trusting prose.

**What this repo is:** a private-use port of the shipped UE 5.5 game
*Thick As Thieves* to Godot, loading real extracted assets alongside tracked
TAT-2 expansion content. `extracted/`, `game/assets/ue/`,
`game/data/generated/`, and `game/.godot/` are git-ignored and must never
be committed or redistributed.

## Audit baseline (Sprint Wave-3 rewrite)

The line-by-line audit under `docs/audit_line_by_line/` (INDEX + 01–08 +
appendices, at `db3ee7f2`) is the verified defect ledger for the current
rewrite branch. Prior agent code/docs are untrusted unless verified there.
The rewrite summary mapping every finding/issue to its fix commit lives at
`docs/REWRITE_SUMMARY.md`. Settled authored contracts the rewrite restored
(do not regress):

- **Parsers fail closed** (`parse_tables.py` counters, usmap required,
  Tier-3 category albedo dropped; Tier-2 ranked binds capped 241/27).
- **Weather has one owner** (`weather_profile.gd`); the sky samples the
  authored `C_Sky_Gradient` + `HorizonFalloff` (no 650× lift, no veil).
- **Loadout is authored** (1 Primary + 2 Secondary + MovementAbility;
  Vistara is a toggle overlay; Dash spends 0 stamina). No "Moth" thief.
- **Free play banks the haul** (KF104); Original = gross-ever-collected.
- **StateTree is shadow-only by PORT_DECISION** (hand FSM ships; #442).

## Where to look first (pointers, not truth)

| Area | Inspect directly |
|---|---|
| Steam parity goals & adversarial loop | `GOALS.md`, `docs/reference/clip_20261203_steam_full/` (`clean/`, `PORT_FINDINGS.md`) |
| Audit ledger & rewrite map | `docs/audit_line_by_line/INDEX.md`, `docs/REWRITE_SUMMARY.md` |
| Rendering, loader, materials, lighting | `game/src/core/`, `docs/FIDELITY_GAPS.md`, latest `docs/reports/` |
| Extraction & data producers | `tools/tat-extract/`, `tools/parse_*.py` |
| Gameplay, AI, UI, mission flow | `game/src/`, `game/tests/` |
| E2E & QA harnesses | `game/tests/e2e/run_e2e_tests.gd`, `build/qa/` |
| Active gate floors & baselines | `tools/gate_ratchet.json`, `tools/audit_baseline.json` |

## Non-negotiable rules

1. **Never commit extracted or derived content.** `extracted/`,
   `game/assets/ue/`, `game/data/generated/`, `build/` artifacts, and
   `game/.godot/` stay untracked. `build/qa/` script sources are tracked;
   PNG/log outputs are not.
2. **Never edit `game/` while a Godot process is running.** Scripts load
   lazily; edit between runs only.
3. **Never weaken, skip, or delete a test to go green.** Fix the root
   cause, or record the defect with live evidence in
   `docs/FIDELITY_GAPS.md`. Changing an expectation requires proof that
   the assertion itself contradicted UE 5.5 ground truth (the Wave-3
   cap-as-level / £0 / veil pins were flipped only with dump/KF evidence
   cited at the pin). Missing gating data is a FAILURE, never a
   SKIP/PENDING pass.
4. **Serialize GPU work.** Headless is the default. Run only one
   Godot/Vulkan capture at a time under Xvfb; never run parallel GPU jobs.
5. **Never hand-edit generated data.** Fix the producer
   (`tools/parse_*.py`) and regenerate via `make normalize`. Commit only
   the producer and consumer code.
6. **Preserve authored UE 5.5 contracts unless marked `PORT_DECISION` /
   `EXPANSION`.** Verify lens/FOV, runtime groups (`blocking_volume`,
   `swinging_doors`, `loot`, `xray_target`, `prep_skyline`,
   `escape_markers`), `GameState` lifecycle/payout contracts, and TAT-2
   expansions directly in source before renaming or altering any consumer.
7. **Native engine binary first.** Use `tools/godot` (falls back to
   Flatpak); `godot` is not on `$PATH`.
8. **One coherent commit per change**, backed by live verification
   output. Ship via PR when `main` rejects direct pushes.
9. **Never fabricate or extrapolate a measurement.** Report only verbatim
   outputs observed on the current `HEAD`; mark anything not run as
   "not verified".

## Verification commands

```bash
make check-fast                 # daily PR gate: script compile + unit tests + make audit
make run                        # native Godot client
make test                       # game/tests/run_tests.gd
make runtime-smoke              # live free-play boot + error scan
make audit                      # fail-closed content + producer/output baseline
make gate-ratchet               # validate gate_ratchet.json, runner bindings, report (+ local final logs if present)
make gates-parallel             # NEW fast parallel gate runner (Wave-3): shard-fanned gates, same verdicts
build/qa/test_perf_guard.sh     # perf-wrapper contract (no GPU)
build/qa/run_final_gates.sh     # full serial gate suite (writes gitignored docs/reports/logs/final/); NEVER wrap in an outer flock
build/qa/run_gates_parallel.sh --list   # print the parallel task table (py/godot/gpu/smoke shards), exit 0
build/qa/run_gates_parallel.sh --only=compile,m2,probe_p1_safe   # subset run; JOBS= for fan-out width

tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"
tools/godot_locked.sh --headless --path game --script res://tests/test_m2_player.gd
tools/godot --headless --path game --script res://probe_leak.gd
tools/godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd
```

**Import cache / fresh worktree check:** If a headless run fails on missing
imported textures or undeclared global `class_name` / autoloads, run
`tools/godot --headless --path game --import` once (touches only gitignored
`.godot/` and local `.uid` sidecars). Note `--check-only` does NOT register
autoloads — use `check_scripts_compile.gd` for whole-tree validation.

**Parallel gates (Wave-3, `make gates-parallel`):** `build/qa/run_gates_parallel.sh`
fans PYTHON-shard producer tests and serialized-lock GODOT probes across JOBS
workers (default `nproc`), GPU captures stay serial under the canonical flock,
and the serial tail (`run_tests` → `e2e_errscan` → `gate_ratchet --require-logs`)
is preserved. Evidence lands in gitignored `docs/reports/logs/final-parallel/`.
**Gate moratorium note:** legacy serial gates (`make check-fast`,
`run_final_gates.sh`) remain under moratorium for Wave-3 integration; the
parallel runner subsets (`--only=`) plus the serialized
`check_scripts_compile.gd` are the sanctioned verification path until the
moratorium lifts at Wave 4. Never wrap self-locking scripts in an outer flock.

## Repo layout

```
game/src/core/        level loader, game data/state, save system, audio, shaders
game/src/player/      player movement, traversal, tools (+ projectiles/fairy)
game/src/ai/          guards, civilians, hearing, StateTree runtime (shadow)
game/src/stealth/     light probe, noise bus, surface resolver
game/src/interact/    doors (swinging + lockpick_table), loot, stashes, clues, escape gates, props
game/src/missions/    mission controller, Den hub (thieves_den_hub.gd), spawns, run clock
game/src/devices/     device layer, security beams, wards, traps, turrets
game/src/ui/          menus, HUD, prep, wardrobe, ledger, settings
game/data/expansion/  tracked TAT-2 expansion content (incl. st_port.json)
game/tests/           unit suites, probes, E2E tiers
tools/                tat-extract (.NET), parse_*.py producers, audit & ratchet scripts
build/qa/             tracked capture, probe, and gate runner scripts
```

## Operational gotchas (verify in source, never assume)

- **Locking:** `build/qa/run_final_gates.sh`, `build/qa/nav_runtime_probe.sh`,
  and `build/qa/runtime_smoke.sh` manage their own lock — wrapping them in
  an outer `flock` can self-deadlock.
- **`export_presets.cfg`:** Godot's `ConfigFile` parser does not treat `#`
  as a comment and can silently drop adjacent keys (such as
  `exclude_filter`). Use `;` and verify with `check_export_presets.gd`.
- **Editor runs:** Opening the visible Godot editor rewrites
  `game/project.godot`. Revert unintended rewrites
  (`git checkout -- game/project.godot`).
- **Assets & texture cap:** Treat `game/assets/ue/Raw` as read-only and
  keep `.gdignore` intact under extracted trees. Re-check
  `make texture-cap-check` / `make desktop-texture-cap` after extraction
  or `make normalize`.
- **Sonar scope:** Sonar checks CI-visible files, not GDScript; GDScript
  floors are enforced by `tools/gate_ratchet.json` and
  `build/qa/run_final_gates.sh`.
- **Material, UI & collision contracts:** Verify directly in code before
  changing: surface material binding vs. `material_override`,
  `own_world_3d` on HUD `SubViewport`s, ESC focus consumption vs. HUD
  pause polling, authored `AggGeom` scale/extent conventions,
  `NavigationLink3D` endpoint setup before tree entry, and payout
  idempotency across all mission end states.

## Parallel worktrees

When splitting work across isolated git worktrees:

- Use `tools/setup_worktree.sh <name>` (or `--hydrate <dir>` for
  Orca/Claude/OpenCode worktrees; pass `--private-data` if the lane runs
  `make normalize`) to symlink `game/assets`, `game/data/generated`,
  `extracted`, and gitignored `tools/bin` (`vgmstream`) and copy
  `game/.godot` for imports.
- Use `tools/godot_locked.sh` instead of bare `tools/godot` in parallel
  workers (shares `/tmp/opencode/tat2-godot.lock`; never wrap
  `run_final_gates.sh`, `nav_runtime_probe.sh`, or `runtime_smoke.sh`).
- Never edit the main checkout from a worker worktree.
- **Treat symlinked `game/data` as read-only for workers.** Running
  `make normalize`, `tools/parse_*.py`, or `make audit-refresh-stamps`
  inside a symlinked worktree mutates the shared main checkout.
  Regenerate data only at merged HEAD (or give a worker a private copy
  of `game/data`).

## Definition of done

For daily PRs, verify live on the branch head:

```bash
git status --short                              # clean, no stray/untracked artifacts
make check-fast                                 # script compile + unit tests + make audit
make gate-ratchet                               # ratchet JSON, runner bindings, and report valid
```

At milestones and baseline waves, also run the full serial gate pipeline
(`docs/reports/logs/final/` stays local and gitignored):

```bash
build/qa/run_final_gates.sh                     # full serial gate run, no outer flock
build/qa/poststamp_gate_ratchet.sh              # capture poststamp after updating floors/report
python3 tools/check_gate_ratchet.py --require-logs  # strict local verification including final logs
```

If a Linux export changed, also verify `make linux-build` and
`make linux-stamp-verify`. Update `docs/FIDELITY_GAPS.md` and
`docs/REWRITE_SUMMARY.md` with verbatim measured outputs only.
