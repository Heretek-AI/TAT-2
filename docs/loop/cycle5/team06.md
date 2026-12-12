# T06 — Devices & Security (Wave 1 + Depth-2 merged dossier, 2026-12-11)

- HEAD: `b5ee979cd2c032415acc325460e581850bba0496` (Wave-1 draft was at `970f1ccc`; depth-2 lane workers ran read-only against current tree)
- Scope: 10 lanes in `game/src/devices/` (6,449 lines, 16 files) vs shipped BP CDOs in
  `extracted/json/**`, producer output `game/data/generated/gameplay/devices_runtime.json`
  (2,095 devices) + `hearing.json`, level censuses in `game/data/generated/levels/`.
- Method: each lane verified depth-2 by a dedicated worker (`file:line` vs CDO field);
  Wave-1 claims explicitly proved/refuted below. **No Godot/Ghidra/game run (flock-serialized,
  second agent owns live runs) — runtime behaviour = `not verified`; prior pins
  (`EYES_BEAMS 21/0`, `DEVICE_LANE 11/0`, clinic 18/0, CYCLE_4_STATE:15-16) quoted as claims only.**
- Shipped census (`devices_runtime.json`): turret 478, alarm_eye 181, light_beam 330,
  pressure_plate 581, noise_alarm 136, ward_slow 80, ward_blocker 63, goo_pipe 135,
  vault_door 12, power_wall 15, power_switch 59, junction 11, acoustic_portal 14 loaded /
  285 whole-game, magnetic_lock 12 component-only / 0 records. Actions 6,005 edges;
  power 1,475 edges (1,444 sourced devices).

## Counts (lenes = primary verdict; legs noted per-section)

| Verdict | Lanes |
|---|---|
| KEEP | T06-02 beam*, T06-03 turret*, T06-04 alarm+noise, T06-08 acoustic, T06-10 geometry+layer (5) — *mandatory fixes below |
| REWRITE | T06-01 vault timing, T06-06 power/junction, T06-07 goo/vine/ward (3) |
| PORT-MISSING | T06-05 magnetic leg (plate/node KEEP), T06-09 cuckoo chirp (2) |
| DELETE | 0 — every file has shipped placements + consumers (stubs are correct census carriers) |

## T06-01 — `vault_door.gd` (472) — **REWRITE timing leg; core KEEP**

Shipped (`BP_VaultDoor_Sliding*.json`): `SlideDistance=-300` (single/-StartsOpen) / `-275`
(double; AlwaysOpen inherits), `TimelineLength=8.0` all variants; timeline curves
simultaneous Position+Rotation over 8.0 s (pos keys t=0/.983/2.019/8 v=0/.0054/.0756/1;
rot →90°); `Window_Open=Play_Prop_Int_Door_Vault_Open`, `Window_Close=..._Close`;
`_lockedSpawnerComponent` (spawn set unverified); breakable `_isBreakable=false`;
`_requirePowerSource=false`; `_lockConfig` only via parent `BP_OSESimpleWindow`
(MaxLockLevel 4) — per-instance records carry KeyTag/IncorrectKeyTags/CanBeLockpicked=false.
Port data-bound core verified: slide resolution chain (`:121,130-177`, fallbacks = shipped),
key/wrong-key prompts verbatim vs shipped `IncorrectKeyMessage` (`:334-365`),
starts-open init (`:123-125`), blocker disables at fraction 1.0 (`:297-303`).
Divergences (worker-ranked):
1. **HIGH — spin-then-slide invented**: `SPIN_SECONDS=1.2` (`:36`, zero "1.2"/Spin hits in
   CDOs) gates slide ⇒ 9.2 s total vs shipped simultaneous 8.0 s pos+rot curves; smoothstep
   ease (`:449`) vs shipped curve keys. Fix: drive both tracks from 8.0 s curves.
