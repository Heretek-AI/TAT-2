# Agent 031 — Light probing and stealth visibility (parity audit, 2026-12-11)

Scope: shipped OSE light-detection + TAT unified-stealth score vs port
`game/src/stealth/light_probe.gd`, `surface_resolver.gd` (sight half), and
their consumers (guard/civilian/device sight, HUD stealth ball). Sources:
ROSTER, r2wave INDEX/LEDGER (no light-detection shard anchors found — grep of
`docs/loop/cycle5/r2wave/agent_*.md` for LightDetection/stealth found only
unrelated engine strings), CXXHeaderDump `OSELightDetection.hpp`/`TAT.hpp`,
`extracted/json` curves/BPs, `extracted/raw/TAT/Config/Default{Game,Engine}.ini`,
port code (file:line below), footage frames in
`/tmp/opencode/parity-audit/agent_031/` (38 coarse 60 s frames + full-res crops).
Targeted r2 attempted (see §6).

## 1. Census

| Item | Count | Anchor |
|---|---:|---|
| `light_probe.gd` | 371 lines, 16 funcs | `game/src/stealth/light_probe.gd` |
| `surface_resolver.gd` | 642 lines, 19 funcs | `game/src/stealth/surface_resolver.gd` |
| `sample_visibility` callers | 1 (thief only) | `game/src/player/thief_character.gd:3488` → `GameState.player_light_visibility` (`game_state.gd:196`, init 0.2) |
| Light-value consumers | guard range, disguise gate, HUD ball | `guard_ai.gd:2582`, `guard_ai.gd:2572`, `hud.gd:5537` |
| `SurfaceResolver.ray_blocked` sight callers | guard ×4, civilian ×1 | `guard_ai.gd:2355,2400,2622,3822`; `civilian_npc.gd:728` |
| `short_circuit_lights` callers | slip puddle, toggleable lantern | `slip_puddle.gd:71,112`, `toggleable_lantern.gd:28` |
| Extracted BPs with `OSELightEmittingComponent` | 79 files | e.g. `extracted/json/Art/Environment/Lights/BP_Light_Base.json:1911` |
| Authored curves | 2 | `extracted/json/AI/Data/C_LightIntensityToRangeMultiplier.json`, `C_MovementSpeedToMinimumLightDetectionValue.json` |
| Port stealth-score implementation | **0** (grep `StealthScore` in `game/src` = only HUD comments) | — |

## 2. Shipped model (two stacked systems)

**System A — OSELightDetection plugin** (`tools/ue4ss/output/CXXHeaderDump/OSELightDetection.hpp`):
`UOSELightDetectionWorldSubsystem` holds `LightDetectionComponents[]` +
`MovableLightEmittingComponents[]` + octree handle map (:61-67);
`FLightEmitterOctreeEntryData/RuntimeData` (:10-18); per-emitter
`_lightFudgeValue` (:69-75). `UOSELightDetectionFunctionLibrary::
GetRangeMultiplierFromLightIntensity(float, UCurveFloat*)` (:50) is the
guard-side consumer API. Player side: `UTATLightDetectionCharacterComponent :
UOSELightDetectionComponent` adds only `_MovementSpeedToMinimumLightIntensity`
(`TAT.hpp:10575`); wired in `extracted/json/Core/BP_TATPlayerCharacter.json:969-981`
to `C_MovementSpeedToMinimumLightDetectionValue`. Guard/device side:
`ATATCharacterAIBase._LightIntensityToRangeMultiplierCurve` (`TAT.hpp:4688`,
wired `BP_NPC_Base.json:786-787`) and `ATATVisionPerceptionDevice.
_LightIntensityToRangeMultiplierCurve` (`TAT.hpp:6827`).
Settings (`extracted/raw/TAT/Config/DefaultGame.ini:790-796`):
Directional `LuxRange 0..1` (exclusive hi), `RemapLightIntensityToRange=True`,
Linear, `RemapRange 0.2..1.0`; `ShouldClampLightBrightness=False`;
clamp rows `0-0.15→0, 0.15-0.25→0.25, 0.25-0.5→0.5, 0.5-1→1`.
`UseLightDetection=True` (`DefaultGame.ini:341`). Strings in shipping exe
(`/tmp/opencode/r2wave/strings.txt`): `GetRangeMultiplierFromLightIntensity`
@fileoff 0x8070ac0, `LightDetectionComponents` @0x806fc80,
`PrimaryDirectionalLightEmitterComponent` @0x8164a10, `/Script/OSELightDetection`
@0x8070be8 — VAs via `sections.txt` (.rdata paddr 0x6fa1400→VA 0x146fa2000):
0x1480716c0, 0x148070880, 0x148165610 (string VAs only, not code).

