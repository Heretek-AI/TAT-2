# LANE 0 — Phase 2 synthesis (read-only; no code, no Godot, no normalize)

Branch `feat/playtest-1203-parity-sweep`. HEAD verified live via `git log`: `47457a2`
(matches the standing main tip). Working tree at synthesis time already carries all
nine lanes' edits (`M` 9 files incl. `weather_visuals.gd`, `mission_controller.gd`,
`device_layer.gd`, `security_turret.gd`, `thief_character.gd`, `hud.gd`,
`contract_table_ui.gd`, both `probe_*.gd`; `??` `ladder_truck.gd`,
`test_ladder_truck.py`, `test_anim_consumer_pins.py`, both `clip_*` ingest dirs).
This file is the lane's only output. Nothing below is "verified" beyond static
evidence (lane file + section, or frame + keyframe + code `file:line`); every fix
reported by a lane is **not live-verified** (no lane ran Godot).

---

## 1. Per-lane tabulation (fixed / not-a-bug / blocked-on-X / open-question)

### LANE 1 — weather + Den (`LANE1_rain_den.md`)

| # | Item | Status | Refs |
|---|---|---|---|
| 1 | Rain streak aspect 0.035→0.019 (authored 1.5×55.0 ratio) | FIXED (1 file: `game/src/core/weather_visuals.gd:501-513`) | LANE1 §Fix; `PCKF01_00m02s_main_menu.jpg` 00:02 vs steam `KF01`; probe-144–147 conditions preserved by inspection |
| 2 | Menu street dry (map_hint "" → wet fails closed 0.0) | REPORTED, needs level-loader owner | LANE1 §claim 5; `level_loader.gd:1083-1092`, `:8122-8134`; `main_menu.gd:187-191` |
| 3 | Den overexposure (tonemap 1.9 vs authored 1.5 + glow stack) | REPORTED, needs missions owner | LANE1 §claim 6; `mission_controller.gd:1175-1176`; `PCKF02` 00:13 / `PCKF04` 00:37 vs steam `KF02`/`KF05` |
| 4 | Menu lens-drop shader | Verified already-correct, no change | LANE1 §claim 4; `tat_lens_rain.gdshader:2-7` |
| Q1 | Single flat alpha 0.38 vs close/far bands | OPEN (needs capture iteration) | LANE1 §Open Q1 |
| Q2 | Missing splash/mist layers (1 drop layer vs authored 3) | OPEN (needs capture iteration) | LANE1 §Open Q2 |

### LANE 2 — map-table + mission UI (`LANE2_map_mission_ui.md`)

| # | Item | Status | Refs |
|---|---|---|---|
| 1 | Bug 3 "both manors glow" | NOT REAL (steam `KF03` 00:20 shows selected-only highlight; port matches) | LANE2 §Bug 3; steam `KF03_00m20s_map_table_manors.jpg` vs port `PCKF02` |
| 2 | #254 grow/shrink "only the manor grows" | NOT REPRODUCED in HEAD (symmetric path `mission_controller.gd:1870-1910`); recorded | LANE2 §#254 |
| 3 | Guildhall splash resolved to OldManor texture | FIXED (`contract_table_ui.gd:16-21`, `_splash_for :402-437`) | LANE2 §Fix; port `PCKF05` 00:43 |
| 4 | Modal core text / durations / token size ratio | Verified correct, no fix | LANE2 §Evidence rows 4–6 |
| Q1–Q3 | Elway-toggle hunt strip; per-map anim assert; contract-list flow question | OPEN (E2E/test-lane + UI owner) | LANE2 §Open 1–3 |

### LANE 3 — guards + orbs (`LANE3_guards_orbs.md`)

