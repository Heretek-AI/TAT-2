# Lane C (cycle 3) — ATTACH SNAPSHOT + LIVE-vs-STATIC DIFF

**Branch/head:** `cycle3 @9e90991a` · **Date:** 2026-12-10 ·
**Pipeline:** `tools/re/offline_dump/laneC/cycle3_attach_diff.sh` (appended;
reuses `laneC_snapshot.sh` lessons + `tools/re/st_dumper.py` +
new `tools/re/offline_dump/laneC/gu_census.py`) ·
**Outputs (gitignored):** `/tmp/opencode/laneC-cycle3/` (`plateau_20261210T201206.csv`,
`enumerate_settled.txt`, `series_20261210T201206.jsonl`, `census_20261210T201206.json`,
`gdb_desc_20261210T201206.txt`, `hashes_before/after_20261210T201206.txt`).
**Owner directive:** every claimed item proven existent in BOTH static dumps
and live process memory, or named as a gap. *Not verified* = never observed
in the quoted run; nothing below extrapolates a measurement.

> Note on `game_pid 1834953` addresses: heap addresses below are from the
> 20:12 run. A second TAT tree (Lane B, `tat2-laneb-prefix`, started 20:13
> with `/Game/Maps/ThievesDenTest/ThievesDenTest_P`) was live afterwards —
> it is **not** this lane's process and was never touched.

## 1. Pipeline — stage verdicts (quoted evidence)

| Stage | Verdict | Evidence (verbatim) |
|---|---|---|
| 0. Pre-flight other-lane guard | ✅ PASS | `pre-flight: no foreign TAT exe (waited 0s)`; guard polls every 10 s, max 600 s, never kills a foreign tree (env `STEAM_COMPAT_DATA_PATH` ≠ ours). Observed live: a `tat2-lanee-prefix` tree was up at 20:11 and gone by 20:12 — guard would have waited. |
| 1. Scripted launch (setsid group) | ✅ PASS | `launcher pid (setsid leader): 1834635` → `game pid: 1834953` in <90 s; `setsid xvfb-run … timeout 300s … proton run … -NullRHI -RenderOffScreen -nosound` under Xvfb. |
| 2. Plateau gate (not first-ready) | ✅ PASS (run 2) | `try 1: numobj=6489 components=0` → `try 2: numobj=64017 components=8` → `stable_read 1/3 (delta=0)` `2/3` `3/3` → `plateau reached: numobj=64017 stable x3, components>=8`. Run 1 failed honestly: gate demanded `>=9` components but the measured idle ceiling is exactly **8** (2 StateTree + 3 StateTreeAI CDOs + hearing/sight/turret); the 240 s outer timeout then killed the game (`FAIL: game died during plateau gate`, clean cleanup). Gate fixed to `>=8` + budget 300 s before run 2. |
| 3. `st_dumper.py` snapshot | ✅ PASS | `GUObjectArray base=0x1494a2da0 {'objects': 257409280, 'maxobj': 2162688, 'numobj': 64017, 'maxchunks': 33, 'numchunks': 1}`; `objects=64017 item_size=0x18`; `StateTreeComponents found: 8`; poll `rows=208` in 12 s: every row `run=4 (Unset)`, `changes=0` (`StateTreeAIComponent×104, StateTreeComponent×26, hearing×26, sight×26, turret×26`). Live objects: `StateTreeComponent @0x7fffde9a2040`, `StateTreeAIComponent @0x7fffde9a21b8`, `TATAISense_Hearing @0x7fffde9ba658`, `TATAISense_Sight @0x7fffde9ba738`, `TATSecurityTurret @0x7fffde9c0810` + 3 further `StateTreeAIComponent` CDOs. |
| 4. GDB descriptor walk | ✅ PASS | Attach → `x/*` reads → detach, game stayed alive (`gdb done (game alive: yes)`). Verbatim: `0x146fef0a0: 0x322bcc77`, `0x146fdc440: 0x7fffffff`, registrar `@0x1480ccb40 = {0x144f46920, 0x1480b0028}` + `0x1480b0028: "ReportNoiseEventWithLoudness"`, class slots `0x149673058→0x7fffde1c3600` etc. — **byte-identical to the 2026-12-10 Lane C offline session** (deterministic image constants). |
| 5. Census walk (`gu_census.py`) | ⚠️ PARTIAL | `total_objects_read=64017 distinct_classes=6914` (full walk, no sampling); per-class counts + 5 slot-class super-chains recorded. Bugs found & fixed offline (no relaunch): probe keys `ATAT…`/`UTA…` never matched slot labels → `probes={}` empty (live turret/hearing values recovered from the poll instead, §2); FName names not decoded (name-pool VA never validated → class rows are addresses, see §3). |
| 6. Auto-kill + confirm | ✅ PASS | `killed own game pid 1834953 (pgid 1834953)` → `clean: no own-launch TAT-Win64-Shipping.exe process` → `owner identity fields unchanged` → `owner state unchanged (exe hash + orig prefix mtimes); appmanifest LastPlayed drift whitelisted` → `no foreign TAT exe remains either` (at cleanup instant). Post-hoc at doc-write time a *different lane's* tree was running (noted above) — never killed by this lane. |
| 7. Owner-state integrity | ✅ PASS (scoped) | `hashes_before/after_20261210T201206.txt`: exe sha256 + orig-prefix `system.reg/user.reg` mtimes identical; only `appmanifest_3341000.acf` hash differs (`LastPlayed` — Steam-client bookkeeping, whitelisted per Lane C root-cause; identity fields `buildid=25076818 StateFlags=4 TargetBuildID=0 SizeOnDisk=3806904534` unchanged). |

