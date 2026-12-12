# Agent 024 — hearing / noise / occlusion / portals / thresholds

Scope: shipped hearing model vs port (`game/src/ai/hearing_data.gd`,
`hearing_occlusion.gd`, `game/src/stealth/noise_bus.gd`,
`game/src/devices/acoustic_portal.gd`, consumers `guard_ai.gd:_hear`,
`civilian_npc.gd:_on_noise_record`). Read-only; targeted r2 only (no `aaa`,
no `-w`, no Ghidra). Frames under `/tmp/opencode/parity-audit/agent_024/`.

Sources verified present: shipping exe (156.6 MB), footage
`STEAM Full Mission 2026-12-03 18-33-13.mp4` (2255.75 s, 3840×2160@60,
ffprobe), `extracted/json/AI/Data/DT_HearingStimProperties.json`,
`DA_LoudnessModifiers.json`, `DA_PerceptionSharedConfig_Hearing.json`,
`extracted/json/Audio/Audio_BPs/BP_TATAcousticPortal.json`,
`tools/ue4ss/output/CXXHeaderDump/TAT.hpp`, generated
`game/data/generated/gameplay/hearing.json`.

## Census (authored truth, all re-read this session)

- **54 stim rows** (`DT_HearingStimProperties`, `hearing.json:stats`):
  Heavy 26 / Light 28; propagation **54/54 `PropogateThroughOpenPortals`**
  (enum value 2, `TAT_enums.hpp:472`); behaviour Long 24 / Short 30;
  query bitmask 127×50, 30×2 (both Footstep rows), 86×1 (Device.Phonograph),
  62×1 (Player.SprintingPanting); MaxRange 250 cm (Takedown) – 10000 cm
  (GlassBreak). 5 rows restrict heard-by: Landed, Hotwire.Attached,
  Hotwire.Active.Travel, Hotwire.Active.Shock (neutrals+friendlies false),
  BreakObject.Default (friendlies false). 5 authored range anomalies
  (LockPicking.Picked outer 500 > max 300; ShareKnowledge outer 3000 >
  max 1500; Tool.DartLaunch inner 300 > outer 200; EnterExitHedge and
  SecretSwitch outer 800 > max 750) — raw values preserved in JSON, clamped
  once in port (`hearing_data.gd:256-264`) with a loud one-line warning.
- **FTATHearingEventStimSettings** (`TAT.hpp:1292-1304`, 0x50): Tag@0x08,
  Severity@0x10, VolumeLevel@0x11, HeardBy@0x14, MaxRange@0x18,
  Inner@0x1C, Outer@0x20, Behaviors@0x28, QueryBitmask@0x48. **No Loudness
  field, no wall/portal penalty field in the DT row.**
- **285 acoustic portals**, 7 sublevels (`hearing.json:acoustic_portals`,
  count field = 285, rows = 285). BP dump: `BP_TATAcousticPortal_C` is an
  Actor with instanced `UTATAudioPortalComponent` (extends `UAkPortalComponent`,
  `TAT.hpp:8512`, size 0x440), a `Portal Box Trigger` BoxComponent, and an
  `AssociatedOpenedActors` int property. Shipped propagation is a
  **room↔portal graph**: `UTATNoisePropagationSubsystem` (`TAT.hpp:11282-11287`,
  `_roomToPortals@0x40`, `_portalToRooms@0x90`), gated per room by
  `UTATAudioRoomComponent.UseForNoiseStimPropagation@0x02F8` (`TAT.hpp:8518`).
- **Sense config**: `HearingRange=2500` cm both controllers
  (`AIC_GuardBase.json:1398`, `AIC_Civilian.json:609` per team03) = 25.0 m
  ceiling; `MaxAge=60`; shared config `DA_PerceptionSharedConfig_Hearing`
  (Status.Nervous 1.2; Weather.SoundCarry High 1.0 / Mid 0.9 / Low 0.8 /
  High_Extra 1.25 — verified in dump this session). 11 weather types join to
  High/Mid/Low only (no weather row joins High_Extra).
- **Loudness surfaces: 22** (`DA_LoudnessModifiers`): 0.0×5 (Carpet, Foliage,
  Ivy, Grass, Dirt), 1.5×15, 1.0×2 (Lattice, Tile). Byte-identical across
  `extracted/`, `hearing.json`, `guard_ai.json` (team03 parity re-verified
  by value read this session).
