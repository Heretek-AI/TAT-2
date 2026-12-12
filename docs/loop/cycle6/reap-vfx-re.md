# REAP-VFX — RE dossier (depth-2 FIRST, read-only audit)

Worktree: `TAT-2-w2-reap-vfx`, branch `cycle6-reap-vfx` (from dump2 HEAD `a79c7332`).
Scope audited read-only: `game/src/core/vfx_manager.gd` (1,975 lines, 49 funcs),
`game/src/core/vfx/*.gd` (level_niagara_culler 186, niagara_event_bridge 536,
niagara_library 419, niagara_params 711, sprite_masks 194, sprite_tokens 242),
`tools/parse_vfx.py` (709), `tools/parse_niagara_events.py` (414),
`tools/parse_niagara_overrides.py` (355). Total 5,741 lines.
Out-of-scope files cited read-only only where named (level_loader fog/niagara spawn,
weather_profile, devices).

Anchor census in scope: `## Steam:` = **1** (`vfx_manager.gd:643`, footstep mask)
vs 48 `## Port-only:` in the same file; all six `vfx/*.gd` files 0 Steam
(`grep -c` verified). This matches REAP_PLAN inventory (`vfx_manager.gd 1/49`).

## Evidence presence (fresh worktree, verified by `ls`)

| Source | Worktree | Sibling `TAT-2/` |
|---|---|---|
| `extracted/json/**` | **ABSENT** (gitignored `.gitignore:2`) | present — all counts below from here, cited as `extracted/json/…` |
| `game/data/generated/vfx/{systems,niagara_events,niagara_overrides}.json`, `catalogue.md` | **ABSENT** (`game/data/generated/` holds only `cloth_simulation.json` + `tables/`; gitignored `.gitignore:6`) | present — census quoted below |
| `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` | ABSENT | present (26 `Niagara` hits) |
| `docs/loop/cycle5/r2wave/{INDEX,LEDGER,agent_057,agent_058,agent_059}.md` | present | — |

All three producers `--check` **fail in this worktree before normalize** (expected,
fail-closed): `parse_niagara_events.py` → "systems catalogue missing … run make
normalize first" (`tools/parse_niagara_events.py:344-348`); `parse_niagara_overrides.py`
→ "levels dir missing" (`tools/parse_niagara_overrides.py:241-243`); `parse_vfx.py`
→ SystemExit refusing without `materials.json` (`tools/parse_vfx.py:516-520`).
`--check` itself is a temp-build byte-compare (`tools/producer_cli.py:88-93`,
`check_build`); events/overrides producers are **not** in Makefile NORMALIZERS
(`tools/parse_niagara_events.py:28-34` REGEN-AT-MERGE note) — stale-payload risk.

Sibling generated census (producer output, treat as the catalogue of record):
122 systems (120 `NS_` + 2 `NE_`); classes `sprite_only`=29, `mesh_or_ribbon`=72,
`graph_heavy`=21; exposed-param defaults 277/295 decoded, 18 reference-typed
undecodable; materials 151 distinct, 146 resolved, 5 missing, 34 resolved-without-texture,
305 renderer entries with texture (`systems.json` top-level, mirrored in producer
notes `tools/parse_vfx.py:621-645`). Events payload: 21 rows, 9 bound-signal /
12 unbound, 0 dropped_uncited. Overrides payload: 80 sources, 58 components,
32 decoded, 5 skipped rows (see §d).

Authored corpus census (my count over all 122 `extracted/json` NS/NE dumps):
renderer-kind combos — sprite-only 46, mesh+sprite 26, mesh-only 9, ribbon+sprite 8,
ribbon-only 8, light combos 17, decal 2, component+sprite 1, **no renderers 4**.
Data-interface instances: Curve 4,277; SpriteRendererInfo 431; VectorCurve 422;
ColorCurve 293; **VectorField 211** (every sampled `Field` = `/Niagara/VectorFields/Assets/TilingCurl32`,
the tiling curl-noise field); **CollisionQuery 172**; SkeletalMesh 14 (4 systems);
Spline 25; StaticMesh 5. ~35/122 systems carry vector fields; 4 carry skeletal-mesh DIs.

---

## (a) Per-system fidelity audit — 16 sampled systems

Runtime has **two disjoint paths**, and every sampled system falls into one or both:

- **Level path** (placed systems): `level_loader.gd:9916` `_spawn_level_niagara` →
  one instanced quad (or authored-mesh instance) per placement per 32 m chunk,
  shaded by `game/src/core/level_niagara.gdshader` (109 lines, read in full):
  camera-facing billboard (`gdshader:53-64`), authored `User.Scale` XY size,
  per-instance tint from `INSTANCE_CUSTOM`, procedural radial falloff
  (`gdshader:69-72`) unless `use_sprite` binds a measured mask
  (`sprite_masks.gd:144-150`) or `use_subuv` slices a luminance density atlas
  (`gdshader:76-101`). Temporal behaviour = invented `sin(TIME…)` pulse+shimmer
  (`gdshader:52`, `:103`), `hdr_gain=2.0` (`gdshader:41`), `pulse_speed=2.4`,
  `pulse_amount=0.35` (`gdshader:38-39`) — no authored source for any of these.
  Catalogue data supply: `niagara_library.gd:105-311` `ensure_loaded()` carries
  sprite path/tokens, mesh payload (`:150-186`), ribbon material+UV (`:187-191`),
  renderer kinds (`:275-285`); `RENDERER_FALLBACK` (`:45-70`) honestly records
  mesh=authored_mesh, ribbon=billboard, light=budgeted_light, decal/component=billboard.
- **Dynamic path** (gameplay spawns): `vfx_manager.gd` `spawn_*` functions —
  all invented geometry/materials, each self-labelled Port-only (see table).

Classification key: **APPROX_SHADER** = authored system simulated by invented
shader/quads/CPU particles; **PARTIAL** = some authored payload carried 1:1
(texture/mesh/material vector) but graph behaviour (emitters, curves, curl,
collision, timing) dropped; **ABSENT** = authored renderers exist, port renders
nothing equivalent (or inverse: port renders invented content for an empty shell).

