# Lane 8 — Player animations (zipwire-reload-anim, player-anims)

Branch: `feat/playtest-1203-parity-sweep`. No Godot runs per lane orders;
evidence is code path + producers + generated data + clip frames only.

## Verdict

The reload contortion is an **absent state**, not a missing/blended anim and
not a wrong bone mapping:

1. **Not missing** — all four reload clips are parsed and consumed
   (manifest 995/995, meta coverage 995/995, `check_anim_meta.py` PASS).
2. **Not bone mapping** — the 1P loop retargets onto the 1P arm skeleton
   (code comment: 162/162 shared bones), the gear uses a dedicated
   same-skeleton rotation retarget, and the visible-handle fix
   (`crank_arm`, not `crank_handle`) is pinned by
   `game/tests/probe_viewmodel_truth.gd:49-68`.
3. **Absent state** — the port loops the 1.33 s `Reload_Loop` excerpt for the
   whole 6 s crank and never plays the authored `CrankStart` / `CrankLoop` /
   `CrankFinish` sections, nor the `ToolAnimationEvent` notify that drives the
   gear montage to its `Finish` section. `get_sections()` has no gameplay
   consumer (only `run_tests.gd` suite 75 asserts on it). The gear player
   approximates Start→Loop (`_start_gear_crank` → `_tick_gear_crank`) but
   `Finish` never plays on either skeleton; completion snaps via
   `_tp_crank_stop` + loop-to-idle blend.

No contortion is observable in this run because there is nothing to contort:
the viewmodel is static/intact in every cited frame (see frames below), and
no crank was captured mid-motion. Steam shows what the motion should be
(crank handle + `CRANK` ring, KF12–KF14).

## Evidence (frame + keyframe + code + extracted data)