2. Close cue fired at seat-open (`:466`) — honestly **STILL_UNVERIFIED ×3** (`:29,:62,:464`);
   `Window_Close` fire site graph unread.
3. One-shot only: `AllowedToggleTransition=OnlyToggleOff` (5 StartsOpen records) +
   `_normalAllowedDirections` ignored — no toggle-off/close path.
Labels: PORT_DECISION 0; STILL_UNVERIFIED 3 (above). Consumers `device_layer.gd:31,423`.

## T06-02 — `security_beam.gd` (421) — **KEEP file; PORT-MISSING gate leg**

Shipped (`BP_Detector_LightBeam.json`): `BeamLength=1000cm` CDO (328/330 instances
250–2417.9, absent GH `_C_72` + OM `_C_86`), `MaxDistanceToFireBeam=5000cm` (50 overrides
26–1500 m), `_triggeringDuration=0.5`, `_resetDuration=0.2`, `_requirePowerToTrigger=true`
(330/330), `CapsuleRadius=10cm`, `BaseRotation`; sourceless+require = exactly 3
(GH `_17/_18/_20` — data gap, no invented source).
Port faithful: metric trigger/reset/radius (`:91-93`), per-instance length/`BaseRotation`
pivot (`:94-106,143-146`), analytic segment test (`:397-409`), fail-closed configure+detach
(`:125-126,281-294`, re-pinned 06-137).
**Claim PROVEN: `MaxDistanceToFireBeam` gate never read** — grep `game/src/devices/` = 0 hits,
no alias in `game/src`; 50 m CDO default + 50 overrides dropped ⇒ port over-triggers at range
if shipped gates firing by distance (gate site itself unverified — field is decl+CDO only,
no BP ChildProperty refs; native-vs-vestigial needs bytecode).
Also MED*: `BaseRotation.X` → spin about BACK/+Z axis (`:146,:202`) = roll about beam axis;
if UE X=Pitch, 89 X≠0 instances mis-aim. Trigger width (axis ≤10 cm vs pawn-capsule overlap)
plausibly narrower port-side. `AutoTraceBeamLength` semantics unverified.

## T06-03 — `security_turret.gd` (1,284) + `turret_projectile.gd` (333) — **KEEP*; 3 HIGH bugs**

Shipped (`BP_SecurityTurret*`): perception Sight/Lose 1200, FOV ±15°, POVBack 50 cm,
NearClip 150 cm, MaxAge 5.0, AutoSuccess 5.0 UU; `_difficultyToTuningMap` FireRate
1.0/0.5/0.33; swivel maps per variant (360: 32/24/16 s; _180 has **no Hard row**);
`_trackingRestrictions=22`, yaw 110°, leading 0.33; `_maxHealth{15, Defense_Small}`→10.0;
CameraViewLight 36°/30°, 15 lm, 1100 cm, VolScat 0. Projectile: 4000 cm/s, dmg 10,
LifeSpan 30, Destroy 2.0, Stuck 2.0. `fire_vfx.binding="unplaced"`.
Verified-correct port: near-clip blind (`:806`, metric `:279`), fail-closed starts_on
(`:359-371`), difficulty reads (`:408-442`), 360-rate from variant map (`:326-353`),
health (`:380-394`), spot (`:65-69,471-482`), projectile (`turret_projectile.gd:35-36,52-54`).
**HIGH divergences (Wave-1 missed, worker-found):**
1. AutoSuccess unit error: shipped 5.0 UU = **0.05 m**; port `TRACK_AUTO_SUCCESS_M=5.0`
   (`:131`, used `:758-759`) — memory-tracking radius 100× authored.
2. `pov_backward_m` misapplied as UP height (`sight_origin_height_m` `:281`, origin
   `+UP*` `:798`) — authored 50 cm *backward* offset never applied forward
   (alarm_eye T06-04 fixed exactly this; turret did not).
