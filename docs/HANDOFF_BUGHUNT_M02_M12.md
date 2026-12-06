# Handoff for OpenCode: bug-hunt M02–M12

Written 2026-12-06 when the Gemini quota ran out. Nothing below was re-run after writing. Re-verify live before trusting it.

## Done (merged)
- Batch D is merged as PR #392. `main` and `origin/main` are at `a2a7906f`.
  - Gate runs reported 72/72 gates `exit=0` on `84d35ccb`.
  - M01 baseline reported: `compile 323/0`, `p3_string_audit invented=105`, `gate_manifest orphans=0`.
- M02 is merged as PR #393, squash commit `7b3981b3` on `main` (issues #353, #358, #366, #367 closed).
  - Gate-1 (orchestrator, serialized): `scripts checked: 324, broken: 0`; `M02_SUMMARY: fails=0 checks=26`; `p3_string_audit invented=105`; `gate_manifest orphans=0 PASS`; `make check-fast` EXIT 0 (`SUMMARY: fails=0`, `AUDIT PASS`); `make gate-ratchet` EXIT 0 (`GATE_RATCHET: PASS`).
  - Review: 20 threads (15 round-1 + 5 CodeRabbit round-2) all resolved root-cause; GraphQL recheck `unresolved=0` before merge. Round-2 strengthened box-winding check exposed a real `_append_box` winding defect (12/12 outward-cross tris), fixed in producer.
  - Caveat (backlog, not M02): per-site vault `require_variant` is absent from generated `devices_runtime.json` (0/12 vault records), so dedup picks closed-in-quest / open-in-free-play by policy; producer emission needs a `parse_devices`/`parse_tables` change + `make normalize` on the main checkout.
- Open PRs: none at time of writing (re-verify live).

## In flight at time of writing (historical snapshot — UNCOMMITTED, unverified then)
Current branch is `feat/bughunt-p1-core`, at the same commit as `main`. The working tree holds two implementers' edits. Neither has been compiled or tested, and no Godot run happened. The M02 completion update appended to its entry below supersedes this snapshot for M02 only; M03 remained partial at that snapshot.

- **M02 (partial in the historical snapshot above; completed later — see completion update in its entry)** touches:
  - `game/src/core/collision/authored_collision.gd`
  - `game/src/ai/hearing_occlusion.gd`
  - `game/src/devices/vault_door.gd`
  - `game/src/devices/device_layer.gd`
  - `game/tests/test_hearing_wave3.gd`
  - `game/tests/test_bughunt_m02_geom_vault.gd` (new). Completion update (after the snapshot above): registered in `game/tests/run_tests.gd` as row 192, `M02_SUMMARY: fails=0` — M02 completed on branch `feat/bughunt-m02`, PR #393
- **M03 (partial)** touches:
  - `game/src/core/xray_overlay.gd`
  - `game/src/player/thief_character.gd`
  - `game/src/missions/mission_controller.gd`
  - `game/src/ai/guard_ai.gd`
  - `game/src/ai/reaction_roles.gd`
  - The planned M03 test `game/tests/test_bughunt_m03_states_zipwire.gd` does not exist yet.
- Both implementers were killed by the quota error. Review `git diff` per file. Either finish each milestone or `git stash` it.
- Untracked, deliberately not committed yet:
  - `docs/IMPLEMENTATION_PROMPT_BUGHUNT_353_391.md`
  - `docs/PROMPT_AGY_HYDROGEN_FINAL_REMEDIATION.md`

## Remaining work
The plan is `docs/IMPLEMENTATION_PROMPT_BUGHUNT_353_391.md`. It has 12 milestones covering issues #353–#391 plus #98, #239, #254 and #313.

- M01 is done.
- M02 is complete (see completion update above) and is no longer remaining work. M03 is partial (see above).
- M04–M12 have not been started.
- Teamwork's `SPEC.md` and `PEERS.md` live under `$HOME/.gemini/antigravity-cli/brain/446ac14f-dfb2-4f69-a958-7b81caa2c42d/scratch/.agents/teamwork/` (machine-local; do not commit literal paths). They are read-only reference. Do not rely on them over the repo.

## Rules (from AGENTS.md)
- Check `pgrep -a -i godot` is empty before editing `game/`, and run only one Godot or GPU job at a time.
- Use `tools/godot`.
- Every new `game/tests/*.gd` must be registered in `game/tests/run_tests.gd`, so `gate_manifest.py` reports `orphans=0`.
- Keep every `UIStrings` / `InputGlyphs` call on a single source line. `p3_string_audit.py` allows `invented <= 112`; the current value is 105.
- Keep tracked files free of `/home/<user>/` paths.
- Never weaken, skip or delete a test, and never add `NOSONAR`.
- Never run `make normalize` in a symlinked worktree.
- Do not wrap `run_final_gates.sh` in an outer `flock`.
- Use explicit staging, one PR per milestone with `Closes #N`, and resolve the PR threads.

## Per-milestone checks
```
tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"   # broken: 0
python3 build/qa/w9/p3_string_audit.py
python3 build/qa/gate_manifest.py
make check-fast && make gate-ratchet
```
Per `AGENTS.md`, the full serial gate pipeline (`build/qa/run_final_gates.sh`, `build/qa/poststamp_gate_ratchet.sh`, `python3 tools/check_gate_ratchet.py --require-logs`) runs at milestones; per-milestone daily PRs verify with `make check-fast` + `make gate-ratchet` above, and the full pipeline runs once at the end, in M12 (no outer `flock`).

## Suggested order
1. M03: finish, write its test, register it, run the checks, PR. (M02 is done — see completion update above; do not redo it.)
2. M04, M06, M07, M08, M09, M11.
3. M05 and M10. M10 needs serialized Xvfb GPU captures for #239, #313 and #356, compared against `docs/reference/clip_20261203_steam_full/`. Mark anything you could not capture as "not verified".
4. M12: the final gates and docs.

Teamwork's quota should reset around 20:20 local time, so the team can resume then. This handoff is the fallback.
