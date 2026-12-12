# Agent 100 — Synthesis: cross-domain root causes, ranking, sequenced fix waves (2026-12-11)

Read-only synthesis; no code changed, no r2 run (no claim below needed one).
Branch/HEAD at freeze: `cycle6-sky-curve-fix` @ `e5e75252` (2026-12-11 23:13:26 -0500,
"Merge REAP2-BLEND"). Directory frozen by listing at 2026-12-11T23:43:43-05:00;
reports landing after that listing are treated as missing here and require a refresh
(per `STATUS.md:101-103`).

## Evidence consumed — exact set

Base documents (all cited below as `FILE:LINE`):

- `ROSTER.md` (mtime 23:15:56) — scopes/rules, `ROSTER.md:12-15`.
- `STATUS.md` (mtime 23:34:33, 103 lines) — coordinator ledger + fix waves already
  in flight (`STATUS.md:81-96`) + Blocked Ghidra item (`STATUS.md:94-96`).
- `docs/PLUGIN_AUDIT.md` (747 lines) — **pre-reap snapshot; see supersession note RC-G.**
- `docs/loop/cycle6/REAP_SUMMARY.md` (71 lines) — post-reap measured state.
- `docs/loop/cycle5/r2wave/INDEX.md` + `LEDGER.md` — fleet 100/100 shards, 3,410 rows,
  method limits (`INDEX.md:41-85`: `.pdata` census, engine-only naming in most slices).

Peer reports consumed (14 of 001–099), with mtime:

| Report | mtime 2026-12-11 | One-line verdict used here |
|---|---|---|
| agent_002_fog.md | 23:33:01 | Volumetric fog off-when-authored-on; second fog consumerless; producer nulls ambient colour |
| agent_003_exposure.md | 23:17:45 | AEM calibration circular (deleted invented 1.15 anchor) |
| agent_005_levels.md | 23:22:15 | No runtime streaming; collision cap headroom ~527 shapes; 285 vs 287 portals |
| agent_006_materials.md | 23:26:59 | Producer drops master defaults; evaluator/loader double-compose; M_Sky wrong-art albedo |
| agent_007_meshes.md | 23:20:36 | 91% Nanite shipped vs single-LOD GLB port; hard visibility cuts |
| agent_008_surfaces.md | 23:35:31 | GroundWetness never reaches landscape; puddle decals wrong maps, matte |
| agent_009_niagara.md | 23:38:21 | Stale `systems.json` (cull key absent); ribbons/events half-wired; no sim |
| agent_024_hearing.md | ≤23:43:43 | Shipped = room↔portal graph; port = binary boxes; closed-portal multiplier CDO-only |
| agent_032_noise.md | 23:37:56 | Step-not-decay hearing; only 15/54 authored stim rows reachable |
| agent_049_menus.md | ≤23:43:43 | PLAY skips Den hub; login/title screen absent; invented KEY_G/KEY_C |
| agent_055_mobile.md | 23:24:41 | Shipped touch disabled; port mobile = honest Port-only expansion; no scalability producer |
| agent_063_netcode.md | 23:31:53 | Invented ENet vs shipped Iris; `host()/join()` zero callers; governance contradiction |
| agent_089_missing_dumps.md | ≤23:43:43 | "122" superseded: 112 missing = test/engine/stubs only; **no real-content gap** |
| agent_095_footage_16_20.md | ≤23:43:43 | No escape in 16:00–20:00 window; port takedown-victim anim no-ops vs shipped grab |

Peer reports **missing at freeze (85)**: 001, 004, 010–023, 025–031, 033–048,
050–054, 056–062, 064–088, 090–094, 096–099. Every domain owned only by a missing
report (sky proper 001, lights 004, movement/camera/anim 011–016, sight 023,
guard AI 021/022, tools/takedowns 018–020, audio 041–048, HUD/meta 050–054,
mission/netcode-adjacent 061–062/064–066, producers 081–088/090, footage
091–094/096–099) is ranked below only provisionally and marked `STILL_UNVERIFIED`
where it depends on them. This file must be refreshed once they land.

Synthesis-own spot-checks (read-only grep/ls this session, quoted in RC-C/RC-H):
`BlendspaceEvaluator` has no caller outside its own file; attitude/knowledge store
files and `MOTION_WARP_ROWS` now exist post-reap; both dangling citation files absent.

## Deduplicated root causes (ranked by player-visible severity)

### RC-A (P1, every exterior frame) — Weather/sky/fog/surface chain broken at three joints: producer → generated → consumer