| # | Item | Status | Refs |
|---|---|---|---|
| 1 | 4 port guards spawned-but-off-route | WORKING AS PINNED — do NOT "fix" (ratchet C_20-in-Lounge; S19/S20-empty) | LANE3 §0(a), §1.1–1.5; log `guard spawn: …selected=4…`; `probe_guard_positions.gd`, `probe_route_npcs.gd` |
| 2 | Purple discs = slow-ward veil violet (activation-dependent); red disc = alarm-eye flash | NARROWED, not fixed (loader/devices-owned render paths) | LANE3 §2.3 table; PCKF10/11/16/22/27 vs steam KF18 |
| 3 | Steam orb = third atmospheric object, port has no counterpart | RECORDED (no port object to fix toward) | LANE3 §2.2 |
| 4 | Loader drops `require_variant`/`spawn_type` for guard_spawns | FLAGGED — **partly superseded at HEAD, see §5** | LANE3 §5; `level_loader.gd:4495-4508` literal claim still true; parallel #326 channel exists |
| Q-i/ii/iii | PCKF11 giant-orb mesh; ward activation log; ward-quad raster result | OPEN (need live Godot run, loader lane) | LANE3 §5, §3 pointers |

### LANE 4 — ground / sign / shed (`LANE4_textures_sign_shed.md`)

No code fix landed (all paths need `level_loader.gd`/shaders — forbidden to this lane).

| # | Item | Status | Refs |
|---|---|---|---|
| 1 | Ground flatness (PCKF15/17/27 vs steam KF11/12/15/18) | VERIFIED flat; producer binds present (D+N+ORM+weightmaps on disk) → needs loader/shader wet-puddle work | LANE4 §1; `level_loader.gd:1099-1124`, `:9105-9140`, `:8966-9102`; `tat_landscape.gdshader:130-168` |
| 2 | Courtyard McDonough/Cromwant floating billboard (PCKF16 03:20) | VERIFIED; steam-pair-missing; no placement/texture recovered → loader decal-projection fault, needs loader owner | LANE4 §2; `level_loader.gd:7586-7638`, `:7478-7538` |
| 3 | Cream shed-door wash (PCKF26/24/23 vs steam KF17 dark wood) | VERIFIED; all candidate PNGs bound → loader door/glass/WorldGrid runtime, needs loader owner | LANE4 §3; `level_loader.gd:1928-2001`, `:2553-2582`, `:1736-1743` |
| Q1–Q5 | Live leaf/metas; decal actor identity; backing surface; weighted-vs-single miss; PCKF23 glyph vs glass | OPEN (one live Godot run each) | LANE4 §Open 1–5 |

### LANE 5 — truck ladder (`LANE5_truck_ladder.md`)

| # | Item | Status | Refs |
|---|---|---|---|
| 1 | Ladder truck static dressing, zero interactables | ROOT-CAUSED (batched MultiMesh; `TATInteractableToggle` linkage dropped; `devices_runtime.json` 0 refs) | LANE5 §1; port PCKF27 05:26 vs steam KF15/KF16 |
| 2 | `[F] PULL SWITCH` toggle + 5 s smoothstep + per-instance extension + Wwise events | FIXED (new `game/src/interact/ladder_truck.gd`; +83/−0 `mission_controller.gd:604,1073`; `tools/test_ladder_truck.py` 50/50) | LANE5 §3; CDO `LadderExtension` 500/580/400 cm; `ST_Interactables.PromptPullSwitch` |
| Q1–Q5 + producer note | In-game prompt/adopt-top check; wheel spin; loop-stop; no-climb rule; **emit `LadderExtension` into tatlevel actors** | OPEN (Godot lane + producer follow-up) | LANE5 §5 |

### LANE 6 — turrets + beams (`LANE6_turrets_beams.md`)

