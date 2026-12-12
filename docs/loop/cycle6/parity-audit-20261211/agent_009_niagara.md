# Agent 009 — Particles/Niagara parity audit (2026-12-11)

Scope: Niagara systems/emitters/culling/ribbons. Read-only except this report.
Sources: `ROSTER.md:27`, `PLUGIN_AUDIT.md:92,375-382,677-684`, r2wave
INDEX/LEDGER + shards 052/056/057/058/059/086/089, `extracted/json` NS/NE/NET
dumps, `game/data/generated/vfx/{systems,niagara_events,niagara_overrides}.json`,
`game/src/core/vfx/*.gd`, `vfx_manager.gd`, `level_loader.gd:_spawn_level_niagara`,
`level_niagara.gdshader`, footage frames in `/tmp/opencode/parity-audit/agent_009/`.
No new r2 run was needed; no Ghidra, no `aaa`/`-w`.

## Census (verified from generated JSON + extracted dumps)

- **122 systems** in `systems.json` (`system_count`, 59 folders): classes
  `sprite_only` 29, `mesh_or_ribbon` 72, `graph_heavy` 21. 619 emitter handles,
  449 enabled. 5,124 curve LUTs and 1,275 scripts **counted, not translated**
  (`systems.json:notes`; `tools/parse_vfx.py` header; `catalogue.md`).
- **Loop duration: resolvable for 0/122** (`loop_resolvable=false` everywhere;
  note: `SystemStateData` carries only an unbound `ParameterBinding`).
- Parameter defaults: 277/295 decoded; 18 reference/data-interface entries
  undecodable with `default=null` (`systems.json:parameter_default_census`).
- Renderer kinds per system: sprite 99, mesh 42, ribbon 21, light 17, decal 2,
  component 1. Materials: 151 distinct, 5 unresolved (BallisticsVFX explosion/
  muzzle masters, 3 Niagara defaults incl. `DefaultSpriteMaterial`).
- **Empty shells (render nothing): 4** — `NS_AntiStealth_TripwireEffect`,
  `NS_CarryingMajorLoot`, `NS_VrilWire_Launch`, `NS_WardZone_Shards`
  (0 enabled emitters, 0 renderers; verified `NS_WardZone_Shards.json`: 3
  emitters, 0 enabled). Port correctly skips them (`niagara_library.gd:290-300`,
  culler `_shells` AND, `level_niagara_culler.gd:38-46,112,144,168,200`).
- Data interfaces present in extracted systems: SpriteRendererInfo ×47,
  MeshRendererInfo ×16, CollisionQuery ×16, others ×≤6; skeletal-mesh systems:
  `NS_DisguisedCoopPlayer`, `NS_Lightings_Guard`, `NS_Poison_Fume`,
  `NS_RespawnRitual_Particles`; vector-field systems incl. `NS_KnockoutGas`,
  `NS_SmokeBomb`, `NS_LootAura` family. None of these sim paths exist in the port.
- Overrides: `niagara_overrides.json` — 80 source files, 78 with placements,
  58 components decoded, 32 values decoded at top level `decoded`, 2 missing
  sources (`Menus/MainMenu/BeautifulCorner_Startscreen_P.json`,
  `OldManor/OldManor_Geo.json`), 5 skipped reference types (ColorCurve,
  GameplaySimComp, Positions, SpawnPositions, Velocities) — each honestly
  enumerated in the producer output, consumed via `niagara_params.gd` PARAM_STATUS.
- Event bridge: `niagara_events.json` 21 bindings (9 bound-signal, 12 unbound),
  2,647 authored placements total (turret destruction/desactivated 478 each,
  candelabra flame-out 387, door-break dust 283). Embedded fallback mirror in
  `niagara_event_bridge.gd:34-182`; OFF_SIGNALS pairs at `:187-192`.
- Extracted tree also holds 13 `NET_*.json` effect types and 8 `NPC_*.json`
  parameter collections — the producer notes state these are *not* systems and
  stay outside `systems.json` (`systems.json:notes[2]`), but NET cull data is
  supposed to join via `cull_distance_m` (see F-01).

## Plugin / native anchors (re-verified, not copied)

- `PLUGIN_AUDIT.md:92,375-382`: Niagara = PARTIAL; "GPU sim approximated with
  shaders/billboards (`APPROX_SHADER`), not a Niagara VM port". Accurate.
