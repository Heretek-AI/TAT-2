# Proposed Segments — `clip_20261203_steam_full` (FOR APPROVAL, wave 2 blocked on all-clear)

Status: **PROPOSED — no 1080p keyframes extracted.** Boundaries below are
interpolated from a 40-frame low-res survey (`960 px` wide, fast-seek) plus
9 verification seeks, with approximately ±30 s confidence on interior cuts;
every listed anchor timestamp is a frame actually seen. Wave 2 refines to
frame-exact boundaries and extracts the `1080p` keyframes after approval.
Player review accepted with three corrections (menu opening, confirmed
deaths, Den ending) incorporated below.

Contiguity: `SEG[n].End == SEG[n+1].Start` across the full `2255.75 s`
(`00:00–37:35.75`), zero gaps or overlaps.

| SegID | Start | End | Duration | Phase Label | Coverage Dimension | Proposed Anchors (verified timestamps, 5–8 each) | Status |
|---|---|---|---|---|---|---|---|
| **SEG01** | `00:00` | `04:10` | `~250 s` | Main menu / Den hub / Wardrobe / Settings / Prep / Loading | `ui-hud` | `00:01` main menu (`THICK AS THIEVES`, PLAY/SETTINGS/CREDITS/QUIT, neon off) · `00:03` menu neon lit (Mac Neish Jeweller) · `00:05` Den moonshaft · `01:05` ledger book `[X] TURN ON` · `02:05` WARDROBE (Spider/Chameleon, Zipwire tooltip) · `03:05` SETTINGS (FOV 85, Low specs) · `03:35` LOADING skyline | PROPOSED |
| **SEG02** | `04:10` | `10:30` | `~380 s` | Spawn / Safe-room / Street approach / Gate | `visuals-vfx` | `04:05` spawn interior (`Steal Warburg Effigy`, £0) · `05:05` GUILDHALL gate + smoke bomb · `06:05` Neish Jeweller neon · `07:05` wet street + Guildhall Key · `08:05` turret bot · `09:05` gate cover / KELVIN sign · `10:05` damaged, Kelvin crane | PROPOSED |
| **SEG03** | `10:30` | `16:40` | `~370 s` | Rooftops / Turrets / Industrial / Interior entry | `gameplay-features` | `11:05` pantile roof `CRANK` · `12:05` billiard room (35 m objective) · `13:05` green house icon / pipes · `14:05` checkered floor, skull alert · `15:05` ceiling crank · `16:05` purple orbs (£45) | PROPOSED |
| **SEG04** | `16:40` | `22:40` | `~360 s` | Interior loot run → death/reset | `loot-objectives` | `17:05` library gramophone (£45) · `18:05` filing corridor (£420) · `19:05` shelf (£645) · `20:05` `Requires Vault Key to Unlock` (£745) · `21:05` checkered hall (£790) · `21:35` gallery, loot £0 (death/reset — player-confirmed lag deaths; cause per-reset TBD in wave 2) | PROPOSED |
| **SEG05** | `22:40` | `31:40` | `~360 s` | Second run / Re-loot / Vault Key / Map | `ai-npcs` | `24:05` storage (£45) · `25:05` purple spotlight (£515) · `26:05` cellar barrel · `27:05` vault chest (£885) · `28:05` Vistara Diamond (£985) · `29:05` crypt tripwires (£1310, carry `DROP LT`) · `30:05` MAP First Floor 93:43 (£1355) · `31:05` Vistara RED guard silhouette | PROPOSED |
| **SEG06** | `31:40` | `37:35.75` | `~356 s` | Effigy grab / Escape / Spectate / Success screens / Den return | `audio-excluded` | `32:05` gallery, Guildhall + Vault Key (£1355) · `34:05` chapel `2ND FLOOR EXIT 19:52` (£4855) · `35:05` moonlit yard, exit 37 m, `18:52` · `36:05` `(HOLD) TAKE WARBURG EFFIGY`, `17:52` · `37:05` spectate (£2845) · `37:12` MISSION SUCCESS (haul £1,000, cash £1,736) · `37:29` Den return (±1 s) · `37:34` pause menu (1.5.148559) | PROPOSED |

## Coverage rationale (one dimension per segment)

- `SEG01 → ui-hud`: Main menu, Wardrobe, ledger, settings, map/prep, loading, HUD boot.
- `SEG02 → visuals-vfx`: Night streets, neon, rain-wet reflections, gate lighting.
- `SEG03 → gameplay-features`: Zipwire traversal, crank anchors, turret evasion.
- `SEG04 → loot-objectives`: Loot counter climb (£45→£790), vault-key gate, death/reset.
- `SEG05 → ai-npcs`: Guard silhouettes (Vistara RED), turrets, skull alerts, patrols.
- `SEG06 → audio-excluded`: Exit-timer UI, success/XP screens, Den return; audio out of scope throughout.

## Structural notes for approvers (amended per player review)

1. Mission is **`Steal Warburg Effigy`** (Guildhall) — NOT the `Cleanout Heist` /
   `Staff of Edinburgh` contracts seen in the short sibling clips.
2. **SEG01 opens with the MAIN MENU** (`00:00–~00:03`, verified `t=1/3 s`:
   logo + PLAY/SETTINGS/CREDITS/QUIT, Mac Neish neon flickering off→on),
   then Den hub from `~00:05`. Menu → Den transition falls `00:03–00:05`
   (wave 2 to pin frame-exact).
3. **Deaths CONFIRMED by player** (frequent, lag-caused). The SEG04/SEG05
   boundary sits on one death/reset (£790→£0, player alive in gallery).
   Wave 2 must confirm the exact cause of EACH reset from frames + HUD
   messaging (death vs arrest vs deposit) across the whole run — not just
   the boundary one.
4. **Run ENDS IN THE DEN after the mission** (player-confirmed, verified).
   SEG06 end-chain, all frames seen: spectate UI `~37:05` (£2845,
   `VIEW THE NEXT/PREVIOUS PLAYER`) → `MISSION SUCCESS!` haul screen
   `37:12` (`You got out with the Warburg Effigy!`, Total Haul £1,000,
   Cash in Hand £1,736, `[A] CONTINUE`) → XP screen `37:22–37:29`
   (Level 4, 207/500 → 244/500 animated, Getaway 100, Mission 20,
   Major Loot 12, Minor Loot 18) → **Den return `≈37:29`** (XP screen at
   `t=2249`, free Den walk at `t=2250`: moonshaft, open armoire,
   telescope, map table) → pause menu `37:34` (RESUME / SETTINGS /
   RETURN TO MAIN MENU / QUIT TO DESKTOP, `1.5.148559`) → recording end
   `37:35.75`. The earlier "black spectator UI" reading was the escape
   moment, not the ending — reconciled.
5. Escape contract matches canon shape: `2ND FLOOR EXIT` with a ~20-min timer
   (`19:52` → `17:52` observed) and a `93:43` mission map clock.
