# Parity audit 084 — animation/audio producers vs extracted metadata (2026-12-11)

Scope: `tools/parse_anim_meta.py` (+ checker `tools/check_anim_meta.py`),
`tools/parse_wwise.py`, `tools/parse_audio_control.py`, `tools/convert_wwise.py`
(+ `tools/extract_audio.py`), generated outputs in `game/data/generated/`
(`anims_meta.json`, `anims_manifest.json`, `audio_wwise.json`,
`audio_control.json`, `audio_events.json`, `audio_library.json`) vs
`extracted/json/` + `extracted/audio-meta/`. Read-only except this file.
No r2 run: producer-vs-dump fidelity is fully decidable from the dumps, and
the r2wave shards already cover the binary side (Wwise AK engine surface).
`extracted/errors.log` exists but is 1 line: `# run 2026-12-12T03:27:16Z …
errors 0` — no extraction failures recorded (fresh, agrees with census below).

## Animation producer (`parse_anim_meta.py` → `anims_meta.json`, schema `tat2.anims_meta/1`)

Generated stats are internally consistent with the live dump scan:
995 clips (782 `AnimSequence`, 213 `AnimMontage`), `manifest_clips=995`,
`manifest_missing_meta=0`, `manifest_extra_meta=0`, 3,594 notifies, 235
montage sections, 14 blendspaces / 112 samples. A full Properties-key census
of all 995 dumps confirms the emitted clip fields (`skeleton`, `root_motion`,
`blend_in_s`, `blend_out_s`, `additive_type`, `loop`, `rate_scale`,
`sync_group`, `length`, `notifies`, `sections`, `slots`) match the producer's
`_clip_props` (`tools/parse_anim_meta.py:274-310`, A1-L5-01 fields now live:
skeleton 995, root_motion 414, blend_in 99).

**Missing fields (dumped but never emitted — census over 995 dumps):**
- `bForceRootLock` (408 clips, e.g. `AN_Crouch_F_1P`) — dropped; root-lock
  semantics unrecoverable from generated data.
- `AuthoredSyncMarkers` (316), `RetargetSource` (335), `RetargetSourceAssetReferencePose`
  (385), `CommonTargetFrameRate`/`PlatformTargetFrameRate` (213/706) — dropped.
- `AttributeCurves` (157, e.g. `MM_Unarmed_Crouch_Entry`), `RawCurveData` (50) —
  animation curves beyond bone tracks are absent from generated output.
- Montage internals dropped: `SlotAnimTracks[].AnimTrack.AnimSegments[]`
  (AnimReference/StartPos/AnimPlayRate/LoopingCount — only `SlotName` kept),
  `CompositeSections[].NextSectionName/LinkedMontage/LinkedSequence`
  (only name/start/end kept; e.g. `AN_Default_Sleep_Montage` Default→Default
  section chain lost), `BlendModeIn` (4), `BlendOutTriggerTime` (3),
  `BranchingPointMarkers` (7), `BranchingPointStateNotifyIndices` (2),
  `TimeStretchCurve{Name}` (1, `AN_Cotter_Wand_Blast_Attack_In_Montage`).
- Notify internals dropped (all 3,594 events carry them): `TriggerTimeOffset`,
  `EndTriggerTimeOffset`, `TriggerWeightThreshold`, `NotifyTriggerChance`,
  `NotifyFilterType/LOD`, `bTriggerOnDedicatedServer`, `bTriggerOnFollower`,
  `TrackIndex`, `MontageTickType`, `bConvertedFromBranchingPoint`, link-method
  fields. Only name/class/time/duration/payload survive
  (`tools/parse_anim_meta.py:206-214`).
- Blendspace internals dropped: `AnimLength` (14), `GridSamples` (7),
  `BlendSpaceData` triangulation (7), `bInterpolateUsingGrid` (7),
  `TargetWeightInterpolationSpeedPerSec` (7), `DimensionIndices` (3),
  `PreferredTriangulationDirection` (1). Emitted blendspaces keep only
  skeleton/params/name-min-max-grid/samples/interpolation.