- **Thresholds**: port applies weather×perception (`guard_ai.gd:794-802`,
  civilian same `:264-271`), heard-by + query gates, then
  `radius = min(MaxRange×surface_mult, HearingRange×weather×perception)`
  (`guard_ai.gd:2696`, `civilian_npc.gd:792-795`); legacy tags
  `radius = min(loudness, 25)×sense_mult` (`hearing_data.gd:505-506`).
  Detection meter itself is the sight ramp (agent_023); hearing raises
  Alertness only and never seeds the meter (`guard_ai.gd:2644-2648`).

## Shipped model evidence

- **Hearing sense class** `UTATAISense_Hearing` (`TAT.hpp:8122-8130`):
  `NoiseEvents TArray@0x78`, `float SpeedOfSoundSq@0x88`,
  `ReportNoiseEventWithLoudness(...)` / `ReportNoiseEvent(...)`.
  `FTATAINoiseEvent` carries `Loudness@0x20` (team03). `ClientHearingStimTriggered(stimTag, Loudness)` (`TAT.hpp:13010`) forwards loudness to the player component — loudness is a shipped per-event quantity propagated to listeners, not discarded.
- **Settings** `UTATAISettings` (`TAT.hpp:8136-8155`):
  `NoiseStimTraceChannel@0x130` (:8147),
  **`DistanceMultiplierWhenPropagatingThroughClosedPortal@0x134` (:8148)**,
  `_HearingEventStimSettings@0x1A0` (:8152).
- **INI (verified live this session)**: `DefaultGame.ini:615-631`
  `[/Script/TAT.TATAISettings]` sets `NoiseStimTraceChannel=ECC_GameTraceChannel4`
  and `_HearingEventStimSettings=…DT_HearingStimProperties`, and
  `[/Script/TAT.TATAISense_Hearing] SpeedOfSoundSq=0` (:612-613).
  **`DistanceMultiplierWhenPropagatingThroughClosedPortal` is ABSENT from
  both `DefaultGame.ini` and `DefaultEngine.ini`** (grep, no matches) →
  its value must be a C++ CDO default. `ECC_GameTraceChannel4` is the
  **AOE channel** (`DefaultEngine.ini:737`, "For AOE occlusion checks");
  `BlockAllExceptAOE` (:701) ignores AOE; `SemiSolidWall`/`SemiSolidWallDynamic` (:728-729) ignore Visibility+AOE ("sound/sight/AOE can travel through it"); `BlockAllExceptVision` (:725) ignores Visibility only.
- **Propagation enum** (`TAT_enums.hpp:469-475`): RequireDirectLOS=0,
  CheckOnlyDistance=1, PropogateThroughOpenPortals=2, Count=3; CVar
  `TAT.Perception.NoisePropagation.ForceMethod` (−1 default, UTF-16 strings
  per team03). All 54 authored rows are mode 2, so the shipped default is
  portal-graph propagation scaled by the closed-portal multiplier.

### Targeted r2 (this session, `aa` only, timeout 120)

- Entry convergence (`docs/loop/cycle5/N1_NATIVE.md:40-49`, re-verified):
  registration table VA `0x1480ccb38`; `ReportNoiseEvent` stub `0x144f46920`,
  `ReportNoiseEventWithLoudness` stub `0x144f46ad0` → native `0x144f38f20` (1105 B).
- Own `pd` of `0x144f38f20`: entry guards `|Loudness|` against `1e-8`
  (`comiss xmm0,[0x146fef0a0]`, dword `0x322bcc77` = 1.0e-8, read via `pxq`);
  builds a 0x40-byte event record (location from arg3, Loudness at record
  +0x20, instigator at +0x28, tag qword at +0x30, stim id written at +0x38
  from call `0x144f31480`), appends it to a bucket array reached via
  `[sense+0x88]`/`[sense+0x90]` with index stride 0x40, then forwards to the
  instigator via vcall `[rcx+0x10]` with `xmm2 = Loudness` (the
  `ClientHearingStimTriggered` leg). **No distance check, no decay, no
  sqrt/div, no `[reg+0x134]` access, and no float read of a `SpeedOfSoundSq`
  in this function** — range/portal/decay/closed-portal work is downstream
  (listener-side sense query / propagation subsystem), still unrecovered.