3. Swivel direct-field precedence non-360 (`:289-296`): _90 patrols 1 s (map 8/6/4),
   _180 static (map 16/12), 180Trig 1 s (map 6/3/3), base pause 1 (map 3/2/1) —
   labelled **STILL_UNVERIFIED** (`:320`), wrong if native applies map.
MED: FireRate-as-interval assumed (`:412,:756`; direct `_fireRate` ignored); 180-Hard alarm
0.25 invented via family defaults (no Hard row shipped); `lose_sight_m` stored unused
(`:148,:277` vs gate `:802`); invented pitch-clamp 45° (`:983`), muzzle bump/+0.4 m origin
(`:1157,1193` vs shipped FiringLocation (18.9,2.2,10.7) cm). Labels: PORT_DECISION 0;
STILL_UNVERIFIED `:63` (friendly producer absent), `:320`. Lamp bytecode tuples unverifiable
in-lane (constants absent from JSON dumps).

## T06-04 — `alarm_eye.gd` (831) + `noise_alarm.gd` (139) — **KEEP**

Shipped (`BP_MagicAlarm*`): base 1500/2000/9°, LongNarrow 2500/3000/10°, LongWide /20°,
ShortNarrow ships LongRange block (anomaly preserved + runtime warning), ShortWide
1500/2000/20°, FTUE /18° + `_secondsUntilAlarmTriggers=0.25` (others inherit 2.0);
`AlarmStimRepeatDelay=10.0`, rotate 1.0 s, restrictions 22/110°, swivel 45°/pause 3.0;
`_maxHealth{5,Defense_Small}`→10.0; difficulty `UseMultiplier=true` (alarm ×1/.5/.1 AND
absolute 2/1/0.25 — Hard 0.25 ≠ 2×0.1). Noise CDO has **no** `_triggeringDuration`
(11×0.5 placements, 125 null). Stims: `SecurityDevice.Alarm.Triggered` Heavy 2500 cm,
`Trap.NoiseAlarm` Heavy 1500 cm (DT_HearingStimProperties).
Port faithful: variant metrics incl. anomaly (`:162-164`), repeat-stim (`:187-190,474-482`),
tracking/resume (`:527-556`), near-clip (`:173-174,575-576`), pause-root 3.0 + difficulty
scaling (`:215,248-268`), significance bands exact (`:409-417`), health (`:291-305`),
noise tag resolution via `hearing_data.gd:86` (`noise_alarm.gd:22-23`).
Divergences: (1) difficulty branch ambiguous — multipliers `×base` (`:275-287`) vs absolute
rows ⇒ Hard 0.20 vs 0.25, FTUE-Normal 0.125 vs 1.0 (UseMult=true supports port; no bytecode);
(2) 125 noise nulls get invented 0.5 s fallback (`noise_alarm.gd:51`) — producer assertion;
(3) sight-origin 1.0 m **UNVERIFIED** (`:55-58,168-169`, used `:564`) — `_eyesViewpointComponent`
is TAT.hpp pointer only, no transform in dumps; (4) foyer hold 6.0 s **STILL_UNVERIFIED**
(`:128-135`, set `:787`) — KF29 frames only, no dump row; (5) crimson spot 32° hardcoded
(`:745-748`) ignores authored cone. All honestly flagged in-code.

## T06-05 — `magnetic_lock.gd` (51) + `pressure_plate.gd` (322) — **PORT-MISSING leg** / KEEP parts