One system, three independent breaks, reported by four agents:

1. **Producer drops or nulls authored terms.** `parse_weather.py:508-510` passes a colour
   dict to `_num()` ⇒ `SkyAtmosphereAmbientContributionColorScale` is `null` in all 16
   generated presets (`agent_002_fog.md` F6); no atmosphere block emitted at all (F5).
   `parse_materials.py:828-846` keeps only name-filtered master defaults ⇒ 1,131 names /
   40,321 occurrences diverted to the coverage sidecar (`agent_006_materials.md` F4),
   including every scalar that defines `M_Sky`.
2. **Consumer scales are invented calibrations presented as parity.** Fog density and
   height-falloff both `×0.03` self-labelled KF calibrations, `TERMINAL STILL_UNVERIFIED`
   (`agent_002` F3); `AEM_CALIBRATION=0.008984375` reproduces the deleted-as-invented
   `NIGHT_EXPOSURE 1.15` with asserted-not-measured EV100 −3.0 (`agent_003` F1), and its
   one empirical claim (0.575 → −3.93 → 0.137) recomputes to 0.0965 for the preset it cites
   (F2). Bloom `×0.02`, wet-pass `×(1−0.3·wet)` floor 0.04, local-fog emissive `×0.08`,
   landscape `uv_scale=12.0` are the same species (`agent_003` F7, `agent_008` F1–F3/F8,
   `agent_002` F8).
3. **Authored-on features are switched off or never consumed.** Volumetric fog:
   `weather_profile.gd:1400-1401` sets `volumetric_fog_enabled=false` precisely when
   authored true (×16); Guildhall-only re-enable at density 0.0 (`agent_002` F1).
   Second fog layer emitted, zero consumers (F2). `GroundWetness` (preset values 0.0–1.0,
   ×16) feeds only the non-landscape street pass; `tat_landscape.gdshader` has no wetness
   uniform, so Guildhall landscape streets stay dry next to soaked meshes (`agent_008` F1).
   Generated `M_Sky` binds `T_SkyboxSmokestacks_D.png` as albedo via stem-guess and drops
   sun/horizon/cloud scalars (`agent_006` F6) — the sky lane (001, missing) owns whether
   the dome mesh even takes this path: `STILL_UNVERIFIED`.

Player sees: wrong night grade + fog stacking + wet-street response in essentially every
outdoor second (footage 04:00 sky `t240`, 05:00 street mist `t300` per agent_002/006/008).
Cleared false alarms worth keeping: V3 exposure curve keys match dump/generated/transcription
8/8 (`agent_003`); authored inscattering verbatim matches footage falloff (`agent_002`).

### RC-B (P1 gameplay) — Hearing/stealth sensory model: step function where shipped has decay + portal graph; 39/54 authored stimuli unreachable

- Shipped: room↔portal graph (`UTATNoisePropagationSubsystem`, `TAT.hpp:11282-11287`;
  `UTATAudioRoomComponent.UseForNoiseStimPropagation@0x02F8`, `TAT.hpp:8518`), all 54 DT rows
  `PropogateThroughOpenPortals`, loudness carried end-to-end incl.
  `ClientHearingStimTriggered(tag,Loudness)` (`TAT.hpp:13010`); r2 this audit:
  `ReportNoiseEvent*` stubs `0x144f46920/0x144f46ad0` → `0x144f38f20`, enqueue-only,
  `|loudness|≤1e-8` gate — decay/travel law downstream, `STILL_UNVERIFIED`
  (`agent_024_hearing.md:88-107`, `agent_032_noise.md:35-41`).
- Port: binary ray/portal-box verdict, closed door = hard block; loudness discarded for
  authored tags (`radius=min(MaxRange×surface, HearingRange×weather×perception)`,
  `guard_ai.gd:2696`); no decay, no `SpeedOfSoundSq` travel time (`agent_032` F1–F2).
- The keystone constant `DistanceMultiplierWhenPropagatingThroughClosedPortal@+0x134`
  (`TAT.hpp:8148`) is absent from both INIs (CDO default, unrecovered); port seam is
  sentinel `0.0` (`agent_005` F4, `agent_024`, `agent_032`). Recovery is Ghidra-lane-only
  (REAP_SUMMARY:51-53) and that lane timed out at 1500 s, exit 124, no output
  (`STATUS.md:94-96`) — **blocked on the other session; do not rerun here.**