| # | System (extracted/json) | Authored content (measured) | Runtime (file:line) | Verdict |
|---|---|---|---|---|
| 1 | `NS_SmokeBomb` `Art/Effects/SmokeBomb/NS_SmokeBomb.json` | 14 emitters / 11 enabled (Dark_Muzzles, Muzzles×2, Lines, Smoke_Left/RightSide×2, LingeringSmoke_Volumetric, Smoke001, SmokeWisps001); 24 scripts; **172 curve LUTs**; 11 sprite renderers (MI_SmokeVolumetric, MI_Flash_01_Translucent ×4, MI_SmokeBomb_Bomb02, MI_SmokeBomb_Wisps; mixed Unaligned/FaceCamera and VelocityAligned/CustomFacingVector, `bSubImageBlend` mostly False); exposed `ParticleScale`, `VelocityScale` | Dynamic: `spawn_smoke_plume` `vfx_manager.gd:1018-1084` — 3 invented GPUParticles3D layers (counts 14/22/8, lifetimes 3.2/5.5/6.5 s at `:1061-1070`), procedural soft-puff spheres (`tat_smoke.gdshader`, header admits "compiled Niagara system was NOT decompiled"), invented growth curve (`:1099-1107`) and alpha ramp (`:1111-1122`). Level: single billboard quad/placement. Only extents (5×5×4 m) + 25 s ttl are authored (`vfx_manager.gd:69-74` cite of `BP_SmokeBomb_WorldActor`) | **APPROX_SHADER** (extents/ttl data-faithful). 172 LUTs, muzzle/lines/wisp emitter roles, VelocityAligned facing: all dropped |
| 2 | `NS_KnockoutGas` `Art/Effects/KnockoutGas/NS_KnockoutGas.json` (+ byte-twin `NS_Stamina_Bomb`, identical 23/48/586 census) | 23 emitters **all enabled**; 48 scripts (corpus max); **586 LUTs** (corpus max); 8× VectorField `TilingCurl32`; 1 LightRenderer **`ColorAdd={40000,40000,40000}`** (HDR), 1 mesh, 22 sprite renderers; exposed `ParticleScale`, `VelocityScale` | `smoke_projectile.gd:190` only calls `request_niagara_system("NS_KnockoutGas",…)` → chunk on/off (`vfx_manager.gd:1660-1670`); level path = 1 billboard + max 1 budgeted OmniLight3D/system (`niagara_library.gd:58-61`, magnitude dropped, reason admitted). No curl, no curves, no 23-emitter structure | **APPROX_SHADER**. `ColorAdd` 40000 HDR recorded by producer (`parse_vfx.py:259`) but unread by runtime |
| 3 | `NS_GooSplash_Explosion` `Art/Effects/Goo/NS_GooSplash_Explosion.json` | 12 emitters / 8 enabled; 22 scripts; 132 LUTs; **8× CollisionQuery DI**; 6 mesh renderers (Sphere, SM_VFX_Slash02 ×2, SM_VFX_Splash01 ×2, SM_VFX_Splash03, all Scale {1,1,1} LODLevel) + 2 sprite; exposed `Color`, `PuddleHealth` | Mesh payload carried verbatim (`niagara_library.gd:155-185`, scale axis-swap `:166-170`); sprite → billboard; collision: **nothing** (no depth/collision sampling in `level_niagara.gdshader`); curves dropped; `PuddleColor` is in tint chain (`niagara_params.gd:260`) but authored name here is `PuddleHealth` | **PARTIAL** (mesh data-faithful; sim absent). Misnomer risk: `PuddleHealth` ≠ `PuddleColor` |
| 4 | `NS_SecurityEye_Alerted` `Art/Gameplay/SecurityEye/NS_SecurityEye_Alerted.json` (twin `…_Spotted` identical census) | 4 emitters (Embers, Source, **RibbonTrail**, Flames); 11 scripts; 28 LUTs; **12× TilingCurl32**; ribbon (M_SecurityEye_Ribbon) + 2 sprite; exposed: none | Event bridge enables chunk (`niagara_event_bridge.gd:50-55` row, `alarm_triggered`); ribbon → single-quad billboard (`niagara_library.gd:54-57`); curl dropped | **APPROX_SHADER** |
| 5 | `NS_WardZone_Shards` `Art/Effects/WardZones/NS_WardZone_Shards.json` | **3 emitters, 0 enabled; 0 renderers;** 2 scripts; 0 LUTs; exposed `Alpha`, `BoxSize`, `EffectColor`, `RandomHue`, `ShardSpawnRate` | Authored shell renders nothing, but port (i) invents `spawn_arcane_ward` (`vfx_manager.gd:1330-1444`, 125 lines: veil quad + 6 shard boxes + motes + wash light, zero gameplay callers found) and (ii) `ward_zone.gd:455` requests the placed system (visual no-op) while the real ward visual is the device's own BoxMesh+`tat_ward.gdshader` (device layer, outside scope) | **ABSENT authored / FABRICATED runtime**. The single worst fidelity inversion in scope |
| 6 | `NS_MagicMarker_Footstep` `Art/Effects/Thiefvision_Footprints/NS_MagicMarker_Footstep.json` | 5 emitters / 1 enabled (`Steps`); 1 mesh renderer (Cube, scale 1); 4 scripts; 12 LUTs; exposed ×8: `ColorMultiplier`, `Fade`, `Fade Duration`, `FootStep_Color`, `FootStep_Lifetime`, `HasMajorLoot`, `IsLeft`, `TimeOffset` | `spawn_footprint_decal` `vfx_manager.gd:742-804`: authored diffuse `T_Crate_Decal_D.png` via `MI_FootSteps_ThievesTrail` (`:15-26`), luminance→alpha bake = the file's **only** `## Steam:` anchor (`:643-645`); `IsLeft` honoured (≈±0.11 m lateral `:773`, mirror `:797-798`). Dropped: `FootStep_Lifetime`/`Fade Duration` (fade hardcoded 6.0 s `:802`, free 6.1 s `:803`), `FootStep_Color` (albedo invented `(0.68,0.74,0.80,0.55)` `:722`), `HasMajorLoot`, `ColorMultiplier`, `TimeOffset`. Thief-vision gating explicitly open (`:22-25`, RE-E-11) | **PARTIAL — closest to data in scope**; lifetime/colour params are the alignable residue (§f.1) |
| 7 | `NS_LootAura` `Art/Effects/LootAura/NS_LootAura.json` | 2 emitters / 1 enabled (`HangingParticulates`); 5 scripts; 18 LUTs; 4× TilingCurl32; sprite `M_Sparkle_01` FaceCamera/Unaligned; exposed `MaxColor`, `MaxGravity`, `MinColor`, `MinGravity`, `ScaleSpriteSize` | `loot_item.gd:89` requests system → billboard. **None** of the five exposed params is in `PARAM_STATUS` (`niagara_params.gd:60-242`) or `TINT_CHAIN` (`:260`): `MaxColor/MinColor` never reach tint (falls to material tint/fallback), gravity never enumerated | **APPROX_SHADER** + silent-drop params (census gap, §d) |
| 8 | `NS_LootStash` `Art/Gameplay/Loot/Stash/NS_LootStash.json` | 10 emitters / 9 enabled (Open, Close, Cracks, HangingParticulates, LightBeam×4, OpeningParticles); 20 scripts; 47 LUTs; 2× curl; 7 mesh (Plane, FXQuadPivotDownEdge) + 2 sprite (MI_BurstEmbers); exposed `Closing`, `PlayAnimation` | Static billboard/mesh instance; `Closing`/`PlayAnimation` = `ignored-timing` (`niagara_params.gd:194-197`). Open/close animation absent; light-beam meshes static | **APPROX_SHADER** |
| 9 | `NS_WeaponImpact_HeavyAttack` `Art/Effects/WeaponImpact/NS_WeaponImpact_HeavyAttack.json` | 13 emitters / 9 enabled (Dark_Impact, CoreGlow, WideFlare, Lines001, ShockwaveImpact, CoreBurst, Light_Impact, Distortion…); 29 scripts; 60 LUTs; 9 sprite renderers (MI_MuzzleSprite_01, MI_WeaponImpact, MI_DistortionShockwave_01, MI_ImpactMuzzle_01, M_GlintPS…), mostly `FaceCameraPosition`; exposed: none | Three invented substitutes, none driven by this system: `spawn_muzzle_flash` (`vfx_manager.gd:1681-1719`, real texture `vfx_MuzzleFlare01.png` exists in extract `Art/Effects/WeaponImpact/`, but 0.35 m quad + 0.18 s fade invented; consumer `security_turret.gd:1322-1323`), `spawn_electric_arc`/`spawn_electric_impact` (turret KO chain, §a.13). Distortion/shockwave/glint emitters have no counterpart | **APPROX_SHADER** (texture only) |
| 10 | `NS_Rain_WeatherSystem` `Art/VFX/Environment/RainStorm/NS_Rain_WeatherSystem.json` | 7 emitters / 6 enabled (**MainRainDrops_CPU + MainRainDrops_GPU**, RainSplashes, LightningBolt_Main, Clouds, LightningBolt_Secondary_01); 18 scripts; 22 LUTs; 5× curl; **13× CollisionQuery**; 7 sprite renderers (MI_RainDrops_Additive VelocityAligned ×3, MI_LightningBolt ×2, MI_RainSplashes, M_LightningCloud); exposed ×13: `CPU_RainSpawnRate`, `GPU_RainSpawnRateMultiplier`, `Lightning_Delay`, `Lightning_Enabled`, `LightningColor`, `RainParticles{Close,Far}Brightness{Max,Min}`, `RainParticlesSize{Max,Min,Ratio}` | Every exposed param except `LightningColor` is explicitly `ignored-*` (`niagara_params.gd:106-237`: 2 emitter rates, 2 timing, 7 band). CPU/GPU rain sim, collision splashes, secondary bolt: absent in vfx scope. Weather-owned visuals elsewhere are out of scope — from the vfx side: **absent** | **APPROX_SHADER→ABSENT** in scope; the `ignored-*` enumeration is honest (no silent fake) |
| 11 | `NS_Disguise_Cast` `Art/Effects/Disguise/NS_Disguise_Cast.json` | 6 emitters all enabled (Fountain ×6); 16 scripts; 100 LUTs; **16× TilingCurl32** (densest curl); 4 ribbon (DefaultRibbonMaterial) + 2 sprite VelocityAligned; exposed `ActorTarget`, `InputActor` (both Object-typed) | Ribbon→billboard; curl dropped; Object params skipped by producer by design (`parse_niagara_overrides.py:64-74` `Object` reason) and undecodable in defaults census (18) | **APPROX_SHADER** |
| 12 | `NS_FirePlace` `Art/Effects/Fireplace/NS_FirePlace.json` | 4 emitters (NE_TorchFire, CenterMesh, FlyingSparks, Fountain); 14 scripts; 24 LUTs; mesh `FlameBaseMesh` + 3 sprite (MI_FireBarrelCenter, Explosion_Master2, MI_Fireplace_AdvancedPlayer); exposed: none. Material `M_FireMesh` carries `FlameColor` [1.65,0.16,0] | Two competing paths: (i) level billboard with **FluidNinja SubUV density-atlas slicing** (`sprite_tokens.gd:156-176` `subuv_density`, playback scalars `PlaySpeed`/`CustomTimeOffset`/`EmissiveStrength` read at `:240-242`, luminance mask `level_niagara.gdshader:93-97`) — the only near-data-faithful sprite path; `FlameColor` honoured first in tint pick (`niagara_library.gd:333-337`,`:409`); (ii) procedural teardrop quad `spawn_candle_flame` (`vfx_manager.gd:298-361`, loader consumer `level_loader.gd:5380`, de-duped vs authored flame at `level_loader.gd:10353-10358`) | **PARTIAL** both ways; path (i) alignable 1:1, path (ii) pure invention |
| 13 | `NE_Lightning_Projectile` `Art/Effects/Lightning/NE_Lightning_Projectile.json` | 3 emitters all enabled; 8 scripts; 13 LUTs; LightRenderer with **`ColorAdd`=None (authored null)** + 3 sprite (M_Lightning, M_Generator_Central_Beam, Lightning_Ball_ParticleMat); exposed: none | `spawn_lightning_beam` (`vfx_manager.gd:1743-1805`) resolves authored `M_Lightning` through loader (`:1765`), falls back to invented blue cylinder (`:1767-1776`, `material_fallback` meta honestly set `:1776`); `guard_ai.gd:2330-2331` consumer. Sibling `spawn_electric_arc` (`:1815-1869`) invents deterministic zigzag geometry + cyan `(0.28,0.90,1.0)` claimed "authored hue … KF052" (`:1808-1812`, no dump cite in code) — authored beam is a sprite-material effect, geometry is fabricated | **PARTIAL** (material) / **APPROX** (arc geometry) |
| 14 | `NE_RespawnRitual` `Art/Effects/RespawnRitual/NE_RespawnRitual.json` | 11 emitters / 2 enabled (Open, LightBeam_Combined); 6 scripts; 8 LUTs; 2 mesh (VFXSHAPES_BoxContourGlow, Plane); exposed `Closing`, `CustomTime`, `PlayAnimation`, `PrimaryColor`, `SecondaryColor`, `UseCustomTime`, `X_Bounds`, `Y_Bounds` | Mesh payload carried; `PrimaryColor`/`SecondaryColor` **not in TINT_CHAIN** (`niagara_params.gd:260`) → tint silently falls through to material/fallback; bounds unenumerated; timing `ignored-timing` (`:186-193`) | **APPROX_SHADER** + tint-chain miss |
| 15 | `NS_Firefly_Target` `Gameplay/Tools/PrimaryTools/Firefly/NS_Firefly_Target.json` | 2 emitters; 6 scripts; 16 LUTs; 2 sprite (MI_FireflyParticle, MI_FireflyParticleSmall); exposed ×11 incl. 4 MaterialInterface Object refs (`Large/SmallParticleMaterial` — members of the 18-undecodable census), `AlphaMultiply`, `Color`, `DistanceOffset`, `FadeLength`, `MaxDistance`, `MinDistance`, `Scale`, `SmallParticleRadius`, `SmallParticleSpawnRate` | Invented substitutes `spawn_blue_wisp` (`vfx_manager.gd:809-911`, 107 lines incl. invented mote CPU particles + bob tween) and `spawn_fairy_orb` (`:95-168`) have **zero external callers** (grep over `game/src`+`build`); energy capped at invented 0.65 "mission glow" (`:101-131`, `:820-833`, prints admit "no UE orb authoring"). Real fairy path is `pickpocket_fairy.gd:363` → `request_niagara_system` on the placed system | **APPROX_SHADER** (wisp/orb dead code) |
| 16 | Empty shells: `NS_WardZone_Shards` (above), `NS_AntiStealth_TripwireEffect`, `NS_CarryingMajorLoot`, `NS_VrilWire_Launch` (all: 0 enabled emitters, 0 renderers, 2 scripts) | Producer classes them `sprite_only` + `empty_shell=true` (`parse_vfx.py:435-463`,`:508`) | Runtime library **drops the flag** (`niagara_library.gd:286-301` record has no `empty_shell`) → a placed shell gets the procedural falloff blob like any sprite system | **FABRICATED VISUAL** for shells (should render nothing) — alignable (§f.12) |

