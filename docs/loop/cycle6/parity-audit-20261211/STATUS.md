# Parity audit status (coordinator ledger)

Launched: 100 agents (001–100) against the owner-approved shipping exe, r2wave corpus,
extracted/generated data, port source, and the 3840x2160 60 fps footage
(`STEAM Full Mission 2026-12-03 18-33-13.mp4`, 2255.75 s). Roster: `ROSTER.md`.
Agents are read-only except for their own `agent_NNN_*.md` report.
Ghidra lanes and the two merged REAP2 worktrees are not used by this audit.

## Completed

### Agent 005 — Levels/collision/portals (`agent_005_levels.md`)

- Census: 107 tatlevel files / 139,838 meshes; 625 extracted map dumps;
  collision for 1,994 meshes / 8,603 elements; 285 hearing portals; 13 map boundaries.
- High: no runtime streaming—the loader resolves the load graph once; dynamic
  levels enter through hard-coded mission lists. `LevelTransform` carriage is
  only spot-verified, so baked placement remains `STILL_UNVERIFIED` per sublevel.
- High: authored collision demand is 30,873 shapes against a 31,400 building cap;
  drops are counted, not silent, but headroom is only about 527 shapes.
- Medium: 768 port-only box occluders replace shipped WP/HLOD behaviour whose
  radii/cell rules remain unverified.
- Medium: tatlevel contains 287 acoustic portals vs 285 in hearing data; two FTUE
  level-instance portals are missing from hearing scope. Closed-portal multiplier
  remains `STILL_UNVERIFIED` (`TAT.hpp:8148`).
- Low: map-boundary data and loader collection exist, but two UI comments still
  claim the payload is absent.

### Agent 007 — Meshes/LOD/Nanite substitutes (`agent_007_meshes.md`)

- Census: 1,789 shipped static meshes; 1,624 (91%) carry Nanite resources and
  1,668 are single-LOD replace-by-Nanite assets.
- P1: port GLBs carry LOD0 only and no Nanite data, so `--perf-mesh-lod` and
  mobile `lod_bias` have no authored geometry to select.
- P1: shipped continuous Nanite LOD is replaced by 32 m MultiMesh chunks,
  22/45/95 m visibility cutoffs, and occlusion culling—visually discrete where
  sampled Steam footage is smooth.
- P2: the 1024 px desktop texture cap is a measured substitute for shipped
  VT/streaming (141 `r.Nanite.*`, 58 `r.Streaming.*`, 79 `r.VT.*` CVar names
  censused), not parity.
- `STILL_UNVERIFIED`: shipped CVar values/defaults, SM-only GLB triangle split,
  per-asset Nanite fallback behaviour, and transient pop-in rate.

### Agent 003 — Exposure/AEM (`agent_003_exposure.md`)

- P1: `AEM_CALIBRATION` anchor is circular: it reproduces deleted-as-invented
  `NIGHT_EXPOSURE 1.15`; scene EV100 −3.0 is asserted, not measured.
- P1: startscreen claim EV100 0.575 → adapted −3.93 → exposure 0.137 does not
  recompute for gloomy (bias 0.0 target −3.425, exposure 0.0965); −3.93 matches
  bias −0.5 presets or a transient. No paired capture is in-repo.
- P1: cited `build/qa/w9/re-b1-exposure.md` is absent from the tree.
- P2: meter-as-default switch rests on the unverified F2 claim; three Den night
  exposures coexist (0.707 fixed / 1.15 AEM / 1.9 hard-coded).
- P2/P3: AGX-vs-authored filmic, bloom ×0.02 mapping, and several generated grade
  fields (gain highlights/gamma/vignette/white temp/film) are uncalibrated or unread.
- Cleared: V3 curve keys match dump/generated/transcription; speed direction is
  internally consistent; fixed pow(2,bias) fallback is not black at bias −1.
- `STILL_UNVERIFIED`: true shipped HDR scene EV100, UE metering weights/constant,
  and any re-pin of AEM_CALIBRATION without a fresh paired GPU-meter run.

### Agent 002 — Fog/atmosphere (`agent_002_fog.md`)

