# 06 — Post-rewrite audit: turrets, Evil Eyes, NPC AI, StateTree, stealth

Branch `rewrite`, HEAD `18d721b8` (base `db3ee7f2`). Read-only audit; no
make/Godot/gates run. Method: Depth-1 lead verification of every
`docs/REWRITE_SUMMARY.md` claim in scope + re-check of the
`docs/audit_line_by_line/06_turrets_evileyes_npcs.md` rows against live
code. Three Depth-2 leaf workers were fanned out (devices / AI+StateTree /
stealth+producers+tests). All three scopes are now covered: AI+StateTree
leaf (21/21 files, 11,869 lines) merged in the leaf-2 section,
stealth/producers/tests leaf in the leaf-3 section, and the devices
scope closed by Depth-1 lead reads in the devices-closure section, plus the devices
leaf's late return (16/16 files, 5,512 lines) merged in the leaf-1
section with lead corrections where leaf claims were overstated. Rows
in the first section are Depth-1-verified; leaf rows are
Depth-2-verified against live code + dumps.

## REWRITE_SUMMARY claim verdicts

| Claim | Verdict |
|---|---|
| Timer clobber fixed (#453) | ✅ VERIFIED — `_enter_alerted()` owns the 6.0 s hold after the transition (`guard_ai.gd:1543-1552`); pre-call assignments deleted. Remaining `state_timer = 6.0` sites (1794, 1799, 2647, 2724) are all post-transition. |
| StateTree shadow-only `PORT_DECISION` (#442) | ✅ VERIFIED in code — `guard_ai.gd:5-12` header; `shadow_runner.gd:107-113` default `off`; no consumer of `ShadowRunner`/`WriterSpike` anywhere in `game/src` outside `statetree/`; `coverage.gd:256-260` no longer counts `bound-port-fallback` as parity. Caveat: row F3 below. |
| Evil Eye rotates (#453) | ✅ VERIFIED (sweep) — `alarm_eye.gd:224` `rotation.y = _base_yaw + _swivel_offset_rad()`; `_forward()` (280ff) reconstructs base basis. Rotate-to-target 1.0 s still unimplemented (admitted in summary) — row F4. |
| Ward direct activation (#453) | ✅ VERIFIED — `ward_zone.gd:177` joins `interactables`; prompts/holds at 111-115, 421-438 (Base 1.5 s, Slow 1.0 s). |
| Turret flicker authored | ✅ VERIFIED — `security_turret.gd:62-80`: Warning 0.2 s / Triggered 0.1 s binary, authored colours; old 0.22 s/0.35-dim model gone. |
| Turret projectile lifetimes | ✅ VERIFIED — `turret_projectile.gd:36-37` `DESTROY_SECONDS=2.0`, `STUCK_TO_WALL_SECONDS=2.0`, used at 259, 310-312. |
| Turret `starts_on` coalesce (#428) | ❌ NOT FIXED — see F1. Not mentioned in REWRITE_SUMMARY. |

## Findings (still present on HEAD)

`game/src/devices/security_turret.gd:275,283 | BROKEN | P1 | Evidence: `starts_on = true if so_v == null` (275) and final fallback `starts_on = true` (283) — a null/absent `starts_on` coalesces to ON. Producer `tools/parse_devices.py:2484-2490` explicitly leaves `params.starts_on` null and warns "the runtime fallback applies". Issue #428 (base turrets with null starts_on coalesce to invented ON) is therefore still live; REWRITE_SUMMARY does not mention #428. UE5: `State.bIsOn` is the authored source (consumer line 279 handles it); the null case has no authored ON. | Fix: default the null/absent case to the variant metric only, else OFF (or fail loud), and emit `starts_on` for every turret variant in parse_devices.py.`

`game/src/devices/security_turret.gd:608-618 (prior-audit lines; re-verify) | INVENTED_LOGIC | P2 | Evidence: prior audit 06 row — memory tracking aims at live `body_aim_point` within 5 m of last-seen (gun tracks through occlusion at true position); authored `AutoSuccessRangeFromLastSeenLocation` qualifies the stimulus location, not live tracking. CONFIRMED live in Devices closure (security_turret.gd:625-634). UNVERIFIED — NEEDS UE5 DUMP recheck. | Fix: aim at `_last_seen_pos` during memory; live aim only on fresh `can_see()`.`

`game/src/devices/security_turret.gd (no `astral` reference in file) | BROKEN | P3 | Evidence: `grep astral security_turret.gd` returns zero hits, while guard (`guard_ai.gd:2257` PORT_DECISION astral invisibility) and civilian gate astral form. CORRECTION (leaf-1): `astral_active` is never set true on HEAD (REWRITE_SUMMARY: deleted/inert save-compat), so the inconsistency is currently inert — downgraded P2→P3. | Fix: apply the same astral gate in turret `can_see()` for consistency when/if astral is restored.`

`game/src/devices/security_turret.gd:1031-1043 | STUB_OR_NOOP | P2 | Evidence: `take_damage()` on death only clears flags/lights (`alive=false`, stop loop) — no `BrokenMesh`/`BrokenMeshBase` swap, no `DestroyedEvent`, no `NS_SecurityTurret_Destruction` (grep: zero hits). Authored CDO components exist per prior audit. | Fix: on death swap authored broken meshes, play DestroyedEvent, request destruction VFX.`

`game/src/devices/security_turret.gd:336-416 (prior lines) | BROKEN | P2 | Evidence: `_build()` creates SpotLight/lamp/cone/head only; grep for `CapsuleShape|NavCollision|SphereShape` in file: zero hits. Authored `Capsule_Body` (BlockAllDynamic) + 40 cm nav-obstacle sphere absent, so `take_damage()` is unreachable via physics unless the static batch collider routes to it (not inspected). Guards path through turrets. | Fix: build authored capsule + nav sphere on the device; verify static-batch collider does not double-block.`

`game/src/devices/security_turret.gd:832-851,957-965 (prior lines) | BROKEN | P2 | Evidence: authored `_targetLeadingAmount=0.33`, `_targetDistanceUncertainty=0.5`, `_trackingRestrictions=22`, `_trackingAngleRestrictionYaw=110°` have no consumer (grep: zero hits this pass); `_aim_at` aims at current position; 360-variant yaw unclamped. grep-confirmed absence in Devices closure; exact aim lines not re-read. | Fix: implement lead scaled 0.33 over time-of-flight + yaw restriction, or record measured PORT_DECISION with KF evidence.`

`game/src/devices/security_turret.gd:216,648 (prior lines) | INVENTED_LOGIC | P2 | Evidence: `pov_backward_m` (authored 0.5 m backward offset) repurposed as sight-origin height; near-clip 1.5 m ignored. Prior-audit row; eye twin confirmed in Devices closure. | Fix: origin at head height; POV offset along forward only; honour near-clip like `SightModel.frustum_admits`.`

`game/src/devices/alarm_eye.gd:261-278 | BROKEN | P2 | Evidence: `_sees()` checks range/FOV/LOS only — no smoke gate (turret and guard both gate smoke), no authored `NearClippingRadius` 1.5 m check. A smoke-covered player still trips the eye. Verified live this pass. | Fix: add mission smoke gate + near-clip honouring, matching guard/turret contracts.`

`game/src/devices/alarm_eye.gd:314-334 (prior lines) | BROKEN | P2 | Evidence: prior audit — alarm stim fires once per sight streak; authored `AlarmStimRepeatDelay = 10.0` (BP_MagicAlarm CDO) requires re-stim every 10 s while sight holds. No repeat timer found by grep (`_alarmed` set/clear only). | Fix: add repeat timer while `_alarmed` and sight holds.`

`game/src/devices/alarm_eye.gd:224 (rotation present) vs CDO `_timeToFullyRotateCameraToLookAtTarget = 1.0` | STUB_OR_NOOP | P2 | Evidence: sweep rotation now exists (verified), but rotate-to-target tracking does not — REWRITE_SUMMARY itself admits "Rotate-to-target 1.0 s remains unimplemented (recorded)". The eye sweeps but never turns to face a detected player. | Fix: implement tracked rotation toward target at the authored 1.0 s rate, or keep the recorded-gap label in FIDELITY_GAPS.`

`game/src/devices/security_beam.gd:102-109 | PARSER_DEFECT | P2 | Evidence: comment (103-104) admits Guildhall foyer beams author `_requirePowerToTrigger=true` with NO `_powerSource` in generated data → spawn permanently dark/unpowered (issue #415 family). Honestly documented, shipped broken-by-data. | Fix: producer must emit wall-supply wiring (`BP_PowerSupply_Wall_C_*`) from Guildhall_Gameplay.`

`game/src/devices/device_layer.gd:36,253-258 | INVENTED_LOGIC | P2 | Evidence: flat cull `CULL_DISTANCE_M = 60.0` (36) and flat tick replace authored `_significanceThresholds` (0.0/0.03/0.05/0.1/0.2 s by distance); spatial dedup (`TURRET_DUP_RADIUS_M=0.3`, 258) drops authored records and cannot distinguish true duplicates from co-located devices; vault drops silent. Prior-audit rows, constants confirmed live; tick-rate semantics closed in leaf/closure sections. | Fix: tick by authored significance bands (or ≥30 Hz near-field); fix dedup at producer with authored identity and warn on every drop.`

`game/src/ai/guard_ai.gd:2462-2474 | INVENTED_LOGIC | P2 | Evidence: `guard_alert` hearing branch returns at 2474 BEFORE `ReactionRoles.claim_hearing` (2484) — every guard in radius investigates one shout, bypassing the authored HeavyStim investigator cap of 2 (`DT_ReactionEvents`) that every other path honours. Comment at 2460-2461 cites the StateTree shout subtree but no authored row bypassing the cap is cited. Verified live this pass. | Fix: route guard_alert through `claim_hearing` (Heavy policy) or cite the authored shouting row that bypasses it.`

`game/src/ai/guard_ai.gd:167-193 (prior lines) | UNVERIFIED_PORT_DECISION | P2 | Evidence: 15/45/100 detection thresholds admitted "no UE source"; COMBAT exit at detection ≤35.0 (1793) uncited; Godot-only SEARCH state carries unconditional decay. Whole meter ladder is retained tuning over authored ramps. UNVERIFIED — NEEDS KF052/KF065 timing probe. | Fix: probe KF052/KF065 timing to justify or retune 35.0 and the SEARCH insertion; keep labels.`

`game/src/ai/civilian_npc.gd:94-96,623 | STUB_OR_NOOP | P2 | Evidence: invented FLEE 6 s / COWER 8 s / CALM 20 s constants live (94-96); `ST_Civilian` (73 states) unimplemented, no detection meter, Light hearing stims ignored, clue-giving absent (issue #423); any `disguise_active` = permanent invisibility at 623, stronger than the guard integrity model. Verified constants live this pass. | Fix: wire `DA_DetectionSettings_Civilian` ramps + light-branch investigate, or label the FSM a permanent PORT_DECISION in FIDELITY_GAPS; gate disguise on proximity/integrity.`

`game/src/ai/guard_roster.gd:21,121,187-191 | STUB_OR_NOOP | P2 | Evidence: roster contract admits spawner passes no bucket → `source="unbound"` (`unbound_row`, 229-232); KeyHolder/Hauntstable/Bouncer sense profiles + carried key unreachable in shipped spawns (name heuristic only). Verified live this pass. | Fix: mission controller passes bucket from spawner markers (producer binding); delete the heuristic.`

`game/src/ai/nav_runtime.gd:2,109-113 | UNVERIFIED_PORT_DECISION | P2 | Evidence: `TAT2_NAV` default off (2, 112) — guards steer straight-line with chest-height fail-closed ray hold; authored Recast mesh unused by default; a SUSPICIOUS guard investigating behind a wall freezes until decay. | Fix: default-on once nav bake lands per map, or ship hold+timeout as labelled PORT_DECISION.`

`game/src/ai/hearing_data.gd:410-425 (prior lines) | UNVERIFIED_PORT_DECISION | P2 | Evidence: `investigation_point` midpoint-of-band rule admitted inference from property names; shipped tree EQS-picks instead. UNVERIFIED — NEEDS UE5 DUMP. | Fix: accept as labelled inference; revisit if EQS dump surfaces.`

`game/src/ai/reaction_roles.gd:93-98 (prior lines) | INVENTED_LOGIC | P2 (prior P3) | Evidence: policy routes by severity only — Footstep.Running is Heavy severity so gets HeavyStim grace 0.5 s; authored `FootstepStim_Running` grace is 0.0. Cap coincides, grace does not. | Fix: route by stim row (FootstepStim* → grace 0) before severity.`

`game/src/stealth/light_probe.gd:198,211 (prior lines) | UNVERIFIED_PORT_DECISION | P2 (prior P3) | Evidence: ambient floor 0.08 hardcoded "Kilcairn night" for all maps; directional clamp `energy*0.25 ≤ 0.35` uncited (curves themselves authored ✓). | Fix: per-map ambient from weather preset; cite or measure the directional cap.`

`game/src/ai/sight_model.gd:110-115 (prior lines) | UNVERIFIED_PORT_DECISION | P2 (prior P3) | Evidence: `EYE_HEIGHT_M=1.5`, `TARGET_HEIGHT_M=1.0` admitted non-authored; all frustum/LOS geometry inherits the offset. | Fix: accept labelled; could derive from guard capsule (2.36 m).`

`game/src/devices/ward_zone.gd:478-489 (prior lines) | BROKEN | P2 (prior P3) | Evidence: fallback sets raw `speed_multiplier` with no expiry if target lacks `apply_ward_slow` — permanent slow; latent (player implements it today). | Fix: remove fallback or route through a timed contract.`

`game/src/devices/security_turret.gd:952 (prior lines) | INVENTED_LOGIC | P2 (prior P3) | Evidence: turret LOS mask `1|2|4|8` lets a civilian body block turret sight while guard sight deliberately excludes layer 8 ("civilians are detectable actors, not cover"). Inconsistent cover rules. | Fix: align masks deliberately (UE AOE trace for turret) and document.`

`game/src/devices/security_turret.gd:997-1005 (prior lines) | UNVERIFIED_PORT_DECISION | P2 (prior P3) | Evidence: per-shot spot boost `SPOT_ENERGY + 8.0` for 0.12 s — muzzle-flash cue authored, energy/timer not. | Fix: measure KF051 flash or drop to authored cue only.`

`game/src/devices/alarm_eye.gd:391-397,213,421-426 (prior lines) | UNVERIFIED_PORT_DECISION | P2 (prior P3) | Evidence: crimson spot 32°/energy 4.5 vs authored OuterConeAngle 10°/intensity 20 (KF29 approximation, admitted); flash pulse `1.5 + sin(t*18)` invented; `trigger_alarm()` 6.0 s lockdown hold invented (PORT_DECISION HL-3). | Fix: keep APPROX_LIGHT label; measure KF29 wash; tie lockdown to recovered Kismet duration.`

`game/src/devices/security_beam.gd:135-143,286-308 (prior lines) | TECH_DEBT | P2 (prior P3) | Evidence: authored capsule Area3D built+monitored but `tick()` uses only analytic segment test — dead collision shape per beam; `MaxDistanceToFireBeam` (50 m CDO) never consumed. | Fix: delete capsule or make it the proximity path; consume or drop max-distance.`

`game/src/devices/pressure_plate.gd:17-26,130-160 (prior lines) | TECH_DEBT | P2 (prior P3) | Evidence: comment claims visuals match `plate_extent_cm=[45,45,3]`; built frame/pad are 0.92/0.82 m (~2× authored). | Fix: size from metric extent; relabel invented dressing.`

`game/src/devices/device_geometry.gd:23-27 (prior lines) | TECH_DEBT | P2 (prior P3) | Evidence: `transform_from_record` silently discards record scale. | Fix: apply scale or assert/warn when ≠ 1.`

`game/src/ai/statetree/guard_bindings.gd:40; events.gd:65 (prior lines) | TECH_DEBT | P2 (prior P3) | Evidence: stale docs — "16 of 17 tags/one live emitter" vs events.gd now listing 6 emitters (#442); events.gd cites nonexistent `guard_ai._set_alertness` (actual `_set_state`). Confirmed in leaf-2 section.| Fix: update both comments to the 6-emitter census and `_set_state`.`

`game/src/ai/hearing_occlusion.gd:33-43,540-557 (prior lines) | UNVERIFIED_PORT_DECISION | P2 (prior P3) | Evidence: binary portal model admitted; invented constants (door gate 1.6 m, margin 0.1 m, advance 0.05 m, 8 passes); `closed_door_at` rebuilds door AABBs uncached per crossing. | Fix: cache door AABBs per swing-state change; constants stay labelled.`

`game/src/devices/junction.gd:49-51; magnetic_lock.gd:51-52; acoustic_portal.gd:53-54 (prior lines) | STUB_OR_NOOP | P2 (prior P3) | Evidence: data-only pass-through nodes (honest, producer-declared); junction power-graph and magnetic-lock vault coupling absent — future producer records would silently no-op. | Fix: keep census-only but warn once per family at spawn.`

Additional P3-carried prior rows not re-verified this pass (closed in leaf/closure sections, do not treat as re-confirmed): turret swivel half-angle semantics (754,895; eye 275) UNVERIFIED_PORT_DECISION; breakable health 150/50 UNVERIFIED_PORT_DECISION; header-comment-vs-code contradiction on alert light shift TECH_DEBT; guard claim/prune per-frame spam + witness id space TECH_DEBT; nav_runtime DOOR_OPEN_DEG=70 UNVERIFIED_PORT_DECISION.

## Verified clean (no finding)

- Timer single-owner fix, StateTree PORT_DECISION + default-off + coverage honesty, Evil Eye sweep rotation + `_forward()` basis reconstruction, ward direct activation, turret flicker authored constants/colours, turret projectile Destroy/Stuck 2.0 s lifetimes — all verified live on HEAD (see claim table).
- Turret per-difficulty swivel table: PARTIALLY read — difficulty table consulted only for 360-variant rows with seconds<=0 (`security_turret.gd:253-268`); non-360 per-instance seconds and pause/reset never difficulty-scaled. CORRECTED by leaf-1 (see leaf-1 section); earlier "fixed" claim withdrawn.
- REWRITE_SUMMARY's "Verified-solid preserved" list corroborated at headline level for scope files (beam transform, swinging-door untouched here).
- No `.skip(`/`.only(` found in domain test files spot-checked this pass; full sweep completed in leaf-3 section (no skip/only/xit found).

## Leaf-2 findings — AI / StateTree (Depth-2 verified, merged post-compile)

`game/src/ai/guard_ai.gd:2462-2472 | INVENTED_LOGIC | P1 | Evidence: guard_alert branch returns before ReactionRoles.claim_hearing (:2484) — every guard in the 12–14 m shout radius enters ALERTED uncapped. UE DT_ReactionEvents HeavyStim caps Investigator at 2 / grace 0.5 s (dump-verified); prior-06 P2 STILL PRESENT. | Fix: route guard_alert through claim_hearing Heavy policy, or cite the authored shout row that bypasses it.` (Depth-1 P2 row above upgraded to P1 by leaf evidence.)

`game/src/ai/reaction_roles.gd:221-224,137-141 | BROKEN | P1 | Evidence: prune deletes combat events at CHASER_GRACE_S+1000; next claim_combat recreates a fresh event (opened_ms=now) — the 1-chaser/5 s registration cap reopens every ~6 s forever mid-fight (NEW, worsened by per-frame prune guard_ai.gd:1924). UE Combat row: Chaser max 1, grace 5.0, EndEventWhenNoConditionalRolesAssigned=false. | Fix: never prune a combat event while any claim exists; expire only on target loss/release.`

`game/src/ai/guard_ai.gd:2141,2149-2160 + reaction_roles.gd:214-220 + guard_ai.gd:3394-3396 | BROKEN | P2 | Evidence: downed-witness ids 0x40000000+instance_id in a separate space from NoiseBus/next_event_id; prune exempts vision.guard_downed forever (leak per body, survives recovery); cleanup_static_caches (mission_controller.gd:7387) never calls ReactionRoles.reset() — registries leak across missions. | Fix: allocate witness ids via next_event_id(), release on recovery, call reset() in teardown.`

`game/src/ai/guard_ai.gd:357-358,2052-2053 + ranged_attack.gd:118-119 | BROKEN | P2 | Evidence: _accuracy_age_s=0.0 on every shot, never incremented (grep-verified); RangedAttack.stacks_after_age has zero callers — authored 10 s GE_Melee_RangedAttack_AccuracyStack window never expires stacks. | Fix: age in _physics_process and expire via stacks_after_age, or delete dead bookkeeping.`

`game/src/ai/guard_ai.gd:1730-1732,1924,2482 | TECH_DEBT | P2 | Evidence: every guard prunes the global registry every 0.25 s AND every combat frame AND every accepted hearing — N guards × redundant global scans; claim_combat re-asked every combat frame. | Fix: single prune owner (mission tick); claim only on role-relevant changes.`

`game/src/ai/guard_ai.gd:1993-2001,2007 | TECH_DEBT | P2 | Evidence: _has_live_chaser_claim reaches into private ReactionRoles._combat static; key format "combat:%d" duplicated with no shared helper. | Fix: expose has_combat_claim(key,listener) and one combat_key() helper.`

`game/src/ai/guard_ai.gd:600-617 vs :557-576 | BROKEN | P2 | Evidence: sight_row() cache key is state|sight_range|fov_deg only — profile/roster-bucket changes (supported post-ready :570) never invalidate; lose_sight_range edits don't rebuild. Late-assigned bucket leaves old profile frustum fields live until alertness changes. | Fix: include escalation_profile() and lose range in the cache key.`

`game/src/ai/guard_ai.gd:207-213,1792,1699-1712,1864-1872 | UNVERIFIED_PORT_DECISION | P2 | Evidence: admitted no-UE-source 15/45/100 thresholds; COMBAT exit detection<=35.0 uncited; Godot-only SEARCH with unconditional decay; SEARCH speed patrol_speed*1.15 and fan-out (±4.0 m/2.5 s) invented. KF052 timing probe still owed. | Fix: probe KF052/KF065 timing to justify/retune 35.0, 1.15×, SEARCH insertion; keep labels.`

`game/src/ai/guard_ai.gd:495,505,635-637 | INVENTED_LOGIC | P2 | Evidence: two difficulty levers on one input — speeds lerpf(0.85,1.2) vs senses lerpf(0.85,1.25) applied to authored sight rows; no dump cite for either curve. | Fix: cite a GameState difficulty dump row per lever or fold to one authored curve.`

`game/src/ai/guard_ai.gd:1145-1149 | INVENTED_LOGIC | P2 | Evidence: _resolve_guard_glb_path returns Hauntstable skeleton on Difficulty.MASTER_THIEF for any unbound guard — difficulty selecting a body asset uncited. | Fix: remove mapping or cite authored difficulty model table.`

`game/src/ai/guard_ai.gd:2267-2279 | UNVERIFIED_PORT_DECISION | P2 | Evidence: disguise sight-gate constants integrity>=35.0, dist>3.5, >9.0 m, light<0.35 — DT_DisguiseV3 cited only for the drain, not these thresholds; no dump value verified. | Fix: pin each constant to its DT_DisguiseV3 row or label PORT_DECISION with KF probe.`

`game/src/ai/guard_ai.gd:2105,2113-2117 | UNVERIFIED_PORT_DECISION | P2 | Evidence: downed-body scan uses effective_vision_range(true) (lose radius 25–35 m) not sight radius — retention semantics uncited. | Fix: use sight radius or cite GuardDowned stim properties.`

`game/src/ai/guard_ai.gd:2802-2828,3054-3109 | UNVERIFIED_PORT_DECISION | P2 | Evidence: KF052 presentation is Label3D glyphs + invented fan/fill/eye-glow/hip-light meshes; code admits "No authored marker mesh exists in the dump"; KF052 contract (crimson exclamation/pipes) approximated, colours/energies uncited. | Fix: measure KF052/KF026 stills or bind authored marker assets when recovered.`

`game/src/ai/guard_ai.gd:306,699 + civilian_npc.gd:158,244 | STUB_OR_NOOP | P2 | Evidence: perception_tags is [] forever in both listeners (grep-verified, no pusher in game/src) — authored Status.Nervous ×1.2 range modifier (hearing_data.gd:30-31) unreachable in shipped play. | Fix: wire the nervous-tag producer or record modifier as permanently unapplied.`

`game/src/ai/guard_ai.gd:648-650 + hearing_data.gd:468-472 | TECH_DEBT | P2 | Evidence: drowsy_vision_multiplier (authored ×0.1) is dead code — KNOCKED_OUT early-returns _physics_process so senses never run while KO. | Fix: delete or apply where KO senses are queried.`

`game/src/ai/guard_ai.gd:2388-2402 | TECH_DEBT | P2 | Evidence: legacy hearing radius fallback differs from authored min(stim×surface, sense×mult) — loudness escapes surface multiplier; >range loudness warns per record. | Fix: unify both paths as min(raw, sense_range) after multipliers.`

`game/src/ai/guard_ai.gd:1814-1819 + statetree/writer_spike.gd:163,170 | BROKEN | P2 | Evidence: writer spike steers raw to_target.normalized() straight-line + snap look_at — no NavSteering, no blocked-ray hold — and consumes interpreter leaf before _st_shadow.tick (one frame stale). Spike-only (default off) but shipped behind env flags. | Fix: route writer movement through _nav.step_towards; tick shadow before apply_step.`

`game/src/ai/civilian_npc.gd:90-97,600-617,683-696 | STUB_OR_NOOP | P2 | Evidence: hand FSM admitted — invented FLEE 6 s/COWER 8 s/CALM 20 s/SIGHT 0.25 s, instant flee (no DA_DetectionSettings_Civilian meter), Light stims ignored, ST_ClueGiving/EQS cower absent (#423). | Fix: wire civilian detection ramps + light-stim branch, or record FSM as permanent PORT_DECISION in FIDELITY_GAPS.`

`game/src/ai/civilian_npc.gd:518-521,573-580,61-67,747-759 | UNVERIFIED_PORT_DECISION | P2 | Evidence: call-help fires at mode_timer<=1.5 i.e. 4.5 s into 6 s flee (name says delay 1.5 s); flee target fixed 4.0 m away-vector recomputed per frame; wander radius 6.0 m admitted unauthored, square sampling. | Fix: fire at elapsed 1.5 s; label remaining constants PORT_DECISION with KF probe.`

`game/src/ai/civilian_npc.gd:785-797 | BROKEN | P2 | Evidence: _is_target_valid nav-snap checks only map_get_iteration_id==0, never regions>0 (cf. nav_steering.map_ready:131-137) — queries synced-but-empty map, unlike guard path. | Fix: reuse regions>0 readiness test before map_get_closest_point.`

`game/src/ai/hearing_data.gd:407-425 | UNVERIFIED_PORT_DECISION | P2 | Evidence: investigation_point midpoint-of-band rule admitted inference; shipped tree EQS-picks instead. | Fix: keep label; revisit if EQS dump surfaces.`

`game/src/ai/hearing_data.gd:396-404 + guard_ai.gd:293 + civilian_npc.gd:79 | UNVERIFIED_PORT_DECISION | P2 | Evidence: query-bitmask semantics "not recovered"; both listeners hardcode accept-all 127 — authored listener masks UNVERIFIED. | Fix: recover mask meanings from TATAISenseConfig dump or keep labelled.`

`game/src/ai/hearing_data.gd:548-567 | TECH_DEBT | P2 | Evidence: stale comments claim occlusion runtime "deferred… No occlusion behaviour derived in W6G" while hearing_occlusion.gd (569 lines) implements it; "column-major basis" contradicts producer row-flattened trs["basis"] (parse_tables.py:251-259). | Fix: update comments to implemented binary-occlusion contract.`

`game/src/ai/hearing_data.gd:53 | TECH_DEBT | P2 | Evidence: DEFAULT_SENSE_RANGE_M=25.0 has zero callers in game/src (grep-verified) — dead authored-sense constant. | Fix: delete or route legacy fallback through it.`

`game/src/ai/hearing_occlusion.gd:113-117,444-451 | BROKEN | P2 | Evidence: _ensure_portals loads ALL maps' portal rows unfiltered (285 across sublevels); point_in_portal tests every row regardless of active map — another map's doorway box at coincident coords can admit a wall crossing. | Fix: filter portals by active map/sublevel at load or query time.`

`game/src/ai/hearing_occlusion.gd:35-43,540-557,495-509 | UNVERIFIED_PORT_DECISION | P2 | Evidence: binary model admitted; constants gate 1.6 m/margin 0.1 m/advance 0.05 m/8 passes invented; _door_world_aabb rebuilt uncached per crossing; linear portal scan per crossing. | Fix: cache door AABBs per swing-state change; keep constants labelled.`

`game/src/ai/sight_model.gd:13-28,122-144 | PARSER_DEFECT | P2 | Evidence: producer contract unmet — live guard_ai.json.escalation_tables rows carry only 3 keys (sight_radius_m/lose_sight_radius_m/peripheral_half_angle_deg), so all 5 CONTRACT_KEYS + hauntstable/civilian profiles run permanently on in-code AUTHORED_FALLBACK; produced_profiles() still ["guardbase","bouncer"]. | Fix: producer (parse_gameplay.sight_table) emits 5 keys + 2 profiles; then delete fallback rows.`

`game/src/ai/sight_model.gd:88-99,74-78 | UNVERIFIED_PORT_DECISION | P2 | Evidence: Bouncer/Hauntstable ship no Drowsy row (AIC JSON verified: Fresh/Mindful/Vigilant only); fallback reuses Fresh verbatim, admitted extrapolation, live for KO'd bouncers/hauntstables. | Fix: keep label, or read Drowsy from controller default row when recovered.`

`game/src/ai/sight_model.gd:110-115 | UNVERIFIED_PORT_DECISION | P2 | Evidence: EYE_HEIGHT_M=1.5, TARGET_HEIGHT_M=1.0 admitted non-authored; all frustum/LOS geometry inherits. | Fix: derive from guard capsule (2.36 m) or keep labelled.`

`game/src/ai/reaction_roles.gd:93-99,104-127 | INVENTED_LOGIC | P2 | Evidence: severity-only routing — Footstep.Running Heavy in hearing.json gets HeavyStim grace 0.5 s; authored FootstepStim_Running grace 0.0 (DT dump-verified). Late claimants read Standby where DT Footstep DefaultRole is None. | Fix: route FootstepStim*/Landed/Panting (grace 0) before severity.`

`game/src/ai/reaction_roles.gd:179-202 + guard_ai.gd (no caller) | STUB_OR_NOOP | P2 | Evidence: claim_fixer has zero callers in game/src (grep-verified; swinging_door.gd:701 announces, nobody claims) — authored SawIncorrectObject Fixer branch unreachable. | Fix: wire guard sight-of-wrong-door claim or record as known gap.`

`game/src/ai/ranged_attack.gd:55-56,93-107 + guard_ai.gd:1965-1984,2054 | STUB_OR_NOOP | P2 | Evidence: authored DelayBeforeFirstShot 0.1 / DelayBetweenShots 1.5 (GA dump-verified) are consts never consumed — fires instantly on flat 2.0 s cooldown; can_fire conflates EQS ideal band (2–10 m) with hard range, so guards at 11–20 m with LOS never fire despite damage curve extending to 20 m. | Fix: apply 0.1 s windup; separate ideal-band repositioning from 20 m hard fire limit.`

`game/src/ai/ranged_attack.gd:132-156 | INVENTED_LOGIC | P2 | Evidence: deliver applies apply_stagger(0.3,…) — no stagger value in header's authored GE/curve citations (shock 3.0 s ×1.1 authored; 0.3 s not). | Fix: cite GA/GE stagger source or drop the call.`

`game/src/ai/ranged_attack.gd:59-62,161-169 + guard_ai.gd:2059-2064 | TECH_DEBT | P2 | Evidence: process-global static last_vfx_request/vfx_requests shared by all guards (cross-guard clobber, test-order dependence); per-shot load("res://src/core/vfx_manager.gd"). | Fix: instance-scoped VFX recording via preloaded const.`

`game/src/ai/guard_ai.gd:936-957,112-117 | UNVERIFIED_PORT_DECISION | P2 | Evidence: melee reach reuses ranged DamageRadius 1.0 m ("dump authors no melee reach" admitted); tests 3D distance incl. Y — player directly overhead within 1 m is hit. | Fix: planar reach test; label remains until melee reach dumped.`

`game/src/ai/nav_steering.gd:34-36,149-153 | UNVERIFIED_PORT_DECISION | P2 | Evidence: agent height=2.0 vs authored nav agent 240 cm (nav_runtime.gd:177 cfg); radius/desired distances uncited; avoidance_enabled=false — guards pass through each other. | Fix: take agent params from nav manifest cfg; cite or enable avoidance.`

`game/src/ai/nav_steering.gd:161-190 | BROKEN | P2 | Evidence: degraded path checks straight_blocked (:166) but map-ready/agent-failed fallthrough (:189-190) returns _straight unchecked — inconsistent fail-open in exactly the no-agent case. | Fix: apply blocked-ray hold on both degraded exits.`

`game/src/ai/nav_runtime.gd:111-113 + nav_steering.gd:13-21 | UNVERIFIED_PORT_DECISION | P2 | Evidence: TAT2_NAV defaults off — straight-line steering + chest-ray hold; SUSPICIOUS guard behind wall freezes until decay (~15 s). | Fix: default-on per baked map, or ship hold+timeout as labelled PORT_DECISION.`

`game/src/ai/nav_runtime.gd:116-221 | BROKEN | P2 | Evidence: setup() never guards re-entry or calls clear() — second call stacks duplicate region/links and double-counts _baked_*; relies on caller discipline. | Fix: clear() at setup entry or refuse when already built.`

`game/src/ai/nav_runtime.gd:225-248 | BROKEN | P2 | Evidence: wait_ready captures map_rid then awaits up to 300 physics frames — if clear()/free happens mid-wait (mission teardown), loop queries stale RID; no alive/state recheck per iteration. | Fix: re-fetch/validate RID and _state each iteration; abort on STATE_OFF.`

`game/src/ai/nav_runtime.gd:514-539,799-804 | TECH_DEBT | P2 | Evidence: clear() never resets _warned_assets/_last_warning — once-per-process latch permanently suppresses later maps' asset warnings. | Fix: reset both in clear().`

`game/src/ai/nav_runtime.gd:56-58,282-292 | UNVERIFIED_PORT_DECISION | P2 | Evidence: DOOR_OPEN_DEG=70 uncited vs GA_NavLink_* semantics; door groups keyed by actor name — two same-named actors merge into one link wrongly. | Fix: cite navlink open-angle; group by authored actor path.`

`game/src/ai/guard_roster.gd:10-22,143-224 | TECH_DEBT | P2 | Evidence: prior "spawner passes none" FIXED in wiring (mission_controller.gd:5251 passes spawn_bucket) BUT spawners.json still has no guard_buckets (verified absent) — shipped behaviour depends on hardcoded AUTHORED_BUCKETS duplicate table, silent drift surface vs dumps. Depth-1's STUB row above is superseded by this refined version. | Fix: producer emits guard_buckets; gate on produced() count==7.`

`game/src/ai/statetree/events.gd:16-27,48-66 + guard_bindings.gd:40-45 + guard_ai.gd:2434-2442 | TECH_DEBT | P2 | Evidence: stale census — header claims "exactly one live emitter" above its own 6-entry EMITTERS; guard_bindings still "16 of 17 tags… one live emitter" — live census 6 emitted/11 unemitted; _set_alertness() cited 4× does not exist (actual _set_state guard_ai.gd:1486). | Fix: rewrite headers from census() output; rename to _set_state.`

`game/src/ai/statetree/shadow_runner.gd:4-18,48,84-113 + guard_ai.gd:5-12,2039-2042 | STUB_OR_NOOP | P2 | Evidence: #442 claim VERIFIED — default MODE_OFF, mutates()==false, _st_push silent no-op, no UI consumer of shadow output in game/src/ui|missions|core (grep empty); writer spike patrol-only/divergent (admitted). Residual risk: "live emitter" wording lets gates forcing shadow mode read as shipped behaviour. | Fix: keep PORT_DECISION; scrub "live" wording to "shadow-mode emitter (off by default)".`

`game/src/ai/statetree/interpreter.gd:50-72 | UNVERIFIED_PORT_DECISION | P2 | Evidence: four stated port decisions with no UE reference — UNKNOWN≈FALSE, children-fail stays-leaf, event consumed after entry, events live one tick — shadow fidelity rests on invented semantics. | Fix: verify against UE5.5 StateTree source/docs or label every trace divergent.`

`game/src/ai/statetree/interpreter.gd:1005-1027 vs :346-359,1035-1069 | BROKEN | P2 | Evidence: _can_enter_deep returns true for missing linked entry but real _enter_state refuses leaving has_child=false; _select_target exits stack first, so refused-after-dry-run corrupts active path. Shadow-only impact. | Fix: dry-run false on missing linked entry; enter-before-exit on real path.`

`game/src/ai/statetree/interpreter.gd:195-203,850-865 + tree_model.gd:394,698 | STUB_OR_NOOP | P2 | Evidence: single _pending_transition slot for all frames; on expiry applies without re-evaluating conditions/target viability; authored delay_random_variance parsed (:394) never read by interpreter (grep-verified). | Fix: re-evaluate at fire time; roll variance or drop field with warning.`

`game/src/ai/statetree/tree_model.gd:656-658,906-920 + interpreter.gd (no matches) | STUB_OR_NOOP | P2 | Evidence: utility considerations normalised into utility_nodes but interpreter never evaluates them (grep zero) and _validate never warns — load_library.ok=true silently drops authored utility semantics. | Fix: evaluate utility nodes or fail/warn at load when non-empty.`

`game/src/ai/statetree/guard_bindings.gd:462-513,579-588 | TECH_DEBT | P2 | Evidence: dry-run _can_enter_deep calls condition_state which mutates diagnostics counters — per-tick candidate checks pollute counters tests quote. | Fix: pure dry-run evaluation or snapshot/restore counters.`

`game/src/ai/statetree/guard_bindings.gd:145-148,473-478 | STUB_OR_NOOP | P2 | Evidence: no knowledge/targeting subsystem (admitted) yet "Check Target Has Gameplay Tag" answers from FSM alertness and "Is Carrying Major Loot" hard-FALSE — shadow trees take branches dressed as knowledge queries. | Fix: return UNKNOWN for both until a knowledge store exists.`

`game/src/ai/statetree/guard_bindings.gd:352,563-568 vs guard_ai.gd:2177-2179 | BROKEN | P2 | Evidence: shadow dist_to_point is 3D while FSM arrival is planar <1.0 — Move To completion diverges on slopes/multi-floor patrols. | Fix: planar distance in observe().`

`game/src/ai/statetree/coverage.gd:249-262,325-347 + guard_bindings.gd:164-177,257 | BAD_TEST_OR_GATE | P2 | Evidence: bound-port-fallback parity hole FIXED (:260) BUT vacuous tasks still count covered=true (covers() fallthrough return true; 12 VACUOUS_TASKS succeed effect-free) and summary_line still emits declared counts unlabelled as measured (now includes vacuous_names, partial mitigation). | Fix: label line DECLARED; exclude/flag vacuous instances in covered totals.`

`game/src/ai/statetree/trace.gd:79-93,113-141,163-204 | STUB_OR_NOOP | P2 | Evidence: ring keeps first 8192 rows only (no wrap) with no truncated flag in summary(); configure() open failure only push_warning, no open_failed field; ≤63 unflushed rows lost on exit without reset_shared. | Fix: add truncated/open_failed to summary; flush on WM-close notification.`

`game/src/ai/statetree/trace.gd:64-70 + shadow_runner.gd:173 | TECH_DEBT | P2 | Evidence: Trace.shared() and ShadowRunner.attach both load(path).new() instead of preloaded consts — second script identity risk; env read only on first shared() call. | Fix: preload/self-const instantiation.`

`game/src/ai/statetree/bindings.gd:384-388 + shadow_runner.gd:293-327 | STUB_OR_NOOP | P2 | Evidence: base event_matches always COND_FALSE — trace_all_trees structural proof can never exercise any OnEvent gate (all 92 authored gates dead in harness) while summary counts still read as coverage. | Fix: tag-match in base binding or exclude event gates from structural counts.`

`game/src/ai/statetree/tree_model.gd:431-435,466-473 | TECH_DEBT | P2 | Evidence: _validate adds unreferenced node keys to seen_keys before uniqueness checks — coincidental name-key collision false-positives as duplicate. | Fix: namespace unreferenced keys separately.`

`game/tests/run_tests.gd:12920-12921 | BAD_TEST_OR_GATE | P2 | Evidence: suite 91a prints [91a] SKIP and passes when extracted/ absent — AUTHORED_FALLBACK-vs-dump pin silently evaporates in CI without extracted tree, contradicting AGENTS "missing gating data is a FAILURE". | Fix: fail (not skip) when controllers absent in gate runs.`

Leaf-2 verified-clean (in addition to claim table): timer-clobber fully fixed (all post-transition sites); no UI/mission/core consumer reads shadow output; `SightModel.AUTHORED_FALLBACK` byte-equal to all four AIC dumps (programmatic check); ranged damage curve/delays/cooldown consistent with GA/CT dumps; `DT_ReactionEvents` caps match `reaction_roles.gd:38-50`; coverage parity hole fixed; nav endpoints set before tree entry; portal basis transpose pair nets correct; `guard_carried_item.gd` clean; civilian smoke gate present. Leaf-2 NOT INSPECTED: mission_controller/level_loader/swinging_door/thief_character interiors beyond call-sites, KF052/KF065 stills, CT_AIStats regen rows, DT_DisguiseV3 row values.

## Leaf-3 findings — stealth / producers / hearing tags (Depth-2 verified)

`game/src/stealth/light_probe.gd:36-46,181-182 | INVENTED_LOGIC | P2 | Evidence: comment claims loader maps UE Intensity via LIGHT_INTENSITY_SCALE (1/15) and LIGHT_ENERGY_TO_VISIBILITY=0.9 restores it; live loader (level_loader.gd:409-469) uses sqrt/tanh — authored 5→~0.57 not 0.333, 150→2.59. The 0.9/floor 0.15/ceiling 0.9 chain was tuned for the dead linear map; low-intensity practicals read ~1.7× brighter in stealth weight than the comment arithmetic. | Fix: recompute light_visibility_weight against the live sqrt/tanh curve, or delete the stale comment and re-measure vs KF footage.`

`game/src/stealth/light_probe.gd:158-163 | TECH_DEBT | P2 | Evidence: _curve_endpoint falls back to hardcoded constants when eval_standalone_curve returns NaN/missing — fail-open, no warning; missing/corrupt curves.json silently ships stale endpoints. Curves verified present/correct today. | Fix: push_warning once on fallback; ideally fail boot gate when generated curves absent.`

`game/src/stealth/surface_resolver.gd:25-27,99,211-213 | UNVERIFIED_PORT_DECISION | P2 | Evidence: header admits physical-material asset "not extracted as a table", unknown→Stone ×1.5 — but extracted/json/MaterialLibrary/Surface/Physics/*.json DOES exist with per-physmat SurfaceType, and parse_collision has AggGeom. Producer never joins mesh→physmat→SurfaceType→DA row; name-substring rules are a permanent approximation over available authored data. | Fix: producer joins ue_mesh→physmat→SurfaceType→DA row; keep name rules as fallback with counted known=false gate.`

`game/src/stealth/surface_resolver.gd:35-58,113-137 | PARSER_DEFECT | P2 | Evidence: CANONICAL = 22 DA rows exactly, but dumps carry 26 physmats — ClimbablePipe, Roofing, ShallowWater, Slime absent from CANONICAL/RULES. Roofing/ShallowWater meshes match no token → Stone ×1.5, documented nowhere; audio_token()/layer_for() return stone/Nothing silently. | Fix: explicit Roofing/ShallowWater rules (neutral 1.0 per missing-row contract, counted) or document as known Stone-fallback surfaces with telemetry.`

`game/src/stealth/surface_resolver.gd:291-321 | INVENTED_LOGIC | P2 | Evidence: names_from_node reads get_surface_override_material/mesh materials, but primary evidence is loader meta (ue_mesh/merged_ue_meshes/override_materials, level_loader.gd:5971,6347,7167). Per-surface material_override clones (level_loader.gd:3083) invisible to the ray; a prop whose override differs from mesh name resolves by mesh name, ignoring the rendering override. AGENTS contract half-honoured. | Fix: prefer override_materials meta + sibling MeshInstance surface materials; pin merged-cell + override fixture.`

`game/src/stealth/noise_bus.gd:35-44,70-71 | STUB_OR_NOOP | P2 | Evidence: is_known_surface() "lets emitters fail loud on typos" has zero callers in game/src; build_record silently maps unknown token→1.0. Fail-loud contract is dead code. | Fix: call is_known_surface in emit_noise when surface!="" and warn on miss, or delete helper + header claim.`

`game/src/stealth/noise_bus.gd:46-51,76-86 | INVENTED_LOGIC | P2 | Evidence: gait bands (sprint min 6.0 m, crouch max 2.0 m) + loudnesses are port tuning; UE authors only Walking 400cm/Running 2000cm. Crouch→Walking admitted inference; sprint threshold 6.0 sits between walk 3.5 and sprint 8.0 so a future loudness retune crossing 6.0 silently flips stim. Flag path is correct live; loudness fallback is invented. | Fix: drop loudness fallback (require source flags) or cite UE MovementSpeed bands.`

`game/src/stealth/noise_bus.gd:121-126 + game/src/ui/hud.gd:6085 | BROKEN | P2 | Evidence: HUD lockpick-jam emits tag "lockpick_jam" but PORT_TAG_TO_STIM maps only "lockpick_jammed"→LockPicking.Jammed (10 m, hearing_data.gd:88); swinging_door.gd:622 uses the correct tag. HUD jam resolves {} → legacy 9 m×weather instead of authored 10 m; severity defaults Light (coincidentally right). No test pins the HUD tag. | Fix: rename HUD emission to "lockpick_jammed" (or add alias + registry test that every emitted tag resolves).`

`game/src/interact/loot_container.gd:382 | BROKEN | P2 | Evidence: emit_noise(...,"break") — "break" in neither PORT_TAG_TO_STIM nor LEGACY_TAGS (hearing_data.gd:82-127) → legacy 6.0 m. Authored row BreakObject.Default is 2500cm Heavy Long, heard_by friendlies=false. Port: 6 m by guards incl. civilians? No — civilian ignores legacy tags entirely (civilian_npc.gd:691-693), so break is silent to civilians but faintly heard by guards: inverted vs authored. | Fix: map "break"→BreakObject.Default (or emit authored tag); pin heard_by in a hearing test.`

`game/src/interact/thrown_bottle.gd:10-16 vs game/src/ai/hearing_data.gd:69,84 | INVENTED_LOGIC | P2 | Evidence: bottle emits "bottle" 15.0 m claiming ProjectileImpact 1500cm; PORT_TAG_TO_STIM["bottle"]=ImpactGeo (1000cm). Guard hearing = min(10×surf, sense) with Heavy config instead of authored 15 m Light ProjectileImpact; 15.0 loudness reaches only HUD/audio. DistractionEvent keyed on port tag too. | Fix: emit AI.Stim.Hearing.ProjectileImpact (or map bottle→ProjectileImpact); keep DistractionEvent on authored tag.`

`game/src/stealth/noise_bus.gd:27-33 + game-wide grep | STUB_OR_NOOP | P2 | Evidence: subscribers are exactly guard_ai.gd:537, civilian_npc.gd:199, audio_manager.gd:523, hud.gd:1347. No alarm bus and no knowledge bus exist anywhere (grep hits only comments admitting absence). Alarm propagation is pure NoiseBus radius with no lockdown/knowledge state; ST_Subtree_TryActivateAlarm authored-disabled (parse_state_tree.py:246). | Fix: record as PORT_DECISION in FIDELITY_GAPS (alarm = hearing stimulus only) or implement authored alarm/knowledge subsystem; do not claim alarm parity.`

`tools/parse_devices.py:229-231,410-418,521-533,659-688,1950-1965,2635-2649 | PARSER_DEFECT | P1 | Evidence: fail-closed is partial — hard SystemExit exists for turret CDO/Niagara/vault timeline, but census path warns and continues: raw_map() catches any exception → WARNING + None; BlueprintIndex silently continues unreadable dumps; _run returns 0 even on [MISMATCH] census lines. No usmap check anywhere (grep 0 hits); provenance lives only in manifest_audit. A corrupt dump yields a shrinking devices_runtime.json with green exit. Depth-1's "producer fail-closed exemplars" verified-clean below does not cover this path. | Fix: census mismatch / missing raw map / unreadable BP → non-zero exit in _run; gate make normalize on manifest_audit --require-usmap.`

`tools/parse_devices.py:1615-1635 (noise default) | INVENTED_LOGIC | P1 | Evidence: defaults["noise_alarm"]["metric"]["trigger_seconds"]=0.5 hardcoded — mode of 11 placed overrides promoted to family default; 125/136 noise alarms (92%) carry null and use runtime fallback (noise_alarm.gd:13,43). No need() guard unlike turret path; a future CDO default change would not be caught. | Fix: emit trigger_seconds:null + runtime PORT_DECISION constant in noise_alarm.gd, or dump native default from BP_Trap_Action_NoiseAlarm_C bytecode; census must fail if override count changes.`

`tools/parse_devices.py:878-905,1918-1922 | PARSER_DEFECT | P2 | Evidence: hearing_stim_table() returns {} silently if HEARING_STIM_JSON missing/unreadable; _run downgrades to warning; every stim_ref emits max_range_cm None → consumer pressure_plate.gd:82 falls back to hardcoded 10.0 m. parse_hearing.py hard-fails on the same table — producers disagree on fail-closed policy. | Fix: hard-fail parse_devices when stim table empty; remove 1000.0 consumer fallback or make it warn.`

`tools/parse_devices.py:1145,1172,1309,2484-2490 | UNVERIFIED_PORT_DECISION | P1 | Evidence (refines Depth-1 F1): starts_on coalesce mechanism pinned — producer emits bool(bIsOn) only when State serialized; base BP_SecurityTurret_C CDO serializes no State → starts_on=null (generated JSON confirmed); consumer null→true (security_turret.gd:272-275) then variant (also null) else true (283). Net base turret always on — correct by luck today, but absence of authored data is silently ON with no gate. Alarm eye worse: no variant starts_on emission at all, so an eye variant authoring bIsOn=false would still spawn on. | Fix: producer emits explicit starts_on per variant; null→fail-closed census error; consumer fallback true replaced by counted warning + gate, or base-variant ON cited from placed-instance census.`

`tools/parse_hearing.py:85-89,248-252,139-197 + hearing_data.gd:170-187 + game_data.gd:540-549 | PARSER_DEFECT | P1 | Evidence: parse_hearing is exemplary fail-closed (hard Fail on duplicates/severity/ranges/bitmask/row counts/anchors) — but consumers fail open: hearing_data.ensure_loaded() warns and continues with {} (legacy fallback) when hearing.json missing/corrupt; GameData._load_surface_loudness silently returns empty → get_surface_loudness=1.0 everywhere (carpet ×0.0 footsteps become ×1.0, no warning at call site). Producer fail-closed ≠ system fail-closed. | Fix: extend warning to GameData surface path; make missing generated file a hard gate failure in export/CI, not legacy fallback.`

`game/tests/test_hearing_ranges.gd:1-386 + build/qa/retired_tests.txt | BAD_TEST_OR_GATE | P1 | Evidence: canonical W6G authored-hearing suite (54 rows, parity, weather) is retired ("historical… not a gate"), NOT registered in run_tests.gd nor run_final_gates.sh. Same for test_w7h_surface_hearing.gd (198-case matrix) and test_light_once.gd. Registered replacements are thinner (occlusion-only, portal-cache). Most exhaustive hearing truth tables in repo do not run in make check-fast/run_final_gates. | Fix: register all three suites in run_tests.gd or inline matrices; remove from retired_tests.txt.`

`game/tests/test_devices_power_defaults.gd:148-180 | BAD_TEST_OR_GATE | P1 | Evidence: census pin asserts alarm_null==181, noise_null==136, foyer.size()==3 sourceless beams {require:true, source:null} — gate requires missing gating data to stay missing (foyer beams permanently dark, verified live in devices_runtime.json guildhall _17/_18/_20). Fixing parse_devices to emit wall-supply wiring would FAIL this test, pressuring revert. Comment honest ("pinned for the tracking issue") but assertion shape ratchets broken data. | Fix: flip to fail-closed form — assert every require=true device has a source (explicit allowlist constant with issue link), so fixing the producer goes more green.`

`game/tests/test_hearing_ranges.gd:221-224,234-240 | BAD_TEST_OR_GATE | P2 | Evidence: pins invented constants as truth — crouch==walk==4.0 m (admitted inference), investigation_point midpoint 2.0 m asserted as expected geometry. Labelled in comments but assertions would fail a future authored-evidence fix. | Fix: rename checks to PORT_DECISION pins; add crouch-row-absence assert.`

`game/tests/test_w7h_surface_hearing.gd:43,337-354,459-460 | BAD_TEST_OR_GATE | P2 | Evidence: expected radius computed from HearingData under test (minf(stim_max×s_mult, 25×weather) read from SUT) — producer regression shifts expected+actual together (self-fulfilling). W7H.20 pins absence of floor occlusion as correct. Absolute anchors exist only via unregistered test_hearing_ranges. | Fix: hardcode 22-surface×3-gait expected table from dumps instead of deriving from SUT.`

`game/tests/test_light_once.gd:97-105 | BAD_TEST_OR_GATE | P2 | Evidence: pins DETECTION_SUSPICIOUS_AT=15.0/ALERTED=45.0/COMBAT=100.0 from guard_ai constants ("no authored replacement exists") as gate truth; also unregistered/retired, so pin protects nothing. | Fix: register + relabel as PORT_DECISION pin, or delete constant assert keeping light-independence checks.`

`game/tests/test_w9p4_shadow.gd:18-24,45-47 | BAD_TEST_OR_GATE | P2 | Evidence: honest tests (off≡shadow 1e-9, DEFAULT_MODE=="off" pinned, fully_parity_covered_trees==0 pinned) — residual risk is inverse: green shadow gate quoted as StateTree parity; probe_statetree_shadow header says "(not a gate)" yet run_final_gates.sh:472 + gate_ratchet.json:54 DO gate it. | Fix: none in tests; ensure reports quote vacuous_trees alongside coverage.`

`game/src/stealth/light_probe.gd:44-46,198,211 + game/src/stealth/surface_resolver.gd:382-392 + game/src/ai/hearing_occlusion.gd:35-43 | UNVERIFIED_PORT_DECISION/TECH_DEBT | P2 | Evidence: cluster of labelled tuning constants still present — light_probe ambient 0.08 all-maps + directional clamp 0.25≤0.35 + LIGHT_ENERGY_TO_VISIBILITY 0.9/min 0.15/max 0.9/sample-range 25.0/interval 0.08/cache 0.75/occlusion-range 50.0/eye-offset 0.9; surface_under probe 0.45 m down + mask 1 hardcoded; occlusion DOOR_GATE 1.6 m/margin 0.1/advance 0.05/8 passes + uncached door AABBs. All honestly labelled; none dump-cited. | Fix: keep labels; per-map ambient from weather preset; cache door AABBs per swing-state; widen surface probe probe or count known=false rate.`

`game/src/ai/hearing_data.gd:131-136 vs surface_resolver.gd:63-71 | TECH_DEBT | P2 | Evidence: "single source" claim false — surface_resolver.TOKEN_ALIASES is a second full copy (7 entries) while SURFACE_TOKEN_ALIASES has 4. Behaviourally equivalent today, but a 5th token added to one copy silently diverges loudness vs audio paths. | Fix: resolver imports HearingData aliases + direct-hit keys, or drop single-source comment.`

Leaf-3 verified-clean: light_probe curve endpoints byte-match both authored curves (138-152; guard consumption correct); hearing radii match DT_HearingStimProperties (Walking 400/Running 2000cm etc., 5 anomalies clamped+counted); surface multipliers match DA_LoudnessModifiers 22 rows; noise_bus record contract (event_id monotonic, multiplier applied once at emit); parse_state_tree.py exemplary fail-closed (EXPECTED pins hard-fail); parse_devices turret/Niagara/vault fail-closed exemplars (path-scoped — census path defect filed separately above); no .skip(/.only(/xit( in any domain test in slice.

Leaf-3 NOT INSPECTED: parse_tables.py usmap counters (grep only), check_devices_runtime.py/check_logic_data.py gate wiring, coverage.gd/trace.gd tails (leaf 2 covered those), device_layer dedup internals beyond grep, KF stills/video, any Godot execution.

## Devices closure — Depth-1 lead reads (leaf-1 returned late; reconciled in leaf-1 section below)

Scope read this pass: security_turret.gd (1104 lines, targeted full), alarm_eye.gd (484, targeted), ward_zone.gd (552, targeted), security_beam.gd (356, targeted), turret_projectile.gd (331, targeted), noise_alarm.gd (126, full-ish grep+header), power_source.gd (144, targeted), device_layer.gd head-adoption (522-580), pressure_plate.gd header/constants, junction/magnetic_lock/vine_lock/goo_pipe/vault_door headers + key funcs. acoustic_portal.gd (54) header-only via prior audit; device_geometry.gd (123) prior-audit row carried.

`game/src/devices/security_turret.gd:625-634 | INVENTED_LOGIC | P1 | Evidence: memory branch mem_ok (≤5 s MaxAge + ≤5 m AutoSuccess of last-seen) calls _aim_at(Geometry.body_aim_point(target)) — gun tracks player's LIVE position through occlusion inside the memory window. Authored AutoSuccessRangeFromLastSeenLocation qualifies stimulus memory, not live tracking; comment (627-630) admits intent ("strafing player is re-acquired") but firing correctly requires can_see() (:633, verified) — aim still leaks true position. Prior-audit row CONFIRMED live with exact lines. | Fix: _aim_at(_last_seen_pos) during memory; live aim only on fresh can_see().`

`game/src/devices/security_turret.gd:1031-1043 | STUB_OR_NOOP | P2 | Evidence: take_damage death path only clears alive/is_on/_tracking/_alarm_hold/alarm_raised + stops loop + updates light. Grep: BrokenMesh/DestroyedEvent/NS_SecurityTurret_Destruction zero hits. Authored broken-mesh swap + destruction cue/VFX absent. (Depth-1 row above confirmed.) | Fix: on death swap SM_BoltTurret_Gun_Broken meshes, play DestroyedEvent, request NS_SecurityTurret_Destruction.`

`game/src/devices/security_turret.gd (grep: CapsuleShape/NavCollision/SphereShape = 0 hits) | BROKEN | P2 | Evidence: no authored Capsule_Body (BlockAllDynamic) or 40 cm NavCollision sphere built on device node — take_damage unreachable via physics unless static batch collider routes to it (batch routing NOT inspected this pass). Guards path through turrets. | Fix: build authored capsule + nav sphere; verify batch collider does not double-block.`

`game/src/devices/security_turret.gd:404-414,419-430,892 + tat_beam.gdshader:66-80 | BROKEN | P2 | Evidence (#424): SearchCone is a volumetric CylinderMesh with tat_beam profile 1 (soft Fresnel volumetric shaft) despite authored VolumetricScatteringIntensity 0.0 (header :43 admits "0.0 means no volumetric shaft" yet code builds one). Issue #424 STILL OPEN on HEAD. | Fix: drop volumetric profile on SearchCone (flat card/beam_profile 4 non-volumetric) or cite KF evidence overriding the CDO 0.0.`

`game/src/devices/device_layer.gd:522-575 | BROKEN | P2 | Evidence (#435): _adopt_turret_heads pairs loader turret_heads group nodes to devices within best_d starting 0.01 m (532-545) — the 0.01 m adoption pairing from #435 still live; orphans within TURRET_DUP_RADIUS_M hidden (556-573) rather than removed. Combined with dedup drop (:208-300 prior), a duplicate record's head mesh z-fights or vanishes depending on pairing. Issue #435 STILL OPEN. | Fix: bind heads by authored actor identity at producer/loader, not distance pairing; remove (not hide) true orphans.`

`game/src/devices/security_turret.gd (grep: astral = 0 hits) | BROKEN | P3 | Evidence: turret can_see never checks astral_active while guard (guard_ai.gd:2257 PORT_DECISION) and civilian gate it — but leaf-1 confirms astral_active is never set true on HEAD (inert save-compat), so no live inconsistency. Downgraded P2→P3. | Fix: apply astral gate in turret can_see() for consistency if astral is restored.`

`game/src/devices/security_turret.gd:832-851,957-965 (prior lines, grep _targetLeadingAmount/_trackingRestrictions = 0 hits) | BROKEN | P2 | Evidence: authored _targetLeadingAmount=0.33, _targetDistanceUncertainty=0.5, _trackingRestrictions=22, _trackingAngleRestrictionYaw=110° have no consumer; _aim_at aims at current position; 360-variant yaw unclamped. Grep-confirmed absence; exact aim lines not re-read this pass. | Fix: implement lead 0.33 over time-of-flight + yaw restriction, or record measured PORT_DECISION with KF evidence.`

`game/src/devices/alarm_eye.gd:261-278 | BROKEN | P2 | Evidence: _sees() = range/FOV/LOS only — no smoke gate, no NearClippingRadius 1.5 m. Smoke-covered player trips eye. Comment at :258-260 admits origin is pov_backward_m height. Confirmed live. | Fix: mission smoke gate + near-clip honouring.`

`game/src/devices/alarm_eye.gd:240-243,333 | BROKEN | P2 | Evidence: alarm stim fires once per sight streak — if not _alarmed and _seen_seconds>=alarm_delay_s: _trigger_alarm(); no repeat timer despite authored AlarmStimRepeatDelay=10.0. Continuously-seen player never re-stims. | Fix: repeat timer while _alarmed and sight holds.`

`game/src/devices/alarm_eye.gd:224,227-232 | STUB_OR_NOOP | P2 | Evidence: sweep rotation verified present, but rotate-to-target (CDO _timeToFullyRotateCameraToLookAtTarget=1.0) absent — eye never turns toward detected player (REWRITE_SUMMARY admits). Lockdown hold path (:232) early-returns before _sees, so during lockdown the eye does not even evaluate sight. | Fix: implement tracked rotation at authored 1.0 s rate or keep recorded-gap label.`

`game/src/devices/security_beam.gd:27,135-143 | TECH_DEBT | P2 | Evidence: header (:27) admits Area3D capsule "kept for" editor/proximity while tick uses analytic segment test; built CapsuleShape3D (:137-143) monitored with no overlap handler consuming it; MaxDistanceToFireBeam (50 m CDO) grep: no consumer. Dead collision shape per beam. Prior row CONFIRMED live. | Fix: delete capsule or make it the proximity path; consume or drop max-distance.`

`game/src/devices/security_beam.gd:102-109 | PARSER_DEFECT | P2 | Evidence: foyer beams _17/_18/_20 require power, no _powerSource in generated data → permanently dark. Leaf-3 verified live in devices_runtime.json (source null, edges 0) and pinned-as-required by test_devices_power_defaults (leaf-3 BAD_TEST_OR_GATE P1). | Fix: producer emits BP_PowerSupply_Wall_C_* wiring from Guildhall_Gameplay.`

`game/src/devices/power_source.gd:124-133 | — | — | Evidence: W2 fix VERIFIED — auto-reset armed (_reset_timer=auto_reset_seconds) BEFORE broken=true (:126-129), tick() (:137-144) clears broken and re-powers. "Power supply reset armed" claim holds. No finding. | Fix: none.`

`game/src/devices/turret_projectile.gd:36-37,259,310-312 | — | — | Evidence: DestroySeconds/StuckToWallSeconds 2.0 VERIFIED live (constants + stuck persistence + in-flight despawn). Residual: AudioWhizby cue grep = 0 hits in projectile and turret — authored Play_Weapon_Crossbow_Whizby never played. Filed as STUB_OR_NOOP P2 below. | Fix: play whizby cue at fire.`

`game/src/devices/turret_projectile.gd (grep Whizby = 0 hits) | STUB_OR_NOOP | P2 | Evidence: authored AudioWhizby=Play_Weapon_Crossbow_Whizby (CDO) never played on fire or near-miss. | Fix: play whizby cue at fire/near-miss from turret fire path.`

`game/src/devices/pressure_plate.gd:17-22 | TECH_DEBT | P2 | Evidence: comment claims 0.92/0.82 m frame/pad "matching plate_extent_cm=[45,45,3]" — 0.92 m is ~2× the authored 0.45 m plate; FRAME_SIZE/PAD_SIZE constants confirm. KF090-labelled dressing; size mismatch undisclosed in comment. | Fix: size from metric extent or relabel comment as dressing approximation.`

`game/src/devices/ward_zone.gd:521-524 | BROKEN | P2 | Evidence: slow application fallback — if target lacks apply_ward_slow, elif speed_multiplier!=null: set raw speed_multiplier with NO expiry/restore. Latent permanent slow (player implements method today). Prior row CONFIRMED live at exact lines. | Fix: remove fallback or route through timed contract.`

`game/src/devices/device_layer.gd:36,208-258 | INVENTED_LOGIC | P2 | Evidence: CULL_DISTANCE_M=60.0 flat cull (:36) + spatial dedup TURRET_DUP_RADIUS_M=0.3 (:258) drop authored records; vault drops silent vs turret warns (prior audit; dedup body not re-read this pass — constants confirmed). Tick: flat rate vs authored _significanceThresholds (prior row; tick body not re-read). | Fix: significance-band ticking or ≥30 Hz near-field; dedup at producer with authored identity; warn on every drop.`

`game/src/devices/junction.gd:1-15,49-51 + magnetic_lock.gd:51-52 + acoustic_portal.gd (prior) | STUB_OR_NOOP | P2 | Evidence: junction honest data-only (header declares no gameplay params/edges; tick pass-through via inherit); magnetic_lock tick(_delta): pass (51-52, grep-verified). If producer later emits records they silently no-op. Prior rows CONFIRMED for junction/magnetic; acoustic_portal header-only this pass. | Fix: keep census-only but warn once per family at spawn.`

`game/src/devices/vine_lock.gd:41,64,195-232 + goo_pipe.gd:41,220-260 + vault_door.gd:14-26,70,118 | UNVERIFIED_PORT_DECISION | P2 | Evidence: vine contact-dwell shatter is labelled PORT_DECISION HL-3 (unrecoverable Kismet) — honest; goo dome dressing admitted approximation (:41, issue #425 family); vault closing timeline admittedly absent ("no authored closing timeline", :26) with KF096 open timeline implemented. All three honestly labelled; none dump-verified this pass. | Fix: keep labels; recover Kismet dwell/timeline from bytecode if parity claimed.`

Devices verified-clean this closure: flicker authored intervals/colours (security_turret.gd:62-80), projectile lifetimes, power-source reset arming, ward direct activation + prompts/holds, Evil Eye sweep rotation + basis reconstruction, turret difficulty swivel table read (:253-256).

Devices NOT INSPECTED (genuinely unread, no claim): full bodies of goo_pipe.gd beyond header/interact-machinery grep, vault_door.gd beyond header/configure, vine_lock.gd beyond header/shatter-path grep, acoustic_portal.gd beyond prior audit, device_geometry.gd beyond prior audit, device_layer.gd dedup/tick bodies beyond constants, static-batch collider routing for turret take_damage, KF050/051/053 stills.

## Leaf-1 findings — devices (Depth-2 verified, lead-adjudicated)

Leaf-1 read all 16 slice files in full (5,512 lines) + parse_devices.py + UE dumps. Its 39 findings are merged below with lead adjudication: CONFIRMED rows are quoted as HEAD evidence; OVERSTATED rows carry the corrected severity with reason; REFUTED rows are recorded so nobody re-files them.

`game/src/devices/security_turret.gd:272-283 | INVENTED_LOGIC | P1 | CONFIRMED (#428): fallback chain ends `else: starts_on = true`; producer emits `starts_on=bool(state.get("bIsOn", False))` only when State is a dict (tools/parse_devices.py:1142-1145); extracted BP_SecurityTurret_C CDO has NO State → base variant starts_on=None, UE _state.bIsOn unknown (bytecode-only). Invented ON still ships. | Fix: `else: starts_on = false`, or producer state.get("bIsOn", False) + per-class CDO census; keep true only if UE CDO truly authors bIsOn=true.`

`game/src/devices/security_turret.gd:272-275 | BROKEN | P2 | CONFIRMED (distinct from above): starts_on accepts bool-or-null and `true if so_v == null` — any record carrying explicit null ACTIVATES the turret; producer itself warns (parse_devices.py:2481-2490). "Missing means off" contract inverted. | Fix: treat explicit null as false/unset; distinguish absent vs authored-off per class CDO.`

`game/src/devices/security_turret.gd:1-26,924-959 | UNVERIFIED_PORT_DECISION | P2 | CONFIRMED (new, significant): header claims "graded ETATVisionPerceptionDeviceState states drive colour select + flicker… authored bytecode (appendix RE)", but shipped logic implements only two pseudo-states (`triggered`/`suspicious`, :928-929): DetectedFriendly never emitted, LAMP_COLOR_FRIENDLY (:78) has ZERO readers (grep-confirmed by lead), Normal applies whenever untriggered; authored 7 states (Normal/DetectedFriendly/Warning/Triggered/Suppressed/Destroyed/PausedAfterTrigger) collapsed to binary. Flicker intervals/colours themselves are authored (verified). | Fix: implement graded state enum (at minimum DetectedFriendly + Suppressed/Destroyed/Paused branches) driven by alarm pipeline; wire LAMP_COLOR_FRIENDLY; do not ship "authored" comments over binary pseudo-state.`

`game/src/devices/security_turret.gd:523-552,586-642 | BROKEN | P2 | CONFIRMED with lead downgrade P1→P2: deactivate_from (:541-552) does not reset alarm_raised/_alarm_hold/_no_target_sec/_fire_cooldown; tick() early-returns when not can_fire(), so _release_alarm_if_reset is unreachable while off; alarm_raised persists across turn-off/reactivate and suppresses a fresh _raise_alarm for the new streak. Death path DOES reset (:1031-1042). No incorrect firing — only missed re-alarm. | Fix: reset alarm_raised/_alarm_hold/_no_target_sec/_fire_cooldown in deactivate_from, or call _release_alarm_if_reset before the can_fire early-return.`

`game/src/devices/turret_projectile.gd:313-327 | BROKEN | P1 | CONFIRMED (NEW): _impact checks take_damage FIRST for any body — devices with take_damage (power_source, alarm_eye, security_turret itself; mask 1|2|4|8) count as pawn hits: a bolt hitting another turret/eye/supply damages it and uses DESTROY_SECONDS instead of world STUCK. No player/guard/civilian group check. UE BP_TATProjectile likely pawn-only. | Fix: restrict take_damage branch to player/civilian pawns; else fall through to world _stuck. Verify UE damage types on BP_TATProjectile.`

`game/src/devices/security_turret.gd:519-520,976-1024 | BROKEN | P2 | CONFIRMED (NEW detail): _fire() origin = SPOT_OFFSET muzzle + fwd*0.4 while spot/cone apex is the bare muzzle (_update_spot_aim) — projectile spawns 0.4 m ahead of the visible muzzle; fallback origin global+fwd*0.4+UP*0.2 vs muzzle .523/.194 inconsistent. Invented offsets, no UE value. Also public _fire() seam does not re-check can_fire (shipped tick path safe). | Fix: align projectile origin with authored muzzle (SPOT_OFFSET_M from _head_pivot); verify UE ProjectileSpawnOffset.`

`game/src/devices/security_turret.gd:229,667 | BROKEN | P2 | CONFIRMED (NEW): lose_sight_m is read from metric (:229) but NEVER consumed — can_see() (:667) always tests `distance > sight_m` (lead grep-verified: only 2 hits, decl+assign). Turret drops the authored LoseSightRadius retention that alarm_eye honours (:268) and guards honour. No-op today only because base Sight==LoseSight==12. | Fix: max_range = lose_sight_m while tracking/memory window, mirroring alarm_eye; verify UE LoseSightRadius per variant.`

`game/src/devices/security_turret.gd:245-268 | BROKEN | P2 | CONFIRMED (corrects lead's earlier "fixed" bullet): difficulty swivel table consulted ONLY for 360 variants with seconds<=0 (:253-268, picks Value.SwivelSeconds). Non-360 rows use per-instance _swivelSeconds + variant _swivelPauseSeconds/_swivelResetTime with NO difficulty overlay, despite authored absolute table 12/10/8 s, pause 3/2/1 (producer :1348). _difficulty_interval/_difficulty_alarm_delay patterns exist for fire/alarm but not swivel. | Fix: read _difficultyToSwivelSettingsMap[difficulty].Value.{SwivelSeconds,SwivelPauseSeconds,SwivelResetTime} overlaying per-instance only when authored.` 

`game/src/devices/alarm_eye.gd:80-154 | BROKEN | P2 | CONFIRMED: per-difficulty swivel multipliers dropped — producer emits _difficultyToSwivelSettingsMap (parse_devices.py:1414-1437; UseMultiplierInsteadOfSeconds=true, ×1.0/0.75/0.5 swivel, ×1.0/0.66/0.33 pause); consumer reads variant _swivelSeconds=10.0 / pause root 3.0 with no GameState.difficulty scaling (alarm-delay difficulty IS honoured :135-142). _swivelType per-instance parsed (parse_devices.py:1159) but never read by consumer. | Fix: apply difficulty multipliers when UseMultiplierInsteadOfSeconds; read _swivelType.`

`game/src/devices/pressure_plate.gd:91,203-217 | BROKEN | P2 | CONFIRMED (NEW): power gating inconsistent with UE _requirePowerToTrigger=true — sourceless plate (old_manor BP_Detector_PressurePlate_C_0) keeps _powered=true because configure() (:91) never forces _powered=false when require=true and source==null (security_beam does). can_trigger() (:216-217) therefore true; sourceless plate triggers unpowered. | Fix: in configure, `if power_required and source==null: _powered=false`, mirroring security_beam.`

`game/src/devices/ward_zone.gd:111-115,421-438 | BROKEN | P2 | CONFIRMED (NEW detail): direct activation FIXED, but hold is single `activate_hold_s` used both directions — Slow deactivate should inherit Base WardDeactivatePrompt hold 1.5 s (leaf-1: UE Slow CDO prints no own WardDeactivatePrompt, inherits Base), consumer uses Slow activate 1.0 s for both. Slow activate 1.0 correct; slow deactivate 1.0 vs authored-inherited 1.5. Marked UNVERIFIED on the inheritance (leaf-1 could not print the inherited value). | Fix: read WardActivatePrompt + WardDeactivatePrompt holds separately (deactivate_hold_s); verify Slow inherited deactivate hold from CDO.`

`game/src/devices/ward_zone.gd:391-497 | BROKEN | P2 | CONFIRMED (NEW): activate()/activate_from()/interact() ignore power_required/_powered/awake/alive — activating an unpowered ward sets active=true, plays cues, emits ward_activated, but _is_effectively_active() gates it off until power returns (then it springs on). get_interact_prompt likewise ungated. UE IsInteractable (turret pattern: eligible ∧ powered) not mirrored for wards. | Fix: gate interact/activate/prompts on awake and (not power_required or _powered); verify UE ward IsInteractable.`

`game/src/devices/security_beam.gd:132-143 | TECH_DEBT | P3 | CONFIRMED (axis question): `_pivot.basis = Basis(UP,yaw) * Basis(BACK,pitch)` — Basis(Vector3.BACK,·) rotates about −Z (roll axis), not pitch; BaseRotation Z is ignored entirely. Leaf-1 flags Basis(BACK)≠pitch vs SightModel/euler conventions; UE BaseRotation (FRotator X=pitch) bytecode not dumped. UNVERIFIED — NEEDS UE5 DUMP (BP_Detector_LightBeam graph). | Fix: confirm axis (`Basis.from_euler` or RIGHT-axis pitch) against extracted BP graph.`

`game/src/devices/alarm_eye.gd:460-473 | BROKEN | P3 | CONFIRMED (minor): take_damage death stops loop/flash/spot but leaves _alarmed=true; no revival path ships today so impact is nil, but any future revive-without-reset_alarm inherits stale alarm state. | Fix: set _alarmed=false, _alarm_hold_seconds=0 in death branch.`

`game/src/devices/turret_projectile.gd:272-285 | BROKEN | P2 | CONFIRMED (NEW): on raycast hit, _impact() runs but global_position is never advanced to hit.position — stuck bolt renders at the PREVIOUS frame position, stopping visibly short of the wall. hit.position available but unused. | Fix: global_position = hit.position (minus eps along direction) before _impact.`

`game/src/devices/device_layer.gd:252-300,522-575 | BROKEN | P2 | CONFIRMED + EXTENDED: dedup drops turrets <0.3 m same class/basis and vaults <0.5 m (vault drops silent); _record_basis_equal returns true when basis missing/non-array (any same-class near turret = duplicate); orphan-head hide (:556-573) hides ANY unadopted head within 0.3 m of any device — including an authored head unadopted because pairing radius is 0.01 m — leaving a turret headless. | Fix: condition orphan hide on known dropped-duplicate ids; missing-basis must not read as equal; bind heads by authored identity.`

`game/src/devices/security_turret.gd:996-1024 | INVENTED_LOGIC | P3 | CONFIRMED: per-shot spot boost SPOT_ENERGY+8.0 for 0.12 s (invented values); timer restores captured base_energy rather than re-running _update_light_state — if power toggled off inside the 0.12 s window, stale nonzero energy is restored. | Fix: re-run _update_light_state() in the timer callback.`

`game/src/devices/security_turret.gd:566-574 | BROKEN | P3 | CONFIRMED (minor): is_interactable/get_interact_prompt check alive+powered but not awake (60 m cull) — unreachable in practice (interact reach ≪60 m). | Fix: none required; note only.`

OVERSTATED by leaf-1 (filed at corrected severity; do not quote leaf severities): turret deactivate alarm-persistence P1→P2 (above); noise_alarm restart P1→verified-clean (leaf-1 itself downgrades: restart-on-retrigger is documented behaviour, alias+range match authored Trap.NoiseAlarm — no defect confirmed); goo_pipe _clear_blobs unused-param P1→TECH_DEBT P3 (leaf-1: "no defect"); power_source _resolve_auto_reset P1→verified-clean (leaf-1 confirms W2 fix holds; residual set_power_state(false)-rearm P2→P3 UNVERIFIED noted); ward _apply_slow take_damage P1→no defect (player-only mask; guard has apply_damage not take_damage, ward never targets guards); vault CanBeLockpicked P1→cross-domain note (domain-07 lockpick owns it; leaf-1 verified no scoped regression); alarm_eye rotate-to-target P1 kept ONLY as the already-recorded gap (REWRITE_SUMMARY admits unimplemented) — not a new P1.

REFUTED by lead re-read (leaf-1 claims rejected; do not re-file): (1) pressure_plate _fire damage-type-not-routed "BROKEN P2" — plate DamageType.Physical is the only type and take_damage(amount,source) is correct; leaf-1 itself concludes "not defect vs UE physical". (2) pressure_plate _player_on_plate geometry BROKEN — leaf-1 concludes detection matches authored SphereComponent radius 0.45; visual oversize is the separate P3 already filed. (3) security_beam _fire missing deactivate dispatch — leaf-1: "no defect confirmed". (4) vault can_interact/locked BROKEN — leaf-1: "no" defect. (5) goo_pipe key-alignment BROKEN P1 — leaf-1 verifies producer/consumer keys align; no defect. (6) turret _fire() public-seam can-fire bypass as standalone P1 — shipped tick path is gated; only the origin-offset defect above is real.

Leaf-1 verified-clean (additions to claim table): turret sight/fire/alarm metric reads match generated (difficulty fire 1.0/0.5/0.33, alarm 2.0/1.0/0.25); projectile asset identity verified vs UE (FireArrow shaft + MI_MetalCleanA, 4000 cm/s→40 m/s, Damage 10, life 30 s) with speed/damage sourced from metric, fallbacks only when metric absent; beam trigger 0.5 s/reset 0.2 s/radius 0.10 m match BP_Detector_LightBeam; ward ZoneSize/GEs (slow 6 s ×0.25 + 50 magic, immunity 1.0 s) match CDOs, WardInitiallyActive=false honoured; noise_alarm alias+15 m match authored; junction/magnetic_lock/acoustic_portal honestly data-only (FIXED explicit nodes); vault variants/KF096 open timeline; goo_pipe metric keys aligned, cone/velocity authored.

Leaf-1 NOT INSPECTED: CXX header dumps (TAT_enums.hpp, ETATVisionPerceptionDeviceState headers — NOT ON DISK; enum ordinals rely on appendix RE, flagged UNVERIFIED), BP bytecode (ToggleLight/GetLightFlickerInterval/OnStateChanged), KF050/KF051/KF061 pixels (image rendering unavailable to leaf model; KF061 text description only), reference video (not played), Steam build (not re-checked), vfx_manager spawn internals, level_loader collider emission internals. Lead concurs; these remain honest negatives below.

## Counts

- Findings filed this pass (final): P1 ×8 distinct issues — #428 starts_on coalesce (Depth-1, refined by leaf-3, confirmed leaf-1), turret memory live-tracking (devices closure, live-confirmed), guard_alert cap bypass (leaf-2 upgrade), reaction_roles combat-cap reopen (leaf-2 NEW), parse_devices census fail-open (leaf-3), noise_alarm 0.5 s modal default (leaf-3), parse_hearing consumer fail-open (leaf-3), test_devices_power_defaults ratchet + retired hearing suites (leaf-3), turret projectile damaging devices via take_damage-first impact (leaf-1 NEW). P2: ~85 rows across sections (many Depth-1 rows superseded/refined by leaf versions; leaf-1's 39 findings adjudicated: 18 confirmed/corrected, 7 overstated→downgraded, 6 refuted). 0×P0.
- REWRITE_SUMMARY claims checked: 7 (6 verified, 1 not fixed/#428).
- Prior-audit-06 rows dispositioned: 6 FIXED (timer, shadow decision, eye rotation [partial], ward, flicker, projectile) + turret difficulty swivel; remainder STILL PRESENT or closed in leaf/closure sections as marked.
- Files in scope: 51 tracked `.gd` under `game/src/ai|devices|stealth` (via `git ls-files`); line-by-line coverage: AI/StateTree leaf 21/21 files; stealth leaf 3/3 + producers full; devices by lead reads (see Devices closure NOT INSPECTED list).

## RETURNED record + NOT INSPECTED (honest negatives)

All three Depth-2 scopes are now closed and returned: AI/StateTree leaf
(21/21 files, 11,869 lines), stealth/producers/tests leaf (3/3 stealth
files, 3 producers full, 10 test files), and devices leaf (16/16 files,
5,512 lines, late return merged above with lead adjudication; Depth-1
lead reads in the Devices closure section corroborate its confirmed
rows). Remaining genuinely-unread scopes, stated honestly with no claim
made: CXX header dumps / BP bytecode (TAT_enums.hpp, ToggleLight,
GetLightFlickerInterval — not on disk; enum/flicker constants rest on
appendix RE extractions, flagged UNVERIFIED); KF050/051/052/053 stills
pixels and reference video (leaf model cannot render images; KF061 text
description only); vfx_manager spawn internals; level_loader collider
emission internals; check_devices_runtime.py gate wiring; any Godot
execution (read-only lane — no make/Godot/gates run by directive).
Rows marked "(prior lines)" in the Depth-1 section were carried from `docs/audit_line_by_line/06_turrets_evileyes_npcs.md`; each is either confirmed, refined, or superseded in the leaf-2/leaf-3/devices-closure sections below it — quote the confirming section's lines as HEAD evidence.