**sprite_masks / sprite_tokens role (both files, headers self-describe):**
`sprite_masks.gd` is a measured-once PNG-alpha table (29 textures measured headless;
6 usable soft masks; band rules `:125-150`) gating the shader `use_sprite` switch —
port-original measurement glue, correctly *not* labelled Steam. `sprite_tokens.gd`
re-resolves the authored material slot at runtime (opacity>albedo>emissive `:29`,
SubUV-density special case `:156-176`) because the producer historically preferred
albedo. **Stale-header drift:** `parse_vfx.py:73` now has
`TEX_PREFERENCE = ("opacity","albedo","emissive","normal","orm")` (opacity-first),
but `sprite_tokens.gd:4-9`, `sprite_masks.gd:18-24` and `niagara_library.gd:203-205`
still describe the old albedo-first producer. The runtime re-resolver is now
mostly redundant (harmless belt-and-braces) — programmer: regenerate + verify,
then retire or re-justify (§f.11).

**Global negatives for (a):** no TilingCurl32 advection anywhere in scope
(`level_niagara.gdshader` full read: only pulse/shimmer `sin`); no CollisionQuery
consumer; `bSubImageBlend` recorded by producer (`parse_vfx.py:230`) but no shader
uniform consumes it (semantics STILL_UNVERIFIED from shards, §b); sprite
`Alignment`/`FacingMode` recorded (`parse_vfx.py:228-229`) but runtime always
face-camera billboards (`level_niagara.gdshader:53-64`) — VelocityAligned and
FaceCameraPosition authored modes silently flattened.

