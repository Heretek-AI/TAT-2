# Appendix — Static RE extracts for UNVERIFIED blockers

Read-only static extraction from the shipped Steam build
(`~/.steam/steam/steamapps/common/Thick As Thieves/`, UE 5.5). No UE4SS
injection, no Godot/make gates, no game code edited. All bulk extracts live
under `/tmp/tat2_re_tools/` (scratch, gitignored by location); this appendix
cites paths only. Repo HEAD at audit time: `4780b4c7` (branch
`feat/sprint-wave-3`); port values below were read live from that tree.

Method note: the repo's existing `extracted/json/` dumps (produced by
`tools/tat-extract`, CUE4Parse 1.2.2.202611 + usmap) were cross-checked
against fresh dumps from the freshly built CUE4Parse clone. They agree
byte-for-byte on the assets re-dumped here (e.g. `BP_SecurityTurret.json`
222,925 bytes before and after). The one thing the stock dumps cannot give
is Blueprint bytecode constants: `UStruct.Deserialize` only populates
`ScriptBytecode` when `provider.ReadScriptData == true`
(`UStruct.cs:60`), which `tools/tat-extract/Program.cs` never sets. The
custom dumper below sets it; every bytecode claim in this appendix comes
from that path.

## Tool install log

| Tool | Source / version | Command | Exit | Evidence |
|---|---|---|---|---|
| retoc | `trumank/retoc` release `v0.1.5`, `retoc_cli-x86_64-unknown-linux-gnu.tar.xz` (15.7 MB). SHA-256 verified against the release `.sha256` sidecar: `3c309a4a…abe6ce26b36` == published. | `curl -fL -o retoc_cli-x86_64-unknown-linux-gnu.tar.xz https://github.com/trumank/retoc/releases/download/v0.1.5/…` then `tar -xJf` | 0 | `/tmp/tat2_re_tools/retoc_cli-x86_64-unknown-linux-gnu/retoc --version` → `retoc_cli 0.1.5`; `--help` lists `manifest/info/list/verify/unpack/unpack-raw/pack-raw/to-legacy/to-zen/get/…` |
| retoc container probe | — | `retoc info …/TAT/Content/Paks/pakchunk0-Windows.utoc` | 0 | `chunks: 19223, packages: 13162, version: ReplaceIoChunkHashWithIoHash, compression_methods: [Oodle]` (`logs/retoc_info.log`) |
| retoc index | — | `retoc list pakchunk0-Windows.utoc --path` | 0 | 19,223 lines (`logs/retoc_list_all.txt`); all eight blocker assets located by name (see §Extract inventory) |
| retoc legacy conversion | — | `retoc to-legacy <PaksDir> /tmp/tat2_re_tools/extracted/legacy --version UE5_5 -f <filter> --no-shaders` ×14 filters (`BP_SecurityTurret`, `BP_Projectile_SecurityTurret`, `GE_ConsumeStamina`, `GA_Traversal_Dodge`, `GA_Blackjack_Attack_Primary`, `GA_Dash`, `C_Sky_Gradient`, `MI_Sky_Base`, `MI_Sky_HeavyRain`, `BPUI_HUD`, `BPUI_MainMenu`, `BPUI_MissionLobby`, `BP_SwingingDoor`, `BP_SmokeBomb`) | 0 each | 33 `.uasset` + 33 `.uexp` under `extracted/legacy/` (full list in §Extract inventory); per-filter counts in `logs/retoc_tolegacy.log` (e.g. `Extracted 5 (0 failed) legacy assets`) |
| CUE4Parse clone | `git clone --depth 1 https://github.com/FabianFG/CUE4Parse` | `git clone --depth 1 … /tmp/tat2_re_tools/CUE4Parse` | 0 | HEAD `1f1b7ae` (`logs/cue4parse_clone.log`) |
| CUE4Parse build (1st attempt) | dotnet 8.0.134 (Homebrew on `PATH`) | `dotnet build CUE4Parse.Example -c Release` | **1 (expected)** | `error NETSDK1045: The current .NET SDK does not support targeting .NET 10.0` ×3 (`logs/cue4parse_build.log`) — upstream `Directory.Build.props` targets `net10.0` |
| CUE4Parse build (2nd attempt) | system dotnet 10.0.115 (`/usr/bin/dotnet`; Homebrew 8.0.134 shadows it on `PATH`) | `/usr/bin/dotnet build CUE4Parse.Example/CUE4Parse.Example.csproj -c Release` | 0 | `0 Error(s)`, 666 warnings (`logs/cue4parse_build2.log`) |
| TatDump (custom dumper, in `/tmp` only) | written for this task; references the cloned CUE4Parse project | `/usr/bin/dotnet build /tmp/tat2_re_tools/TatDump/TatDump.csproj -c Release` | 0 (after 3 fix rounds: Newtonsoft version pin 13.0.4, `GetExports()` is `IEnumerable`, `Children` are `FPackageIndex.Load()`) | Mounts `TAT/Content/Paks` with `VersionContainer(GAME_UE5_5)` + usmap `tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap`, sets `provider.ReadScriptData = true`, writes full-export JSON (incl. `ScriptBytecode`) + a human bytecode listing per asset. Source: `/tmp/tat2_re_tools/TatDump/Program.cs` |
| TatDump runs | — | `TatDump <PaksDir> <usmap> /tmp/tat2_re_tools/extracted/cue4b <asset…>` | 0, `mounted 22005 files` | 20 assets OK, 0 failures (`logs/tatdump_b.log`, `logs/tatdump_sky.log`); see extract inventory |
| usmap provenance | pre-existing repo artifact | `tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap` (2.5 MB) | — | Produced by the repo's own UE4SS CXX-header dump lane; also the source of the enum/class headers cited below (`tools/ue4ss/output/CXXHeaderDump/TAT.hpp`, `TAT_enums.hpp`). Not re-generated here (read-only static pass; the usmap file itself was already on disk) |

Fallback note (per brief): the full CUE4Parse build **succeeded** on the
second attempt, so no retoc-only fallback was needed. Had it failed, retoc
legacy `.uexp` strings/float scans (demonstrated below for the turret) were
the planned fallback and do work as an independent corroboration channel.

## Extract inventory

- `/tmp/tat2_re_tools/extracted/legacy/` — 33 uasset/uexp pairs (retoc
  `to-legacy`, UE5_5): `BP_SecurityTurret{,_90,_180,_360,_180_Triggered}`,
  `BP_Projectile_SecurityTurret`, `GE_ConsumeStamina_{Base,Instant_Base,
  Dodge,Blackjack_Attack,Climbing,Sprinting}`, `GA_Traversal_Dodge`,
  `GA_Blackjack_Attack_Primary`, `GA_Dash`, `C_Sky_Gradient`, `MI_Sky_Base`,
  `MI_Sky_HeavyRain`, `BPUI_HUD{,_InteractProgress}`,
  `BPUI_HUDIndicator{,Container}`, `BPUI_HUDHighlight_{Border,NoArrow}`,
  `BPUI_MainMenu{,Button,CreditsScreen}`, `BPUI_MissionLobby`,
  `BP_SwingingDoor{,_DoubleBase}`, `BP_SmokeBomb_WorldActor`,
  `BP_SmokeBomb_Bomb_Tool`, `ABP_SmokeBomb`.
- `/tmp/tat2_re_tools/extracted/cue4b/` — 20 full-export JSONs **with
  bytecode** (`*.json`, 9 KB–1.14 MB) + `*.bytecode.txt` listings:
  `BP_SecurityTurret`, `BP_Projectile_SecurityTurret`, `BP_TATProjectile`,
  `GA_Traversal_Dodge`, `GA_Blackjack_Attack_Primary`, `GA_Dash`,
  `BP_SwingingDoor`, `BP_SmokeBomb_WorldActor`, `GE_InSmoke`,
  `GE_InSmoke_Duration`, `BPUI_HUD`, `BPUI_MainMenu`, `BPUI_MissionLobby`,
  `BP_WeatherPreset_Base_Skybox`, `BP_WeatherPreset_Gloomy`,
  `BP_WeatherPreset_HeavyRain`, `M_Sky`, `CT_StaminaSystem`,
  `CT_Tool_SmokeBomb` (+ `C_Sky_Gradient`, `MI_Sky_*` in the sibling
  `extracted/cue4/` dir from the pre-`ReadScriptData` run; the CDO/property
  content is identical).
