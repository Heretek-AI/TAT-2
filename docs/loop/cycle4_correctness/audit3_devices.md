# Cycle-4 Correctness — C8 Devices/Security Audit (audit3)

- Lead: C8 (devices/security loop) · ≤3 Depth-2 leaves: L1 power+alarms,
  L2 turrets+cameras, L3 wards+traps+beams.
- HEAD audited: `4acab3c2` (`git rev-parse --short=8 HEAD` = `4acab3c2` ✓).
  Working tree dirty from parallel lanes — preserved untouched; findings on
  dirty files flagged `DIRTY` (`alarm_eye.gd`, `vault_door.gd` staged-modified;
  L1 verified `git diff HEAD` for both is comment-only relabels).
- Method: READ-ONLY static analysis. No Godot/GPU runs, no game-code edits,
  no producer rerun. All census numbers computed from on-disk generated data
  at HEAD.
- Sources both sides: port `game/src/devices/*.gd` + `device_layer.gd`;
  producer `tools/parse_devices.py` (2747 lines) +
  `game/data/generated/gameplay/devices_runtime.json`; authored CDOs in
  `extracted/json/Gameplay/**` (Steam build); `r2_receipts.md` T1;
  `game/data/generated/tables/Gameplay/Tuning/CT_Prop_Breakables.json`.

## 1. Headline census

`devices_runtime.json` stats (verbatim): `devices_total: 2095`,
`by_map: guildhall 903, old_manor 1164, ftue 26, thieves_den 2`;
`power: {edges: 1475, devices_with_source: 1444, sources: 15,
sources_feeding_devices: 10, unresolved: 0}`.

| family | loaded | whole-game | runtime | guildhall | old_manor | ftue | den |
|---|---|---|---|---|---|---|---|
| turret | 478 | 478 | ✓ | 229 | 247 | 2 | 0 |
| alarm_eye | 181 | 181 | ✓ | 60 | 119 | 2 | 0 |
| light_beam | 330 | 330 | ✓ | 134 | 196 | 0 | 0 |
| pressure_plate | 581 | 581 | ✓ | 162 | 419 | 0 | 0 |
| noise_alarm | 136 | 136 | ✓ | 96 | 40 | 0 | 0 |
| ward_slow | 80 | 80 | ✓ | 41 | 39 | 0 | 0 |
| ward_blocker | 63 | 63 | ✓ | 36 | 25 | 2 | 0 |
| goo_pipe | 135 | 135 | ✓ | 90 | 45 | 0 | 0 |
| vault_door | 12 | 12 | ✓ | 6 | 6 | 0 | 0 |
| power_wall | 15 | 15 | ✓ | 9 | 2 | 4 | 0 |
| power_switch | 59 | 57 | ✓ | 29 | 26 | 4 | 0 |
| junction | 11 | 11 | ✗ data-only | 11 | 0 | 0 | 0 |
| acoustic_portal | 14 | 285 | ✗ data-only | 0 | 0 | 12 | 2 |
| magnetic_lock | 12 component-only | 12 | ✗ | — (vault params) | | | |

Producer emits `"breakable": None` for **every** record
(`parse_devices.py:2293`) — all breakable health is consumer-hardcoded.

## 2. Breakable / damage — lead + L2 dump-verification

Authored `_maxHealth` sweep over all `extracted/json/Gameplay/**/*.json`
(lead-run, this HEAD):

| BP | authored `_maxHealth` | port value | verdict |
|---|---|---|---|
| `BP_SecurityTurret` [3] | `{Value:15.0, Curve:CT_Prop_Breakables/Defense_Small}`; Defense_Small curve key = **10.0** | 150 (`security_turret.gd:39`) | **NEITHER** Value(15) nor curve(10); 10–15× inflated |
| `BP_MagicAlarm` [65] | `{Value:5.0, Curve:…/Defense_Small(=10)}` | 50 (`alarm_eye.gd:36`, DIRTY file) | **NEITHER**; 5–10× inflated |
| `BP_PowerSupply_Wall` [2] | `{Value:50.0}` flat | 50 (`power_source.gd:44`) | ✓ correct, but hardcoded not data-driven |
| `BP_PowerSupply_LightSwitch` [4] | `{Value:5.0}` flat on `BP_BreakableComponent_Electrical_C` with `_isBreakable:False` (L1) | 20 breakable (`power_source.gd:41`) | ✗ inverted: breakable at 4× HP |
| `BP_Automobile_AlarmBase` [50] | `{Value:5000.0}` flat, `_isBreakable:true` | 5000 (`street_car.gd:222` cites it) | ✓ car 5000 **correct** |
| `BP_BreakableComponent_Base` [1] | `_health:20.0` (initial, not max) | — | component default only |
| `BP_GooPipe`, `BP_Detector_LightBeam`, `BP_Trap_Action_NoiseAlarm`, wards | no `_maxHealth` found | — | no authored health |