- High F1: authored volumetric fog is true in all 16 presets but port disables
  it globally, re-enabling only Guildhall local volumes at density 0.0.
- High F2: authored second height-fog layer is emitted but has zero consumers.
- Med-High F3: fog density/height scales (×0.03) are self-labelled unproven
  calibrations; no OldManor footage exists to falsify the dense row.
- Med F4: null fog fields leak stale Environment state across preset switches.
- Med F6: producer passes a colour dict to `_num()` — ambient colour scale is
  null in all 16 generated presets (producer type bug).
- Med F7/F8: cloud coverage and local-fog emissive (×0.08) are invented.
- Fix lanes: FOG producer fixes (F6, F9 fields) + slot-reset (F4) are small;
  F1/F2 need labelled Godot mappings or a fog-shader lane — never fake-blend.

### Agent 008 — Surfaces/decals/puddles (`agent_008_surfaces.md`)

- High F1: preset GroundWetness (gloomy 1.0) never reaches the landscape
  shader (no wetness uniform); only 5/210 GroundWet allocations soak.
- High F2/F3: shipped puddle ripple is animated flipbook; port binds static
  maps with unanchored uv_scale 12 and wrong M_Decal_Puddle texture set,
  no roughness → matte decals.
- Med F4/F5/F7: M_Puddle_Inst dropped; 256/map decal cap + 45–60 m fade are
  port-only (OldManor_Geo authors 292); MF_RainPuddles cavity puddles absent
  off street-token subset. Fix lane SURF (queued after SKY/MAT).

### Agent 009 — Niagara (`agent_009_niagara.md`)

- High F-01: authored NET cull distances (5–200 m) never wired — stale
  `systems.json` (no cull key) + loader omits cull arg → global 60 m for all.
  Fix lane VFX-CULL (queued, small + provable).
- High F-02: no particle simulation — one static pulsing quad per placement;
  footage beam/smoke/dissolve have no port equivalent. Lane VFX-SIM (large).
- Med F-03/F-04: 21 ribbon systems carried but consumed nowhere; 12/21 event
  bindings unbound (turret×478…). Lane VFX-EVENTS (queued).

### Agent 032 — Noise (`agent_032_noise.md`)

- Shipped: 54-row hearing DT (all portal-propagated), 22-row loudness DA;
  native gate r2-verified @0x144f38f20. Port bus reaches only 15/54 rows.
- Step-model instead of decay (loudness discarded for authored tags);
  binary portal occlusion vs shipped scaled room-graph; closed-portal
  multiplier + decay law + travel time remain `STILL_UNVERIFIED`.
- Fix lane HEARING (queued; multiplier blocked on Ghidra lane timeout).

### Agent 063 — Netcode (`agent_063_netcode.md`)

- Shipped: Iris push-model replication on (`DefaultEngine.ini:435-436`),
  OSESteamNetDriver, 98 `_OnRep_*`, 27 Server / 24 Client RPCs, GAS prediction
  machinery only (NetworkPrediction plugin disabled; Pragma OFF in shipped build).
- Port: invented 2-peer ENet stub, cosmetic pose only, `host()`/`join()` have
  zero callers — transport inert. Governance mislabels shipped co-op as expansion.
- Footage is solo-local: replication/authority/prediction unobservable there.
- Fix lane NET (queued): correct governance label; transport itself stays
  honestly inert/port-only until a real replication design lands.

### Agent 024 — Hearing (`agent_024_hearing.md`)

- Census: 54 stims (all portal-propagated), 285 portals, 22 loudness surfaces,
  HearingRange 25 m, SpeedOfSoundSq=0 in INI. Shipped room↔portal graph;
  port binary model matches direction but not state.
- Headline (unchanged): closed-portal multiplier @+0x134 absent from both INIs
  → CDO default; port hard-blocks with a zero-consumer `scaled_distance_m` seam.
  Value/formula `STILL_UNVERIFIED`; r2 gate @0x144f38f20 has no dist/decay there.
  Closer is `HearingLaw2.java` on the Ghidra lane (do not rerun from here).
- Only 15(+1) of 54 authored rows reachable in port; rest unemitted.

### Agent 060 — Strings (`agent_060_strings.md`)