- Scalar tables used below: `extracted/json/Gameplay/Tuning/CT_StaminaSystem.json`
  (also re-dumped to `cue4b/CT_StaminaSystem`), per-GE CDOs in
  `extracted/json/Gameplay/Abilities/Effects/Stamina/GE_ConsumeStamina_*.json`.

## Per-blocker results

| # | Blocker | Source asset (cooked path) | Extract path | Value found (authored) | Verdict | Port value today |
|---|---|---|---|---|---|---|
| 1a | Turret flicker interval (`GetLightFlickerInterval`) | `/Game/Gameplay/Traps/Turrets/BP_SecurityTurret` → Function `GetLightFlickerInterval` (`State` param: `ETATVisionPerceptionDeviceState`) | `cue4b/TAT_Content_Gameplay_Traps_Turrets_BP_SecurityTurret.json` (`ScriptBytecode`, 11 stmts); corroborated by raw float scan of `legacy/…/BP_SecurityTurret.uexp` (IEEE754 `0.1`×2, `0.2`×2 present; port's `0.22` absent) | Switch on state byte: `Normal(0)=0.0`, `DetectedFriendly(1)=0.0`, `Warning(2)=0.2`, `Triggered(3)=0.1`, `Suppressed(4)=0.0`, `Destroyed(5)=0.0`, `PausedAfterTrigger(6)=0.0` (temps `Temp_real_Variable…` = 0.0/0.0/0.0/0.1/0.2/0.0/0.0; default = uninitialised `K2Node_Select_Default`, never assigned → 0.0). Enum ordinals from `TAT_enums.hpp:1094`. Consumed in `ExecuteUbergraph_BP_SecurityTurret` stmts 107–112: `K2_SetTimerDelegate(FlickerLight, interval, bLooping=TRUE, bInitialStartDelay=FALSE, 0.0, 0.0)` guarded by `interval > 0.0` — i.e. a **looping** timer at that period, toggling via `FlickerLight`→`ToggleLight` (visibility + material scalar 1.0/0.0, `bToggleLight` CDO `true`). | **CONFIRMED** (authored values exist; port's single 0.22 s is wrong for both flickering states) | `game/src/devices/security_turret.gd:64` `FLICKER_INTERVAL_S = 0.22`, `:65` `FLICKER_DIM = 0.35`; applied in `_update_lamp_visuals` (`:932-936`) as a 0.22 s square wave in the suspicious branch only |
| 1b | Turret flicker dim level + alert colours | same asset, Function `UpdateLightColor` + `ToggleLight` | same JSON | `UpdateLightColor` switch: `Normal(0)=LinearColor(0.479167, 0.378829, 0.26454, 1)`, `DetectedFriendly(1)=(0, 0.875, 0, 1)` (green), `Warning(2)=(1.0, 0.74902, 0.12549, 1)` (amber), `Triggered(3)=(0.960784, 0.152941, 0.145098, 1)` (red ≈ `(245,39,37)`), `Suppressed/Destroyed/Paused(4,5,6)=(0,0,0,0)`. Dimming is binary visibility/scalar toggle (1.0 vs 0.0), not a 0.35 multiplier. | **CONFIRMED for colours; REFUTED for dim model** — authored dim is on/off (0.0), port invents 0.35 | `security_turret.gd:63` `LAMP_IDLE_COLOR` amber `(0.2396,0.1596,0.0692)` (cite: MI_TurretBulb emissive tint — different surface), `:80-81` `CONE_ALERT_COLOR`/`ALERT_COLOR (0.95,0.14,0.14)` single crimson for all alert states; `FLICKER_DIM=0.35` |
| 2a | Dodge stamina cost | `GE_ConsumeStamina_Dodge` CDO + `GA_Traversal_Dodge` CDO `CostGameplayEffectClass` | `extracted/json/Gameplay/Abilities/Effects/Stamina/GE_ConsumeStamina_Dodge.json`; `cue4b/…GA_Traversal_Dodge.json` | `Modifiers[0]`: attribute `Stamina` (`TATStaminaAttributeSet`), `Additive`, `ScalableFloat`, `Value=1.0`, Curve `CT_StaminaSystem` row `StaminaPerSecond.Dodge` = **−5.0** (constant curve). Not SetByCaller. Instant (inherits `GE_ConsumeStamina_Instant_Base`, `DurationPolicy=None`). `GA_Traversal_Dodge.CostGameplayEffectClass = GE_ConsumeStamina_Dodge_C` (plus `DodgeDuration=0.3`, `BackstepDuration=0.2` authored there). | **CONFIRMED** — flat −5 per dodge, curve-sourced, not caller-set | `thief_character.gd` dodge spends 0 (domain-05 P1 row: costs zero) |
| 2b | Blackjack stamina cost | `GE_ConsumeStamina_Blackjack_Attack` CDO + `GA_Blackjack_Attack_Primary` CDO `CostGameplayEffectClass` | same pattern | Modifier: `ScalableFloat 1.0 × CT_StaminaSystem.StaminaPerSecond.WeaponAttack.Light` = **−10.0**. `GA_Blackjack_Attack_Primary.CostGameplayEffectClass = GE_ConsumeStamina_Blackjack_Attack_C`. Note: authored row is **Light**; the Heavy row (−20.0) exists in `CT_StaminaSystem` but this GE does not reference it. | **CONFIRMED** (−10 light; heavy −20 row exists but is not wired to this GE) | blackjack spends 0 stamina in port |
| 2c | Dash stamina cost | `GA_Dash` CDO + bytecode (`ApplyFallImmunity`, `ApplyLong/ShortCooldown`) | `cue4b/TAT_Content_Gameplay_Defensive_Dash_GA_Dash.json` | **No stamina cost at all.** CDO has `CooldownGameplayEffectClass = GE_Dash_Cooldown` and no `CostGameplayEffectClass`; bytecode applies only `GE_ImmuneToFallDamage_Duration` (spec level 1.0, `SetDuration`) and the two dash cooldown GEs. Zero occurrences of `SetByCaller`/`GE_ConsumeStamina` in the asset. Dash is gated by cooldown GE(s), not stamina. | **REFUTED** (brief's premise "dash caller SetByCaller value" has no authored counterpart — there is no dash stamina GE) | dash costs 0 stamina in port — behaviourally correct, but for the wrong reason (port has no dash cooldown GE either; domain-05 should not add a stamina cost) |
| 2d | (context) Stamina GE family | all `GE_ConsumeStamina_*` CDOs | `extracted/json/Gameplay/Abilities/Effects/Stamina/` | `…_Base`/`…_Sprinting`: `CustomCalculationClass` magnitude (native calc, Infinite duration) — not constants. `…_Climbing`: `SetByCaller` (the **only** SetByCaller in the family; caller supplies the value at runtime — native climb code, not readable statically). `…_Instant_Base`: flat `ScalableFloat −20.0`, no curve (fallback magnitude). `CT_StaminaSystem` full table: Dodge −5, Sprint −5, WeaponAttack.Light −10, Heavy −20, Parry −10, ThiefVision 0, Climb.Assisted 0, Climb.Base 0. | CONFIRMED (family semantics) | port sprint hysteresis 2.0/3.0 (`thief_character.gd:168-169`) remains invented vs authored Sprint −5/s periodic GE |
| 3a | Sky gradient curve exists? | `C_Sky_Gradient` (`CurveLinearColor`) | `extracted/json/Art/Environment/Weather/Skybox/C_Sky_Gradient.json` (+ legacy uasset) | 4 channel curves sharing time keys `−0.7888, −0.4836, −0.2040, 0.1678, 0.3648, 0.8132` (cubic, last linear): R `0.0539→0.215→0.68→0.80→0.85→0.9293`; G `0.0595→0.1503→0.4134→0.4952→0.7771→0.947`; B `0.065→0.1354→0.3026→0.38→0.7735→1.0`; A empty. `AdjustSaturation=0.0`, `AdjustBrightness=0.03`, `AdjustVibrance=1.0`. Domain-04's quoted endpoints (0.054→0.929) match R exactly. | **CONFIRMED** — curve exists with exactly the claimed keys; domain-04 description accurate | port shader never samples it (see 3c) |
| 3b | Horizon Falloff exists + wired? | `BP_WeatherPreset_Base_Skybox` (`Horizon Falloff` DoubleProperty; `RefreshMaterial` bytecode) + preset CDOs `BP_WeatherPreset_Gloomy`/`…_HeavyRain` | `cue4b/…BP_WeatherPreset_Base_Skybox.json` (`RefreshMaterial` stmts 30–41, 76–77); `extracted/json/Art/Environment/Weather/BP_WeatherPreset_{Gloomy,HeavyRain}.json` | `RefreshMaterial` evaluates `Horizon color curve`/`Zenith color curve`/`Cloud color curve` via `CurveLinearColor:GetClampedLinearColorValue` and lerps, then `SetScalarParameterValue("Horizon Falloff", …)` on the sky MID (stmt 76–77, `M_Sky` global param, `M_Sky.json` ParameterInfoSet[4]). Preset values: Gloomy **0.848437**, HeavyRain **0.848437** (both CDOs); Base_Skybox default `3.0` (`BP_WeatherPreset_Base_Skybox.json:466`). Each preset also carries `Horizon color curve = C_Sky_Gradient` and its own `Sky material` (`MI_Sky_HeavyRain` for both gloomy/heavy-rain presets). `MI_Sky_Base`/`MI_Sky_HeavyRain` themselves only override `RefractionDepthBias=0.0` (+ `Overall Color` white / `Cloud Texture` on HeavyRain) over parent `M_Sky` — the gradient/falloff arrive via the preset's MID at runtime, not baked into the MI. | **CONFIRMED** — authored path is: preset CDO → `RefreshMaterial` → curve-sampled colours + `Horizon Falloff` scalar → `M_Sky` MID | **REFUTED as consumed**: `grep C_Sky_Gradient\|HorizonFalloff\|horizon_falloff` over `game/src` + `tools/parse_weather.py` = no hits; `tat_sky.gdshader:97` uses invented `pow(1-up, 1.4)`, `:101-103` zenith floor `(0.08,0.14,0.32)×horizon`, `:107` below-horizon `×0.12` — none of which appear in the authored curve or preset. Domain-04's "exist and are unsampled" claim is correct on both halves. |
| 4 | UMG slot anchors (HUD / main menu / lobby) | `BPUI_HUD` (CanvasPanelSlots), `BPUI_MainMenu` (Overlay/VerticalBox slots — **no** CanvasPanel), `BPUI_MissionLobby` (Border/Box slots — **no** CanvasPanel) | `cue4b/TAT_Content_UI_HUD_BPUI_HUD.json` (21 `CanvasPanelSlot` exports decoded individually; full table in `logs/hud_slots.txt`); `cue4b/…BPUI_MainMenu.json` (9 slots); `cue4b/…BPUI_MissionLobby.json` (60 slots) | HUD authored layout (parent → content: Min/Max anchors, offsets L/T/R/B, bAutoSize): `CanvasPanel_0→SafeZone_146` full-rect; `ContentPanel→NonSpectatorUI/SpectatorUI` full; `ContentPanel→BPUI_Notification` MinMax(0.5,0)-(0.5,0), offsets T500/R700/B60; `GameplayAbilitiesPanel→BPUI_ThiefVisionIndicator` offsets L184/T192/R250/B32 (default anchors 0,0); `InteractionPromptPanel→BPUI_Hud_InteractPrompt` anchor (0.5,0.5), T100/R800, AutoSize; `NonSpectatorUI→ObjectivesBox` L96/T250/B375 AutoSize; `…→HUDIndicatorContainer` anchor (0.5,1.0), T−488 AutoSize; `…→CurrentToolGroup` anchor (1,1), L−64/T−64 AutoSize; `…→BPUI_AttributeBarPanel` L64/T32/R1024 AutoSize; `…→BPUI_AllRemotePlayersStatuses` anchor (1,0), L−50/T50 AutoSize; `…→HorizontalBox_0` anchor (0,1), L72/T−70/R636.6/B222.3 AutoSize; `…→BPUI_Reticle` anchor (0.5,0.5) AutoSize; `…→VerticalBox_2` anchor (0,1), L72/T−327 AutoSize; `…→BPUI_UniversalStealthBall` anchor (0.5,1.0), T−50/R200/B200, ZOrder −1; `…→ToastAndCompass` anchor (0.5,0), T75/R2000/B500; `SpectatorUI→BPUI_SpectatorFollowedPlayerInfo` anchor (0,1), L64/T−64 AutoSize. MainMenu has **no canvas**: `MenuBox` sits in `Overlay_89` slot `HAlign_Right/VAlign_Center`, Padding R256; buttons stack in `VerticalBox` (`ButtonsBox`) with 16 px top/bottom padding per slot. MissionLobby likewise has no CanvasPanelSlot (Border/Box/Overlay slots; e.g. `HeaderBackground_1` BorderSlot padding L40/T10/R30/B10 centered). | **CONFIRMED** (authored anchors exist and are now decoded per-widget — closes domain-02's "counted, not decoded" gap for HUD; main-menu/lobby canvas premise **REFUTED**: they are box/overlay layouts, so there are no canvas anchors to port) | port `hud.gd` builds its own `PRESET_*` anchors + pixel offsets (`hud.gd:1156+`, e.g. clue toast `(-280, 56)`); none of the authored offsets above appear — UNVERIFIED→invented per domain-02 stands, now with an authored reference table to reconcile against |
| 5 | Door swing angle/duration | `BP_SwingingDoor` (Blueprint layer) + native parent `ATATSwingingDoor` (`/Script/TAT`) | `cue4b/TAT_Content_Gameplay_Interactables_Doors_BP_SwingingDoor.json`; `tools/ue4ss/output/CXXHeaderDump/TAT.hpp:6181` | Blueprint bytecode contains **zero** float constants and no swing math (103 ubergraph stmts: only lock/variation/visuals); the only timeline is `Shake Mesh` (`TimelineLength` **0.75**, `CurveFloat_0` keys 1.0→0.0 over 0.75 s) — the lock-shake domain-07 already identified. Swing itself is native: `ATATSwingingDoor` fields `float _closedAngle; _openFrontAngle; _openBackAngle; _secondaryAngleOffset; _swingDuration; _brokenSwingSpeedMultiplier; FVector _frontDirection; EAxis _swingAxis` (`TAT.hpp` offsets 0x0498–0x04C8). The BP CDO serialises **none** of them (delta-vs-archetype dump; absent = inherit native default), and no other extracted JSON in the tree contains them (`grep swingDuration\|closedAngle` over `extracted/json/` = no hits). Defaults live in the native C++ constructor inside `TAT-Win64-Shipping.exe` — not readable from cooked assets. | **STILL UNVERIFIED** — honestly negative: authored angle/duration are native-side and absent from every cooked package; the 0.75 s timeline is shake, not swing. Port values can neither be confirmed nor refuted from assets. | `swinging_door.gd:30-33` `OPEN_YAW_RAD = PI*0.5` (90°), `SWING_SEC = 0.4`; `lockable_door.gd:276,317,330` 88°/0.35 s. Both remain invented (`interactables.json` door `open_duration_s/close_duration_s = null` corroborates the gap). Next route if needed: timing KF door footage (domain-07's suggestion) or Ghidra on the native constructor — out of static-asset scope |
| 6a | Smoke cloud extent | `BP_SmokeBomb_WorldActor` CDO components (`BoxTrigger`, `VisBlocker`, `PointLight`, decal/niagara timelines) | `cue4b/TAT_Content_Gameplay_Tools_Bombs_SmokeBomb_BP_SmokeBomb_WorldActor.json` | `BoxTrigger.BoxExtent = (250, 250, 200)` cm (OverlapOnlyPawn) — the GE application volume. `VisBlocker.BoxExtent = (80, 80, 80)` at Z+30 (nav obstacle, `bDynamicObstacle=true`). `PointLight`: AttenuationRadius 500, SoftSourceRadius 800, Intensity 200, Z+130. `InitialLifeSpan = 25.0`. `OriginalExtents` CDO `(0,0,0)` (runtime-filled). Timelines: `DecalFadeIn` 0.3 s, `LightIntensity_FadeInOut` 11.0 s. `GetAdjustedPlacementExtentConstraints` derives `MaxHeight = 2×BoxExtent.Z` (=400), `MaxHalfExtents2D = BoxExtent.X` (=250), trace profile `AOE` — consistent with the (250,250,200) authored box. `EffectsToApply = [GE_InSmoke, GE_InSmoke_Bamboozled, GE_DamageOverTime_SmokeBomb]`; `GE_InSmoke_Duration` magnitude **2.0 s** (`HasDuration`). | **CONFIRMED** — authored cloud box is 250×250×200 cm = 2.5×2.5×2.0 m half-extent box; GE duration 2.0 s | port fallback cloud `Vector3(2.5, 2.0, 2.5)` (`smoke_projectile.gd:162`, `mission_controller.gd:6337` `SMOKE_HALF_EXTENTS`) — numbers coincidentally match the authored box **transposed** (Y/Z swapped: authored half-extents (2.5, 2.5, 2.0) m vs port (2.5, 2.0, 2.5)); and the port never applies the GE duration/EffectsToApply path (spawned via level spawner, domain-05 NOT INSPECTED) |
| 6b | Smoke detonation noise radius | `BP_SmokeBomb_WorldActor` + `BP_Projectile_SmokeBomb` (+ parent `BP_TATProjectile`) bytecode & CDOs | same JSONs; `cue4b/…BP_TATProjectile.json` | **No noise emission exists in the authored assets.** Full-text search of both world-actor and projectile bytecode (incl. parent `BP_TATProjectile` ubergraph): zero `*Noise*` calls, zero loudness/radius constants tied to detonation; the only `EX_DoubleConst=2.0` sites are extent math (`SetBoxExtent`×2, `SetRelativeScale3D`×2, constraints `2×Z`). Corroboration: `hearing.json` has no smoke row (machine-checked) and `hearing_data.gd:113,116-118` already classifies `"smoke"` as `LEGACY_TAGS` with "no authored hearing row". Authored smoke is silent; perception effect is the vision-blocking cloud + `Status.InSmoke` GE, not an acoustic stimulus. | **REFUTED** — there is no authored detonation noise radius to source; the port's 7.0 m is invented with no authored counterpart (not merely unsourced) | `smoke_projectile.gd:166` `emit_noise(…, 7.0, …, "smoke")`; also `thief_character.gd:4035` `NoiseBus.emit_noise(…, 7.0, …, "smoke")`. Both should be removed or relabelled EXPANSION, per the "spy smoke is silent" authored model |
| 7 | Turret projectile lifetimes | `BP_Projectile_SecurityTurret` CDO (inherits `BP_TATProjectile`) | `cue4b/…BP_Projectile_SecurityTurret.json` (9 exports); parent `cue4b/…BP_TATProjectile.json` | Turret CDO: `DestroySeconds = 2.0`, `StuckToWallSeconds = 2.0`, `Damage.DamageAmount = 10.0`, `AudioWhizby = Play_Weapon_Crossbow_Whizby`, `InitialLifeSpan = 30.0`. Parent defaults differ (Destroy 5.0 / Stuck 30.0 / InitialLifeSpan 10.0), so the turret values are deliberate per-class overrides. Bytecode confirms semantics: `BP_TATProjectile.PostHitNonPawn` arms `K2_SetTimerDelegate(DoDestroy, StuckToWallSeconds)` (non-pawn hit → bolt sticks, then destroys after 2.0 s); ubergraph stmt 75 arms the `DestroySeconds` timer. Domain-06's quoted 2.0/2.0 are exactly right. | **CONFIRMED** | `turret_projectile.gd` frees instantly on any hit (`_impact` → `queue_free()`, `:300`-area) with a single `_ttl = 30.0` (`:41`) and no stuck-bolt persistence, no `DestroySeconds` (2.0) in-flight despawn distinct from TTL, and no whizby cue — domain-06 P2 row stands verbatim |

## Bonus settlements from the same extracts (blocker 8)

| Item | Source | Value | Verdict note |
|---|---|---|---|
| `BP_TATProjectile` base lifetimes | parent CDO (above) | Destroy 5.0 / Stuck 30.0 / `DestroyOnImpact=true` / `ShouldStickToWalls=true` / `InitialLifeSpan=10.0` | Contrast confirms turret (2.0/2.0) and smoke projectile (0.5/0.5, `DestroyOnImpact=false`, `ShouldStickToWalls=false` per `BP_Projectile_SmokeBomb` CDO) are intentional per-class overrides, not dump noise. Port smoke constants (0.5 s) already match authored. |
| `GE_InSmoke_Duration` | CDO | 2.0 s `HasDuration`, grants `Status.InSmoke` | Gives domain-05 a concrete authored number for the in-smoke effect window; `GE_InSmoke` itself is `Infinite` with premature-expiration → `GE_InSmoke_Duration` (2 s tail). |
| Turret `bToggleLight` CDO | `BP_SecurityTurret` Default__ | `true` | The lamp actually toggles; port's steady-vs-flicker branch shape mirrors this, only the period/dim values were invented. |
| `GA_Traversal_Dodge` other authored fields | CDO | `DodgeDuration=0.3`, `BackstepDuration=0.2`, `DodgeDistanceClientErrorTolerance=100.0`, montage table L/R/F/B | Free context for domain-05 dodge work; no port action implied. |
| Sky preset companions | Gloomy/HeavyRain CDOs | `Horizon color=(0, 0.058824, 0.121569)` (`004462`), `Zenith Color=(0, 0.078431, 0.305882)` (`004F96`), Gloomy `Moon Size=14.141048`, `Sun/Moon height=0.307198`, `Position=-0.584992` | Quoted because domain-04 flagged these preset fields as dropped by `parse_weather.py`; they are present in the CDOs (`extracted/json/Art/Environment/Weather/BP_WeatherPreset_Gloomy.json`) if the producer is fixed. |

## Remaining blockers + why

1. **Door swing angle/duration (#5) — STILL UNVERIFIED.** The authored
   values (`_closedAngle`, `_openFrontAngle`, `_openBackAngle`,
   `_swingDuration`, `_brokenSwingSpeedMultiplier`) are native C++ fields
   on `ATATSwingingDoor` (`/Script/TAT`). Cooked Blueprint packages
   serialise only deltas against the archetype, so they are absent from
   `BP_SwingingDoor` and every other extracted JSON; `retoc` legacy
   `.uexp` strings likewise contain no swing constants (full-text greps
   negative). Settling this needs either KF footage timing (domain-07's
   route) or native disassembly of the constructor defaults in
   `TAT-Win64-Shipping.exe` (Ghidra, Tier-2 — explicitly out of scope for
   this static-asset pass). Until then both port door classes keep their
   invented 90°/0.4 s and 88°/0.35 s, and the two-class disagreement stands.
2. **Smoke projectile body constants (domain-05 row, adjacent to #6)** —
   angular velocity (6,2,4), mass 0.5, sphere radius 0.08: `SphereComp`
   on `BP_Projectile_SmokeBomb` serialises only `OnComponentHit` (default
   sphere radius is a native/component default, not in the CDO delta), so
   the radius remains unsourced from assets. Cheap follow-up if wanted:
   the component template inside the SCS (`ProjectileComp`/`SphereComp`
   GEN_VARIABLE exports) — checked here for the turret projectile (only
   `MaxSpeed`/`OnComponentHit` serialised), same shape expected for smoke.
3. **Climb stamina SetByCaller (#2d)** — `GE_ConsumeStamina_Climbing` is
   `SetByCaller`; the caller value is supplied by native climb code at
   runtime and exists nowhere in cooked data. Unresolvable statically;
   `CT_StaminaSystem` Climb rows are both 0.0, which suggests (but does
   not prove) a zero authored cost.
4. **HUD layout reconciliation (#4)** — the authored table above settles
   *what* the layout is; folding it into `hud.gd`'s preset/offset code is
   port work (domain-02's rows), not RE. MainMenu/MissionLobby have no
   canvas slots to reconcile — their port layouts should be judged
   against the box/overlay slot data extracted here instead.
5. **Turret per-state colours in port (#1b)** — authored colours are now
   known (green/amber/red/black per state). The port's single crimson +
   0.35 dim is refuted; adopting the authored table is a consumer fix.

### Honest negative results (attempted, nothing found)

- `GA_Dodge` as named in the brief does not exist; the dodge ability is
  `GA_Traversal_Dodge` (`/Game/Gameplay/Traversal/Dodge/`). Searched the
  full 19,223-entry retoc index: `GA_Dodge` = 0 hits, `TurretProjectile`
  = 0 hits (authored name is `BP_Projectile_SecurityTurret`).
- No `SetByCaller` stamina magnitudes anywhere in the three GA CDOs
  (dodge/blackjack are curve-scaled GE costs; dash has no cost GE).
- No noise/loudness constants of any kind in `BP_SmokeBomb_WorldActor`,
  `BP_Projectile_SmokeBomb`, or their parent `BP_TATProjectile`.
- No swing angle/duration floats in `BP_SwingingDoor` bytecode (0 float
  constants in 103 ubergraph statements) or in any per-instance door data
  under `extracted/json/`.
- `MI_Sky_Base`/`MI_Sky_HeavyRain` carry no gradient/falloff parameters
  (only the two overrides listed in #3b) — anyone looking for the sky
  values in the MIs will not find them; they live on the preset CDO +
  `RefreshMaterial` bytecode.
- `BPUI_MainMenu` and `BPUI_MissionLobby` contain zero `CanvasPanelSlot`
  exports (9 and 60 slots respectively, all Overlay/Box/Border).

## Native FOVBoost + replication defaults

Tier-2 native RE pass (static extraction only, no injection, no Ghidra launch,
no `make`/Godot/gates, no game code edited). Target binary is byte-identical to
the door pass target (SHA-256
`a774ee8f728c99e68384612307cfbc87d911cafe0cff61a90605849054a65164`, re-verified
below), so the door pass artifacts (`/tmp/tat2_re_tools/ghidra_door/logs/`)
were reused read-only. Scratch: `/tmp/tat2_re_tools/native_fov/logs/`.
Method follows `appendix_native_door.md` (class-name string → registration
stub → constructor immediates; radare2 `pd` + Python byte scans).

### Native `UOSECameraModifier_VelocityFOV` defaults — CONFIRMED

Class layout (`tools/ue4ss/output/CXXHeaderDump/OSECore.hpp:3015-3023`,
`FOSEFieldOfViewBoost` at `:442-451`): `FOVBoostSettings` at `+0x80` (size
`0x18`: `Enabled` bool `+0x00`, `amount` float `+0x04`, `VelocityMin`
`+0x08`, `VelocityMax` `+0x0C`, `VelocityRamp` `+0x10`,
`InterpolationSpeed` `+0x14`), `CurrentFOVBoost` `+0x98`,
`CurrentOffsetDist` `+0x9C` — the exact offsets the constructor writes.

The class-registration stub at `0x1447882f0` (sole RIP-relative LEA to the
UTF-16 class name `OSECameraModifier_VelocityFOV` @ `0x147dc5f1a`; instance
size `0xA0`) passes the constructor thunk `0x14478d060` in its
`[r11-0x30]` slot (the `SuperStruct`/alloc slots are `0x1447862f0`
(`OSECameraModifier`) and `0x1447b7d20` wraps the stub for the subclass
registration). The constructor writes the following immediates to
`this` (`rbx`):

```
0x14478d07e  lea rax, [0x147ddebb0]              ; vtable
0x14478d089  mov qword [rbx], rax
0x14478d08e  mov dword [rbx + 0x9c], eax        ; CurrentOffsetDist = 0.0 (eax zeroed)
0x14478d094  mov byte  [rbx + 0x80], 1          ; Enabled = true
0x14478d09b  mov dword [rbx + 0x84], 0x40a00000 ; amount            = 5.0
0x14478d0a5  mov dword [rbx + 0x88], 0x43480000 ; VelocityMin       = 200.0
0x14478d0af  mov dword [rbx + 0x8c], 0x442f0000 ; VelocityMax       = 700.0
0x14478d0b9  mov dword [rbx + 0x90], 0x3fc00000 ; VelocityRamp      = 1.5
0x14478d0c3  mov qword [rbx + 0x94], 0x41200000 ; InterpolationSpeed= 10.0, CurrentFOVBoost(+0x98)=0.0
```

| Field (class offset, struct offset) | Native constructor default |
|---|---|
| `Enabled` (`+0x80`, `+0x00`) | **true** (`mov byte …, 1`) |
| `amount` (`+0x84`, `+0x04`) | **5.0** (`0x40a00000`) |
| `VelocityMin` (`+0x88`, `+0x08`) | **200.0** cm/s (`0x43480000`) |
| `VelocityMax` (`+0x8C`, `+0x0C`) | **700.0** cm/s (`0x442f0000`) |
| `VelocityRamp` (`+0x90`, `+0x10`) | **1.5** (`0x3fc00000`) |
| `InterpolationSpeed` (`+0x94`, `+0x14`) | **10.0** (`0x41200000`) |
| `CurrentFOVBoost` (`+0x98`), `CurrentOffsetDist` (`+0x9C`) | **0.0** (zero stores) |

Independent corroboration (two further emission sites writing the identical
immediate set to struct-relative offsets, proving these are the struct's
authored defaults and not a copy artifact):

- `0x144781ee0` (struct-init helper): `mov byte [rdx], 1`;
  `[rdx+4]=0x40a00000`, `[rdx+8]=0x43480000`, `[rdx+0xC]=0x442f0000`,
  `[rdx+0x10]=0x3fc00000`, `[rdx+0x14]=0x41200000`; preceded by
  `mov word [rdx+1], ax` / `mov byte [rdx+3], al` (zeroing the
  `amount` padding bytes `+1..+3`).
- `0x144781f10` (same helper, single-field variant): identical five float
  immediates, `Enabled` byte `1` first.

Descriptor cross-check (`FPropertyParams`, stride-compatible with the door
pass layout; offset-hi16 at `+0x30`): `Enabled` desc `0x147db37d0`
(flags `0x0010000000010015`, off `0x0`), `Amount` desc `0x147db3850`
(off `0x4` — note the header dump spells it `amount`; the binary string is
`Amount`), `VelocityMin` desc `0x147db38a0` (off `0x8`), `VelocityMax`
desc `0x147db38d8` (off `0xC`), `VelocityRamp` desc `0x147db3910`
(off `0x10`), `InterpolationSpeed` desc `0x147db3948` (off `0x14`), all
flags `0x0010000000010015` (bits 0,2,4,16,52 = Edit/BlueprintVisible/
BlueprintReadOnly/DuplicateTransient/… — **no Net bit**). The struct member
pointer array at `0x147db3980` lists exactly these six descriptors in order.
`CurrentOffsetDist` desc `0x147dc6008` (flags `0x0020080000000000`, off
`0x9C`) and `CurrentFOVBoost` desc `0x147db6768` (flags
`0x0010000000000082`, off `0x98` in the sibling registration) confirm the
runtime fields. The class field `FOVBoostSettings` desc (flags
`0x0010000008000182`, i.e. a Param/OutParam-shaped struct-property
descriptor, off `0x80`) appears at `0x147db5be0`/`0x147db6640`/`0x147db6eb0`
(three registrations of the same struct property).

Effective shipped values: the Blueprint child `BP_CameraModifier_VelocityFOV`
CDO serialises exactly one delta, `FOVBoostSettings.VelocityMin = 350.0`
(`vfov_dump`, re-read live), over the native defaults above. So the class
players actually run is `Enabled=true, amount=5.0, VelocityMin=350,
VelocityMax=700, VelocityRamp=1.5, InterpolationSpeed=10`. `BP_TATPlayerCharacter`
wires it via `CameraModifierClass = BP_CameraModifier_VelocityFOV_C`
(CDO, `vfov_dump` export 3).

Census honesty: a whole-`.text` byte scan for `mov [reg+0x80..0x9C], imm`
immediate stores yields 2,578 raw hits and 117 proximity clusters; the bar
for the values above is not cluster uniqueness but the registration chain
(UTF-16 name → stub `0x1447882f0` → `[r11-0x30]` ctor slot `0x14478d060` →
vtable `0x147ddebb0` installed in the same function, size `0xA0` matching
`TAT.hpp`/`OSECore.hpp`). Other 4+-offset clusters in `.text` are unrelated
structs (different base registers/offsets/names) and were spot-checked as
such. The identification is over-determined in the same way as the door
constructor.

### Port cross-check (recorded, not applied — this pass edits no game code)

Port today (`game/src/player/thief_character.gd:148,2182-2184`):
`CAMERA_FOV_SPRINT = CAMERA_FOV + 4.0` applied as a binary gate
(`is_sprinting ? base+4 : base`) with `lerpf(..., delta * 8.0)`.

- **Peak magnitude is plausible, shape is not.** Authored `amount=5.0`
  is the boost magnitude at `VelocityMax`; the port's `+4.0` sits inside
  the authored envelope but compresses a velocity ramp into a step.
  Authored behaviour (from the field names + thresholds, math itself
  not disassembled — see honest negatives): boost is zero below
  `VelocityMin=350 cm/s` (3.5 m/s), grows across `350→700 cm/s`, and is
  scaled by `VelocityRamp=1.5`. At the port's own speeds
  (`walk_speed=3.6 m/s` `:276`, `sprint_speed=5.4 m/s` `:277`) authored
  boost is ~0 at walk (3.6 m/s is 10 cm/s past the gate) and roughly
  half-scale at sprint — i.e. the port's "nothing at walk, full +4 at
  sprint" overstates the sprint step and misses the walk-speed creep.
  `700 cm/s` (7 m/s) exceeds port sprint speed, so authored peak is
  reachable only transiently (dash/fall/mantle velocity, which is
  camera velocity, not ground sprint speed) — the port's steady +4 at
  sprint is therefore above the authored steady-state sprint value
  under any monotone ramp reading. Exact factorisation of
  `amount`/`VelocityRamp` (additive vs multiplier, degrees vs FOV
  fraction) was **not** recovered in this pass.
- **Interpolation**: authored `InterpolationSpeed=10.0` vs port
  `delta * 8.0` lerp — same order of magnitude (port ~20% slower,
  linear-delta vs authored smoothing, frame-rate behaviour differs).
  The port's `8.0` is a reasonable stand-in; `10.0` is the authored
  constant.
- **Units caveat**: `amount`'s unit (degrees added to FOV vs a
  multiplier/fraction) is not settled by the constructor. Do not port
  `5.0` as "5 degrees" without the runtime math (next step below).

### Player-pawn replication — authored set (native chain + Blueprint layer)

**Blueprint layer contributes zero replicated properties.** `BP_TATPlayerCharacter_C`
(`TAT_Content_Core_BP_TATPlayerCharacter.json`, export 1) declares exactly
five `ChildProperties`, none carrying a Net flag (CUE4Parse `PropertyFlags`
strings; `grep` count for `Net`/`RepNotify`/`bReplicates` in the whole dump
= 0):

| Property | Type | PropertyFlags |
|---|---|---|
| `UberGraphFrame` | StructProperty | Transient \| DuplicateTransient |
| `Small_FillLight` | ObjectProperty | BlueprintVisible \| InstancedReference \| NonTransactional |
| `BP_MagicTrailComponent` | ObjectProperty | BlueprintVisible \| InstancedReference \| NonTransactional |
| `AIPerceptionStimuliSource` | ObjectProperty | BlueprintVisible \| InstancedReference \| NonTransactional |
| `Event_OnHealthChanged` | MulticastInlineDelegateProperty | Edit \| BlueprintVisible \| DisableEditOnInstance \| BlueprintAssignable \| BlueprintCallable |

`CLASS_ReplicationDataIsSetUp` on the Blueprint class is engine bookkeeping
(the class's replication data was built at load), not evidence of
Blueprint-declared replicated variables. All pawn replication is native.

**Native `GetLifetimeReplicatedProps` chain** (recovered by vtable diffing:
slot **64** (`+0x200`) is the lifetime-props virtual; the three relevant
vtables — `AOSEPlayerCharacter` `0x147e33088`, `ATATCharacterBase`
`0x14812b858`, `ATATCharacter` `0x1481ecc60` — differ from their parents in
exactly the override slots expected, and only slot 64's implementations
call the DOREPLIFETIME helpers):

- Helpers: `0x143e213c0` (by-`FProperty*`, copies a 0x18-byte
  `FLifetimeProperty` from the caller's stack struct), `0x143e212b0`
  (by-name + condition struct), `0x143e04370` (by-class, resolves the
  property internally). The repeated `call 0x141128720` + `call 0x142d41eb0`
  pairs are `FName`-to-property resolution. `DOREPLIFETIME` as a string does
  not exist in the binary (0 hits); `GetLifetimeReplicatedProps` exists only
  as two UTF-16 doc strings (`0x14704236c`, `0x147a235ee`) with no pointer
  refs — the registration is purely code-driven, as expected.
- Condition encoding is reported **raw**: every registration builds a stack
  `FLifetimeProperty` whose first qword is `4` (the five `AOSEPlayerCharacter`
  movement-state fields, `bExtending…`/`bContracting…`), `2`
  (`_respawnPointActor`-family in `ATATCharacter`), or `3` (the
  `Remote*Rotation`/`_ragdollParams`/`_distanceConstraint` group, stored in
  a separate slot), with the byte at `+8` = 0 and the qword at `+0x10` = 0
  in every observed site. Mapping those raw qwords to `ELifetimeCondition`
  names (the `COND_*` string table order suggests `0=None, 1=InitialOnly,
  2=OwnerOnly, 3=SkipOwner, 4=SimulatedOnly, …`) is **not** asserted here:
  without the `FLifetimeProperty` header the `[+0]` dword cannot be
  distinguished from a RepIndex/flags packing. A reflection/runtime dump
  (below) settles it.

Authored replicated fields by registering function (Super called first in
each):

| Registering function | Fields registered |
|---|---|
| `0x1434dde70` (engine/`ACharacter` level of the chain; Super of `AOSEPlayerCharacter`) | `JumpMaxHoldTime`, `JumpMaxCount`, `RepRootMotion`, … (engine set, truncated here) |
| `0x143b3c0b0` (Super of `ATATCharacter`; via its parent chain) | `TargetViewRotation`, `SpawnLocation` |
| `0x1447a2230` — `AOSEPlayerCharacter::GetLifetimeReplicatedProps` (slot 64 of `0x147e33088`) | `_isScrambling`, `_isWallClimbing`, `bIsSprinting`, `_mantleState`, `_ledgeState`, `RemoteBaseAimRotation`, `RemoteViewRotation`, `_ragdollParams`, `_distanceConstraint`, `bExtendingDistanceConstraint`, `bContractingDistanceConstraint`, `AbilitySystemComponent`, `BaseAttributeSet` (the last two registered in both branches of a `byte [this+0xA28]` test — by-name in one, by-class in the other; unconditional overall) |
| `0x144f99660` — `ATATCharacterBase::GetLifetimeReplicatedProps` (slot 64 of `0x14812b858`) | `ItemInventoryComponent` (unconditional; the `byte [this+0xCB8]` = `bCreatedStaticItemInventoryComponent` branch only selects the params shape), `_individualAttitudes`, `_unconsciousEffectInfo`, `_escalationState`, `_pickpocketableComponent` |
| `0x1450b3f40` — `ATATCharacter::GetLifetimeReplicatedProps` (slot 64 of `0x1481ecc60`) | `_thiefVisionIndicators`, `_respawnPointActor`, `_currentRespawnAreaOverlapVolumes`, `_aiDetectedInCurrentBestRespawnArea` |

Descriptor-flag cross-check (calibrated in-binary: `ReplicatedMovement`
desc `0x1477b5db0` flags `0x0040040100010021` has bit 5 set; bit 5 =
`CPF_Net`):

- `CPF_Net` true on the pawn chain: `_cachedPlayerStateTeam` (`0x1481d5bc0`,
  flags `0x0040000000000020`, off `0x1150`), `_individualAttitudes`
  (`0x148108520`, off `0xC98`), `ItemInventoryComponent` (`0x1481085a0`,
  off `0xCB0`; a second non-Net `_tatItemInventory` pointer at off `0x1120`
  also exists on `ATATCharacter` — distinct members, do not conflate).
  `_currentOutfitLoadout` is Net-flagged with a RepNotify pointer
  (`_OnRep_CurrentOutfitLoadout`) but its offset `0x608` is in
  `ATATPlayerState` range, not `ATATCharacter` (`0xEC8+`) — PlayerState
  replication, correctly excluded from the pawn set.
- **Honest negative / blocker**: `_authorityViewingActors` (`0x1481d5a30`,
  flags bits [13,54], offset `0x1128`, RepNotify pointer null) has **no**
  Net bit, yet a `_OnRep_ViewingActors` handler exists
  (`_OnRep_ViewingActors` function string; `ATATCharacter` declares
  `_OnRep_ViewingActors()` in the header dump). Its DOREPLIFETIME site was
  **not located** — the name string (`0x1481d6958`) has zero RIP-relative
  LEA hits, and neither do `_cachedPlayerStateTeam` (`0x1481d69e8`) or
  `_OnRep_ViewingActors` (`0x1481e5118`), while every located registration
  above uses a direct LEA. The descriptor alone would therefore falsely
  exclude `_authorityViewingActors`; replication there must come from a
  by-name/by-property path this pass did not pin down. Same caveat for
  `_cachedPlayerStateTeam`'s registration site (descriptor proves Net;
  registration call site not found).
- `BP_CameraModifier_VelocityFOV` also carries
  `CLASS_ReplicationDataIsSetUp` (engine bookkeeping, same reading as the
  pawn). Its `CurrentFOVBoost` descriptor flags
  `0x0010000000000082` (bits [1,7,52]) are the function-param shape, not
  actor replication — the modifier holds purely local camera state.

What settles the remainder: (1) a runtime reflection dump of the built
`RepIndex`/`FLifetimeProperty` arrays for `PlayerCharacter` (condition +
RepNotify per property, including the two unlocated sites above); and
(2) for FOV, decompiling the `UpdateFieldOfViewBoost` /
`UpdateFieldOfViewBoostForCamera` native bodies (their exec stubs at
`0x144782990`/`0x144782a20` are lazy-init thunks; the bodies were not
located in this pass) to fix `amount` units and the ramp formula.

### Honest negatives (this pass)

- `UpdateFieldOfViewBoost` runtime math, `amount` units, and the
  `VelocityRamp` application formula: **not recovered** (defaults and
  thresholds only).
- `ELifetimeCondition` names for the raw `2/3/4` qwords: **not asserted**
  (no `FLifetimeProperty` header consulted; ordinal reading flagged as
  hypothesis only).
- DOREPLIFETIME sites for `_authorityViewingActors` and
  `_cachedPlayerStateTeam`: **not located** (zero LEA hits to their name
  strings; see blocker above).
- Engine-level sets (`ACharacter`, `ACharacterMovement`,
  `AOSECharacterBase` bodies above the observed Super calls) enumerated
  only as far as the observed heads; not exhaustively walked.
- Ghidra was **not launched** (brief constraint; door-pass project left
  untouched). One `r2 pd` start at `0x14480ea10` landed mid-instruction
  and produced garbage lines; recovered by re-disassembling from the
  function entry `0x14480ea00` — no values rest on the misaligned dump.

### Method log

All commands run on this host, 2026-12-09. Scratch only under
`/tmp/tat2_re_tools/native_fov/logs/`; the only repo file touched is this
appendix section. `EXE` below =
`~/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`.

1. **Baseline read** — `appendix_native_door.md` (door method, PE layout,
   SHA), `OSECore.hpp:442,3003-3023` (struct/class layout),
   `thief_character.gd:148,2182-2184` (port values), `vfov_dump` BP JSONs.
   `sha256sum "$EXE"` → exit 0,
   `a774ee8f…a65164` (matches door pass) →
   `logs/exe_sha256.txt`.
2. **Strings reuse** — door `strings_all.txt` (1,991,856 lines) reused
   read-only (same SHA). `grep`-equivalents in Python: `FOVBoostSettings`
   3 hits, `VelocityMin/Max/Ramp` 1/1/1, `GetLifetimeReplicatedProps`
   ASCII 0 / UTF-16 2 (doc strings only), `DOREPLIFETIME` 0.
   `logs/rep_strings_scan.txt`, `logs/rep_utf16_lifetime.txt`.
3. **Descriptor walks (Python)** — PE section map (ImageBase
   `0x140000000`; `.text` VA `0x140001000` raw `0x600`; `.rdata` VA
   `0x146fa2000` raw `0x6fa1400`); absolute-64 pointer refs to each name
   string; `FPropertyParams` dumps (name/flags/`+0x30` offset-hi16).
   Struct member array walked at `0x147db3980` (Enabled→Amount→
   VelocityMin→VelocityMax→VelocityRamp→InterpolationSpeed).
   `logs/fov_descriptors.txt`, `logs/fov_fieldparams.txt`,
   `logs/struct_array_walk.txt`.
4. **Constructor hunt** — RIP-relative LEA scan (`48 8D`, ModRM `mod=00,
   rm=101`) for UTF-16 `OSECameraModifier_VelocityFOV` (`0x147dc5f1a`):
   exactly 1 hit @ `0x144788336`. `r2 -q -c 's 0x144788200; pd 220'` →
   exit 0 (registration stub `0x1447882f0`, ctor slot `0x14478d060`).
   `r2 -q -c 's 0x14478d060; pd 40'` → exit 0 (immediates above).
   `logs/ctor_xref_scan.txt`, `logs/r2_classreg_ctx.txt`,
   `logs/r2_ctor_fovboost.txt`, `logs/r2_ctor_candidates.txt`.
5. **Census** — Python scan for `C7 8x`/ `48 C7 8x` immediate stores to
   offsets `0x84…0x9C`: 2,578 events, 117 clusters; linked ctor is the
   only cluster reached from the registration stub.
   `logs/store_census.txt` (188 KB).
6. **Struct-init corroboration** — `r2 -q -c 's 0x144781de0; pd 160'` →
   exit 0; helpers at `0x144781ee0`/`0x144781f10`.
   `logs/r2_impl_781de0.txt`.
7. **BP replication check** — Python `json` load of
   `TAT_Content_Core_BP_TATPlayerCharacter.json`: 37 exports, class
   `ChildProperties` = 5 (table above), string counts
   `Net=0, RepNotify=0, bReplicates=0`. Exit 0.
   `logs/bp_childprops.txt`, `logs/bp_net_scan.txt`.
8. **Native replication** — UTF-16 exact-name LEA scan (`TATCharacter` →
   `0x14509b266`, `TATCharacterBase` → `0x144f86d46`,
   `OSEPlayerCharacter` → `0x14480ea46`, `1P` → `0x144812596`);
   ctor-slot extraction; vtable slot diffs (300 slots × 3 vtables,
   slot 64 = lifetime props; `0x140f814e0` identified as `ret 0`
   no-op); `r2 pd` of slot-64 bodies (`0x1447a2230`, `0x144f99660`,
   `0x1450b3f40`) and DOREPLIFETIME helpers (`0x143e213c0`,
   `0x143e212b0`, `0x143e04370`). All `r2` exits 0.
   `logs/rep_getlifetime.txt`, `logs/rep_vtable_slots.txt`,
   `logs/rep_extended_scan.txt`, `logs/rep_override_heads.txt`,
   `logs/rep_slot64_full.txt`, `logs/rep_player_slot64_full.txt`,
   `logs/rep_tatchar_slot64.txt`, `logs/rep_handler_id.txt`,
   `logs/rep_atatchar_fields_full.txt`.
9. **Flag calibration** — `ReplicatedMovement`/`bReplicates`/
   `NetUpdateFrequency` descriptors read to fix bit 5 = `CPF_Net`;
   full `ATATCharacter` field sweep (51 names × all descriptors,
   Net-filtered). Exit 0. `logs/rep_flags_decode.txt`,
   `logs/rep_player_fields.txt`, `logs/rep_atat_fields.txt`.
10. **Port cross-check** — `grep`/`sed` reads of `thief_character.gd`
    lines 148, 276-277, 2182-2184 (no execution). Exit 0.
    `logs/port_crosscheck.txt`.

No Godot, `make`, or gate was run; the game tree was read-only.

### Replication verification addendum (primary evidence, orchestrator-run)

The three class lists above were re-derived from primary output, not summary alone:

- **AOSEPlayerCharacter** `GetLifetimeReplicatedProps` @ `0x1447a2230`
  (`native_fov/logs/rep_player_slot64_full.txt`, r2 `pd`): registers, in order,
  `_isScrambling, _isWallClimbing, bIsSprinting, _mantleState, _ledgeState`
  (name-LEA + cond qword 4), `RemoteBaseAimRotation, RemoteViewRotation,
  _ragdollParams, _distanceConstraint` (cond slot 3), `bExtending[Contracting]DistanceConstraint`
  (cond 4), `AbilitySystemComponent, BaseAttributeSet` (rebind-conditional pair).
- **Descriptor cross-check** (`rep_flags_decode.txt`): bit5 = CPF_Net, anchored on
  `ReplicatedMovement` (bit5 set) vs `NetUpdateFrequency` (unset).
- **The two previously-unresolved fields — settled by whole-.text LEA scan**
  (Python PE scan over `.text` raw bytes; control-validated):
  - Controls `bIsSprinting`/`_isScrambling`: exactly 2 name-LEA xrefs each
    (registration + static FName-pool init @ `0x1447bcda5`).
  - `_authorityViewingActors` (name VA `0x1481d6958`): **0 xrefs**; descriptors
    flags `0x0` / `0x0040000000002000` — no Net bit. **Not replicated**;
    `_OnRep_ViewingActors` handler is unreachable via replication.
  - `_cachedPlayerStateTeam` (name VA `0x1481d69e8`): **0 xrefs**; descriptor
    flags `0x0040000000000020` include bit5 (CPF_Net-marked) but no
    DOREPLIFETIME registration exists. **Marked, not replicated in practice.**
- Condition qwords (2/3/4) remain raw values; ELifetimeCondition naming is not
  asserted (matches `rep_cond_decode.txt` honesty note).

### FOVBoost ramp formula + units (recovered, orchestrator-run)

Bodies located via vtable `0x147ddebb0` slots 92/93 (`0x1447a9cc0` driver,
`0x1447a9be0` ramp helper) and interp helper `0x1447bae30`:

- Ramp (`0x1447a1b70`): `t = clamp01((vel − VelocityMin) / (VelocityMax − VelocityMin))`
  (settings-relative reads `[+8]`/`[+0xc]`), scaled by constant
  `[0x147105728]` = **π/4 (0.7853981852531433)**, curve call with exponent
  `[rbx+0x10]` (= VelocityRamp), result `× [rbx+4]` (= amount).
- Interp (`0x1447bae30`): `if (!Enabled) return 0`; `delta² < 1e-8`
  (`[0x146fef0a0]`) epsilon guard; else
  `current += clamp01(InterpolationSpeed × dt) × (target − current)`
  (struct-relative `[rcx+0x14]` = InterpolationSpeed).
- **`amount` units = degrees of FOV** (max +5° at ≥700 cm/s; at sprint
  540 cm/s: t=0.543, ^1.5≈0.40 → ≈+2.0°). Port's binary +4° sprint gate
  overstates steady-state sprint; authored interp 10.0 vs port lerp 8.0.
- Constructor re-verified in one view (`0x14478d060`): vtable store at
  `0x14478d089`, immediates `+0x84=0x40a00000 (5.0)`, `+0x88=0x43480000
  (200.0)`, `+0x8c=0x442f0000 (700.0)`, `+0x90=0x3fc00000 (1.5)`,
  `+0x94 qword 0x41200000 (10.0 + CurrentFOVBoost zero)`.

### ATATCharacterBase / ATATCharacter replication — primary disassembly (addendum 2)

Re-derived directly (r2 `pd`), matching the earlier summary exactly:

- `ATATCharacterBase::GetLifetimeReplicatedProps` @ `0x144f99660`: calls parent
  `0x1447a2230`, then registers `ItemInventoryComponent` (unconditional idiom),
  `_individualAttitudes` (cond qword 2), `_unconsciousEffectInfo`,
  `_escalationState`, `_pickpocketableComponent`, `ret` @ `0x144f99854`.
- `ATATCharacter::GetLifetimeReplicatedProps` @ `0x1450b3f40`: registers
  `_thiefVisionIndicators`, `_respawnPointActor`,
  `_currentRespawnAreaOverlapVolumes`, `_aiDetectedInCurrentBestRespawnArea`,
  `ret` @ `0x1450b40b7`. Next function (`_damageLog`…) is a different override.
- Whole-.text LEA scan (control-validated, 2 xrefs for registered controls):
  `_authorityViewingActors`/`_cachedPlayerStateTeam` — **0 xrefs** (see
  replication addendum above for verdicts).

### Stealth-ball Index selection formula (authored, from bytecode)

`BPUI_UniversalStealthBall` dumped via TatDump (`extracted/stealth_dump/`):
`SetStealthValue` = `EX_CallMath(KismetMathLibrary:Multiply_DoubleDouble,
StealthValue, NumTexturesInArray)` → cast → `SetMaterialParameter("Index", …)`.
Authored selection is **linear bucketing** `index = int(stealth × 21)`. The
port's nearest-measured-lit-fraction picker (`hud.gd:5404 gem_slice_for`) is
a different rule — a measured fidelity delta, now precisely characterized.
`_UpdateStealthValue` pulls the amount from a stealth interface (value
computation lives in the light/visibility system, domain 06).