**Magnetic inert claim PROVEN (grep+ census):** `magnetic_lock.gd` = vars/setters/`tick:pass`
only. Shipped `BP_MagneticLockComponent.json` CDO exactly `{_showMessageWhenUnusable:true,
_unusableMessage:ST_Interactables/ErrorMagneticallyLocked "Cannot use when powered",
_closeWhenUnusable:true}`. Runtime: 0 standalone records, 12 vault records carry
`params.magnetic_lock={_mode:null}` (12/12), grep `game/src` magnetic = only
`device_layer.gd:37,57,431-432` (arm unreachable) + self; **`vault_door.gd` never reads
`magnetic_lock`** (params reads: variant/`_lockConfig`/metric only). ⇒ shipped powered-gate
semantics (message + close-when-unusable) **PORT-MISSING in vault_door.gd**; node itself
KEEP (correct inert census carrier; `_mode` enum semantics null everywhere = unverified).
**Plate KEEP (claim proven):** shipped `_triggeringDuration=1.5/_resetDuration=0.2/
_requirePowerToTrigger/Damage 10 Physical/JawTrapTrigger stim/SphereRadius 45/
IsInhibitable`; census 581, 1 sourceless (`OldManor_PickUps:..._C_0`). Port reads metric
(`:74-84`), fail-closed (`:100-101`, detach `:218-222`), needs-exit (`:262-273`), damage+stim
(`:284-303`). Minor: damage **type dropped** (`take_damage(amount)` `:285`), inhibit/ReadySound/
TriggerPosition unused, cue literal `"jawtrap"` (`:14`) vs shipped event, frame 0.92 m invented.

## T06-06 — `power_source.gd` (282) + `junction.gd` (81) — **REWRITE network**

**Junction claim PROVEN:** shipped `BP_PowerJunction` CDO: `PowerNetworkComponent`
(`AlwaysActAsPowered=true, ReceivePowerNetworkEvents=false`), connectors
`[(0,56,59),(0,0,-90)]`, `TriggerPowerSurgeOnDamage=true`; Small inverts flags + zero offsets.
Port: carrier + VFX forward only (`junction.gd:50-72`, self-admitted `:43-47`); grep
`PowerNetwork|ConnectorOffset|Surge` in `game/` = 1 comment / 0 code. Runtime: 11 junction
recs `params:{},edges:0`; producer `parse_devices.py:1831 data_only`; `parser_ignored_params`
carries surge as `[R5] no consumer`. **All 1,444 power edges wall→consumer** (junctions and
switches feed 0); `device_layer.gd:477-482` wires only `power.source` ⇒ junction
`set_power_source` VFX path dead under authored data.
`power_source.gd` verified-solid where data exists: fail-closed starts_on chain
(`:90-107`), switched≠powered (`:65-69,177-203`), health 50 wall / 5 non-breakable switch
(`:53-55,116-137,232-236`), arm-before-broken (`:241-255`); shipped `_interactableWhenBroken=true`
on **both** families (header names walls only — doc nit). Honest gaps: parent chain
**UNVERIFIED** (`:20-23,178-179`, zero wiring), auto-reset **TERMINAL-UNVERIFIED**
(`:39-41,142-146` — arms on config-time alone incl. flag-less `_C_10`; restore target
`starts_on` `:278` unverified). Worker refuted a Wave-1 "T117" label: **0 hits — no T-number exists**.
Closer: r2/Ghidra `TATPowerNetworkComponent`/`ATATPowerSource` dump before any rewrite.

## T06-07 — `goo_pipe.gd` (443) + `vine_lock.gd` (286) + `ward_zone.gd` (626) — **REWRITE** (ward KEEP)