- `WwiseNiagara` = OPEN-RE-GAP (`PLUGIN_AUDIT.md:126,677-684`): single class
  `UNiagaraDataInterfaceWwiseEvent` (`WwiseNiagara.hpp:4`,
  `EventToPost/GameParameters/MaxPostsPerTick`). Re-grep of `game/src` +
  `tools/*.py` + `extracted/json` = **0 hits** — still no usage evidence and no
  port posting; the bridge posts Godot signals only. r2 anchor
  `0x146047b50` (174 B UClass stub, `/Script/WwiseNiagara`) + builder
  `0x1460488f0` "Wwise Event Interface / Post Event / Pause Audio"
  (`agent_086.md:69-70`) prove the interface *exists* in the shipping binary;
  whether any shipped system binds it is STILL_UNVERIFIED.
- r2wave Niagara identity (reused, cited): agent_052 GPU particle-shader
  registration seam (`0x143a100d0…`), agent_056 Niagara tail (param appenders
  `0x143f60040`, `FNiagaraShaderMapContent` `0x143f803a0`), agent_057 Niagara
  plugin slice (DataChannel DI, SimCache, ray-trace DI), agent_058
  (`FNiagaraDispatchIndirectArgsGenCS` `0x1441bf420`, `bSubImageBlend`
  `0x1441c3050`), agent_059 (`NiagaraMeshRendererProperties` `0x1441e1a30`,
  `NiagaraSpriteRendererProperties` `0x144278bc0`, spawn/update binder
  `0x144260f40`), agent_089 ChaosNiagara (`0x146445a80`). All are engine-plugin
  registration machinery; **no TAT gameplay function** is provable from r2 —
  consistent with `TAT.hpp` hits being field declarations only
  (`RainNiagaraComponent`/`WindNiagaraComponent` `TAT.hpp:6942-6943`,
  `UTATParticleSimulationNiagaraDataInterface` `:11359`,
  `SpawnSystemAtLocationInRealm(...,preCullCheck)` `:9714`).
- Weather-actor ctor creates `RainNiagaraComponent`/`WindNiagaraComponent`
  (`0x145001b70`, agent_071) — rain/wind are Niagara-driven in shipped build;
  port rain is its own path (agent_001/002 lanes), not audited here.

## Findings

### F-01 (HIGH) — Authored cull distances never reach the port; global 60 m used for everything
- Producer *does* compute NET cull distances: `tools/parse_vfx.py:263-302`
  reads `SystemScalabilitySettings.Settings[*].MaxDistance` (UE cm→m) for
  `bCullByDistance=true`, first rung wins, ladder recorded; `:507-512,567-569`
  stamps `cull_distance_m`/`cull_distance_ladder_m` per system.
- Extracted NET facts (verified): `NET_Fireplace` bCull=false everywhere →
  None (never cull); `NET_Loot` 2000 cm = 20 m; `NET_Moth` 10 m;
  `NET_MagicMarker_Footsteps` ladder 5/15/30 m; `NET_Train` 150 m;
  `NET_SecurityEye` 50 m; `NET_Candelabras` 30 m; `NET_FarDistance` 200 m;
  `NET_LightBeams` 15 m; `NET_LootBagValue` 5 m.
- But the checked-in `systems.json` is **stale**: mtime 18:09 vs producer
  22:57; it has **no `cull_distance_m` key at all** on any record (122/122
  null/absent) — regen predates the NET join. `niagara_library.gd:305` reads
  `s.get("cull_distance_m", -1.0)` → always -1.
- Worse, the loader never passes it: `level_loader.gd:10252`
  `culler.call("add_chunk", mmi, radius, asset, bucket_actor)` — the 6th
  `cull_distance_m` arg (`level_niagara_culler.gd:91`) is never supplied
  (grep for `cull_distance_for|cull_distance_m` outside library/culler = 0).
  Result: every chunk uses `CULL_DISTANCE_M = 60.0` (`level_niagara_culler.gd:28`)
  regardless of authored 5 m–200 m. Fireplace flames that should never cull
  vanish at 60 m; train smoke authored for 150 m is cut at 60 m; loot glints
  authored at 5 m draw to 60 m.
- Additional mismatch: producer keeps only the *first* ladder rung as
  `cull_distance_m` (`parse_vfx.py:297`); UE behaviour with a 500/1500/3000
  ladder + `SignificanceHandler` distance is STILL_UNVERIFIED — the culler
  header itself flags this (`level_niagara_culler.gd:21-27`). The culler's
  chunk-centre + radius + hysteresis test is a port invention, honestly
  labelled "Port-only" on every method; it is *not* UE significance culling.
- **Fix lane:** regen `systems.json` via normalisation pipeline; wire
  `info.cull_distance_m` through `level_loader.gd:10252` into `add_chunk`;
  treat `null` (NET_Fireplace) as "no cull" not default-60. Probe: assert
  `cull_distance_for("NS_Candelabras_Flame") == 30.0` after regen.

