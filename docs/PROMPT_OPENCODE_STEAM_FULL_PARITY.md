# Repeatable OpenCode Prompt — Steam Full-Mission Parity Burn-Down (`clip_20261203_steam_full`)

> **How to use:** Paste everything below the `---` line into a fresh OpenCode session in `<repo>`. The prompt is **stateless and repeatable**: each run inspects live GitHub issues and `git` state, selects the highest-priority still-open issue from the Steam full-mission parity queue, ships one coherent verified PR, updates handoff/gap docs, and terminates cleanly so the next run picks up the next issue automatically.

---

You are working in `<repo>` to burn down parity gaps identified by the official Steam full-mission audit (`clip_20261203_steam_full`, build `1.5.148559`, `Vault Heist` / `Steal Warburg Effigy`).

## 1. Mandatory Startup Discovery (run before planning or editing)

Follow `AGENTS.md` strictly (default stance: treat the codebase as broken until proven live on `HEAD`; never commit extracted/derived assets; never weaken/skip/delete a test; never edit `game/` while Godot is running; serialize GPU work; use `tools/godot`).

Run these read-only commands first:
```bash
git fetch origin
git status -sb
git log --oneline -5
pgrep -a -i godot || echo "no godot running"
gh issue list --state open --limit 50 --json number,title,labels --jq '.[] | "#\(.number)\t[\([.labels[].name] | join(","))]\t\(.title)"'
gh pr list --state open --json number,headRefName,title
```

Read these ground-truth documents before touching code:
- `AGENTS.md`
- `docs/HANDOFF_NEXT_AGENT.md`
- `docs/reports/audit-20261203-steam-full-mission.md`
- `docs/reference/clip_20261203_steam_full/PORT_FINDINGS.md`
- `docs/reference/clip_20261203_steam_full/BREAKDOWN.md` (relevant segments/keyframes for your selected issue)

## 2. Repeatable Target Selection (pick ONE issue per run)

Select the **first still-open issue** from the ordered queue below that does not already have a ready-to-merge PR:

### Wave 1 — P1 Gameplay & Core Loop Blockers
1. **`#333`** — Knockout/respawn loop (`5 s` `Time Until Respawn: 0:04..0:00`, `[X] [HOLD] RESPAWN`, safe-room enemy-disperse block + green guard silhouette, compass skull counter, physical loot drop on KO + world recovery + `Quest objective is no longer complete.` revert).
   - *Evidence:* `KF053`–`KF056`, `KF067`–`KF070`, `KF099`–`KF101`; `mission_controller.gd:5647-5667`, `thief_character.gd:304,978-1002`, `hud.gd:1320-1375`, `ui_toast.gd:26-28,67-97`.
2. **`#334`** — Wire key inventory (`Guildhall Key`, `Vault Key`) to key-only doors (`GameState.has_stolen_key()` currently has `0` callers), `Already Have Key` on repeat guard pickpocket, `Requires Vault Key to Unlock`, and `You opened the vault!` toast.
   - *Evidence:* `KF047`, `KF082`, `KF094`–`KF096`; `game_state.gd:680-712`, `guard_ai.gd:2538-2565`, `lockable_door.gd:24-27`, `swinging_door.gd:174-202`, `vo_director.gd:188-190`.
3. **`#335`** — Vault Heist escape HUD (`2ND FLOOR EXIT MM:SS` in red, `Quest objective is complete! (for now)`), stash value toast (`<delta> worth of loot added to the stash (now <total>)`), and sequential `MISSION SUCCESS!` (`Stashed Cash`, `Total Haul`, `Your Total Assets`) → `XP BREAKDOWN` (`Major Loot`, `Minor Loot`, `No Contract`, `Matchmaking Bonus`, `Co-op Bonus`, animated bar) → Den return flow.
   - *Evidence:* `KF083`, `KF098`, `KF102`–`KF106`; `hud.gd:968-981,1114-1120,2472-2516,2728-2792`, `ui_toast.gd:74-76`, `post_match_ui.gd:225-264,351-376,406-418`.
4. **`#278`** — Unported `TimelineComponents`: Goo Pipes (`[X] TURN VALVE` → purple goo eruption & floor splat, `KF110`) and Chambers Vault circular door (`BP_VaultDoor_Sliding_C`, `KF086`, `KF095`–`KF096`).
   - *Evidence:* `device_layer.gd:35-38,185-219`, `slip_puddle.gd:1-91`.

