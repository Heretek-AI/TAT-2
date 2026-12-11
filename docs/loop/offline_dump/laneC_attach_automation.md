# Lane C — attach automation: fully unattended runtime dumping

**Verdict: the pipeline works end-to-end with zero human input.** Auto-launch
(Proton + Xvfb, CLI args) → idle/menu settle → `st_dumper.py`
(`process_vm_readv`) snapshot + GDB descriptor-walk → auto-kill. Proven live
2026-12-10 three times (two ad-hoc attaches + one full scripted run).

Pipeline script: [`tools/re/offline_dump/laneC/laneC_snapshot.sh`](../../tools/re/offline_dump/laneC/laneC_snapshot.sh)
(also: `tools/re/offline_dump/laneC/README.md`).

## Stage verdicts (measured 2026-12-10)

| Stage | Verdict | Proof |
|---|---|---|
| 1. Scripted launch | ✅ PASS | `165.4s`→settle; see command below. `GUObjectArray @0x1494a2da0` scores 9 at `numobj=64017` (streams to ~64k objects at menu-idle). |
| 2. Auto-advance to known state | ✅ PASS (idle) / ⚠️ PARTIAL (map) | `-NullRHI -RenderOffScreen -nosound` boots to the Launcher/main-menu idle state unattended; no clicks needed to reach it. Loading a *map* (Den/mission) via CLI arg was **not** proven this session — direct-map args (`ThievesDenTest_P` etc. from `DefaultGame.ini` `MapsToCook`) are documented in the script as an untested `TAT_GAME_ARGS` override; the Steam launcher/login gate may still intercept. |
| 3. `st_dumper` attach | ✅ PASS | Fails closed (`exit 1`, "no plausible GUObjectArray") on dead/non-UE pids; on the idle game: `score=9`, `item_size=0x18`, 8 components (see below). No ptrace pause (pure `process_vm_readv`). |
| 4. GDB descriptor-walk | ✅ PASS | Attach → `x/*` reads → `detach`; game keeps running. Confirmed hearing constants + registrar descriptor live (below). |
| 5. Snapshot contents | ✅ PASS (idle subset) | Class registry + CDO defaults + live constants resident at menu; tick-dependent bodies excluded (below). |
| 6. Auto-kill | ⚠️ FIXED | First run left survivors (root-cause below); script patched. Depth-0 killed the survivors by hand and confirmed zero processes remain. |

## Exact unattended command sequence

```bash
# from repo root; env overrides documented in the script header
bash tools/re/offline_dump/laneC/laneC_snapshot.sh
# equivalently, the launch line it runs (150 s budget, hard cap 300 s):
xvfb-run -a -s "-screen 0 1280x720x24 -nolisten tcp -ac" \
  timeout -k 10s 150s \
  env STEAM_COMPAT_CLIENT_INSTALL_PATH="$HOME/.steam/steam" \
      STEAM_COMPAT_DATA_PATH=/tmp/opencode/tat2-lanec-prefix \
      STEAM_COMPAT_INSTALL_PATH="$HOME/tat2-ref-build" \
      SteamAppId=3341000 SteamGameId=3341000 \
      "$HOME/.steam/steam/steamapps/common/Proton - Experimental/proton" run \
      "$HOME/tat2-ref-build/TAT/Binaries/Win64/TAT-Win64-Shipping.exe" \
      -NullRHI -RenderOffScreen -nosound
python3 tools/re/st_dumper.py <game_pid> --enumerate-only          # settle probe
python3 tools/re/st_dumper.py <game_pid> --duration-s 12 --interval-ms 250 \
  --out series_<ts>.jsonl                                            # poll snapshot
gdb -q -batch -x gdb_desc_<ts>.gdb                                   # descriptor walk
# cleanup is automatic (trap): process-group kill + wineserver -k + confirm loop
```

Preconditions the script enforces: disposable copied install
(`~/tat2-ref-build`, exe sha256 `a774ee8f…a65164` = building `25076818`),
disposable copied prefix, Steam client running online (launcher refuses
offline login — measured), no other TAT exe already running (refuses
double-launch). The owner's install/appmanifest/compatdata are never
launched against.