- Reachability: 35 `emit_noise` sites reach only 15/54 DT rows; GlassBreak (100 m),
  Hotwire, Tool.*, Trap.*, panting, falling etc. have no emitter (`agent_032` F4).
  `dash`/`dodge` are ignored by guards (`guard_ai.gd:2704`) while HUD/audio still react (F5).
  Mesh→physmat join missing: unknown surfaces fall back to Stone ×1.5 (`agent_032` F3).
  The 2 FTUE level-instance portals missing from `hearing.json` (285 vs 287 tatlevel actors,
  `agent_005` F4) belong to this RC as a producer-scope bug.
- Also in this RC: footstep decals always-on/surface-blind (`agent_008` F6) and the
  detection-meter seeding question (hearing never seeds the sight meter,
  `agent_024` census) — the latter needs agent_023 (missing): `STILL_UNVERIFIED`.

Player sees: guards reacting (or not) to the wrong events at the wrong ranges —
core stealth verbs (glass, drops, tools) currently silent to AI.

### RC-C (P1 visual-motion overflow) — Discrete substitutes for continuous shipped systems: Nanite/WP-streaming/VT

Shipped static meshes are 91% Nanite (1,624/1,789) with authored LOD chains near-absent
(1,668 single-LOD); the port ships LOD0-only GLBs (no Nanite branch anywhere in `game/src`)
and substitutes 32 m MultiMesh chunking + 22/45/95 m hard visibility cutoffs
(`level_loader.gd:339-347,6211-6220`) + 768-max box occluders (`agent_007` F3–F4,
`agent_005` F3). `--perf-mesh-lod` and mobile `lod_bias` therefore have nothing to select
(no-op levers — also RC-D). Texture side mirrors it: hard 1024 px load-time cap
(`level_loader.gd:316`, measured perf win, honestly documented) replaces shipped
VT/mip streaming (141 `r.Nanite.*` / 58 `r.Streaming.*` / 79 `r.VT.*` CVar names censused
in exe; **values STILL_UNVERIFIED**, agent_007 F5–F6). Shipped WP streaming is graph-load
once in the port (`level_loader.gd:10563`; hard-coded mission lists,
`mission_controller.gd:1835-1890`); per-sublevel `LevelTransform` bake-in only spot-verified
on POI (`agent_005` F1). Footage stills show no pop/blur at sampled instants
(04:00–35:00, `agent_007` F7; 05:00/15:00 seamless, `agent_005`) — transient pop-in rate
is `STILL_UNVERIFIED` without frame-diff.

Player sees: hard cut-plane pop-in and distance softness where shipped continuous LOD
is smooth — worst on rooftop/street pans.

### RC-D (P1/P2) — Orphan/unwired evaluators and dead levers: data plumbing lands, last-mile wiring missing

One pattern, five instances (plus one honest counterexample):

1. `MaterialGraphEvaluator`: 10 of 534 live graph-function names handled, 524 warn-spam as
   unknown incl. dominant rain/grunge/world-align (`agent_006` F2); its meta/range writes
   (`ue_roughness_range` etc.) are read nowhere — the loader re-implements composition with
   *different* Overlay math, so results can double-apply (F3). `needs_gpu` uniforms: no reader.
2. `BlendspaceEvaluator` (`game/src/core/anim/blendspace_evaluator.gd:1,176`): synthesis grep
   finds **zero callers** — data plumbing into `animation_library.gd` rows exists
   (`:495-645,708-717`), the evaluator class itself is never instantiated. Note the prior
   574-line version was reap-deleted for zero consumers (`REAP_SUMMARY.md:25`); the REAP2
   replacement shipped at HEAD `e5e75252` with the same wiring gap. Wire-or-cut verdict
   belongs to agents 015/016/078 (missing): provisional.
3. Niagara ribbons (21 systems): material carried in `info()`, consumed nowhere
   (`agent_009` F-03; footage purple beam t≈540 s is exactly this path). Event bridge:
   12/21 bindings have empty `godot_signal` and never fire in normal play (F-04).
4. Netcode: `host()/join()` zero callers; only `disconnect_net()` is called (`hud.gd:7169`) —
   the live surface is cosmetic pose + door/run events (`agent_063`).
5. StateTree interpreter (1,220 lines) runs shadow-only, default off; hand FSM is sole
   movement authority (`guard_ai.gd:5-8,2065`); cutover blocked by #442 (6/17 tags emitted,
   `REAP_SUMMARY.md:62-63`). This one is *honestly* unwired by design — do not force-wire.

