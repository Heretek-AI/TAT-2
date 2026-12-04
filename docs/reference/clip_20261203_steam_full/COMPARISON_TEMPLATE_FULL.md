# Full-Mission Port Comparison Scorecard Template — `clip_20261203_steam_full` vs TAT-2 Port

Extension of `docs/reference/clip_1795033698901/COMPARISON_TEMPLATE.md` for full-mission playthroughs (`Steal Warburg Effigy` / `Vault Heist` at `CONSTABLES' GUILDHALL`, visual-only; audio out of scope).

## 1. Scoring Rules

- `PASS` — port matches the official Steam observation.
- `DELTA` — element present in both, visibly or functionally different.
- `MISSING` — element absent or non-functional in the port.
- `HARD_LIMIT` — difference caused by an unrecoverable cooked-data limit.
- `N/A-route` — not reached on the scored port route.

## 2. Full-Mission Delta Checklist (`SF-01`–`SF-11`)

These 11 rows cover the full-mission systems newly observed in `clip_20261203_steam_full` (`KF001`–`KF110`) that were unreachable in the `03:45` `clip_1795033698901` baseline (`56/120` `N/A-route` in `COMPARISON_PORT_20261124.md`).

| ID | Criterion | Reference (`Snn / KFnnn`) | Official Steam Observation (`1.5.148559`) | Port Observation | Score | Current Port Baseline (`PORT_FINDINGS.md`) |
|---|---|---|---|---|---|---|
| **SF-01** | Knockout / respawn & safe-room enemy block | `S18,S22 / KF053–KF056, KF068–KF070` | 5 s `Time Until Respawn: 0:04..0:00` → `[X] [HOLD] RESPAWN` (blocked by `An enemy exists within the safe room...` + green guard silhouette); compass skull counter; physical loot drop (`Johnny Cipher dropped the ...`) & recovery (`KF100`–`KF101`). |  |  | **MISSING** (`mission_controller.gd:5647-5667` ends run immediately via `_finish_run("capture")`). |
| **SF-02** | Key inventory & `Chambers Vault` door | `S15,S16,S27,S34,S35 / KF047, KF082, KF094–KF096` | Named keys (`Guildhall Key`, `Vault Key`) in bottom-left HUD; `Already Have Key` on repeat pickpocket; `Requires Vault Key to Unlock` → `You opened the vault!`. |  |  | **MISSING** (`lockable_door.gd:24-27` excludes `CanBeLockpicked == false` vault doors). |
| **SF-03** | Stash deposit toast & `Stashed Cash` | `S28,S39 / KF083, KF104` | Toasts `790 worth of loot added to the stash (now 790)`; deposits all carried loot (`£790 → £0`); pays out under `ILL-GOTTEN GAINS → Stashed Cash`. |  |  | **DELTA** (`ui_toast.gd:74-76` prints `"You stashed the {MajorLootName}!"` per major item only). |
| **SF-04** | Warburg Effigy & `2ND FLOOR EXIT` timer | `S10,S12,S36,S39 / KF030, KF033, KF097–KF098, KF104` | `Vault Heist` (`120 min` / `20 min`); Effigy adds `£2,500` carried loot, toasts `Quest objective is complete! (for now)`, starts red `2ND FLOOR EXIT 19:57`, awards `+ £1,000` bonus. |  |  | **PARTIAL** (`mission_prep_ui.gd` copy present; drop/re-complete loop untested). |
| **SF-05** | Sequential `MISSION SUCCESS!` → `XP BREAKDOWN` → Den | `S38–S40 / KF102–KF106` | `2ND FLOOR EXIT` portal → spectate transition (`VIEW THE NEXT/PREVIOUS PLAYER`) → `LOADING...` → `MISSION SUCCESS!` haul → `XP BREAKDOWN` (`94/500 → 244/500`) → Den return. |  |  | **DELTA** (`hud.gd:2502-2516`, `post_match_ui.gd` use single inline/modal panel). |
| **SF-06** | Physical carry / drop (`[LT] DROP`) | `S33 / KF091` | Player physically carries and drops world props (green glass bottle) with bottom-right `[LT] DROP` prompt. |  |  | **MISSING** (`thief_character.gd:3520-3524` `_is_carrying()` checks loot array only). |
| **SF-07** | Turret red alert beam & electric KO arc | `S17,S18 / KF050–KF053` | Turret switches from warm-white searchlight to red alert beam and fires cyan electric lightning KO; guard baton also deals electric shock. |  |  | **DELTA** (`security_turret.gd:52-54` cool white→red; `turret_projectile.gd` lacks lightning arc). |
| **SF-08** | Map table co-op & Black Market asset math | `S04,S05,S39 / KF009, KF015, KF104` | `[X] FIND PUBLIC CO-OP` (`NO PUBLIC GAMES FOUND`); `£5,000` Mustache purchase deducts immediately (`£26,275 → £21,275 → £25,910`). |  |  | **N/A** (co-op out of scope for solo offline port; Black Market math check). |
| **SF-09** | Lockpick keyhole minigame (`PRESS [X] TO CRACK`) | `S26,S32 / KF108–KF109` | `[X] PICK LOCK` (`LOCK LEVEL 1`) opens circular keyhole overlay with 1–2 gold tumblers turning green (`PRESS [X] TO CRACK` / `PRESS [B] TO CANCEL`). |  |  | **UNVERIFIED** (verify `hud.gd` keyhole visual & `LOCK LEVEL` prompt parity). |
| **SF-10** | Goo pipe valve (`[X] TURN VALVE`) & purple splat | `S34 / KF110` | Turning wall pipe valve (`[X] TURN VALVE`) fires purple goo blobs from ceiling/wall goo pipe across foyer floor. |  |  | **MISSING** (`device_layer.gd:35-38` `"goo_pipe"` is a deferred data-only marker; `#278`). |
| **SF-11** | Crypt diagonal beams, pressure plates & belt keys | `S33 / KF090` | Crypt hall has diagonal crisscrossing white beams, red floor pressure plates, and `Vistara Diamond` highlights floating red key icons on guard belts. |  |  | **UNVERIFIED** (verify `security_beam.gd`, `pressure_plate.gd`, and `Vistara` belt key highlight). |

## 3. Baseline Reference Tally

Use `docs/reference/clip_1795033698901/COMPARISON_TEMPLATE.md` §2 (`120` rows) together with §2 above (`11` rows) for a **`131`-row** full-mission parity scorecard.
