# LANE 6 — turrets + light beams (`turret-detection`, `turret-handles`, `turret-prompt`, `beam-slabs`)

Branch: `feat/playtest-1203-parity-sweep`. Hunt AND fix, no commit/push/branch-switch.
Constraint compliance: no Godot runs (all verification is code/extracted-data/frame
inspection + `gdparse`/`gdlint` + `python3 tools/test_*.py`); never edited `extracted/`,
`game/assets/ue/`, `game/data/generated/`, `game/src/core/level_loader.gd`,
gate/tooling JSON, or `docs/FIDELITY_GAPS.md`. Findings per claim carry
frame timestamp + keyframe + code `file:line` + extracted-data ref.

Related OPEN issues (extended, not duplicated): #313 (street white bars),
#239 (parlor slabs; acceptance: edge/angle fade added, no card silhouette at
grazing angles).

---

## 1. Fix shipped (in-lane, additive, probe-safe)

**Turret-head adopt/release asymmetry — `clear_spawned()` destroyed 229 authored heads.**

- `game/src/devices/device_layer.gd:280-297` (`_adopt_beam_cards`) is symmetric:
  cards are never reparented and `clear_spawned()` calls `release_beam_card()`.
  `ward_zone.gd:289-310` is symmetric (visibility only, released in
  `clear_spawned()`).
- `security_turret.gd:adopt_turret_head` (old) **reparented** the loader's
  per-instance `SM_TurretHead` under the device but recorded no provenance and
  had no release; `device_layer.gd:clear_spawned` (old) never released heads —
  so a same-instance re-spawn (`spawn_for_map` after `clear_spawned`, which the
  layer advertises as safe, `device_layer.gd:162`) freed all 229 authored head
  nodes with their devices. Next spawn falls back to the GLB (same mesh, but
  the authored per-instance nodes are gone for the process).
- Fix (`security_turret.gd:142-152,328-339,482-530`, `device_layer.gd:167-172`):
  adopt records `_head_original_parent` + `_head_base_xform`; new
  `release_turret_head()` restores parent/world transform (mirror of
  `release_beam_card`), recreates the GLB fallback via extracted
  `_ensure_fallback_head()` (shared with `_build`, no behavior change);
  `clear_spawned()` calls it; new `has_turret_head()` mirrors `has_beam_card()`.
- Verification (no Godot per lane constraints, so **not live-verified**):
  `gdparse` exit 0 on both files; `gdlint` violation count identical before/after
  (23 pre-existing, 0 new); `python3 tools/test_parse_devices.py` PASS (21
  checks) + `tools/test_parse_devices_coverage.py` PASS (3 checks) — producers
  untouched. Spawn-path behavior unchanged, so pinned
  `game/tests/probe_pt_turrets.gd:113-120` (229 devices / 229 heads / 229 adopted /
  one head per turret) and `run_tests.gd:70.6` still hold by inspection — a Godot
  lane should run `probe_pt_turrets.gd` + `probe_turret_tracking.gd` live.
- Regen needed? **No** (code only, no producer/data change).

---

## 2. Claim-by-claim findings (all Four sub-questions)

### (a) White ball at turret base vs lamp colors — NO port bug; state machine is wired, both runs show pre-detection instants

- Port lamp geometry matches authored to the centimetre: authored
  `CameraViewLight.RelativeLocation = (52.34, ~0, 19.39) cm`
  (`extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json`,
  `CameraViewLight_GEN_VARIABLE`) vs port `SPOT_OFFSET_M = (0.523, 0.194, 0)`
  (`security_turret.gd:46`); authored `LightColor D1E4FF`, 36°/30° cones,
  intensity 15, 11 m range vs `security_turret.gd:42-45`.
- Actor origin == head height (not base): `SM_TurretHead` instance pos ==
  turret actor pos exactly (e.g. `BP_SecurityTurret_180_C_1` at
  `(5.52, 11.5, -27.26)`, `game/data/generated/levels/Guildhall/Guildhall_Gameplay.tatlevel.json`
  + `devices_runtime.json`). So the port `LensLamp` sphere sits in front of the
  head, **not** at the base. The PCKF15 ground-level white ball
  (`03:10`, `PCKF15_03m10s_turret_wide.jpg`, ~(665,688)) is therefore NOT the
  turret lamp; best remaining candidate is a nearby `SM_LightBeam_Bulb/Lens`
  emitter (134 sets; emitter MI `/Game/Art/Gameplay/LightBeam/MI_LightBeam`
  carries `Emissive Color [1.0,0.689,0.266]` + `Core Fresnel Emissive 31.74` +
  `Brightness 2.0`, `game/data/generated/materials.json`) — unconfirmed without
  a run, recorded as open (see §4).