- Critical F1: `sources.json` flipped to source→[keys] but `localization.gd`
  still reads key→source, blocking CSV fallback — all non-EN silently English.
  Small provable fix. Lane LOC (queued).
- F2: port-copy check FAILs (99 keys expected); F3 `|ordinal()` unrenderable.
- Census clean otherwise: StringTables 54/1,687 rows 0 drift; 433 UIStrings
  calls, 0 missing keys. Placeholder dialogue has 0 consumers (honest).

### Agent 045 — VO (`agent_045_vo.md`)

- P0 F1/F2: port neutrals all shipped priority/cooldowns; DT tables have zero
  consumers; trigger seam (tag→VOL by VoiceVerb+Identity) always refuses.
  Lane VO (queued): wire DT reads + VOL seam; queue semantics stay
  `STILL_UNVERIFIED` (native algorithm unrecovered) — no invention.
- P1: no authored VO subtitles exist; Hooded01/Enforcer2 unreachable.

### Agent 055 — Mobile/touch/scaling (`agent_055_mobile.md`)

- Shipped touch is disabled (`bSupportsTouch=False`); only engine-default
  joysticks exist and all 13 touch bindings are `None` — there is no shipped
  mobile UI to port. Port touch cluster is honestly labelled Port-only expansion.
- Desktop gap: shipped 11 scalability groups × 4 levels + ResolutionQuality
  50/67/71/75/100 vs port 3-level `graphics_quality`; no scalability producer.
- `perf_profile.gd` is a QA harness, not shipped scalability parity.

### Agent 006 — Materials (`agent_006_materials.md`, report landed)

- HIGH: evaluator handles 10 of 534 live graph-function names; 524 warn-spam as
  unknown, including dominant rain/grunge/world-align functions.
- HIGH: evaluator meta/range outputs are dead writes; loader re-implements
  composition differently (double-application risk, esp. "Overlay" math).
- HIGH: producer filters drop most master defaults (1,131 names / 40,321
  occurrences into coverage sidecar), so evaluator sees a filtered subset.
- MED: generated M_Sky stem-guesses a smokestack texture as albedo and drops all
  sky scalars — wrong art bound for an MSM_Unlit master with no albedo slot.
- Dangling citation: `material_graph_census.md` referenced by evaluator is absent.

### Agent 001 — Sky (`agent_001_sky.md`)

- P1 F1/F2 independently confirm the SKY lane diagnosis: port ships unscaled
  C_Sky_Gradient sample (≈0.84,0.70,0.67) vs Steam dark indigo
  (≈0.12,0.15,0.25); one emitted gradient serves BP's three absolute slots.
- P2 F3: authored flat falloff applied in curve branch; 7-vs-8 computed
  falloff drift unresolved. F4: moon.position + use-light flag unread.
- P2 F5: cloud wisps procedural FBM; shipped T_Clouds/T_Sky_Clouds_M unused.
- P3 F6–F8: black Stars Color vs hash sparkle; MI_Moon pitch dropped;
  AdjustBrightness/Sun Radius/NoisePower not emitted (Adjust now emitted).

### Agent 049 — Menus (`agent_049_menus.md`)

- Major: shipped PLAY → Den (`LoadThievesDenLevel`, footage 00:05) vs port
  `_launch` straight to contract-1 mission (self-flagged unverified).
- Gaps: TitleScreen login/queue absent; no matchmaking/Pragma/invite/
  loadout-picker in prep. Verified matches: tutorial-hide predicate, focus,
  quit-confirm, prep cards/countdown. Lane UI-FLOW (queued).

### Agent 058 — Postmatch (`agent_058_postmatch.md`)

- Shipped: 2 widgets (Rackup p1 + EndMatchXP p2), 71-key ST_PostMatch; no
  shipped review mode (port dev-only label correct).
- P1: solo-spectate screen absent in port; port p2 list+invented XP total vs
  shipped 4×2 grid; p1 count-up animation missing. Lane UI-POST (queued).

### Agent 095 — Footage 16:00–20:00 (`agent_095_footage_16_20.md`)

- No escape in window; objective stays "Steal Warburg Effigy" (consistent
  with endgame gating). Beams avoided, never tripped; downed guard ~19:10.