Counterexample (correct pattern): `DrowsyEvaluator` is preloaded and instantiated
(`guard_ai.gd:50,457`) — wiring exists; its authored semantics are agent_021/022 territory
(missing): `STILL_UNVERIFIED`.

### RC-E (P2) — Stale generated artifacts: producers fixed, artifacts not regenerated, consumers silently degrade

`systems.json` mtime 18:09 vs `parse_vfx.py` 22:57 same day; no `cull_distance_m` key on
any of 122 records ⇒ loader falls back to global 60 m cull for authored 5–200 m ranges
(fireplaces that should never cull vanish at 60 m) (`agent_009` F-01/F-06). Same species:
generated counts drift from cited counts (collision 8,603 vs documented 8,601,
`agent_005` F2; stream-ranked albedo 81 vs comment 82, `agent_006` F5). Structural cause is
in `PLUGIN_AUDIT.md:43-50`: `game/data/generated/**` is gitignored output, so "implemented
via generated JSON" silently degrades to neutral values on fresh clones unless the
normalisation pipeline runs — and nothing gates producer-key presence before merge.

### RC-F (P2 solo / P1 co-op) — Invented Port-only systems: honest labels, one governance bug

Mobile touch cluster (701 lines), 3-tier mobile profile, and ENet 2-peer transport are
invented but explicitly `## Port-only:` labelled (`agent_055`, `agent_063`
`net_manager.gd:2-14`; shipped touch is disabled — `bSupportsTouch=False`,
`DefaultGame.ini:885`, all 13 touch bindings `None`). As *expansion* these are legitimate;
the defect is classification: `parity_governance.gd` classes co-op transport
`tat2_expansion` while `coop_provenance.json:5` says `expansion=false` (shipped feature),
so `TAT2_PARITY_ONLY=1` refuses the shipped feature's only transport (`agent_063` F4,
already on record in `reap-net-re.md:150-155`). Invented QA shortcuts dressed as player
input (`KEY_G`/`KEY_C`, `contract_table_ui.gd:80-87`, `agent_049` F8) belong here too.
Solo-player impact is nil (footage is single-player; netcode unobservable from it,
`agent_063` observability limits) — rank rises only if co-op is a ship requirement.

### RC-G (P2, audit-integrity) — Snapshot supersession: PLUGIN_AUDIT gaps already partially reaped

`PLUGIN_AUDIT.md` lists `OSEIndividualAttitudes`/`OSEIndividualKnowledge` OPEN-RE-GAP
(`:415-433`) and MotionWarping "zero warp in port" (`:359-366`); post-reap the tree has
`game/src/ai/individual_attitudes.gd` + `individual_knowledge.gd` and authored
`MOTION_WARP_ROWS` (`animation_library.gd:112-162`, evaluation maths explicitly not ported,
`:120`). `REAP_SUMMARY.md:23-24` confirms proven stores replaced invented ones. Synthesis
must therefore **not** double-count these as open gaps; the honest current state is
"data/store landed, evaluation semantics `STILL_UNVERIFIED`" pending agents 028/086/087
(missing). `SmartObjects` UNKNOWN leaves stand in both snapshots
(`PLUGIN_AUDIT.md:545-555`; `statetree/bindings.gd:58,243`) — that gap is real and current.
Similarly the brief's "missing 122 dumps" root cause is **cleared**: live diff vs Soruce is
112 files, all test/engine/media-stub content, zero real-content gap in sky(game)/blendspace/
effects/audio/UI/AI/gameplay; the only P2 is Graybox-49 *reproducibility* (generated rows
exist, dump absent — re-deriving from TAT-2 dump alone would drop them)
(`agent_089_missing_dumps.md:13-33,54,84-90`). TAT-2's 71 anim dumps are *richer* than
Soruce's (curve-stripping there) — never overwrite (F:66-72).

### RC-H (P3 severity, P1 auditability) — Dangling anchors and stale-count doc drift

Verified absent this session: `build/qa/w9/re-b1-exposure.md` (sole AEM-chain citation,
`agent_003` F3) and `docs/loop/cycle4_correctness/material_graph_census.md`
(evaluator header citation, `agent_006` F1). Stale-but-load-bearing text: `weather_profile.gd:69`
"`fixed` (default)" after the meter flip (`agent_003` F4); "profile's authored-hue volumetric
block carries the look" vs a block that only disables volumetrics (`agent_002` doc-drift);
map-boundary "returns [] today" comments vs 13 authored rows now collected
(`agent_005` F5); GOALS portal/collision counts (`agent_005` F2/F4). Cheap to fix, and
every other RC's evidence chain depends on citations staying alive.

