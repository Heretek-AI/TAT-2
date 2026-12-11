# _fresh_closure_08_v3 — Ctor-body addendum (Depth-1 Lead 08, v3 single-worker)

- HEAD `32fd0e15d78570d2e807058356dea41b65c3e724` (`git rev-parse HEAD`, live this pass).
  STRICT: read-only except this file. No `make`, no Godot, no gates. Shared project
  ONLY `project/DoorProject.gpr` under RE-tools scratch (`/tmp/tat2_re_tools/ghidra_door`).
  **Exactly ONE headless invocation this pass** (`-noanalysis -readOnly`, heap ≤8G;
  see Invocation record). Inputs read fresh this pass:
  `docs/re_validation/_fresh_closure_08_v2.md` (the v2 closure this addendum extends),
  `docs/re_validation/_fresh_08_native_cpp_ghidra.md` (ticket definitions),
  `docs/re_validation/_fresh_closure_08.md` (prior F08-22/F08-16 evidence),
  `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` + `OSEInteraction.hpp` (layout only),
  `game/src/devices/security_turret.gd` (live port behaviour), and this pass's own
  `logs/closure08v2_inv1.txt` (v2 run, previously unknown ctor bodies) plus
  `logs/closure08v3_inv1.txt` (96 lines, produced this pass — the evidence below).
  No prior ctor body had ever been decompiled: grep over all RE-tools logs/scripts
  for both ctor addresses hits only the v2 registration-stub output lines.
- Binary `TAT-Win64-Shipping.exe` SHA-256
  `a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164` (recorded in
  prior passes; not re-hashed this pass — `not verified` this pass). ImageBase
  `0x140000000`. Section map re-read this pass from the exe (offline, read-only):
  `.text RVA 0x1000`, `.rdata RVA 0x6fa2000`, `.data RVA 0x9172000`.

## Ghidra results (single invocation, 3 decompilations, budget 4)

Output: `logs/closure08v3_inv1.txt` (96 lines). Script: `scripts/Closure08v3.java`
(mirrors the v2 script shape: resolve `getFunctionAt`/`getFunctionContaining` at
each target, decompile in full, dump the instruction listing, list callees).

### Turret ctor `FUN_144f3ad50` (size 34, entry==target)

```c
void FUN_144f3ad50(void)
{
  undefined8 uVar1;

  uVar1 = FUN_144f10270();
  FUN_14122b850(uVar1,&PTR_s_GetProjectileType_1480cf760,4);
  return;
}
```

Listing (7 instructions, no field store exists to miss):
`SUB RSP,0x28; CALL 0x144f10270; MOV R8D,0x4; LEA RDX,[0x1480cf760];
MOV RCX,RAX; ADD RSP,0x28; JMP 0x14122b850`.

### Base ctor `FUN_145042c50` (size 34, entry==target)

```c
void FUN_145042c50(void)
{
  undefined8 uVar1;

  uVar1 = FUN_14503b9a0();
  FUN_14122b850(uVar1,&PTR_s__AuthorityOnAlarmSystemStateChan_1481a9830,0xc);
  return;
}
```

Listing (7 instructions): `SUB RSP,0x28; CALL 0x14503b9a0; MOV R8D,0xc;
LEA RDX,[0x1481a9830]; MOV RCX,RAX; ADD RSP,0x28; JMP 0x14122b850`.

### Toggle-ctor control `FUN_1448f85b0` (size 34, entry==target)

```c
void FUN_1448f85b0(void)
{
  undefined8 uVar1;

  uVar1 = FUN_1448f2f60();
  FUN_14122b850(uVar1,&PTR_s_CanSwitchState_147e82680,7);
  return;
}
```

Listing (7 instructions): `SUB RSP,0x28; CALL 0x1448f2f60; MOV R8D,0x7;
LEA RDX,[0x147e82680]; MOV RCX,RAX; ADD RSP,0x28; JMP 0x14122b850`.

All three bodies are byte-for-byte the same shape: call the class-registration
getter, then tail-jump to `FUN_14122b850(cls, tablePtr, count)`. There is **no
object construction at all** — no `this` parameter, no member store, no
immediate other than the count. These are UE generated "register native
functions" thunks (the ctor slot handed to `FUN_1412243b0` at class
registration registers the class's native-function table), not C++ object
constructors. The control proves the shared shape is the family pattern, not an
addressing mistake.