**Goo REWRITE:** shipped `AutoTurnOff=7.0, Radius=200cm, Interval=2.5, Vel 250–600 cm/s,
Count{3,3}, Trace{Thick40–80,Count2–4,Cone45°}`, sim `InitVelCone=90°`, CrankTimeline 1.0,
CrankRot 270°. Port headline numbers match (`:32-37,96-140`, nozzle `:27`). Divergences:
(1) **cone swap** — blob half-angle uses trace 45° (`:349-350`) not velocity 90°;
(2) TraceCount/thickness dropped (producer emits cone only) ⇒ exactly 1 puddle/burst
(`:340,417-420`); (3) `CrankRotationDegrees=270` unread, spin=`TAU/seconds` (`:317-320`);
(4) hand-ballistic replaces `TATParticleSimulationComponent`.
**Vine REWRITE:** shipped `BP_OneWayBarrier`: `ExitGracePeriod=10.0`, Inside plane 2.6×3.4
Z168 green 66FF00, Outside purple plane, Blocker (4,128,168)cm. Port geometry faithful
(`:50-62`). Divergences: (1) **ExitGracePeriod never read** (0 grep hits); (2) dwell 0.35 s
invented (`:64`, Kismet unrecovered); (3) only one plane built (`:107-131`); (4) 3D thorny
strands invented (`:153-193`); (5) APPROX_PLACEMENT (`mission_controller.gd:70-78`).
**Zero generated placements confirmed** (grep tatlevels = 0; Kismet-spawn claim unverifiable
from dump). **Label bug: `vine_lock.gd:41,63` still PORT_DECISION (HL-3) vs
`mission_controller.gd:79-84` STILL_UNVERIFIED downgrade 2026-12-11 — re-label per owner rule.**
**Ward KEEP:** all shipped values carried (ZoneSize (X,Z,Y)·0.01 `:158-175`, holds
1.0 slow/1.5 blocker + 1.5 deact `:148-150`, GE slow 0.25/6 s/dmg 50/immunity 1.0 `:151-154`,
colours `#FF4DFD/#7DFFB2` `:48-49`, hook `thief_character.gd:3389`); `NewBoxExtents` correctly
data-only (`:170-173`; CDO is (0,0,0) anyway). Minor: procedural shard fallback (`:326-354`),
slow overwrite-not-stack (shipped stacking unproven).

## T06-08 — `acoustic_portal.gd` (53) — **KEEP** (behaviour complete in hearing lane)

Shipped (`BP_TATAcousticPortal.json`): scene-root portal Box trigger, `BoxExtent 100³cm`,
`bHiddenInGame=true`, only `GetAudioPortal` accessor — **no scalar gameplay props in BP**.
Port node = inert carrier by design (`:4-9,24-33`; `parse_devices.py:185-189` data-only).
Real consumer complete: `hearing.json` 285 portals (authored scales, 7 sublevels) →
`hearing_data.gd:588-604` → `hearing_occlusion.gd:163-172,184-431,599-642` (ray+portal passes,
closed-door test; binary model explicitly INVENTED_IN_PORT `:12-41`; `PropogateThroughOpenPortals`
54/54 VERIFIED_EXACT). Census explains 14-vs-285 (loaded-map spawn vs whole-game table).
Worker flags: device `authored_scale` has **no runtime reader** (currently unused ⇒ latent
unit-transform under-sizing only, no active bug); hearing table **misses 2 FTUE_Geometry**
level-instance placements (`cross_check.runtime_unmatched`). Native trace/penalty TERMINAL.

## T06-09 — Cuckoo-clock chirp — **PORT-MISSING** (claim CONFIRMED)

Shipped (exact): `DA_CuckooClockSettings`: ChirpFrequency **6.0**, TotalDuration **30.0**;
`BP_CuckooClock_Projectile`: ChirpTickSeconds 2.0, DestroySeconds 0.1, MaxSpeed 400, gravity 0,
events Stealth_Deploy/Fairy_Chasing_Loop/Clock_Alarm; `BP_ActiveCuckooClock_WorldActor`
(super PeriodicChirpEmitter): settings→DA, `AudioStimTag=AI.Stim.Hearing.CuckooClock`,
cue `GameplayCue.Item.CuckooClock.Trigger`, yaw 90°/s. `DA_AVAlarmSettings`:
`ChirpDelayTag=Ability.AVAlarm.Cranked`, `StartDelayPerTagCount=3.0` (**no freq/duration fields**);
`GA_AVAlarm_Crank`: CrankTime 3.0, MaxStacks 4; GE Infinite/grants tag.
Status: `TATPeriodicChirpEmitterToolSettings` NEEDS-PRODUCER (`static_gaps.json:1438`);
producer `extract_class_assets.py:57` → `class_assets.json` present with
**`consumer_hits={files:0}`**; `grep -i chirp game/data/generated` = 0.
Port grep proof: comments only (`thief_character.gd:656,658,2534`), `tool_preview.gd:22` mesh,
tests catalog-only; shop ghost `unlocks.json:613` `insult_fairy` £7,500 gate Contract 6 —
**no emitter/projectile/world-actor/crank/tick code anywhere**. Wave-2 must build the full
periodic-chirp tool; native tick law (freq 6.0 vs tick 2.0 interaction, first-chirp delay,
30 s enforcer, AVAlarm defaults) **not verified** — Ghidra closer named.