| # | Item | Status | Refs |
|---|---|---|---|
| 1 | `clear_spawned()` destroyed 229 authored head nodes (adopt w/o provenance or release) | FIXED (`security_turret.gd:142-152,328-339,482-530`; `device_layer.gd:167-172`) | LANE6 §1 |
| 2a | White ball vs lamp colors | NO PORT BUG (lamp geometry cm-exact; both runs pre-detection; authored progression literals absent from export) | LANE6 §2a; PCKF15 03:10 vs steam KF13/KF14 |
| 2b | Handles-attached vs tripod | NO BUG (handles = authored `SM_TurretSwitch`; steam crank = 1P viewmodel) | LANE6 §2b |
| 2-turret-prompt | No prompt at turrets | NO FIX (absent in both builds; wording would be invented; `interactables.json` 0 turret hits) | LANE6 §turret-prompt |
| 2c | Beam cards hard/opaque vs soft cone | ROOT-CAUSED (HDR stack + unapplied noise + unapplied `EdgeFadePower` 0.5) but **BLOCKED on pinned probe** `probe_p1_beams.gd:125-140` (needs live run to change) | LANE6 §2c; PCKF17 03:28 vs steam KF14; `tat_beam.gdshader:14-19,26-29,61,99-110` |
| 2d | PCKF29 streaks | RULED frozen rain, rain-lane owns | LANE6 §2d |
| Q1–Q6 | Edge-fade implementation; perception colors; repair seam; white-ball identity; bar joints; PCKF24 grey bar | OPEN (Godot lane / export lane / interact lane) | LANE6 §4 |

### LANE 7 — traversal + grapple (`LANE7_traversal_grapple.md`)

| # | Item | Status | Refs |
|---|---|---|---|
| F1 | Zipwire mid-air stranding (release swallowed in hang-without-crank; `velocity=ZERO` freeze) | FIXED (`thief_character.gd:1245-1255`; `probe_zip_release.gd` F1 case) | LANE7 §F1; extends #254/#235/#247 |
| F2 | Silent grapple-denial (all rejections `return false`, caller ignores) | FIXED (deny TTL + `Play_UI_Invalid` + reticle red-X; `thief_character.gd:493-498,3317-3337,1634-1636,1573-1574`; `hud.gd:554,584-591,3928`; probe F2 case) | LANE7 §F2; PCKF11/PCKF22 show fire leg functional |
| F3 | Guildhall-stairs invisible ceiling | EXONERATED as coalesced-AABB/NoCollision mishandle (census: all 13 stair paths per-element; entrance assembly clean; named authored-visible marginal spots recorded, NOT fixed — UE parity) | LANE7 §F3; `mesh_collision.json` + POI tatlevel; `probe_collision_ceiling.gd` census gate added |
| Map-table #254-3 | Per-map grow/shrink branch | STOPPED at lane boundary, handed to Lane 2 | LANE7 §Map-table item |
| Q1–Q3 | Which staircase; render-side check of marginal spots; deferred Godot verification | OPEN (route-anchored re-sweep; GPU lane; integrator) | LANE7 §Open |

### LANE 8 — player anims (`LANE8_player_anims.md`)

| # | Item | Status | Refs |
|---|---|---|---|
| 1 | Reload "contortion" | ABSENT STATE, not missing/blended/mis-mapped (6 s crank loops 1.33 s `Reload_Loop`; `CrankStart/Loop/Finish` + `ToolAnimationEvent` notify never played; gear `Finish` never plays) | LANE8 §§Verdict, Evidence rows 7–10; `animation_library.gd:106,277,608`; `anims_meta.json` montage 4.353333 s |
| 2 | Misleading contract comment (1P loop misattributed to Thief-path montage) | FIXED (comment only) + whole contract pinned (`tools/test_anim_consumer_pins.py`, 133 checks) | LANE8 §§Files changed, Fix summary |
| 3 | `LANTERN_CLIPS` references absent `AN_GuardEnforcer_Lantern_VigilantSuspicious_Search` | FLAGGED, guard-lane owns | LANE8 §Parsed-but-unconsumed + Q3 |
| Q1–Q2 | Play `CrankFinish`? Wire `Dangle_Idle`? | OPEN (need Godot; retarget risk) | LANE8 §Open 1–2 |

### LANE 9 — HUD/UI (`LANE9_hud_ui.md`)

All in `game/src/ui/hud.gd` (+20/−7); static review only.

