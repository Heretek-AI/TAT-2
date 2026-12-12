# Agent 032 — Noise bus, footstep/material noise, barks/triggers

Sources: ROSTER; `docs/loop/cycle5/r2wave/{INDEX,LEDGER}.md` + shards (no
shard tables the native hearing body; see `HEARINGLAW2.md`, `N1_NATIVE.md`);
`tools/ue4ss/output/CXXHeaderDump/TAT.hpp`; `extracted/json/AI/Data/`;
`game/data/generated/gameplay/hearing.json`; port `game/src/stealth/`,
`game/src/ai/{hearing_data,guard_ai,civilian_npc,reaction_roles,hearing_occlusion}.gd`.
Targeted r2 only (`timeout 120 r2 -q`, `pd`/`af` at cited VA; no `aaa`/`-w`/Ghidra).
Footage frames `/tmp/opencode/parity-audit/agent_032/f_{240,480,720,960,1200,1440,1680,1920,2160}.jpg`
+ `volumedetect` per 60 s segment (audibility proxy only — no transcription).

## Shipped model (authored)

- API: `UTATAISense_Hearing` (`TAT.hpp:8122-8130`): `NoiseEvents@0x78`,
  `SpeedOfSoundSq@0x88`, `ReportNoiseEventWithLoudness(WorldCtx,Tag,Loc,
  Instigator,suppressGlyphIndicator,Loudness)` `:8128`, `ReportNoiseEvent` `:8129`,
  `ResetGlobalStimIDForInstigator` `:8127`. Event struct `FTATAINoiseEvent`
  (`TAT.hpp:271-278`): `NoiseLocation@0x08, Loudness@0x20, Instigator@0x28, Tag@0x30`, 0x40 B.
- Stim table `FTATHearingEventStimSettings` (`TAT.hpp:1292-1304`): Tag, Severity,
  VolumeLevel (propagation), HeardBy, MaxRange, Inner/OuterInvestigationRange,
  Behaviors, QueryBitmask — **no Loudness field**. Client mirror:
  `ClientHearingStimTriggered(stimTag,Loudness)` (`TAT.hpp:13010`).
- `DT_HearingStimProperties`: **54 rows** (26 Heavy / 28 Light; 30 Short / 24 Long;
  bitmask 127×50, 30×2 footsteps, 62×1 panting, 86×1 phonograph; all 54
  `PropogateThroughOpenPortals`). Range 2.5 m (Takedown) … 100 m (GlassBreak).
  Footsteps: Walking 400 cm Light, Running 2000 cm Heavy.
- `DA_LoudnessModifiers` (`extracted/json/AI/Data/DA_LoudnessModifiers.json`):
  **22 physmat rows** — 0.0: Carpet, Foliage, Ivy, Grass, Dirt; 1.0: Lattice, Tile;
  1.5: the other 15 (BrokenGlass, ElectricalWire, Glass, GlassHorizontal,
  MetalPipe/Sheet/Thick/Vehicle/Grate, Puddle, WoodFloor/Object/Beam, Stone, GroundWet).
- Settings (`TAT.hpp:8136-8155`): `NoiseStimTraceChannel@0x130`,
  `DistanceMultiplierWhenPropagatingThroughClosedPortal@0x134` (value absent from
  both INIs — CDO-only, unrecovered). `SpeedOfSoundSq=0` live
  (`extracted/raw/TAT/Config/DefaultGame.ini:613`).
- Native (r2 this audit): stubs `ReportNoiseEvent@0x144f46920`,
  `ReportNoiseEventWithLoudness@0x144f46ad0` (registration table `0x1480ccb38`)
  converge on `0x144f38f20`; `pd 60 @0x144f38f20` shows the loudness gate
  `andps xmm0,[0x146fdc440]` (`0x144f38f59`) + `comiss xmm0,[0x146fef0a0]`
  + `jbe` early-out (`|loudness|<=1e-8`), matching `HEARINGLAW2.md:17-20`
  (enqueue-only into ring at `this+0x78`). Decay/travel law: **STILL_UNVERIFIED**
  (no `[reg+0x88]`/`[reg+0x134]` consumer harvested).

