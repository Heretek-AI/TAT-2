# Closure 04+05 — Depth-1 lead (STILL_UNVERIFIED + PARTIAL legs)

- **Mode:** STRICT read-only except this sole write. No make/Godot/CI/Ghidra-full run.
- **Scope:** `docs/re_validation/04_world_lighting.md` STILL_UNVERIFIED 04-14/04-28/
  04-50/04-61 + PARTIAL 04-9/04-29/04-37/04-58; `docs/re_validation/05_player_gadgets.md`
  STILL_UNVERIFIED 05-14/05-18/05-33 + PARTIAL 05-15.
- **Leaves:** 2 Depth-2 leaves dispatched (A: 04 legs, B: 05 legs) but lagged past the
  Depth-0 deadline; lead self-completed every leg below via live grep/read this turn.
  Leaf B returned AFTER first write (incorporated as `## Leaf-B addendum` below);
  Leaf A returned after that (incorporated as `## Leaf-A addendum` below, superseding
  lead 04-14/04-61/PARTIAL splits where they conflict — notably 04-37[b] below).
  04-50 legacy binary inspection re-run firsthand by lead (`/tmp/...` paths below are
  the RE workspace).
- Format: `XX-<num>[leg]` — `path:start-end` | VERDICT | Godot 1 line | UE/proof | Action.

## 04-50 M_Sky (`M_Sky.uasset`/`M_Sky.uexp`, two dump routes)

- `04-50[defaults]` — `extracted/json/Art/Environment/Weather/Skybox/Material/M_Sky.json`
  (8628B) `CachedExpressionData` | **VERIFIED_EXACT** | Parameter defaults recoverable
  and paired index-order (Scalar infos vs `ScalarValues`; Vector infos vs `VectorValues`):
  Scalars `NoisePower2=4.0, NoisePower1=1.0, Cloud speed=0.1, Sun Radius=0.0003,
  Horizon Falloff=3.0, Sun brightness=50.0, Sun height=1.0, Cloud opacity=1.0,
  Stars brightness=0.1`; Vectors `Overall Color=(1,1,1,1), Light direction=(-2,0,-1,1),
  Cloud color=(0.71685,0.782221,0.885,0), Sun color=(1,0.8,0.4,1),
  Zenith Color=(0.085177,0.153746,0.35,1), Horizon color=(0.940601,1,1,1),
  Stars Color=(0,0,0,1)`; Textures `Cloud Texture`/`Cloud Mask`=`/Engine/EngineSky/T_Sky_Clouds_M`,
  `Cloud horizon`=`T_Sky_Blue` | `MaterialExpression`=0 hits, `CachedExpressionData`=1 in the
  8628B JSON (byte-identical in `/tmp/tat2_re_tools/extracted/cue4b/*M_Sky*.json`) | Cite
  defaults as VERIFIED_EXACT; they settle none of the graph-semantics questions below.
- `04-50[graph]` — `/tmp/tat2_re_tools/extracted/msky_legacy/TAT/Content/Art/Environment/Weather/Skybox/Material/M_Sky.uasset`
  (1473B) + `.uexp` (8074B), via `retoc to-legacy -f M_Sky --version UE5_5` (Depth-0, this
  round; lead re-inspected) | **TERMINAL STILL_UNVERIFIED** | Expression graph absent on
  BOTH routes: Route 1 TatDump/CUE4Parse JSON exports=1 `UMaterial` with Properties +
  `CachedExpressionData` only (`MaterialExpression` 0; Depth-0 retry `mounted 22005
  files / OK exports=1 jsonBytes=8628`, byte-identical shape; lead's own narrow retry this
  turn failed only on a wrong usmap path argument — `FileNotFoundException` for a
  placeholder path, not an asset result). Route 2 legacy binary: `MaterialExpression`=0
  hits in both files; `ShaderMap`=2 hits in `.uexp` only, substring offsets 917/955 =
  the type-name strings `FMaterialShaderMapContent` (string @908) /
  `FMeshMaterialShaderMap` (string @942) inside a serialized struct header (followed by
  `FHashedName`, `TBasePassCSFNoLightMapPolicy`, `FShaderUniformBufferParameterInfo`,
  `PCD3D_SM6`, …) — no shader bytecode payload: `DXBC`/`SPIR`/`FShaderCode`/`ShaderCode`
  all 0 hits in the 8074B file. Param names present as name-table refs only (`Horizon
  Falloff`, `Overall Color`, `Horizon/Zenith color`, `NoisePower1/2`, `Sun height/
  radius/brightness`, `Stars brightness`, `Light direction`, `SelectionColor` …), values
  NOT inline. Cooked `UMaterial` Expressions/ShaderMaps are stripped at cook time, so
  neither CUE4Parse JSON nor retoc-legacy `.uasset/.uexp` can recover the graph; lead
  narrow CUE4Parse-against-legacy attempt is therefore moot (same stripped payload) and
  was not forced | Graph semantics (`HorizonFalloff` pow-vs-colour, Overall/Horizon/Zenith
  multiplies inside the material) remain undecidable; Godot pow fallback (`tat_sky:165`)
  has no UE graph proof either way. **TERMINAL — do not re-run extractors for this asset;
  record in FIDELITY_GAPS with both routes' evidence.**

