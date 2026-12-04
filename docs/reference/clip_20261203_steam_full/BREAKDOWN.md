# Exhaustive Timestamped Breakdown — `clip_20261203_steam_full`

Continuous visual-only account from `00:00.00` to `37:35.75` (`2255.75 s`) with
no gaps, built on the 40 segments `S01`–`S40` in `KEYFRAME_INDEX.md` §2 and
`SEGMENTS.md`. Every claim below is directly observed in a frame; audio streams
are out of scope (capture-machine background music, ignored). The video wins
over any doc where they disagree.

> **Provenance note:** `Johnny Cipher` is the capture machine's Steam account
> persona, not shipped game copy. The port must never hard-code the persona.
> Mission played on an Xbox controller (`A`/`B`/`X`/`Y`, `LB`/`RB`, `LT`/`RT`).

## Clip metadata (from `KEYFRAME_INDEX.md` §1)

| Property | Value |
|---|---|
| Source | `$HOME/Videos/gameplay 12-3-2026/STEAM Full Mission 2026-12-03 18-33-13.mp4` |
| Duration | `2255.750000 s` (`37:35.75`) |
| Video | `3840x2160` H.264 High, `60.000 fps`, `135,345` frames |
| Audio | AAC (`simple_aac_recording0`) — out of scope (ignored) |
| Game build | `1.5.148559` (`Novice`, `Solo`, `Vault Heist`, `KF107`) |
| Keyframes | `110` clean `1920x1080` JPEGs in `clean/`, `110` annotated in `annotated/` |

## Mission Flow

```mermaid
flowchart LR
    S01["S01 Main Menu"] --> S02["S02 Loading 1"]
    S02 --> S03["S03 Den Entry"]
    S03 --> S04["S04 Map Table"]
    S04 --> S05["S05 Ledger / Buy"]
    S05 --> S06["S06 Telescope"]
    S06 --> S07["S07 Wardrobe"]
    S07 --> S08["S08 Settings"]
    S08 --> S09["S09 Confirm"]
    S09 --> S10["S10 Prep"]
    S10 --> S11["S11 Loading 2"]
    S11 --> S12["S12 Briefing"]
    S12 --> S13["S13 Spawn / Gate"]
    S13 --> S14["S14 Map / Ping"]
    S14 --> S15["S15 1st Key"]
    S15 --> S16["S16 Streets"]
    S16 --> S17["S17 Turret"]
    S17 --> S18["S18 Death 1"]
    S18 --> S19["S19 Courtyard"]
    S19 --> S20["S20 Rooftops"]
    S20 --> S21["S21 Billiard"]
    S21 --> S22["S22 Death 2"]
    S22 --> S23["S23 Foyer Ward"]
    S23 --> S24["S24 Death 3"]
    S24 --> S25["S25 Loot £45"]
    S25 --> S26["S26 Owl £420-£745"]
    S26 --> S27["S27 Vault Door"]
    S27 --> S28["S28 Stash £790"]
    S28 --> S29["S29 Death 4"]
    S29 --> S30["S30 2nd Run"]
    S30 --> S31["S31 Cellar £515"]
    S31 --> S32["S32 Crypt £885"]
    S32 --> S33["S33 Tripwires £1,355"]
    S33 --> S34["S34 Vault Key"]
    S34 --> S35["S35 Vault Open £2,355"]
    S35 --> S36["S36 Warburg Effigy £4,855"]
    S36 --> S37["S37 Death 5 Drop"]
    S37 --> S38["S38 Recover £2,845 & Exit"]
    S38 --> S39["S39 Success & XP"]
    S39 --> S40["S40 Den & Pause"]
```

## HUD Glossary

- **Light Gem** (bottom-center): lit sector size = light exposure, sector angle = light direction.
- **Red player-noise arcs** (flanking Light Gem): player's own noise radius/loudness; absent when quiet.
- **Health Bar** (top-left): hidden at 100% HP; appears upon taking damage (`S21`, `S36`, etc.) with trailing red drain.
- **Death Skull Counter** (top-left of compass): appears after first knockout (`S18+`).
- **Carry/Drop (`[LT] DROP`)**: appears bottom-right when holding physical loot/props (`S33`).
- **Escape Timer (`2ND FLOOR EXIT 19:57`)**: 20-minute countdown in red below objective after grabbing the primary artifact (`S36`–`S38`).