- Port gap: synced victim takedown anim is a no-op (`guard_ai.gd:1159-1167`).
- Quirks: takedown camera inside guard mesh at 20:00; loot visible through
  closed cabinet (occlusion). Lane COMBAT-ANIM (queued with 019/015).

### Agent 015 — Animation (`agent_015_animation.md`)

- BlendspaceEvaluator zero live callers (F1); no shipped ABP state machine —
  fixed 0.2/0.25 s crossfades replace authored 0.1–1.0 s transition durations;
  guard foot-slide papered by invented speed_scale clamp [0.35,1.8];
  footstep notifies unconsumed. Producer census 995/995 clean. Lane ANIM.

### Agent 017 — Input (`agent_017_input.md`)

- Census verified (237 rows/91 mappings/52 IA). F1: 6 `PORT_DECISIONS` are
  self-labelled STILL_UNVERIFIED RE gaps — mislabels per owner rule, must
  downgrade. F5: sprite glyphs wired only to Den badge; prompts still text.
  F3: `IA_MapSwitch_*` unbound. Small fixes; lane INPUT.

### Agent 031 — Light-stealth (`agent_031_light_stealth.md`)

- High F1: HUD ball bypasses shipped UnifiedStealthScore. High F2: port caps
  moonlight 0.35 vs shipped remap 0.2–1.0 (≈½× moonlit range). Both curves
  exact. Lane STEALTH-LIGHT: wire score bands, fix moonlight cap.

### Agent 042 — Footsteps (`agent_042_footsteps.md`)

- Port steps on fixed timers; `footstep_times_for` has 0 callers (foot-plant
  desync). Surface audio collapses to 7 tokens; guards fully silent despite
  343 enemy FS media. Lane FOOTSTEPS: wire notify times + surface map.

### Agent 048 — Audio gaps (`agent_048_audio_gaps.md`)

- Shipped side clean (authored-silent events correctly refused). Real port
  silences: `vistara_equip`+candelabra pins refuse despite clips existing;
  8 music kinds UNSTARTED; room-bed swap blocked:geometry on 5/7 scenes;
  occlusion 0 dB sentinel. Lane AUDIO-PINS: mostly small wiring fixes.

### Agent 061 — Mission controller (`agent_061_mission_controller.md`)

- Shape matches shipped phase model; divergences: port shows MAIN-phase clock
  (shipped hidden until endgame), port-only `resolved` phase collapses
  shipped reasons, `_rearm_escape_gates` 240 s unproven. Lane MISSION (small).

### Agent 083 — Material producers (`agent_083_material_producers.md`)

- Confirms 006 numbers independently (543 distinct, 533 unsupported,
  1,297 materials affected). Fix spec: emit all cached defaults unfiltered;
  whitelist plumbing functions as known no-ops; carry MPC paths. Lane MAT.

### Agent 084 — Anim/audio producers (`agent_084_anim_audio_producers.md`)

- Producers faithful: 995 clips/14 blendspaces match; audio counts exact.
  Gaps are honest nulls (1,495 notify payloads missing in dumps themselves).
  No fix lane; noted for synthesis.

### Agent 085 — UI producers (`agent_085_ui_producers.md`)

- UMG: 225 layouts, 159 reference-only, 66 consumable; 1,990 unknown_fields
  dropped (styles/text/animation). `ui_colors.json` absent from generated
  tree (producer exists, runtime falls back). Lane UI-PROD (queued).

### Agent 090 — Generated data (`agent_090_generated_data.md`)

- HIGH F1: producer baseline stale (Dec-10/37 vs Makefile 42) — audit RED.
- HIGH F2: `devices_runtime.json` embeds 2,095 absolute `/home/<user>/…` paths
  (parse_devices.py:654,1103) — hygiene violation, fix = relative paths.
- MED F3/F4: tracked exceptions in ignored tree; check_consumers RED.
  Lane GEN-DATA: baseline refresh + path relativization (small, provable).

### Agent 099 — Footage finale (`agent_099_footage_32_end.md`)

- Effigy taken 33:57, KO/respawn quirk 35:27 (objective line reverts, exit
  stays open), re-loot, escape 37:06, XP breakdown 37:27. Port haul math ✓.

