# Steam-runtime tracing round 3 — full StateTree/turret/hearing capture

Scope: everything-feasible capture (user directive: "capturing everything
we would need to fully reverse engineer the game"). Tool:
`tools/re/st_dumper.py` (`process_vm_readv`, no ptrace pauses, ~10 Hz
poll with 5 s re-enumeration). User played Den→Guildhall mission on
desktop; the game **crashed on controller swap** — capture files survived
intact on disk and were digested after.

## Static derivation (offsets used)

- **GUObjectArray** `0x1494a2da0`: UE4SS patternsleuth AOB unique match in
  exe @VA `0x14134f500`; lea_rcx target runtime-validated by FUObjectArray
  shape scan (score 12: NumObjects 64131 at menu → 149370 in-mission,
  item0 InternalIndex == 0). FUObjectItem size **0x18** (probe-verified).
- Class filter: live UClass* from registrar slots (StateTreeComponent
  `0x149673058`, AIComponent `0x149672fb0`, TATSecurityTurret `0x14967df68`,
  TATAISense_Sight `0x14967eb48`, TATAISense_Hearing `0x14967e760`) +
  SuperStruct(+0x40) subclass walk — guards use BP subclasses, exact-class
  match found only the 2 CDOs.
- Fields (CXXHeaderDump): InstanceData +0x160 (TSharedPtr pair; storage =
  [+0x160] object, ctrl block at [+0x168] confirms offset+0x10 embedding),
  ExecutionState: LastTickStatus +0x24, TreeRunStatus +0x25,
  RequestedStop +0x26 (enum, Unset=4 idle), CurrentPhase +0x27,
  StateChangeCount +0x2c (u16), ActiveFrames TArray +0x00.
  Turret (`ATATVisionPerceptionDevice`): _deviceState +0x378,
  _secondsUntilAlarmTriggers +0x37C, _swivelAngle +0x3E4 (45.0/90.0 observed
  = authored CDO values), `ATATSecurityTurret._fireRate` +0x580.
  Hearing sense: NoiseEvents TArray +0x78 (stride 0x40: loc +0x08,
  loudness +0x20, tag-index +0x30), SpeedOfSoundSq +0x88.
  Positions: RootComponent +0x1C0 → RelativeLocation +0x130,
  ComponentVelocity +0x178 (turrets decode; guard-component Outer chain
  resolves to controller, pawn-fallback offset unverified live).

## Capture digest (series4: 14208 rows, 609 s, 127 components; series3: 4636 rows)

**StateTree (series3 ST-only + series4)**: 24+ guard components ticking —
`run=Running(0)`, `frames=2`, `changes` advancing (e.g. one component
61→2723 during the user's turret attack; cumulative counters up to ~1578).
Idle/CDO components sit at `run=Unset(4)`, changes=0. Phase byte reads 0
throughout this capture (all sampled components) — either phase 0 is the
running-evaluation phase or the byte is updated inside sub-steps below
poll rate; tick *cadence* is bounded by change-counter deltas between
polls, not directly resolved.

**Turrets (6696 rows)**: state machine observed live —
Normal(0) → Warning(2) → Triggered(3) → back to Normal, plus direct
Normal→Triggered and Normal→PausedAfterTrigger(6) entries (14 transitions
logged with timestamps: e.g. t=21.7 Normal→Warning, t=30.3 →Triggered,
t=46.4 →Normal). `sec_until_alarm` holds 2.0 (authored) across transitions;
swivel_angle steady at authored 45.0/90.0 per device. Enum from
`TAT_enums.hpp:1094` (Normal0 DetectedFriendly1 Warning2 Triggered3
Suppressed4 Destroyed5 PausedAfterTrigger6) — all observed values valid.

**Hearing queue**: 216 samples, exactly 1 nonempty poll (2 events,
loudness 1.0) — queue drains faster than the poll interval; emission-side
law already proven by breakpoint harvest (211 hits, {0.0, 1.0, 1.5}).

**Video**: `/tmp/st_session.mp4` (ST-only session) + `st_session2.mp4`
(expanded session) recorded on desktop, wall-clock synced to series `t`.

## Tickets

- **F08-18/25 (StateTree tick)**: tick *semantics* now observed live —
  Running guards cycle state changes continuously (observed rates up to
  ~2660 changes over one poll-dense window on the attacked component);
  the tick *body* remains internal native dispatch (no static body, BP
  exec breakpoints silent). Verdict: semantics-leg RESOLVED by capture;
  body-leg stays TERMINAL. Recommend FIDELITY_GAPS note + port FSM parity
  check against change-rate behaviour rather than exact phase emulation.
- **F06-58/139 (hearing decay)**: emission law final (211 breakpoint hits);
  queue drains sub-poll so decay constants still not directly observed —
  `SpeedOfSoundSq` aging remains the open leg.
- **Turret device-state leg (new evidence for 01-61-adjacent rows)**:
  authored Normal=0 start confirmed by zero-init + first-poll values.
- Guard positions: turret positions decode; guard-component owner chain
  needs the pawn-fallback offset verified (`AController.Pawn` +0x02F0 was
  guessed from a struct field hit, unverified live) — recorded open.