---

## Segment-by-Segment Breakdown (`S01`–`S40`)

### S01 — Main Menu (`00:00.00–00:03.50`, `3.50 s`) — `KF001`, `KF002`
- Rainy night cobblestone street before `Mac Neish / Jeweller` shopfront; stationary idle guard in doorway, vintage car left, crates right, puddle reflections, purple orb in upper shop window.
- `Mac Neish / Jeweller` magenta cursive neon flickers from dim (`00:01`, `KF001`) to full lit (`00:02–00:03`, `KF002`).
- Right-aligned **`THICK AS THIEVES`** logo over **`PLAY`**, **`SETTINGS`**, **`CREDITS`**, **`QUIT`**; `[A] PLAY` focused at `00:03`.

### S02 — Loading Screen 1 (`00:03.50–00:04.80`, `1.30 s`) — `KF003`
- Illustrated dark-indigo Kilcairn skyline; twin dirigibles with downward yellow searchlights upper-left; cratered full moon upper-right; centered spinner + **`LOADING...`**; gold **`THICK AS THIEVES`** emblem bottom-center.

### S03 — Thieves' Den Hub Entry, Gramophone & Trunk (`00:04.80–00:23.00`, `18.20 s`) — `KF004`–`KF006`
- Enters moonlit Den attic (`00:05`, `KF004`): volumetric teal-cyan moonlight shaft through arched frosted window, top-right player card (`Johnny Cipher`, level `4`) and compass.
- Approaches brass-horn Gramophone (`00:08`, `KF005`, `[X] TURN ON` / `[X] CHANGE DECORATION`) beside 3-candle candelabra, purple Fabergé egg, and pink floor gem.
- Inspects trunk props (`00:20`, `KF006`), toggling to golden chalice.

### S04 — Map Table & Public Co-op Modal (`00:23.00–00:57.00`, `34.00 s`) — `KF007`–`KF010`
- Inspects `KILCAIRN` parchment map under brass banker's lamp (`00:25`, `KF007`): **`CONSTABLES' GUILDHALL`**, `Novice`, `Solo`, `[X] Prepare for Mission`.
- Presses `[X] FIND PUBLIC CO-OP` (`00:30`, `KF008`), opening **`Find Public Co-op`** modal showing **`NO PUBLIC GAMES FOUND`** (`[X] SEARCH`, `[B] CANCEL`, `00:35`, `KF009`).
- Toggles banker's lamp (`[X] TURN OFF` at `00:40`), then selects `[X] ENTER MATCH` (`00:45`, `KF010`).

### S05 — Ledger (`JOURNAL` & `BLACK MARKET`) + Purchase (`00:57.00–01:38.00`, `41.00 s`) — `KF011`–`KF015`
- Opens candlelit rolltop desk ledger (`[X] READ LEDGER`, `01:00`, `KF011`).
- **`[LB] JOURNAL`** (`01:10`, `KF012`): `Johnny Cipher`, `Level 4`, `94/500`, `Contract #1` (`Completed`), `Contract #2` (`Completed`, *Into the Lion's Den*), `Contract #3` (`Active`, *In the Eye of the Beholder*).
- **`BLACK MARKET [RB]`** (`01:15–01:35`, `KF013`–`KF015`): **`YOUR TOTAL ASSETS: (£) 26,275`**. Browses `Insult Fairy`, `Master Thief Difficulty`, `Chignon Hair Style`, `Top Hat`, and purchases **`Mustache`** for **`£5,000`** (`Buy Mustache for £5,000?`, reducing assets `£26,275 → £21,275`, verified at mission end).

### S06 — Telescope (`01:38.00–01:58.00`, `20.00 s`) — `KF016`, `KF017`
- Approaches brass tripod telescope (`01:40`, `KF016`, `[X] PONDER`).
- Hard cut to rooftop silhouettes (`01:45`, `KF017`): cratered full moon and **giant rotating golden cheese wedge** with orbiting chunks, `[X] EXIT` centered.

