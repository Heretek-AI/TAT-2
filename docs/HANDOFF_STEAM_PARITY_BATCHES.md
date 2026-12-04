# Handoff — Steam Full-Mission Parity Burn-Down (batches 1–3) — 2026-12-03 22:20 EST

Written because the Antigravity/Teamwork run hit its usage quota (resets ~3 h later). This is the
authoritative state for OpenCode to finish. Read `AGENTS.md` first; it still binds everything here.
Companion docs (read before touching code):

- `docs/reports/audit-20261203-steam-full-mission.md` — 60-item HAVE/WRONG/MISSING audit with `file:line` citations.
- `docs/reference/clip_20261203_steam_full/PARITY_SPEC.md` — **the engineering spec for Batches 2 and 3** (48 KB, per-lane files, strings, tests, gates). Untracked in this checkout, paths sanitised to `$HOME`. Commit it with the first batch PR.
- `docs/reference/clip_20261203_steam_full/{BREAKDOWN,PORT_FINDINGS,KEYFRAME_INDEX}.md` + `clean/KF001-KF110.jpg` — ground truth (video wins over any doc).
- `docs/PROMPT_OPENCODE_STEAM_FULL_PARITY.md` — the repeatable per-issue prompt (still valid, but this handoff supersedes its queue order because Batch 1 is done).

## 0. User preferences for this run (binding)

1. **Minimise `make` checks.** Do NOT run `make check-fast` / `make gate-ratchet` per edit. Iterate with single-file `tools/godot --headless --path game --script res://tests/<one_test>.gd` and `tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"`. Run the full `make check-fast && make gate-ratchet` **once per batch, serialized, right before opening/updating the PR**.
2. Parallelise via worktrees; batch into few PRs to cut gate waiting. Merge when CI + gates are green and branch rules allow, then rebase the remaining batches.
3. Only the orchestrator writes to GitHub. Workers stay in their own worktree. Max 4 concurrent leaf workers. Never run two Godot/Vulkan processes at once (`pgrep -a -i godot` must be empty before any Godot run).
4. Never weaken/skip/delete a test; never hand-edit `game/data/generated/`; never commit `extracted/`, `game/assets/ue/`, `build/` artifacts. Report only verbatim command output; mark anything not run as "not verified".

## 1. Live state (verified 22:21 EST)

| Item | State |
|---|---|
| `main` | `daad6d82` (= `origin/main`), contains merged #329–#332 |
| **Batch 1 / #333** | **DONE, awaiting merge.** Branch `feat/steam-parity-333` @ `9b43a585` pushed → **PR #339 OPEN**. Passed locally: `make check-fast` + `make gate-ratchet` (276 scripts / 0 broken, `SUMMARY fails=0`, `test_steam_parity_333.gd` 27 checks, UI_STRINGS GATE PASS, AUDIT PASS, GATE_RATCHET PASS). CI on #339: all required checks pass; only `CodeRabbit` was `pending`; `mergeStateStatus=UNSTABLE`, no review decision. |
| Main checkout `$HOME/Projects/TAT-2` | on `feat/steam-parity-333`, clean except untracked `docs/reference/clip_20261203_steam_full/PARITY_SPEC.md` and this file |
| Worktrees `$HOME/Projects/TAT-2-wt/{b1,b2,c1,c2,c3}` | branches `feat/steam-parity-{b1,b2,c1,c2,c3}`, **all at `9b43a585` with NO commits and clean trees — except c2** |
| **c2 partial work** | `$HOME/Projects/TAT-2-wt/c2/game/src/ui/map_clues_overlay.gd` — **815 lines, untracked, uncompiled, unwired, untested.** Treat as a draft: read it, compile it, wire it, test it, or rewrite. Do not assume it is correct. |
| Open parity issues | #334 #335 #336 #337 #338 #278 (all open). #333 closes when #339 merges (PR body should say `Closes #333`; verify). |
| Teamwork run `276659a5-…` | dead (429). Its 5 lane implementers produced nothing committed. Do not wait on them. |