| # | Item | Status | Refs |
|---|---|---|---|
| 1 | HP show/hide rule | Already-correct in HEAD (`hp_frac < 0.999`, since `5093dc8`); mirrors steam KF10→KF11 | LANE9 §1; `hud.gd:3821` |
| 2 | Objective header space; stack clip; stamina line at full; pause footer clip; hotbar anchor | FIXED (5 hunks: `:3417,:2678,:1502,:1611-1612,:3846-3848,:2616-2620,:1885`) | LANE9 §§2–3; PCKF10/11/15/29 |
| 3 | Red-fill squash fringe; KF11-full cause; endgame timer; pause modal vs steam | OPEN / test-locked (3 suites pin `size.x` scaling; W7E pins countdown) | LANE9 §5; `test_jam_damage.gd:209-214`, `test_t05_ui_contract.gd:342`, `e2e_tier1:1452-1458` |

---

## 2. Common parser-level root causes, ranked by cross-lane impact

Quantification rule: a lane counts as affected when its file names the cause with a
`file:line` (or exact probe/test pin) as root, pointer, or blocker.

### R1 — Adopt/reparent/projection asymmetry: provenance recorded on one path, destroyed on the other (4 lanes: L3, L4, L5, L6)

- **L6 fixed the destructive instance**: `adopt_turret_head` reparented the loader's
  per-instance `SM_TurretHead` with no provenance and no release, while
  `device_layer.gd:280-297` (`_adopt_beam_cards`) was symmetric; a same-instance
  re-spawn freed all 229 authored head nodes (`security_turret.gd:142-152,328-339,482-530`,
  `device_layer.gd:167-172`; LANE6 §1).
- **L5 created a new instance of the pattern**: `_adopt_ladder_truck_top`
  (`mission_controller.gd:631`) adopts the 2 nearest ladder MMI nodes per truck by a
  height heuristic with **no release path** and no `clear_spawned()` handling —
  the exact asymmetry L6 just removed, reintroduced for a new node family
  (LANE5 §3; L5 Q2 covers which-moves only, not teardown).
- **L4 points the same lens at decals**: a Godot `Decal` with a wrong basis/extent or
  no backing wall reads exactly like PCKF16 — UE `+X` vs Godot `−Y` basis fix
  (`level_loader.gd:495-508`), token gate (`:7478-7538`), `_build_decals`
  (`:7586-7638`) are the adoption surface (LANE4 §2).
- **L3 adds the visibility-lifecycle variant**: slow-veil `_veil.visible = active`
  (`ward_zone.gd:252`) with `WardInitiallyActive=false` (`ward_zone.gd:11-13`) —
  visibility adopted without an activation event on the route (LANE3 §2.3, §3).
- Rank first: the only cause proven process-destructive (229 nodes), with one fix
  landed, one fresh instance shipped, and two live pointers.

### R2 — Unparsed / unconsumed component classes and toggle linkage (4 lanes: L5, L6, L7-symptom, L8)

- Whole `TATInteractableToggle` linkage dropped: `BP_LadderTruckA` (CDO
  `TurnOn/TurnOffPrompt`, `LadderExtensionTimeline`, Wwise events) had **zero**
  runtime refs and `devices_runtime.json` had 0 truck/ladder refs (LANE5 §1–2);
  `BP_SecurityTurret` carries the same superstruct + `RepairInteractionBoxTrigger`
  with `IsInteractable` graph + prompt strings absent from the export and
  `game/data/generated/gameplay/interactables.json` holding **0** turret hits
  (LANE6 §turret-prompt).
- `LadderExtension` is not emitted by any producer: grep over `tools/` finds it only
  in `tools/test_ladder_truck.py:110-168` (pins), never in `tools/parse_tables.py`
  — the runtime reads per-instance centimetres from hardcoded constants until the
  producer follow-up lands (LANE5 §5.6).
- Knock-ons: authored crank `ToolAnimationEvent` notify parsed but with no gameplay
  consumer (`animation_library.gd:277` `get_sections` consumed only by suite 75;
  LANE8 rows 8–9); guard `LANTERN_CLIPS` references a clip absent from manifest+meta
  (LANE8 §Parsed-but-unconsumed, guard lane owns).
