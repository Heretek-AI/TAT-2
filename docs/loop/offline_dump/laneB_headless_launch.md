# Lane B — Headless unattended launch of shipped Thick As Thieves (app 3341000)

**Verdict: WORKS (launch + dump at boot/menu state).** The shipped game
auto-launches under Proton+Xvfb with zero human input, stays up the full
time-box, is fully readable by the offline dumper, and self-terminates via
`timeout` with zero leftovers. Caveats: (a) needs the Steam client already
running/logged-in (it was); (b) at the unattended boot state the dump holds
CDO/template objects, not ticking gameplay actors — no map travel achieved
without input; (c) UE4SS Lua auto-exec remains unverified unattended (see §4).

- Date: 2026-12-10 ~14:13–14:22 -05:00
- Host: Proton Experimental `experimental-11.0-20261203b-x86_64`
  (`1796320464`),prefix `11.0-100`; game buildid `25076818`
- Script: `tools/re/offline_dump/laneB/launch_headless.sh`
- Evidence (local, gitignored): `/tmp/opencode/tat2-laneb-out/`

## 1. How the game is normally launched (verified live)

| Item | Value |
|---|---|
| Install | `~/.steam/steam/steamapps/common/Thick As Thieves/` (appmanifest_3341000.acf: buildid 25076818, SizeOnDisk 3806904534) |
| Exe | `TAT/Binaries/Win64/TAT-Win64-Shipping.exe` (156.6 MB) |
| Normal launch | Steam Play → Proton (Experimental) with compatdata `~/.steam/steam/steamapps/compatdata/3341000` (591 MB) |
| Proven direct path | **A path** (copied install + copied prefix + direct `proton run`, Steam online but Play never pressed) — proven 2026-11-27, `docs/reports/handoff-archive-20261127.md` §0: reached startscreen; copy wrote its prefix, original did not. Recipe: `docs/reports/p0b-live-capture.md` Step 6A. Copies already on disk: `~/tat2-ref-build` (3.6 GB, incl. `steam_appid.txt=3341000`) |

Inventory notes: `compatibilitytools.d/` holds Proton-GE/UMU/cachyos builds,
but the prefix used Proton Experimental (`config_info` first line). No extra
launch args are configured for 3341000. No `steam_api*.dll` / `steam_appid.txt`
ships in the install — the A path supplies `steam_appid.txt` and works with
the client running. UE4SS is **not** installed in either tree (verified:
no `dwmapi.dll`/`ue4ss/` in live install or copy).

## 2. Unattended arg surface (tested)

Command line used (all runs): `-NullRHI -RenderOffScreen -nosound`.
`-NullRHI` + `-RenderOffScreen` are accepted: the exe boots with no GPU
present (Xvfb only), reaches the engine/menu state, and ticks at ~1200–1300%
CPU across threads. No `-ExecCmds`, console auto-exec file, or `open <map>`
travel was attempted in this lane (no known default-map string in-tree;
travel would also need an automation hook — see §5). Self-termination is via
`timeout -k 10s <N>s` (exit 124 = stayed up full window) — no game-side quit
needed. `xvfb-run -a -s "-screen 0 1280x720x24 -nolisten tcp -ac"` provides
DISPLAY without touching the user session.

## 3. Attempt log (verbatim key lines)

Run 1 (150 s, truncated by harness SIGTERM at ~75 s — process tree
orphaned but timeout-killed cleanly; partial evidence only):

```
steam_client: RUNNING (pid check ok)
probe written: /tmp/opencode/tat2-laneb-out/laneb_probe_20261210T141356.log
ntsync: up and running.
```

Run 2 (180 s, full window, detached prober; game pid 669613):

```
date:      2026-12-10T14:18:35-05:00
seconds:   180
exit_code: 124  (124 = timeout kill = process stayed up the full window)
leftover_game_procs: 0
original_prefix: UNCHANGED
```

Live process proof (pid 669613, elapsed 01:47, still ticking after the
dump probe):

```
669613    2124       01:47 1300 R<sl Z:\home\john\tat2-ref-build\TAT\Binaries\Win64\TAT-Win64-Shipping.exe -NullRHI -RenderOffScreen -nosound
140000000-140001000 r--p 00000000 00:25 148455498 <ref-build>/TAT/Binaries/Win64/TAT-Win64-Shipping.exe
```

Offline dumper against the unattended process (`tools/re/st_dumper.py`,
process_vm_readv — no ptrace, no injection):

```
GUObjectArray base=0x1494a2da0 {'objects': 257409280, 'maxobj': 2162688, 'numobj': 64017, 'maxchunks': 33, 'numchunks': 1}
class ptrs: { 0x7fffde1c3600=StateTreeComponent, 0x7fffde1c3400=StateTreeAIComponent, 0x7fffde1e9600=TATSecurityTurret, 0x7fffde1e8200=TATAISense_Sight, 0x7fffde1e8000=TATAISense_Hearing }
objects=63775 item_size=0x18
StateTreeComponents found: 8
  StateTreeComponent @0x7fffde9a2040 state={'frames': 0, 'lasttick': 1, 'run': 4, 'reqstop': 4, 'phase': 0, 'changes': 0, 'via': 'direct'}
  StateTreeAIComponent @0x7fffde9a21b8 state={'frames': 0, 'lasttick': 1, 'run': 4, 'reqstop': 4, 'phase': 0, 'changes': 0, 'via': 'direct'}
  TATAISense_Hearing @0x7fffde9ba658 state=None
  TATAISense_Sight @0x7fffde9ba738 state=None
  TATSecurityTurret @0x7fffde9c0810 state=None
```