Note the worktree branches were created off `9b43a585` (Batch 1 head), not `main`, so each already contains the #333 changes. After #339 squash-merges, rebase them: `git rebase --onto origin/main 9b43a585 <branch>` (the #333 commit is the only extra commit; the squash makes a plain rebase conflict).

## 2. Step-by-step plan

### Step A — land Batch 1 (do first, ~minutes)
```bash
cd $HOME/Projects/TAT-2
git fetch origin && git status -sb && pgrep -a -i godot || echo "no godot"
gh pr view 339 --json reviewDecision,mergeStateStatus,statusCheckRollup
gh api graphql -f query='{repository(owner:"Heretek-AI",name:"TAT-2"){pullRequest(number:339){reviewThreads(first:50){nodes{id isResolved path line comments(first:1){nodes{author{login}body}}}}}}}'
```
Fix any CodeRabbit/OCR threads (verify each against current code before resolving; reply + `resolveReviewThread` via GraphQL). When all required checks green and 0 unresolved threads: `gh pr merge 339 --squash --delete-branch`. Then `git checkout main && git pull --ff-only`.

### Step B — start Batches 2 and 3 in parallel from fresh `origin/main`
Per `PARITY_SPEC.md`: Batch 2 = lanes B1 (#334+#278) and B2 (#335), file-disjoint, merged into **one** PR `feat/steam-parity-batch-2`. Batch 3 = lanes C1 (#337), C2 (#336), C3 (#338) → **one** PR `feat/steam-parity-batch-3`, **branched after Batch 2 merges** because `guard_ai.gd`, `hud.gd`, `swinging_door.gd`, `mission_controller.gd`, `run_tests.gd` overlap. You may still implement Batch 3 lanes in their worktrees now (rebase later); only the PR/gate step is serialized.

Reset each worktree onto main after Step A: `git -C $HOME/Projects/TAT-2-wt/<lane> rebase --onto origin/main 9b43a585 feat/steam-parity-<lane>`. Worktree setup rules (AGENTS.md): symlinks for `game/assets`, `game/data/generated`, `extracted`, `tools/bin` are read-only; `game/.godot` copied; never `make normalize` inside them.

### Lane contents (details, keyframes, exact strings, test names are in `PARITY_SPEC.md` §2–§3)

- **B1 — #334 + #278:** wire `GameState.has_stolen_key()` (currently **0 callers**, `game_state.gd:680-712`) into key-only doors and vault doors; `Already Have Key` on duplicate guard pickpocket (`guard_ai.gd:2538-2565`); `Requires {Key} to Unlock` / `Unlock with Key` / `Locked.Vault.IncorrectKey` via `ST_Lockpicking`; new `game/src/devices/vault_door.gd` (spin wheel ~1.2 s then slide, `slide_seconds=8.0`, emits `GameState.vault_opened`, VO `opening_vault`) and `game/src/devices/goo_pipe.gd` (valve, `auto_off_seconds=7`, 3-blob bursts every 2.5 s, spawns `SlipPuddle`); register both in `device_layer.gd._make_device`, remove their `device_deferred`, and update `run_tests.gd` suite 70.9 (junction stays deferred). Evidence: KF047, KF082, KF086, KF094–096, KF110.
- **B2 — #335:** `2ND FLOOR EXIT MM:SS` red timer instead of invented `"DOOR MM:SS"` (`hud.gd:968-981,3454-3469`); `Quest objective is complete! (for now)` toast instead of `"THE MAGIC DOOR HAS BEEN SUMMONED"` (`mission_controller.gd:5527-5528`); stash toast `<delta> worth of loot added to the stash (now <total>)` (`hud.gd:1114-1120`, `ui_toast.gd:74-76`); post-match page 1 `MISSION SUCCESS!` with `Stashed Cash`/`Total Haul`/`Your Total Assets`, page 2 `XP BREAKDOWN` with Major/Minor Loot, No Contract, Difficulty Multiplier, Matchmaking/Co-op Bonus and animated before→after bar (`post_match_ui.gd`, `save_system.gd:1355-1366`, `progression.gd`); spectate transition (`VIEW THE NEXT/PREVIOUS PLAYER`) + `LOADING...` between portal and results; Den return. Evidence: KF083, KF098, KF102–106. NB: #333's `Quest objective is no longer complete.` revert is already in Batch 1 — reuse, don't duplicate.
- **C1 — #337:** turret warm-white cone → red alert beam + cyan electric lightning KO (`security_turret.gd:42-54,642-705`, `turret_projectile.gd`; `VfxManager.spawn_lightning_beam` exists but is never called by turrets); guard red eyes, hip-flashlight SpotLight, fill-meter alert icons (replace ASCII `Label3D`, `guard_ai.gd:667-672,2406-2423`), blue electric baton melee VFX (`guard_ai.gd:779-848`); red pressure-plate mesh (`pressure_plate.gd:84-107`); 3D thorny vines (`vine_lock.gd`); Vistara floating red belt-key icons (`guard_ai.gd:2568-2599`, `xray_overlay.gd`); safe-room silhouette. Evidence: KF050–053, KF065, KF069, KF072, KF090.
- **C2 — #336:** parchment `FIRST FLOOR`/`BASEMENT`/`CLUES` map overlay with live mission clock, `AUTO`, `???` vault marker (replace teal `TACTICAL MAP`, `hud.gd:2233-2300`; **draft exists in c2 worktree**); parchment clue reader for Barnaby/Commissioner notes (`clue_item.gd:88-104`, `hud.gd:2897-2907`); lockpick keyhole gold tumblers + `PRESS [X] TO CRACK`/`PRESS [B] TO CANCEL` + `LOCK LEVEL <N>` (`hud.gd:605-664,2153-2230,3179-3191`, `loot_container.gd:409-448`, `swinging_door.gd:396-399`); display-case `[HOLD] LOCK`/`[HOLD] TAKE <ITEM>`. Evidence: KF037–039, KF077–078, KF085, KF092, KF108–109.
- **C3 — #338:** physical prop carry/drop with `[LT] DROP` (`thief_character.gd:3520-3524`, `world_pickup.gd`); gamepad Ping Wheel with `ALERT`/`[B] CANCEL` (`hud.gd:845-876,2303-2342,3216-3256`); wire `SafeRoomMarker` (`safe_room_linked` never set true, `hud.gd:1021-1069`); Xbox glyph icons and removal of hard-coded KBM `[Q]/[E]`/`H`/`R`/`F` (`input_glyphs.gd`, `ledger_ui.gd:174-179`, `settings_ui.gd:210-217`, `hud.gd:3097-3101`); Den Gramophone `TURN ON` (`den_gramophone_area.gd:7-10`); Settings Video parity — Windowed, resolution, FPS limit, horizontal FOV 86 (`settings_ui.gd:17-28,524-539`). Evidence: KF005, KF026, KF035, KF040, KF091.

### Step C — per-batch gate (once per batch)
1. `pgrep -a -i godot` empty. 2. `python3 build/qa/w9/p3_string_audit.py` (see below). 3. `make check-fast && make gate-ratchet`. 4. Update `docs/FIDELITY_GAPS.md` + `docs/HANDOFF_NEXT_AGENT.md` with verbatim output. 5. One coherent commit per lane/change, PR with `Closes #…` lines, comment on each issue. 6. Resolve review threads (verify first), merge when green, rebase next batch.

## 3. Hard gate invariants that will bite you (from `PARITY_SPEC.md` §1, §4)

- **String audit headroom is ONE slot** (`invented=103/112` at Wave 0 start; `102/112` after INF-M03 removed the invented magic-door toast; floors `--min-routed 306 --min-authored 195 --max-invented 112`). Every new UI string must route through `UIStrings.st_text/st_upper/st_template/loc/loc_template` or `InputGlyphs` using an **authored `ST_*` key** (or `game/data/generated/localization/sources.json` entry), written on a **single source line** (the audit regex is single-line). §4 of the spec maps each needed string to its key. If a string truly has no authored key, it counts as invented — you can afford exactly one across all batches, so find the key.
- Forbidden literals in `game/src/**/*.gd`: `maxi(100`, `count % 12`, `3 + count % 2`, `GDScript.new()`, `.source_code`, and the words `GHOST`/`BRAWLER`/`CONSTABULARY` (`tools/check_literal_greps.py`).
- **No orphan tests:** every new `game/tests/*.gd` must be scheduled in `game/tests/run_tests.gd` (or a registered E2E/QA gate) — `gate_manifest orphans=0`. New `game/src/*.gd` raises `compile.checked` (floor 274 in `tools/gate_ratchet.json`; ratchet floors may need a legitimate bump in the same PR — read the file, never trust prose counts).
- Do not weaken existing suites; suite 70.9 and the lock-inventory suites (`probe_p1_doors`, suite 101 key-only exclusions) will need *correct* updates, not deletions — the key-only exclusion at `lockable_door.gd:24-27` is exactly what #334 changes, so update the expectation with proof it contradicted Steam ground truth (KF082/KF095/KF096).
- Physics suites flake under load: re-run reds serially with Godot otherwise idle before blaming code.
- Pre-commit `gdscript-lint` fails on pristine files (pre-existing); prior commits used `--no-verify` with the reason stated in the message.
- `make desktop-texture-cap` is the sanctioned fix if `texture-cap-check` reports STALE after a new splash/texture literal.
- Hygiene CI: no machine-local absolute home paths in any tracked file (use `$HOME` or repo-relative).

## 4. Known facts that save you time

- Authored data already present: `devices_runtime.json` contains `goo_pipe` (135 instances) and `vault_door` (12); `game/data/generated/gameplay/clues.json` has the Barnaby and Commissioner texts; `Progression` defines Major/Minor Loot, No Contract, Matchmaking and Co-op XP rows even though the HUD omits them.
- Existing helpers worth reusing: `LootStash.deposit_all` (`loot_stash.gd:85-147`), `LootInventory.build_payout` (`loot_inventory.gd:407-441`), `PostMatchUI` (modal) vs `hud.gd` inline `PostMatchPanel`, `GameState.stolen_keys` + HUD key row (`hud.gd:2041-2079`), `VfxManager.spawn_lightning_beam` (`vfx_manager.gd:1328`), `SlipPuddle` (`slip_puddle.gd`), `MI_XrayGuard` overlay (`xray_overlay.gd`).
- Co-op `FIND PUBLIC CO-OP` modal (audit item) is intentionally out of scope for the solo offline port; `Buy <Item> for £X?` confirm in the Black Market is a LOW item not tracked by an issue.
- Remaining non-queue open issues (#313, #284, #282, #279, #277, #276, #264, #262, #258, #254 remainder, #239, #225, #98, #91) are untouched by this run; `#254` stair-headroom probe already landed via #332.

## 5. First commands on return
```bash
cd $HOME/Projects/TAT-2
git fetch origin && git status -sb && git worktree list && pgrep -a -i godot || echo "no godot"
gh pr list --state open && gh pr checks 339
cat docs/HANDOFF_STEAM_PARITY_BATCHES.md   # this file
sed -n '1,60p' docs/reference/clip_20261203_steam_full/PARITY_SPEC.md
```
Then do Step A (merge #339), rebase the lane branches, and implement B1/B2/C1/C2/C3 in parallel (max 4 workers), gating once per batch.

## 6. Success criteria
#333–#338 and #278 closed via merged PRs (#339 + Batch 2 + Batch 3); `make check-fast` and `make gate-ratchet` verbatim-green on each batch; FIDELITY_GAPS/HANDOFF_NEXT_AGENT updated; `docs/reports/audit-20261203-steam-full-mission.md` re-tallied (HAVE should rise from 15/60); `git status` clean on `main`; all worktrees removed (`git worktree remove`) and lane branches pruned.