- Compression settings (`BoneCompressionSettings`, `CurveCompressionSettings`,
  `VariableFrameStrippingSettings`, 782 each) — legitimately non-runtime, noted
  for completeness, not a fidelity gap.

**Notify payload gap (the big one):** `notify_payload_missing=1495` of 1,860
classed notifies (80%). By class: `AnimNotify_Footstep_Previewable_C` 1307/1313,
`AnimNotify_ForceControllerRotation` 83/83, `TransitionToLocomotion_C` 45/45,
`AnimNotify_CombatAnimationEnd` 18/18, `AnimNotify_CombatAutoAim` 11/11,
`AnimNotify_CombatAnimationStart` 12/12, `AnimNotifyState_CombatMontage` 11/17,
`AnimNotifyState_WorldInteractCamera_C` 8/16. Root cause is in the dumps, not
the producer: e.g. `extracted/json/Art/Animation/Base/Anim/Damage/AN_Crawl_B_Start.json`
exports its 3 `AnimNotify_Footstep_Previewable_C` objects with `Properties: null`
(verified by direct read), so payloads are unrecoverable without re-extraction
at a different level. Working counter-examples: `AnimNotify_AkPlayerEvent`
payloads resolve (`AN_AntiStealth__Equip_Montage` → `BlueprintEvent:
Play_Ability_AntiStealthTool_Equip`, 205/205 present) and some footstep
previewables carry `DebugAkEvent` (`AN_ThiefNisha_Unarmed_Run_F` → payload
present). The producer does warn honestly (471 deduped
`object exported no Properties` warnings in `anims_meta.json`), but the
`warnings` list counts only 471 unique clip/class strings while the stat says
1495 — the warning text under-reports per-clip occurrences. Name-only notifies:
1,734 (48% of all notifies), dominated by `LyraContextEffects` (828),
`AN_FootPlant_Right/Left` (875) — these have no class in the dumps by design
(UE named montage notifies), consumer must handle classless rows.

**BlendOut edge:** 2 montages author `BlendOut` with only `BlendOption` and no
numeric `BlendTime` (`AN_Cotter_Wand_Blast_Attack_In_Montage` HermiteCubic,
`AN_PaperStack__Unequip_Montage` Sinusoidal); producer correctly emits nothing
for them (`blend_out_s` present on only 60 of 62 BlendOut dumps) — but the
blend *option* itself is silently lost, not warned.

**Stale rows:** `anims_manifest.json` durations disagree with `anims_meta.json`
lengths on 23 clips — all manifest `duration: 0.0` vs meta 0.0167–0.9333 s
(`AN_HipDrop_Additive`, `AN_LeanAdditive__{C,L,R}`, 15×
`AN_ThiefNisha_Zipwire_Dangle__*`). No other length mismatches; these 23 are
manifest-extraction artifacts (additive/zero-frame USD actions), flagged
STILL_UNVERIFIED which side the runtime should trust — meta lengths come
directly from dump `SequenceLength` and are the anchored values.

## Audio producers (`parse_wwise.py` → `audio_wwise.json`; `parse_audio_control.py` → `audio_control.json`; `convert_wwise.py` → `audio_events.json` + `audio_library.json`)

Headline counts in generated files match each producer's pinned
`EXPECTED_COUNTS` exactly (parse_wwise: 8,593 packaged files, 3,543 with
hierarchies, 18,355 unique objects from 28,202 entries, 130 buses, 23
attenuations, 3,544 bank events, 1,296 UE dumps, 90 emitters, 136 room beds,
645 VO events — `tools/parse_wwise.py:166-188`; audio_control: 14 named
switch groups/84 values, 185 switch containers, 13,146 package media, 180
events with control, 142 RTPC curves — `tools/parse_audio_control.py:146-167`).
Generated files are git-ignored build artifacts (not tracked), so "stale"
means regenerated-file vs current-dump drift; none found at count level.
`audio_library.json`: 5,018 clips, 0 failures this pass (all `skipped` =
present from earlier pass — decode not re-verified here).

**Missing/unnamed (honestly null, per producer warnings — extraction gaps, not parser bugs):**
- 2,248 of 3,544 bank events have no UE asset dump → `name`, `max_radius_cm`,
  `is_infinite`, `duration_s`, `media_count` all null (63%). Only 1,296 named.