## T06-10 — `device_geometry.gd` (123) + `device_layer.gd` (702) — **KEEP** (PASS w/ divergences)

Geometry: `transform_from_record` (`:28-40`) drops scale by producer design — verified
lossless (all 2,095 recs scale [1,1,1]; 14 acoustic non-unit preserved in `params.authored_scale`;
`transforms` stats mismatches 0). Body heights 1.78/1.0 (`:19-20`) match thief consts
(`thief_character.gd:72-73`); live accessor variant-correct (Spider 1.78 / Chameleon 1.82,
`:3406-3407`). **Invented: aim point ×0.7 (`:76`)** — no UE citation (≠ eye 1.66875 ≠ capsule
centre 0.89); stale "0.35 m radius" comment (`:11`, actual 0.32).
Layer census **exact** vs tatlevels (worker recount): Guildhall Gameplay beam134/plate162/
turret229/noise96/goo90/alarm60/ward41+36/vault6; OldManor plate418(+1 PickUps)/turret246(+1 _P)/
… runtime totals 903+1164+26+2 = **2,095** to the record; junction spread 1 Gameplay + 10
PeripheryA; magnetic 0 records / 12 embedded. Graph: actions 6,005 all resolved; power
**1,444 wired vs stats edges 1,475** (+31 multi-edge) — header `:6-7` overstates. 10 Hz tick +
60 m cull (`:38-40,54,663-683`) admitted runtime-only; adopt radii 0.02/0.01/6.0 m (`:520,552,83`)
port-chosen (ward "~5.2 m spread" `:80-82` unverified in-lane). Dedups verified reproducing:
vault 0.5 m → 12 records spawn 6 sites, `require_variant` absent 0/12 runtime-wide (branch
`:364-369` inert, fallback quest/free-play `:347-378` honest); turret 0.3 m drops GH `_186`
(0.05 m) + OM `_51` (0.125 m); comment's `_104/_78` pair differs in class ⇒ correctly retained.
Deferred-family fallback unreachable (`:408-442` covers all 13 record families).

## Closing queue (Wave 2, named closers)

1. T06-03 HIGH×3: AutoSuccess 5.0→0.05 m; `pov_backward` off-axis fix (mirror alarm_eye);
   swivel map-vs-direct bytecode (`_OnMatchSettingsUpdated`).
2. T06-01: drive pos+rot from shipped 8.0 s curves; delete/justify 1.2 s spin gate.
3. T06-02: `MaxDistanceToFireBeam` gate (native site RE first); BaseRotation.X axis RE.
4. T06-05/01: magnetic powered-gate in vault (message + `_closeWhenUnusable`); `_mode` enum RE.
5. T06-06: `TATPowerNetworkComponent` dump ⇒ propagation rewrite or proven-decorative.
6. T06-07: goo 90° velocity cone + TraceCount; vine `ExitGracePeriod` semantics + label fix.
7. T06-09: build periodic-chirp emitter + both tools (DA values §T06-09; tick law Ghidra).
8. T06-04: difficulty-branch bytecode; noise-null default source; viewpoint-height dump.
9. All: serialized `tools/godot_locked.sh` device-suite rerun Wave 3 (EYES_BEAMS/DEVICE_LANE
   re-pin) — **not verified** this wave.