- Detection state machine is present AND wired, not unwired:
  `can_see()` range(12 m)/±15°/LOS-mask-1|2|4|8 (`security_turret.gd:≈490`),
  `alarm_delay_s` 2.0/1.0/0.25 s + 10 s reset (`:101-102`), `_raise_alarm` 25 m
  stim + crimson lamp (`:≈645`, PORT_DECISION), immediate fire on `can_see`.
  Suite pins it (`run_tests.gd:70.6`, `probe_turret_tracking.gd:17,43,154-197`).
- `03:10` PCKF15 (player ~1.5 m ahead, turret facing camera, lamps white, no
  fire) vs `01:36-01:46` steam KF13/KF14 (also no detection, lamps white then
  warm-yellow): NEITHER run shows white→yellow→flashing, and the authored
  progression colors are **not in the export** — `UpdateLightColor()` takes
  `ETATVisionPerceptionDeviceState` but its graph/color literals are absent from
  the JSON dump (declaration-only `Function` export). The "progression" is
  unverified folklore; steam yellow reads as exposure/distance (warm roof wash
  in KF14). PCKF15 is consistent with a pre-`alarm_delay` instant, an off
  `180_Triggered` variant (69 of 229 start off; lamps would still show authored
  static-bulb white), or brief FOV edge — indistinguishable in a still. NO FIX:
  changing idle/spotted colors would contradict the PORT_DECISION pinned by
  `probe_turret_tracking.gd` without authored values.

### (b) Handles-attached vs tripod — NO model-assembly bug; the two runs show different objects

- Port `03:10` PCKF15: tripod legs ARE present (both outer legs + feet visible);
  "handles at sides" = authored `SM_TurretSwitch` + `switch_handle` lever
  (`BP_SecurityTurret.json` mesh list; `SwitchRoot/SwitchPivot` components;
  GLBs present: `game/assets/ue/Content/Art/Gameplay/Turrets/BoltTurret/`
  `SM_TurretSwitch.glb`, `SM_TurretBaseWall.glb`, `SM_TurretBulb.glb`,
  `SM_TurretHead.glb` all exist; fallback path in `security_turret.gd:331`
  resolves).
- Steam `01:36` KF13 / `01:46` KF14: tripod body + white/warm-yellow lamps (match);
  the prominent crank handle + linkage arms are on the **1P zipwire launcher
  viewmodel**, not the turret (`thief_character.gd:4572-4603` crank bones;
  HUD `CRANK/LAUNCH/[HOLD]CRANK`). No handle interaction exists on the turret
  in either build. PCKF26 (`05:20`) wall mounting = authored `SM_TurretBaseWall`
  variant, not a placement bug. NO FIX.

### (turret-prompt) Absent at turrets in both builds — NO FIX (wording unavailable, would be invented)

- Port: turret has no `interact()`/`get_interact_prompt()` and is not in
  `interactables` (only `power_source.gd:71,105-116` offers `[F] POWER OFF/ON`,
  which is what PCKF23 `04:51` shows — system works elsewhere).
- Authored: `TATInteractableToggle` + `RepairInteractionBoxTrigger` exist on
  `BP_SecurityTurret`, but the trigger name says **repair-gated** and
  `IsInteractable(InteractingCharacter)` graph + prompt strings are absent from
  the export; `game/data/generated/gameplay/interactables.json` has **0**
  turret hits. Steam pair-missing (`01:33-01:48`, only `CRANK`/`LAUNCH`/
  `[HOLD]CRANK`). Adding a prompt would invent wording against the
  preserve-authored-contracts rule. If a future lane wires repair interaction,
  the seam is `security_turret.gd` (this lane) following the `power_source.gd`
  pattern — flagged, not built.

### (c) Beam cards: opaque stepped bars vs soft cones — root-caused; fix BLOCKED by pinned probe (needs a Godot lane)

- What PCKF17 (`03:28`) shows vs steam: the port bar is a **detector card**
  (straight, constant width, up to 19.95 m single span — log
  `BEAM_FIX cards=134 max_scale=195.5 max_length_m=19.94`; devices span
  0–19.95 m, 11 near-overlaps <30 cm, 0 end-to-end chains in
  `devices_runtime.json` analysis). Steam's soft **cone** (KF14) is the
  **turret spotlight** (CameraViewLight + authored `M_LF_Spotlight`
  light-function, ignored by the port `SpotLight3D`, `security_turret.gd:285-293`)
  — different object. The interior-bar variant is steam-pair-missing, so "cone"
  is not the target look for cards; "thin soft line" is.