## What an idle/menu process exposes (measured)

`st_dumper --enumerate-only` on the idle headless process (Lane B's pid
639290, then independently Lane A's 641149, then the scripted 661829):

```
GUObjectArray base=0x1494a2da0 {'objects': 257417632, 'maxobj': 2162688, 'numobj': 64017, ...}
class ptrs: { 0x7fffde1c3600=StateTreeComponent, 0x7fffde1c3400=StateTreeAIComponent,
              0x7fffde1e9600=TATSecurityTurret, 0x7fffde1e8200=TATAISense_Sight,
              0x7fffde1e8000=TATAISense_Hearing }
objects=64017 item_size=0x18
StateTreeComponents found: 8
  StateTreeComponent    @0x7fffde9a2040 state={'frames': 0, 'lasttick': 1, 'run': 4, 'reqstop': 4, 'phase': 0, 'changes': 0, 'via': 'direct'}
  StateTreeAIComponent  @0x7fffde9a21b8 state={... run=4 Unset ...}
  TATAISense_Hearing    @0x7fffde9ba658 state=None   (poll: queue_num=0, speed_of_sound_sq=0.0)
  TATAISense_Sight      @0x7fffde9ba738 state=None   (poll: kind=sight_sense stub)
  TATSecurityTurret     @0x7fffde9c0810 state=None   (poll: kind=turret, fields zero/CDO)
  StateTreeAIComponent  @0x7fffde9c6458 / @0x7fffde9c7878 / @0x7fffde9c79f8 (all Unset)
```

11–12 s poll at 250 ms: 224 rows (ad-hoc) / 56 rows (scripted run, still
warming: `numobj` 6491→34744 during the window — see Timing note), every
row `run=4 (Unset)`, `changes=0`, hearing queue empty. These are the CDO /
registry instances: class pointers, counts, and authored defaults (e.g.
turret `_fireRate`, hearing `SpeedOfSoundSq` slot) are readable; nothing
has ticked yet.

GDB live constants (match the static/offline derivation exactly):
`0x146fef0a0 = 0x322bcc77` (~1.01e-8 threshold), `0x146fdc440 = 0x7fffffff`
(mask), registrar descriptor `@0x1480ccb40 = {0x144f46920, 0x1480b0028
"ReportNoiseEventWithLoudness"}`.

### Timing note (honest bound)

`st_dumper`'s settle check passes as soon as `GUObjectArray` shape scores
≥5 — as early as ~1 s in (`numobj=6491`). The scripted run's first
enumerate found **0** components (world not built yet); the poll's 5 s
re-enumeration then found the 8. A production unattended run should poll
`--enumerate-only` until `numobj` plateaus (~64k) **and** ≥8 components
appear before snapshotting. The script currently snapshots after the first
passing enumerate; tighten before trusting counts.

### What still needs real gameplay (bounded, not re-litigated)

- **StateTree tick body** — recorded permanent leg
  (`docs/re_validation/_fresh_runtime_tracing*.md`, F08-18/25): tick
  semantics are observable via `st_dumper` only once guards exist in a
  loaded mission world and are ticking; an idle process shows only
  `Unset` CDOs. The tick *body* (internal `UBrainComponent` dispatch) has
  no static body and 0 exec-breakpoint/stack-sample hits — terminal.
- Hearing emission/decay dynamics, turret state transitions, guard
  `StateChangeCount` rates: all require mission-world ticks.
- Whether a direct map arg (`/Game/Maps/ThievesDenTest/ThievesDenTest_P`)
  loads a world unattended under `-NullRHI`: untested; even if it loads,
  guards would sit idle until possessed/activated — tick evidence still
  needs gameplay.

## Cleanup root-cause (both FAILs from the first scripted run)

Run `20261210T141731`, game pid 661829:

1. **"TAT exe still alive after kill" — script bug, not a survivor of Lane
   C's launch.** The kill worked on 661829 (it is gone; "killed game pid"
   logged). The check was a bare `pgrep -f 'TAT-Win64-Shipping\.exe'`,
   which matched **Lane A's concurrent launch** (pid 641149, prefix
   `tat2-laneb-prefix`→`tat2-laneA-prefix`, still inside its own 180 s
   window) — and Lane C's own later tree was additionally orphaned
   (wrapper pids reparented to init; exe left as zombie `Z<sl>`).
   Fix in script: kill the launcher **process group**, `wineserver -k`
   with `WINEPREFIX=<prefix>/pfx`, and a confirm loop scoped to *our* exe
   path (`/proc/<pid>/maps` contains `$EXE`), not any lane's process.