**Value-vs-curve resolution (L2):** corpus pattern strongly supports
**curve-when-present wins** — curve-only rows exist (9× `Window_Small` with
no Value), and `Value:1.0 + Curve:Doors_Basic/Chest_Basic(=5000)` on swinging
doors/chest trunks (`BP_SwingingDoor.json`, `BP_ChestTrunk.json`) would be
1 HP absurdities under Value-reading; appendix precedent treats ScalableFloat
`1.0 × curve` as curve-sourced (`appendix_re_extracts` 2a/2b). Under that
reading effective authored max = **10.0 for both turret and eye** (single-key
curve, constant extrapolation ⇒ 10 at any level). Native
`UTATBreakableComponent::GetMaxHealth` eval site is not in the extracted
JSON, so 10/10 vs 15/5 cannot be pinned to certainty — but **150/50 is
falsified either way**. `_health=20` in `BP_BreakableComponent_Base` CDO is
initial health, not max. Repair leg (`_highlightTagForRepair`, `_isRepairable`)
and broken-mesh swap (`BrokenMesh*`) are entirely absent port-side; death is
terminal `alive=false` only.

**"B3 15/5" provenance:** not findable as a ticket — `audit_gameplay.md` was
a 40-line stub at L2 leaf start (grew to 340 lines mid-audit; its §5 L3
intermediate says only "breakable-health Value-vs-curve semantics unresolved
(`_maxHealth` 15/5 dump vs 150/50 port, Defense_Small curve)");
`audit2_physics.md` "B3-*" is the unrelated physics lane;
`census_triage.md`/`proof_census.md` have no turret/eye health ticket
(grep `Defense_Small|_maxHealth` = 0). Prior rows
(`docs/re_validation/_fresh_06_ai_devices.md:237` F06-99,
`audit_line_by_line/06:62`) listed 150/50 UNVERIFIED — now superseded by dumps.

Additional authored health (L1): `BP_PowerSupply_LightSwitch_C` breakable
`{_isBreakable:false, _maxHealth:{Value:5.0}, _isRepairable:false}` vs port
breakable 20 HP (`power_source.gd:41-44,95-107,202-216`) — inverted.
Goo: `TATBreakableComponent` present, empty props (§6). All other L3 families:
no breakable component → port unbreakable authored-correct.

## 3. Power policy — one semantics, duplicated implementation (L1)

Producer side is a single function: `power_require()` (`parse_devices.py:1871-1880`):
CDO `_requirePowerToTrigger` bool wins; else first
`TATElectricalDeviceComponent._requirePowerSource` bool; else `None`.
Source resolution single: `resolve_power_source():1854-1868` (first edge only).

Consumer side has **no shared function** — identical one-liner
`power_required = bool(req_v) if req_v is bool else false` copy-pasted in six
scripts (`security_beam.gd:104-109`, `pressure_plate.gd:88-93`,
`noise_alarm.gd:46-51`, `alarm_eye.gd:281-286` with verbatim H4-F1 comment;
uncommented `security_turret.gd:339`, `ward_zone.gd:180`). Semantics consistent
and test-pinned (`test_devices_power_defaults.gd`), but duplication is a drift
risk. Live `require` census: light_beam True×330, pressure_plate True×581,
turret False×478, alarm_eye None×181, noise_alarm None×136, ward_slow
None×80, ward_blocker None×63, goo_pipe None×135, vault_door None×7/False×5.

Consequence: null-require alarms/noise cannot be silenced by cutting the two
mega-walls (Guildhall Wall_C_3 feeds 328; OldManor Wall_C_0 feeds 986).

## 4. L1 — power + alarms (complete)

_(integrated from Leaf 1 return; see §7 ledger)_

### power_switch `BP_PowerSupply_LightSwitch_C` (59 loaded / 57 whole)

- Authored: CDO `_state={ChangedServerTime:0, bIsOn:False}`; breakable
  `_isBreakable:False, _maxHealth:5.0, _isRepairable:False`;
  `LitSceneRequirement` Lights element. Placements: 47× `_state.bIsOn:true`,
  12× absent.
- Emitted: `_state` only (live union); `starts_on` family default from CDO.
  `SceneRequirement` ignore-listed (`parse_devices.py:107-109`).
- Consumed: `power_source.gd` fail-closed chain (`:72-94`).
- **Missing:** (a) inert as source — 0 devices reference a switch as
  `power.source` (only `BP_PowerSupply_Wall_C` ×1444); lighting leg dropped;
  (b) breakable inverted (see §2); (c) `_parentPowerSource` UNVERIFIED
  (`power_source.gd:20-23,147-149`).

### power_wall `BP_PowerSupply_Wall_C` (15)

- Authored: CDO serializes no `_state`/auto-reset keys; all 15 placements
  `_state.bIsOn:true`; auto-reset `(30,True)×7, (None,None)×6, (10,None)×1,
  (10,True)×1`; `_maxHealth:50.0`.
- Emitted: `starts_on:True, auto_reset_seconds_options:[0,10,30]` hardcoded
  placement-derived default (`parse_devices.py:1628-1633`). Feeds: OldManor
  Wall_C_0 = 986 devices; Guildhall Wall_C_3 = 328.
- **Missing:** `_shouldAutoReset` native default TERMINAL-UNVERIFIED →
  time-only arming gives Wall_C_10 a 10 s reset on assumption
  (`power_source.gd:112-130`); `bHidden` emitted never read; health 50 correct
  only by hardcode; no repair interact (06-136).

### junction `BP_PowerJunction_C` ×10 + `Small` ×1 (runtime:false)

- Authored: `PowerNetworkConnectorOffsets`, `TriggerPowerSurgeOnDamage:True`,
  `AlwaysActAsPowered:True`. Emitted: `params:{}` always, excluded from
  `RUNTIME_FAMILIES` (`parse_devices.py:88-92,1289-1290,189-203`).
- Consumed: `junction.gd` stores only; `tick()` is `pass` (`:48-50`).
- **Missing:** entire authored behaviour (surge-on-damage, powered-always,
  connectors). Mitigating: authored placements carry zero power edges, so no
  live routing leg is severed today.

### noise_alarm `BP_Trap_Action_NoiseAlarm_C` (136)

- Authored: `IsInhibitable:True`, `InhibitableType:Inhibitable.Alarm.Noise`,
  Ready/Triggering/Disarmed audio events; **no** `_triggeringDuration` in CDO;
  no BreakableComponent. Placements: 11× `0.5` (all guildhall), 125× null;
  two electrical components each → edges `{1:102, 2:31, 0:3}`; 430 inbound
  action edges (beam 122, plate 302, alarm_eye 6).
- Emitted: `_triggeringDuration` only; metric `trigger_seconds:0.5` hardcoded
  mirroring overrides with caveat (`parse_devices.py:1784-1796`); first power
  edge only.
- Consumed: `noise_alarm.gd` — duration fallback 0.5 (`:38-42`), restart-not-
  stack pending (`:92-100`), `NoiseBus.emit_noise(pos,15.0,…)` (`:125`, via
  `PORT_TAG_TO_STIM` → `AI.Stim.Hearing.Trap.NoiseAlarm`).
- **Missing:** no damage/disable/inhibit leg (`alive` never cleared; no
  `take_damage`); power-cut does not silence (null-require); no audio leg
  (cf. `alarm_eye.gd:592-595` alarm_loop); `alarm_fired` has no listener
  (no lockdown propagation; authored `TATSecurityLockdownComponent` on both
  power BPs unconsumed); no refractory cooldown; 2nd edge dropped for 31.

### Alarm propagation chain (L1-verified)

Detector (`activate_from`/`trigger_from`, `device_layer._resolve_graph:446-457`)
→ noise_alarm pending 0.5 s → `NoiseBus` → DT row `TrapAction_NoiseAlarm`
(Heavy, 1500 cm, inner 50/outer 100, `Investigate.Long` — `hearing.json` only;
absent from detection/guard_ai/guard_behavior/perception JSONs) → guard/civilian
`_hear()` (`guard_ai.gd:559,2399`) → `claim_hearing` Heavy cap 2, grace 0.5 s
(`reaction_roles.gd:6,130-142`) → 8 s long investigation; hearing raises
NEUTRAL→SUSPICIOUS only, never the detection meter, never `ever_spotted`.

Alarm-eye delays: base 2.0 s (FTUE 0.25 s) × `[1.0,0.5,0.1]` → `[2.0,1.0,0.2]`;
authored Hard row says 0.25 vs multiplier path 0.2 — port uses multipliers
(`alarm_eye.gd:263-275`); repeat every authored 10.0 s (`AlarmStimRepeatDelay`)
**hardcoded consumer-side**, producer emits none (`alarm_eye.gd:37-47`, 06-94).

## 5. L2 — turrets + cameras/alarm-eyes (complete)

### turret `BP_SecurityTurret*_C` (478: base 18, _90 70, _180 106,
### _180_Triggered 181, _360 103; GH 229 / OM 247 / FTUE 2)

All variants inherit base perception (Sight/Lose 1200 cm, Peripheral 15°,
POV-back 50 cm, NearClip 150 cm, MaxAge 5.0 s), fire tuning and breakable.
Base CDO (`BP_SecurityTurret.json`): `_fireRate=1.0`, tuning map FireRate
**1.0/0.5/0.33** (absolute, `UseMultiplier=false`), `_targetDistanceUncertainty=0.5`,
`_targetLeadingAmount=0.33`, direct `_secondsUntilAlarmTriggers=1.0`,
`_trackingRestrictions=22`, yaw restriction 110.0,
`TimeUntilResetAfterTriggering=10.0`, `BeamDistance=2500` cm,
`IsInhibitable=true`/`Inhibitable.SecurityTurret`, `Tags=[ToggleableByFairy]`,
`_significanceThresholds`, 9 events incl. Warning (D1E4FF lamp).
Projectile CDO: Damage `{Value:10}` no-curve, MaxSpeed 4000 cm/s, life 30 s,
Destroy/Stuck 2 s.

Per-variant: base `State` **absent** (producer zero-inits false,
`parse_devices.py:256-274`); _90/_180/_360 `bIsOn=true`; _180_Triggered
**false** (0/181 instance overrides) with 2,100 listed / 754 distinct inbound
action refs (beam 690, plate 1,216, eye 194) reaching 175/181 — port latch
`activate_from` (`security_turret.gd:547-554`) has no auto-off; **6 triggered
turrets have zero inbound refs** (manual toggle only). Instance overrides:
base 17/18 true, _90 15/70 false, _360 7/103 false.

Difficulty swivel maps **per variant** (authored, own CDOs): base 12/10/8 s,
_90 8/6/4, _180 16/12 (Hard row absent), _360 **32/24/16**, _Triggered 6/3/3.
Producer emits only the **base** map for turrets (`parse_devices.py:1361-1381`)
vs per-variant for alarm_eye (`:1462-1464`).

- Emitted: `beam_distance_cm`, reset 10, fire intervals [1,.5,.33], alarm
  delays [2,1,.25], raw maps, perception, projectile, `fire_vfx{unplaced}`,
  `lamp{}`, per-variant swivel/starts_on/metric. Per-instance: swivel fields
  on ≤12/478, State/starts_on on 39.
- Consumed: fire interval by difficulty, alarm delay absolute [2,1,.25],
  projectile speed/damage/life, variant swivel direct fields (direct
  seconds at **all** difficulties for non-360), starts_on chain, lamp consts
  (hardcoded matching CDO; producer `lamp`/`fire_vfx` blocks unread).
- **Bug (P1): 360 patrol uses base map 12/10/8 s** (`security_turret.gd:294-307`)
  vs authored 360 map 32/24/16 s — ~2.4× too fast. Direct-vs-map precedence
  itself unresolved (_90 direct 1.0 s vs map 8/6/4).
- **Missing:** inhibitor/suppressed leg, `beam_distance_cm` (emitted, unread),
  `_targetDistanceUncertainty` (never emitted/consumed), `BrokenMesh*` swap,
  repair tag leg, `DestroySeconds/StuckToWallSeconds` (port consts, both 2.0
  indistinguishable), Whizby audio, GA fire ability (direct spawn).
- Alarm chain: `_alarm_hold` accumulates only while `can_see`, **not reset on
  sight loss** (cumulative-seen, unverified vs native countdown); fires
  immediately on first sight (alarm parallel, not a gate); on expiry one
  `NoiseBus` emission using the *camera* stim row by port assumption (no
  turret-specific DT row); no stim repeat (eye repeats, turret doesn't);
  re-arm `_no_target_sec ≥ 10`. **PausedAfterTrigger state absent** — turret
  keeps firing while alarmed; `ResetAfterTrigger` BP fn unread.
  `_deviceState` (Normal0/Friendly1/Warning2/Triggered3/Suppressed4/
  Destroyed5/Paused6) collapsed to booleans; `friendly_detected` never set
  in production (test-only); Suppressed/Destroyed/Paused → off-black.
- Spawn-time dedupe (`device_layer.gd:252-300`, <0.3 m exact duplicates)
  may spawn **fewer than 478** turret nodes; "loaded" is record count.
- `BPP_*Turret*` wrapper correctly skipped: `BPP_PL_Facade_Apartment_1400_2Story_Front_Turret_C`
  is a packed-level facade (ISM only, no device components).

### alarm_eye / cameras `BP_MagicAlarm*_C` (181: LongRange_Narrow 137,
### LongRange_Wide 25, ShortRange_Wide 17, ShortRange_Narrow 1, LongRange_FTUE 1; base 0 placed)

**alarm_eye IS the camera** — no distinct camera device class exists:
`BP_MagicAlarm_C` parent `TATVisionPerceptionDevice`, folder
`Traps/Detectors/SecurityCamera/`, `CameraViewLight`/`PointLight_Eye`,
`Play_Obj_SecurityCamera_*` audio. Only 6 `BP_MagicAlarm*` files in
`extracted/json/Gameplay`; other `BP_*Camera*` are player-camera BPs.
Native `ATATPatrollingSecurityCamera` exists in `TAT.hpp:5463-5474` but has
zero BP subclasses / zero placements — unshipped, not a gap.
`detection.json`/`perception.json`: 0 mentions; device perception lives
solely in `devices_runtime.json` family_defaults.

Authored (base): Sight/Lose 15/20 m, FOV 9°, MaxAge 10, AutoSuccess 50,
POV-back 100 cm, NearClip 150 cm, `_secondsUntilAlarmTriggers=2.0`,
`_swivelAngle=45`, pause 3, `_timeToFullyRotate…=1.0`,
`_trackingRestrictions=22`, yaw 110, `AlarmStimRepeatDelay=10`,
`_bShouldTriggerAlarm=true`, `State.bIsOn=true`. Variants: LongRange
25/30 m; ShortRange_Narrow ships the LongRange block (emitted as authored);
ShortRange_Wide `OuterConeAngle=2.0 < Inner 8` authored anomaly emitted
verbatim; FTUE eye delay 0.25 s + `KeepOscillating`, sole instance overrides
Outer25/Inner21.25/yaw130/pitch60/roll45.

- Emitted: per-variant perception/lights/delay/swivel/difficulty-map;
  family stim Heavy 2500 cm, multipliers [1,.5,.1] → computed [2,1,0.2].
  Per-instance: cones/lights, `_swivelAngle` 119, `_swivelSeconds` 40,
  yaw restriction 1/181 (FTUE eye).
- Consumed: variant metric, alarm base × multiplier, difficulty swivel
  scaling from emitted map, rotate/yaw/repeat via **hardcoded consts**
  1.0/110/10 (producer emits none, `alarm_eye.gd:37-47,163-178`),
  `require=null` ⇒ ungated (181/181 sourced, power-cut does nothing).
- **Missing:** `_timeToFullyRotate…`/`AlarmStimRepeatDelay`/`_trackingRestrictions`/
  `_bShouldTriggerAlarm`/`_detectSuspiciousActorBehavior` never emitted;
  MaxAge/AutoSuccess ignored (decay-only); `cone_deg` dead after set
  (crimson spot hardcoded 32° vs authored cone); no idle camera light built
  (turret builds its spot, eye doesn't); NS_SecurityEye VFX + Warning/friendly/
  back-to-normal cues absent. Lockdown one-shot `trigger_alarm()` hold 6.0 s
  is STILL_UNVERIFIED (`alarm_eye.gd:121-128` DIRTY comment hunk, no 6 s row
  in dumps; named closer = TatDump hold-timer graph).
- Alarm chain: base 2.0 s (FTUE 0.25) × [1,.5,.1] → [2,1,0.2]; authored map
  Hard row absolute 0.25 with `UseMultiplierInsteadOfSeconds=true` — which leg
  native takes on Hard unresolved (port + producer both use multipliers,
  `parse_devices.py:1480-1483`). Repeats stim every 10 s while sight holds;
  fan-out 715 edges (turret 303 / ward_slow 206 / ward_blocker 200 / noise 6).

### r2 T1 discipline verdict: **PASS on labelling, FAIL on delivery**

`r2_receipts.md:18-46`: offsets `_deviceState +0x378`,
`_secondsUntilAlarmTriggers +0x37C`, `_swivelAngle +0x3E4`,
`_fireRate +0x580` PROVEN in exe registration; constants 22/110/0.33 ABSENT
as native triple = BP CDO values.

- Port labels correctly: `security_turret.gd:103-114` (“BP-CDO values here,
  never the travelled native-instance reads”, cites CDO lines + CXX offsets);
  `alarm_eye.gd:37-47` (“Authored consumer defaults… producer does not emit
  yet”). No native-origin claim anywhere. **No BP-vs-native conflation.**
- Semantics (brief shorthand corrected): **22** = `_trackingRestrictions`
  uint8 — dumped enum (None0/AllowRoll1/AllowYaw2/AllowPitch4,
  `TAT_enums.hpp:1111-1117`) cannot encode 22; port stores it
  (`security_turret.gd:115,281-283`) and **never reads it** (dead carry).
  **110** = `_trackingAngleRestrictionYaw` **degrees** (not swivel; swivels
  are 45/90) — turret intersects with sweep arc (`:956-966`, bypassed for
  360), eye ends tracking beyond ±110/130°. **0.33** = `_targetLeadingAmount`
  (dimensionless intercept fraction, `:877-894`) — not tracking seconds;
  coincidental twin of Hard fire-interval 0.33 s. No code path conflates them.
- Delivery caveat (**346-risk realised as data gap**): producer emits none of
  22/110/0.33/`_targetDistanceUncertainty` (0/478, no variant rows), so the
  single hardcoded base-CDO set always wins — numerically correct today only
  because all variants inherit base tracking fields. Any per-variant/instance
  override would be silently ignored (except eye yaw, 1 instance).
- `pov_backward_m` misread as sight **height** in both turret (`:259`) and eye
  (documented `alarm_eye.gd:64-72`, UNVERIFIED 1.0 m retained) — offset is
  backward, not height (TAT.hpp:2026).

## 6. L3 — wards + traps + beams + extras (complete)

### ward_slow `BP_WardZone_Slow_C` (80) / ward_blocker `BP_WardZone_Blocker_C` (63)

- Authored: `WardInitiallyActive=false` (both), immunity 1.0 s, slow 6 s ×0.25
  (`GE_GrantSlowedDuration`), magic damage 50 (`GE_DealHealthDamage_Magic`,
  Slow only), Zone 100×200×200 cm (Base) / 30×100×350 cm (Blocker),
  `BlockOnlyPlayerPawn`, `ImpactFXCooldown` 1.0 s, activate hold 1.0 s (Slow)
  / 1.5 s (Base `_MH_Prompts`), `TimeUntilResetAfterTriggering=10.0` (Base),
  `RemoveWardGameplayEffectOnDeactivate` Slow=false / Base=true.
- Emitted: `ZoneSize` 80/80 slow, 52/63 blocker (11 OldManor blockers none —
  port metric-default fallback correct); `NewBoxExtents` 63/63 (= ZoneSize/2
  on shared axis, correctly refused as collision source, `ward_zone.gd:169-172`);
  raw `WardGameplayEffects` + metric scalars (`parse_devices.py:1494-1525,1762-1780`).
- Consumed ✓: initially-inactive dormancy (all 143 dormant at spawn),
  immunity tick + re-entry gate, slow hook (warn-once, no invented fallback),
  magic damage 50 independent of hook, ImpactFXCooldown gate, ZoneSize
  axis-swap `(X,Z,Y)/100`.
- **Missing:** `TimeUntilReset` 10 s + `Remove…OnDeactivate` never emitted
  (triggered wards never auto-reset/deactivate in port — BLOCKER semantics);
  `blocks_player_only` emitted never read (hardcoded layer-16 equivalent —
  behaviour matches, data leg dead); activate/deactivate holds + prompt
  strings hardcoded for blocker; visual `Seed/LargeMeshes/HorizontalSpacing/
  FlipSide/NewBoxExtents/WardColor/ShardSpawnRate/GlyphScale` dead.
- Activation (all live): action graph — slow receives **1,990 edges**
  (beam 612 / plate 1,172 / alarm_eye 206; 75/80 targeted), blocker **929
  edges** (61/63); orphans slow `_19,_33,_38,_40,_50`, blocker `_10,_35`
  (OldManor, direct-hold only); direct player hold toggle; power inert
  (`require=null` ×143, never wired).

### pressure_plate `BP_Detector_PressurePlate_C` (581)

- Authored: trigger 1.5 s, reset 0.2 s, sphere r45 cm, plate 45×45×3 cm,
  timeline 0.2 s, `DamageAmount={Value:10, Curve:{null,"None"},
  RegistryType:{Name:"None"}}` Physical, stim
  `AI.Stim.Hearing.Tool.JawTrapTrigger` (Heavy, 1000 cm, inner 50/outer 150),
  `require-power=true`. Per-instance params `{}` always
  (`parse_devices.py:1179-1180`) — any raw-map override silently dropped.
- **Value-vs-curve verdict (L3):** with Curve/Registry `None`, UE ScalableFloat
  reads literal Value=10 — producer extraction correct *for this shape*
  (precedents: turret projectile `{Value:10}` no-Curve; JawTrap_WorldActor
  `{Value:50}` None/None). Caveat: producer never asserts the `None` shape —
  a future curve row would be silently read as stale Value. Turret health is
  the *opposite* shape (named Defense_Small row) — plate ≠ turret case (§2).
- **Jaw trap is a distinct class:** `BP_JawTrap_WorldActor_C` (deployable tool:
  Damage 50, Duration 8 s, `GE_JawTrap_Rooted`, same stim, pickup=Always,
  `DeploymentTime=2.0`) — 0 placements, no `family_of` case, no port
  implementation (only status-icon meshes + stim/cue borrowing). Plate shares
  only the stim tag.
- **Missing:** (a) **P1 sourceless plate fail-open** — 580/581 sourced; the 1
  sourceless (`OldManor_PickUps:..._C_0`) keeps `_powered=true`
  (`pressure_plate.gd:52,93,212-213`) unlike beam fail-closed
  (`security_beam.gd:119-120`); still damages + emits stim; (b) wrong cue —
  port `CUE_TRIGGER="jawtrap"` plays `Play_JawTrapTriggered` vs authored
  `Play_Obj_PressurePlate_Trigger`/`_Reset` (reset cue never played);
  (c) `plate_extent_cm`/`timeline_seconds` emitted never read (hardcoded pad);
  (d) `IsInhibitable`/`TriggerPosition=-2.0`/`AppliedEffects` dropped;
  (e) exit-required re-arm is a port interpretation (authored Kismet unverified).

### goo_pipe `BP_GooPipe_C` (135)

- Authored: auto-off 7 s, puddle r200 cm, spawn 2.5 s, velocity 250–600 cm/s,
  particles 3–3, trace cone 45°, emitter (0,60,53) cm yaw90, crank timeline
  1.0 s / **270°**, `TATBreakableComponent` (empty props), `Tags=[ToggleableByFairy]`.
- Emitted: exactly 6 scalars; per-instance `{}` (`parse_devices.py:1252-1253`).
- Consumed ✓: all six family scalars; emitter/prompts/crank-length re-derived
  (hardcoded consts / `timelines.json`).
- **Missing:** **P1** breakable + fairy-toggle legs — authored
  `TATBreakableComponent` + ability gating vs port player-only interact, no
  damage path (`alive` never cleared); `PuddleType=BP_MagicSlime_PuddleCluster_C`
  domes unbuilt (`goo_pipe.gd:40-43`); `TraceCount` 2–4/`PuddleThickness`
  dropped (first-blob-only puddle); 360° crank vs authored 270°;
  `puddle_radius_m` read never passed (SlipPuddle const 2.0 coincidentally equal).

### light_beam `BP_Detector_LightBeam_C` (330)

- Authored: trigger 0.5 s, reset 0.2 s, capsule r10 cm axis +Z, BeamLength
  1000 cm default, `MaxDistanceToFireBeam` 5000 cm default,
  `require-power=true`. Emitted: `BeamLength` 328/330 (range 250–2418 cm),
  `BaseRotation` 148, `MaxDistanceToFireBeam` 50 overrides.
- **`MaxDistanceToFireBeam` distribution (machine-counted):** absent 280
  (CDO 5000), 2597.86×21, 15000×14, **150000×7 (1.5 km — “unlimited”
  sentinels)**, 20000×4, 7000×3, 4370.8×1. Port consumption: **zero readers**
  in `game/src` — detection uses BeamLength only (`security_beam.gd:79-124`).
  Semantics BLOCKER (do not invent a cap).
- Power: require=true ×330, sourced 327; 3 sourceless (Guildhall foyer
  `_17/_18/_20`) correctly fail-closed dark. 1,818 action edges → turret 822 /
  ward_slow 612 / ward_blocker 262 / noise_alarm 122. Capsule is disabled
  scaffolding; analytic segment–segment ≤ radius is authoritative.
  CDO audio trio + `IsInhibitable`: unemitted/unconsumed.

### vault_door `BP_VaultDoor*` ×4 (12 records → 6 sites) + magnetic_lock

- Authored: slide 8.0 s (all variants), SlideDistance −300/−275 cm,
  `can_lockpick=false` (all 12 `_lockConfig.CanBeLockpicked=false`),
  MaxLockLevel 4. Records pair closed+open at 6 sites →
  `device_layer.gd:208-249,336-367` dedups to one spawned door/site via
  documented policy fallback because per-site `require_variant` is absent
  (0/12; `SceneRequirement` ignore-listed `parse_devices.py:107-112`).
- Consumed: variant→starts_open, KeyTag/IncorrectKeyTags, slide/distance.
  **Never read:** `_locked` (3, all true), `_lockDirection=LockFrontOnly` (3),
  `AllowedToggleTransition=OnlyToggleOff` (5), Min/MaxLockLevel, CanBeLockpicked.
  Port sequences 1.2 s wheel spin + 8 s slide = 9.2 s vs authored **concurrent**
  Position+Rotation tracks over 8 s (P2, KF096 clip-sourced, labelled).
- **magnetic_lock (12 components, 0 records):** authored `_mode=None`
  (vault SCS nodes) + `_closeWhenUnusable`/`_showMessageWhenUnusable`
  ("Cannot use when powered", component CDO). Producer emits `_mode:null` ×12
  — wrong-export read (placed components serialize no `_mode`; component CDO
  has no `_mode` key). Port reads none of it; `magnetic_lock.gd` never
  instantiated; vault interact never checks power. Double-null BLOCKER.

### acoustic_portal `BP_TATAcousticPortal_C` (14 loaded / 285 whole, runtime:false)

Split, not missing: `parse_devices` walks only gameplay sublevels; the other
271 live in `*_Audio` sublevels + MainMenu and are covered by the hearing
producer (`hearing.json` 285 rows — Guildhall_POI_Audio 128, OldManor_Audio
128, BeautifulCorner 16). Real consumer `hearing_occlusion.gd:2-29` (binary:
walls block, portal-box crossing passes, closed door blocks; **no attenuation
value in dumps** — penalty model invented-in-port/fail-open, counted+warned),
wired `guard_ai.gd:2464-2466`, `civilian_npc.gd:691`. The 14 device nodes do
nothing (`acoustic_portal.gd:52-53`, tick=pass) — census-confusing duplicates
(only 12 cross-matched).

### vine_lock → `BP_OneWayBarrier_C` (**authored, no device family**)

Proof it is not expansion-invented: no `BP_Vine*` in extracted (only foliage
`MI_IvyWallVineA`); authored class is `BP_OneWayBarrier_C` (ExitGracePeriod
10 s, BlockerBox (4,128,168) cm `BlockAllDynamic`, DetectionBox (64,128,168) cm
+ entered/exited tracker, in-green/out-purple planes, NavLink). Zero hits in
`game/data/generated/**`. Single spawn: `mission_controller.gd:6185-6197`
(Guildhall foyer, appended to beam `_117` targets — not in devices graph).
Port consumes blocker size / plane / green colour / `ward_end` cue; missing:
ExitGrace, DetectionBox one-way logic, purple plane, NavLink, BlockAllDynamic
(player-only layer 16 in port — guards would pass). Placement labelled
APPROX_PLACEMENT/HL-3; 0.35 s shatter dwell is PORT_DECISION.

### Breakable (L3 families)

`breakable:null` ×2095 (`parse_devices.py:2293`). Ward/plate/beam/acoustic/
magnetic/oneway BPs contain **no** breakable component → port unbreakable is
authored-correct. Vault `BP_BreakableComponent_Base_C{_isBreakable:false}` →
correct. **Goo is the exception** (above). Detector pawn filtering: CDOs say
`OverlapOnlyPhysicalPawn`; port tests player only — whether UE trips on
guards/civilians is not in dumps (BLOCKER).

## 7. Leaf coverage ledger

| leaf | slice | families | status |
|---|---|---|---|
| L1 | power + alarms | power_switch, power_wall, junction, noise_alarm + power policy + alarm propagation | **returned** |
| L2 | turrets + cameras | turret (478), alarm_eye (181) | **returned** |
| L3 | wards+traps+beams | ward_slow/blocker, pressure_plate, goo_pipe, light_beam, vault_door, acoustic_portal, magnetic_lock, vine_lock | **returned** |

## 8. Top-5 findings

| # | Sev | Finding |
|---|---|---|
| 1 | **P0 parity** | **Breakable health fabricated**: turret 150 / eye 50 vs authored 15/5 (Value) or 10/10 (Defense_Small curve-eval; corpus pattern favours curve-wins). Producer emits `breakable:None` ×2095 (`parse_devices.py:2293`); switch additionally inverted (authored unbreakable/5.0 vs port breakable 20). Car 5000 + wall 50 correct by hardcode. (§2) |
| 2 | **P1** | **Turret 360 patrol ~2.4× too fast**: port reads base difficulty map 12/10/8 s (`security_turret.gd:294-307`) vs authored 360 map 32/24/16 s. Root: producer drops per-variant turret difficulty maps (emits them for alarm_eye only). All non-360 variants also ignore difficulty swivel rows. (§5) |
| 3 | **P1** | **No player counterplay against alarms/traps**: noise alarms indestructible/uninhibitable/unpowerable (null-require, no damage path); inhibitor/suppressed leg absent for turret+eye; goo breakable+fairy legs missing; `alarm_fired` has no listener (no lockdown). Cutting either mega-wall (328/986 feeds) cannot silence any camera/noise alarm. (§§4–6) |
| 4 | **P1** | **Sourceless pressure plate fails open** (`pressure_plate.gd:52,93`) vs beam fail-closed (`security_beam.gd:119-120`): 1 plate damages+stims with no source; plus **`MaxDistanceToFireBeam` has zero consumers** on all 330 beams (50 overrides incl. 150000 cm sentinels) — if it bounds trip range, BeamLength-only detection over-fires. (§6) |
| 5 | **P1/P2** | **State machines collapsed**: turret PausedAfterTrigger absent (fires while alarmed; 10 s reset conflated); friendly-detect never set in production; eye has no Warning state; ward triggered-state never auto-resets (`TimeUntilReset` 10 s unemitted); vault per-site scene gating is policy fallback, lock fields (`_locked`/`_lockDirection`/`AllowedToggleTransition`) unread. (§§5–6) |

Secondary (not top-5): power one-policy duplicated in 6 scripts (semantics
consistent, test-pinned); switches graph-inert (lighting leg dropped);
junction behaviour dropped (zero live edges severed); magnetic_lock
`_mode` double-null; acoustic_portal device/hearing duplication (hearing
consumer real, binary, penalty invented-in-port); turret cumulative-seen
(not reset on sight loss) unverified; `pov_backward_m` read as height;
eye Hard delay 0.2 (multiplier) vs authored row 0.25; AutoSuccess unit
cm-vs-m indeterminate (turret memory leg suspect).

## 9. BLOCKERs (need native bytecode / live TatDump — do not invent)

1. **FScalableFloat eval site** — exact authored max (10/10 curve vs 15/5
   Value) needs native `UTATBreakableComponent::GetMaxHealth` body. 150/50
   wrong either way; do not pin a fix value from CDO `Value` alone.
2. **Difficulty-map precedence (turret)** — native `_OnMatchSettingsUpdated`
   application of `_difficultyToSwivelSettingsMap` vs direct `_swivel*`
   fields (_90: 1.0 s direct vs 8/6/4 map; _180 Hard row absent). Producer
   must emit per-variant maps before fixes beyond the 360 bug are verifiable.
3. **Native `_triggeringDuration` CDO default absent** → 125 noise alarms'
   0.5 s fallback inferred (`parse_devices.py:1784-1796`).
4. **`_shouldAutoReset` native default + `_parentPowerSource` chain**
   TERMINAL-UNVERIFIED (`power_source.gd:20-36,147-149`).
5. **`IsPowered()` gating** — whether native `TriggerActionFromTrap` gates
   on power despite absent require flag (ubergraph references it; no
   bytecode verdict). Covers noise alarm + eye power-cut behaviour.
6. **Pause/lockdown timers** — `PausedAfterTrigger` +
   `_timeUntilPauseStateExitAfterTrigger` (native, unserialized) and eye
   HL-3 hold-timer graph (named closer in DIRTY `alarm_eye.gd:121-128`,
   TatDump hold-timer graph, not yet executed).
7. **`_trackingRestrictions=22` semantics** — dumped enum (0/1/2/4) cannot
   encode 22; bit meanings + pitch/roll/`_swivelAxes` defaults unresolved.
8. **Inhibitor + lockdown coverage** — BP functions exist
   (`OnInhibitorActivated/Deactivated`, lockdown binding
   `BP_SecurityTurret.json:1568-1570`); native coverage semantics decl-only
   (`slip_puddle.gd:76` TERMINAL for lights).
9. **`MaxDistanceToFireBeam` semantics** (beam) — no bytecode in dumps;
   150000 cm overrides suggest "unlimited" sentinel; do not invent a cap.
10. **Ward `TimeUntilResetAfterTriggering` (10 s)** — auto-deactivate vs
    cooldown unknowable from CDO. Plus detector pawn filtering
    (`OverlapOnlyPhysicalPawn` vs player-only port test), goo
    `TATBreakableComponent` native defaults + fairy gating, magnetic-lock
    `_mode=None` meaning, vine-lock Kismet logic (HL-3,
    `BP_OneWayBarrier_C` mission-spawned), vault per-site scene requirement,
    plate re-arm semantics, goo cone-angle convention, AutoSuccess cm-vs-m
    unit (5.0 turret vs 50.0 eye).
11. **Dirty-tree drift** — `alarm_eye.gd` staged comment hunk;
    `audit_gameplay.md` grew 40→340 lines mid-audit. Re-grep live lines
    before any fix; do not stage others' hunks.

## 10. Method limits

No Godot/test execution, no producer rerun (read-only brief); test outcomes
cited as test *code* only. Census computed from on-disk
`devices_runtime.json` at `4acab3c2`.
