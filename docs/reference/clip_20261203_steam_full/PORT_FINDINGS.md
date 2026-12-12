# Port Reverse-Engineering Findings — `clip_20261203_steam_full` vs TAT-2

Cross-reference of newly verified full-mission behaviors in the official Steam
build (`1.5.148559`, `clip_20261203_steam_full`, `KF001`–`KF107`) against the
TAT-2 Godot port (`game/src/`, `game/data/`). Every port claim below cites exact
live source lines on `HEAD`.

## Summary Table

| ID | Subsystem | Severity | Official Steam Truth (`clip_20261203_steam_full`) | TAT-2 Port State (`game/src/`) |
|---|---|---|---|---|
| **SF-01** | Knockout / Respawn & Loot Drop | **CRITICAL** | 5 s timer (`Time Until Respawn: 0:04..0:00`) → `[X] [HOLD] RESPAWN` at safe room (blocked if `An enemy exists within the safe room...`, `KF068`–`KF069`); skull death counter (`KF056`); carried loot physically drops in-world (`Johnny Cipher dropped the ...`, `KF100`) and can be recovered (`KF101`). | `mission_controller.gd:5647-5667`: 10 s bleed-out (`set_downed_display`) then `_finish_run("capture")` **ends the entire mission immediately** on first knockout. |
| **SF-02** | Key Inventory & Vault Door | **HIGH** | Distinct named keys in bottom-left HUD (`Guildhall Key`, `Vault Key`, `KF094`); repeat guard pickpocket shows `Already Have Key` (`KF047`); vault door shows `Requires Vault Key to Unlock` (`KF082`) and toasts `You opened the vault!` (`KF096`). | `lockable_door.gd:24-27`: explicitly excludes `CanBeLockpicked == false` key-only doors (`BP_VaultDoor_Sliding_C`) because *"the port ships no key inventory"*. |
| **SF-03** | Stash Deposit Toast & Payout | **MEDIUM** | Stashing displays `790 worth of loot added to the stash (now 790)` (`KF083`), deposits all carried loot (`£790 → £0`), and pays out under `ILL-GOTTEN GAINS → Stashed Cash: £790` (`KF104`). | `ui_toast.gd:74-76`, `hud.gd:1118-1120`: prints `"You stashed the {MajorLootName}!"` per major item only; minor deposits stay silent. |
| **SF-04** | Warburg Effigy & `2ND FLOOR EXIT` | **HIGH** | `Vault Heist` (`120 min` / `20 min` escape, `KF030`, `KF033`); picking up Effigy adds `£2,500` carried loot (`£2,355 → £4,855`), toasts `Quest objective is complete! (for now)`, starts red `2ND FLOOR EXIT 19:57` (`KF098`), and awards `+ £1,000` mission bonus (`KF104`). | `mission_prep_ui.gd:1432,1500` has `Vault Heist` copy; `mission_controller.gd` escape window defaults to `1200 s` (`20 min`) per `ADJUDICATIONS.md` F1b C-2, but full `2ND FLOOR EXIT` + Effigy drop/re-complete loop is untested end-to-end. |
| **SF-05** | Post-Match `MISSION SUCCESS!` → `XP BREAKDOWN` → Den | **MEDIUM** | `2ND FLOOR EXIT` portal (`KF102`) → black spectate transition (`VIEW THE NEXT/PREVIOUS PLAYER`, `KF103`) → `LOADING...` → Page 1 `MISSION SUCCESS!` (`MISSION`, `CONTRACT`, `ILL-GOTTEN GAINS`, `KF104`) → Page 2 `XP BREAKDOWN` (`Level 4`, `94/500 → 244/500`, `KF105`) → Den return (`KF106`). | `hud.gd:2502-2516`, `post_match_ui.gd:200-286`: inline `PostMatchPanel` with optional `XP BREAKDOWN` button opening a single scrollable modal rather than the two-step sequential flow. |
| **SF-06** | Physical Carry / Drop (`[LT] DROP`) | **MEDIUM** | Player physically carries and drops world items (green glass bottle, `KF091`) with bottom-right `[LT] DROP` prompt. | `thief_character.gd:3520-3524`: `_is_carrying()` only checks `not GameState.carried_loot.is_empty()`; no physical prop carry/drop (`[LT] DROP`) exists. |
| **SF-07** | Turret Bot Alert State & Electric KO | **MEDIUM** | Tripod turret switches from warm-white searchlight (`KF050`) to red alert beam (`KF051`) and fires cyan electric lightning bolt KO (`08:45.3`, `KF053`); guard blue baton also deals electric hit (`08:42.3`). | `security_turret.gd:52-54`: `LAMP_IDLE_COLOR` is cool blue-white (`0.82, 0.894, 1.0`) → `LAMP_SPOTTED_COLOR` (`1.0, 0.07, 0.05`); `turret_projectile.gd` lacks cyan electric lightning arc VFX. |
| **SF-08** | Den Co-op Modal & Black Market Asset Deduction | **LOW** | Map table `[X] FIND PUBLIC CO-OP` (`NO PUBLIC GAMES FOUND`, `KF009`); Black Market deducts `£5,000` immediately (`£26,275 → £21,275`), reconciling with post-match `£25,910` (`21,275 + 4,635`, `KF104`). | Co-op matchmaking modal is out of scope for solo offline port; Black Market asset math should match `SaveSystem`. |
| **SF-09** | Lockpick Keyhole Minigame (`PRESS [X] TO CRACK`) | **MEDIUM** | `[X] PICK LOCK` (`LOCK LEVEL 1`, `KF109`) opens circular keyhole overlay with 1–2 gold tumblers turning green (`PRESS [X] TO CRACK` / `PRESS [B] TO CANCEL`, `KF108`). | Lockpick UI exists in `hud.gd`, but needs parity check against the circular 1–2 tumbler keyhole + `LOCK LEVEL <N>` prompt. |
| **SF-10** | Goo Pipe Valve (`[X] TURN VALVE`) & Purple Splat | **HIGH** | Turning wall pipe valve (`[X] TURN VALVE`, `30:34.0`) fires purple goo blobs from ceiling/wall pipe (`KF110`), splattering the foyer floor. | `device_layer.gd:35-38`: `"goo_pipe"` is a deferred **data-only marker** (no runtime script; 135 goo pipes unported per `#278`). |
| **SF-11** | Crypt Diagonal Beams, Pressure Plates & Belt Keys | **MEDIUM** | Crypt corridor has diagonal crisscrossing white beams (`KF090`), red floor pressure plates, and `Vistara Diamond` highlights floating red key icons on guard belts (`28:09–28:14`). | `security_beam.gd` and `pressure_plate.gd` exist, but `Vistara Diamond` belt-key highlight and diagonal crypt beam layouts need verification. |