- Why the cards read hard/opaque in port (three stacked, all documented):
  (1) HDR energy `beam_color(5.0,4.38,3.52) * emissive 3.0` at centre-line
  alpha ~0.56 + 3-layer additive stacking on the crossed-card + octagonal core
  clips to white (`tat_beam.gdshader:99-110`); (2) the authored noise breakup
  (`T_Noise2/T_Noise_01` masking the 1 m side lobe) is deliberately unapplied
  (`tat_beam.gdshader:14-19`, "waits for a noise-mask lane"); (3) the authored
  `EdgeFadePower 0.5` is deliberately unapplied (`:26-29,61`) — and #239's
  acceptance explicitly demands it ("no card silhouette at grazing angles").
  PCKF17 proves the header's "no visible card silhouette" premise wrong.
- BLOCKED: `game/tests/probe_p1_beams.gd:125-140` pins the omission
  (`EdgeFadePower … (exposed, not applied` must be present;
  `edge_fade_power *` must be ABSENT). Implementing the #239 acceptance
  (per-face `pow(abs(dot(N,V)), 0.5)` angle fade — geometry-only, no invented
  centre/noise) requires changing that probe in the same commit, which per
  AGENTS.md needs a live Godot run to prove the old assertion contradicted UE
  ground truth. I did not make an unverifiable shader change. The "stepped
  joints"/brighter blocks are consistent with overlap double-brightening on
  chained spans + the stretched octagonal core, but composition cannot be
  settled without a run. Issue #313's "white bars" predate the exact-MI shader
  path only if some cards carry non-`MI_LightBeam_SM` overrides — all 134
  detector slots map to `MI_LightBeam_SM` (`mesh_materials.json`), so the
  street bars are the same hard-card rendering, not a fallback-material bug.
- Statue-head blowout (PCKF17 top-centre) = (1) HDR stacking, exposure-lane
  territory. No lane-6 change.

### (d) PCKF29 (`05:40`) faint vertical streaks — RULED: frozen rain, not beam cards; no lane-6 fix (rain lane owns it)

- Evidence: streaks are vertical, dim gray, multiple, spread across the frame
  (top-centre ~(885,40-250), right ~(1390,470-620) etc.) behind the pause modal.
  Beam cards are bright HDR (clip white, cf. PCKF17/PCKF24 bars) and localized
  spans; these are neither. Orientation (vertical = fall direction) + dimness +
  multiplicity match the port's known sparse-vertical rain rendering
  (`rain-fidelity` tag: PCKF01 thick vertical bars; PCKF24 thin slashes) frozen
  by the pause modal. Touching this would mean editing precipitation/pause
  code — another lane's files — so per instructions: reported, not fixed.

---

## 3. Files changed

- `game/src/devices/security_turret.gd` — provenance fields, `_ensure_fallback_head()`
  extraction, `adopt_turret_head` provenance, new `release_turret_head()` +
  `has_turret_head()`.
- `game/src/devices/device_layer.gd` — `clear_spawned()` calls `release_turret_head()`.
- This file (`docs/reference/clip_20261203_port/lanes/LANE6_turrets_beams.md`).

Deliberately NOT changed (with reason): `tat_beam.gdshader` (probe-pinned,
needs live run — §2c), turret lamp/detection colors (authored values absent —
§2a), turret prompt (no authored strings — §turret-prompt), `level_loader.gd`
(shared, forbidden), rain/pause code (another lane — §2d).

## 4. Open questions (need a Godot-run lane or another lane)

1. Edge/angle fade: implement per-face `EdgeFadePower` fade in
   `tat_beam.gdshader` + update `probe_p1_beams.gd:133-140`, verify with
   `probe_p1_beams.gd` and the KF27 ROI (`no_cream_slab_10pct`) live. (Beam lane.)
2. Authored perception colors/flash cadence: recover `UpdateLightColor` graph +
   `GetLightFlickerInterval`/`FlickerLight` literals from a fuller export; until
   then the crimson PORT_DECISION stands. (Data/export lane.)
3. Turret repair interaction: confirm `IsInteractable` gating (broken-only?) and
   verbatim prompt from `TATInteractableToggle` data; seam ready in
   `security_turret.gd`. (Interact lane.)
4. PCKF15/PCKF17 floating white ball: confirm identity in-game (beam-emitter
   bulb vs LensLamp vs loot glint) by selecting instances along the view ray.
5. PCKF17 bar joints: in-game, walk the span; count overlapping card instances
   vs fallback `BeamVisual` cylinders (`has_beam_card()` false) vs emitter
   assemblies on the line; check `beam_cards_adopted` == 134 in the full log.
6. PCKF24 (`05:00`) vertical gray bar (~x=180, y=250-455): unidentified —
   possibly a distant beam card under 18.75–25 m fade or a fence/rain artifact;
   out of lane-6 scope to chase without a run.
