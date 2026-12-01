# Slice audit: devices + level_loader/collision/lighting — 2026-12-01

HEAD `bb1fc88`. Scope: `game/src/devices/` (all 11 scripts) + `game/src/core/level_loader.gd`
(collision/volume/light/occluder paths), `game/src/core/collision/authored_collision.gd`,
`tools/parse_devices.py`, `tools/parse_tables.py` (volume producer), generated
`devices_runtime.json` / `audio_control.json`, extracted `BP_OneWayBarrier.json` + turret/audio rows.
Method: full file reads, producer↔consumer cross-checks, Python censuses of generated JSON
(headless only — no GPU, no Godot run, no writes to game/data). Pre-existing CONFIRMED
carried, not re-filed: #91 (black voids), #94 (turrets dead — visual falsifier pending).

## New issues filed

| # | Class | Anchors |
|---|-------|---------|
| #117 | Blocking volumes apply transposed basis (row-major read vs column-major producer) | `level_loader.gd:7301-7305` vs `_record_basis:8241-8247`, `device_geometry.gd:33-37`, `parse_tables.py:96-144` |
| #118 | Vertical ward/vine veils built on horizontal PlaneMesh | `vine_lock.gd:87-106`, `ward_zone.gd:221-241` (claims "native XY"), `vfx_manager.gd:1015-1032`; controls: QuadMesh at `level_loader.gd:7242`, `vfx_manager.gd:184`, `escape_gate.gd:95` |
| #119 | Vine sealed volume ≠ authored BlockerBox (thin axis swapped, 2× thick, 1 m proximity shatter) | `vine_lock.gd:49-57,187-200` vs `BP_OneWayBarrier.json` BoxExtent (4,128,168) half → full (0.08,2.56,3.36) thin-X |
| #120 | Turret + alarm_eye swivel ignores pause/reset; alarm drops variant 3 s pause | `security_turret.gd:291-299`, `alarm_eye.gd:224-228,93-95`; `devices_runtime.json` turret base pause 1 s/reset 3 s, alarm variant `_swivelPauseSeconds` 3.0 → 2.0 fallback |
| #121 | Turrets fully silent (4 authored cues unbound, 0 play_cue) | `security_turret.gd` + `turret_projectile.gd` (grep: no hits) vs `extracted/.../SecurityTurret/` 4 Play_ events, `audio_control.json` 11 rows |
| #122 | Turret projectiles absorbed by guards/civilians with zero effect | `turret_projectile.gd:44,76,94-103`; guard layer 4 (`guard_ai.gd:406`, no `take_damage`), civilian layer 8 (`civilian_npc.gd:144`, has `take_damage`, never called) |
| #123 | Alarm_eye sight origin hardcodes 0.6 m, ignores authored pov_backward 1.0 m | `alarm_eye.gd:198-199` vs all 6 variants `pov_backward_m=1.0`; cf turret reads it (`security_turret.gd:92`) |

## Checked and cleared (no issue)

- **Turret `power_required=false` is authored**, not a port default: CDO serializes
  `TATElectricalDeviceComponent._requirePowerSource=false`. The 222 turret←power edges
  are inert by design; consumer matches. Beam/plate `require=true` come from
  `_requirePowerToTrigger` in their CDOs. Alarm/noise `null→true` default is a documented
  guess with wide blast radius (179+133 devices) but no counter-evidence found.
- **Wards can activate**: 77/77 Guildhall and 57/64 Old Manor wards have inbound
  beam/plate/eye edges; the 7 edgeless Old Manor wards stay inert by design.
- **Stair exemption has full coverage**: all 48 stair/step meshes in `mesh_collision.json`
  match `find("stair")`; no `SM_Steps_*`-style orphans.
- **Light Y-bucketing left alone**: vertical cell split is arguably correct (stacked floors
  need separate lights); the dark-cell shortfall is the documented 160-cap tradeoff already
  tracked by #91. Filing it would dupe #91.
- **RectLight ≤0.01 skip and vault/goo/junction deferrals** are documented decisions.
- **`noise_alarm` port tag resolves**: `"noise_alarm"` → `AI.Stim.Hearing.Trap.NoiseAlarm`
  via `PORT_TAG_TO_STIM` (pinned by `test_hearing_ranges.gd` W6G.28/31/32) — not a silent-stim bug.

## Notes / open questions (not filed)

- Both perception scripts repurpose *backward* POV offset as *height* and ignore
  `near_clip_m=1.5`; UE near-clip semantics need confirmation first.
- `ward_zone` slow `Area3D.monitoring` toggles are dead (detection is a manual segment test)
  — harmless, noted for whoever touches the file.
- `power_source` destroyed (broken) state is permanent (reset timer only arms when not broken)
  — consistent, no repair path authored.