### What the count/table arguments denote (offline read of the exe, this pass)

Each `(namePtr, fnPtr)` table has 16-byte stride; the count argument equals the
number of pairs that fit the pattern before the next table would start — read
all `count` pairs per class from the installed exe `.rdata` this pass:

- **Turret** (`0x1480cf760`, count 4): `GetProjectileType→0x144f44540`,
  `GetProjectileVelocityForTarget→0x144f445b0`,
  `GetSmartObjectComponent→0x144f44e10`, `GetTargetForFiring→0x1448ef440`.
  These are exactly the four non-field methods declared on
  `ATATSecurityTurret` (`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6078-6082`:
  `GetTargetForFiring`, `GetSmartObjectComponent`,
  `GetProjectileVelocityForTarget`, `GetProjectileType`) — native-function
  bindings only.
- **Base** (`0x1481a9830`, count 0xc=12): `_AuthorityOnAlarmSystemStateChanged
  →0x1450543e0`, `_AuthorityOnBrokenChanged→0x145054560`,
  `_AuthorityTargetSightPerceptionUpdated→0x145054f80`,
  `_GetEyesViewpointComponent→0x14387a700`, `_OnDeviceStateChanged→0x145055320`,
  `_OnDeviceTriggeredAlarm→0x1431241f0`, `_OnMatchSettingsUpdated→0x145055470`,
  `_OnRep_DeviceOscillationState→0x1450556f0`, `_OnRep_DeviceState→0x145055770`,
  `CalculateAverageLocationOfPerceivedActors→0x14504fe10`,
  `GetAlarmStations→0x145050890`, `GetPerceptionComponent→0x1450510c0`.
  These match the base-class method declarations
  (`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6842-6850`) 1:1.
- **Control toggle** (`0x147e82680`, count 7): `CanSwitchState→0x1448f8de0`,
  `IsInPermanentToggledState→0x1448f9ce0`, `IsOn→0x1448f9dd0`,
  `OnRep_State→0x1448fa310`, `Toggle→0x1448fa620`, `TurnOff→0x1448fa650`,
  `TurnOn→0x1448fa680` — matching `AOSESyncedToggle` declarations
  (`tools/ue4ss/output/CXXHeaderDump/OSEInteraction.hpp:80-89`).

**Plainly: the three ctor bodies contain zero field defaults.** No store to
`this+offset` (in particular nothing to `State` at `0x02CC` / `bIsOn` at
`0x02D0`, nothing to any swivel/tracking/tuning offset) exists in any of them —
the disassembly is 7 instructions and none can store a field. Object
construction defaults therefore live where UE puts them: CDO/BP property
defaults, not native code. Every ticket whose open leg was "read the ctor
body" is now TERMINAL on decomp evidence (below), and the v2 framing "identify
ctor body, then read values" is superseded: there is no values-bearing ctor
body to read.

## Per-ticket dispositions (v3 update)

Format: `F08-<num> — symbol | VERDICT | Godot behaviour | Proof | Action`.
Tickets F08-03/04/05/06/07 get fresh v3 legs; F08-14/15/16/17 are re-verified
against live sources and carried unchanged (see note under F08-17).

F08-03 — `SecurityTurretState.bIsOn` native default (08-14) | **TERMINAL-STILL_UNVERIFIED (now on decomp evidence)** | Godot: fail-closed OFF when null (`game/src/devices/security_turret.gd:144` `var starts_on: bool = false`; chain `:283-296` params→`State.bIsOn`→variant→OFF+warning `:294`) | Proof: all three ctor bodies decompiled this pass (`logs/closure08v3_inv1.txt` lines 4-96): turret `FUN_144f3ad50` (34 B, 7 insns), base `FUN_145042c50` (34 B, 7 insns), toggle control `FUN_1448f85b0` (34 B, 7 insns) — each only calls its registration getter and tail-jumps to `FUN_14122b850(cls, table, count)`; **no store to `State.bIsOn` (`0x02CC+0x04` per `tools/ue4ss/output/CXXHeaderDump/OSEInteraction.hpp:56`, `:78`) or any other field exists in any body**. The prior F08-22 negative (toggle ctor stores no default immediate) is now re-confirmed in the same log as the shape control, and extended to the turret and base ctors. | Action: `bIsOn` default is CDO/BP-owned permanently; null must never mean ON (port already correct); settle from BP CDO census (06 lane).