### S07 — Wardrobe UI (`01:58.00–02:49.00`, `51.00 s`) — `KF018`–`KF024`
- Opens illuminated armoire (`[X] CUSTOMIZE LOADOUT`, `02:00`, `KF018`).
- **`WARDROBE`** (`02:05–02:45`, `KF019`–`KF024`): `[LB] The Spider` vs `The Chameleon [RB]` (`LOCKED`); `Edit Loadout` slots `1–4` (`Zipwire`, `Smoke Bomb`, `Insult Fairy` `LOCKED`, `Vistara Diamond` cannot be swapped out); `Head` (`Eyepatch` `LOCKED`), `Body` (`Tarantula Alternate` `LOCKED`), `Calling Card` (`Magic Calling Card` `LOCKED`).

### S08 — Pause & Settings UI (`02:49.00–03:19.00`, `30.00 s`) — `KF025`–`KF028`
- Opens Settings: **`GENERAL`** (`English`, `Sprint Toggle`, `02:55`, `KF025`), **`VIDEO`** (`Windowed`, `1920 x 1440`, `FPS Limit Unlimited`, `Field of View 86`, `Custom`, `Low`/`Medium`, `03:00`, `KF026`), **`AUDIO`** (`Master 14`, `Music 4`, `SFX 100`, `Dialogue 100`, `03:10`, `KF027`), and Den pause modal (`03:18`, `KF028`).

### S09 — Map Confirmation Modal (`03:19.00–03:22.00`, `3.00 s`) — `KF029`
- **`Join Mission with these settings? / Difficulty: Novice / Mode: Solo`**, `[A] PREPARE FOR MISSION`, `[B] CANCEL` (`03:20`, `KF029`), followed by brief loading flash.

### S10 — Mission Preparation & 6 s Countdown (`03:22.00–03:34.50`, `12.50 s`) — `KF030`, `KF031`
- **`MISSION PREPARATION`** (`Mode: Solo`, `Difficulty: Novice`, `03:25`, `KF030`): **`CONSTABLES' GUILDHALL`**, **`Vault Heist`** (**`Time Limit: 120 minutes`**, *"A rare bust called the Warburg Effigy is being held at the Guildhall for safekeeping..."*), **`Contract Inactive`**.
- Readies up (`[X] READY` → `READY` + `[X] UNREADY`), triggering `MISSION STARTING IN 6...` → `1...` (`03:29–03:34`, `KF031`).

### S11 — Loading Screen 2 (`03:34.50–03:39.50`, `5.00 s`) — `KF032`
- Kilcairn skyline illustration with dirigibles, moon, spinner + **`LOADING...`** (`03:35`, `KF032`).

### S12 — Briefing Letter (`03:39.50–03:47.50`, `8.00 s`) — `KF033`
- Parchment over blurred safe-room/alley backdrop (`03:40`, `KF033`): *"Esteemed Colleague - Steal the magical artifact known as the Warburg Effigy. The Constabulary are keeping it in one of their vaults. Once you have it, we will provide a magic door for your escape. 120 minutes. Don't be late. The door will only last for 20 minutes once summoned. - We'll be in touch."* **`[A] CONTINUE`**.

### S13 — Safe-Room Spawn & Gate Approach (`03:47.50–04:18.00`, `30.50 s`) — `KF034`–`KF036`
- Spawns with `(£) 0`, `Mission: Steal Warburg Effigy`, hotbar `[1]` Zipwire, `[2]` Smoke Bomb, `[4]` Vistara Diamond.
- Exits safe-room portal (`03:50`, `KF034`), views green house safe-room icon (`03:55`, `KF035`), approaches `CONSTABLES' GUILDHALL` wrought-iron gate (`04:15`, `KF036`).

### S14 — Map, Clues & Ping Wheel (`04:18.00–04:58.00`, `40.00 s`) — `KF037`–`KF040`
- Opens `MAP`: **`CONSTABLES' GUILDHALL`** **`FIRST FLOOR`** (`119:27`, `AUTO`, `04:20`, `KF037`), **`BASEMENT`** (`119:23`, `???` vault, `04:25`, `KF038`), **`CLUES`** (`Main Objective: Steal the Warburg Effigy`, `119:19`, `04:30`, `KF039`).
- Opens radial Ping Menu (`[RB] [HOLD] PING MENU` → `ALERT`, `04:55`, `KF040`).

