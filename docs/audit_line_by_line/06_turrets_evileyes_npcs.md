# 06 — Turrets, Evil Eyes, NPC AI, perception (line-by-line audit)

Scope: `game/src/devices/security_turret.gd`, `turret_projectile.gd`, `security_beam.gd`
(BP_Detector_LightBeam), `ward_zone.gd`, `alarm_eye.gd` (BP_MagicAlarm / Evil Eye),
`pressure_plate.gd`, `noise_alarm.gd`, `power_source.gd`, `device_layer.gd`,
`device_geometry.gd`, `junction.gd`, `magnetic_lock.gd`, `acoustic_portal.gd`;
`game/src/ai/**` incl. `statetree/**`; `game/src/stealth/**`.
Ground truth read: `extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret*.json`,
`BP_Projectile_SecurityTurret.json`, `GA_SecurityTurret_Fire.json`,
`extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm*.json`,
`.../LightBeam/BP_Detector_LightBeam.json`, `Gameplay/MagicTraps/BP_WardZone_*.json`,
`extracted/json/AI/Controllers/AIC_{GuardBase,Bouncer,Hauntstable,Civilian}.json`,
`AI/Data/DT_ReactionEvents.json`, plus producer output
(`devices_runtime.json`, `hearing.json`, `guard_ai.json`, `guard_behavior.json`).
Severity: P1 = wrong/missing core behaviour shipped; P2 = behaviour drift or
missing authored behaviour with workaround; P3 = cosmetic, debt, or documented
approximation. Read-only audit; no code executed beyond JSON inspection.

Verified against dumps (no finding): turret sight 12 m / ±15° /
MaxAge 5.0 s / AutoSuccess 5.0 m (`TATAISenseConfig_Sight_0`), fire intervals
1.0/0.5/0.33 s (`_difficultyToTuningMap`), alarm delays 2.0/1.0/0.25 s, reset
10 s (`TimeUntilResetAfterTriggering`), CameraViewLight 30°/36°/1100 cm/15/
D1E4FF/bCastVolumetricShadow; projectile FireArrow shaft + MI_MetalCleanA,
4000 cm/s, 10 damage, 30 s InitialLifeSpan; Evil Eye sight rows (base
15/20 m/9°, long-wide 25/30 m/20°) match CDOs; beam 0.5 s trigger / 0.2 s
reset / 0.10 m radius; plate 1.5 s / 0.2 s / 0.45 m / 10 Physical; slow ward
GE 6 s ×0.25 + 50 magic, 1.0 s immunity; guard/civilian sight rows in
`SightModel.AUTHORED_FALLBACK` match AIC dumps; `DT_ReactionEvents` HeavyStim
cap 2 / grace 0.5 s matches `reaction_roles.gd`. Problems below are where the
consumer departs from those dumps or invents numbers.