## 04-14 fog density scale 0.03 — derivation attempt

- `04-14[derive]` — `game/src/core/weather_profile.gd:16-27,90,605,1060`;
  `tools/ue4ss/output/CXXHeaderDump/Engine.hpp:14622-14623` | **REFUTED as derivation;
  TERMINAL-STILL_UNVERIFIED as geometry** | `FOG_DENSITY_SCALE := 0.03` (`:90`, header
  admits "NOT the plain 0.01") is capture calibration, and no arithmetic in header+dump+
  presets derives it: `Engine.hpp` proves only unitless `float FogDensity // 0x0230` /
  `FogHeightFalloff // 0x0234` (no unit, formula, or default anywhere in 14622–14682);
  extracted preset census (16 files, live grep) distinct first-layer values are
  0.01/0.02/0.05/0.06/0.1/0.12/0.15/0.16/0.25/0.3/0.4/0.75/3.0 — factor 0.03 appears
  nowhere. The header's own transmittance table is the only "derivation" and it is
  circular: gloomy 0.16×0.03=0.0048/m gives 9%@20m/13%@30m/25%@60m/44%@120m
  (lead-recomputed `1-exp(-0.16*0.03*d)` = 0.092/0.134/0.250/0.438 ✓ matches header),
  i.e. 0.03 was *chosen* to put the 20–120 m band "where the reference reads it", while
  plain 0.01 gives 3%@20m/5%@30m/9%@60m/18%@120m. Scale is also reused across unit
  spaces: `fog_height_density` uses the same 0.03 (`:605`) with no derived mapping |
  **Action:** keep 0.03 only as labelled KF calibration with the transmittance table
  attached; geometric claim stays TERMINAL pending `ExponentialHeightFog.cpp`/shader
  source (authoritative density→transmittance formula). Never cite header for 0.03-over-0.01.

## 04-28 emissive caps + BLOOM scale pair

- `04-28[caps-exist]` — `game/src/core/level_loader.gd:440-447,1499-1508`;
  `game/src/core/weather_profile.gd:182,1310` | **VERIFIED_EXACT (code fact)** | Caps are
  present and self-labelled range-tuning: `GLASS_EMISSION_CAP 3.0`, `GUARD_LANTERN 1.6`,
  `LARGE_LAMP 2.5`, `EMISSIVE_ENERGY_CEIL 4.0` with "never pure white above 4" comment;
  non-Den `GLOW_HDR_THRESHOLD_NON_DEN := 1.6` (`weather_profile.gd:182`, applied `:1310`)
  sits exactly at lantern cap and below glass 3.0, so capped glass still seeds bloom.