**System B — TATUnifiedStealth (the ball)**:
`UTATStealthScoreComponent` on the player (`TAT.hpp:4576,13002-13011`:
`_replicatedStealthInterpScore` uint8, `_stealthyEffectThreshold`);
`UTATUnifiedStealthWidget._UpdateStealthValue(float)` (`TAT.hpp:13887`).
Settings `[/Script/TAT.TATUnifiedStealthSettings]` (`DefaultGame.ini:817-831`):
light bands `0.9-1.0→0.0, 0.7-0.9→0.25, 0.3-0.7→0.5, <0.3→1.0`;
`ShouldUseSteppedLighting=False`; tag multipliers crouch ×1.1, sprint ×0.8,
recently-trapped ×0.5; `IncreasingSpeedMultiplier=1.5`,
`DecreasingSpeedMultiplier=1.0`, `DecreasingStimSpeedMultiplier=10.0`;
`MaterialShowingThreshold=FireFlyThreshold=0.5`; equipment ±0.05; OwnStim Heavy +1.

## 3. Port mapping — what matches

- **Both authored curves reproduced exactly.** Range curve 0.15@0→1.0@1 and
  speed-floor curve 0@0→0.1@600 cm/s, both RCIM_Cubic zero-tangent ⇒ the
  port's smoothstep (`light_probe.gd:29-33,152-180`) is faithful; endpoints
  also read live from generated data with documented fallback (:188-205).
- **Guard sight consumer correct**: `_player_light_value = max(sampled,
  speed_floor)` (`guard_ai.gd:1936-1941`) ×
  `light_intensity_range_multiplier` on effective range (:2582) — mirrors
  System A wiring above. Light gates acquisition range only, not the
  detection ramp (comment :1818, consistent with curve-field placement).
- **Sight transparency profiles exact**: port
  `VISIBILITY_TRANSPARENT_PROFILES` (`surface_resolver.gd:217-222`) =
  `BlockAllExceptVision{,Dynamic}`, `SemiSolidWall{,Dynamic}` =
  `DefaultEngine.ini:725,727,728,729` (Visibility=ECR_Ignore);
  `HidingSpot` (:708, blocks visibility) correctly still blocks. Fail-closed
  on unknown profiles (`ray_blocked` :529-583).
- **Slime inhibitor constants anchored**: 1.5 m search / 30 s lifespan =
  `InhibitableActorSearchRadius`/inhibitor lifespan (`slip_puddle.gd:31-32`).

## 4. Findings (divergences)

**F1 (High) — HUD ball bypasses System B entirely.** Port feeds the ball the
raw probe value smoothed at `delta*8`
(`hud.gd:5537-5539`, `apply_light_gem_state` :5828). Shipped ball is driven by
`UTATStealthScoreComponent` → bands × tag multipliers × asymmetric
1.5/1.0(/10) interp speeds (§2B). Sprinting in light, crouching in light, and
own-stim moments will read differently; smoothing rate differs (port ≈8/s
lerp vs shipped 1.5 up / 1.0 down + stim 10). Band *direction* (dark→1.0)
vs ball lit-fraction is `STILL_UNVERIFIED` — composition may invert, but the
port implements none of the band/tag/speed structure. Slice picking
(`int(v*21)`, `hud.gd:5761`) is claimed from BP bytecode, not re-verified here.

**F2 (High) — Directional (moon) contribution capped at 0.35 in port.**
`total += clampf(energy*0.25, 0, 0.35)` (`light_probe.gd:251`, duplicated
`thief_character.gd:2558`). Shipped directional path remaps LuxRange 0..1 →
0.2..1.0 then feeds the same 0.15..1.0 range curve (`DefaultGame.ini:791`),
i.e. full moonlight alone can drive the multiplier to ~1.0×. Port moonlit
outdoors ≈ curve(0.08+0.35)=~0.5× range — moonlit stealth roughly twice as
strong as shipped. (Exact remap→curve chaining is `STILL_UNVERIFIED`, but no
0.35 cap exists in any shipped datum.)

**F3 (Med) — Local-light weight law invented.** Port:
`clamp(energy*0.9, 0.15, 0.9) * (1-d/range)²`, summed over lights
(`light_probe.gd:42-44,215-216,288`), self-labelled port-only "restoring the
pre-lighting-wave response". Shipped clamp rows (ini:793-796) quantise to
{0, .25, .5, 1}, but `ShouldClampLightBrightness=False` (ini:792) may disable
them; emitter intensity also carries `_lightFudgeValue`. Which law ships is
`STILL_UNVERIFIED`; port's smooth 0.15-floor means *any* in-range light,
however dim, contributes ≥0.15×falloff² before the 0.08 ambient floor.

**F4 (Med) — Devices (and likely civilians) ignore light gating.**
`security_turret.can_see` (`security_turret.gd:897-925`) and `alarm_eye`
(`alarm_eye.gd:600-625`) test range/FOV/near-clip/smoke/LOS only — no light
multiplier — despite `ATATVisionPerceptionDevice._LightIntensityToRangeMultiplierCurve`
(`TAT.hpp:6827`) and BP_SecurityTurret/BP_MagicAlarm referencing
`/Script/OSELightDetection`. Civilian `_can_see` (`civilian_npc.gd:728ff`)
likewise uses raw `sight_radius_m`; `BP_CivilianBase` inherits
`BP_NPC_Base_C` component templates (curve at `BP_NPC_Base.json:786`), so the
inherited field is plausibly consumed by the same BP logic the guards use —
port applies it to guards only. Turrets/cameras/civilians spot a shadowed
player at full range in port.

