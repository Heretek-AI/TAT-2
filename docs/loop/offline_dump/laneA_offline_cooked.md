# Lane A — Offline Cooked Dump (HEAD 2026-12-10)

## Verdicts per source

| Source | Verdict | Proof |
|---|---|---|
| **TatDump** (`tools/re/tat_dump`, prebuilt `bin/Debug/net10.0/TatDump`, CUE4Parse 1.2.2.202611 NuGet) | **WORKS** | Fresh headless run vs current Steam paks, exit 0, 7/7 assets (below) |
| **tat-extract** (`tools/tat-extract`, same CUE4Parse pin, Oodle SHA-pinned) | **WORKS** (baseline `extracted/json`, 12,545 JSON / 708 MB, manifest 2026-11-24) | `DT_HearingStimProperties` + `ST_Guard` fresh exports **byte-identical** to baseline → no game-content drift since Nov extract despite pak mtime 2026-09-16 |
| **retoc** | **BLOCKED — absent** | `find /home/john -maxdepth 4 -iname "retoc*"` = 0 hits. Not needed: CUE4Parse mounts `.utoc/.ucas` directly (`mounted 22005 files`) |
| `/tmp/tat2_re_tools/` (CUE4Parse/retoc/TatDump scratch) | **BLOCKED — gone** | `ls: cannot access '/tmp/tat2_re_tools/': No such file or directory`. Superseded by in-tree `tools/re/` + `tools/tat-extract/` (README provenance) |
| **UE4SS usmap + CXXHeaderDump** (`tools/ue4ss/output/`, 2.5 MB usmap, 1050 .hpp, log 2026-11-15 "[Lua] [TATAutoDump] done") | **WORKS as static input** | usmap feeds TatDump offline; headers give native class layouts (e.g. `TAT.hpp` FTATHearingEventStimSettings) without any live process |
| `st_dumper.py` | **BLOCKED by design** (needs live PID, Proton) | Docstring: polls GUObjectArray via process_vm_readv. Excluded per directive; not attempted |
| Ghidra scripts (`tools/re/ghidra_scripts/*.java`) | Not attempted (directive: NO Ghidra) | Exist, shared-project batch pattern documented in `tools/re/README.md` |

Steam build freshness: `pakchunk0-Windows.ucas` 2.78 GB + `.pak` (md5 `c1d3fc496172122024ee2f255690169a`), mtime 2026-09-16; `TAT-Win64-Shipping.exe` 156.6 MB. `global.utoc/ucas` 2026-08-19.

## Fresh experiment (verbatim)

```bash
timeout 240 tools/re/tat_dump/bin/Debug/net10.0/TatDump \
  "$HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Content/Paks" \
  tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap \
  /tmp/opencode/laneA_fresh \
  TAT/Content/AI/Data/DT_HearingStimProperties TAT/Content/AI/StateTrees/ST_Guard \
  TAT/Content/Character/Player/BP_Player_Base TAT/Content/Character/Guards/BP_Guard_Base
# → mounted 22005 files
#   OK DT_HearingStimProperties exports=1 jsonBytes=33027
#   OK ST_Guard exports=37 jsonBytes=1066377
#   OK BP_Player_Base exports=150 jsonBytes=1536778
#   OK BP_Guard_Base exports=50 jsonBytes=277461   EXIT:0
# Second batch: BP_SecurityTurret (123 exp, 757732 B), BP_MagicAlarm (72 exp, 542344 B),
#   ST_Subtree_Combat (21 exp, 467822 B) — all OK, EXIT:0. No game launched, no Godot.
```

Verification: `cmp` → DT + ST_Guard **BYTE-IDENTICAL** to `extracted/json/` baseline.
BP_Player_Base fresh = 1,536,778 B vs baseline 365,818 B — difference is ScriptBytecode
(TatDump sets `ReadScriptData=true`; baseline extract lacked `--read-script-data`):
`BP_Player_Base.bytecode.txt` = 6,736 EX_ lines, `BP_Guard_Base` = 1,178 EX_ lines.

Output head (turret bytecode):
```
EXPORT UBlueprintGeneratedClass BP_SecurityTurret_C class=BlueprintGeneratedClass
  CHILD UFunction GetInhibitorPlacementInfo
    ScriptBytecode: 10 expressions
      EX_Context [EX_Context] .ObjectExpression: EX_InstanceVariable …
```
CDO defaults present: `Default__BP_SecurityTurret_C` 53 properties (events, `bToggleLight=True`).

## What is recoverable offline (no runtime)
- **JSON tables** — DataTables/CurveTables/DataAssets fully: `DT_*` rows (e.g. HearingStim 54 rows w/ MaxRange/QueryBitmask/Behaviors), GE magnitudes, DA configs.
- **StateTree assets** — full `States[]` trees offline (ST_Guard 1.07 MB: 126 states incl. transitions/tasks/conditions; 19 ST assets in baseline, 4.3 MB total).
- **BP node graphs** — Kismet ScriptBytecode expression trees (`.bytecode.txt`, EX_* with const values) for every UFunction — readable control/data flow, call targets by name.
- **CDO defaults** — `Default__<BP>_C` property bags (timers, flags, event refs) in every BP JSON.
- **Native layouts** — CXXHeaderDump hpp (1050 files) + usmap: struct fields/offsets/enums without injection.
- **Levels/meshes/anims/audio/nav** — via tat-extract (baseline already extracted; reproducible).

