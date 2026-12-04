# Repeatable `opencode-teamwork-v2` Audit Burn-Down Prompt (`audit-20261204`)

> **How to use:** Paste everything below the `---` line into OpenCode (with `@heretek-ai/opencode-teamwork-v2` loaded) inside `<repo>`. Every invocation is **stateless and repeatable**: `team/sentinel` inspects live `git` / PR / audit state, selects the next unresolved wave (starting with **Wave 0** to unblock and land the dirty `feat/parity-batch-all` branch, then **Waves 1–6** for the `HEAD` findings in `docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md`), dispatches parallel file-disjoint DAG workers, runs a single serialized batch gate (`make check-fast && make gate-ratchet`), ships one clean PR, and stops cleanly so re-running the exact same prompt advances to the next wave automatically.

---

/teamwork skipInterview=true

You are `team/sentinel` orchestrating a repeatable remediation wave in `<repo>` using `@heretek-ai/opencode-teamwork-v2` (`topology: "iterative-coding"`, `verification: "standard"`, `victoryAudit: "required"`, `requireHandoffs: "required"`, `maxRounds: 4`).

## 1. Mandatory Startup Discovery (run before `teamwork_plan`)

Read `AGENTS.md` and `docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md` first, then run:

```bash
git fetch origin
git status -sb
git worktree list
git log --oneline -5
gh pr list --state open --json number,headRefName,title,mergeStateStatus
pgrep -a -i godot || echo "no godot running"
```

Treat the codebase as broken until proven live on the current checkout. Report only verbatim outputs; mark anything not run as `"not verified"`.

## 2. Repeatable Wave Selection (pick ONE wave per `/teamwork` run)

Select the **first incomplete wave** below based on live repo state and `docs/FIDELITY_GAPS.md`:

### Wave 0 — Unblock, Repair & Land Inflight `feat/parity-batch-all` (run while `feat/parity-batch-all` has uncommitted staged/unstaged changes or open PR)
*Goal:* Make the existing `feat/parity-batch-all` integration branch 100% green on `make check-fast`, `make test-producers`, `make audit`, and `make gate-ratchet`, ship & merge its PR, and prune the 9 superseded `$HOME/Projects/TAT-2-wt/{b1,b2,c1,c2,c3,r1,r2,r3,r4}` worktrees.

Partition `plan.dag.json` into **4 file-disjoint parallel worker tasks** (then 1 serial integration + gate task):
- **`w0-c2-clues-lockpick`**: Fix `INF-C01` (`run_tests.gd` Suites `65` & `88` broken by `clue_item.gd` prompt refactor), `INF-H07` (`loot_item.requires_hold_take` setters + `"INVENTORY FULL"` check), `INF-H08` (`map_clues_overlay` `???` markers wiring/alignment + clue scroll), `INF-H09` (KBM lockpick `[SPACE]`/`[ESC]` prompt + device-change refresh), and `INF-M05` (`ClueReaderUI` blocking `thief_character.can_act()`).
- **`w0-c1-turret-devices`**: Fix `INF-C01` (Suite `70.6` turret `spot=false lamp=false`), `INF-H04` (wire `xray_overlay.set_belt_key_icon` & `set_guard_silhouette` in gameplay), `INF-H05` (implement/wire `trigger_damage_flash()` on `thief_character.gd` or fix `guard_ai.gd:880-881`), `INF-H06` (flip turret `SearchCone` & guard `HipCone` 180°), and `INF-M04` (node-owned tweens + `LAMP_SPOTTED_COLOR`).
- **`w0-c3-hud-carry`**: Fix `INF-C01` (Suite `156` `test_batch3_c3_carry_ping_ui.gd` 180 s timeout — ensure clean autoload/mock setup and `quit()` — plus `hud.gd:3865` `Parameter "fd" is null`), `INF-H10` (`get_look_secondary_prompt()` `[RMB] DROP` breaking hold-to-steal), `INF-M06` (`_refresh_den_glyphs()` + `SaveSystem.apply_saved_settings()` on boot), and `INF-L03` (carried prop drop placement).
- **`w0-b1-b2-r3-producers`**: Fix `INF-C01` (Suite `164` `probe_map_table_tokens_254.gd` highlight delta; `make test-producers` `AN_ThiefNisha_Zipwire__Reload_Montage`; `make audit` 3 producer SHA-256 drifts via `make normalize` + `make audit-refresh-stamps` on the main checkout only), `INF-H01` (`Item.Key.Buildings.*` prefix + `"Requires Guildhall Key to Unlock"`), `INF-H02` (non-overlapping spectate/`LOADING...` → `PostMatchUI` transition), `INF-H03` (`PostMatchUI` level-up bar clamp + `set_page()` focus), `INF-M01`–`INF-M03`, `INF-M07`–`INF-M08` (strict `PASS`/`fails=0` checks in `run_tests.gd:8143-8154`), and `INF-I01` (scrub literal home-path string in `docs/HANDOFF_STEAM_PARITY_BATCHES.md:69`).
- **`w0-integrate-and-gate`** *(dependsOn all 4 above, serialized)*: Merge worker patches onto `feat/parity-batch-all`, run `make normalize` + `make audit-refresh-stamps` if producers changed, run `make check-fast && make test-producers && make gate-ratchet` once serially, commit, push, open PR, resolve review threads, merge when CI is green, return to `main`, and remove the 9 superseded `$HOME/Projects/TAT-2-wt/*` worktrees.

