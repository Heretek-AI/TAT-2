# T06 — Devices & Security (Wave 1 READ-ONLY dossier, 2026-12-11)

- HEAD: `970f1cccd9f3ceb5c230cd5d9426f17a896f9e02` (branch `dump2`, dirty tree = other lanes; unedited by T06)
- Scope: 10 lanes in `game/src/devices/` (6,449 lines, 16 files) vs shipped BP CDOs in
  `extracted/json/**`, producer output `game/data/generated/gameplay/devices_runtime.json`
  (2,095 loaded devices) + `hearing.json`, and level actor censuses in
  `game/data/generated/levels/*/{Guildhall,OldManor}_Gameplay.tatlevel.json`.
- Method: per-file shipped fields (CDO `Default__*` props + component props) vs port
  constants/logic with `file:line`; label hits (`PORT_DECISION`/`STILL_UNVERIFIED`).
  **No Godot/Ghidra/game run by T06 (flock-serialized, second agent owns live runs) —
  all live behaviour = `not verified`; prior-cycle pins quoted as claims only**
  (`EYES_BEAMS 21/0`, `DEVICE_LANE 11/0`, clinic 18/0 per `docs/loop/CYCLE_4_STATE.md:15-16`).
- r2 (read-only, allowed): `r2 6.2.6`, exe 156.6 MiB at
  `/home/john/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`;
  `iz~Chirp|Cuckoo|AcousticPortal` returned **zero hits** (FName pool lives in the pak,
  not exe strings — absence here proves nothing; native chirp tick law stays open, see T06-09).
- Shipped census anchor (`devices_runtime.json` stats): 2,095 devices —
  turret 478, alarm_eye 181, light_beam 330, pressure_plate 581, noise_alarm 136,
  ward_slow 80, ward_blocker 63, goo_pipe 135, vault_door 12, power_wall 15,
  power_switch 59, junction 11, acoustic_portal 14 loaded / 285 whole-game,
  magnetic_lock 12 component-only / 0 records. Actions: 6,005 edges (613 nulls dropped);
  power: 1,475 edges, 1,444 devices sourced, 15 sources (10 feeding).

## Counts

| Verdict | Lanes |
|---|---|
| KEEP | T06-01 vault, T06-02 beam, T06-03 turret+projectile, T06-04 alarm_eye+noise, T06-08 acoustic, T06-10 geometry+layer (6) |
| REWRITE | T06-06 power/junction network, T06-07 goo/vine/ward (2) |
| PORT-MISSING | T06-05 magnetic leg (plate KEEP), T06-09 cuckoo/AVAlarm chirp (2) |
| DELETE | 0 (every file has shipped placement + consumers; stubs are census markers, see per-lane proof) |

## T06-01 — `vault_door.gd` (472 lines) state machine — **KEEP**

Shipped (`extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding*.json` CDOs):
`SlideDistance=-300` (single) / `-275` (double); `_lockConfig.MaxLockLevel=4`, per-record
`KeyTag` (e.g. `Item.Key.Vault.VaultB`), `IncorrectKeyTags=[VaultA,VaultC]`,
`CanBeLockpicked=false`; TimelineTemplate length 8.0 s (all 4 variants, via producer
`family_defaults.vault_door`); `Window_Open`/`Window_Close` events; `_lockedSpawnerComponent`
(scene-variant gating); `BP_BreakableComponent_Base {_isBreakable:false}`.
Port: data-bound throughout — `slide_seconds`/`slide_distance_m` resolve
params→family variants→`GameData.get_timelines`→fallback 8.0/`-3.0`/`-2.75`
(`vault_door.gd:37-39,107-177`), key/wrong-key prompts read `_lockConfig`
(`:115-120,326-365`), starts-open variants initialise open+unlocked (`:123-125`),
blocker disables only at `open_fraction>=1.0` (`:297-303,419-425`).
Divergences/gaps:
1. **STILL_UNVERIFIED ×3** (`:29,:62,:464`): Close cue fired at seat-open, not a closing
   animation — port is one-shot open while shipped authors `Window_Close` + per-record
   `AllowedToggleTransition` (5/12 records, ignored). Closer: timeline finish leg (named `:32-33`).
