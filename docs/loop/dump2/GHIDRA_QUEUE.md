# dump2 — Ghidra queue (blocked on project restoration)

Status: **BLOCKED-BY-TOOLING**. The dump2 objective permits Ghidra **only if
`DoorProject.gpr` exists** (max 2 read-only queries, batch decompiles). It does
not exist on this host, and creating a project is a ~1 h full analysis — outside
the query budget and outside this lane's authorization. Nothing below was run;
no decompilation is claimed.

Verified absence (this session):
```
$ find /tmp "$HOME" /var/tmp -maxdepth 6 -iname 'DoorProject*'   → (no output)
$ ls -d /tmp/tat2_re_tools                                       → absent
$ ~/.local/ghidra/support/analyzeHeadless                        → present (OpenJDK 27)
```

## One-time restore (owner decision)

```bash
mkdir -p /tmp/tat2_re_tools/ghidra_door/project /tmp/tat2_re_tools/ghidra_door/logs
GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless \
  /tmp/tat2_re_tools/ghidra_door/project DoorProject \
  -import "$HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe" \
  -scriptPath tools/re/ghidra_scripts \
  -postScript DoorRefs.java -max-cpu 32 \
  -log /tmp/tat2_re_tools/ghidra_door/logs/ghidra_headless.log
```

Precedent: ~3,619 s (laneD §3). ImageBase `0x140000000`, exe 156.6 MB.

## Query 1 — travel + FName ABIs (batch decompile)

Anchors already proven by objdump this session:

| Anchor | What it is |
|---|---|
| `0x14501d6b0` | `UTATTravelMgr::ServerInitiateTravelToWorld` UFunction `Func` (VM exec stub — **not** the native body) |
| `0x1411372c0` | FName pool init guard + `lea 0x1493bf640` + `call 0x141137a60`; packs the FName index into `(%rdi)` — ctor wrapper candidate |
| `0x141137a60` | FNamePool **Store internals** (hashes, bucket walk, `FNameEntry` compares, calls `0x140fdbd60`/`0x140fdbf00`) |
| `0x141137ca0` | `FName::ToString` (UE4SS log) |

Goal: derive (a) the native body of `ServerInitiateTravelToWorld` (why a valid
`TSoftObjectPtr<UWorld>` parms no-ops) and (b) the `FName::FName(const TCHAR*)`
ABI so names can be constructed without `Conv_StringToName` (which crashed with
by-value FString parms, D2E85).

```bash
GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless \
  /tmp/tat2_re_tools/ghidra_door/project DoorProject \
  -process TAT-Win64-Shipping.exe -noanalysis -readOnly \
  -Dtat.re.logs=/tmp/tat2_re_tools/ghidra_door/logs \
  -scriptPath tools/re/ghidra_scripts -postScript DecompileAddrs.java \
  0x14501d6b0 0x1411372c0 0x141137a60 0x141137ca0
```

## Query 2 — confirm the travel early-out

Use the native address found in Query 1 (the callee of the exec stub, or the
registration-stub target for the `ServerInitiateTravelToWorld` FName) plus the
`ServerInitiateTravel` body, and decompile:

```bash
GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless \
  /tmp/tat2_re_tools/ghidra_door/project DoorProject \
  -process TAT-Win64-Shipping.exe -noanalysis -readOnly \
  -Dtat.re.logs=/tmp/tat2_re_tools/ghidra_door/logs \
  -scriptPath tools/re/ghidra_scripts -postScript DecompileAddrs.java \
  <native_travel_world> <native_travel> <fname_ctor>
```

## What each answer unlocks

- **Travel early-out** (e.g. authority check, loading-screen widget, match-settings
  requirement): decide whether `ServerInitiateTravelToWorld` can be driven
  offline or whether `Mission.Tutorial.Single` must be started another way
  (contract/mission manager) → FTUE_P entry, then the plateau-gated `st_dumper`
  snapshot + `fname_resolver` census + ST series.
- **FName ctor ABI**: construct `/Game/Maps/FTUE/FTUE_P` + `FTUE_P` FNames
  directly (no FFrame, no by-value FString) → rebuild the 49-byte
  `TSoftObjectPtr<UWorld>` parms → travel call.

## What NOT to redo

- Do not re-run the travel calls without new information: `ServerInitiateTravel`
  (25 B), `PlayerController::ClientTravel` (36 B), and
  `ServerInitiateTravelToWorld` (49 B) with a **real** soft path copied from
  `BP_MapNode+0x460` all executed and left the world unchanged
  (D2E76–D2E88).
- Do not call `Conv_StringToName` with hand-built by-value FString parms: it
  signalled the process (D2E85).