- Rank second: killed two interactables outright (one fixed, one unfixable without
  invented strings) and leaves anim/notify choreography dead.

### R3 — Fallback-tier overreach: plausible-but-wrong binds win over authored slots (4 lanes: L2 fixed, L4 ×2 items, L6 candidate)

- The mechanism is loader-side and counted: substring-guess tiers +
  `tat_fallback_tier` meta + flat-colour path (`level_loader.gd:1928-2001`,
  `:1984`, `:1993-2001`), WorldGrid door substitution (`:2553-2582`), glass path
  (`:1736-1743`) — LANE4 §3 fits PCKF24's bar and PCKF26's cream field to these
  paths with all candidate PNGs present on disk.
- L2 already fixed one instance consumer-side: stale `Content/` + cross-map
  `OldManor_D` candidates sorted ahead of on-disk authored Guildhall art
  (`contract_table_ui.gd:16-21`; LANE2 §Fix).
- L6's street-bar verdict depends on the same exclusion: all 134 detector slots map
  to `MI_LightBeam_SM` (`mesh_materials.json`), so the bars are the hard-card
  rendering, not a fallback-material bug (LANE6 §2c) — fallback overreach eliminated
  there, active in L4.
- Rank third: one fix landed, two items plus one candidacy still routed to the
  loader owner.

### R4 — Missing prompt/interact wiring with silent-failure legs (3 lanes: L5 fixed, L7 fixed ×2, L6 open-unverifiable)

- Positive pattern (L5): CDO exposes the verbatim prompt in **both** states
  (`TurnOnPrompt` + `TurnOffPrompt` = `PromptPullSwitch`), runtime mirrors it
  (`ladder_truck.gd:43,109-110`; steam KF16 verbatim `F PULL SWITCH`).
- Negative patterns (L7, both fixed): release swallowed in hang-without-crank
  (`thief_character.gd:1245-1255` vs hang branch `:1703-1705`); all grapple
  rejections silent (`:3324-3342`, caller `:1474-1486` ignores) — fixed with deny
  TTL + authored `Play_UI_Invalid` cue + reticle red-X (LANE7 §F1–F2).
- Unverifiable remainder (L6): repair-gated trigger exists but gating literals and
  strings are absent from the export — wiring it would invent wording against the
  preserve-authored-contracts rule (LANE6 §turret-prompt).
- Rank fourth: fixes landed wherever authored strings exist; the rest is correctly
  blocked, not debt.

### R5 — Deliberately unapplied authored response, frozen by probe pins (3 lanes: L1, L4, L6)

- Beam: `EdgeFadePower 0.5` exposed (`tat_beam.gdshader:61`) but not applied
  (`:26-29`, header `:14-19`); noise breakup likewise waits; `probe_p1_beams.gd:125-140`
  pins the omission so the #239 acceptance ("no card silhouette at grazing angles")
  cannot land without a same-commit probe change + live run (LANE6 §2c).
- Rain: single flat alpha 0.38 vs authored close 0.01–0.05 / far 0.3–0.5 bands;
  one drop layer vs authored 3 (CPU+GPU+splashes) + no mist (LANE1 Q1–Q2).
- Wet: `_is_wet_ground_material` token scope + rain-switch gate
  (`level_loader.gd:1099-1124`) and puddle mirror (`tat_landscape.gdshader:130-168`)
  carry the steam KF11/KF15/KF18 mirror that PCKF15/17/27 never show (LANE4 §1).
- Rank fifth: all three instances need capture iteration or a live run; blind tuning
  here would invent the compromise values.

### R6 — Dropped variant/spawn gating keys on the guard path (1 direct lane: L3; HEAD #326 changes the picture — see §5)

- Producer emits (`tools/parse_tables.py:1435-1462`, `:3101-3121`, `:3298-3356`); the
  `guard_spawns` record still drops them (`level_loader.gd:4501-4508` carries only
  pos/name/class/bucket/layers/source — verified live at HEAD).