**F5 (Med) — Probe sampling model is port-invented where shipped is unknown.**
Ambient floor 0.08 (:238), 25 m early-out / 80 ms / 0.75 m two-slot cache
(:9-11,227-237,327-371), 0.9 m eye endpoint (:53), spot-cone gate
(:263-274), per-light raycast + 50 m directional ray (:277-288,300-321):
all labelled Port-only in-file. Shipped query is an octree over registered
emitters ticked by a world subsystem (§2A) — aggregation (sum vs max),
attenuation law, and occlusion semantics are `STILL_UNVERIFIED`. Risk:
multi-light rooms sum in port; if shipped takes max/nearest, F3 floors stack.

**F6 (Low) — `InteractOnly` profile sight-pass missing.** `DefaultEngine.ini:709`
`InteractOnly` (QueryOnly) has `Visibility=ECR_Ignore`, so a shipped
Visibility trace passes it; port `ray_blocked` blocks it (not in :217-222,
fail-closed). `BrokenGlass` (:726) also ignores Visibility but is
NoCollision (irrelevant). Minor vs F4/F1.

**F7 (Low) — Slithersap light short-circuit mechanism unverified.**
Values anchored (§3) but port toggles `Light3D.visible` and exempts
directionals (`light_probe.gd:100-117`); shipped `BP_MagicSlime_Inhibitor`
native body is absent from dumps (per `slip_puddle.gd:33-45`) —
`STILL_UNVERIFIED` whether shipped inhibition zeroes emitter intensity,
also hits directionals, or matches port at all.

**F8 (Info) — Disguise light gate is a port invention.**
`dist>9m or player_light_visibility<0.35` pass-inspection rule
(`guard_ai.gd:2572`) uses the raw probe with a hardcoded 0.35 — no shipped
datum cited; interacts with F1 (shipped would presumably use stealth score).

## 5. Footage visibility (3840×2160; frames `/tmp/opencode/parity-audit/agent_031/`)

| t | Scene | Stealth ball (bottom-centre crop) |
|---|---|---|
| 05:00 (300 s) | Dark outdoor alley, wet street, streetlight pools, pink ward glow right | **Dark navy**, small specular highlight only (`crop0300.png`) — shadowed player |
| 10:00 (600 s) | Vault doorway, visually dark red/brown | **Full cream** (`crop0600.png`) — ball-lit despite dark frame: sample is at player/light position, not camera brightness |
| 15:00 (900 s) | Lit library interior, checkered floor, bookshelves | **Half-lit**: cream upper-left cap, dark lower-right terminator (`crop0900.png`) — directional slice in shipped 21-slice array |
| 20:00 (1200 s) | Near-black red close-up, "HOLD TAKEDOWN" prompt | **Full cream** (`crop1200.png`) |
| 25:00 (1500 s) | Purple ward-lit stairwell, bright tiled floor pool | **Full cream** (`crop1500.png`) — agrees lit |
| 35:00 (2100 s) | Dark red interior | **Full cream** (`crop2100.png`) |

Read: shipped ball is dark only in genuinely unlit outdoor shadow; indoors it
saturates full in most interiors (consistent with dense emitter coverage +
System B banding, cf. F1/F5 sum-vs-max unknown). The 15:00 directional cap
confirms shipped directional light data reaches the ball — port reproduces a
sector (`thief_character.gd:2544-2616`) but with invented strength law
(`best/1.2`, min 0.2) and no occlusion on its directional term. No footage
frame contradicts F2 numerically (the one outdoor-dark sample is in shadow,
so the moonlit multiplier is unobservable here) — F2 rests on ini values.

## 6. r2 attempt + unknowns

Targeted r2 (rules-compliant): `timeout 120 r2 -q -e scr.color=0 -c 'aa; axt …'`
on the shipping exe with string VAs from §2A — **no xrefs returned** (aa seeds
only; honest negative, not evidence of absence). Native function VAs for
`GetRangeMultiplierFromLightIntensity`, the OSE subsystem tick, and
`UTATStealthScoreComponent` update remain `STILL_UNVERIFIED`.

`STILL_UNVERIFIED` list: OSE octree query/aggregation/attenuation law;
directional remap→curve chaining; clamp-config active despite
`ShouldClampLightBrightness=False`; System B band direction/composition and
tag-query semantics (TokenStreamVersion=0 rows); ball slice-selection rule;
civilian light-gate consumption of inherited curve; slime inhibitor mechanism;
`PrimaryDirectionalLightEmitterComponent` role; `_lightFudgeValue` values on
emitter BPs (present as component, values not extracted here).