2. `SPIN_SECONDS=1.2` (`:36`) wheel-first phase has no CDO field (timeline is 8.0 s flat);
   source is reference capture KF096 only — honest but unverified against BP curve tracks.
3. `params.magnetic_lock={_mode:null}` present on all 12 records, **never read** by this
   file (see T06-05). `_lockedSpawnerComponent` variant gating replaced by device_layer
   heuristic (T06-10).
Consumers: `device_layer.gd:31,423-424`; tests `test_batch2_b1_vault_goo_keys.gd`,
`test_bughunt_m02_geom_vault.gd`. Closer: Wave-2 close-leg + magnetic gate with fail-pre test.

## T06-02 — `security_beam.gd` (421 lines) null-power fail-closed — **KEEP**

Shipped (`BP_Detector_LightBeam.json`): `BeamLength=1000` cm CDO (per-instance 250–2417.9,
p50 900; 328/330 serialize), `MaxDistanceToFireBeam=5000` cm (50 overrides, max 150,000),
`_triggeringDuration=0.5`, `_resetDuration=0.2`, `_requirePowerToTrigger=true`,
`Capsule_GEN_VARIABLE CapsuleRadius=10` cm, `BaseRotation`.
Port matches: trigger/reset/radius from `family_defaults.light_beam.metric`
(`security_beam.gd:91-93`), per-instance `BeamLength`×0.01 + `BaseRotation` pivot
(`:94-106,143-146`), analytic segment-vs-body test at authored radius (`:397-409`).
Fail-closed is the lane's exemplar: `require=true` + no source ⇒ `_powered=false`
(`:117-126`, re-pinned `test_devices_power_defaults.gd` 06-137; census: exactly 3
sourceless+require beams — Guildhall foyer `_17/_18/_20`, a *data* gap, no source id
invented); detach also fails closed (`:277-295`). `require=null` ungated per H4-F1 (`:110-115`).
Divergence: **`MaxDistanceToFireBeam` never read anywhere in `game/src/devices/`**
(grep zero) — shipped gates firing by emitter range in addition to beam crossing;
port dwell checks only segment distance ≤ radius. Wave-2 fix + regression test.
Prior pin `EYES_BEAMS 21/0` quoted from CYCLE_4_STATE (not re-run: `not verified`).

## T06-03 — `security_turret.gd` (1,284) near-clip + `turret_projectile.gd` (333) — **KEEP**