- `04-28[ue-ceiling]` — extracted JSON census (prior lane) + this-turn code read |
  **TERMINAL STILL_UNVERIFIED** | No UE emissive-energy ceiling exists in extracted data
  (values are port inventions by the code's own admission at `:440-443`); ×0.02 glow scale
  (`BLOOM_TO_GLOW`, `weather_profile.gd:166`) likewise has no in-repo UE header. No dump
  can settle a scale+cap pair chosen against captures | **Action:** measure scale+cap
  pair once against KF036/KF057 practicals in a GPU session; until then both stay named
  `PORT_DECISION` tuning, jointly pinned. TERMINAL for dump-based closure.

## 04-61 RectLight quad facing

- `04-61[code-fact]` — `game/src/core/level_loader.gd:8731-8756` (quad build) vs
  `:10274-10276` (spot/directional compensation) | **VERIFIED_EXACT (divergence)** | Quad
  uses `Transform3D(rtr.basis.orthonormalized(), rtr.origin)` with NO +X→−Z compensation,
  while spots/directionals get `rotate_object_local(Vector3.UP, -PI*0.5)` ("UE5
  spotlights/directionals aim along +X; Godot aims along −Z"); height 0.0 clamped to
  0.1 m via `clampf(..., 0.1, 30.0)` on both width and height.
- `04-61[header]` — `tools/ue4ss/output/CXXHeaderDump/Engine.hpp:22517-22531`
  (`URectLightComponent`) | **REFUTED as settling source** | Header lists only
  `SourceWidth @0x03B0, SourceHeight @0x03B4, BarnDoorAngle @0x03B8, BarnDoorLength
  @0x03BC, LightFunctionConeAngle @0x03C0, SourceTexture @0x03C8` + setters — no facing/
  emission-axis field or comment. Extracted records confirm sizes only:
  `BP_SignKelvin.json` RectLightComponent `SourceWidth=900.0, SourceHeight=10.188993,
  BarnDoorLength=45.50148, IntensityUnits=Lumens, Intensity=5.0`; generated
  `RectLight_5` 220.352×0.0 (04-62 census: 31 records, 3 active).
- `04-61[axis]` | **TERMINAL STILL_UNVERIFIED** | UE RectLight emission axis lives in
  renderer/shader code, not in the CXX header dump or any extracted record; whether the
  port quad (raw basis, `CULL_DISABLED` so both faces draw — facing wrongness is then a
  lighting-direction, not visibility, defect) matches UE emission cannot be settled from
  dumps | **Action:** GPU capture (#284) comparing authored RectLight vs port quad
  direction on a SignKelvin/RectLight_5 instance; count zero-height clamps in ctx.
  TERMINAL for dump-based closure.

## PARTIAL splits — 04

- `04-9[fallback]` — `game/src/core/weather_visuals.gd:176-177,239-257` | **INVENTED_IN_PORT
  (confirmed live)** | `FALLBACK_HORIZON (0.02,0.03,0.06)` / `FALLBACK_ZENITH
  (0.005,0.008,0.02)` reached via documented fallback chains (`horizon_color_of`/
  `zenith_color_of`, incl. invented ×0.55/×0.6 cross-fades) | Fail closed on shipped
  presets (no invented fallbacks).
- `04-9[overall]` — `weather_visuals.gd:218-222` (`_authored_sky_color`) vs BP 04-49 |
  **MISMATCH_CONFIRMED** | Godot multiplies by `overall_color` whenever present; BP curve
  branch never sets `Overall` (MID keeps MI `(1,1,1,1)`), flat branch sets it from
  instance vars — and `M_Sky` graph-side use is TERMINAL (04-50) | Make Overall follow
  flat-vs-curve branch; do not multiply unconditionally.
- `04-9[cloud-stack]` — `weather_visuals.gd:142,466-486` | **INVENTED_IN_PORT (confirmed)**
  | `CLOUD_OPACITY_TO_HAZE 0.18`, `CLOUD_HAZE_MAX`, coverage 0.42 base / 0.68 overcast /
  0.78 stormy, opacity scale `cloud_op/3.3` clamped [0.3,1.2] then [0.12,0.90] — all
  procedural, honestly labelled APPROXIMATE in-code | Keep label tied to KF057/058 patch.
- `04-9[volcloud-off]` — `weather_visuals.gd:495-497` | **VERIFIED_EXACT** |
  `VolumetricCloudVisibility=false` now zeroes haze+coverage
  (`if not sky_clouds_visible(preset): haze=0; cloud_cov=0`) — prior sub-claim stands fixed.
- `04-29[mobile-twice]` — `game/src/core/mobile_profile.gd:260-271`;
  `game/src/missions/mission_controller.gd:431` + WP-internal call | **VERIFIED_EXACT** |
  Limiter `minf` caps 0.45/0.12 with desktop early-out, runs twice per mission boot
  (inside WP apply + explicit call), idempotent only via `minf` | Drop one call.
- `04-29[level-pp-latent]` — `mission_controller.gd:1628-1655`;
  `levels/Menus/MainMenu/BeautifulCorner_Startscreen_Lighting.tatlevel.json` |
  **VERIFIED_EXACT (latent)** | Level-PP glow writer exists and now shares
  `BLOOM_TO_GLOW` (`:1641`, clamp Den 0.32 / else 0.8), but `BloomIntensity` occurs in
  exactly 1 generated level file (menu) — no shipped mission level reaches it.
- `04-29[threshold-unread]` — menu level JSON `BloomThreshold=0.05` | **MISMATCH_CONFIRMED**
  | Authored threshold read by no Godot writer (no `BloomThreshold` reader in
  `mobile_profile.gd`/`mission_controller.gd` this turn); no `Saturation` key in that
  JSON (ColorContrast/Gamma/GainShadows instead) | Consume or explicitly drop-count it.
- `04-37[ratchet-gap]` — `tools/gate_ratchet.json` (whole file) | **VERIFIED_EXACT** |
  `grep -c probe_render_t07 gate_ratchet.json` = 0 (only `probe_auto_exposure` is
  lighting-adjacent) — probe pins unenforced by ratchet | Register probe evidence+floor.
- `04-37[probe-pins]` — `game/tests/probe_render_t07.gd:787-815` | **VERIFIED_EXACT** |
  Pins match HEAD: `haze_amount==0.0`, `sky_gradient_enabled==1.0`,
  `horizon_falloff≈0.848437`, `sky_radiance_scale==1.0`, Den `cloud_coverage==0.0`.
- `04-37[uniform-weakness]` | **MISMATCH_CONFIRMED** | Uniform pins pass while falloff is
  unused in the enabled branch (04-1) — pinning the uniform proves upload, not pixels |
  Replace with shader-output pins (up=0.5/0.85 per preset).
- `04-58[scale]` — `weather_profile.gd:166,907-911`; `mission_controller.gd:1638-1644` |
  **VERIFIED_EXACT** | Single `BLOOM_TO_GLOW := 0.02`, shared by both appliers (clamps
  0..0.8 WP / Den 0.32 level-PP); divergent 0.08 genuinely gone (in-code W2 comments at
  both sites).
- `04-58[two-owners]` — `weather_profile.gd:1307-1321` vs `mission_controller.gd:1623-1655`
  vs Den env (04-26/04-33) | **MISMATCH_CONFIRMED (residual)** | WP-Den (×0.6, caps) and
  level-PP-Den definitions remain dead/shadowed on shipped Den boots; final glow is
  call-order-dependent | Collapse to one glow applier or pin order with value asserts.
- `04-58[den-fog-energy]` — `weather_profile.gd:169-173,1073-1087` | **INVENTED_IN_PORT
  (confirmed, bounded)** | Den targets `0.06/fog_lum` (low-density) / `0.025/fog_lum`,
  caps `FOG_ENERGY_COMP_MAX 8.0` / `DEN_FOG_ENERGY_COMP_MAX 2.0`, invented
  `fog_aerial_perspective 0.65/0.25`, Den-only via substring gate | Acceptable only as
  pinned `PORT_DECISION` with Den capture reference + suite pins on 0.06/0.025.

## 05-14 GE duration policy (EffectSet/BP graph JSONs)

- `05-14[parents]` — `GE_Nisha_StatMods.json[0]`, `GE_Cotter_StatMods.json[0]`,
  `GE_PlayerStartingStats.json` class exports: `SuperStruct = Class'GameplayEffect'
  (/Script/GameplayAbilities)` for all three | **VERIFIED_EXACT** | No BP parent defines
  a policy — all three inherit natively from `UGameplayEffect`, whose
  `DurationPolicy // 0x0030` + `DurationMagnitude // 0x0038` live in
  `tools/ue4ss/output/CXXHeaderDump/GameplayAbilities.hpp:2276-2277` (enum
  `Instant=0/Infinite=1/HasDuration=2`,
  `GameplayAbilities_enums.hpp:169-173`). CDO `Properties`: Nisha =
  `[DurationMagnitude{ScalableFloat 30.0}, Modifiers]`, Cotter = `[Modifiers]` only,
  StartingStats = `[Modifiers, ConditionalGameplayEffects, GEComponents]` — **no
  `DurationPolicy` serialized in any of the three**.
- `05-14[effectsets]` — `EffectSet_PlayerCharacterA.json` (=Cotter),
  `EffectSet_PlayerCharacterB.json` (=Nisha), `EffectSet_StartingStats_Player.json`
  (`Gameplay/Abilities/Effects/`, the only 6 files tree-wide referencing these GEs) |
  **VERIFIED_EXACT (no override found)** | Entries are plain (`UseCustomStackCount:false`,
  `StackCount 0.0`, `UseRequirements:false` on A/B; StartingStats gated on
  `MatchSetting.Difficulty` requirement) — no duration override visible in serialized
  EffectSet entries; application semantics live in native `OSEGameplayEffectSet` code,
  not in dumps.
- `05-14[census]` — lead census this turn over `Gameplay/Abilities/Effects/**/*.json` +
  `Abilities/*.json` (98 files): 65 with neither `DurationPolicy` nor `DurationMagnitude`
  serialized; magnitude-only set includes Nisha plus e.g. `GE_Takedown_DealLethalDamage`,
  `GE_DamageOverTime_Burn/Poison{Heavy,Light}` | **VERIFIED_EXACT** | Serialized absence
  is the norm (non-default props only), so absence ≠ a readable policy in either
  direction — exactly why StartingStats (must persist for the session via
  `InitialEffectSets`) and Nisha (30.0 magnitude, no policy) cannot be classified from
  JSON: `Instant`-default reading would make both dead, which the shipped game refutes.
- `05-14[verdict]` — `game/src/player/thief_character.gd:788-806` | **TERMINAL
  STILL_UNVERIFIED** | 30 s Spider expiry vs permanent is undecidable from EffectSet/BP
  JSONs + native-parent headers | **Action:** read raw CDO `DurationPolicy` byte via
  CUE4Parse export including default-valued props (or native OSE EffectSet application
  source); until then do NOT invent 30 s expiry — permanence, if chosen, = explicit
  `PORT_DECISION`.

## 05-18 slide — exhaustive CharacterMovement/ABP search

- `05-18[exists]` — `extracted/json/Art/Animation/Base/ABP/ABP_Slide.json:140`
  `SlideFovBoost: 5.0`; `BS_Slide_{In,Loop,Out}.json`; `AN_Slide_{F,D_045}_{In,Loop,Out}.json`;
  `BP_Player_Base.json:279,283` `AnimationEvent_OnSlideStart/End`;
  `Audio/Events/Character/{Play,Stop}_Character_Movement_Slide.json`;
  `DA_CameraBob_Config.json:11` tag `Status.Sliding` | **VERIFIED_EXACT** | A slide
  animation/FOV/audio/tag system is authored — "no slide anything" is **REFUTED**.
- `05-18[settings]` | **TERMINAL STILL_UNVERIFIED** | No serialized sliding *settings*
  anywhere searched: `grep SlidingEnabled|FOSESlidingSettings extracted/json/**` = 0;
  `BP_Player_Base.json` CharMoveComp `Properties` (10607+) contains no `SlidingEnabled`
  (this turn: only `OnSlideStart/End` function refs hit `Slide` in BP_Player_Base);
  `TAT.hpp` grep `Slide` returns no character-sliding component fields (only hit in
  `Engine.hpp:22428` is `UProjectileMovementComponent::bIsSliding // 0x0119` —
  projectile, irrelevant); `UCharacterMovementComponent` dump (`Engine.hpp:13110+`)
  lists gravity/step/speed/friction fields, no slide fields | **Action:** extract
  native `TATCharacterMovement` sliding settings (ctor/BP-graph/native source) before
  any slide claim; mark slide locomotion UNVERIFIED/not-implemented in Godot; invent
  nothing (no speed/friction/duration numbers exist in dumps).

## 05-33 MaxStepHeight — tree-wide grep

- `05-33[hits]` — tree-wide `grep -rn MaxStepHeight extracted/ tools/ue4ss/output/
  CXXHeaderDump/ game/` (lead-run, this turn) | **VERIFIED_EXACT census** | Serialized
  CharMoveComp values: exactly ONE — `extracted/json/Character/NPCs/BP_NPC_Base.json:3850`
  `"MaxStepHeight": 60.0` (NPC, not player; confirms prior W2 sole-hit claim). All other
  hits are non-values: `extracted/raw/TAT/Config/DefaultEngine.ini:556-559`
  `AgentMaxStepHeight=45.0` ×4 (navmesh resolution params, not CharMoveComp);
  `Engine.hpp:13118` `float MaxStepHeight // 0x0194` (layout offset only, in
  `UCharacterMovementComponent`); `AnimationWarpingRuntime.hpp:75` (different struct,
  0x02A8); `NavigationSystem.hpp:61,258` `AgentMaxStepHeight` fields; Godot comments
  (`thief_character.gd:88,2407,2987+`).
- `05-33[player]` — `BP_Player_Base.json` (365,818 chars), `BP_Player_Thief_Spider.json`,
  `BP_Player_Thief_Chameleon.json`, `BP_TATPlayerCharacter`-family player JSONs |
  **REFUTED as sourced claim; TERMINAL for native default** | `MaxStepHeight` count = 0
  in every player BP JSON — the 45 cm in `STEP_UP_MAX_M := 0.45`
  (`thief_character.gd:88-91`, comment "authored 45 cm (the engine default)") coincides
  with the *navmesh* 45.0, a category error; the actual engine/native ctor default for
  player `UCharacterMovementComponent` is in no dump | **Action:** relabel 0.45 as
  engine-default claim/`PORT_DECISION` (navmesh ≠ movement) or extract native ctor
  default; never cite DefaultEngine.ini as CharMoveComp proof.

## PARTIAL split — 05-15

- `05-15[defaults]` — `DA_CharactersMetadata.json` `Characters[Character1=Chameleon]
  DefaultLoadout=[Glamour, SmokeBomb]`, `[Character0=Spider] DefaultLoadout=[Zipwire,
  SmokeBomb]` vs `thief_character.gd:792-797` | **VERIFIED_EXACT** | Primary+smoke
  defaults match authored truth (Chameleon `disguise`/Spider `zipwire` + `smoke_bomb`).
- `05-15[secondary-b]` — DA `DefaultLoadout` length 2 (second Secondary seat **empty**)
  vs `thief_character.gd:797` `_loadout_secondary_b = "slithersap"` | **INVENTED_IN_PORT**
  | Forced `slithersap` secondary-B has no DA basis | Seat defaults from DA `DefaultLoadout`
  (empty secondary allowed).
- `05-15[availability]` — `thief_character.gd:1902-1907` `is_tool_available` | **MISMATCH_CONFIRMED**
  | Checks only global `LOADOUT_PRIMARY_TOOLS`/`LOADOUT_SECONDARY_TOOLS` sets (live read
  this turn) — Spider can equip `disguise`, Chameleon `zipwire`; DA `AvailableLoadout`
  per character never consulted (refines 05-43) | Enforce DA `AvailableLoadout` per `thief_id`.
- `05-15[movement-seat]` — DA `AbilityLoadoutConfig.AvailableLoadout=[]`,
  `DefaultLoadout=[]` (both characters), `LoadoutSlotBlocks=[MovementAbility×1]` |
  **VERIFIED_EXACT** | MovementAbility seat ships authored-but-empty; `"moth"` absent
  from DA (exactly 2 characters) | Record seat as authored-but-empty; delete slot-5 path (05-44).

## Counts

- Tickets closed this file: **7 STILL_UNVERIFIED** (04-14, 04-28, 04-50, 04-61, 05-14,
  05-18, 05-33) + **5 PARTIAL** (04-9, 04-29, 04-37, 04-58, 05-15) = **12 tickets**.
- Legs filed: **33 rows** — 04-50:2, 04-14:1, 04-28:2, 04-61:3, 04-9:4, 04-29:3,
  04-37:3, 04-58:3, 05-14:4, 05-18:2, 05-33:2, 05-15:4 (2+1+2+3+4+3+3+3+4+2+2+4=33).
  By primary leg verdict (33 rows, machine-recounted against the rows above):
  VERIFIED_EXACT ×16, TERMINAL-STILL_UNVERIFIED ×7 (04-50-graph, 04-14, 04-28-ceiling,
  04-61-axis, 05-14, 05-18-settings, 05-33-native-default), MISMATCH_CONFIRMED ×5,
  INVENTED_IN_PORT ×4, REFUTED ×1 (04-61-header-as-source). Sum 16+7+5+4+1 = 33 ✓.
  Dual-tag notes (not double-counted): 04-14 carries REFUTED-derivation sub-verdict;
  05-33 carries REFUTED-as-sourced sub-verdict; 05-18-exists carries REFUTED-no-slide
  sub-verdict.
- **Residual TERMINAL (explicit, not implied pass):** M_Sky graph semantics (04-50, both
  dump routes evidenced); fog 0.03 geometric derivation (04-14, needs UE fog
  source/shader); emissive-cap×glow-scale measurement (04-28, needs KF capture);
  RectLight emission axis (04-61, needs GPU capture #284); GE duration policy
  (05-14, needs raw CDO byte/native EffectSet code); native sliding settings
  (05-18); native player MaxStepHeight default (05-33).
- Gates/tests run: **none** (read-only; no make/Godot/CI/GPU). Runtime behaviour not verified.

## Leaf-B addendum (late return, superseding — 05 legs only)

Leaf-B evidence below supersedes the lead self-completed 05-14/05-18/05-33/05-15 legs
where they conflict; lead legs above remain as the contemporaneous record. Verdicts
agree on all four tickets; corrections are census counts and the 05-18 native source.

- `05-14[census-supersede]` — GE_*-named CDO census **n=59: both=8, policy-only=19,
  magnitude-only=6, neither=26** (`grep -rIl DurationPolicy` = 27 files,
  `DurationMagnitude` = 14 files over `Effects/`+`Abilities/GE_*.json`). Lead's
  98-file/65-neither count above (all `*.json` incl. components/non-GE) and prior
  report's n=22 are BOTH superseded by this GE_*-only census. Magnitude-only 6 =
  `GE_Takedown_DealLethalDamage` (0.1, native parent), **GE_Nisha (30.0, native
  parent)**, + 4 DoT children (`GE_DamageOverTime_Burn_{Heavy,Light}` →
  Super `GE_DamageOverTime_BaseBurn_C` HasDuration @ `…/Burn/GE_DamageOverTime_BaseBurn.json:72`;
  `GE_DamageOverTime_Poison{Heavy,Light}` → `…_BasePoison_C` HasDuration @ `:72`).
  Inheritance escape hatch does NOT apply to Nisha (no BP parent). Mirror proof:
  sibling `GE_Player_Traits.json:34` serializes `"DurationPolicy":
  "EGameplayEffectDurationType::Infinite"` explicitly (same folder/parentage).
  Tag fields (`OngoingTagRequirements|GrantTags|InheritableOwnedTagsContainer`) = 0
  hits in all 3 key GEs; ubergraph = 0 hits in all 3 files. Referrers = exactly 6
  files (3 GEs + 3 EffectSets); EffectSet entries carry only `[Effect,
  UseCustomStackCount, StackCount, UseRequirements, Requirements]` — no duration
  field. `BP_Player_Thief_Spider.json:200-207` `InitialEffectSets=[StartingStats_Player,
  PlayerCharacterB, RegenHealth]`, Chameleon `:197-204` with PlayerCharacterA,
  `BP_Player_Base.json:1900-1903` `[StartingStats_Player, null, RegenHealth]`.
  **Exactly missing dump:** `Default__GameplayEffect` CDO / `UGameplayEffect` ctor
  initialiser + `OSEGameplayEffectSet` native apply semantics (+ Steam probe t>30s).
- `05-18[native-struct]` — `tools/ue4ss/output/CXXHeaderDump/OSECore.hpp:1024-1030`
  `struct FOSESlidingSettings { float BrakingDeceleration; float FrictionFactor;
  bool AllowTurnInPlace; }` (size 0xC — **no speed/duration fields exist in the
  struct at all**); `:3055,3059-3061` `UOSECharacterMovement` (`SlidingEnabled
  // 0x0FCB`, `SlidingSettings // 0x0FCC`, `bIsSliding // 0x0FD8`); `TAT.hpp:8799`
  `UTATCharacterMovement` adds NO slide fields. Methods `CanSlide/IsSliding/
  GetSlidingSpeedMin/Max/OnStartSliding/OnStopSliding` (`OSECore.hpp:1645,1653,2102,
  2114,3159,3174-3175`, signatures only). Exhaustive zero: `grep SlidingEnabled|
  FOSESlidingSettings extracted/json/` = 0 hits; `SlidingSettings|SlidingSpeed|
  SlideDuration` = 0 files; `BP_Player_Base.json:10596` CharMoveComp = 28 properties,
  `SlidingEnabled present: False`; generated `character_movement.json` slide grep = 0.
  `Status.Sliding` tag in 11 files (gate-consumed, never produced by a serialized
  slide verb; e.g. `GA_Hotwire_Crank.json:1453` blocked-tags). **Exactly missing:**
  `Default__UOSECharacterMovement` CDO export (ctor values for `SlidingEnabled` +
  `SlidingSettings`) or Steam slide measurement.
- `05-33[confirm+counts]` — Leaf-B re-verification agrees with lead REFUTED/TERMINAL
  verdict and adds verbatim per-tree counts: `extracted/json` 1 hit (NPC 60.0,
  owner `entry[75] CharMoveComp Type=TATCharacterAIMovement`, 12 props),
  CXXHeaderDump 4 (layout), `game` 13 (comments/tests incl.
  `test_traversal_routes.gd:25` pin), `extracted/raw` 4 (navmesh ini) + map-JSON
  `AgentStepHeight=45.0` (`Guildhall_P.json:16435`, `OldManor_P.json:260283`,
  `FTUE_P.json:9407`). Player CharMoveComps: Base 28 props 0×, Spider 0 props,
  Chameleon 0, `BP_TATPlayerCharacter` 0. TAT overrides per-class (NPC AI=60.0), so
  vanilla-UE 45 cm ctor default cannot be inferred for the player class.
- `05-15[confirm]` — Leaf-B legs agree (VERIFIED_EXACT defaults / MISMATCH_CONFIRMED
  availability / INVENTED_IN_PORT forced slithersap / CONFIRMED-CLEAN MovementAbility
  seat) with DA line refs: Chameleon `DefaultLoadout=[Glamour:119, SmokeBomb:126]`,
  Spider `[Zipwire:687, SmokeBomb:694]`; `AvailableLoadout` Chameleon `:72,81,90,99,108`
  vs Spider `:640,649,658,667,676`; `MagicSlime` never in any `DefaultLoadout`,
  `slither` = 0 hits in DA, `moth` = 0, characters = 2. Godot `MovementAbility` code
  hits = 0 (3 comments: `thief_character.gd:9,505,1604`).

**Addendum counts:** Leaf-B legs do not change ticket verdicts; they correct the
05-14 census (n=59 GE_*-only) and add the 05-18 native-struct source. No gate run;
runtime behaviour not verified.

## Leaf-A addendum (late return, superseding — 04 legs except 04-28/04-50)

Leaf-A graded 33 legs (VERIFIED_EXACT ×20, REFUTED ×3, INVENTED_IN_PORT ×3,
MISMATCH_CONFIRMED ×3, TERMINAL-STILL_UNVERIFIED ×2, STILL_UNVERIFIED-carry ×2;
20+3+3+3+2+2=33 ✓). It supersedes lead splits for 04-14/04-61/04-9/04-29/04-37/04-58
below; 04-28 and 04-50 stand as written above (Leaf-A scope excluded them).

- `04-14[a-f]` — REFUTED plain cm→m (only factor anywhere is port `UU_CM_TO_M := 0.01`,
  `level_loader.gd:558`; 0.03/0.01=3.0 exactly; header "~1.8 %@30m" matches midnight
  0.06 at 0.01, not gloomy); VERIFIED_EXACT absences/census/table-arithmetic/reuse
  (header 14620-14682 offsets-only, repo-wide no fog `.cpp/.usf/.ush`; census 26
  extracted hits, 15 distinct `[0.01…3.0]`, generated 30 incl. second-fog; table
  recomputed gloomy 9.2/13.4/25.0/43.8 ✓ + dense_fog 21.3/30.2/51.3/76.3 ✓ but
  **midnight @60m = 10.2%, header claims 12% — hand-table drift, fix table**;
  `fog_height_density` reuse at `:605` is a second independent calibration);
  TERMINAL `[f]`: exact factor needs UE5.5 `ExponentialHeightFogComponent.cpp` +
  height-fog shader or paired captures — neither in repo.
- `04-61[header/records/census/loader/spot/height]` — TERMINAL axis (absence
  VERIFIED_EXACT: full `URectLightComponent` 22517-22531 + `ULocalLightComponent`
  17375ff + `ARectLight` 10534-10536 carry no axis field/prose; dump-wide `RectLight`
  = `BP_SignKelvin.hpp:7` pointer only). Records VERIFIED_EXACT: SignKelvin template
  `SourceWidth 900.0, SourceHeight 10.188993, BarnDoorLength 45.50148, Intensity 5.0,
  RelativeRotation Pitch 0/Yaw −90/Roll 0` (`BP_SignKelvin.json:87-123`); RectLight_5
  `SourceWidth 220.35184, BarnDoorAngle 36.72, BarnDoorLength 25.351444, Intensity 2.0,
  RelativeRotation Pitch 80/Yaw 25, SourceHeight` absent→0.0
  (`BeautifulCorner_Startscreen_P.json:89514-89610`) — rotations authored against UE
  convention fit BOTH candidate axes (normal=+X/width=Y/height=Z vs +Z/width=X/height=Y).
  Census re-verified over 107 generated files: 31 total, 3 active, 28 off. Loader
  VERIFIED_EXACT incl. producer-side fact lead missed: basis is already Godot-frame
  (`parse_tables.py:192` Y/Z swap, emit `:3826-3841`), Godot QuadMesh normal +Z →
  raw basis puts quad normal on record col2; actual light is OmniLight3D so impact
  bounds to quad-plane orientation only (plus `CULL_DISABLED` :8745). Zero-height
  clamp uncounted in ctx (only `rect_light_count`/`skipped` :8756-8757).
- `04-9[a,b1,b2,c,d,d2,e,f]` (8 legs) — INVENTED fallback (12/16 presets author
  colours; base/example1/example2/example_rain_and_wind all-None → FALLBACK reached;
  shipped map presets all author colours → unreachable today); multiply mechanics
  VERIFIED_EXACT (overall-as-fallback unmultiplied `:237-238,:254-255`); comment
  claim MISMATCH_CONFIRMED (overclaims UE multiply by fiat); cloud stack INVENTED
  (adds overcast cap **0.30** drift beyond row `CLOUD_HAZE_MAX 0.55`); volumetric-off
  original sub-claim **REFUTED** + zeroing VERIFIED_EXACT (False×5/True×7/None×4
  census); null→true default VERIFIED_EXACT (`weather_profile.gd:612`);
  unconditional Overall MISMATCH_CONFIRMED; graph Overall STILL_UNVERIFIED-carry.
- `04-29[a,b,c,d]` (4 legs, all VERIFIED_EXACT) — double-run (WP-internal `:1334-1335`
  gated `is_mobile()` + explicit `:431`; stale "still runs last" `:427` false);
  level-PP latent (107-file census: `BloomIntensity` in exactly 1 menu file, menu
  never reaches mission-only caller); `BloomThreshold` grep `game/src` = **0**
  (dropped as logged-unmapped, not silently); Saturation writer latent (no
  `Saturation` key in any of 107 files; WP preset saturation `:1227-1235` is live owner).
- `04-37[a,b,c,d]` — **correction to lead leg: "unenforced" REFUTED as overbroad.**
  `build/qa/run_final_gates.sh:424-430` DOES enforce t07 today
  (`gate_marker_re probe_render_t07 … "T07_SUMMARY: fails=0"`, Wave-4 re-registration).
  Residual defect narrower: no ratchet numeric floor, so
  `check_gate_ratchet.py --require-logs` (ratchet-gates loop only) cannot verify the
  t07 log. Ratchet absence VERIFIED_EXACT (gates/evidence dicts lack t07; only
  `probe_auto_exposure` lighting-adjacent). Pins VERIFIED_EXACT (`probe_render_t07.gd:771-813`,
  summary `:827`); uniform-only weakness VERIFIED_EXACT (headless, no GPU, asserts
  uploads not pixels). **Amend lead 04-37[ratchet-gap] to "runner-enforced,
  ratchet-unfloored".**
- `04-58[a,b,c,d,e]` (5 legs) — single scale VERIFIED_EXACT (0.08 grep hits only
  comments, no multiplier); two Den owners MISMATCH_CONFIRMED (run order WP `:429`
  → level-PP → Den hand last `:1321`; WP-Den arithmetic dead on Den boots);
  Den fog-energy INVENTED_IN_PORT (clamp helper `:263ff`, caps `:169-174`);
  non-Den GLOW consts VERIFIED_EXACT single-owner shape (`:177-183`);
  ×0.02 UE semantics STILL_UNVERIFIED-carry (04-27/28).

**Addendum counts:** Leaf-A 33 legs (20/3/3/3/2/2) graded on 04-14/04-61/04-9/04-29/
04-37/04-58 only; combined with lead 04-28 (2 legs) + 04-50 (2) + 05 rows (12) the
closure file now carries lead+leaf rows — ticket-level verdicts unchanged except
04-37 phrasing amended above. No gate run; runtime behaviour not verified.