### Agent 014 — Camera (`agent_014_camera.md`)

- FOV base matches (54.54°v) but port slider 50–105°v exceeds shipped range;
  all 5 procedural modifiers unimplemented; lean is wrong model vs shipped
  GA_Lean montages; combat shakes unused; VelocityFOV mostly hardcoded.
  Lane CAMERA (queued).

### Agent 028 — Knowledge (`agent_028_knowledge.md`)

- Major: attitude/knowledge stores faithful but setters have zero callers;
  targeting loop never fires. Detection decay gates match (6s/4s, 1/5/10/10s)
  but thresholds/fallback unverified. Lane KNOWLEDGE: wire setters.

### Agent 050 — HUD (`agent_050_hud.md`)

- Objectives format divergent (port adds `[0/1]`, sub-lines, `/£ goal`);
  soundwaves/detection pips/hotbar fills invented; prompts match. Lane HUD.

### Agent 059 — UI art (`agent_059_ui_art.md`)

- Shipped skin verified in dumps; `ui_colors.json` missing → token fallbacks;
  no letter-spacing; shipped widget anims mostly unported. Lane UI-ART.

### Agent 072 — Props (`agent_072_props.md`)

- P2: 591 entries (0.42%) lack material DB → flat-white; foyer repairs are
  labelled approximations; Den deco is expansion cycle. Footage placements ✓.

### Agent 074 — Water (`agent_074_water.md`)

- Wet look = weight-layer + soft specular (no mirror geometry in footage);
  port drops WetnessRange/ripple, loses GroundWet in Guildhall data;
  SSR values unanchored. Lane SURF (with 008).

### Agent 081 — Weather producer (`agent_081_weather_producer.md`)

- P0 confirms SKY lane fix spec exactly (3 slots, gate absent→must not
  default, F6 `_num`-on-colour bug, dead wind.direction null). Fix in flight
  on cycle6-sky-curve-fix; spec steps 1-9 mirrored in producer commit.

## Restart fallout (2026-12-12, server restart)

- Cancelled audit agents (kira gaps, relaunch queued): 004, 010–013, 016,
  018–023, 025–027, 029, 030, 033–041, 043, 044, 046, 047, 051–054, 056, 057,
  062, 064–068, 070, 071, 073, 075–080, 082, 086–088, 091–094, 096–098.
- Cancelled fix lanes: MAT / LEVELS / DOCS programmers died mid-work.
  DOCS partial (weather_profile.gd comment fix) salvaged in its worktree.
- Ghidra jobs died with the server (no processes, no output files).
  dump_shipping empty; hearingftue1.txt absent. Multiplier stays
  `STILL_UNVERIFIED`; relaunch belongs to the Ghidra-owning session.
- Landed post-restart: 014, 028, 050, 059, 061, 072, 074, 081, 083, 085.

## Fix waves (owner directive 2026-12-11: fix all, parallel lanes)

- SKY (this checkout, `cycle6-sky-curve-fix`): producer emits 3 curve slots +
  gate; shader flat-default funnel with curve endpoints; consumer cutover;
  AEM honesty labels. See agent_001/003/081 when landed.
- MAT (`TAT-2-w2-fix-mat`): stop stem-guess albedo for no-albedo-slot masters;
  classify dominant graph functions without warn-spam; single-owner composition.
- LEVELS (`TAT-2-w2-fix-levels`): hearing portal scope 285→287 producer fix;
  stale map-boundary comments; GOALS count drift.
- DOCS (`TAT-2-w2-fix-docs`): stale `fixed`-default docs, dangling citations.

## Blocked / lane-owned

- HearingFTUE1 Ghidra run timed out at 1500 s (exit 124, no output file).
  Ghidra lane belongs to the second session — do not rerun from here.
  Closed-portal multiplier stays `STILL_UNVERIFIED` until that lane lands.
- `make audit` still needs owner `APPROVED_BY` attestation.

## Pending

Remaining audit agents (001, 002, 004, 008–054, 056–100 minus landed):
reports pending. Agent 100 synthesis must be refreshed after peers land if it
consumed an incomplete set. New findings are folded into fix waves as they arrive.
