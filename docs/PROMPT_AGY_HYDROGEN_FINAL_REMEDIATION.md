# Antigravity `/teamwork` Final Remediation Prompt (Gemini 4 Hydrogen)

> **How to use:** Switch Antigravity's model to **Gemini 4 Hydrogen**, ensure `<repo>` is on clean `main`, and paste everything below the `---` line into chat. It starts with `/teamwork [skip-interview]` so the team jumps straight into execution without re-interviewing. Every batch is engineered with **small, file-disjoint tasks (`≤ 3` files per worker)**, explicit `file:line` targets, single-test inner-loop verification, and **one serialized gate per batch** so Gemini 4 Hydrogen executes cleanly without drift.

---

/teamwork [skip-interview]

Execute the post-Wave-5 final remediation and milestone sign-off in `<repo>` on `main` (Waves 0–5 `#340`, `#342`, `#345`, `#347`, `#349`, `#350`, plus `#344` are already merged; `#334`–`#338` and `#346` are already closed; all stale worktrees are pruned).

> **Historical status (verified against `docs/FIDELITY_GAPS.md`):** Batch B (`#341`/`#343`/`#348`), Batch C (Audit LOW `H-L01`–`H-L10` + Wave 5 carried), and the Batch D 72-gate sign-off (`84d35ccb`) are COMPLETED historical work — merged, with their test suites registered in `game/tests/run_tests.gd`. Do NOT re-implement them. Before dispatching any worker, verify on clean `main` whether any Batch B/C/D item remains unfixed; dispatch only for a verified remainder, and treat the batch sections below as reference history, not pending task lists.

Follow `AGENTS.md` strictly:
- Treat the codebase as broken until proven live on `HEAD`.
- Never weaken, skip, or delete a test (`AGENTS.md` Rule 3). Never add `NOSONAR`.
- Never commit `extracted/`, `game/assets/ue/`, `game/data/generated/`, `build/` outputs, or `game/.godot/`, and never commit `/home/...` machine-local paths (`hygiene / No machine-local paths`).
- Never hand-edit `game/data/generated/`; run `make normalize` only on the main checkout, never inside a symlinked worktree.
- **Minimize `make` checks during worker iteration:** Workers must NOT run `make check-fast`, `make audit`, or `build/qa/*.sh`. Workers run only single-file headless tests (`tools/godot --headless --path game --script res://tests/<one_test>.gd`) and `tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"`, always checking `pgrep -a -i godot` is empty first.
- Every new UI string must route through `UIStrings.st_text`/`st_upper`/`st_template`/`loc`/`loc_template` or `InputGlyphs` on a **single source line** (`python3 build/qa/w9/p3_string_audit.py`).
- Every new `game/tests/*.gd` file MUST be registered in `game/tests/run_tests.gd` (`gate_manifest.py` `orphans=0`).
- Only the orchestrator writes to GitHub (branches, PRs, merges, issue comments). Keep leaf workers strictly file-disjoint (max 3 workers per batch).

## Batch B — Wave 0–3 Review Follow-Up Issues (`#341`, `#343`, `#348` remainder) → 1 PR

Branch `feat/final-remediation-batch-b` from `origin/main`. Read full issue bodies first via `gh issue view 341`, `gh issue view 343`, and `gh issue view 348` to confirm which checkboxes are still unfixed on live `HEAD`.

Dispatch **3 file-disjoint workers**:

1. **Worker B1 (`#341` — Player Vision Overlay & Clue-Reader Gate)**
   - **Owned files:** `game/src/player/thief_character.gd`, new `game/tests/test_followup_341.gd`
   - **Tasks:**
     - Fix `_update_thief_vision`: on disable, clear the guard silhouette overlay **before** restoring the category `thief_vision_highlight` overlay (or give one component sole ownership of `material_overlay` for guards) so guards never retain a red overlay after disable. Add an enable → disable → enable cycle test.
     - Fix `_physics_process` clue-reader movement gate so player movement/physics respect the open clue reader consistently with `can_act()`.
     - Check any remaining items in `gh issue view 341`.

2. **Worker B2 (`#343` — Async Level Abort & KO Loot Ceiling Grounding)**
   - **Owned files:** `game/src/core/level_loader.gd`, `game/src/missions/mission_controller.gd`, new `game/tests/test_followup_343.gd`
   - **Tasks:**
     - Add an abort/cancellation flag or parent/result validity check on `level_loader.load_sublevels_async` + `mission_controller` caller so freed-parent partial results never continue into player/guard/loot/escape setup.
     - Fix `mission_controller._spawn_dropped_loot` → `_ground_spawn_node` so KO loot under a low ceiling (`y=1.90–1.95 m`) uses a downward raycast from player height (`~y=0.5–1.0 m`) instead of `y=2.0 m` and never snaps onto the ceiling top.
     - Address all remaining checkboxes in `gh issue view 343` (chaser cache, KO hold/astral, M2 convergence).

3. **Worker B3 (`#348` remainder — Hearing Portal Edges, Spotlight Cache & Dash/Dodge)**
   - **Owned files:** `game/src/ai/hearing_occlusion.gd`, `game/src/ai/guard_ai.gd`, new `game/tests/test_followup_348.gd`
   - **Tasks:**
     - Read `gh issue view 348` and check live code on `HEAD` for each unchecked item: `MAX_PORTAL_PASSES` exhaustion (do not return `clear=true` without checking the remaining segment; fix 9-vs-8 off-by-one and record `stats().fail_open`), `PORTAL_ADVANCE_M` thin-geometry `<5 cm` wall check, door-state acoustic check, spotlight cache, and any remaining test-strength items.