- 114 of 130 buses unnamed (only 16 reverb aux buses named); 123/130 buses
  `volume_db: null`; 46 events reference an attenuation id outside the 23
  extracted attenuations → null.
- `audio_control`: 9 of 23 switch groups unnamed (bank-only ids, e.g.
  `6559238`, `1559186049`); 70 dangling switch values; 351 packages reference
  unnamed values; 34 of 48 bank RTPC ids have no `AkRtpc` dump (`name: null`),
  incl. a 6-node RTPC (`143251422`) driving 6 security-camera/turret events;
  4 of 8 state groups unnamed; 3 of 9 music DecisionTree keys unresolved;
  1 music stinger `TriggerId` has no `AkTrigger` dump (id-only);
  `events_without_name: 57` bank control events omitted from the event table.
- 2 RTPCs dropped as dead authored params with 0 bank refs
  (`Character_ReceivedDamage`, `Character_DownButNotOut`) — documented removal,
  recorded in `removed_dead_rtpcs`, not emitted to the control plane.
- Fx impulses: 218 of 245 fx rows `ir_name: null` (11 of 38 MediaList source
  ids absent from the 26 InitBank entries); PLUG-chunk samples never decoded
  by design.
- `audio_events.json`: 91 of 1,296 named events have empty `media` (e.g.
  `Play_Ability_Firefly_Charge/Loop`, `Stop_*` events — loop/stop events
  legitimately carry no Play media, STILL_UNVERIFIED per-event); only 6 media
  entries unresolved, all `plugin_media` (32 plugin wems total in bank).
  Events-with-resolved-clip = 1,205 = events-with-media → consistent.
- `convert_wwise.py` clip decode verified only by prior pass (`skipped` 5018/5018);
  this audit did not re-run vgmstream/ffmpeg. 10,037 files in
  `game/assets/ue/audio/wwise/` (ogg + .import pairs ≈ 5,018 clips — consistent).

**Stale-row check:** none found. Producer EXPECTED tables, generated counts,
and independent dump census (995 anims, 14 blendspaces, 1,296 events) agree.
The one drift class is the 23 manifest-duration zeros above.

## r2wave cross-check (no new r2 run)

INDEX/LEDGER confirm fleet complete (100/100 shards, 3,410 rows). Audio-relevant
anchors corroborate the dependency chain the producers assume: Wwise 2024.1
`AK::SoundEngine` export surface + `CAkAudioMgr` internals (agent_095,
`0x146a81a80`–end; init-flag byte `[0x1496fcfa4]`, success return 1);
`AK::SoundEngine::ExecuteActionOnEvent` wrapper `0x1445503c0` (agent_062);
`WwiseSoundEngine` module-load failure path `0x144fa9c50` (agent_071);
Niagara `NiagaraDataInterfaceWwiseEvent` registration `0x146047b50` +
`Post Event` node builder `0x1460488f0` (agent_086) — the binary-side producer
of the placed-emitter graph `parse_wwise.py` consumes. Animation-side:
`AnimNotifyState_IKWindow` UClass stub `0x144e9ab20` (agent_070),
`AnimSequenceBase.cpp` cooked-package check `0x14344b1c0` and `AnimNode_SequencePlayer`
property accessors `0x1433d710`–`…` (agent_046). No shard contradicts any
producer count; no gameplay-named anim/audio function was provable in r2wave
(INDEX: "No gameplay (TAT.hpp) names were provable"), consistent with treating
dumps — not binary symbols — as the metadata source of truth here.

## Unknowns

- STILL_UNVERIFIED: whether the 23 zero-duration manifest clips play at meta
  length in-engine (additive sequences may be intentional zero-length in USD).
- STILL_UNVERIFIED: 91 no-media events — stop/loop semantics vs missing media.
- Notify payloads for 1,495 classed notifies are unrecoverable from current
  dumps (`Properties: null`); needs re-extraction, not producer change.
- `blend_out_s` blend-option loss (2 clips) and dropped notify/section/montage
  internals above — consumer impact STILL_UNVERIFIED.