## Coverage gaps ONLY runtime can fill
- Native C++ logic with no BP graph: hearing loudness decay, `UTATAISense` listener masks, GE DurationPolicy application, power-source auto-reset arming (06-134/135, 06-51, 06-62) — bytecode shows call sites, not native bodies.
- Live StateTree execution (st_dumper): active state/phase/tick status over time — execution semantics, not authored structure.
- Wwise runtime mixing, physics outcomes, navmesh pathing behaviour under load.
- Anything in-memory only (spawned instances, per-level placed-actor overrides beyond serialized level JSON).

## Unattended one-command pipeline (viable now)
```bash
tools/re/offline_dump/laneA/batch_export.sh /tmp/opencode/laneA_fresh   # 8 STILL_UNVERIFIED assets, <60s
# Full corpus: tools/tat-extract/bin/Release/net10.0/tat-extract json --game <steam> --usmap <usmap> --read-script-data
```
Prototype script committed at `tools/re/offline_dump/laneA/batch_export.sh` (chmod +x on use). Caveat: prebuilt TatDump binary is gitignored build output — rebuild needs .NET SDK 10 (`/usr/lib64/dotnet`, 10.0.115 present; brew dotnet 8.0.134 fails tfm net10.0) + NuGet restore of CUE4Parse 1.2.2.202611.

## Track 2 — Launched snapshot (appended 2026-12-10, restart order)

Verdict: **PARTIAL / launch reached Wine, never produced a UE log.** Two unattended
runs, both scripted (Proton Experimental, own prefix `/tmp/opencode/tat2-laneA-prefix`,
`-NullRHI -RenderOffScreen -nosound`, Steam client already running, no install mods
— prefix stayed in /tmp; Steam `TAT/Saved/Logs/` was never created):

- **Run 1** (`TAT_20261210T141413.log`, 1.9K, `xvfb-run` wrapper): prefix created
  ("Upgrading prefix from None to 11.0-100", "ntsync: up and running") then died on
  `XIO: fatal IO error 110 (Connection timed out) on X server ":100"` repeated 9×;
  wrapper `proton-exit:124` at the 180 s timeout. **Phase reached: Wine/Proton init
  only — no menu, no ticking, no `TAT.log` anywhere under the prefix.**
- **Run 2** (`TAT_20261210T141732.log`, 24 B, direct `DISPLAY=:0`): log contains only
  `ntsync: up and running.` — Proton started, game exe never got far enough to write
  a UE log within budget; process tree was left alive (see cleanup incident below).
  Post-hoc probe `find $PFX -name "*.log"` = empty; `TAT/Saved/Logs/` in the Steam
  install does not exist → **no dump evidence, no map travel, nothing interactive
  was ever reached.** The `-RenderOffScreen`/`-NullRHI` args alone did not get UE
  past early init unattended on this host in ≤300 s.

Repeatable command (hardened, see below): `tools/re/offline_dump/laneA/launch_snapshot.sh 180`

### Cleanup incident + root cause
An earlier run's survivor **pid 661322** (`timeout -k 10s 180s … proton run …/TAT-Win64-Shipping.exe`,
prefix `tat2-laneA-prefix`) outlived its `timeout` wrapper and was found+killed by
Depth-0, which confirmed zero game/wine processes remain (re-verified here:
`pgrep -a -f "TAT-Win64-Shipping|wineserver|proton run"` = clean). Root cause: the old
script killed by cmdline pattern (`pkill -f tat2-laneA-prefix`) and confirmed by
name-grep once. That misses the real tree because (a) `timeout` killing the Proton
python wrapper does **not** propagate to the Wine-spawned game exe — Wine reparents
`TAT-Win64-Shipping.exe` (GameThread comm) under init/wineserver, so it is no longer
in the launcher's process group and survives; (b) the game exe's cmdline carries the
exe path, not the prefix string, so the prefix-pattern pkill never matched it;
(c) a single name-grep check raced the still-dying tree and reported clean falsely
(`CONFIRMED: no LaneA TAT-Win64-Shipping remains` emitted while 661322 was alive).

### Hardening applied to `launch_snapshot.sh`
- **Process-group kill:** launch under `setsid` in its own session/group; cleanup
  sends `TERM` then `KILL` to `-PGID` (whole tree, incl. reparented children that
  stayed in-group).
- **wineserver -k scoped to our prefix only** (`WINEPREFIX=$PFX/pfx wineserver -k`),
  never a host-global kill — safe on the shared host.
- **pgrep-confirm loop:** up to 10×2 s checks of exe-name + `proton run` + prefix
  cmdline; only prints CONFIRMED on an actually-empty scan, else FAIL + survivor list.
- **Pre-flight shared-host refusal:** exits 4 if any other lane's `tat2-*-prefix`
  `TAT-Win64-Shipping` is active (override only via `ALLOW_SHARED_HOST=1`), and
  refuses to launch if own-prefix survivors exist; exits 3 if the Steam client is
  not already running (no interactive login ever attempted).
- Dropped the `xvfb-run` wrapper (run-1 XIO failure mode); uses host `DISPLAY=:0`.