### F-02 (HIGH) — No particle simulation: one static quad per placement
- The entire level-Niagara render is one MultiMesh quad per placement
  (`level_loader.gd:_spawn_level_niagara` `:9892+`; chunk split 32 m at
  `:10049`), shaded by `level_niagara.gdshader` (109 lines): camera-facing
  billboard, `sin(TIME…)` pulse/shimmer, optional sprite/SubUV sampling. There
  is no age, velocity, spawn-rate, loop-duration (unresolvable, census above),
  curve-LUT, collision, skeletal-attachment or GPU-sim path. `vfx_manager.gd`
  procedural effects (smoke plume `:841`, candle flame `:234`, lightning `:1144`)
  are self-labelled `APPROX_SHADER`/`APPROXIMATE` port inventions — honest, but
  they are *not* the shipped systems.
- Footage evidence of the gap:
  - t≈540 s (contact tile 4): a **purple volumetric beam/smoke shaft** sweeping
    from the player's lance across the rooftop — a continuous ribbon/mesh
    effect (`NS_ThrowPath`/`NS_LightningBeam_Continuous` class) with real
    motion; the port's nearest equivalent is the static `tat_beam` shader or a
    single tinted quad — no swept trail exists.
  - t≈900 s: visible **purple smoke volume** filling the right half of the
    frame in a library interior (smoke-bomb-class effect, `NS_SmokeBomb`);
    port `spawn_smoke_plume` is a layered billboard stack with
    "invented grey-white tint" (`vfx_manager.gd:877`) — shape/edge fidelity is
    a stand-in, and `niagara_params.gd:274,278` admits `ParticleScale`/
    `VelocityScale` are enumerated but not applied (identity defaults).
  - t≈120 s (contact tile 2/3): night exterior with dense falling particles
    (rain/motes) + warm lantern glows — port rain/wind path is separate
    (agent_001/002); level-Niagara motes would render as pulsing static quads.
  - t≈2100 s: saturated red alert wash with a crumpled enemy silhouette
    dissolving into particles at left — a skeletal-mesh particle effect
    (`NS_DisguisedCoopPlayer` class); the port's skeletal-mesh systems have no
    path at all (counted only as billboard fallback).
- **Fix lane:** this is the known PARTIAL ceiling (PLUGIN_AUDIT). Minimum
  honest step: a CPU particle sim for `sprite_only` systems (29) driven by
  decoded spawn/age data; mesh/ribbon/light stay fallback until then. Do not
  claim parity for the other 93 systems.

### F-03 (MEDIUM) — Ribbons: material carried, trail never simulated
- 21 systems carry a ribbon renderer (incl. `NS_GooTrails`, `NS_SmokeBomb_Projectile_Trail`,
  `NS_PoisonDartTrail`, `NS_ThrowPath`, `NS_Truncheon_Attack`, `NS_WeaponTrailBrushStroke`).
  `niagara_library.gd:56-58,190-195,265-276` carries `ribbon_renderers`
  (material + `uv_distribution`) into `info()` and can bind a mask-acceptable
  texture — but **grep shows `ribbon_renderers` is consumed nowhere in
  `level_loader.gd` or `vfx_manager.gd`**; the trail path is documented as
  "loader-owned" and never built. `niagara_params.gd:196` says the same for
  `TrailLength`. Net effect: projectile trails and weapon sweeps render as a
  single static quad at the placement point, or nothing if event-gated.
- Footage t≈540 s purple beam (above) is exactly this missing path.
- **Fix lane:** trail sim lane — record per-frame head positions for the 21
  ribbon systems, extrude `uv_distribution` quads; until then the census
  counters (`niagara_fallback_ribbon`) are the only trace.

### F-04 (MEDIUM) — Event-gated bridge is half-bound; 12/21 rows never fire from gameplay
- `niagara_events.json`: 12 of 21 bindings have empty `godot_signal`
  (turret destruction/desactivated ×478 placements each, door-break dust ×283,
  eye-spotted ×181, power-wall broken, loot aura/glint, tutorial fairy, sink
  water ×3, candelabra flame-out ×387). `niagara_event_bridge.gd:17-27` states
  these bind "through `notify_owner_state` only and are counted as
  unbound-signal until an owning lane emits a signal" — i.e. in normal play
  they never switch on. The candelabra row is additionally *double-counted* as
  a risk: its owner `den_candelabra_area` is the den device that previously
  called the facade directly (`niagara_event_bridge.gd:7-8`).