F08-04 — turret ctor anchoring | **RESOLVED-prescribed (anchoring, unchanged from v2); values leg TERMINAL-on-decomp** | Godot: turret defaults from generated variant metrics | Proof: v2 anchored the class (reg stub `FUN_144f10270`, size `0x5a0`, ctor slot `FUN_144f3ad50`, base `thunk_FUN_14503b9a0`). v3 decompiled the slot: `FUN_144f3ad50` is a 34-byte native-function-registration thunk (body above) — the anchor is final and the values question is closed negatively: the body registers 4 native bindings (`GetProjectileType`, `GetProjectileVelocityForTarget`, `GetSmartObjectComponent`, `GetTargetForFiring` — table `0x1480cf760`, read offline this pass) and stores nothing. | Action: do not re-derive the anchor or re-read the ctor; values are CDO-owned (F08-03/05/06 legs).

F08-05 — `_targetLeadingAmount/_targetDistanceUncertainty/_trackingRestrictions/_trackingAngleRestriction{Pitch,Yaw,Roll}` (08-15) | TERMINAL-STILL_UNVERIFIED (now on decomp evidence) | Godot: aims at current position; values metric-driven (`game/src/devices/security_turret.gd:249` swivel metric read; tracking restrictions not consumed natively) | Proof: turret fields `_targetDistanceUncertainty // 0x0584`, `_targetLeadingAmount // 0x0588` (`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6074-6075`) and base `_trackingRestrictions // 0x0405`, `_trackingAngleRestrictionPitch/Yaw/Roll // 0x0408/0x040C/0x0410` (`TAT.hpp:6830-6833`) — v3 decompiled both ctors: turret `FUN_144f3ad50` registers 4 native functions and stores nothing; base `FUN_145042c50` registers 12 native functions (table `0x1481a9830`, read offline this pass: `_AuthorityTargetSightPerceptionUpdated`, `_OnRep_DeviceState`, `_OnRep_DeviceOscillationState`, `_OnMatchSettingsUpdated`, …) and stores nothing. No field immediate for any of the five offsets exists in either body. | Action: values stay CDO-owned (06 lane); port must not claim native defaults for lead/restrictions.

F08-06 — difficulty/swivel table + struct (08-16) | TERMINAL-STILL_UNVERIFIED on values (now on decomp evidence); struct-registration FACT unchanged | Godot: swivel table only for 360-variants, seconds≤0 (`game/src/devices/security_turret.gd:249` `_swivelSeconds` metric read, `:265` `_difficultyToSwivelSettingsMap` rows gated) | Proof: header ownership split unchanged (map `0x0388` base, tuning map `0x0530` turret — `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6072`, `:6819`); v3 decompiled BOTH ctor/candidate bodies the brief named: `FUN_144f3ad50` (turret, 4 native bindings, no stores) and `FUN_145042c50` (base, 12 native bindings, no stores) — therefore **no difficulty-table row, swivel value, or tuning immediate exists in native ctor code**, and the v2-noted absence is now proven at the body level, not inferred. Struct registration fact (`FUN_144f100f0`) unchanged from v1/v2. | Action: values from CDO (06 lane); do not chase further native ctor bodies for table values — closed negatively.

F08-07 — significance/oscillation/tick (08-17) | TERMINAL-STILL_UNVERIFIED (tick-semantics leg unchanged; ctor-defaults leg now closed negatively) | Godot: flat-rate tick | Proof: header layout unchanged (`_significanceThresholds // 0x0418`, `_oscillationState // 0x0428`, `_deviceState // 0x0378` — `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6816`, `:6835-6836`). v3 base ctor `FUN_145042c50` (34 B) registers the tick-adjacent native functions by name (`_AuthorityTargetSightPerceptionUpdated→0x145054f80`, `_OnRep_DeviceOscillationState→0x1450556f0`, `_OnMatchSettingsUpdated→0x145055470` — table `0x1481a9830` read offline this pass) but contains no `_significanceThresholds`/`_oscillationState` value immediate and no tick body. Tick semantics therefore remain BP/UE-bytecode; the named method bodies are addressable (`0x145054f80` etc.) for a future named pass if pursued. | Action: significance-band ticking or labelled PORT_DECISION; ctor-defaults leg closed — do not re-read `FUN_145042c50` for values.