## Port bus + consumers (census)

`game/src/stealth/noise_bus.gd` (225 lines): dual signals `noise_emitted`
(legacy 4-arg) + `noise_record_emitted` (rich record: event_id, emitted_ms,
base/final loudness, gait, surface, surface_multiplier, stim_tag, stim).
`build_record` resolves stim via `HearingData` (`game/src/ai/hearing_data.gd`),
applies DA surface multiplier to loudness; gait from emitter
`is_sprinting/is_crouching` flags only (06-16; loudness bands removed).

- **Emitters: 35 `emit_noise` sites** — thief 5 (`footstep,disguise,dash,dodge,
  takedown`, `thief_character.gd:3421,5305,5998,6081,7455`); guard 6
  (`combat_hit`×3, `guard_alert`×2, `pickpocket`, `pickpocket_spotted`);
  civilian 2 (`npc_yelp,npc_call_help`); loot_container 5 (`break,lock,lockpick`×3);
  swinging_door 6 (`lock,door,lockpick_jammed,lockpick`×3 multiline);
  clue 1, street_car 1 (`car_alarm`), thrown_bottle 2 (`bottle`);
  alarm_eye 2 + security_turret 1 (authored `SecurityDevice.Alarm.Triggered`);
  noise_alarm 1, pressure_plate 1 (dynamic authored tag), gramophone 1
  (`audio_manager.gd:1324`, every 2.0 s while playing), HUD jam-fail 1.
- **Consumers (4):** `guard_ai.gd:607` (record → `_hear` `:2657`); `civilian_npc.gd:215`
  (record → Heavy+neutrals only `:767`); `audio_manager.gd:536` (legacy mirror,
  footstep/gramophone excluded `:3479`); `hud.gd:1410` (legacy, player-source
  only, arcs `:6825`).

## Findings

1. **Step model, not decay (STILL_UNVERIFIED).** For authored tags the emitter
   loudness is discarded for range: `radius=min(MaxRange×surface_mult,
   HearingRange×weather×perception)` (`guard_ai.gd:2696`); legacy tags use
   `min(loudness,HearingRange)` (`unknown_fallback_range`). No distance-decayed
   strength, no travel delay — explicitly flagged `noise_bus.gd:40-50`.
   Shipped in-range decay via `ClientHearingStimTriggered(tag,Loudness)` is undumped.
2. **Occlusion diverges from shipped form.** Port: binary ray/portal-box verdict
   (`hearing_occlusion.gd`, 285 portals) + closed-door block. Shipped:
   `PropogateThroughOpenPortals` room↔portal graph scaled by the unrecovered
   `+0x134` multiplier (sentinel `0.0` seam, `closed_portal_distance_multiplier`).
3. **Footstep/material.** Thief emits every 0.5/0.4/0.28 s (crouch/walk/sprint)
   at 1.5/3.5/8.0 m (`thief_character.gd:3421,3436-3441`) but authored range is
   gait-only: crouch→Walking 4 m (port decision — **no authored crouch row**,
   `hearing_data.gd:110-113`), walk→Walking 4 m, sprint→Running 20 m.
   Surface multiplier scales that radius: Carpet/Grass/Foliage/Ivy/Dirt ×0.0
   silences entirely; Stone/Wood/Metal ×1.5. Surface is resolved by a down-ray +
   name rules (`surface_resolver.gd`); the shipped mesh→physmat join is missing
   (06-59), unknown names fall back to Stone ×1.5 (known=false, counted), and
   4 no-DA-row physmats (Roofing/ShallowWater/Slime/ClimbablePipe) correctly get 1.0.