- Bound rows (9) depend on device signals existing (`alarm_triggered`,
  `container_broken`, `gate_activated`, `valve_changed`, `powered`,
  `ward_activated`); `OFF_SIGNALS` (`:187-192`) only mutes ward/escape pairs —
  every `enable` row without a paired off stays latched on once fired, with no
  authored `bAutoActivate` round-trip (STILL_UNVERIFIED vs shipped BP logic).
- **Fix lane:** emit/consume the missing owner signals in device lanes
  (security_turret destroyed/turned-off, swinging_door broken, alarm_eye
  spotted, power_source broken); add off-pairs per dump BP cites.

### F-05 (MEDIUM) — Sizes/colours: authored where decoded, guessed where not (labelled)
- Base billboard size per complexity class (`niagara_library.gd:26-35`:
  0.12/0.18/0.25 m) is explicitly `STILL_UNVERIFIED` guessed stand-in;
  per-placement `User.Scale/SpriteSize` wins when decoded
  (`level_loader.gd:9863-9888`, precedence documented; `SpriteSize` cm-read
  itself STILL_UNVERIFIED, `niagara_params.gd:116`).
- Tint chain (param colour → material vector → family fallback) is counted
  (`ctx_tint_param/material/fallback`, `level_loader.gd:9982-9995`;
  `FALLBACK_TINTS` `niagara_library.gd:77-84` keyed by name/folder substring) —
  honest accounting, but fallback tints are inventions; mesh renderers keep the
  system tint material because "the authored VFX material graph is not
  reproducible" (`niagara_library.gd:54`), and light renderers use stand-in
  energy/range for authored HDR `ColorAdd` 40000 (`:62`, `level_loader.gd:10023-10025`).
- `sprite_masks.gd`/`sprite_tokens.gd` gate (measured soft-mask accept) is a
  genuine fidelity win: opaque atlas/normal pages correctly refuse to bind.
  SubUV density atlases (candle flames) are the one animated path that works
  (`level_niagara.gdshader:29-38,88-103`) — TIME-based, per-instance phase via
  golden-ratio hash; still not per-particle age (STILL_UNVERIFIED vs cooked).

### F-06 (LOW) — Duplication / drift risks
- `niagara_event_bridge.gd` embeds a full copy of the generated table
  (`FALLBACK_TABLE`, 21 rows) — intended pre-regen safety, but it is a second
  source of truth that can drift silently from `parse_niagara_events.py` CURATED.
- Loader keeps instantiating shell-system MultiMeshes (culler hides them);
  noted as debt in `level_niagara_culler.gd:43-45`.
- `systems.json` staleness (F-01) proves regen discipline is the weak point:
  producer changed at 22:57, artifact at 18:09 same day, no gate caught the
  missing `cull_distance_m` key consumers depend on.

## Unknowns (STILL_UNVERIFIED — do not claim)

1. UE significance/cull semantics vs the port chunk-centre test; ladder
   (multi-rung) selection rule; `DeactivateResume` vs `DeactivateImmediateResume`
   resume behaviour on re-entry.
2. Loop durations for all 122 systems (unresolvable from extracted JSON).
3. Compiled Niagara graphs (spawn rates, curve LUTs, velocity/age envelopes) —
   counted, never translated.
4. Whether any shipped system binds `UNiagaraDataInterfaceWwiseEvent`
   (binary proof of the class exists; usage hunt outstanding).
5. `UTATParticleSimulationNiagaraDataInterface` semantics (custom DI in
   `TAT.hpp:11359`); `SignificanceManager` generic subsystem (PLUGIN_AUDIT:110).
6. Rain/wind Niagara parameters (`DefaultRainParticleSystem` etc.) end-to-end
   parity — owned by sky/weather lanes, noted here only.

## Fix lanes (priority order)

1. **Cull wiring (small, high value):** regen `systems.json`; pass
   `cull_distance_m` (null → no-cull) at `level_loader.gd:10252`; probe assert.
2. **Event signals:** device lanes emit the 12 missing owner signals; bridge
   off-pairs per BP cite; den candelabra single-owner cleanup.
3. **Sprite_only sim:** CPU emitter sim for the 29 sprite-only systems using
   decoded defaults + overrides; keep mesh/ribbon/light as counted fallbacks.
4. **Ribbons:** trail recorder for the 21 ribbon systems (projectiles, goo
   trails, weapon sweeps, throw path).
5. **WwiseNiagara usage hunt:** grep extracted systems for the DI; if bound,
   wire PostEvent/RTPC posting into the audio lane; else disposition no-port
   with evidence.
6. **Regen gate:** CI check that `systems.json` carries producer keys
   (`cull_distance_m`) before merge.