---

## (b) r2wave Niagara evidence (shards 057/058/059) vs runtime claims

INDEX anchor (verbatim, `docs/loop/cycle5/r2wave/INDEX.md:75-78`):
"166 B param-appenders via grow-callee `0x140fd5fa0` (×827+), 328 B shader-type
statics, fn-quintet `0x141118070/e50/79e0/7c90/7d40`, TLS token `0xfa4`
(`gs:[0x58]`), shared tail `0x146e75dac`" — families from shards 030/031/033/034/036/039.

### 166 B param-appenders via grow `0x140fd5fa0`

Verified template (`agent_035.md:65`, pd-verified at `0x142712fc0`/`0x142713070`/`0x142718d70`):
builds a 48-byte stack descriptor `{wideName, auxPtr, offset_dword, size_word=2|4,
count_dword=1, …, nextFnPtr}`, appends to a TArray-like at arg2 (`+0` data, `+8` count,
`+0xc` capacity; grow via `call 0x140fd5fa0` when `count+1 > cap`; 3×`movups` store at
`idx*0x30`), then tail-loads `rax` with the next appender (linked-list chaining);
terminal entries point at `0x140f815c0` (null-return stub). Census: 827 instances in
agent_034 slice (`agent_034.md:75`), 305 in agent_032 (`agent_032.md:29,86`).
**Niagara-slice instances:** `NDIDebugDrawLineMaxInstances` @`0x143fe4a40`
(`agent_057.md:33`, 166 B ×136 in slice `:52`); `IndirectArgsGenParameters` /
`FNiagaraDispatchIndirectArgsGenCS::FParameters` @`0x1441bf420` (type word `0xffff`,
fields 1/1) and `bSubImageBlend` @`0x1441c3050` (type word 3) (`agent_058.md:43-44`,
166 B ×221 densest run `0x1441bf…–0x1441c3…` `:51`); `Dimensions` @`0x1441e1180`
(words −1/0x10, 4; qwords 1/3) and `Depth`/`FNPROutlineAttrib` @`0x1442d8d40`
(type `0xffff`) (`agent_059.md:16,48,60`).
**What this proves:** shipped shader/Niagara parameters are *registered* as named,
typed, offset-sized descriptors appended in a fixed order — parameter identity is
(name, type-word, offset, size), and offset+size semantics match exactly what the
port's decoders read out of `SortedParameterOffsets`/`ParameterData`
(`niagara_params.gd:542-573`, `parse_niagara_overrides.py:133-159`,
`parse_vfx.py:106-155`). The port's byte-decode model is therefore evidence-backed.
**What it does not prove:** any runtime values, curve contents, spawn/update graph
semantics, or `bSubImageBlend` behaviour (type word 3 only; agent_035 explicitly:
"Descriptor layout is inferred from stack offsets vs. literals, **not proven field
semantics**" `agent_035.md:65`). Exec paths of the big DI bodies were not read
(`agent_057.md:65`).

### 328 B shader-type statics

One-shot byte-flag (test-2) initializers filling a global struct with
`{name ptr, fn-quintet, owner-class ptr, "BASE"}` + size immediate, finalized by
`call 0x142b3bb40` / `0x14111a510`: `FPostProcessBenchmarkVS1/VS0` @`0x1421c6070/6310`
(`agent_030.md:40-41,84-86`, 138 in slice); `FClearSplitQueueCS` @`0x1424e4830`
(`agent_033.md:22`); `FResolveArrayVS` (size `0xf0`) / `FResolveDepth4XPS` (`0xe8`)
(`agent_039.md:27-28`, 96 in slice `:57`); layout detail `agent_035.md:68`.
**Niagara relevance: none directly** — these are Engine global-shader registrations.
`agent_059.md:20` explicitly warns a 328 B function *inside* the Niagara slice
(`0x1441e5d00`) is a refcounted-TArray append, "not the 328 B shader-registration
family — size coincidence". **Supports only:** shipped GPU binding is
descriptor/static-driven (consistent with the port's material-instance param model
at registration level). **Does not support:** any particle behaviour, energy caps,
or curve semantics. Port code making no claim here is correct; any future claim
that "328 B statics" justify Niagara runtime behaviour would contradict the shards.

### fn-quintet `0x141118070/e50/79e0/7c90/7d40`

INDEX shorthand resolves in shards to full addresses
`0x141118070, 0x141117e50, 0x1411179e0, 0x141117c90, 0x141117d40`
(`agent_030.md:40`; `agent_035.md:68` "likely `FShaderParameterStruct` virtuals";
`agent_034.md:70` "Descriptor fn-pointer quintet stored by every byte-flag
initializer"). **Not** a Niagara graph-function quintet. **Not seen** in slice 057
(`agent_057.md:8,69`: "no CVar-registration cluster in this slice"). It proves
nothing about Niagara VM execution and must not be cited for runtime param
semantics; the port (correctly) never invokes it.

### Additional Niagara-shard facts the programmer will need

- DI registration template + bodies (`agent_057.md:25-31,53`): TLS token `0xfa4`,
  FName-from-string `0x141128720`, class getters Read `0x143fa6120` / Write
  `0x143fa6340`; bodies `Append` @`0x143fcba30`, `Write` @`0x143fcf330`, `Consume`
  @`0x143fcbeb0`, `GetNDCSpawnData` @`0x143fcc460`, `ScaleSpawnCount` @`0x143fcd5a0`,
  `SpawnDirect` @`0x143fce8f0` (DataChannelRead/Write DIs), SimCache writer
  @`0x143fdce60`. Engine-side spawn-data/Direct/Conditional semantics exist in the
  shipped binary; **no port consumer exists** (DataChannel absent from
  `SKIPPED_REF_STATUS` `niagara_params.gd:246-256` and from producers) → ABSENT,
  honestly enumerable.
- Spawn/update binder loop @`0x144260f40` (`agent_059.md:37`): binds
  `OverrideParameters`/`InstanceParameters` + `System Spawn`/`System Update` via
  in-slice binders `0x1442510b0/1180/1270/1350`, error tail `int3`. This is the
  shipped activation path the port's culler on/off + per-instance params mirror —
  **supports** the `VfxManager.set_niagara_system_active[_for_actor]` mechanism
  (`vfx_manager.gd:585-617`, `level_niagara_culler.gd:99-154`) and the
  `bAutoActivate` reading (also `TAT.hpp:9714`
  `SpawnSystemAtLocationInRealm(…, bool autoActivate, ENCPoolMethod PoolingMethod, …)`
  — pooling itself is **not** ported; note for lead).
- `UTATParticleSimulationNiagaraDataInterface` (`TAT.hpp:11359-11363`, size `0x58`,
  single `FNiagaraUserParameterBinding` field @0x38): shipped code has a custom
  particle-sim DI bound by user-parameter — terminology proof that at least one
  shipped system reads sim data through a user param; port equivalent = none
  (ArrayPosition/ArrayFloat3 override rows skipped, §d).

### Port claims contradicting / unsupported by shards (flag list)

1. **Global tint priority** `TINT_CHAIN` (`niagara_params.gd:257-260`): shipped
   order is per-system registration order; a single global 11-key priority is a
   port invention (internally consistent with loader `:10334-10345`, hence
   labelled-keep, but must not be described as authored order).
2. **Name-substring colour typing** `_is_colour_name` (`niagara_params.gd:610-612`,
   mirrored `parse_niagara_overrides.py:99-101`): shipped typing is by typedef
   word (Vector4f/LinearColor/Color are already distinct `TYPE_SIZES` rows
   `niagara_params.gd:25-41`). Heuristic can mislabel; the skipped payload row
   `ColorCurve.Color` (`NiagaraDataInterfaceColorCurve`) is the standing example.
3. **Energy caps 0.65** "mission glow" (`vfx_manager.gd:101,131,217,247,282,820-833`):
   prints admit "no UE orb authoring". Shards prove size immediates (`0xf0`/`0xe8`)
   on shader statics — nothing about emission budgets. Self-labelled invention;
   keep-labelled only where a consumer exists (§e.ii).
4. **Shader pulse/hdr defaults** (`level_niagara.gdshader:38-41,52,103`): no shard
   support; invented temporal behaviour on every placed system.
5. **Guessed billboard sizes** `BASE_SIZE_BY_CLASS` (`niagara_library.gd:24-33`,
   self-labelled STILL_UNVERIFIED): shards neither confirm nor refute (no authored
   billboard size is serialised — catalogue carries only placement scale). Keep-labelled.

---

## (c) Volumetrics fog volumes — authored vs port (port side READ-ONLY, outside vfx scope)

PLUGIN_AUDIT verdict (`docs/PLUGIN_AUDIT.md:642-646`): Volumetrics = DATA-ONLY,
"no modules… shipped fog-volume usage is handled as port fog volumes". Re-verified
against extracts: correct that there is no runtime module; **overstated** in that
only one of two shipped families is handled.

### Authored inventory (`extracted/json/`)

- **`Art/Environment/Weather/LocalVolumetricFog/`** — `BP_LocalFog_Volume.json`:
  Blueprint = `StaticMeshComponent` on engine **Cube** mesh, `OverrideMaterials` =
  `MI_LocalVolumetricFog_Outside_A`, class default `Material` =
  `MI_LocalVolumetricFog_Outside_Preset_A`, `RelativeLocation Z=50`, Mobility=Static,
  NoCollision, CastShadow=False. Parent `M_LocalVolumetricFog.json` (MaterialDomain/
  BlendMode only in dump — graph unread).
  Material-instance scalars (measured):
  - `MI_LocalVolumetricFog_Outside_A`: EdgeFalloff 0.5, Shape 0.624, Opacity 0.5,
    NearFadeDistance 8000, Global Multiplier 1.0, Noise Blend 1.0, Multiply 15.42,
    Power −0.136567, NoiseSize (−0.002, 0.002, 0.002), Speed 0.005, Color white (1,1,1).
  - `MI_LocalVolumetricFog_Outside_Preset_A`: EdgeFalloff 0.75, Shape 0.6,
    NearFadeDistance 0.0, Global Multiplier 0.05, Noise Blend 0.25, Multiply 1.0,
    Power −2.0, NoiseSize (−0.002,−0.001,−0.002), Speed 0.025, Color (0.5,0.5,0.5),
    Emissive Color (0.427083, 0.354167, 0.5).
  - `MI_LocalVolumetricFog_Outside_Preset_A_Roofs`: as Preset_A but EdgeFalloff 1.0, no Emissive row.
- **Placements:** `Maps/Guildhall/Guildhall_LocalVolumetric.json` contains **27**
  `BP_LocalFog_Volume_C` actors (some `bHidden=True`, e.g. `_11`, `_17`); the class
  also appears in `Guildhall_Geometry`, `Guildhall_LightingNoGameplay`,
  `Guildhall_PeripheryA`, `OldManor_Geo`, `MissionLobby_Geo3`,
  `BeautifulCorner_Startscreen_P` (grep: 9 files incl. the two BP definitions).
  Per-actor MI override resolution from the map dump: STILL_UNVERIFIED (components
  reference subobjects; census of overrides not extracted).
- **`ThirdParty/UltraVolumetrics/`** — `BP_Spline_UltraVolumetrics.json`: spline of
  `SM_FogSphere` meshes (`SourceMat` MI_Default), full param set (Opacity 1.0,
  Color white, Emissive black, Noise Size (1,1,0.8), Contrast 2.0, Multiply 2.0,
  Shape Edge Falloff 1.0, Distance Field − Height 25, Self Shadow 0.1, Panning
  (0.05,0.05,0.15), Far Fade 6000, Near Fade 600, Quality Trigger Distance 2000,
  Scale (10,10,10), Spacing 700) + `M_UltraVolumetrics.json`. Map placements of the
  BP itself: **not found** by type grep (STILL_UNVERIFIED); 15 `SM_FogSphere` mesh
  instances exist and are dropped by the loader (below).
- Sky clouds (`VolumetricCloud/MI_VolumetricCloud_*`, engine `m_SimpleVolumetricCloud`)
  and smoke `MI_SmokeVolumetric` (NS_SmokeBomb renderer, §a.1) are distinct families; weather/smoke-owned.

### Port handling (READ-ONLY cites) — classification

`level_loader.gd:6964-7032` (`_is_fog_volume_override`, `_build_fog_volumes`, doc
:6972-6981 honestly explains the old ×20 density bug):
- **Consumed 1:1:** `Global Multiplier` → `FogMaterial.density` (`:6996-6998`, clamped
  [0.05, 1.5]); `EdgeFalloff` → `edge_fade = 1−edge` (`:6999-7000`,`:7026`);
  `Color` → albedo (`:7001-7005`); bounds = authored transform scale → BOX
  `FogVolume.size` (`:7016-7021`); `ue_material` meta retained (`:7028`).
- **Invented gain:** `Emissive Color` → emission **×0.08** (`:7010`) — no authored
  basis for 0.08; flag for world lane.
- **Dropped (no Godot channel, uncounted):** Shape, Opacity, NearFadeDistance,
  Noise Blend, Multiply, Power, NoiseSize XYZ, Speed (all MI scalars except the two
  above); noise/panning animation entirely (Godot FogVolume is homogeneous);
  per-actor `bHidden` (whether hidden instances are filtered upstream:
  STILL_UNVERIFIED from this audit).
- **UltraVolumetrics/SM_FogSphere: ABSENT, honestly counted** — dropped by mesh-path
  name at `level_loader.gd:5224-5228` (`name_skipped`, comment cites 15 SM_FogSphere
  + 1 SM_SkySphere).
- Global height fog lives in `weather_profile.gd:98` (`FOG_DENSITY_SCALE=0.03`) and
  `:102` — self-labelled KF calibration, "TERMINAL STILL_UNVERIFIED" (`:16-22`).
  `tools/parse_weather.py:462` reads `LocalVolumetricFogDensity` from preset CDO;
  `:70-84` documents the 27-volume Guildhall evidence set.

**Verdict:** LocalVolumetricFog = **PARTIAL/APPROX** (bounds+colour+edge-faithful,
density mapped 1:1 with clamp, noise/shape/opacity absent, emissive gain invented);
UltraVolumetrics = **ABSENT (counted)**; neither is vfx-scope editable — route to world/weather lane.

---

## (d) Events / overrides producers vs shipped assets; WwiseNiagara hunt

### `tools/parse_niagara_events.py` → `niagara_events.json` (schema `tat2.niagara_events/1`)

Logic: join `systems.json` + BP-dump `bAutoActivate=false` scan
(`scan_blueprints` `:247-278`) + level placement counts against a **curated**
21-row table (`CURATED` `:63-232`); a row is emitted only with a verified dump cite
or counted in `dropped_uncited` (`build_rows` `:301-340`). Live payload: 21 rows,
9 bound / 12 unbound, 0 dropped. `--check` = `producer_cli.check_build` byte-compare
(`:406-409`). **Strengths:** fail-closed cites; no invented rows.
**Gaps / honest caveats:**
- "Events" are really **activation gates**: the bridge toggles chunk visibility
  (`niagara_event_bridge.gd:496-524`). Shipped Niagara event-handler assets:
  **zero found** — grep for `NiagaraEventHandler|ReceiveEvent|EventSource` export
  types and `*EventHandler*` filenames over all 122 NS/NE dumps = no hits. Shipped
  `NET_*` effect types (13 dumps) carry only `UpdateFrequency/CullReaction/
  SignificanceHandler/SystemScalabilitySettings` (e.g. `NET_Fireplace.json`) —
  significance/cull data the port ignores (see §f.5). `NPC_*` parameter collections
  (8+ dumps: `NPC_PlayerData`, `NPC_PlayerStealth`, `NPC_WeatherParameters`, `NPC_Wind`…)
  are excluded from `parse_vfx` by design (`parse_vfx.py:632-635`) and consumed
  nowhere in scope, despite shipped `SetGlobalNiagaraParameter*` setters existing
  (`TAT.hpp:6967-6972`) → **ABSENT**.
- `godot_signal`/`owner_class` are port-side curation (not authored) — correctly
  separated in rows; `authored_state` strings mix dump function names with port
  glosses (e.g. "TurnedOff (deactivate_from, is_on=false)" `parse_niagara_events.py:76`).
- `EVENT_GATED_SYSTEMS` (`niagara_params.gd:270-301`, 30 names) ⊃ bridge rows (21):
  9 gated systems have **no bridge row** and switch only via direct
  `request_niagara_system` calls: `ne_respawnritual`, `ns_disguisedcoopplayer`,
  `ns_featherfall`, `ns_knockoutgas`, `ns_lootattract_shine`, `ns_magicmarker_footstep`,
  `ns_pickpocket_spawn`, `ns_stamina_bomb`, `ns_throwpath`. Coverage gap, not fabrication.
- Consumer `niagara_event_bridge.gd`: fallback table duplicates CURATED 1:1
  (`:34-182`, generated-first at `:232-244` — drift risk if producer changes);
  `enable_on_true` non-bool arg defaults **ON** (`_bool_arg` `:488-491`, fail-open);
  `notify_owner_state` does substring matching on curated glosses (`:434`) —
  invented matching semantics, but counted-miss honest (`:440-444`). Unknown
  systems counted (`:498-504`), no-culler counted (`:508-514`). Good hygiene.

### `tools/parse_niagara_overrides.py` → `niagara_overrides.json` (schema `tat2.niagara_overrides/1`)

Logic: decode `SortedParameterOffsets`+`ParameterData` from BP dumps referenced by
level placements + 5 probe fixtures (`PROBE_FIXTURES` `:200-206`); unknown types
skipped **and tallied with reasons** (`SKIPPED_TYPE_REASONS` `:64-74`, payload
`skipped[]`). Live payload: 80 sources, **2 missing sources**
(`Menus/MainMenu/BeautifulCorner_Startscreen_P.json`, `OldManor/OldManor_Geo.json` —
note both are fog-relevant maps, §c), 58 components, 32 decoded, 5 skipped rows
(`ColorCurve.Color`/ColorCurve DI, `GameplaySimComp`/Object, `Positions`/ArrayPosition,
`SpawnPositions`+`Velocities`/ArrayFloat3). `--check` same byte-compare path (`:347-350`).
No fabricated default values anywhere in the producer (skip-or-null discipline,
mirrored in `parse_vfx.py:17-27` census note). **Gaps:**
- `UserParameterRedirects` is never emitted — renames lost (consumer matches by
  asset only).
- **`resolve()` first-params-wins bug-class:** `niagara_params.gd:530-534` returns the
  *first* matching component's params for every placement of that BP+asset; if two
  placed instances of one BP carry different overrides, all get the first one's
  values. Per-placement actor matching is the alignable fix (§f.9) — programmer
  must first confirm what identity the level record carries.
- Consumer status table `PARAM_STATUS` (`niagara_params.gd:60-242`, 49 keys:
  8 read-tint, 3 read-size, 1 read-note, 3 fixture, 34 ignored-*) does **not**
  enumerate authored params sampled in §a (`MaxColor/MinColor`, `MaxGravity/MinGravity`,
  `ScaleSpriteSize`, `ParticleScale`, `VelocityScale`, `PuddleHealth`, `FootStep_*`,
  `HasMajorLoot`, `Primary/SecondaryColor`, `X/Y_Bounds`, `AlphaMultiply`, `FadeLength`…).
  These decode (when present in BP overrides) but drop silently at the consumer —
  producer/consumer census mismatch. `TINT_CHAIN` (`:260`) additionally contains
  `BeamColor`, `Tint`, `Color` which have **no PARAM_STATUS row** (minor drift).
  `SpriteSize` read-size is self-labelled STILL_UNVERIFIED (`:86-89`).
- Dev-mode raw-extract path (`TAT2_NIAGARA_DEV`) fails closed for exports
  (`niagara_params.gd:317-346`, `:367-374` schema gate) — correct hygiene.

### WwiseNiagara usage hunt (READ-ONLY — audio team owns)

Method: recursive grep over sibling `extracted/json` for
`NiagaraDataInterfaceWwise|WwiseEvent|EventToPost` (case-insensitive), then
restricted to the 122 `NS_*.json`/`NE_*.json` dumps.
Result: **hits only in `Audio/Events/**`** (Wwise event assets themselves, e.g.
`EWwiseEventDestroyOptions::StopEventOnDestroy` in
`Audio/Events/Equipment/Firecracker/Play_Eqp_Firecracker_Whizby.json`).
**Zero** `UNiagaraDataInterfaceWwiseEvent` / `EventToPost` occurrences in any
Niagara system dump; zero such export types anywhere in the extract.
Verdict: **honestly zero-hit for shipped Niagara usage** — confirms
`docs/PLUGIN_AUDIT.md:677-684` OPEN-RE-GAP. Recommendation to lead: disposition
"no shipped usage found (122-system hunt, method above)"; do not port the bridge.
(Audio side untouched, per brief.)

---

## (e) CUT CANDIDATES (fabricated/unproven behaviour in vfx scope)

Line counts = function spans measured from `vfx_manager.gd` (next-func deltas).

### (i) Safe-to-delete — no consumer found in `game/src` + `build/` (grep-verified)

| Function | Lines | Evidence |
|---|---|---|
| `spawn_fairy_orb` `vfx_manager.gd:95-168` | 74 | 0 external refs. Invented sphere+OmniLight, 0.65 caps self-admitted (`:131,:154`) |
| `spawn_grapple_beam` `:169-215` | 47 | 0 external refs. Invented cylinder beam |
| `spawn_blue_wisp` `:809-911` | 107 | 0 external refs. Invented wisp+halo+motes; authored counterpart is `NS_Firefly_Target` (§a.15) |
| `spawn_foyer_security_beam` `:1181-1256` | 81 (+ helper `_add_beam_mesh` `:1262-1299`, 46, used only here) | Doc claims QA probe callers (`:1170-1178`) but grep over tree finds **none** — claim STILL_UNVERIFIED/stale. In-game carrier is `devices/security_beam.gd` (outside scope) |
| `spawn_arcane_ward` `:1330-1444` | 125 | QA_ONLY claim `:1321-1327`, no caller found. Authored `NS_WardZone_Shards` is an empty shell (§a.5) |
| `spawn_vine_lock` `:1455-1499` | 52 | Doc admits "no in-game carrier exists at all" (`:1447-1452`), no caller found |
| `spawn_crimson_alarm` `:1527-1625` | 103 | Only "refs" are comments in `alarm_eye.gd:786,789`; doc admits `tat_alarm.gdshader` has no game-side consumer (`:1516-1524`) |
| **Subtotal** | **~635 lines** (589 + 46 helper) | plus orphaned shaders `tat_ward.gdshader` (84 lines; check `ward_zone.gd` own usage first — it does not preload it) and `tat_alarm.gdshader` (26) become deletable with them; `tat_beam`/`tat_smoke` stay (consumers exist) |

Before deleting, programmer re-greps `build/qa/` probe scripts named in doc comments
(probe existence in this worktree: not verified — grep found no call sites).

### (ii) Labelled-keep — consumer outside scope breaks if cut (keep APPROX/Port-only label)

| Function(s) | Lines | External consumer(s) | Note |
|---|---|---|---|
| `spawn_smoke_cloud`+`spawn_smoke_plume`+`_smoke_material/_smoke_growth_curve/_smoke_alpha_ramp/_add_smoke_layer` (`:75-88`,`:1018-1167`) | ~165 | `mission_controller.gd:6962`, `smoke_projectile.gd:181` | Honestly labelled REFERENCE_MATCHED (`:1004-1010`); align §f.3 |
| `spawn_sap_burst` `:216-297` | 82 | `slithersap_projectile.gd:149-150` (via `call`) | Print admits `MI_SlimeBomb EmissiveStrength unrecovered` (`:247`) |
| `_get_candle_quad`+`spawn_candle_flame` `:298-361` | 64 | `level_loader.gd:5380` | Procedural fallback; loader de-dups vs authored (§a.12) |
| `spawn_lockpick_sparks` `:366-405` | 40 | `loot_container.gd:777`, `swinging_door.gd:1238` | Invented counts (14/0.35 s) |
| `spawn_blackjack_swing` `:410-457` | 48 | `thief_character.gd:6483` | Invented streak |
| `spawn_window_godray` `:462-524` | 63 | `mission_controller.gd:1979` | Shader admits eyeballed envelope (`:500-503`) |
| Footstep set (`_get_footstep_mask_tex` `:645-699`, `_make_footprint_material` `:716-728`, `spawn_footprint_decal` `:742-804`, `prewarm` `:706-707`) | ~170 | `thief_character.gd:3423`, `level_loader.gd:10662,10784` | Only Steam-anchored spawn; align lifetime/colour §f.1 |
| `set_prop_highlight`+`_get_prop_outline_material` `:916-1001` | 86 | `thief_character.gd:8273,8276` | Inverted-hull gold outline invented; shipped highlight belongs to OSE renderer lane (PLUGIN_AUDIT OSECore) — candidate to move lanes, not cut here |
| `spawn_muzzle_flash` `:1681-1719` | 39 | `security_turret.gd:1322-1323` | Real texture, invented quad/fade |
| `spawn_lightning_beam` `:1743-1805` | 63 | `guard_ai.gd:2330-2331` | Real material resolve + honest fallback meta |
| `spawn_electric_arc`+`_add_arc_segment` `:1815-1900` | 86 | `guard_ai.gd:1074-1079` | Zigzag geometry fabricated vs authored sprite beam (§a.13) |
| `spawn_electric_impact` `:1906-1955` | 50 | `turret_projectile.gd:339-340` | Invented flash+sparks |
| Culler facade + registry (`:533-631`, `record/request/last` `:1646-1678`) | ~130 | devices: `junction.gd:82`, `noise_alarm.gd:156`, `power_source.gd:267`, `ward_zone.gd:455,477,544`, `clue_item.gd:49`, `escape_gate.gd:250,298,318`, `loot_container.gd:509`, `loot_item.gd:89`, `pickpocket_fairy.gd:363`, `alarm_eye.gd:696-697`, `goo_pipe.gd:318` (21 `request_niagara_system` refs total) | Mechanism evidence-backed (§b binder loop); keep |

### (iii) Alignable-to-data — see §f (not cut, fix to sampled authored values)

Empty-shell flag propagation, LootAura/RespawnRitual param enumeration, Footstep
lifetime/colour, `resolve()` per-instance matching, NET significance distances,
producer-regen + stale-header cleanup, `ColorAdd` HDR handling.

Also in `vfx/*.gd` (no cuts proposed, all keep-labelled or alignable):
`FALLBACK_TINTS` invented colours (`niagara_library.gd:75-82`) — counted at
`level_loader.gd:10017-10018`, never silent; `BASE_SIZE_BY_CLASS` guessed sizes
(`niagara_library.gd:29-33`) — self-labelled STILL_UNVERIFIED; culler tuning
60 m/10 m/0.5 s (`level_niagara_culler.gd:21-23`) — invented, alignable to NET
distances (§f.5); bridge `FALLBACK_TABLE` duplication (`niagara_event_bridge.gd:34-182`)
— generated-first mitigates.

---

## (f) ALIGN TARGETS (authored field → runtime variable/uniform, 1:1)

| # | Authored field (source) | Runtime target (current) | Change |
|---|---|---|---|
| 1 | `User.FootStep_Lifetime`, `User.Fade Duration` (`NS_MagicMarker_Footstep.json` exposed ×8) | `vfx_manager.gd:802` fade 6.0 s, `:803` free 6.1 s | Drive tween+timer from decoded override params (loader already decodes BPs via `NiagaraParams`); `User.FootStep_Color` → `_make_footprint_material` albedo (`:722`, currently invented (0.68,0.74,0.80,0.55)). `HasMajorLoot`/`ColorMultiplier`: no channel — enumerate as dropped in PARAM_STATUS instead of silent |
| 2 | `User.MaxColor/MinColor`, `MaxGravity/MinGravity`, `ScaleSpriteSize` (`NS_LootAura.json`) | `niagara_params.gd:260` TINT_CHAIN, `PARAM_STATUS:60-242` | Add Max/MinColor as tint-chain endpoints (or explicit ignored-seed rows); Max/MinGravity → `ignored-motion` rows; ScaleSpriteSize → `read-size` (mirror SpriteScaleMultiply `:82-85`) |
| 3 | `User.ParticleScale/VelocityScale` (`NS_SmokeBomb`, `NS_KnockoutGas`); `MI_SmokeVolumetric` material params | `spawn_smoke_plume` layer args `vfx_manager.gd:1061-1070`; `tat_smoke.gdshader` uniforms via `_smoke_material:1089-1095` (smoke_tint/density/glow invented 0.06/0.60…) | Either wire ParticleScale→layer scale_mul and VelocityScale→velocity band, or add `ignored-emitter` PARAM_STATUS rows for both names so the drop is enumerated. Smoke tint from `MI_SmokeVolumetric` instance vectors if present in materials.json |
| 4 | `NS_WardZone_Shards` = empty shell (`empty_shell=true`, `parse_vfx.py:508`) | `ward_zone.gd:455` request (visual no-op); `spawn_arcane_ward` invented | Carry `empty_shell` through `niagara_library.gd:286-301` record; loader skips rendering shells (fixes §a.16 for all 4 shells); ward visual stays device-owned — document, don't fake via arcane_ward |
| 5 | `NET_*` `NiagaraSignificanceHandlerDistance` exports (e.g. `Art/Effects/Fireplace/NET_Fireplace.json`) | `level_niagara_culler.gd:21` global `CULL_DISTANCE_M=60.0` | Producer ingests NET_* (currently excluded `parse_vfx.py:632-635`); culler takes per-system distance with 60 m as documented default |
| 6 | `NPC_*` collections + `SetGlobalNiagaraParameter*` (`TAT.hpp:6967-6972`) | — (absent) | **Do not invent in vfx scope.** Record ABSENT; weather lane owns NPC_Weather* if it ever ports global params |
| 7 | Per-system param registration order (shards §b) | Global `TINT_CHAIN` priority `niagara_params.gd:260` | Keep mechanism, fix the claim: comment must say port priority, order STILL_UNVERIFIED (compiled graphs unread). Optionally prefer the system's own exposed-default colour first |
| 8 | Typedef-typed params (Vector4f vs LinearColor, `TYPE_SIZES` `:25-41`) | `_is_colour_name` substring heuristic `niagara_params.gd:610-612` (+ producer twin) | Prefer typedef-driven Color decode; keep name heuristic only as fallback with enumerated exceptions |
| 9 | Per-instance overrides (multiple comps/BP+asset) | `resolve()` first-params-wins `niagara_params.gd:531-534` | Match comp by placement actor identity when the level record carries one (verify record schema in parse_tables first); else keep first-wins but count multi-comp collisions in stats |
| 10 | `ColorAdd={40000,40000,40000}` (`NS_KnockoutGas` LightRenderer; producer `parse_vfx.py:259`) | `RENDERER_FALLBACK` light (`niagara_library.gd:58-61`) drops magnitude | Map HDR→`light_energy` via one documented clamp curve, or keep drop but surface mean ColorAdd in probe census. Authored `None` (NE_Lightning_Projectile) must stay null→fallback-labelled (pattern exists `vfx_manager.gd:1776`) |
| 11 | Producer now opacity-first (`parse_vfx.py:73`) | Runtime re-resolver `sprite_tokens.gd` + stale headers (`sprite_tokens.gd:4-9`, `sprite_masks.gd:18-24`, `niagara_library.gd:203-205`) | Regenerate `systems.json` (normalize), byte-compare via `--check`, then retire runtime re-resolve or re-justify it; fix the three stale headers either way |
| 12 | `empty_shell` flag (`parse_vfx.py:435,508`) | Dropped in `niagara_library.gd:286-301` | Carry flag; loader renders nothing for shells (§a.16) |
| 13 | *(world lane, for lead)* MI fog `Opacity` 0.5 / `Shape` / noise scalars; Emissive ×0.08 invented | `level_loader.gd:6998-7026` | Map Opacity→density multiplier or document drop; justify or remove the 0.08 emissive gain (`:7010`) |

---

## Summary counts for the lead

- Fidelity: of 16 sampled systems — **data-faithful/PARTIAL 5** (Footstep, FirePlace,
  GooSplash-mesh, NE_Lightning-material, + level mechanism itself), **APPROX_SHADER 9**,
  **ABSENT/FABRICATED 2** (WardZone_Shards shell + 3 sibling shells render invented blobs).
  Nothing in scope simulates emitters, curl (211 TilingCurl32 instances), collision
  (172 queries), curve LUTs (4,992 total instances), ribbons as trails, or timelines.
- Cut-ready: **~635 lines** in `vfx_manager.gd` (§e.i) + up to 110 shader lines,
  all zero-consumer (re-verify `build/qa/` before deleting).
- Labelled-keep with live consumers: ~860 lines of dynamic spawns (§e.ii) — every one
  already self-labels Port-only/APPROX; the reap here is alignment (§f), not deletion.
- Producers are the strongest part of scope: fail-closed, census-counted, no invented
  values. Gaps are consumer-side enumeration (§d) and the `resolve()` first-wins issue.
- WwiseNiagara: zero-hit (122-system hunt) — recommend disposition, no port work.
- Still unverified (honest): compiled-graph semantics of all 122 systems; `bSubImageBlend`
  meaning; DataChannel DI exec semantics (shard bodies unread past registration);
  per-actor fog MI overrides + `bHidden` filtering; `build/qa/` probe callers for the
  four QA_ONLY builders; UltraVolumetrics BP map placements.