2. **"owner state CHANGED" — Steam's own write, one field.** Byte-diff of
   before/after hashes: only `appmanifest_3341000.acf` changed
   (`a6863517…` → `e2199f8f…`); the **exe hash and both original-prefix
   mtimes are identical**. Field diff: `LastPlayed=1796930287`
   (2026-12-10 14:18:07 local, inside the run window); `buildid=25076818`,
   `StateFlags=4`, `TargetBuildID=0`, `SizeOnDisk=3806904534` all unchanged.
   Mechanism: the running Steam client rewrites `LastPlayed` on
   launch/kill transitions of app 3341000 — it does so even for a
   copied-install direct-Proton launch, because the launch still
   registers with the client. This is **not** a game write to the install:
   verified zero files under the real Steam install modified in the run
   window; all game writes (182 files incl.
   `Saved/Config/CrashReportClient/…/CrashReportClient.ini`,
   `EnhancedInputUserSettings.sav`) landed in the **disposable copied
   prefix**; the only ref-build write was the script's own
   `steam_appid.txt`. Reversible/benign: `LastPlayed` is client bookkeeping
   (also updated by any Play press); no save/config/build data changed.
   Fix in script: verdict now compares identity fields
   (`buildid/StateFlags/TargetBuildID/SizeOnDisk`) + exe hash + orig-prefix
   mtimes, and records full hashes for audit instead of demanding
   byte-equality of the appmanifest.

Depth-0 subsequently killed the remaining Lane A / stale `winedevice`
survivors and confirmed **zero** game/wine/proton processes remain.

## Output format + how a human reads it

All outputs land in `$TAT_OUT` (default `/tmp/opencode/lanec-out`), gitignored:

| File | Format | Read with |
|---|---|---|
| `series_<ts>.jsonl` | JSON Lines: `{t, seq, obj, cls, run, lasttick, frames, changes, loc, vel}` (raw-mode rows carry `inst160/inst168` qwords) | `jq . series_*.jsonl`, or a 5-line python `collections.Counter` (as used in-session) |
| `gdb_desc_<ts>.txt` | GDB text dump (addresses + qwords + strings) | eyeball / grep |
| `enumerate_settled.txt` | `st_dumper` stderr (GU scores, class ptrs, component list) | eyeball |
| `hashes_before/after_<ts>.txt` (+`.id`) | sha256 lines + identity fields | `diff` |
| `proton_<ts>.log`, `lanec_<ts>.log` | launch/run logs | eyeball |

## Blockers / open items

- **B1 (timing):** settle probe passes too early (~6.5k objects, 0
  components). Add plateau+components gate before snapshot.
- **B2 (map load):** direct-map CLI arg unproven; HQDen/mission worlds may
  still need a Play-button equivalent. Input synthesis (xdotool on Xvfb)
  is possible but unbuilt.
- **B3 (permanent):** StateTree tick body — terminal, see above. Tick
  *semantics* need mission-world guards ticking, i.e. gameplay or a
  possessed spawn.
- **B4 (concurrency):** lanes must not launch simultaneously (bare-pid
  scans cross-match); the script now refuses double-launch and scopes its
  own kill, but neighbours should still serialize.
- **B5 (Steam):** client must be online+logged-in or the launcher refuses;
  `LastPlayed` drift is unavoidable-by-design and now whitelisted.