### S15 — Smoke Bomb & First Guard Takedown (`04:58.00–05:30.00`, `32.00 s`) — `KF041`–`KF043`
- Equips Smoke Bomb `[2]` (`05:00`, `KF041`), throws onto gate steps, engulfing patrolling guard in opaque grey-white plume (`05:15`, `KF042`).
- Pickpockets/takedowns guard (`[X] [HOLD] TAKEDOWN`, `05:20`, `KF043`), acquiring **`Guildhall Key`** (bottom-left HUD).

### S16 — Streets, Vintage Truck & Second Guard (`05:30.00–07:05.00`, `95.00 s`) — `KF044`–`KF047`
- Walks past vertical gold **`MACLEOD`** sign (`05:30`, `KF044`), interacts with parked vintage truck (`[X] INTERACT`, `05:40`, `KF045`), passes `Mac Neish / Jeweller` street (`06:05`, `KF046`).
- Takedowns second street guard (`06:50`, `KF047`, prompt shows `Already Have Key`).

### S17 — Courtyard, Zipwire Gate & Turret Bot (`07:05.00–08:44.00`, `99.00 s`) — `KF048`–`KF052`
- Crosses courtyard steps (`07:20`, `KF048`), Zipwires to gate pillar (`07:40`, `KF049`).
- Encounters tripod turret bot switching from warm-white searchlight (`08:05`, `KF050`) to red alert beam (`08:10`, `KF051`), drawing a patrolling guard (`08:40`, `KF052`).

### S18 — Death 1 & Respawn (`08:44.00–08:57.00`, `13.00 s`) — `KF053`–`KF056`
- Guard's glowing blue electric baton strikes player at `08:42.3` (`1P` arms flash violet/blue electric), and turret bot finishes player off with a cyan electric lightning bolt at `08:45.3` (`KF053`), top-left toast **`Johnny Cipher was knocked out by the guards`**, **`Time Until Respawn: 0:04..0:00`** (`08:47`, `KF054`).
- Holds `[X] [HOLD] RESPAWN` (`08:51`, `KF055`) over glowing magenta portal; respawns at **`08:55`** (`Johnny Cipher has respawned`, `KF056`), adding a skull icon beside the compass.

### S19 — Second Approach & `KELVIN` Crane (`08:57.00–10:25.00`, `88.00 s`) — `KF057`–`KF060`
- Scans gate with `Vistara Diamond` `[4]` (`09:30`, `KF057`), crosses twin-griffin courtyard (`09:40`, `KF058`), passes `KELVIN` sign & crane (`10:05`, `KF059`) toward purple rooftop spotlight (`10:40`, `KF060`).

### S20 — Rooftops, Turret & Window Interior Entry (`10:25.00–11:50.00`, `85.00 s`) — `KF061`–`KF063`
- Navigates past rooftop turret bot (`10:55`, `KF061`) and industrial tank yard (`11:10`, `KF062`), entering Guildhall interior through upper window (`11:45`, `KF063`).

### S21 — Billiard Room & Guard Baton Melee (`11:50.00–13:07.00`, `77.00 s`) — `KF064`–`KF066`
- Crosses billiard room (`12:05`, `KF064`), takes guard baton melee hit (`12:25`, `KF065`, Health Bar appears top-left), Zipwires up safe-room corridor (`12:35`, `KF066`).

### S22 — Death 2 & Safe-Room Enemy-Disperse Respawn (`13:07.00–13:30.00`, `23.00 s`) — `KF067`–`KF070`
- Knocked out at `13:07` (`Time Until Respawn: 0:03`, `KF067`).
- Respawn blocked at `13:15` (`KF068`) with message **`An enemy exists within the safe room, wait for them to disperse`** while a **green translucent guard silhouette** patrols inside the safe room (`13:22`, `KF069`). Respawns once clear (`13:30`, `KF070`).

