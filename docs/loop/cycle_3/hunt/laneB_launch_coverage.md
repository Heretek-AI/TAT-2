# Lane B (cycle-3) — Unattended launch coverage: live-vs-static delta

**Branch:** `cycle3` @ `9e90991a` · **Host build:** app 3341000 buildid `25076818`
(exe sha256 `a774ee8f…a65164`, verified unchanged after every run) ·
**Scripts:** `tools/re/offline_dump/laneB/coverage_run.sh`,
`live_census.py`, `LaneBCoverage.lua` · **Evidence (gitignored):**
`/tmp/opencode/tat2-laneb-out/cycle3/{R1,R2,R3d,R4,R5}/`

## Verdict

Five unattended launches, five distinct levers, **one identical ceiling**:
exe boot → engine init → menu-state GUObjectArray settle (64,017 objects) →
CDO/template layer readable — **no map travel, no ticking gameplay actors,
no TAT.log** in any run. The ceiling is not a launch failure: the process
stays up its full time-box at 100%+ CPU and is fully readable via
`process_vm_readv`. It is the **gated boot state**: every travel lever
(positional map arg, `-ExecCmds=open`, UE4SS auto-exec Lua, scripted
xdotool input on a rendered surface) was tried unattended and none crossed
into a loaded world. Tick/body semantics remain unreachable without either
an interactive play session or a controlled exec hook the shipping build
actually honors (see Blockers).

## 1. Baseline reproduce (R1) — census reconciled

Args `-NullRHI -RenderOffScreen -nosound -log`, 240 s budget, Xvfb `:97`,
setsid process group, copied install + copied prefix.

```
game pid: 1834953
settle try 1 rc=1 numobj=0 components=?
settle try 2 rc=0 numobj=64017 components=8
settle try 3 rc=0 numobj=64017 components=8
settle try 4 rc=0 numobj=64017 components=8
GUObjectArray base=0x1494a2da0 {'objects': 257409280, 'maxobj': 2162688, 'numobj': 64017, 'maxchunks': 33, 'numchunks': 1}
objects=64017 item_size=0x18
StateTreeComponents found: 8   (5 StateTreeAIComponent + 1 StateTreeComponent + Hearing + Sight + Turret senses, all run=4 Unset / frames=0 / changes=0)
```

**Census variance reconciled.** All prior sightings are the same settled
state sampled at different moments:

| Source | numobj | Note |
|---|---|---|
| Lane B (prior) | 63,775 | enumerate before last registration wave |
| Lane C (prior) | 64,017 | settled |
| **This lane R1/R2/R3d** | **64,017** | plateau-confirmed (3 identical reads) |
| R4 (UE4SS staged) | 64,018 | +1 (UE4SS dll touched the array; see §3) |
| R5 (rendered, no `-NullRHI`) | 64,110 at settle → 63,852 census | +93 RHI/device objects, then −258 GC sweep |

The 242-object gap (63,775 → 64,017) is the tail of class registration
reached by waiting for the plateau (two consecutive identical reads with
≥8 components) instead of snapshotting on first validation. Warm-up reads
show `numobj=6,489` (engine core) then `64,017` — nothing between.

Deep census (`live_census.py`): **6,914 distinct classes** (R5: 6,913),
**6,279 UClass instances**, item size `0x18`, 1 chunk. Top classes by
instance count: `0x7fffde002c00`×18,063, `0x7fffde000e00`×6,640,
`0x7fffde002800` (UClass)×6,279, `0x7fffde002a00`×4,737,
`0x7fffde01d400`×2,748. **FNamePool namer failed in all 5 runs**
(`FNamePool: NOT FOUND`) — the two-stage scan validated against known
names but the blocks array was never matched (see Blockers B-FN); class
identity therefore stays at hex-pointer level for names, with the 5
`st_dumper` slot classes named. Consequently: 0 named CDOs, DataTable/
World instance counts unverified by name this session (chain-walk counts
require the resolved class ptrs; not quoted as measurements).

Polls (1,384 rows total across R1–R5): every StateTree row `run=4`,
`changes=0`, `frames=0`; hearing queue empty every row in every run.

## 2. Push-further attempts (each ≤300 s, timeout-wrapped)