4. **Batch B Serialized Integration & Delivery (Orchestrator):**
   - Register `test_followup_341.gd`, `test_followup_343.gd`, `test_followup_348.gd` in `game/tests/run_tests.gd`.
   - With `pgrep -a -i godot` empty, run once:
     ```bash
     python3 build/qa/w9/p3_string_audit.py
     make check-fast
     make test-producers
     make gate-ratchet
     ```
   - Update `docs/FIDELITY_GAPS.md` and `docs/HANDOFF_NEXT_AGENT.md` with verbatim outputs.
   - Commit, push, open PR (`Closes #341`, `Closes #343`, `Closes #348`), resolve any review threads, squash-merge when CI is green, and return to `origin/main`.

---

## Batch C — Audit LOW Cleanup (`H-L01`–`H-L10`) & Wave 5 Carried Items → 1 PR

Branch `feat/final-remediation-batch-c` from updated `origin/main`. Read `docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md` §3.4 (`H-L01`–`H-L10`) and `docs/HANDOFF_NEXT_AGENT.md:59-63`.

Dispatch **3 file-disjoint workers**:

1. **Worker C1 (Input Glyph Bypasses `H-L06`, `H-L08`, `H-L09`)**
   - **Owned files:** `game/src/interact/lockable_door.gd`, `game/src/interact/swinging_door.gd`, `game/src/interact/loot_container.gd`, `game/src/interact/loot_inventory.gd`, `game/src/interact/loot_stash.gd`, `game/src/interact/clue_item.gd`, `game/src/interact/world_pickup.gd`, `game/src/devices/power_source.gd`, `game/src/quests/npc_clue_actor.gd`, new `game/tests/test_low_glyphs_c1.gd`
   - **Tasks:** Replace all remaining hardcoded KBM `"[E]"`/`"[F]"` prompt prefixes with `InputGlyphs.prompt(...)` / `InputGlyphs.bracket(...)` on single source lines so `p3_string_audit.py` stays green.

2. **Worker C2 (Dead Code & State Hygiene `H-L01`–`H-L05`, `H-L07`, `H-L10`)**
   - **Owned files:** `game/src/core/game_state.gd`, `game/src/core/vfx_manager.gd`, `game/src/core/tat_beam.gdshader`, `game/src/core/tat_storefront_decal.gdshader`, `game/src/ai/civilian_npc.gd`, `game/src/player/thief_character.gd`, `game/src/ui/hud.gd`, `game/src/interact/ladder_truck.gd.uid`, new `game/tests/test_low_hygiene_c2.gd`
   - **Tasks:**
     - `H-L05`: Reset `staggered`, `stagger_active`, `_interact_hold_sec`, `astral_active` in `thief_character._enter_downed()`.
     - `H-L07`: Add `astral_active` noise suppression in `civilian_npc._on_noise_record` matching `guard_ai.gd`.
     - `H-L01`–`H-L04`, `H-L10`: Remove verified-dead shader uniforms (`tat_beam.gdshader`, `tat_storefront_decal.gdshader`), clean dead HUD compat stubs only where zero tests reference them (check with `rg` first!), and ensure `ladder_truck.gd.uid` exists.

3. **Worker C3 (Wave 5 Carried Items)**
   - **Owned files:** `game/src/devices/ward_zone.gd`, `game/src/devices/security_turret.gd`, new `game/tests/test_carried_devices_c3.gd`
   - **Tasks:** Complete `ward_zone.gd` activation wiring and turret searchlight cone polish noted in `docs/HANDOFF_NEXT_AGENT.md:59-63`.

4. **Batch C Serialized Integration & Delivery (Orchestrator):**
   - Register the 3 new test suites in `game/tests/run_tests.gd`.
   - With `pgrep -a -i godot` empty, run once:
     ```bash
     python3 build/qa/w9/p3_string_audit.py
     make check-fast
     make test-producers
     make gate-ratchet
     ```
   - Update `docs/FIDELITY_GAPS.md` and `docs/HANDOFF_NEXT_AGENT.md`.
   - Commit, push, open PR, resolve any review threads, squash-merge when CI is green, and return to `origin/main`.

---

## Batch D — Full 72-Gate Milestone Sign-Off & Backlog Triage

On clean `main` (with `pgrep -a -i godot` empty, NEVER wrap `run_final_gates.sh` in an outer `flock`):

```bash
build/qa/run_final_gates.sh
build/qa/poststamp_gate_ratchet.sh
python3 tools/check_gate_ratchet.py --require-logs
```

- Write `docs/reports/wave6-final-remediation-20261205.md` with verbatim measured outputs (mark `make run` as `"not verified"` if no human watcher is present).
- Update `docs/FIDELITY_GAPS.md` and `docs/HANDOFF_NEXT_AGENT.md` (and `tools/gate_ratchet.json` floors if cleanly raised).
- Post concise status comments on older R3/visual backlog issues (`#276`, `#277`, `#279`, `#262`, `#264`, `#284`, `#91`) summarizing what Waves 0–6 already landed vs. what remains. Do NOT implement those R3 features in this pass.
- Ship the final sign-off docs/ratchet PR, merge when CI is green, prune all worktrees, and confirm `git status -sb` is clean on `main...origin/main`.