### S23 — Foyer & Purple Arcane Ward (`13:30.00–14:38.00`, `68.00 s`) — `KF071`, `KF072`
- Descends to foyer overlook (`14:15`, `KF071`) sealed by purple crystalline arcane ward barriers and green thorny vines (`14:25`, `KF072`).

### S24 — Death 3 & Respawn (`14:38.00–14:48.00`, `10.00 s`) — `KF073`
- Knocked out by foyer ward (`14:39`, `KF073`, `Time Until Respawn: 0:03`) → respawns at `14:47`.

### S25 — First Loot, Vines & Barnaby Clue (`14:48.00–16:40.00`, `112.00 s`) — `KF074`–`KF077`
- Reaches purple-lit foyer (`15:45`, `KF074`), collects first loot (`(£) 45`, `15:55`, `KF075`), triggers green vines + red alarm (`16:10`, `KF076`), reads Barnaby clue (`16:35`, `KF077`: *"Worthington - That horse painting in the director's office isn't what it looks like. - Barnaby"*).

### S26 — Library Display Case, `Vistara` & Desk (`16:40.00–19:30.00`, `170.00 s`) — `KF078`–`KF081`, `KF108`
- Picks lock on glass display case (`17:42.5–17:45.0`, `KF108`: circular keyhole overlay, 2 gold tumblers turning green, **`PRESS [X] TO CRACK`** / **`PRESS [B] TO CANCEL`**), opens case (`17:45`, `KF078`), and takes **`Owl Statue`** (`£45 → £420`, `17:55`, `KF079`).
- Tracks guards as RED silhouettes with `Vistara Diamond` behind filing cabinets (`18:15`, `KF080`); loots rolltop desk (`£745`, `19:15`, `KF081`).

### S27 — Vault-Key Gate & Checkered Hall (`19:30.00–21:05.00`, `95.00 s`) — `KF082`
- Checks locked door showing **`Requires Vault Key to Unlock`** (`20:05`, `KF082`), takedowns guard, collects checkered-hall loot (`£745 → £790`).

### S28 — Loot Stash Deposit (`21:05.00–21:21.00`, `16.00 s`) — `KF083`
- Deposits all carried loot into safe-room stash (`21:10`, `KF083`), displaying toast **`790 worth of loot added to the stash (now 790)`** (`£790 → £0` carried).

### S29 — Death 4 & Respawn (`21:21.00–21:34.00`, `13.00 s`) — `KF084`
- Knocked out by foyer ward (`21:25`, `KF084`) with `£0` carried; `£790` remains safely banked in stash.

### S30 — Second Run & Commissioner Clue (`21:34.00–23:35.00`, `121.00 s`) — `KF085`
- Reads Commissioner clue (`22:00`, `KF085`: *"Please relocate all notable valuables to the Chambers Vault. Nothing else has the right level of shielding. - Commissioner's Office"*), descends toward basement.

### S31 — Chambers Vault Exterior & Cellar Loot (`23:35.00–25:55.00`, `140.00 s`) — `KF086`, `KF087`
- Locates giant circular steel **Chambers Vault** door (`23:50`, `KF086`), loots storage/cellar (`£0 → £515`), crosses purple-spotlight foyer (`24:55`, `KF087`).

### S32 — Crypt Chest & `Hippo Statue` (`25:55.00–27:10.00`, `75.00 s`) — `KF088`, `KF109`
- Descends into cellar/crypt, picks lock on wooden chest (`[X] PICK LOCK`, **`LOCK LEVEL 1`**, `26:16`, `KF109` → 1-tumbler crack `26:16.5–26:17.5`), opens chest (`26:20`, `KF088`, `Hippo Statue`, `£515 → £740 → £885`), approaches locked crypt gate.

### S33 — Crypt Tripwires, `Vistara` & Carry/Drop (`27:10.00–29:50.00`, `160.00 s`) — `KF089`–`KF091`
- Uses `Vistara Diamond` in purple-misted crypt (`27:15`, `KF089`), crosses diagonal crisscrossing white tripwire beams and red floor pressure plates (`28:00`, `KF090`, revealing RED guard silhouettes with floating red key icons on their belts at `28:09–28:14`), carries/drops green bottle with **`[LT] DROP`** (`28:45`, `KF091`), takes `Cat Statue` (`£885 → £1,355`).