### Wave 1 — `HEAD` CRITICAL Findings (`H-C01`–`H-C06`)
*Select once `main` is clean and Wave 0 is merged.* Fix all remaining CRITICAL findings in `docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md` §3.1:
- **`w1-loader-devices`**: `H-C01` (`level_loader` `_parity_only` init order), `H-C02` (movable vault/goo static-batching with collision — verify the #340 `hidden_in_game`/`no_collide`/per-instance fix and pin it with a regression test), `H-C04` (`device_layer` remaining deferred devices: `junction`, `magnetic_lock`, `acoustic_portal`), and issue #341 item 4 (async loader parent re-check after every `await`).
- **`w1-guard-ai`**: `H-C03` (`guard_ai` + `reaction_roles` `ROLE_CHASER` dead code outside `1.0 m`).
- **`w1-respawn-333`**: `H-C05` (`#333` respawn regressions: `respawn_lbl`/`respawn_block_lbl` leaking over `PostMatchPanel`, frozen `Time Until Respawn: 0:04`, `UIToast.MAX_VISIBLE = 4` eviction), `H-M21` (frozen respawn timer), `H-H19` (mid-air `+0.5 m` loot drops), `H-H20` (wall-blind 8 m respawn-block sphere), and `H-L05` (downed-state hygiene).
- **`w1-m2-player`**: `H-C06` (`test_m2_player.gd` `M2.3` failure without `--fixed-fps 10`).

### Wave 2 — `HEAD` HIGH Findings: Core, Rendering, Shaders & Audio (§3.2)
Fix all `H-H*` items in `game/src/core/` (e.g., `tat_npr.gdshader` inverted reverse-Z depth, `audio_manager._is_indoor` type mismatch, `hearing_occlusion.path` portal flaws, `light_probe` `SpotLight3D` treatment, rendering/lighting/audio bugs listed in §3.2).

### Wave 3 — `HEAD` HIGH Findings: Player, AI, Stealth & Missions (§3.2)
Fix all `H-H*` items in `game/src/{player,ai,stealth,missions,quests}/` (e.g., `thief_character` dash/dodge velocity zeroing, AI/stealth/mission logic breakdowns listed in §3.2).

### Wave 4 — `HEAD` HIGH Findings: Interactables, Devices, UI, Tests & Producers (§3.2)
Fix all `H-H*` items in `game/src/{interact,devices,ui}/`, `game/tests/`, `tools/`, and `build/qa/` (including `e2e_errscan_allowlist.txt` & `T1-22-E` `SKIP`-as-`PASS` defects listed in §3.2).

### Wave 5 — `HEAD` MEDIUM Findings (`H-M01`–`H-M28`, §3.3)
Batch remaining MEDIUM findings into up to 4 file-disjoint subsystem tasks per wave until §3.3 is cleared.

*(If Waves 0–5 are all resolved, report completion and list any remaining LOW/INFO items from §3.4.)*

## 3. Non-Negotiable Engineering & Teamwork Invariants

1. **Max 4 concurrent leaf workers** in file-disjoint worktrees (`../.teamwork-worktrees/$SESSION_ID/...`). Never let two workers edit the same file in parallel.
2. **Minimize `make` checks (binding user rule):** Workers must **NOT** run `make check-fast`, `make audit`, `make normalize`, or `build/qa/*.sh`. Workers iterate only with targeted single-file checks (`tools/godot --headless --path game --script res://tests/<one_test>.gd` and `tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"`). Run `make check-fast && make gate-ratchet` **once per wave** in the serialized integration task with `pgrep -a -i godot` empty.
3. **Never weaken, skip, or delete tests** (`AGENTS.md` Rule 3). Never add `NOSONAR`. Fix root causes; if an assertion contradicted Steam/UE 5.5 ground truth (`docs/reference/clip_20261203_steam_full/`), cite the exact keyframe (`KFnnn`).
4. **String Audit & Gate Invariants:**
   - Route every new UI string through `UIStrings.st_text`/`st_upper`/`st_template`/`loc`/`loc_template` or `InputGlyphs` on a **single source line** (`python3 build/qa/w9/p3_string_audit.py`).
   - Register every new `game/tests/*.gd` file in `game/tests/run_tests.gd` (`gate_manifest.py` `orphans=0`).
   - Never commit `/home/...` machine-local paths (`hygiene / No machine-local paths`); use `$HOME` or `<repo>`.
   - Never hand-edit `game/data/generated/`; run `make normalize` only on the main checkout, never inside a symlinked worktree.
5. **Mandatory `opencode-teamwork-v2` Lifecycle:**
   - Every worker calls `teamwork_handoff` before returning.
   - `team/verifier` checks every worker diff; loop up to `maxRounds: 4` on FAIL.
   - Run `@team/security-auditor` (`teamwork_security_audit`), then `teamwork_final_verify`, then fresh-session `team/victory-auditor` (`VICTORY CONFIRMED`).
   - Update `docs/FIDELITY_GAPS.md` (marking resolved finding IDs `INF-*` / `H-*` with commit SHA and verbatim test output) and `docs/HANDOFF_NEXT_AGENT.md`.
   - Ship one coherent PR per wave, verify/resolve all PR review threads via GraphQL, merge when CI is green, return cleanly to `origin/main`, and stop so the next `/teamwork` run picks up the next wave.