4. **Reachability: 15/54 authored rows reachable, 39 not.** Reachable: Takedown,
   ProjectileImpact, OpeningCreak, LockPicking.Picked/Jammed, Trap.NoiseAlarm,
   SecurityDevice.Alarm.Triggered, Combat.Hit, NPC.Yelp/CallForHelp, CarAlarm,
   BreakObject.Default, Device.Phonograph, Footstep.Walking/Running. Unreachable
   include GlassBreak (100 m), Combat.Block, FallingDamage, Landed,
   SprintingPanting, all Hotwire rows, Coughing rows, Misc.Loud/Quiet quad,
   Tool.* (DartLaunch, Firecracker L/H, GenericLaunch, JawTrap, RecallStone L/R,
   AntiStealth), Trap.* (Explosion/GasCloud/Glyph/Projectile.Spawn), Loot.TalkingLoot
   L/Dropped, ShareKnowledge, EnterExitHedge, SecretSwitch, CuckooClock, ImpactGeo,
   NPC.ThrowBody/GasCoughing, PendingDeletion, ProjectileImpact.Heavy.
5. **Legacy/inert tags.** `guard_alert,smoke,wire,slithersap,fairy,disguise,
   pickpocket,pickpocket_spotted,clue,generic` (`hearing_data.gd:128-139`) ride
   emitter loudness; `guard_alert` is special-cased through the same HeavyStim
   role cap (`guard_ai.gd:2786`). **`dash`/`dodge` are not in LEGACY_TAGS** — guards
   fail-closed-ignore them (`guard_ai.gd:2704`) while HUD/audio still react:
   audible feedback with no AI effect (verify intent).
6. **Reaction caps match DT.** `DT_ReactionEvents` (8 rows): HeavyStim cap 2 /
   grace 0.5 s; Footstep/Landed/Panting rows cap 2 / grace 0.0 (Running row
   authors severity Light despite Heavy DT row — port routes by stim tag first,
   `reaction_roles.gd`); Phonograph cap 0. Port arbitrates by arrival order
   (EQS scoring unrecovered).
7. **Barks/triggers.** Accepted hearing (Investigator role granted only) plays
   `noise_heard_loud|quiet` (`guard_ai.gd:2837`) → VODirector triples
   `NoiseHeard/LowSeverityNoise`, `…/HighSeverityNoiseSearching`
   (Enforcer1 + Hauntstable1 recorded). Shipped bark trigger (state-tree/EQS
   seam) is **STILL_UNVERIFIED** — port trigger point is an inference;
   `noise_heard_low/high/high_searching` rows exist in `vo_director.gd:388,405,508`
   but only loud/quiet are called.
8. **Dropped shipped semantics:** `suppressGlyphIndicator` param has no port
   counterpart (HUD arcs are player-source-only instead); port `event_id` is a
   global monotonic counter vs shipped per-instigator
   `ResetGlobalStimIDForInstigator`; `SpeedOfSoundSq` travel time absent.

## Footage (timestamps, frames in agent dir)

- 04:00 (f_240): rooftop stealth, no detection/noise HUD activity — consistent
  with silent/prowling movement; segment audio mean −46 dB.
- 12:00 (f_720): map open, guard ~16 m ahead unalerted while stationary —
  no emitter, no reaction (stationary-read is noise-free in both models).
- 20:00 (f_1200): takedown prompt at point-blank — port Takedown stim radius
  2.5 m×surface; shipped audibility of the strike itself STILL_UNVERIFIED.
- 28:00 (f_1680): basement stone vault, laser/plate field — sprinting here
  would be Running 20 m ×Stone 1.5 in port; footage segment is quiet
  (mean −53 dB @1800 s) suggesting crouch/caution traversal.
- All 60 s segments mean −44…−54 dB, max −16…−21 dB: sparse peaks (steps,
  impacts, barks) over quiet beds; no continuous loud locomotion — qualitatively
  consistent with gait/surface-gated hearing, but per-event sync is
  **STILL_UNVERIFIED** (no transcription/alignment performed).

## Unknowns

Decay law in-range; travel-time consumption of `SpeedOfSoundSq` (=0 live);
closed-portal multiplier value/formula; room-graph propagation vs binary boxes;
glyph-indicator suppression consumer; per-instigator stim-ID lifecycle;
shipped bark trigger seam; mesh→physmat producer join (name-rule fallback stands).