### S34 — Map, Goo Pipe & `Vault Key` (`29:50.00–32:10.00`, `140.00 s`) — `KF092`–`KF094`, `KF110`
- Checks `MAP` (`FIRST FLOOR` `93:53`, `29:55`, `KF092`), turns wall pipe valve (`[X] TURN VALVE`, `30:34.0`) triggering a **purple goo pipe eruption** across the checkered foyer floor (`30:36.5–30:41.5`, `KF110`), then pickpockets/takedowns parlor guard to acquire **`Vault Key`** (`31:50`, `KF094`, both `Guildhall Key` and `Vault Key` shown).

### S35 — Chambers Vault Unlock & Loot (`32:10.00–33:55.00`, `105.00 s`) — `KF095`, `KF096`
- Returns to Chambers Vault (`32:50`, `KF095`), unlocks circular vault door (**`You opened the vault!`**), triggers purple vault beam & red alarm (`32:55`, `KF096`), loots vault (`£1,355 → £2,355`).

### S36 — Warburg Effigy Grab & `2ND FLOOR EXIT` (`33:55.00–35:13.00`, `78.00 s`) — `KF097`, `KF098`
- Approaches glowing golden **Warburg Effigy** bust on pedestal (`33:55`, `KF097`).
- Grabs Warburg Effigy (`34:00`, `KF098`): **`Johnny Cipher took the Warburg Effigy!`**, **`Quest objective is complete! (for now)`**, carried loot jumps `£2,355 → £4,855`, and red **`2ND FLOOR EXIT 19:57`** timer begins.

### S37 — Death 5 & Loot Drop (`35:13.00–35:27.00`, `14.00 s`) — `KF099`, `KF100`
- Guard melee KO impact (`35:13`, `KF099`) drops all carried items (`Johnny Cipher dropped the Hippo Statue!`, `Chalice`, `Warburg Effigy`, `35:20`, `KF100`), reverting objective to **`Quest objective is no longer complete.`** (`£4,855 → £0`).

### S38 — Loot Recovery & Escape Portal (`35:27.00–37:02.50`, `95.50 s`) — `KF101`, `KF102`
- Runs back to crypt table (`36:00`, `KF101`), recovers `Silver Vase`, `Chalice`, and `Warburg Effigy` (`£0 → £2,845`, objective re-completed).
- Ascends stairs, evades guard, and enters glowing purple **`2ND FLOOR EXIT`** portal at `16:54` remaining (`36:58`, `KF102`).

### S39 — Spectate, `MISSION SUCCESS!` & `XP BREAKDOWN` (`37:02.50–37:28.50`, `26.00 s`) — `KF103`–`KF105`
- Brief black spectate transition (`37:03–37:05`, `KF103`: `2,845 Johnny Cipher`, `VIEW THE NEXT/PREVIOUS PLAYER`) → `LOADING...` (`37:06`).
- **`MISSION SUCCESS!`** Haul Screen (`37:07–37:16`, `KF104`): `You got out with the Warburg Effigy! + £1,000`, `Contract Inactive`, `Cash in Hand: £2,845`, `Stashed Cash: £790`, **`Total Haul: £4,635`**, **`Your Total Assets: £25,910`** (`26,275 - 5,000 + 4,635`).
- **`XP BREAKDOWN`** (`37:17–37:28`, `KF105`): `Level 4`, `94/500 → 244/500` (`+150 XP`), `Getaway Successful: 100`, `Mission Successful: 20`, `Major Loot: 12`, `Minor Loot: 18`, `Matchmaking Bonus: 0`.

### S40 — Den Return & Pause Menu (`37:28.50–37:35.75`, `7.25 s`) — `KF106`, `KF107`
- Returns directly to Thieves' Den moonlit attic (`37:29`, `KF106`), opens Pause Menu (`37:31–37:35.75`, `KF107`: `RESUME / SETTINGS / RETURN TO MAIN MENU / QUIT TO DESKTOP`, build `1.5.148559`).