- But HEAD (via `c0af8f7`, below `47457a2`) added the parallel channel: #262 fields
  travel verbatim into `scene_element_spawns` (`level_loader.gd:4017-4042`), are
  gated with checked/suppressed/unscoped counters (`:3530-3540,3573-3575,3792-3831`),
  and `mission_controller.gd:4381-4388` reads them — currently for `GUARD_DIAG`
  logging only, not selection.
- Rank last: the "dropped keys" defect is now a narrower "selection doesn't consume
  the channel that exists" follow-up (LO7), and any change must keep the L3-pinned
  gates (`probe_guard_positions` C_20-in-Lounge; `probe_route_npcs` S19/S20-empty).

---

## 3. New findings — the "17th+ bugs" sweep (no lane claimed these)

Method: re-read unclaimed keyframes (`PCKF13`, `PCKF20`, `PCKF28` at 1920×1080;
`KEYFRAME_INDEX.md` text for the rest) against both breakdowns. Each item carries
timestamp + keyframe + subsystem guess. All are leads for the owning lanes, not
verified defects.

- **N1 — HP-bar frame corruption on three further frames** (`02:45` + `PCKF13`;
  `04:13` + `PCKF20`; `05:38` + `PCKF28`): the red HP fill carries the same
  blue/purple fringe-and-ghost outline L9 recorded on PCKF15 (L9 §§1,5), with
  PCKF28 showing the heaviest break-up (fill edge reads torn, not just fringed).
  Subsystem guess: HUD `STRETCH_SCALE` squash path (`hud.gd`, L9 §1) — extends the
  test-locked fringe report to 4 frames; no new fix proposed (same 3-suite lock).
- **N2 — Wall-mounted `MCDONOUGH'S` sign exists in PCKF20 while the PCKF16 card floats**
  (`04:13` + `PCKF20_04m13s_yard_hanging_cloth.jpg` right edge: vertical
  `MCDONOUGH'S` wall sign, dark, legible; vs `03:20` + `PCKF16` floating pale-cyan
  `MCDONOUGH'S`/`CROMWANT` billboard): the same copy renders bound-to-wall in one
  frame and wall-less in another. Subsystem guess: level-loader decal
  placement/consumption (`level_loader.gd:7586-7638`, L4 §2) — sharpens L4 Q2/Q3:
  compare the PCKF20 instance's backing/extent against the PCKF16 card live.
- **N3 — Port terrace reads as unlit void vs steam's lamp-lit terrace**
  (`05:38` + `PCKF28`: balustrade + dark brick arcade, no city vista, no orb, no
  wall lamp; vs `02:08` + steam `KF18_02m08s_terrace_purple_orb.jpg`: balustrade +
  cool-white wall lamp + gas streetlamp + wet setts + purple orb + white-lamp
  turret). Caveat: view directions differ (port faces the arcade, steam the city),
  so this is a lighting/dressing lead, not a parity verdict. Subsystem guess:
  loader light allocation / authored-light acceptance (`level_loader.gd:4045-4058`;
  log `kept=159`) + missing vista object (L3 §2.2).
- **N4 — Neon spill with no wet response under the Mac Neish sign**
  (`02:45` + `PCKF13_02m45s_neon_truck_street.jpg`: pink `Mac Neish Jeweller` neon
  + `KEY'S CLOSE APOTHECARY` fascia over matte cobbles with zero reflection;
  vs `00:02` + steam `KF01` and `01:21` + steam `KF11`: wet-cobble neon/lamp
  reflections): the port's brightest neon in the run produces no ground response.
  Subsystem guess: street wet pass (`level_loader.gd:1099-1124`, L4 §1; L1 claim 5
  menu-hint variant) — extends the wet complaint from lamp pools to neon spill.