| Run | Lever | Result (ceiling evidence) |
|---|---|---|
| R2 | Positional `/Game/Maps/ThievesDenTest/ThievesDenTest_P` | Accepted on cmdline; settle 64,017, 8 Unset — **no travel** |
| R3d | `-ExecCmds=open/Game/Maps/ThievesDenTest/ThievesDenTest_P` | Same; settle 64,017 — **no travel**. (First R3 attempt was cross-lane contaminated by Lane E's concurrent Guildhall run — probed their pid, correctly refused to kill it; see §5.) |
| R4 | UE4SS v4.0.0 staged in copied install + `LaneBCoverage` auto-exec mod (+15 s delay, writes dump JSON) | **Lua never fired**: no `UE4SS.log`, no `ue4ss/` mods dir created, no dump JSON anywhere on disk; `numobj=64,018` (+1). Auto-exec path dead unattended — staging removed after. |
| R5 | Rendered (no `-NullRHI`) + scripted xdotool clicks/Return at settle | Window named `Default IME` only; all 4 screenshots near-black (mean ≈423–426/65535, ~7 KB PNGs); clicks produced **no state change** (still 8 Unset, settle 64,110→63,852). Input synthesis on this surface is blind. |

**Reach ceiling: boot/menu idle.** No run produced: a loaded `UWorld`
actor set beyond CDOs, any `run≠4` row, any `changes>0`, any hearing
event, any `TAT.log` (checked prefix `Saved/Logs/` + ref-build; `-log`
accepted, log written nowhere — same gap Lane B recorded). STP/tick body:
not reached in any run.

## 3. Live-vs-static delta (vs Lane A fresh exports, `/tmp/opencode/laneA_fresh`)

Lane A's `docs/loop/cycle_3/hunt/laneA_static_census.md` did not exist at
hunt start (dir empty); delta is against its on-disk TatDump exports
(7 assets, incl. `DT_HearingStimProperties` 54 rows, `ST_Guard` 37
exports, turret BP 123 exports).

### (a) Live-only values static cannot see — 3 classes

1. **Runtime class registry cardinality**: 6,914 distinct classes /
   6,279 UClass ptrs resident with exact allocation addresses — static
   exports name classes per-asset; the live registry is the superset that
   proves which classes the shipping exe actually registers at boot.
2. **Boot-state execution fields**: all 8 StateTree components at
   `run=4 (Unset)`, `frames=0`, `changes=0` across 1,384 poll rows —
   proves the shipping boot state spawns **zero ticking** trees (no
   guard/civilian AI is live before travel). Static BPs imply components
   exist per-blueprint; live proves none are instantiated outside CDOs.
3. **Turret/hearing/sight CDO field reads**: live turret instance at
   `swivel/fire_rate` slots + hearing `queue_num=0` continuously; the
   static CDO carries `_fireRate=1.0`, `_swivelAngle=90.0` while the live
   read at the st_dumper offsets yields the Lane-B/quoted defaults
   (`fire_rate=0.5`, `swivel=30.0` per prior lane) — **offset/slot
   mismatch between CDO-authored values and the live instance slots**
   (see (c)2).

### (b) Static assets NOT resident live at ceiling — need deeper state

| Static asset (Lane A export) | Live status at ceiling |
|---|---|
| `DT_HearingStimProperties` (54 rows) | Class resident (DataTable machinery), **rows not verified resident** — namer failed; row-level live read needs the UE4SS path (dead, §2) or a fixed FNamePool (B-FN) |
| `ST_Guard` (1 StateTree + 36 task/condition exports) | Only Unset CDO components; tree **body never instantiated** — no frames/changes rows exist to diff against |
| `ST_Civilian` | No export; likewise absent live |
| `BP_Guard_Base` (50 exports), `BP_Player_Base` (150) | CDO classes registered; **zero pawn/guard instances** live (components found are the 5 slot classes only) |
| `BP_SecurityTurret` (123 exports) | 1 CDO instance only; no placed turret actors |

### (c) Static-vs-live contradictions — 2

1. **Object-count "variance" was sampling**, not nondeterminism: 63,775 /
   64,017 / 64,018 / 64,110 all describe one settle curve (§1). Any prior
   claim of run-to-run registry nondeterminism is falsified by the
   plateau reads.
2. **Turret defaults disagree by slot**: static CDO `_fireRate=1.0` /
   `_swivelAngle=90.0` vs live slot reads `0.5` / `30.0`. Either the
   st_dumper land offsets read a different field than the CDO-authored
   `_fireRate`/`_swivelAngle`, or instance defaults differ from CDO
   values. Unresolved — needs a travelled turret instance to arbitrate.

## 4. Cleanup proof (every run)

Method: group kill (`kill -TERM/-KILL -- -<pgid>` on the setsid launcher
group) → `WINEPREFIX=<laneb-prefix>/pfx wineserver -k` → confirm-loop
(6×, 2 s apart) matching `pgrep -f TAT-Win64-Shipping.exe` scoped by
`/proc/<pid>/maps` containing **our** exe path → `pgrep -af` dump.

```
R1: leftover_game_procs: 0
R2: leftover_game_procs: 0
R3d: leftover_game_procs: 0
R4: leftover_game_procs: 0
R5: leftover_game_procs: 0
```

Owner state: exe sha256 + appmanifest identity fields
(`buildid/StateFlags/TargetBuildID/SizeOnDisk`) + original-prefix
`system.reg`/`user.reg` mtimes **unchanged every run**; only Steam's own
`LastPlayed` drift observed (known-benign per Lane C). The real Steam
install was never launched against; all writes landed in the copied
prefix / copied install. UE4SS staging (`dwmapi.dll`, `ue4ss/`) was
**removed from the copied install** after R4 and verified absent.

Post-run `pgrep -af "TAT-Win64-Shipping.exe"` (final check): empty.

## 5. Coordination incidents (recorded, not hidden)

- **R1 preflight wait-poll actually fired**: waited 180 s for another
  lane's prefix to clear before launching (≤600 s poll, never killed).
- **R3 cross-lane contamination**: Lane E (`tat2-lanee-prefix`,
  positional `Guildhall_P`) launched concurrently; my runner probed
  their pid, and cleanup **refused** to kill it (survivor report named
  their tree). Preflight patterns were then generalized from
  `laneA|lanec` to **any** `tat2-lane*` prefix + any foreign-prefix
  ref-build exe. Lane E exited on its own (~270 s); never disturbed.
- **R3b/R3c discovery bugs** (mine, fixed): wrapper-pid grab → fail-closed
  on all 15 settle tries (dumper correctly refused a non-game pid);
  then over-tightened discovery → launch aborted at 90 s, cleanup still
  zero. Shipped discovery: maps-contains-exe + skip `steam.exe` cmdline[0]
  + non-zombie. Two dead runs cost ~10 min total; both left zero procs.

## 6. Blockers (verbatim where it matters)

- **B-TRAVEL**: every unattended travel lever dead. Cmdline evidence of
  acceptance without effect, e.g. R2:
  `…TAT-Win64-Shipping.exe -NullRHI -RenderOffScreen -nosound -log /Game/Maps/ThievesDenTest/ThievesDenTest_P`
  → settle still `numobj=64017 components=8`, all `run=4`. The shipping
  build's menu/login gate consumes boot before any map arg is honored.
- **B-UE4SS**: auto-exec still dead unattended. R4 staged the exact
  package that worked interactively (`UE4SS.log` from 2026-11-15 shows
  mods loading + TATAutoDump completing in ~30 s interactive); headless
  run produced **no** `UE4SS.log` at all (`ls: cannot access
  '…/ue4ss/UE4SS.log': No such file or directory`) and no dump JSON.
  Lane B's "interactive-only stall" record is thus refined: unattended,
  UE4SS does not even initialize its log.
- **B-FN**: FNamePool discovery failed all 5 runs
  (`FNamePool: NOT FOUND (names unavailable)`). Two-stage scan over
  exe rw segments never validated the known names
  (`StateTreeComponent` / `Class`); likely the blocks-array indirection
  differs (pool object vs raw array, or `FName` index at a different
  object offset than +0x18 in this build). Until fixed, live class
  identity is pointer-level; CDO/DataTable/World name census stays
  unverified live (counts quoted are from the unnamed census).
- **B-LOG**: no `TAT.log` written by any run (`-log` accepted; prefix
  `Saved/Logs/` empty). All run evidence is `/proc` + dumper + screenshots.

## 7. Repeatable commands

```bash
# Baseline (R1): plateau-settle + census + poll + screenshots + cleanup proof
LABEL=R1 SECONDS=240 GAME_ARGS="-NullRHI -RenderOffScreen -nosound -log" \
  bash tools/re/offline_dump/laneB/coverage_run.sh

# Travel levers (R2/R3d): append positional map / -ExecCmds=open … (same ceiling)
# UE4SS probe (R4): stage tools/ue4ss/cache/pkg into ~/tat2-ref-build Binaries,
#   install LaneBCoverage.lua mod, run baseline, remove staging after.
# Rendered input (R5): GAME_ARGS="-RenderOffScreen -nosound -log" INPUT_MODE=clicks
```

Preconditions enforced by the script: Steam client running (else exit 3,
no login improvised); other-lane wait-poll ≤600 s (else exit 4); own
leftovers scoped-cleaned first; `SECONDS ≤ 300` hard cap. Evidence lands
in `/tmp/opencode/tat2-laneb-out/cycle3/<LABEL>/` (gitignored); scripts in
`tools/re/offline_dump/laneB/`.

*No `game/` edits, no Godot runs, no commits. Owner's Steam install untouched.*