Shipped (`BP_SecurityTurret*.json`, 478 placed: base 18, _90 70, _180 106,
_180_Triggered 181, _360 103): perception `SightRadius=1200, LoseSight=1200,
PeripheralVision=15°, POVBackward=50, NearClippingRadius=150` cm, `MaxAge=5.0`;
`_fireRate=1.0` CDO but `_difficultyToTuningMap` FireRate 1.0/0.5/0.33;
`_secondsUntilAlarmTriggers` map 2.0/1.0/0.25, CDO root 1.0;
`TimeUntilResetAfterTriggering=10.0`; `_trackingRestrictions=22`,
`_trackingAngleRestrictionYaw=110°`, `_targetLeadingAmount=0.33`;
`BreakableComponent _maxHealth={Value:15, Curve:CT_Prop_Breakables/Defense_Small}` (→10.0);
`CameraViewLight` 36° outer/30° inner, intensity 15, `VolumetricScatteringIntensity=0.0`;
`fire_vfx.binding="unplaced"` (NS_SecurityTurret_Shooting bound to nothing).
Projectile (`BP_Projectile_SecurityTurret.json`): `ProjectileComp MaxSpeed=4000` cm/s,
`Damage=10`, `InitialLifeSpan=30`, `DestroySeconds=2.0`, `StuckToWallSeconds=2.0`.
Port matches field-for-field: sight/FOV/near-clip 1.5 m (`security_turret.gd:147-154,279,804-807`
— blind inside clip even centred, the lane's headline fix), difficulty fire/alarm tables
read from variant metrics (`:282-283,408-442`), 360° patrol rate from the *variant's own*
map not the base map (`:326-353`, with loud zero-row refusal `:351-353`), health 10.0 via
producer `breakable` record with counted fallback (`:377-394`), lens-lamp colours/flicker
from UpdateLightColor bytecode (`:70-104,1085-1134`), fail-closed `starts_on` null⇒OFF+warning
(`:354-372`, base CDO indeed serializes no `_startsOn`), projectile 40 m/s/10 dmg/30 s +
2.0/2.0 lifetimes (`turret_projectile.gd:35-36,52-54,311-321`), raycast-per-frame no-tunnel (`:86-101`).
Open items (all honestly labelled, none blocking KEEP):
- **STILL_UNVERIFIED ×2**: direct-field vs difficulty-map precedence for `_90` (direct 1.0 s
  vs map 8/6/4) — `:320-321`, closer `_OnMatchSettingsUpdated` bytecode; Friendly-grade
  trigger has no producer — `:63,234-238`.
- Invented-but-bounded: head pitch clamp 45° (`:983`, KF050), significance bands
  (`:685-703`, authored `_significanceThresholds` shape), muzzle-flash energy bump
  (`:1190-1197`, 0.12 s visual only). `_cone/_cone_mat` null poke-safety shells retained
  (`:229-230,513-517`) — delete candidate in Wave 2, not a behaviour risk.
Consumers: `device_layer.gd:28,417`; many turret probes (`probe_pt_turrets`, `probe_turret_*`).

## T06-04 — `alarm_eye.gd` (831) + `noise_alarm.gd` (139) — **KEEP**

Shipped (`BP_MagicAlarm*.json`, 181 placed: LongNarrow 137, LongWide 25, ShortWide 17,
ShortNarrow 1, LongFTUE 1): base `SightRadius=1500/Lose=2000/FOV=9°/NearClip=150/POVBack=100`,
`_secondsUntilAlarmTriggers=2.0` (FTUE variant 0.25), `AlarmStimRepeatDelay=10.0`,
`_timeToFullyRotateCameraToLookAtTarget=1.0`, `_trackingRestrictions=22`,
`_trackingAngleRestrictionYaw=110°`, `_maxHealth={Value:5, Curve:Defense_Small}` (→10.0),
difficulty map `UseMultiplierInsteadOfSeconds=true` (alarm ×1.0/0.5/0.1; swivel ×1.0/0.75/0.5,
pause ×1.0/0.66/0.33). Noise (`BP_Trap_Action_NoiseAlarm.json`): CDO `_triggeringDuration`
**absent**; 11 placements serialize 0.5, 125 null; stim `AI.Stim.Hearing.Trap.NoiseAlarm`
15 m Heavy (producer metric).
Port matches: variant metrics incl. the authentic shipped bug (`ShortRange_Narrow` carries
the LongRange perception block — emitted as authored, devices_runtime warning), near-clip
(`alarm_eye.gd:173-174,573-576`), rotate-to-target 1.0 s + ±110° (`:175-186,527-545`),
repeat-stim 10 s (`:474-482`), health 10.0 (`:288-305`), noise delay = per-instance else
0.5 fallback (`noise_alarm.gd:47-51`), Heavy NoiseBus emission (`:139`), `require=null`
ungated policy shared with beam (`alarm_eye.gd:309-314`, `noise_alarm.gd:55-60`).
Divergences:
1. `sight_origin_height_m=1.0` is **UNVERIFIED** (`:55-58,168-169`): producer emits only
   `pov_backward_m` (a backward offset, correctly no longer read as height); viewpoint
   height `_eyesViewpointComponent` not in dumps. Closer: viewpoint component dump.
2. Lockdown hold `_alarm_hold_seconds=6.0` (`:787`) hardcoded for KF29 foyer one-shot;
   **STILL_UNVERIFIED (HL-3)** (`:128-134`) — no 6.0 s row in BP (W-2 executed, none found).
   Crimson wash 32°/energy 4.5 is documented APPROX (`:745-748`) vs authored 15°.
3. Noise-alarm native fallback for 125 null durations is unknown (port 0.5 = the 11 authored
   placements' value, reasonable but unproven); `alarm_fired` is diagnostic-only counted-drop
   (`device_layer.gd:451-454`) — authored lockdown consumer is native-only (audit3 §9).
Consumers: 715 action edges from eyes, 3,472 into plates→noise chain; `probe_p1_beams` etc.

## T06-05 — `magnetic_lock.gd` (51) + `pressure_plate.gd` (322) — **PORT-MISSING (magnetic leg)** / plate KEEP

Shipped magnetic (`BP_MagneticLockComponent.json` CDO): `_showMessageWhenUnusable=true`,
`_unusableMessage=ST_Interactables/ErrorMagneticallyLocked "Cannot use when powered"`,
`_closeWhenUnusable=true`; 12 components attached to vault doors, `_mode=null` on records;
**zero** standalone device records (producer `component_only: true`, census kept 2,095).
Port `magnetic_lock.gd` is an inert data carrier (`:1-51`, no logic, no `_mode` read) and
**never spawns** (`device_layer.gd:431-432` preload exists; `_make_device` match arm is dead
because runtime emits no `magnetic_lock` family records). Worse, `vault_door.gd` never reads
`params.magnetic_lock` at all — so "Cannot use when powered / close when unusable" has **no
port implementation anywhere** (grep: no other consumer). This is a real missing behaviour,
not a stub problem: Wave 2 must implement the gate inside `vault_door.gd` (read `_mode`
semantics from native/Kismet first — `_mode=null` means the enum default is itself unverified).
Shipped plate (`BP_Detector_PressurePlate.json`): `_triggeringDuration=1.5`,
`_resetDuration=0.2`, `_requirePowerToTrigger=true`, `Damage=10 Physical`,
`OverlapSphere SphereRadius=45` cm, `_triggerHearingStim=AI.Stim.Hearing.Tool.JawTrapTrigger`.
Port matches exactly (`pressure_plate.gd:74-84`), including fail-closed sourceless handling
for the single 1/581 sourceless placement (`:95-101`, symmetric detach `:202-222`) and
needs-exit re-arm (`:262-265`). 581 placed, 3,472 action edges — the busiest detector.

## T06-06 — `power_source.gd` (282) + `junction.gd` (81) network semantics — **REWRITE**

Shipped: `BP_PowerSupply_Wall` — `BreakableComponent_Electrical {_maxHealth:50,
_interactableWhenBroken:true}`, placements carry `_state.bIsOn=true` (15/15),
`_configTimeUntilAutoReset ∈ {10,30}` (9), `_shouldAutoReset=true` (8);
`BP_PowerSupply_LightSwitch` — `{_maxHealth:5, _isBreakable:false,
_interactableWhenBroken:true}`, CDO `_state.bIsOn=false`; native split
`IsSwitchedOn()/IsPowered()` + `_parentPowerSource` chain (`TAT.hpp ATATPowerSource`).
`BP_PowerJunction{,_Small}` CDO: `PowerNetworkComponent` present,
`PowerNetworkConnectorOffsets=[(0,56,59),(0,0,-90)]`, `TriggerPowerSurgeOnDamage=true`
(big junction) — i.e. junctions are **network nodes**, not markers.
Port power_source is solid where data exists: fail-closed starts_on chain
(`power_source.gd:90-107`), switched≠powered split (`:13-23,65-69,180-203`), broken-toggle
(`:211-217`), wall 50/switch-non-breakable health (`:116-137`), auto-reset arm-before-broken
fix (`:241-255`); honestly labelled **TERMINAL-UNVERIFIED** `_shouldAutoReset` native default
(`:142-146`) and UNVERIFIED parent chain (`:20-23,177-179`).
But the *network* is absent: runtime power edges go **wall→consumer directly**
(1,444 devices, sources = walls only); junctions carry `params:{}, edges:0` and
`junction.gd` only forwards a `powered` signal it is never wired to receive
(`:43-59` admission) plus an electrify VFX request (`:67-72`). Switches feed nothing
(0 edges as sources). `TriggerPowerSurgeOnDamage`, connector offsets, parent chaining:
zero port readers. Wave 2 = REWRITE: model PowerNetworkComponent propagation
(wall/switch→junction→consumers, surge-on-damage) or prove from native dumps that
junctions are decorative (r2/Ghidra on `TATPowerNetworkComponent` — named closer).
Until then every junction placement (11, Guildhall) is a visual lie. Consumers:
`device_layer.gd:475-492` resolves `power.source` only; tests pin defaults only.

## T06-07 — `goo_pipe.gd` (443) + `vine_lock.gd` (286) + `ward_zone.gd` (626) — **REWRITE**

**Goo** shipped (`BP_GooPipe.json`): `AutoTurnOffAfterTimeSeconds=7.0`, `Puddle Radius=200` cm,
`Puddle Spawn Attempt Interval Seconds=2.5`, `PuddleEmitterVelocityRange 250–600` cm/s,
`PuddleEmitterParticleCountRange {3,3}`, `PuddleTraceParams {Thickness 40–80, TraceCount 2–4,
TraceConeAngleDeg 45}`, `CrankTimeline` length 1.0, `PuddleEmitterTransform (0,60,53) cm`,
sim component `InitialVelocityRandomConeAngleDeg=90, ParticleCount=3`.
Port matches the headline numbers (7.0/2.5/3/2.0 m/2.5–6.0 m/s, `:32-37,96-140`) and the
emitter offset/cone axis correctly (`:27-28,327-366`). Divergences: blob cone uses the
**trace** cone 45° where the velocity cone is 90° (`:350` — likely swapped fields);
`TraceCount 2–4` + thickness ignored (exactly 1 puddle/burst at first blob, `:340-343,417-421`);
hand-rolled ballistic blobs replace `TATParticleSimulationComponent`; `CrankRotationDegrees=270`/
`CrankOffset=3.0` unread (crank spin is `TAU/crank_seconds`, `:317-320`). 135 placed.
**Vine** shipped (`BP_OneWayBarrier.json`): CDO `ExitGracePeriod=10.0`; components per
`vine_lock.gd:4-26` header (Plane+`MI_DoorWard_OneSided_Green` Hex 66FF00, second purple
plane, `BlockerBox` half-extents (4,128,168) cm). **Kismet spawns it** (foyer beam trip) —
zero placements in generated levels (verified: no `BP_OneWayBarrier` actor in the two
Gameplay tatlevels). Port geometry/colour are dump-faithful (`:50-62`), but:
`ExitGracePeriod=10.0` is **never read**; shatter dwell `IMPACT_DWELL_SECONDS=0.35` (`:63-64`)
is invented for an unrecoverable Kismet trigger. Label hygiene bug: `vine_lock.gd:41,63`
still say **PORT_DECISION (HL-3)** while `mission_controller.gd:79-84` already downgraded the
same fact to STILL_UNVERIFIED (2026-12-11) — Wave 2 must re-label per owner rule. Placement
is APPROX_PLACEMENT (`mission_controller.gd:70-78`, `FOYER_VINE_POS=(30.70,28.0,-47.1)`);
3D thorny strands (`:153-193`) are invented dressing beside the authored planes.
Consumers: mission-spawned only (`mission_controller.gd:65,99,6289-6305,6348-6349,6364`).
**Ward** shipped: Blocker `ZoneSize=(30,100,350)` cm, `WardInitiallyActive=false`,
`ImpactFXCooldown=1.0`, profile `BlockOnlyPlayerPawn`; Slow `WardInitiallyActive=false`,
`WardImmunityDuration=1.0`, GE rows `GrantSlowedDuration{Duration 6.0, Magnitude 0.25}` +
`DealHealthDamage_Magic` (50), Base prompts with 1.5 s holds (Slow activate 1.0 s),
`WardColor=#FF4DFD`. Port matches all (`ward_zone.gd:136-175,585-603`; thief hook exists
`thief_character.gd:3389 apply_ward_slow`), `NewBoxExtents` correctly kept data-only
(`:170-173`). Ward alone = KEEP-grade; lane is REWRITE on goo-cone + vine-grace/label grounds.

## T06-08 — `acoustic_portal.gd` (53) — **KEEP** (node) — behaviour lives elsewhere

Shipped (`BP_TATAcousticPortal.json`): data-only box (`hidden_in_game`, extent 100 cm cube
per `hearing.json`), 285 whole-game actors across 7 audio sublevels.
Port splits the truth in two: `acoustic_portal.gd` spawns only the 14 loaded-map records
(12 FTUE + 2 Den) as inert scale-carriers (`:4-9,29-30`), while the real consumer is
`hearing_occlusion.gd` reading all **285** portals from `hearing.json`
(`hearing_data.gd:590-600 acoustic_portals()`, `hearing_occlusion.gd:163-172,36-46`;
54/54 DT rows `PropogateThroughOpenPortals` VERIFIED_EXACT). No divergence in behaviour;
the risk is census confusion (14 vs 285) — Wave 2 should document or drop the duplicate
node family, keep `hearing.json` as sole authority. r2 `iz~AcousticPortal`: zero hits
(`not verified` natively; portal-box propagation already binary-pinned in hearing lane).

## T06-09 — Cuckoo-clock chirp (`DA_CuckooClockSettings` / `DA_AVAlarmSettings`) — **PORT-MISSING**

Shipped data is fully present in `extracted/json` (the NEEDS-PRODUCER class
`TATPeriodicChirpEmitterToolSettings` ×2 in `docs/loop/dump2/static_gaps.json` /
`unparsed86.md` now has a producer `tools/re/offline_dump/dump2/extract_class_assets.py:57`
→ `/tmp/opencode/dump2/static_extract/class_assets.json`, but **no game-side consumer**):
- `DA_CuckooClockSettings` (`Gameplay/Tools/Bombs/CuckooClock/`): `ChirpFrequency=6.0`,
  `TotalDuration=30.0`. `BP_CuckooClock_Projectile`: `ChirpTickSeconds=2.0`, `DestroySeconds=0.1`,
  `MaxSpeed=400` cm/s, gravity 0; `BP_ActiveCuckooClock_WorldActor`: `PeriodChirpEmitterSettings→DA`,
  `AudioStimTag=AI.Stim.Hearing.CuckooClock`, cue `GameplayCue.Item.CuckooClock.Trigger`.
  Tool: `MaxAmmo=1`, `ArcParam=0.9999`, walkable deploy.
- `DA_AVAlarmSettings` (`Gameplay/Tools/PrimaryTools/AVAlarm/`): `ChirpDelayTag=
  Ability.AVAlarm.Cranked`, `StartDelayPerTagCount=3.0` (no ChirpFrequency/TotalDuration —
  inherited defaults unverified); `GA_AVAlarm_Crank`: `CrankTime=3.0`, `MaximumCrankStacks=4`;
  `GE_AVAlarm_Cranked`: Infinite, `DurationMagnitude=3.0`, stack limit 4.
Port: **zero chirp logic anywhere** — grep over `game/src` for chirp/periodic/Cuckoo finds
only comments (`thief_character.gd:656,2534`) and a preview quad (`tool_preview.gd:22`).
The tool exists only as shop metadata: `unlocks.json` `Tool.Type.CuckooClock →
insult_fairy`, £7,500, gated `Contract.Main.3` (`tools/parse_unlocks.py:98`,
`test_w6u2_catalog.gd:37`). No projectile, no world actor, no periodic emitter, no crank
ability. Verdict PORT-MISSING (full tool). Wave-2 closer: implement
`TATPeriodicChirpEmitterToolSettings` semantics (frequency 6.0 units + tick 2.0 s +
30 s lifetime for Cuckoo; delay = 3.0 × Cranked-tag stacks for AVAlarm) — native tick law
needs Ghidra/r2 on the settings class (exe string search `not verified`, zero hits above).

## T06-10 — `device_geometry.gd` (123) + `device_layer.gd` (702) placement vs generated — **KEEP**

Placement verified against generated levels: actor-class counts in
`Guildhall_Gameplay.tatlevel.json` (turret 229, plate 162, beam 134, noise 96, goo 90,
ward 77, alarm 60, vault 6, junction 1 in this sublevel) and `OldManor_Gameplay`
(plate 418, turret 246, beam 196, alarm 119, ward 64, goo 45, vault 6) match
`devices_runtime.json` per-map families within ±1 (aggregated over all sublevels;
junction's other 10 sit in Periphery/etc.). `MagneticLock` actors in tatlevels (6+6)
correctly produce 0 runtime records. Transforms: `transform_from_record`
(`device_geometry.gd:28-40`) applies pos+column-major basis, **drops scale by design** —
only the 14 acoustic portals carry non-unit authored scale, preserved in
`params.authored_scale` (stats `non_unit_scale_any=14`, `generated_crosscheck_mismatches=0`).
Body model: feet→head segment 1.78/1.0 m (`:19-20,65-69`), aim point 0.7×height (`:76`) —
authored-controller values, documented, no silent radius inflation (`:9-14`).
Layer: 10 Hz tick, 60 m cull for beam/plate/turret/eye only (`device_layer.gd:38-40,54,663-683`),
graph resolution with loud unresolved warnings (`:457-492`), one-visual adopt/release pairs
for beam cards (0.02 m, `:507-534`), turret heads (0.01 m, `:539-583`), ward shards (6 m,
`:594-634`). Port-invented but documented heuristics: vault site dedup <0.5 m with
quest/free-play variant policy (`:41,199-378` — per-site `require_variant` absent from
producer output, census 0/12), turret exact-duplicate dedup <0.3 m (`:269-311`).
Unknown future families fall to a deferred census `Node3D` (`:438-442`) — today unreachable
(all 14 runtime families have scripts, `:408-434`). CULL/tick constants are the documented
runtime-only values (`:9-10`). No placement divergence found beyond the two dedups above.

## Closing queue (Wave 2, named)

1. T06-02: gate beam firing on `MaxDistanceToFireBeam` (needs native read of gate site).
2. T06-05/T06-01: implement magnetic-lock powered gate in `vault_door.gd`; resolve `_mode` enum.
3. T06-06: junction/power-network propagation or native proof of decorativeness (Ghidra closer).
4. T06-07: goo velocity-cone 90° fix + TraceCount; vine `ExitGracePeriod=10.0` semantics +
   PORT_DECISION→STILL_UNVERIFIED re-label (`vine_lock.gd:41,63`).
5. T06-09: build periodic-chirp emitter + Cuckoo/AVAlarm tools from DA values above.
6. T06-04: dump `_eyesViewpointComponent` height; foyer hold 6.0 s Kismet closer (shared with vine).
7. All: serialized `tools/godot_locked.sh` rerun of device suites (EYES_BEAMS/DEVICE_LANE
   clinics) in Wave 3 — T06 ran nothing (`not verified`).