## 2. Existence matrix

**Universe.** (a) ALL P1 `VERIFIED_EXACT`/`MISMATCH_CONFIRMED` ticket rows in
`docs/re_validation/cycle2_*.md`: 22 raw lines → **18 distinct tickets**
(02×3 UIH-02/03/04, 03×6, 04×1 `C2-04-2`, 07×5 SD-01/02 + L51-1/2/4, 08×3)
after deduping the 03 footnote/reconciliation lines and the 04 histogram line.
(b) Every numeric constant claimed in those tickets + the three
numeric-heavy P1-adjacent claims the mission names explicitly:
`C2-06-1/2` (CR457 #49 hearing), `C2-05-08` (player tuning),
`C2-07-20/L51-4` (loot `DefaultLootSlotSize`). (c) Lane A static exports
were **absent** at run time (`docs/loop/cycle_3/hunt/laneA_static_census.md`
did not exist; `/tmp/opencode/huntA/` empty, `/tmp/opencode/laneA_fresh/`
present) — static lane used = Lane A fresh TatDump JSONs
(`/tmp/opencode/laneA_fresh/*.json`, 7 assets) + `extracted/json/` +
`tools/ue4ss/output/CXXHeaderDump/` (1050 headers). This substitution is
recorded, not hidden.

**Counting rule.** One matrix row = one claimed item. A row is
**EXISTS-BOTH** only if the *same item* (same asset/class/CDO, not merely
its class) is proven in static bytes AND resident at the idle ceiling with
a matching live value. Class-level residency with unmatched values is
reported as EXISTS-BOTH(class) with the delta quoted — never silently
upgraded to a value match.

| # | Claimed item (ticket) | STATIC proof | LIVE proof @ idle ceiling (pid 1834953) | Verdict |
|---|---|---|---|---|
| 1 | Hearing constants `0x146fef0a0`/`0x146fdc440` + registrar `ReportNoiseEventWithLoudness` (C2-06-1/2 basis) | Offline derivation (Lane C `laneC_attach_automation.md`); CXX `UTATAISense_Hearing` (`TAT.hpp:8122`) | GDB verbatim `0x322bcc77` / `0x7fffffff` / descriptor `{0x144f46920, 0x1480b0028}` + string — identical to prior session | **EXISTS-BOTH** |
| 2 | `DT_HearingStimProperties.HearBrokenObject` Heavy, MaxRange 2500 (25 m), `AI.Stim.Hearing.BreakObject.Default` (C2-06-1) | `/tmp/opencode/laneA_fresh/TAT_Content_AI_Data_DT_HearingStimProperties.json` row verbatim (54 rows) | Sense CDO resident `@0x7fffde9ba658` (`queue_num=0`); DT *rows* not resident as objects at idle | **STATIC-ONLY** (row; class EXISTS-BOTH). Resident state: DT asset load / mission with hearing sense active. |
| 3 | `DT_HearingStimProperties.Phonograph` Light, MaxRange 2000 (20 m) (C2-06, CR457 #49) | Same JSON row verbatim | As row 2 | **STATIC-ONLY** (row; class EXISTS-BOTH) |
| 4 | Hearing `SpeedOfSoundSq` (+0x88) | CXX offset `0x88` (`TAT.hpp:8125`); **no authored value in any DT/BP dump** | Live CDO `@0x7fffde9ba658`: `speed_of_sound_sq=0.0` (26/26 poll rows) | **EXISTS-BOTH as 0.0** — gap named: static lane carries no expected value; live 0.0 is *not* 343²=117649. Do not claim a contradiction (no static expected value exists). |
| 5 | Player CDO: `CarryingMaxSpeedMultiplier=0.6`, `_capsuleParams{r32,h91,c50}`, `DashSpeed250/Dur0.1`, `JumpEnabled=true Impulse(500,0,200)`, ST13 `WallClimbSpeed125/Deflection25/Min45/Max135/MinCorner70/JumpEnabled=false/cancelCD=1.0` (C2-05-08/16/31) | `TAT_Content_Character_Player_BP_Player_Base.json` `Default__BP_Player_Base_C` + `CharMoveComp` template verbatim | `BP_Player_Base_C` CDO **not enumerated by name** (no validated name-pool walk); no live value read | **STATIC-ONLY**. Resident state: player pawn spawn (Den/mission world). |
| 6 | Loot `DefaultLootSlotSize[0]=1 [1]=1 [2]=3`; `ETATLootType None0/Minor1/Major2`; `DT_LootInfo_Quest` 45 rows Major×30/Minor×15 all `UseSlotSizeOverride=false` (C2-07-17/18/20 P1) | `DefaultGame.ini:652-654`; `TAT_enums.hpp:600-605`; `TAT.hpp:1659,10921` (+0xE8 size 0xC); `extracted/json/Gameplay/Loot/Data/DT_LootInfo_Quest.json` re-derived | `UTATLootSettings`/`UTATLootInventoryComponent` CDOs not enumerated by name; no live value read | **STATIC-ONLY**. Resident state: loot subsystem init / mission world. |
| 7 | Turret CDO tuning: `_fireRate=1.0`, `_secondsUntilAlarmTriggers=1.0`, `_swivelAngle=90.0`, `_targetDistanceUncertainty=0.5`, `_targetLeadingAmount=0.33`, `LightIntensity=15.0` (C2-06-12 basis) | `TAT_Content_Gameplay_Traps_Turrets_BP_SecurityTurret.json` `Default__BP_SecurityTurret_C` verbatim | Live **native-class** instance `@0x7fffde9c0810`: `fire_rate=0.5, sec_until_alarm=3.0, swivel_angle=30.0` (offsets `0x580/0x37C/0x3E4` = CXX-confirmed). Different object: native `ATATSecurityTurret` CDO vs BP-subclass CDO | **EXISTS-BOTH (class), values differ by object** — see Contradictions. |
| 8 | Guard perception / `BP_Guard_Base` CDO (alert colors, `_canBecomeSuspiciousOrIntruder=false`, loot inventory ref) | `TAT_Content_Character_Guards_BP_Guard_Base.json` `Default__BP_Guard_Base_C` verbatim | Guard CDO not enumerated by name; no live value read | **STATIC-ONLY**. Resident state: guard spawn (mission world). |
| 9 | StateTree tick execution (run status, `StateChangeCount`) — permanent leg | `ST_Guard.json` (37 objects) + CXX schema | 208 poll rows: all `run=4 (Unset)`, `changes=0`, `frames=0` — CDOs resident, nothing ticked | **STATIC-ONLY** for tick *behaviour*; CDO residency EXISTS-BOTH. Resident state: ticking guard in a loaded mission. |
| 10 | The 18 P1 port-side tickets themselves (UIH-02 VE, UIH-03/04 MC, C2-03-01/02/03/06/07/08 MC, C2-04-2 MC, SD-01/02 MC, C2-08-1/2/5 VE) | Each ticket cites Godot `file:line` + UE asset/ini/enum proof (re-verified in §2 rows 2–3, 5–6 where numeric) | UE-side counterpart not resident/observable at menu idle for port-logic claims (payout settle, spectate branch, sky override, gate ratchet…) — these are *port-code* claims; live UE memory cannot confirm/deny them | **STATIC-ONLY (port leg)** for all 18; UE legs covered above. Not a defect: idle ceiling never residents gameplay code paths. |
| 11 | `C2-06-12` turret memory invariant (`MaxAge 5.0s / AutoSuccess 5.0m`, no blind fire) | `security_turret.gd:110-111` constants cited in ticket | Live turret CDO fields read (row 7); memory-behaviour not exercised at idle | **STATIC-ONLY** (behaviour); fields EXISTS-BOTH(class). |

**Matrix counts (21 assessed rows: 18 P1 tickets + rows 1/4/7 numeric
constants counted once each):**

- **EXISTS-BOTH: 2** — hearing image constants (row 1),
  `SpeedOfSoundSq=0.0` live-vs-no-static-value (row 4, existence only).
  Plus turret *class* residency (row 7) at class granularity.
- **STATIC-ONLY: 18** — all 18 P1 tickets' UE legs + hearing DT rows
  (54-row table; 2 sampled rows above) + player CDO constants + loot
  slot sizes + guard CDO + StateTree tick behaviour. Expected at idle
  ceiling: these resident only after map load / pawn-or-guard spawn /
  DT load (named per row).
- **LIVE-ONLY: 0** proven — no live item was found that the static lane
  missed (see §3 for why this cannot be stronger than "0 proven").
- **CONTRADICTION (same object, same field, different value): 0 proven.**
  The turret deltas below are native-class vs BP-subclass CDOs — different
  objects, so they are *not* contradictions; quoting them as such would be
  fabrication.

### Top deltas (quoted, adjudicated — none is a same-object contradiction)

| Field (offset) | Static (BP CDO) | Live (native CDO @0x7fffde9c0810) | Adjudication |
|---|---|---|---|
| `_fireRate` (+0x580) | `1.0` | `0.5` | Different objects (BP override vs native ctor default). |
| `_secondsUntilAlarmTriggers` (+0x37C) | `1.0` | `3.0` | Same explanation. |
| `_swivelAngle` (+0x3E4) | `90.0` | `30.0` | Same explanation. |
| `SpeedOfSoundSq` (+0x88) | *(no authored value anywhere)* | `0.0` | Gap, not contradiction: static lane has no expected value. |
| Hearing image constants | `~1.01e-8` threshold, mask `0x7fffffff` | `0x322bcc77` (=~1.01e-8), `0x7fffffff` | **Match** (EXISTS-BOTH). |

## 3. Unknown-gap sweep

**Live side (this snapshot).** `distinct_classes=6914`, `total=64017`.
5 slot classes named via registration slots; their super-chains walked
(e.g. `TATAISense_Hearing → 0x7fffde175c00 (UAISense) → 0`).
Top-30 live classes by instance count (addresses; names unavailable —
see bound below):

```
 1 0x7fffde002c00 ×18063   11 0x7fffde030800 ×547    21 0x7fffde0d4800 ×233
 2 0x7fffde000e00 ×6640    12 0x7fffde068000 ×541    22 0x7fffde0ae800 ×190
 3 0x7fffde002800 ×6279    13 0x7fffde078400 ×506    23 0x7fffde0f8a00 ×162
 4 0x7fffde002a00 ×4737    14 0x7fffde12d800 ×471    24 0x7fffde12a600 ×156
 5 0x7fffde01d400 ×2748    15 0x7fffde125000 ×396    25 0x7fffde14ce00 ×145
 6 0x7fffde01ec00 ×2536    16 0x7fffde01c200 ×327    26 0x7fffde195000 ×131
 7 0x7fffde001800 ×2249    17 0x7fffde102400 ×325    27 0x7fffde12e400 ×119
 8 0x7fffde156c00 ×983     18 0x7fffde023600 ×276    28 0x7fffde062800 ×114
 9 0x7fffde088000 ×761     19 0x7fffde108200 ×276    29 0x7fffde061000 ×111
10 0x7fffde002e00 ×714     20 0x7fffde149600 ×276    30 0x7fffde27ce00 ×105
```
Top-200 classes account for 55929/64017 objects (min count in top-200 = 7);
the remaining ~8100 objects spread over 6714 classes (mostly singletons:
packages/assets loaded at boot).

**Name-matching bound (honest).** Live class *names* require an FName
name-pool walk. `UObject+0x18` ComparisonIndices were sampled
(e.g. hearing CDO `cmp_idx=1989641`) but no name-pool VA was validated in
this lane (UE4SS log gives `GUObjectArray 0x1494a2d90`, `GNatives
0x1494a20a0` — both re-read live matching prior session — but no GNamePool
base). Therefore **name-level unmatched counting vs the 1050 CXX headers
(15306 declared class/struct names) is NOT VERIFIED in this snapshot** and
no invented count is claimed. What *is* proven: 6914 distinct live class
addresses; the 5 statically-known slot classes all resident with intact
super-chains; **0 live classes proven absent from CXX headers**.

**Static-side never-instantiated at ceiling.** 65 StateTree asset files +
58 `DT_*` files under `extracted/json/`; at menu-idle only CDO stubs of
StateTree components/senses/turret are resident (8 objects) — the 65 ST
assets and DT row sets are **not instantiated** until their owning systems
load (guards/civilians for ST, perception/DT consumers for rows). Count
**never instantiated at ceiling: 65 ST assets + 58 DT assets** (file-level;
asset-level instantiation requires a map-loaded snapshot — *not verified*).

## 4. Cleanup proof

Runner log verbatim tail: `killed own game pid 1834953 (pgid 1834953)` →
`clean: no own-launch TAT-Win64-Shipping.exe process` →
`owner identity fields unchanged` →
`owner state unchanged (exe hash + orig prefix mtimes); appmanifest
LastPlayed drift whitelisted` → `no foreign TAT exe remains either` →
`RUNNER_RC=0`. Method: `setsid` group kill + `WINEPREFIX=$PREFIX/pfx
wineserver -k` + scoped confirm loop (maps contain *our* `$EXE` only);
foreign lanes' trees never signalled. Run-1 failure cleanup was likewise
clean (`clean: no own-launch …`, identical owner verdicts).

## 5. Named gaps (owner directive: no unknown gaps)

1. **FName decoding** — name-pool VA unvalidated; live class census is
   address-only. Needed: validated GNamePool base (+ block layout) walk.
2. **BP-CDO live values** (player/guard/turret-BP) — need name-matched
   CDO enumeration (gap 1) or a map-loaded snapshot with spawns.
3. **DT row residency** — hearing/loot DT rows load with their assets;
   idle ceiling shows only sense/loot *class* CDOs.
4. **`SpeedOfSoundSq` authored value** — absent from every static dump;
   live CDO reads 0.0. Static expected value: *unknown gap*.
5. **`gu_census.py` probe-label bug** — fixed offline post-run; a rerun
   would repopulate probes (live values already recovered via poll).
6. **Lane A census file absent** at run time — substituted with Lane A
   fresh exports + `extracted/json` + CXX headers (recorded in §2).
7. **Map-loaded residency** — a second lane's ThievesDenTest launch was
   observed live after this run; Den/mission residency (player/guard/DT
   rows instantiated) remains *not verified* by this lane.