### Also-rans folded into the above

- **First-boot flow (P2):** PLAY boots contract-1 map directly, skipping the Thieves' Den
  hub that shipped PLAY enters (`main_menu.gd:1448-1470`, self-flagged `STILL_UNVERIFIED`;
  footage Den spawn ≈00:05–00:12); `BPUI_TitleScreen` login/queue absent port-side
  (`agent_049` F2–F3). Menu/prep copy itself is faithful (t210 checks all match).
- **Takedown victim animation (P2):** shipped synced first-person grab at footage 20:00
  (`f_0240`); port `play_takedown_vic` warns "real anims unavailable" and no-ops
  (`guard_ai.gd:1159-1167`, `agent_095`). Belongs to the warp/contextual-anim cluster
  (`PLUGIN_AUDIT.md:725-727`) once agents 013/015/016 land.
- **Footage settings confound (method note):** capture ran at ResScale 42 / Low shadows /
  Textures Medium (t180, `agent_006`), and shipped scalability is 11 groups × 4 levels +
  ResolutionQuality 50/67/71/75/100 with no port producer (`agent_055` F3) — visual
  comparisons against footage systematically understate shipped defaults.
- **Collision headroom (conditional P1):** authored demand 30,873 shapes vs 31,400 building
  cap (~527 headroom) with counted drops; runtime `collision_dropped` on current build
  unprobed (`agent_005` F2) — `STILL_UNVERIFIED` until a live-load probe runs.

## Sequenced fix waves (lanes/owners + validation gates)

Owners use the lane names already in flight (`STATUS.md:81-96`) plus REAP scope lanes.
Per `AGENTS.md` steps: one subsystem per change; every kept/rewritten function carries its
`## Steam:` anchor or honest `Port-only:`/`STILL_UNVERIFIED` label; land gate = compile
check (`tools/check_scripts_compile.gd`, import first on fresh tree) quoted verbatim +
`gdstyle fmt` clean on touched files + ≥10 anchor spot-checks quoted. No gate, no merge.

- **W0 — Anchors/docs (DOCS lane, `STATUS.md:90`).** Restore-or-delete the two dangling
  citations (RC-H); fix stale `fixed`-default, volumetric-block, map-boundary comments and
  GOALS counts (8,601→8,603, portal scope 285→129-in-Guildhall). *Gate:* both cited files
  exist or citations replaced; every edited count reproduced by a quoted grep/JSON count.
- **W1 — Producers + regen gate (one producer per change: weather 081-scope, materials,
  vfx, hearing).** Fix `_num` dict bug (`agent_002` F6); emit atmosphere block or explicit
  null-with-reason; stop name-filter dropping sky/master scalars needed downstream — at
  minimum stop stem-guess albedo for no-albedo-slot Unlit masters (M_Sky class, `agent_006`
  F6) and bind guessed albedo only where tier is authored-or-counted-visible; hearing
  portal scope 285→287 (FTUE pair, `agent_005` F4); regen `systems.json` so
  `cull_distance_m` exists ×122. *Gate:* producer-key census asserts presence ×N before
  merge (the F-06 lesson); fresh-clone regen diff clean; Graybox-49 reproducibility
  dispositioned (copy-candidate or census-exempt, `agent_089`).
- **W2 — Sky/fog/AEM calibration honesty — single owner per behaviour (SKY lane
  `cycle6-sky-curve-fix`, MAT lane `TAT-2-w2-fix-mat`, `STATUS.md:83-87`).** Decide one
  composition owner (evaluator vs loader) and delete the dead one; align Overlay math
  (`agent_006` F3/F8). Either wire authored volumetric/second-fog/`LocalVolumetricFogDensity`
  to renderer slots under one labelled scale, or disposition them explicitly off and delete
  the false coverage claims (`weather_profile.gd:1400-1401`, `mission_controller.gd:512`);
  reset every fog slot at apply start (stale-state leak, `agent_002` F4). AEM: re-pin only
  via a fresh paired GPU-meter + footage-frame run recorded in-repo; until then revert the
  meter-as-default justification to `STILL_UNVERIFIED` and collapse the Den's three
  exposures (0.707/1.15/1.9) to one documented path (`agent_003` F1/F2/F4). GroundWetness:
  add landscape uniform or disposition the seam (`agent_008` F1). *Gate:* paired-capture
  report path exists and reproduces; dead-meta grep = 0 or meta read by exactly one owner;
  M_Sky generated record has authored params, no smokestack albedo.