- `axt 0x1480786b0 / 0x148078160 / 0x147d335a0` (DistanceMultiplier string,
  its FPropertyParams record, SpeedOfSoundSq string) after `aa`: **empty**
  (data-struct xrefs only, as expected; not an absence claim). R2 shards
  `docs/loop/cycle5/r2wave/agent_*.md` contain **no** hearing/propagation
  rows (grep: zero matches) — the 100-agent sweep tabled no gameplay hearing
  functions. Do not run Ghidra from this audit (separate lane).

## Port implementation audit

Correct / verified-exact:
- 54-row registry with authored values, heard-by flags, bitmasks, DartLaunch
  inner>outer anomaly preserved raw (`hearing_data.gd:283-297`).
- Propagation direction: all rows portal mode → segment-vs-geometry test
  exists (`hearing_occlusion.gd:path`, :220-474) instead of hearing through walls.
- Acoustic transparency set is INI-exact (`hearing_occlusion.gd:72-76`):
  SemiSolidWall/Dynamic + BlockAllExceptAOE pass with no portal;
  BlockAllExceptVision asymmetry preserved (sight passes, hearing blocks).
- 285 portal boxes consumed with authored basis+scale, half-diagonal broad
  phase (`_point_in_row:693-726`); wide doorways no longer dropped by a fixed radius.
- Surface loudness single-applied at emission (`noise_bus.gd:178-209`),
  22-surface parity with both producers; gait from emitter flags only
  (loudness-band inference removed, `noise_bus.gd:141-153`).
- Fail-open conditions (disabled/no_space/degenerate) are counted and warn
  once per reason (`hearing_occlusion.gd:129-133,230-259`) — loud, not silent.

Divergences / gaps (numbered for the fix waves):

- **F1 (headline) Closed-portal multiplier unresolved → binary block.**
  Shipped: crossing a closed portal scales propagated distance
  (`UTATAISettings+0x134`, semantics per-hop vs once / dist×k vs range×k
  unrecovered). Port: `clear=false` outright at any range
  (`hearing_occlusion.gd:342-355,443-456,562-575`); seam exists
  (`closed_portal_distance_multiplier()` = sentinel 0.0, :643-644;
  `scaled_distance_m()`, :655-663) but **has zero consumers** (grep: only
  definitions). Until the value/formula lands, guards are deaf through a
  shut door at 1 m where shipped would hear at scaled distance, and the
  binary verdict is pinned by tests. Existence VERIFIED_EXACT; value/formula
  **STILL_UNVERIFIED**.
- **F2 No decay law, no travel delay.** Shipped stores per-event Loudness
  and forwards it (`ClientHearingStimTriggered`); port discards emitter
  loudness for authored tags (stim MaxRange governs) and applies a pure
  step (`noise_bus.gd:40-50`, labelled `STILL_UNVERIFIED` 06-51/06-60).
  `SpeedOfSoundSq=0` in INI suggests shipped travel-time is zero/disabled
  as configured, but the field's consumer is unrecovered — hypothesis only.
- **F3 Portal open/closed state approximated by swinging-door leaf.**
  Shipped closed-ness is AkPortal/room-graph state (`AssociatedOpenedActors`,
  `UseForNoiseStimPropagation`). Port: `devices/acoustic_portal.gd` is a
  data-only node (no behaviour, :6-9); crossing is admitted iff inside a
  box with no closed swinging door within pivot radius 1.6 m / leaf AABB+0.1 m
  (`closed_door_at:785-802`). A closed AkPortal with no leaf still passes in
  the port; an open portal behind a shut leaf blocks. No room graph exists.
- **F4 Crouch footstep → Walking row** (`hearing_data.gd:107-118`): DT
  authors no crouch row (Walking 400 cm Light / Running 2000 cm Heavy only);
  mapping is a port decision, self-labelled `STILL_UNVERIFIED` (06-42).
- **F5 `dash`/`dodge` noises fail closed.** `thief_character.gd:5998,6081`
  emits tags absent from both `PORT_TAG_TO_STIM` and `LEGACY_TAGS`
  (`hearing_data.gd:79-139`); `guard_ai._hear:2704-2705` drops them,
  civilian ignores all legacy. Shipped candidate rows exist
  (`Player.SprintingPanting` 400 cm, bitmask 62) — mapping **STILL_UNVERIFIED**.