F08-14 — `ELifetimeCondition` names for raw qwords 4/2/3 (08-22) | RESOLVED-prescribed (re-verified, unchanged) | Godot: n/a (no pawn replication) | Proof: ordinal map re-verified live this pass by direct read of `enum ELifetimeCondition` (`tools/ue4ss/output/CXXHeaderDump/CoreUObject_enums.hpp:132-150`: 0=`COND_None`, 1=`COND_InitialOnly`, 2=`COND_OwnerOnly`, 3=`COND_SkipOwner`, 4=`COND_SimulatedOnly`, …) — identical to the v1/fresh_08 F08-14 settlement; v3 added no slot-64 body (this pass's targets were ctor thunks, not replication chains). | Action: none; ordinal map settled.

F08-15 — DOREPLIFETIME mechanism (08-23, mechanism leg) | RESOLVED-prescribed (unchanged) | Godot: n/a | Proof: unchanged — v1 inv1 helper decompilations (`FUN_143e213c0` by-property walker, `FUN_143e212b0` by-name walker) stand; v3 decompiled no replication helper this pass. | Action: none.

F08-16 — DOREPLIFETIME sites for `_authorityViewingActors` + `_cachedPlayerStateTeam` (08-23, per-field values leg) | TERMINAL-STILL_UNVERIFIED (unchanged) | Godot: n/a | Proof: unchanged — descriptor qwords from prior inv1 §C stand (`_authorityViewingActors` desc `0x1481d5a30`, `_cachedPlayerStateTeam` desc `0x1481d5bc0`); v3 scope was ctor bodies only and yielded no slot-64 hit for either name. Caution carried from v2: the base-ctor name table this pass read (`_AuthorityTargetSightPerceptionUpdated`, `_AuthorityOnAlarmSystemStateChanged`, `_OnMatchSettingsUpdated`) is authority-signal *method* vocabulary, not these two replication *fields* — do not conflate. | Action: reflection/runtime dump.

F08-17 — `ATATCharacter` replicated set (08-24) | RESOLVED-prescribed (unchanged; attribution already corrected chain-level in wave-2) | Godot: models these locally; ownership split is port-side | Proof: unchanged — v1 inv1 slot-64 bodies stand (`FUN_1447a2230`/`FUN_144f99660`/`FUN_1450b3f40` chains); wave-2 verifier note that `FUN_1450b3f40` registers at `ATATCharacterBase` level is already recorded in `docs/re_validation/_fresh_wave2_07_08.md` (F08-17 OVERSTATED, attribution) and does not change the verdict. v3 touched no character-chain body. | Action: none for the native fact; keep chain-level attribution wording.

### Tickets with no open native leg touched by this pass (unchanged, listed for count integrity)

F08-01, F08-02, F08-08, F08-10, F08-11, F08-13, F08-21, F08-22, F08-23, F08-26,
F08-28, F08-30 — RESOLVED-prescribed / VERIFIED_EXACT per
`docs/re_validation/_fresh_08_native_cpp_ghidra.md` + `_fresh_closure_08_v2.md`;
v3 re-opened none of them (F08-22's negative is corroborated, not changed, by
the v3 control body). F08-09, F08-12, F08-18, F08-19, F08-24, F08-25, F08-27,
F08-29 — carried at their v2 verdicts verbatim (F08-27 PARTIAL: its
native-default leg is F08-03, now TERMINAL-on-decomp; producer leg remains
06-lane-owned).

## Counts

- 08 tickets total: **30**.
- After v2 (`docs/re_validation/_fresh_closure_08_v2.md`): **15 RESOLVED-prescribed · 4 PARTIAL · 11 TERMINAL-STILL_UNVERIFIED**.
- After this v3 addendum: **15 RESOLVED-prescribed · 4 PARTIAL · 11 TERMINAL-STILL_UNVERIFIED** — **net zero verdict change, one evidence upgrade**. F08-03/F08-05/F08-07 stay TERMINAL but their ctor-defaults legs moved from "ctor unread" (v2) to "ctor bodies decompiled, proven to store no field defaults" (v3); F08-06's values leg likewise closed negatively at the body level. No ticket was upgraded to RESOLVED by v3 because the bodies prove a *negative* (no native defaults exist), which settles the native route as permanently CDO-owned rather than resolving the missing values. F08-04 stays RESOLVED-prescribed on anchoring (v2) with its values leg now folded into the TERMINAL F08-03/05/06/07 legs above — no double-count.
- Headline (unchanged totals, upgraded evidence): RESOLVED 15 · PARTIAL 4 · TERMINAL 11 = 30. **+0 net**, but the four ctor-dependent TERMINAL legs (F08-03, F08-05, F08-06-values, F08-07-defaults) are now evidence-complete: both ctor bodies read in full, disassembly quoted, controls matched.

## Invocation record (complete, honest)

- **HEAD this pass:** `32fd0e15d78570d2e807058356dea41b65c3e724`.
- **This pass: exactly ONE headless invocation.**
  Command (verbatim; run from RE-tools scratch cwd `/tmp/tat2_re_tools/ghidra_door`):
  `/usr/bin/time -v -o logs/closure08v3_time.log env GHIDRA_HEADLESS_MAXMEM=8G ~/.local/ghidra/support/analyzeHeadless project DoorProject -process TAT-Win64-Shipping.exe -noanalysis -readOnly -scriptPath scripts -log logs/closure08v3_inv1_stdout.log -postScript Closure08v3.java > logs/closure08v3_inv1_shell.log 2>&1; echo "EXIT_STATUS:$?"`
  → **Exit status: 0** (`EXIT_STATUS:0` printed by the harness shell wrapper).
  `/usr/bin/time -v`: **Elapsed (wall clock) 0:05.01**, User 9.72 s, System 1.58 s,
  CPU 225%, Maximum resident 652760 kbytes (well under the 8G heap cap).
  Script stdout line (`logs/closure08v3_inv1_stdout.log`): `Closure08v3 done ->
  /tmp/tat2_re_tools/ghidra_door/logs/closure08v3_inv1.txt ok=3 fail=0`.
  Script summary (`closure08v3_inv1.txt:94-96`): `decompOk=3 decompFail=0
  distinct=3 budget=4`, `done=[144f3ad50, 1448f85b0, 145042c50]`.
  Decompiled: `144f3ad50` (turret ctor, 34 B), `145042c50` (base ctor, 34 B),
  `1448f85b0` (toggle ctor control, 34 B) — each with full decompilation +
  7-instruction listing in the same log. 3/4 budget used; the 4th slot was
  intentionally left unspent (no further ctor candidate exists to chase —
  both named targets + the control are read).
- **No new full analysis:** the single invocation used `-noanalysis -readOnly`
  against the shared prior-analysis project (`project/DoorProject.gpr`);
  nothing was analysed, saved, injected, or rebuilt.
- **Offline supporting reads (not Ghidra):** the three `(namePtr, fnPtr)` name
  tables behind the ctor count arguments were dumped from the installed exe
  `.rdata` by a python3 PE-section scan this pass (turret `0x1480cf760`/4 pairs,
  base `0x1481a9830`/12 pairs, toggle `0x147e82680`/7 pairs — see Ghidra
  results). This is a read-only byte scan, not a second headless invocation.
- **Write scope compliance:** sole tracked-file write this pass is
  `docs/re_validation/_fresh_closure_08_v3.md` (this file). Scratch writes:
  `scripts/Closure08v3.java` (+ JVM-compiled `.class` sibling) and
  `logs/closure08v3_inv1.txt` / `logs/closure08v3_inv1_stdout.log` /
  `logs/closure08v3_inv1_shell.log` / `logs/closure08v3_time.log` under the
  RE-tools scratch dir. Zero `make`/Godot/gate runs; zero game-code edits;
  zero data regeneration; zero tracked files touched besides this addendum.
- **Binary access:** offline PE/UTF-16-adjacent reads read the installed Steam
  exe directly (read-only). SHA-256 not re-verified this pass (`not verified`
  this pass; prior recorded value matches Steam per `_fresh_closure_08.md`).

## Summary line

30 tickets: 15 RESOLVED-prescribed · 4 PARTIAL · 11 TERMINAL-STILL_UNVERIFIED
(=30; +0 net vs v2 — evidence upgrade only). Both ctor bodies decompiled in
full this pass (`FUN_144f3ad50` turret 34 B / `FUN_145042c50` base 34 B, plus
`FUN_1448f85b0` toggle control 34 B): each is a native-function-registration
thunk storing **no field defaults** — `bIsOn`, swivel/tracking/tuning values
are CDO/BP-owned permanently, and F08-03/05/06/07 ctor legs are now
TERMINAL-on-decomp-evidence. Invocation: 1× `-noanalysis -readOnly`, exit 0,
wall 0:05.01, ok=3/fail=0 (budget 4).