## Detailed Findings

### SF-01: Knockout / Respawn Loop vs. Instant Mission Failure
- **Observed (`S18`, `S22`, `S24`, `S29`, `S37`)**: Across a single `37:35.75` mission, the player is knocked out 5 times and still completes the heist. Each knockout:
  1. Shows `Johnny Cipher was knocked out by the guards` + `Time Until Respawn: 0:04..0:00` (`KF053`–`KF054`).
  2. Prompts `[X] [HOLD] RESPAWN` (`KF055`), unless an enemy is inside the safe room, in which case respawn is blocked with `An enemy exists within the safe room, wait for them to disperse` and a green translucent guard silhouette (`KF068`–`KF069`).
  3. Increments a skull icon beside the top-center compass (`KF056`).
  4. Drops all carried loot physically into the world (`Johnny Cipher dropped the Hippo Statue!`, `Chalice`, `Warburg Effigy`, `KF100`), reverting the objective (`Quest objective is no longer complete.`) so the player can run back and re-collect it (`KF101`).
- **Port (`game/src/missions/mission_controller.gd:5647-5667`)**: `_on_player_downed()` calls `_finish_run("capture")`, terminating the mission on the first knockout.

### SF-02: Key Inventory & Chambers Vault Door
- **Observed (`S15`, `S16`, `S27`, `S34`, `S35`)**: Pickpocketing or looting guards grants named keys shown in the bottom-left HUD (`Guildhall Key`, `Vault Key`, `KF094`). Attempting to take a key already held shows `Already Have Key` (`KF047`). The Chambers Vault door displays `Requires Vault Key to Unlock` (`KF082`) until `Vault Key` is held, then opens with `You opened the vault!` (`KF096`).
- **Port (`game/src/interact/lockable_door.gd:24-27`)**: `CanBeLockpicked == false` key-only doors (`BP_VaultDoor_Sliding_C`) are explicitly excluded from authored locks because the port has no key inventory.