| # | Claim | Frame / keyframe | Code file:line | Extracted-data ref |
|---|---|---|---|---|
| 1 | Port viewmodel static/intact, no reload anim | `02:01` `PCKF11_02m01s_gate_purple_orb.jpg` (FULL) | — | BREAKDOWN `zipwire-reload-anim` NOT-VISIBLE |
| 2 | Same, cable anchor + aimed-up gun intact | `04:31` `PCKF22_04m31s_facade_cable_orbs.jpg` (FULL) | — | BREAKDOWN PS15 |
| 3 | Same, rain street + roof | `05:00` `PCKF24`, `05:08` `PCKF25` (FULL) | — | BREAKDOWN PS17 |
| 4 | Same, truck yard | `05:26` `PCKF27_05m26s_truck_escape.jpg` (FULL) | — | BREAKDOWN PS18 |
| 5 | Only prep-model pose + static 1P hands | `00:50` `PCKF06_00m50s_mission_prep.jpg` (FULL, Spider) | `thief_character.gd:1067` (`mesh_root.visible = false`; 3P body hidden in 1P) | BREAKDOWN `player-anims` LIMITED |
| 6 | Steam: crank handle + `CRANK` ring + gloved 1P hands | `01:32` KF12 (progress ring), `01:36` KF13, `01:46` KF14 | — | steam KEYFRAME_INDEX `KF12_01m32s_roof_tiles_crank.jpg`, `KF13_01m36s_turret_white_lamp.jpg`, `KF14_01m46s_turret_yellow_beam.jpg` |
| 7 | 1P crank = looped `Reload_Loop` excerpt | role selection while cranking | `thief_character.gd:4310` (`_select_fp_anim_role` → `zipwire_crank`), `animation_library.gd:106` | `anims_meta.json`: `AN_ThiefNisha_Zipwire__Reload_Loop` sequence 1.333333 s, no sections/notifies |
| 8 | Authored 1P reload = 4.35 s montage, UpperBody, 3 sections + gear-driving notify | — (never played; parsed only) | `animation_library.gd:277` (`get_sections`, no gameplay caller) | `anims_meta.json`: `AN_ThiefNisha_Zipwire__Reload_Montage` montage 4.353333 s, slot `UpperBody`, sections CrankStart `[0, 2.416667]` / CrankLoop `[2.416667, 3.416667]` / CrankFinish `[3.416667, 4.353333]`; notify `AnimNotifyState_ToolAnimationEvent_C` t=0 dur=3.416667 payload `ToolMontage=AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage`, `FinishMontageSectionName=Finish`; source `extracted/json/Art/Animation/ThiefNisha/Anim/Zipwire/AN_ThiefNisha_Zipwire__Reload_Montage.json` |
| 9 | Gear start IS the notify-driven montage; loop follows; Finish never plays | 6 s crank path | `thief_character.gd:2116` (`_begin_wire_crank`), `:4465` (`_start_gear_crank`), `:4479` (`_tick_gear_crank`), `:4489` (`_stop_gear_crank`), `animation_library.gd:608` (`GEAR_CLIPS`) | `anims_meta.json`: gear montage 4.353333 s, sections Default/Loop/Finish `[0, 2.416667, 3.416667, 4.353333]`; gear loop sequence 1.333333 s |
| 10 | 3P `AN_Zipwire_Crank_Montage` plays on the hidden rig (harmless) + handle spin is the visible part | crank tick | `thief_character.gd:4542` (`_tp_crank_start`), `:4578` (`ZIPWIRE_CRANK_BONES = crank_arm first`), `animation_library.gd:591` (`TP_CRANK_CLIPS`) | `anims_meta.json`: `AN_Zipwire_Crank_Montage` montage 4.666666 s, slot `UpperBody`, sections CrankStart `[0, 2.240913]` / CrankLoop `[2.240913, 3.6]` / CrankFinish `[3.6, 4.666666]`; notify `ToolAnimationEvent_C` t=0 dur=3.6 → `ToolMontage=AN_Zipwire__Gear_Zipwire_Reload_Montage` (Thief path, distinct from the ThiefNisha pair the port's gear player uses) |
| 11 | Hang without crank holds `CastIdle`, not the authored `Dangle` pose | hang-idle role | `thief_character.gd:4310` (`is_wire_hanging` without `_is_cranking` → `zipwire_cast_idle`) | `anims_meta.json`: `AN_ThiefNisha_Zipwire_Dangle_Idle` sequence 1.533333 s exists; zero references in `game/src` (only `manifest_audit.py:114` lists the `BS_Zipwire_Dangle` blendspace as unsupported for conversion) |
| 12 | No third-person body anywhere in either run | whole runs | `thief_character.gd:1067` (hidden except takedown presentation) | port BREAKDOWN `player-anims` LIMITED; steam BREAKDOWN `player-anims` 1P-only |

## Parsed-but-unconsumed vs genuinely absent

Lane tables (`FP_CLIPS` 3 + `FP_TOOL_CLIPS` 47 + `GEAR_CLIPS` 2 +
`TP_CRANK_CLIPS` 1 + `TP_TAKEDOWN_CLIPS` 3 + `TP_COMBAT_CLIPS` 2 = 58 distinct
clips) all resolve in manifest + meta (pinned by the new
`tools/test_anim_consumer_pins.py`, 133 checks). Parsed-but-unconsumed
highlights (all in manifest + meta, in no consumer table):

- `AN_ThiefNisha_Zipwire__Reload_Montage` — the full 1P reload with sections;
  only its `Reload_Loop` excerpt plays (absent Start/Finish choreography).
- `AN_ThiefNisha_Zipwire_Dangle_Idle` (+ `Dangle__Fast/Slow_*` directionals) —
  hang poses; port holds `CastIdle` on hang instead.
- `AN_ThiefNisha_Zipwire_Equip[_*]` / `__Unequip[_Montage]`, `__Cancel` —
  equip/unequip/cancel beats; no equip path plays them.
- `AN_Zipwire_Travel_Down/Fwd[_Start]`, `AN_Zipwire_CastIdle_*_Reach`,
  `AN_Zipwire_Spring__{Idle,Engaging,Engaged,Release}` — travel/spring
  variants; port reuses `CastIdle` for winch/hang (code comment at
  `_select_fp_anim_role` notes `AN_Zipwire_Travel_1P` retarget drops the tool
  below the camera, `muzzle y ~= -0.34`, so it is deliberately never
  selected — a documented retarget-position limitation, not verified live
  here).
- Directional locomotion families (`_Walk/Run_Bwd/Fwd/Left/Right`,
  `_Start/_Stop/_Pivot`, crouch + turn sets) — port reuses generic
  `walk`/`sprint`/`crouch` 1P clips.

Genuinely absent (referenced by a consumer table, in neither manifest nor
meta): `AN_GuardEnforcer_Lantern_VigilantSuspicious_Search` in
`LANTERN_CLIPS` (`animation_library.gd:62`). **Not fixed: guard lane owns
that table** — reported here only. No other lane-table clip is missing.

## Files changed

- `tools/test_anim_consumer_pins.py` (new) — stdlib-only pin test in the
  `make test-producers` convention: every 1P/gear/3P-crank table clip in
  manifest + meta; exact authored crank pairings (lengths, slots, section
  boundaries, `ToolAnimationEvent` payloads, gear-start == notify-driven
  montage); parsed-but-unconsumed pins for `Dangle_Idle` and the full 1P
  `Reload_Montage`.
- `game/src/player/thief_character.gd` (comment only, `_play_wire_crank_clip`
  docstring) — the 1P loop was misattributed as "1P viewmodel of .../Thief/
  Anim/Gear/Zipwire/AN_Zipwire_Crank_Montage". It is the looped excerpt of
  the ThiefNisha `AN_ThiefNisha_Zipwire__Reload_Montage`; the 3P
  `AN_Zipwire_Crank_Montage` is the separate Thief-path pair. Zero
  behavioral change.

## Fix summary

Root cause of the reload gap: absent section/notify state. The 6 s crank
loops a 1.33 s excerpt and stops both players abruptly (`_tp_crank_stop` /
loop-to-idle blend) instead of playing `CrankFinish` on either skeleton, and
the gear montage is advanced by a play-once-then-loop timer
(`_tick_gear_crank`) rather than the authored `ToolAnimationEvent` section
sync. Corrected the misleading contract comment so the two montage pairs
are no longer conflated, and pinned the whole contract in an executable
tools test. No producer change: `parse_anim_meta.py` already emits the
notifies/sections/slots the consumer ignores.

## Regen needed?

No. No producer (`tools/parse_*.py`) was modified; generated data is
untouched. `python3 tools/parse_anim_meta.py --check` → CHECK PASS,
`python3 tools/check_anim_meta.py` → PASS (995 clips, 213 montages,
3594 notifies, coverage 995/995, 0 warnings).

## Open questions (need a Godot run or another lane)

1. Should the full crank play `CrankFinish` (seek 1P + gear players to
   `CrankFinish`/`Finish` at `_crank_elapsed >= dur`) instead of the abrupt
   stop? Recommending yes, but implementing + verifying needs a Godot run —
   out of scope for this lane's no-Godot constraint.
2. Should hang-idle select `Dangle_Idle` over `CastIdle`? The Dangle clips may
   be full-body (not 1P-arm) authored — wiring them to the 1P rig without a
   retarget check risks the very contortion this lane ruled out. Needs Godot
   verification; left unwired.
3. Guard lane: `LANTERN_CLIPS` references the absent
   `AN_GuardEnforcer_Lantern_VigilantSuspicious_Search` (no manifest or meta
   entry). Falls back how? Not this lane's files — flagging only.
4. All claims above marked "code path + data" were not run live on `HEAD`
   (no Godot per lane orders); the new tools test and the two
   producer/gate checks were run (see verbatim outputs in the lane report
   back).