- **W3 — Last-mile wiring (small, per-subsystem lanes).** Pass `cull_distance_m` at
  `level_loader.gd:10252` (null → no-cull, `agent_009` F-01); emit the 12 missing Niagara
  owner signals in device lanes + off-pairs (F-04); classify dominant graph functions or
  silence per-material warn-spam (`agent_006` F2); wire-or-cut `BlendspaceEvaluator`
  (verdict after agents 015/016); keep StateTree shadow-only until #442 tags complete —
  explicitly not a W3 item. *Gate:* consumer census — every emitted key/signal/row has
  ≥1 live caller; probe asserts (e.g. `cull_distance_for("NS_Candelabras_Flame")==30.0`).
- **W4 — Meshes/LOD/streaming substitutes (meshes + levels lanes).** Export LOD1+ for the
  121 multi-LOD meshes; generate cheap LODs for the 1,668 single-LOD Nanite meshes so
  `--perf-mesh-lod`/`lod_bias` become real levers; re-measure 22/45/95 m cuts by footage
  pan frame-diff, not stills. Live-load probe for `collision_dropped` (RC also-rans).
  *Gate:* mesh-lod lever measurably changes drawn tris; pop-in diff report quoted;
  `collision_dropped=0` on Guildhall or budget raised with measured evidence.
- **W5 — Sensory completion (AI/hearing lane; Ghidra-dependent parts blocked on owner
  session).** Wire emitters for the 39 unreachable DT rows or disposition each with
  evidence; mesh→physmat producer join (kill Stone ×1.5 fallback or count it to zero);
  decide `dash`/`dodge` guard intent (`agent_032` F5). Closed-portal multiplier stays
  sentinel-0.0 + `STILL_UNVERIFIED` until the Ghidra lane lands (`STATUS.md:94-96`) —
  no invented value. *Gate:* 54/54 stim rows dispositioned reachable-or-excluded;
  fallback counter trend quoted.
- **W6 — Flow/backend/scalability dispositions (ui/governance lanes, lowest solo impact).**
  PLAY→Den hub route-or-disposition (`agent_049` F2); remove or label KEY_G/KEY_C QA seams;
  fix `parity_governance` vs `coop_provenance` contradiction (`agent_063` F4); scalability:
  either a `DefaultScalability.ini` producer feeding the 11-group ladder, or an explicit
  Port-only 3-level ladder doc so settings parity is never claimed (`agent_055` F3).
  *Gate:* governance/provenance agree under `TAT2_PARITY_ONLY=1`; solo boot flow matches
  footage timestamps 00:00–03:30 frame checks.

## Consolidated STILL_UNVERIFIED (do not invent values for any of these)

True HDR scene EV100 / UE AEM metering weights+constant; UE height-fog integral and both
`×0.03` scales; volumetric-field→Godot mapping; closed-portal multiplier value/formula
(CDO-only); in-range hearing decay law and `SpeedOfSoundSq` travel time; master-graph
folding semantics (524 functions, no topology in dumps); ORM channel packing per texture
family; Nanite/Streaming/VT CVar defaults; transient pop-in rate; shipped WP cell radii;
dynamic-sublevel trigger law; per-sublevel `LevelTransform` bake-in beyond POI;
runtime `collision_dropped`; whether shipped abilities use GAS `LocalPredicted`;
Iris relevancy/cadences (BP/CDO absent); `LocalVolumetricFogDensity` consumer;
`CloudMaskGenerator` compositing; title/login queue visuals; blendspace-evaluator wiring
intent; SmartObject behaviour semantics. Footage limits: SDR-only, single-player,
ResScale-42/Low-settings capture, stills at ≤1 fps sampling — none of the above is
footage-provable.

## Bottom line

The port's authored *data* plane is largely faithful (16/16 weather presets, 54/54 hearing
rows, V3 curve 8/8, 12,557 dumps with zero real-content gap). Parity fails at the joints:
producers filter/null before consumers see data (RC-A1), consumers run invented calibrations
anchored to deleted inventions (RC-A2), authored features are switched off (RC-A3/RC-B),
whole categories are replaced by discrete substitutes (RC-C), evaluators sit unwired beside
duplicate implementations (RC-D), and generated artifacts drift unregenerated (RC-E).
Fix order W0→W6 above attacks joints in player-visible order; the Ghidra-blocked
closed-portal constant and the 85 unlanded peer reports are the two hard dependencies
on this synthesis being refreshed rather than trusted as final.