| Location | Tag | Severity | Evidence | Fix Direction |
|---|---|---|---|---|
| `game/src/ai/statetree/shadow_runner.gd:46-48`, `guard_bindings.gd:197-198`, `guard_ai.gd:1689-1697` | STUB_OR_NOOP | P1 | Default mode is `off`; `guard_bindings.mutates()` is false; guards run the hand FSM (`_move_ai`). The authored 21-tree StateTree (459 states: Lockdown, Revive, Combat, SpottedIntruderReaction…) never drives shipped gameplay; only the experimental writer spike moves NEUTRAL patrol, with no dwell/facing (admitted `writer_spike.gd:23-26`). | Drive guards from the interpreter incrementally (per-subtree cutover behind a flag) or record the FSM as the permanent `PORT_DECISION` and stop claiming StateTree parity. |
| `game/src/devices/alarm_eye.gd:265-271,248-262` (whole file: no rotation writes) | BROKEN | P1 | Detection forward sweeps via `_swivel_offset_rad()` math only. The visible camera mesh is static level geometry and is never rotated, so the perceived cone sweeps invisibly; `_timeToFullyRotateCameraToLookAtTarget = 1.0` (BP_MagicAlarm CDO) is ignored — no tracking rotation exists. Turret rotates its node (`security_turret.gd:798-818`); the eye has no equivalent. | Adopt/rotate the authored camera head under a pivot like the turret head, or at minimum rotate the crimson-spot source; honour the 1.0 s rotate-to-target time. |
| `game/src/ai/guard_ai.gd:2006-2007,2298-2299,2365-2366` vs `1391-1407` | BROKEN | P1 | `_set_state` resets `state_timer = 0.0` unconditionally (1407). Three call sites set `state_timer = 6.0` *before* `_enter_alerted()`: downed-witness (`2006`), `guard_alert` hearing (`2298`), surviving-hit (`2365`). On a real transition the timer is clobbered to 0, so ALERTED drops to SEARCH next frame (1670-1674). Sight path (1655-1656) sets it after, correctly. | Set the timer inside `_enter_alerted()` (single owner) and delete the pre-call assignments. |
| `game/src/devices/ward_zone.gd` (no interact/prompt anywhere) | BROKEN | P1 | Authored `BP_WardZone_Base` CDO carries `WardActivatePrompt`/`WardDeactivatePrompt`, hold 1.5 s (Slow: 1.0 s). Port wards only activate via linked plate/beam `activate_from()`; KF-relevant direct player activation is absent, so an unlinked ward can never be raised by hand. | Add `interactables` group membership, prompts from ST tables, hold-duration gating per variant. |
| `game/src/devices/security_turret.gd:224-225,753-781`; `alarm_eye.gd:102-124,274-297` | BROKEN | P2 | Per-difficulty swivel rows dropped. Turret `_difficultyToSwivelSettingsMap` absolutes are 12/10/8 s by difficulty; consumer uses the variant `_swivelSeconds` at all difficulties (360-rows exception only, 240-253). Evil Eye map is multiplier-based (`UseMultiplierInsteadOfSeconds=true`, swivel ×1.0/0.75/0.5, pause ×1.0/0.66/0.33); consumer hardcodes family 10.0 s / pause root 3.0 s. | Read the difficulty map in `configure()` for both families (absolute rows for turret, multiplier rows for eye). |
| `game/src/devices/security_turret.gd:754,895`; `alarm_eye.gd:275` | UNVERIFIED_PORT_DECISION | P2 | Consumer halves `_swivelAngle` (`amp = angle*0.5`). The `BP_SecurityTurret_90` CDO authors `_swivelAngle = 45.0` while the class name denotes 90 — if the authored field is a half-angle, the 90-variant sweeps 45° total in the port; if total, the name lies. Semantics are nowhere proven from the dump (bytecode only). Same question for the eye's uniform 45°. | Resolve from `TATSecurityTurret` bytecode or placement traces (KF050/051) and pin with a probe; document the ruling either way. |
| `game/src/devices/alarm_eye.gd:314-334,229` | BROKEN | P2 | Alarm stim fires once per sight streak. Authored `AlarmStimRepeatDelay = 10.0` (BP_MagicAlarm CDO) — a continuously-seen player should re-stim every 10 s until sight breaks. | Add a repeat timer while `_alarmed` and sight holds. |
| `game/src/devices/alarm_eye.gd:248-262` | INVENTED_LOGIC | P2 | `_sees()` has no smoke gate (turret `security_turret.gd:658-664`, guard and civilian both gate), ignores authored `NearClippingRadius` 1.5 m, and repurposes `PointOfViewBackwardOffset` (100 cm) as eye *height* (admitted 33-38). A smoke-covered player still trips the eye. | Add the mission smoke gate; use head height for the ray and POV offset only to orient, as `SightModel` does for guards. |
| `game/src/devices/security_turret.gd:216,648` | INVENTED_LOGIC | P2 | Same repurposing: `pov_backward_m` (authored 0.5 m backward offset) becomes sight origin *height* 0.5 m; near-clip 1.5 m ignored. Eye sits low vs the head mesh, so LOS/FOV tests originate below the visible gun. | Origin at head height; apply POV offset along forward only; honour near-clip like `SightModel.frustum_admits`. |
| `game/src/devices/security_turret.gd:608-618` | INVENTED_LOGIC | P2 | Memory tracking aims at the player's *live* `body_aim_point` whenever within 5 m of last-seen, i.e. the gun tracks through occlusion at the true position. Authored `AutoSuccessRangeFromLastSeenLocation` qualifies the *stimulus location*, not live tracking. | Aim at `_last_seen_pos` during memory; live aim only on fresh `can_see()`. |
| `game/src/devices/security_turret.gd:645-665` | BROKEN | P2 | `can_see()` never checks `astral_active`, while guard (`guard_ai.gd:2115`) and civilian (`civilian_npc.gd:621`) treat the astral form as imperceptible (documented PORT_DECISION there). An astral player is shot by turrets but invisible to everyone else. | Apply the same astral gate in turret `can_see()` (and decide beam/plate consistently). |
| `game/src/devices/security_turret.gd:832-851,957-965` | BROKEN | P2 | Authored `_targetLeadingAmount = 0.33`, `_targetDistanceUncertainty = 0.5`, `_trackingRestrictions = 22`, `_trackingAngleRestrictionYaw = 110.0` (CDO) have no consumer. `_aim_at` aims at current position; 360-variant yaw is unclamped (892-896) despite the 110° restriction field. | Implement leading scaled by 0.33 over time-of-flight and the tracking-angle restriction, or record as measured PORT_DECISION with KF evidence. |
| `game/src/devices/security_turret.gd:1012-1023` | STUB_OR_NOOP | P2 | Death drops the lamp but never swaps authored `BrokenMesh`/`BrokenMeshBase` (SM_BoltTurret_Gun_Broken), never plays `DestroyedEvent`, never requests `NS_SecurityTurret_Destruction` (component exists on CDO). | On death: swap broken meshes, play DestroyedEvent, request destruction VFX. |
| `game/src/devices/security_turret.gd:336-416` (no collider built) | BROKEN | P2 | `_build()` creates SpotLight/lamp/cone/head only — authored `Capsule_Body` (BlockAllDynamic) and `NavCollision` sphere (40 cm dynamic obstacle) are absent on the device node, so `take_damage()` (1012) is unreachable via physics unless the static batch collider routes to it (not inspected — see Coverage). Guards also path through turrets. | Build the authored capsule + nav-obstacle sphere on the device; verify static-batch collider does not double-block. |
| `game/src/devices/turret_projectile.gd:279-301` | STUB_OR_NOOP | P2 | Authored `DestroySeconds = 2.0`, `StuckToWallSeconds = 2.0`, `AudioWhizby = Play_Weapon_Crossbow_Whizby` (CDO) all ignored: projectile frees instantly on any hit and never whizzes. Visual persistence of a stuck bolt is missing. | Stick to the hit surface for 2 s before despawn; play the whizby cue at fire. |
| `game/src/ai/civilian_npc.gd:90-97,515-537,695-696` | STUB_OR_NOOP | P2 | `ST_Civilian` (73 states) unimplemented: hand FSM with invented FLEE 6 s / COWER 8 s / CALM 20 s (admitted "port tuning"), no detection meter (admitted 21-25 — instant flee on first sight frame), Light hearing stims ignored entirely (`695`), clue-giving absent (admitted). | Wire `DA_DetectionSettings_Civilian` ramps + `ST_InvestigateStims_Civilian` light branch, or label the FSM a permanent PORT_DECISION in FIDELITY_GAPS. |
| `game/src/ai/civilian_npc.gd:620-625` | INVENTED_LOGIC | P2 | Any `disguise_active` makes the player permanently invisible to civilians — stronger than the guard integrity/viewcone model (`guard_ai.gd:2118-2130,3143-3174`). A tattered disguise at arm's length still reads as nobody. | Gate on proximity/integrity like guards, or cite an authored civilian disguise row. |
| `game/src/ai/guard_ai.gd:2291-2317` | INVENTED_LOGIC | P2 | `guard_alert` hearing returns *before* the `ReactionRoles` cap: every guard in radius investigates one shout. `DT_ReactionEvents` HeavyStim caps investigators at 2 (that is the authored anti-convergence rule the rest of `_hear` honours). | Route guard_alert through `claim_hearing` (Heavy policy) or cite the authored shouting row that bypasses it. |
| `game/src/ai/guard_ai.gd:167-173,1667,175-183` | UNVERIFIED_PORT_DECISION | P2 | 15/45/100 detection thresholds admitted "no UE source"; COMBAT exit at detection ≤ 35.0 (1667) uncited; Godot-only SEARCH state (no authored alertness row, admitted 150-152,1521-1526) carries unconditional decay. The whole meter ladder is retained tuning over authored ramps/decays. | Keep labels; probe KF052/KF065 timing to justify or retune 35.0 and the SEARCH insertion. |
| `game/src/ai/hearing_data.gd:414-425` | UNVERIFIED_PORT_DECISION | P2 | `investigation_point` midpoint-of-band rule is admitted inference from property names (410-413); shipped tree EQS-picks instead. Sound targets behind the guard-side band offset are invented geometry. | Accept as labelled inference; revisit if EQS dump surfaces. |
| `game/src/devices/device_layer.gd:34-36,620-638` | INVENTED_LOGIC | P2 | Flat 10 Hz tick + 60 m cull replaces authored `_significanceThresholds` (both turret and MagicAlarm CDOs: tick intervals 0.0/0.03/0.05/0.1/0.2 s by viewer distance). Hard-mode turret fire interval 0.33 s quantises to 0.4 s at 10 Hz; detector dwell latency up to 100 ms. | Tick by authored significance bands, or tick turrets/detectors at ≥30 Hz near-field. |
| `game/src/devices/device_layer.gd:208-300` | UNVERIFIED_PORT_DECISION | P2 | Spatial dedup drops authored records: turrets <0.3 m same class/basis, vaults <0.5 m per site. Census rationale is documented, but the rule cannot distinguish a true duplicate from two intentionally co-located devices; vault drops are silent (no warning unlike turrets, 279-282). | Fix at the producer (parse_devices) with authored identity; warn on every drop. |
| `game/src/devices/security_beam.gd:102-109` + producer `devices_runtime.json` | PARSER_DEFECT | P2 | Guildhall foyer beams `_17/_18/_20` author `_requirePowerToTrigger = true` with no `_powerSource` in generated data, so they spawn permanently dark/unpowered. Honestly documented in code, but shipped broken-by-data. | Producer must emit the wall-supply wiring (`BP_PowerSupply_Wall_C_*`) from Guildhall_Gameplay; consumer fallback is correct only as a stopgap. |
| `game/src/ai/guard_roster.gd:10-22`; `guard_ai.gd:228-231` | STUB_OR_NOOP | P2 | Roster contract admits "today's spawner passes none": `roster_bucket` stays empty, so `source="unbound"` and KeyHolder/Hauntstable/Bouncer sense profiles + carried key are unreachable in shipped spawns (name heuristic only). | Mission controller must pass the bucket from spawner markers (producer binding), then delete the heuristic. |
| `game/src/ai/nav_steering.gd:13-21,161-190`; `nav_runtime.gd:109-113` | UNVERIFIED_PORT_DECISION | P2 | `TAT2_NAV` defaults off: guards steer straight-line with a chest-height fail-closed ray hold. Authored Recast mesh exists but is unused by default; a SUSPICIOUS guard investigating a point behind a wall freezes until decay. | Default-on once nav bake lands per map, or ship the hold + timeout as a labelled PORT_DECISION. |
| `game/src/devices/security_turret.gd:61-65,932-936` | UNVERIFIED_PORT_DECISION | P3 | `FLICKER_INTERVAL_S = 0.22`, `FLICKER_DIM = 0.35` square-wave toggle. Authored `GetLightFlickerInterval()`/`FlickerLight`/`ToggleLight` exist (CDO functions) but constants live in undumped bytecode; comment (58-60) honestly labels it. Alert crimson `ALERT_COLOR` (81) likewise invented — CDO serialises only D1E4FF on / 00000000 off. | Recover interval/colors from bytecode or KF050/051 frame measurement; keep the PORT_DECISION label until then. |
| `game/src/devices/security_turret.gd:74-78` vs `918-921` | TECH_DEBT | P3 | Header comment claims spot/lamp/cone "all shift to ALERT_COLOR"; code deliberately keeps spot+cone authored idle in every state (921 always sets `CONE_IDLE_COLOR`, swarm #37 note 908-912). Comment contradicts code. | Fix the header comment to match _update_light_state. |
| `game/src/devices/security_turret.gd:997-1005` | UNVERIFIED_PORT_DECISION | P3 | Per-shot spot boost `SPOT_ENERGY + 8.0` for 0.12 s — no authored value; muzzle-flash cue is authored (`NS_SecurityTurret_Shooting`), the energy/timer are not. | Measure KF051 flash or drop to the authored cue only. |
| `game/src/devices/security_turret.gd:35,274-275`; `alarm_eye.gd:23,138-139` | UNVERIFIED_PORT_DECISION | P3 | Breakable health 150 (turret) / 50 (eye) admitted runtime-only; values uncited against `BP_BreakableComponent_Base` (not dumped in this pass). | Dump the breakable CDO health and pin, or keep labelled. |
| `game/src/devices/security_turret.gd:952` | INVENTED_LOGIC | P3 | Turret LOS mask `1\|2\|4\|8` lets a civilian body block turret sight, while guard sight deliberately excludes layer 8 (`guard_ai.gd:2172-2174`, RE-I-09 "civilians are detectable actors, not cover"). Inconsistent cover rules across listeners. | Align masks deliberately (UE AOE trace for turret) and document. |
| `game/src/devices/alarm_eye.gd:397,391-392`; `213` | UNVERIFIED_PORT_DECISION | P3 | Crimson spot 32° / energy 4.5 vs authored OuterConeAngle 10° / LightIntensity 20 (CDO) — comment admits KF29 approximation (394-396). Flash pulse `1.5 + sin(t*18)` (213) wholly invented. | Keep APPROX_LIGHT label; measure KF29 wash angle from footage. |
| `game/src/devices/alarm_eye.gd:421-426` | UNVERIFIED_PORT_DECISION | P3 | `trigger_alarm()` 6.0 s lockdown hold invented (admitted PORT_DECISION HL-3, 62-64). Acceptable but uncited to any authored timer. | Tie to the Kismet lockdown duration when recovered. |
| `game/src/devices/security_beam.gd:135-143,286-308` | TECH_DEBT | P3 | Authored capsule Area3D is built and monitored but `tick()` uses only the analytic segment test; no overlap handler exists. Dead collision shape per beam. Also `MaxDistanceToFireBeam` (50 m CDO) never consumed. | Delete the capsule or make it the proximity path; consume or drop max-distance. |
| `game/src/devices/pressure_plate.gd:17-26,130-160` | TECH_DEBT | P3 | Comment claims visuals match `plate_extent_cm = [45,45,3]`; built frame/pad are 0.92/0.82 m — ~2× the authored 0.45 m plate. Colors/depth invented (KF090 labelled). | Size from metric extent; relabel invented dressing. |
| `game/src/devices/ward_zone.gd:478-489` | BROKEN | P3 | Fallback branch sets raw `speed_multiplier` with no expiry if the target lacks `apply_ward_slow` — a permanent slow. Player implements the method today, so latent only. | Remove the fallback or route through a timed contract. |
| `game/src/ai/reaction_roles.gd:93-98` | INVENTED_LOGIC | P3 | Policy routes by severity only: Footstep.Running is Heavy severity in `hearing.json`, so it gets HeavyStim grace 0.5 s; authored `FootstepStim_Running` row grace is 0.0 (file header 7-8). Cap (2) coincides; grace does not. | Route by stim row (FootstepStim* → grace 0) before severity. |
| `game/src/ai/guard_ai.gd:1797,1879,2001` | TECH_DEBT | P3 | `claim_combat` + `prune` run every combat frame (counter spam, registry churn); downed-witness event ids synthesized as `0x40000000 + instance_id % …` in a separate id space from NoiseBus's counter — collision-safe only by offset convention. | Claim on role-relevant changes only; allocate witness ids from `ReactionRoles.next_event_id()`. |
| `game/src/ai/hearing_occlusion.gd:33-43,540-557` | UNVERIFIED_PORT_DECISION | P3 | Binary portal model admitted (no attenuation in dump). Invented constants: door gate 1.6 m, extent margin 0.1 m, advance 0.05 m, 8 passes. `closed_door_at` rebuilds door AABBs uncached per crossing. | Cache door AABBs per swing-state change; constants stay labelled. |
| `game/src/devices/device_geometry.gd:23-27` | TECH_DEBT | P3 | `transform_from_record` silently discards record scale (comment: always [1,1,1] by design). A future scaled device flattens without a warning. | Apply scale or assert/warn when scale ≠ 1. |
| `game/src/ai/statetree/guard_bindings.gd:40` ; `events.gd:65` | TECH_DEBT | P3 | Stale docs: guard_bindings claims "16 of 17 tags… one live emitter" but `events.gd` EMITTERS now lists 6 (#442). events.gd cites `guard_ai._set_alertness`; actual function is `_set_state` (`guard_ai.gd:1391`). | Update both comments to the 6-emitter census and `_set_state`. |
| `game/src/stealth/light_probe.gd:198,211` | UNVERIFIED_PORT_DECISION | P3 | Ambient floor 0.08 hardcoded "Kilcairn night" for all maps; directional contribution clamped `energy*0.25 ≤ 0.35` uncited. Curves themselves are authored (138-152 ✓). | Per-map ambient from weather preset; cite or measure the directional cap. |
| `game/src/ai/sight_model.gd:110-115` | UNVERIFIED_PORT_DECISION | P3 | `EYE_HEIGHT_M = 1.5`, `TARGET_HEIGHT_M = 1.0` admitted non-authored (UE eye socket not in dump). All frustum/LOS geometry inherits this offset. | Accept labelled; could derive from guard capsule (2.36 m). |
| `game/src/ai/nav_runtime.gd:56-58` | UNVERIFIED_PORT_DECISION | P3 | `DOOR_OPEN_DEG = 70` door-link threshold uncited vs authored `GA_NavLink_*` semantics; endpoints ±2.2 m / snap 2.5 m are spike-measured (documented 50-55). | Cite navlink ability open-angle or label as spike tuning. |
| `game/src/devices/junction.gd:49-51`, `magnetic_lock.gd:51-52`, `acoustic_portal.gd:53-54` | STUB_OR_NOOP | P3 | Data-only pass-through nodes (honest, producer-declared). Junction power-graph behaviour and magnetic-lock vault coupling do not exist; if a producer later emits records they silently no-op. | Keep census-only but warn once per family at spawn. |

## Coverage

Fully read (line-by-line): `security_turret.gd` (1085), `turret_projectile.gd`
(305), `alarm_eye.gd` (465), `security_beam.gd` (356), `ward_zone.gd` (512),
`pressure_plate.gd` (305), `noise_alarm.gd` (126), `power_source.gd` (139),
`device_layer.gd` (685), `device_geometry.gd` (123), `junction.gd`,
`magnetic_lock.gd`, `acoustic_portal.gd`, `sight_model.gd` (281),
`hearing_data.gd` (628), `hearing_occlusion.gd` (569), `reaction_roles.gd`
(267), `ranged_attack.gd` (169), `nav_steering.gd` (251), `nav_runtime.gd`
(812), `guard_roster.gd` (268), `guard_carried_item.gd` (28), `guard_ai.gd`
(3180), `civilian_npc.gd` (798), `light_probe.gd` (310), `noise_bus.gd` (126),
`surface_resolver.gd` (392), `statetree/shadow_runner.gd` (336),
`statetree/events.gd` (147), `statetree/writer_spike.gd` (208).

Partially read: `statetree/interpreter.gd` 1-800 of 1136, `statetree/tree_model.gd`
1-350 of 969, `statetree/guard_bindings.gd` 1-350 of 648,
`statetree/bindings.gd` 1-200 of 394, `devices/goo_pipe.gd` 1-200 of 392,
`devices/vine_lock.gd` 1-150 of 288.

NOT INSPECTED (no claim made): `statetree/coverage.gd`, `statetree/trace.gd`,
tail of interpreter/tree_model/guard_bindings/bindings; `devices/vault_door.gd`
(465 lines — outside this domain's named scope except device_layer dedup);
`goo_pipe.gd`/`vine_lock.gd` tails; `DA_DetectionSettings` ramp rows behind
`guard_ai.gd:131-136` (constants taken as cited, not re-dumped);
`BP_BreakableComponent_Base` health values; `BP_MagicAlarm_LongRange_FTUE`
difficulty map (FTUE 0.25 s base × generic multipliers = 0.125 s on Normal is
producer behaviour, unverified here); `CT_Melee_RangedAttackDamage` curve dump;
`mission_controller.gd` spawner bucket passing; level_loader turret/beam static
colliders (turret damage routing claim is therefore scoped to the device node);
`vfx_manager.gd` record/spawn contracts used by turret/projectile/ranged;
KF050/KF051/KF052/KF061 stills (filenames only — images not opened) and the
reference video (not played).

## Systemic clusters

1. **Authored StateTree is documentation, not runtime.** 21 trees / 459 states
   are parsed, interpolated in shadow-only mode, and default-off; the hand FSM
   reimplements fragments (patrol, suspicion, combat roles) with its own
   invented ladder (15/45/100, SEARCH state, 35.0 combat exit). Every fix in
   this area risks double-maintaining two AIs.
2. **Vision-perception devices share a base-class shape the port flattens.**
   Turret and Evil Eye both derive from `TATVisionPerceptionDevice` in UE
   (graded `ETATVisionPerceptionDeviceState`, swivel/tracking/flicker/lockdown
   semantics in bytecode). The port implements each device separately with
   local pseudo-states, so the same authored field (swivel seconds, POV offset,
   alarm delay) is interpreted three different ways — including dropped
   difficulty scaling in both.
3. **Difficulty maps are read selectively.** Fire intervals and alarm delays
   honour difficulty; swivel/pause/reset rows do not (except the turret-360
   special case). Hard mode is systematically wrong for device patrol speed.
4. **Honest labelling is uneven.** Many inventions are explicitly labelled
   PORT_DECISION/HARD_LIMIT (good), but several shipped comments contradict the
   code they sit on (turret cone header, plate extent, guard_bindings emitter
   census) — the labels themselves need an audit pass.
5. **Producer gaps become silent consumer behaviour.** Missing beam power
   wiring and unbound roster buckets both degrade to dark devices / heuristic
   guards with only code comments recording it; no gate fails.

## Top 5

1. **StateTree does not drive guards** (P1, `shadow_runner.gd:48`) — 459 authored states are shadow-traced only; the FSM is the shipped AI.
2. **Evil Eye camera never rotates** (P1, `alarm_eye.gd`) — detection cone sweeps invisibly; no head pivot, no 1.0 s rotate-to-target.
3. **`_enter_alerted` timer clobber** (P1, `guard_ai.gd:2006,2298,2365` vs `1407`) — three call sites lose their 6 s ALERTED hold on transition.
4. **Ward direct activation missing** (P1, `ward_zone.gd`) — authored Activate/Deactivate prompts (1.5 s hold) have no port interact.
5. **Difficulty swivel scaling dropped + half-angle ambiguity** (P2, turret/eye `configure()`) — authored per-difficulty swivel rows unused; `_swivelAngle` halving unverified against the 90-variant CDO.

## Final residue pass

Method: read `game/src/ai/statetree/coverage.gd` (343 lines) and
`game/src/ai/statetree/trace.gd` (217) in full — the two files the original
Coverage section listed as NOT INSPECTED — plus targeted reads of their
consumers (`shadow_runner.gd` attach/coverage paths, `bindings.gd`
`param_source`/`AUTHORED_RECORD_PATHS`, `guard_bindings.gd` `VACUOUS_TASKS`
and `declaration`, `events.gd` census header) and test pins in
`test_w9p4_statetree.gd`, `test_w10_runtime.gd`, `probe_statetree_shadow.gd`.
No StateTree claim from the original report is re-litigated here except where
these two files change its evidence base.

| Location | Tag | Severity | Evidence | Fix Direction |
|---|---|---|---|---|
| `game/src/ai/statetree/coverage.gd:249-258` vs `bindings.gd:261-287,65-72` | BROKEN | P2 | Parity classification has a hole: `param_source()` returns `bound-port-fallback` for synthetic port records (the 6x6 m patrol square, `bindings.gd` header), but `_parity()` only special-cases `bound-authored-record` (runtime-fed) and `bound-unknown`/`ref-access`/`inherited` (unknown); everything else falls through to `PARITY_AUTHORED`. A value the port invented from a fallback record is therefore counted as authored data parity and excluded from `blind`, inflating `fully_parity_covered` logic (116). | Map `bound-port-fallback` to a non-authored parity (unknown or its own bucket) and add a coverage fixture with a fallback-bound instance. |
| `game/src/ai/statetree/coverage.gd:89-116,179-246` | TECH_DEBT | P3 | Coverage algebra is sound and honestly scoped (structural vs data parity separated at 5-27, recomputed from payload each run, vacuous tree named at 50-74 with a measured-state mismatch guard at 133-135; test pins `fully_covered == [ST_Subtree_IntruderNoLongerSuspicious]` and empty parity list). Weakness: per-instance `covered` trusts `bindings.covers()` wholesale, and the vacuous task set (`guard_bindings.gd:164-177`, 12 tasks incl. both focus tasks and all voice-line tasks) completes SUCCEEDED with no effect, so "covered" still means "handler exists", including handlers that do nothing — by design, but any future cutover quoting `fully_covered_trees` without the vacuous qualifier repeats the original systemic cluster 1 error. | Keep the algebra; bar the bare number from reports/gates (require `vacuous_trees` alongside) in the shadow probe output. |
| `game/src/ai/statetree/coverage.gd:320-343` | TECH_DEBT | P3 | `summary_line()` emits status counts `implemented/mapped/unsupported` from declaration tables, not from measured execution, and the one-line format is what probes/tests quote. Combined with the emitter census (authored 17 tags / 92 gates measured in `events.gd`, 6 live emitters), the line can read as runtime coverage when mode is off/shadow (original P1 stands: `shadow_runner.gd:46-48` default off, `mutates()` false). | Label the line `DECLARED` (vs measured trace counts) or gate it on an active shadow run. |
| `game/src/ai/statetree/trace.gd:113-141,79-93` | STUB_OR_NOOP | P3 | Trace sink is well-bounded (ring 8192, file caps 8192 rows / 16 MiB, `file_dropped` counted, one capped line) and `test_w10_runtime.gd` pins the D6 cap. Residual gaps: rows are kept from the START of a run only (first 8192, ring never wraps), so a long mission trace silently loses all late behaviour while `summary()` still reports clean kind histograms over the truncated prefix; `configure()` failure warns but `push()` then proceeds ring-only with no durable signal in `summary()` (`path` set, no open-failed flag); `close()` is called via `reset_shared()` (shadow_runner cleanup) but a process exit without cleanup can lose up to 63 unflushed rows. | Mark truncation in `summary()` (already has `dropped`/`file_dropped`; add `truncated` derived flag) and an `open_failed` field; flush on `NOTIFICATION_WM_CLOSE`. |
| `game/src/ai/statetree/trace.gd:59-70,196` consumer `shadow_runner.gd:196` | TECH_DEBT | P3 | Shared process-wide sink is correct for shadow ordering, but `Trace.shared()` loads the script by path string (`load("res://src/ai/statetree/trace.gd")`) while every other consumer preloads the `Trace` const — a second script instance identity if the resource cache ever differs, and env config (`TAT2_STATETREE_TRACE`) is read only on first `shared()` call. | Preload via the const; read env in `configure()` callers (shadow attach) instead of lazily. |

No other defects found in the two files: `coverage.gd` counting (per-tree
instances, blind flags, event census delegation, VACUOUS mismatch guard) and
`trace.gd` row shaping/summary are internally consistent with their headers
and test pins; the original report's StateTree P1 (default-off shadow mode,
FSM is shipped AI) is confirmed, not softened, by this read.

## Final Coverage

- Read in full this pass: `game/src/ai/statetree/coverage.gd` (343),
  `game/src/ai/statetree/trace.gd` (217). Read targeted ranges: 
  `shadow_runner.gd` (library/attach/start/coverage, incl. lines 140-219 and
  const block), `bindings.gd` header/`param_source`/`AUTHORED_RECORD_PATHS`/
  `declaration`, `guard_bindings.gd` `VACUOUS_TASKS`/`declaration`/`task_enter`
  dispatch, `events.gd` header + emitter table; grepped test pins across
  `test_w9p4_statetree.gd`, `test_w10_runtime.gd`, `probe_statetree_shadow.gd`.
- Still unverified, with precise blockers: tails of `interpreter.gd`
  (801-1136), `tree_model.gd` (351-969), `guard_bindings.gd` (351-648),
  `bindings.gd` (201-394) from the original pass remain unread — only the
  ranges above were needed for the coverage/trace questions and the tails
  were not opened this pass; `vault_door.gd` (465) still unread;
  `goo_pipe.gd`/`vine_lock.gd` tails still unread; `DA_DetectionSettings`
  ramp rows, `BP_BreakableComponent_Base` health, `BP_MagicAlarm_LongRange_FTUE`
  difficulty map, `CT_Melee_RangedAttackDamage` curve, mission spawner bucket
  passing, level-loader static colliders for turret damage routing, and
  `vfx_manager.gd` spawn contracts remain uninspected exactly as listed in the
  original NOT INSPECTED block; KF050/KF051/KF052/KF061 stills and the
  reference video remain unopened.