Isolation proof: original prefix mtimes identical before/after
(`system.reg 2026-12-10 02:02:13.861326803 -0500`,
`user.reg 2026-12-10 01:39:43.157919876 -0500`) → `original_prefix: UNCHANGED`.
Zero leftovers confirmed by empty `pgrep -f TAT-Win64-Shipping` after run 2.

Corroboration from sibling lanes the same afternoon (same args, same
mechanism): Lane C reached the same settled GUObjectArray and a 56-record
`st_dumper` poll (`objects=34744`, numobj 6491→34744 as classes registered),
plus a clean GDB descriptor walk (hearing constants `0x322bcc77`/`0x7fffffff`
live-read) with `gdb exit=0 (game still alive: yes)`. Lane A ran the same
args against the live install with a copied prefix. All three lanes
converge: unattended boot to a readable process works.

## 4. UE4SS claim — verified against the record, not re-tested live

The "UE4SS stalls under Proton" claim is recorded at
`docs/re_validation/_fresh_runtime_tracing.md` (and
`docs/re_validation/INDEX.md:111`): with `WINEDLLOVERRIDES=dwmapi=n,b` +
compatdata prefix, UE4SS v4.0.0 loaded (console created, FName constructor
verified @`0x141128720`, engine 5.5) then stalled forever at
`Waiting for object construction... / Still waiting for object construction,
6489 objects constructed so far` — log frozen at 4028 bytes (`06:07:39`)
across ~25 min of live interactive play (menu→Den→mission→death), Lua mods
never started. That record is an *interactive* session; the unattended path
was not tested there. Verdict for this lane: **UE4SS auto-exec Lua dump is
not proven unattended** (and installing it modifies the game tree, which
this lane's charter forbids) — the proven unattended dump path is the
external `process_vm_readv` dumper + GDB read-only walks, which need no
injection and no input.

## 5. How far unattended, and what a dump there contains

- **Reached:** exe boot → engine init → menu/boot state (no splash
  interaction needed; process at 1200%+ CPU, GUObjectArray settled at
  63,775–64,017 objects after class registration). **Not reached:** map
  travel into Den/mission — that needs either a console `open` exec hook,
  input synthesis, or UE4SS — none attempted here.
- **Dump contents at this state:** full GUObjectArray (63k+ live objects:
  classes, CDOs, packages), the 5 class registration slots' live pointers,
  hearing constants, and 8 StateTree-class component instances in pristine
  state (`run=4`, `frames=0`, `reqstop=4`, `phase=0`, taser/turret/sense
  defaults: turret `swivel=30.0`, `fire_rate=0.5`, hearing queue empty). This
  is the *template/CDO* layer — sufficient for class-layout, descriptor,
  constant, and default-value questions; **not** sufficient for ticking
  behaviour/state-machine questions (those need a travelled world, i.e. a
  future lane's console-exec/input-synthesis work).
- **Log gap:** no `TAT.log` was written by any unattended run (checked both
  the copy tree and the prefix Saved tree; only `Engine.ini`,
  `GameUserSettings.ini`, saves, pipeline cache, and stale crash dirs from
  prior interactive sessions exist). Live-state evidence therefore comes
  from `/proc` + the dumper, not the engine log — a `-log`/`-stdout`
  flag test is the obvious follow-up if log capture is wanted.

## 6. Exact repeatable unattended command line

```bash
# Prereqs (one-time): copied install + copied prefix; Steam client running.
mkdir -p /tmp/opencode/tat2-laneb-prefix
cp -a ~/.steam/steam/steamapps/compatdata/3341000/. /tmp/opencode/tat2-laneb-prefix/

tools/re/offline_dump/laneB/launch_headless.sh --seconds 180 --probe
# expands to:
# xvfb-run -a -s "-screen 0 1280x720x24 -nolisten tcp -ac" \
#   timeout -k 10s 180s env \
#   STEAM_COMPAT_CLIENT_INSTALL_PATH=$HOME/.steam/steam \
#   STEAM_COMPAT_DATA_PATH=/tmp/opencode/tat2-laneb-prefix \
#   STEAM_COMPAT_INSTALL_PATH=$HOME/tat2-ref-build \
#   SteamAppId=3341000 SteamGameId=3341000 \
#   "$HOME/.steam/steam/steamapps/common/Proton - Experimental/proton" run \
#   $HOME/tat2-ref-build/TAT/Binaries/Win64/TAT-Win64-Shipping.exe \
#   -NullRHI -RenderOffScreen -nosound
# then: python3 tools/re/st_dumper.py <game_pid> --enumerate-only   (while alive)
# cleanup: timeout kills the tree; script pkills leftovers, verifies pgrep=0
#          and original-prefix mtimes unchanged.
```

Hard blocker if Steam is not running: the A path needs online SteamAPI auth
(Offline Mode gives `LOGIN FAILED!`); the script records it and exits 3 —
no login is improvised. Steam *was* running for both runs above.

## 7. Script notes / known rough edges

- Prober finds the real exe pid via `/proc/<pid>/maps` containing the copy
  path (the Proton python wrapper also matches the exe name) — a first-pass
  prober that grabbed the wrapper printed `(skip: no pid or no dumper)`;
  fixed in the shipped script with the maps check + 25 s settle wait.
- Run detached (`nohup ... &`) when invoking from a harness that SIGTERMs
  foreground pipes; the launcher's own `timeout` handles termination.
- Prefix copy is reused across runs (idempotent); delete
  `/tmp/opencode/tat2-laneb-prefix` for a pristine prefix.
- The script refuses to run against the live Steam install
  (`REF_BUILD` guard) and never writes outside `$REF_PREFIX`/`$OUTDIR`.