- **N5 — Unclaimed red signal dots on the PCKF20 tank (alarm-eye idle state?)**
  (`04:13` + `PCKF20`: two small red dots on the dark tank/blockhouse at frame
  right; vs L3 §2.3: alarm-eye flash `SphereMesh r=0.14` crimson exists *only
  while alarmed*): if these dots are idle alarm eyes, the "only while alarmed"
  lifecycle needs revisiting; if lamps, they need identity. Subsystem guess:
  devices (`alarm_eye.gd:325-345`, L3 §2.3) — one live select-along-ray check.
- **N6 — `KEY'S CLOSE APOTHECARY` fascia renders dark/unlit under the neon**
  (`02:45` + `PCKF13`: maroon fascia, low contrast beside the glowing Mac Neish
  script; vs L4's sign-emission repairs covering only `SM_Guildhall_Sign`
  (`mission_controller.gd:638-683`) and MACLEOD (`:597-635`)): same missing-emission
  class as the fixed signs, different instance. Subsystem guess: missions sign
  emission (L4 §2 sign-repair refs) — check whether the fascia material carries an
  authored emissive the consumer never enables.

Not-new corroborations (strengthen lane claims, not counted): PCKF13 rain as thin
white vertical slashes (L1 Q1/Q2); PCKF13/PCKF20 cobbles matte (L4 §1); rain
streaks in PCKF28 (L1 aspect fix scope).

---

## 4. Follow-up work list (owner-file + entry pointer per item)

### Loader owner (`game/src/core/level_loader.gd` — shared; serialise under the GPU lock)

- **LO1** Menu wet hint: recognise startscreen paths or accept an explicit hint at
  the `load_sublevels` call site so authored lobby `ground_wetness 0.5` applies.
  Entry: LANE1 §claim 5 + Q3 (`level_loader.gd:1083-1092`, `:8122-8134`;
  `game/src/ui/main_menu.gd:187-191`).
- **LO2** Decal projection audit: which actor yields the PCKF16 card; basis/extent
  vs backing wall; cross-check the PCKF20 wall instance (N2).
  Entry: LANE4 §2 + N2 (`level_loader.gd:495-508`, `:7478-7538`, `:7586-7638`).
- **LO3** Door leaf identity: probe the live PCKF26 leaf mesh +
  `tat_fallback_tier`/`tat_wet_ground` metas; fix door/glass/WorldGrid handling.
  Entry: LANE4 §3 + Q1 (`level_loader.gd:1928-2001`, `:2553-2582`, `:1736-1743`).
- **LO4** Ground flatness: weighted-vs-single miss on the PCKF15/17/27 components,
  then wet/puddle mirror incl. neon spill (N4).
  Entry: LANE4 §1 + Q4, N4 (`level_loader.gd:8966-9140`, `:1099-1124`;
  `tat_landscape.gdshader:130-168`).
- **LO5** Ward-quad raster result at the 16 PCKF16/22/27 sightline positions
  (white-bar candidacy if alpha is dropped).
  Entry: LANE3 §2.3 + §3 (`ward_zone.gd:220-252`; quad positions table).
- **LO6** Searchlight cone vs slabs; confirm debug-sphere hiding held in the
  playtest build. Entry: LANE3 §3.
- **LO7** Guard variant gating endgame: carry `require_variant`/`spawn_type` into
  `guard_spawns` records **or** gate selection on the existing
  `scene_element_spawns` channel; keep C_20/S19/S20 pins green.
  Entry: LANE3 §5 + R6 (`level_loader.gd:4501-4508` vs `:4017-4042`;
  `mission_controller.gd:4381-4388`; `guard_placement.gd:76-127`).

### Missions owner (`game/src/missions/mission_controller.gd`)

- **MO1** Den tonemap 1.9 vs authored 1.5 + glow stack; confirm against Den
  captures; check `_tone_down_den_shelf_gear` coverage of PCKF04 lamps.
  Entry: LANE1 §claim 6–7 + Q4 (`mission_controller.gd:1175-1176`).
- **MO2** Elway-toggle hunt strip (~00:33–00:36) + per-map highlight assert.
  Entry: LANE2 Q1–Q2.

### Godot-run lane (one serial run set; never parallel GPU jobs; never wrap
### `run_final_gates.sh` in an outer flock)