- **F6 Query-bitmask gate is an approximation.** Port: shared-bit predicate
  (`accepts_query:466-471`), acknowledged not the recovered native per-bit
  predicate (06-62 TERMINAL leg); at default mask 127 every authored row
  (127/86/62/30) intersects, so the gate is a no-op in practice.
- **F7 Investigation target = midpoint of Inner..Outer band**
  (`investigation_point:483-498`), self-labelled inference; shipped pick is
  EQS in `ST_InvestigateStims_Guard`, runtime pick unproven.
- **F8 Surface formula candidate.** Port multiplies MaxRange by surface
  multiplier (`radius=min(Max×surface, sense×weather×perception)`, so a
  1.5× surface can extend a 20 m Running stim to the 25 m sense cap);
  shipped surface modifiers scale event Loudness (DA rows), and the
  Loudness→range law is F2-unrecovered. Formula **STILL_UNVERIFIED**.
- **F9 Fail-open hearing** in no-space/disabled contexts (counted+warned);
  shipped sense is always in-world. Kept deliberately; measurable via stats.
- **F10 Civilian hears Heavy only** (`civilian_npc.gd:779-780`), no legacy
  branch, same 25 m cap × weather×perception. Light Walking footsteps never
  flee a civilian in the port; shipped civilian trigger semantics beyond
  `ST_TriggerFlee_Civilian` unproven.

Reachability census (port emitters → authored rows): **15 confirmed**
(Takedown, ProjectileImpact, OpeningCreak, LockPicking.Picked/Jammed,
Trap.NoiseAlarm, Combat.Hit, NPC.Yelp/CallForHelp, CarAlarm,
BreakObject.Default, Device.Phonograph, Footstep.Walking/Running,
SecurityDevice.Alarm.Triggered via alarm_eye/turret pass-through) **+1
contingent** (Tool.JawTrapTrigger via pressure_plate generated row) =
15–16/54 reachable; 38–39 authored rows have no port emitter. Legacy-only
tags: guard_alert, smoke, wire, slithersap, fairy, disguise, pickpocket,
pickpocket_spotted, clue, generic (10).

## Footage (sampled frames, /tmp/opencode/parity-audit/agent_024/)

Frames at 240/480/500/600/720/900/1080/1200/1440/1800/2100 s extracted.
No sampled frame isolates a controlled closed-door hearing event, so
closed-portal audibility, decay and delay **cannot be verified from
footage stills** — marked STILL_UNVERIFIED, not absent.

- **00:08:00 (480 s)**: outdoor cobbles, no guard in frame, no detection or
  hearing HUD cue; nothing to measure.
- **00:15:00 (900 s)**: interior library balcony — red detection bar
  top-left partially filled, green objective key top-right, small
  skull/arc status glyph below crosshair (hearing/status cue; HUD semantics
  owned by agent_050). Confirms shipped HUD surfaces hearing/detection
  state in interiors; range/decay not quantifiable from a still.
- **00:24:00 (1440 s)**: metal-plate floor (authored MetalThick/MetalGrate
  1.5× surfaces) with detection bar filling top-left — consistent with loud
  surfaces being risky in shipped play, but no A/B control; formula remains F8.

## Unknowns (STILL_UNVERIFIED — do not invent)

1. Closed-portal multiplier value + formula (per-hop vs once; dist×k vs range×k) — F1.
2. Loudness→strength/range decay law; consumer of `SpeedOfSoundSq` (INI 0).
3. Native per-bit query predicate + authored listener masks (default 127 assumed).
4. AkPortal open/closed signalling (`AssociatedOpenedActors` semantics) and room-graph traversal cost.
5. Shipped investigation-target pick (EQS) vs port midpoint inference.
6. Shipped handling of crouch/dash/dodge movement noise (no DT crouch row).

Closer (separate lanes, not run here): Ghidra lane
`tools/re/ghidra_scripts/HearingLaw2.java` on `UTATNoisePropagationSubsystem`
entry + listener distance check + `UTATAISettings` CDO store to `[this+0x134]`;
or a live `GetTATAISettings()` dump in the running game. Audio-waveform
analysis of the footage belongs to agents 041/047.