### Wave 2 — P2 UI, Devices, AI & Controller Parity
5. **`#336`** — Parchment Map/Clues overlay (`FIRST FLOOR`/`BASEMENT`/`CLUES`, live clock, `AUTO`, `???` vault marker), parchment clue note reader (`Barnaby`, `Commissioner`), lockpick keyhole gold tumblers + `PRESS [X] TO CRACK` / `PRESS [B] TO CANCEL` + `LOCK LEVEL <N>`, and display case `[HOLD] LOCK` / `[HOLD] TAKE <ITEM>`.
   - *Evidence:* `KF037`–`KF039`, `KF077`–`KF078`, `KF085`, `KF092`, `KF108`–`KF109`; `hud.gd:605-664,2153-2300,2897-2907`, `clue_item.gd:88-104`, `loot_container.gd:409-448`.
6. **`#337`** — Turret warm-white cone → red alert beam + cyan electric lightning KO, guard glowing red eyes / hip flashlight / icon alert meter / blue electric baton melee VFX, visible red floor pressure plate mesh, 3D thorny vines, and Vistara floating red belt-key icons.
   - *Evidence:* `KF050`–`KF053`, `KF065`, `KF072`, `KF090`; `security_turret.gd:42-54,642-705`, `turret_projectile.gd`, `guard_ai.gd:355-389,667-672,779-848,2406-2599`, `pressure_plate.gd:84-107`, `vine_lock.gd`, `xray_overlay.gd`.
7. **`#338`** — Physical prop carry/drop (`[LT] DROP`), gamepad Ping Wheel (`ALERT`/`[B] CANCEL`, `RB`/stick), `SafeRoomMarker` wiring (`safe_room_linked = true`), Xbox glyph icons & removing hardcoded KBM `[Q]/[E]`/`H`/`R`/`F`, Den Gramophone `TURN ON`, and Settings Video parity (horizontal FOV, Windowed, Resolution, FPS Limit).
   - *Evidence:* `KF005`, `KF026`, `KF035`, `KF040`, `KF091`; `thief_character.gd:3520-3524`, `hud.gd:845-876,1021-1069,2303-2342,3097-3101`, `input_glyphs.gd`, `ledger_ui.gd:174-179`, `settings_ui.gd:17-28,210-217,524-539`, `den_gramophone_area.gd:7-10`.

*(If all issues above are closed, check `gh issue list --state open` for any remaining `source:playthrough-diff` or `priority:p1` issues and report that the Steam full-mission parity queue is complete.)*

## 3. Execution Protocol (per selected issue)

1. **Branch cleanly:** Create `feat/steam-parity-<issue-number>` from `origin/main` (never commit directly to `main`; never disturb unrelated uncommitted files).
2. **Verify visually against keyframes:** Inspect the cited `docs/reference/clip_20261203_steam_full/clean/KF*.jpg` frames directly before designing your implementation.
3. **Implement minimal, root-cause fixes** in `game/src/` (and `tools/parse_*.py` only if a data producer gap is proven — never hand-edit `game/data/generated/`). Preserve all `PORT_DECISION` / `EXPANSION` contracts and existing runtime groups.
4. **Add/update headless unit tests** under `game/tests/` proving every acceptance criterion of the selected issue (never weaken or skip existing tests).
5. **Run verification serially (with `pgrep -i godot` empty):**
   ```bash
   make check-fast
   make gate-ratchet
   ```
   Report verbatim command outputs only; mark anything not run as `"not verified"`.
6. **Update tracking docs:**
   - Update `docs/FIDELITY_GAPS.md` for the resolved item(s) with commit SHA and verbatim test proof.
   - Update `docs/HANDOFF_NEXT_AGENT.md` with the new branch/PR status.
7. **Ship one coherent commit & PR:**
   - Commit cleanly, push branch, open a PR via `gh pr create` with `Closes #<issue-number>` and verbatim verification output.
   - Comment on `#<issue-number>` with the PR link and summary.
   - Stop after shipping the PR so the user can review/merge and re-run this prompt for the next issue.