- **G1** Suites 144–147 (`probe_street_sky`, `probe_rain_streaks`,
  `probe_wet_ground`, `probe_fog_street`) post-L1-aspect-fix. Entry: LANE1 §Verification.
- **G2** Edge/angle fade: implement per-face `pow(abs(dot(N,V)),0.5)` in
  `tat_beam.gdshader` + update `probe_p1_beams.gd:133-140` in the same commit +
  KF27 ROI (`no_cream_slab_10pct`) live. Entry: LANE6 Q1 (**blocked pair**).
- **G3** `probe_pt_turrets.gd` + `probe_turret_tracking.gd` post adopt/release fix.
  Entry: LANE6 §1.
- **G4** `probe_zip_release.gd` (F1+F2) + `test_w1a_zipwire_crank.gd` regression +
  `probe_collision_ceiling.gd` census, at merged HEAD. Entry: LANE7 §Open 3.
- **G5** Truck prompt at both roots (`PULL SWITCH`, `adopted_tops=1`); Top-vs-Bottom
  label check. Entry: LANE5 §5.1–2.
- **G6** Live identity checks: PCKF26 leaf metas (L4 Q1); PCKF11 grapple-path trace
  (L3 Q-i); ward activation line (L3 Q-ii); beam-span walk + `beam_cards_adopted`
  count (L6 Q4–5); PCKF24 grey bar (L6 Q6); PCKF15/17 white ball (L6 Q4); N5 red
  dots select-along-ray.
- **G7** Crank `Finish` + `Dangle_Idle` wiring verdicts. Entry: LANE8 Q1–Q2.

### Producer follow-ups (`tools/parse_*.py` + `make normalize` at merged HEAD only)

- **P1** `parse_tables.py`: emit `LadderExtension`/actor-class into tatlevel
  `actors[]` so the runtime drops its constants (pinned by
  `tools/test_ladder_truck.py` until then). Entry: LANE5 §5.6.
- **P2** RequireVariant emission: DONE (`c0af8f7`); remaining work is loader-side
  (LO7). Entry: R6.
- **P3** Anim producers: no change (`parse_anim_meta.py --check` PASS; notifies
  already emitted). Entry: LANE8 §Regen.
- **P4** Fuller export for turret `UpdateLightColor` graph +
  `GetLightFlickerInterval`/`FlickerLight` literals (until then the crimson
  PORT_DECISION stands). Entry: LANE6 Q2.

---

## 5. Standing-fact checks performed live in this lane

- HEAD `47457a2` confirmed via `git log` (branch tip = standing main tip).
- **Never hand-edit generated data**: no lane edited it (L4/L3/L8 explicitly no-regen;
  L5/L7/L9 code-only). Holds.
- **Test-locked items stay locked**: inventory of pins this synthesis relies on —
  `probe_guard_positions` (C_20-in-Lounge), `probe_route_npcs` (S19/S20-empty),
  `probe_p1_beams.gd:125-140` (edge-fade omission), HP `size.x` scaling
  (`test_jam_damage.gd:209-214`, `test_t05_ui_contract.gd:342`,
  `e2e_tier1:1452-1458`), W7E countdown (`test_w7e_endgame.gd:500`), pause footer
  string (`run_tests.gd:5115`), `probe_turret_tracking.gd` crimson PORT_DECISION.
- **L3's loader flag is partly stale**: `c0af8f7 consume spawner RequireVariant
  links (#262) (#326)` sits below `47457a2` in history; the keys now travel via
  `scene_element_spawns` with counters. L3 §5's "drops both keys" remains
  literally true only for the `guard_spawns` array (`:4501-4508`); selection still
  ignores the new channel (diag log only, `:4381-4388`). Recorded as LO7, not as
  open defect.
- **Never invent authored values**: lanes that stopped for this reason — L6
  turret-prompt + lamp colors, L7 numeric tuning (45 cm / 60° / 6 s / 0.2 s
  untouched), L8 `Dangle_Idle` wiring, L9 footer string. Holds.
