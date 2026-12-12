# REAP-AUDIO — RE dossier (depth-2, phase 1)

Worktree: the reap-audio worktree on branch `cycle6-reap-audio` (all scope-file lines below are in this worktree).
Evidence root: sibling checkout `extracted/` cited repo-relative as `extracted/...`.
No code edited. Unknowns are `UNKNOWN`/`STILL_UNVERIFIED`; no hearing-occlusion multiplier values proposed.

## 0. Header locations (correction to brief)

The three headers are **not under `extracted/`**. They live in the main repo's UE4SS CXX dump:

- `tools/ue4ss/output/CXXHeaderDump/AkAudio.hpp` (1203 lines) — in the main checkout, not in this worktree and not in `extracted/`. Line numbers below cite this file as `AkAudio.hpp:<line>`.
- `tools/ue4ss/output/CXXHeaderDump/OSEVoiceLineKnowledge.hpp` (52 lines) — same location.
- `tools/ue4ss/output/CXXHeaderDump/WwiseNiagara.hpp` (14 lines) — same location.

`extracted/raw/TAT/Plugins/Wwise/` contains only `Wwise.uplugin`, `WwiseNiagara.uplugin`, `WwiseSoundEngine.uplugin`, `Config/BaseWwise.ini`, `Config/DefaultWwise.ini` (find, 2026-12-11). There is no `.hpp` anywhere under `extracted/` (glob `**/*.hpp` = 0 hits). Any dossier/programmer citing `extracted/.../AkAudio.hpp` will not find it.

Key AkAudio.hpp anchors used below (verified by read):

- `AkAudio.hpp:242-243` `FAkOutdoorsRoomParameters { UAkAuxBus* ReverbAuxBus; float ReverbLevel; … TransmissionLoss; AuxSendLevel; }`
- `AkAudio.hpp:270` `struct FAkReverbDescriptor` (only a `UPrimitiveComponent* Primitive` field in this dump — no IR/decay fields exposed)
- `AkAudio.hpp:412-415` `FWwiseDecayAuxBusRow { float Decay; TSoftObjectPtr<UAkAuxBus> AuxBus; }`
- `AkAudio.hpp:418` `FWwiseGeometrySurfacePropertiesRow { … AcousticTexture; float TransmissionLoss; }`
- `AkAudio.hpp:448-456` `AAkReverbVolume : AVolume { bool bEnabled; UAkAuxBus* AuxBus; FString AuxBusName; float SendLevel; float FadeRate; float Priority; UAkLateReverbComponent* LateReverbComponent; }`
- `AkAudio.hpp:460-467` `AAkReverbZone : AAkSpatialAudioVolume` (empty body); `AAkSpatialAudioVolume : AVolume { UAkSurfaceReflectorSetComponent* SurfaceReflectorSet; UAkLateReverbComponent* LateReverb; UAkAuxBus* EarlyReflectionAuxBus; FString EarlyReflectionAuxBusName; }` (`:464-476` approx; EarlyReflection fields at `:474-475` per grep)
- `AkAudio.hpp:518` `UAkAudioBank`, `:530` `UAkAudioEvent`, `:565-571` `UAkAuxBus { float MaxAttenuationRadius; FWwiseLocalizedAuxBusCookedData AuxBusCookedData; UAkAudioBank* RequiredBank; }`
- `AkAudio.hpp:579` `UAkComponent`, `:595` `bUseReverbVolumes`, `:604` `SetEarlyReflectionsAuxBus`, `:667` `UseReverbVolumes`, `:679` `SetSwitch`, `:680` `SetState`, `:683` `SetRTPCValue`, `:708` `SetAuxBusEffect`, `:717` `PostEvent` (all in `UAkGameplayStatics`, class at `:664`)
- `AkAudio.hpp:788-802` `UAkLateReverbComponent : USceneComponent { bool bEnable; float SendLevel; float FadeRate; float Priority; bool AutoAssignAuxBus; UAkAuxBus* AuxBus; FString AuxBusName; UAkAuxBus* AuxBusManual; }`
- `AkAudio.hpp:930-948` `UAkRoomComponent : UAkGameObject { bool bEnable; bool bDynamic; float Priority; float WallOcclusion; float AuxSendLevel; bool AutoPost; bool bEnableReverbZone; AActor* ParentRoomActor; FString ParentRoomName; float TransitionRegionWidth; UAkAcousticTextureSetComponent* GeometryComponent; TWeakObjectPtr<UAkRoomComponent> ParentRoom; … SetAuxSendLevel(float); … }`
- `TAT.hpp:6111` `class ATATSpatialAudioVolume : public AAkSpatialAudioVolume { UAkAudioEvent* _alternateAudioEvent; FTATSceneRequirement _playRoomSoundRequirement; bool _playIfNoRequirement; }` (TAT.hpp in same CXX dump)
- `TAT.hpp:8516` `class UTATAudioRoomComponent : public UAkRoomComponent { bool UseForNoiseStimPropagation; }`

OSEVoiceLineKnowledge.hpp (52 lines, full read):

- `:4-12` `struct FVoiceLineWithCondition { FGameplayTag _tagToPlayIfConditionsMet; TArray<FVoiceLineWithWeight> _tagsToPlayIfConditionsMetWithWeights; FGameplayTagQuery _tagConditionsToMeet; int32 _totalWeight; int32 _cachedQueryComplexity; }`
- `:14-19` `struct FVoiceLineWithWeight { FGameplayTag TagToPlay; int32 Weight; }`
- `:29-35` `class UOSEConditionalVoiceLineDataAsset : UDataAsset { FGameplayTag _voiceLineTag; FGameplayTag _defaultVoiceVerbTag; TArray<FVoiceLineWithCondition> _linesWithConditions; }`
- `:37-43` `class UOSEVoiceLineKnowledgeBlueprintFunctionLibrary { void GetVoiceVerbFromKnowledge(AActor* Actor, AActor* Target, FGameplayTag VoiceLine); void GetVoiceVerbFromConditionalLineWithTagContainer(AActor* Actor, const FGameplayTag VoiceLine, const FGameplayTagContainer& Container); void GetVoiceLineKnowledgeComponent(AActor* Actor); }`
- `:45-50` `class UOSEVoiceLineKnowledgeComponent : UActorComponent { TArray<UOSEConditionalVoiceLineDataAsset*> _voiceLineDataMap; UOSEIndividualKnowledgeComponent* _individualKnowledgeComponent; }`

WwiseNiagara.hpp (14 lines, full read):

- `:4-12` `class UNiagaraDataInterfaceWwiseEvent : UNiagaraDataInterface { UAkAudioEvent* EventToPost; TArray<UAkRtpc*> GameParameters; bool bLimitPostsPerTick; int32 MaxPostsPerTick; bool bStopWhenComponentIsDestroyed; }`

## 1. Inventory: scope files, functions, markers, python tools

Measured on HEAD in worktree (`wc -l` + regex counts; func = `^func `/`^static func `/`^def `):

| file | lines | funcs | `Steam:` | `Port-only:` | `PORT_DECISION` | `Play_VO` hits |
|---|---|---|---|---|---|---|
| `game/src/core/audio_manager.gd` | 3941 | 151 | 3 | 148 | 0 | 5 |
| `game/src/core/audio_wwise.gd` | 1841 | 79 | 0 | 79 | 0 | 2 |
| `game/src/core/audio_control.gd` | 1252 | 55 | 4 | 51 | 0 | 0 |
| `game/src/core/vo_director.gd` | 1032 | 18 | 0 | 18 | 0 | 15 |
| `tools/parse_wwise.py` | 1741 | 37 | 0 | 0 | 0 | 4 |
| `tools/convert_wwise.py` | 1113 | 14 | 0 | 0 | 0 | 0 |
| `game/src/ai/hearing_occlusion.gd` (read-only ref) | 816 | 22 | 5 | 17 | 0 | 0 |

The 7 `Steam:` markers in scope are exactly:

- `audio_manager.gd:1136` SetSwitch bridge, `:1142` SetState bridge, `:1169` SetRTPCValue bridge (all cite `AkAudio.hpp:679/680/683`).
- `audio_control.gd:388` SetSwitch, `:459` SetState, `:556` SetRTPCValue, `:947` PostEvent media selection (`AkAudio.hpp:717`).

Every other function in the four `.gd` files is `## Port-only:` (296 of 303 functions). `audio_wwise.gd` and `vo_director.gd` have **zero** `Steam:` anchors — consistent with REAP_PLAN.md:17 (`audio_wwise.gd 1,841 (0/79)`).

### Python tools: --check, inputs, outputs

**`tools/parse_wwise.py` (1741 lines, 37 defs) — HAS `--check`.**
- CLI: `parse_wwise.py:1673-1690` (`--out DIR` default `game/data/generated`, `--check`, `--quiet`). `--check` re-reads `<out>/audio_wwise.json`, runs `verify()` (`:1479`), exits 0/1/2 (`:81`).
- Consumes: `extracted/json/Audio/WwiseSharedAssetLibrary.json` (8593 PackagedFiles, `Hierarchies` graph — module docstring `:5-9`), `extracted/audio-meta/Audio/Events/**/*.json` (1298 dumps), `extracted/audio-meta/Audio/Reverb/**/*.json` (16 AkAuxBus), `extracted/json/Audio/InitBank.json` (MediaId→IR name), `extracted/json/WwiseAudio/DefaultGeometrySurfacePropertiesTable.json` + `DefaultReverbAssignmentTable.json`, `extracted/json/Maps/**/*Audio*.json` + startscreen dump, `game/data/generated/levels/**/*.tatlevel.json` (read-only positions).
- Produces: exactly one file `--out/audio_wwise.json` schema `tat2.audio_wwise/1` (`:31-32`). Does NOT decode media (`:35-36`: “samples live in PLUG chunks this producer never reads”).

**`tools/convert_wwise.py` (1113 lines, 14 defs) — NO `--check` mode.**
- CLI: `convert_wwise.py:992-993` — only `--force` in `sys.argv` is recognized. There is no argparse, no `--check`. Freshness is via `run_stamp.json` content digest (`_run_stamp_payload :144`), not a check mode.
- Consumes: `extracted/audio/wwise_raw/wwise_<seq>_<offset>.wav` RIFF/PLUG chunks (via `vgmstream-cli` → ffmpeg), `extracted/json/Audio/WwiseSharedAssetLibrary.json` (order join), `extracted/json/Audio/Events/**` dumps (via `EVENTS_GLOB :47`), `tools/bin/vgmstream/vgmstream-cli`.
- Produces: `game/assets/ue/audio/wwise/<offset-id>.ogg` (5018 chunks in `extracted/audio/wwise_raw/`), `game/data/generated/audio_library.json`, `game/data/generated/audio_events.json` (event→media→clip map, `LIBRARY_PATH`/`EVENTS_PATH :44-45`), `game/assets/ue/audio/wwise/run_stamp.json`.

**Adjacent producer (out of brief scope, but the runtime depends on it): `tools/parse_audio_control.py` (1770 lines)** — HAS `--check` (`:1705-1711`), produces `audio_control.json` schema `tat2.audio_control/1` from the same bank + `extracted/audio-meta/Audio/**` + `extracted/json/Audio/**` AkSwitchValue/AkStateValue/AkRtpc dumps. `audio_control.gd` consumes it (`audio_control.gd:5-9`). Programmer must not cut it without cutting the control plane.

`game/data/generated/` in this worktree is near-empty (`tables/`, `cloth_simulation.json` only) — fresh-clone degradation paths are live, not theoretical.

## 2. (a) Wwise event/control graph fidelity

### 2.1 What the dumps actually contain (census, measured)

Bank (`extracted/json/Audio/WwiseSharedAssetLibrary.json` → `CookedData.PackagedFiles`, 8593 entries): de-duplicated `(Type,Id)` = **18,355 distinct objects**. Type census: SoundSfxVoice 7408, EventAction 4313, Event 3544, RandomSequenceContainer 1450, ActorMixer 272, MusicTrack 235, FxCustom 199, LayerContainer 193, MusicSegment 188, SwitchContainer 186, TimeMod 96, AudioBus 91, FxShareSet 46, MusicRandomSequenceContainer 41, AuxiliaryBus 39, Attenuation 23 distinct definitions (1,978 hierarchy node references; no standalone Attenuation files — definitions inline in `WwiseSharedAssetLibrary.json[0].CookedData.PackagedFiles[].BulkData.Hierarchies[]` nodes with `Type:"Attenuation"`, `Data{IsHeightSpreadEnabled,IsConeEnabled,Curves,RTPCs}`; coordinator-verified 2026-12-11), LFO 13, Envelope 12, AudioDevice 4, MusicSwitchContainer 2.

Event dumps (`extracted/audio-meta/Audio/Events/**`): **1298 files** = 1296 `AkAudioEvent` + 2 `AkSwitchValue` (`IsInteractablePropLocal-Local/Remote`). Per-event `EventCookedData.EventLanguageMap[].Value` keys are exactly: `EventId, SoundBanks, Media, ExternalSources, AudioNodes, SwitchContainerLeaves, RequiredGroupValueSet, DestroyOptions, DebugName`. **There are no Actions, no switch/state/RTPC fields in the UE dumps at all** — `AudioNodes`, `SwitchContainerLeaves`, `RequiredGroupValueSet`, `ExternalSources` are empty in every dump (census: media>0 in 1205/1296; the rest 0). Actions/switches/states/RTPCs exist **only in the bank graph**: Bank `Event.Data.EventActionIds[]` → `EventAction.Data {EventActionType, ReferencedId, …}` → referenced node (`BaseParams.RtpcList`, `BaseParams.StateGroups`, `SwitchContainer {GroupId, DefaultSwitch, SwitchPackages[], ChildIds[]}`, `MusicSwitchContainer {DecisionTree, MusicTransitionRule[], Stingers[]}`).

Action-type census over the 1296 named (dump-joined) events (walk Play-target subtree, dedup):

- Play: 1215 events; Stop: 131; SetGameParameter: 23; PlayEvent: 5; ResetGameParameter: 2; SetBusVolume: 2; Mute: 2; UnMute: 2; Seek: 0 in named set (3 in full bank).
- Reachable from Play targets: SwitchContainer in 83 events; StateGroups in 14; RtpcList in 116; media in 1205.

Bank action-type census (all 3544 bank Events): Play 3386, Stop 877, SetGameParameter 27, ResetBypassEffectSlot 7, PlayEvent 5, Seek 3, SetBusVolume 2, UnMute 2, Mute 2, ResetGameParameter 2.

Example Play action (`EventAction 207094232`): `{"EventActionScope":"GameObjectId","EventActionType":"Play","ReferencedId":872860286,"IsBus":false,"PropBundle":{"Props":[],"PropRanges":[]},"ActionData":{"ActionParams":{"TTime":0,"TTimeMin":0,"TTimeMax":0,"FadeCurve":"Linear"},"BankId":1097980574,"BankType":"Event"}}`. Example Stop action (`21676334`): same shape + `ApplyToStateTransitions:true, ApplyToDynamicSequence:true, ExceptParams:{ExceptionElements:[]}`.

Example SwitchContainer (`433501887`): `BaseParams.StateGroups=[], BaseParams.RtpcList=[{RtpcId:4145324261, RtpcType:"GameParameter", RtpcAccum:"Additive", ParamId:1, RtpcCurveId:177826195, ConversionTable:{Scaling:"None", GraphPoints:[{0,0,Linear},{4,200,Linear}]}}], GroupType:0, GroupId:230029573, DefaultSwitch:2369160351, ChildIds:[5603631,677166670], SwitchPackages:[{SwitchId:2369160351,NodeIds:[677166670]},{SwitchId:4098848842,NodeIds:[5603631]}], SwitchParams:[{NodeId, IsFirstOnly:false, ContinuePlayback:false, OnSwitchMode:"PlayToEnd", FadeOutTime:0, FadeInTime:0}×2]`.

Example MusicSwitchContainer (`1052896423`): `MeterInfo {GridPeriod:9320.388, Tempo:103, TimeSig 4/4}, Stingers:[], MusicTransitionRule:[{SrcIds:[-1],DestIds:[-1],SrcRules:{TransitionTime:0,FadeCurve:"Linear",SyncType:"ExitMarker",PlayPostExit:true},DestRules:{TransitionTime:0,JumpToId:0,JumpToType:"StartOfPlaylist",EntryType:"EntryMarker",PlayPreEntry:true}}], IsContinuePlayback:true, Mode:"Mode_BestMatch", Arguments:[{GroupId:2359962185,GroupType:"Switch"}], DecisionTree:{Nodes:[{Key:0,Children:[{Key:1699409647,AudioNodeId:798171713…}]},…]}`.

So: a programmer aligning the port must treat **`parse_wwise.py` + `parse_audio_control.py` output as the graph** (they already walk this), and the UE dumps as name/media/radius evidence only. Any runtime behavior keyed off dump fields that are always empty (`SwitchContainerLeaves`, `AudioNodes`) would be invented — none found; the runtime correctly uses the generated JSONs.

### 2.2 Sampled events (36 stride sample + 31 distinct-shape picks; >=30 required)

Method: all 1296 dump-joined events; stride sample every ~36th sorted by EventId = 36 events (full list below), plus every distinct `(action-set, has-switch, has-state, has-rtpc)` shape (31 rows). “Reach” = SwitchContainer/StateGroups/RtpcList reachable from any Play action’s `ReferencedId` subtree in the bank. Dump path is `extracted/audio-meta/Audio/Events/<...>.json` unless noted. Media sample = first DebugNames.

Stride sample (36):

| # | Event | Dump (audio-meta/Audio/Events/…) | Bank actions | Play-reach | Media n | Handling verdict |
|---|---|---|---|---|---|---|
| 1 | Play_SliterSapPipe_SlimeExplosion_Blend_OneOff | Objects/SliterSapPipe/… | Play | rtpc×2 | 23 | Handles Play+media; RTPC curves reachable but runtime never evaluates per-node RTPC for this event (see §2.4) |
| 2 | Play_tristan_fairy_ftue_about_zipwire_01 | VO_Shipping/TristanFairy/… | Play | — | 1 | Handles (VO pin/director) |
| 3 | Play_VO_Enforcer1_63_ThiefObserved_ChasingThiefLostTargetEvaded_04 | VO_Shipping/Enemy/Enforcer1/… | Play | — | 1 | Handles via VO index triple |
| 4 | Play_tristan_fairy_ftue_lockpick_chests__doors__valuable_loot_01 | VO_Shipping/TristanFairy/… | Play | — | 1 | Handles |
| 5 | Play_VO_Enforcer1_61_ThiefObserved_ChasingThiefLostTargetEvaded_02 | VO_Shipping/Enemy/Enforcer1/… | Play | — | 1 | Handles |
| 6 | Play_Prop_Radio_AbbotsfordPark_NewsBroadcast_Long_Loop | Environment/Props/Static/Mechanical/… | Play | — | 2 | Handles first-media only; bank has layered Mixer (2nd media `AE_Beetle.wav` is a layer, never co-played by `fire_event`/`_first_event_stream`) — mishandles layering |
| 7 | Play_DynamicDetectionTensionBlend | UI/Detection/… | Play | rtpc×8 | 24 | Near-miss: port drives detection RTPC to *music player* only (`audio_manager.gd:1189-1227`), not this tension blend event’s nodes — invented binding |
| 8 | Stop_PickpocketingTool_Fairy_Chasing_Loop | Equipment/PickpocketTool/… | Stop | — | 0 | Handles via `stop_event` name-join (invented join, see C-02) |
| 9 | Play_VO_Enforcer1_90_WakingUp_RevivedByAlly_03 | VO_Shipping/… | Play | — | 1 | Handles |
| 10 | Play_VO_Enforcer1_130_BrokenObjectObserved_Chest_04 | VO_Shipping/… | Play | — | 1 | Handles (director `broken_chest` cue) |
| 11 | Play_Prop_Metallic_Industrial_Groan_Sequence | Environment/Props/Static/Mechanical/… | Play | — | 7 | Handles first-media only — sequence container mishandled (single clip, no sequence) |
| 12 | Play_VO_Enforcer1_34_CallForHelp_CallForGuards_01 | VO_Shipping/… | Play | — | 1 | Handles |
| 13 | Play_VO_Enforcer1_196_IdleAloneOnPatrol_Idle_06 | VO_Shipping/… | Play | — | 1 | Handles |
| 14 | Play_tristan_fairy_ftue_spotted_1_01 | VO_Shipping/TristanFairy/… | Play | — | 1 | Handles |
| 15 | Play_VO_Hauntstable1_474_IdleAloneOnPatrol_Idle_09 | VO_Shipping/… | Play | — | 1 | Handles |
| 16 | Play_VO_Enforcer1_HauntstableDSP_294_IdleAloneOnPatrol_NonSpoken_Idle_04 | VO_Shipping/… (media is `_03.wav` — name/media mismatch in dump) | Play | — | 1 | Handles by media join; subtitle label parser (`_vo_label_from_name`) may mislabel — cosmetic |
| 17 | Play_VO_Hauntstable1_449_NoiseHeard_HighSeverityNoiseSearching_04 | VO_Shipping/… | Play | — | 1 | Handles |
| 18 | Play_VO_Enforcer1_200_IdleAloneOnPatrol_Idle_10 | VO_Shipping/… | Play | — | 1 | Handles |
| 19 | Play_Env_Life_Ground_Cats_A | Environment/Life/… | Play | — | 11 | Handles first-media only (RandomSequenceContainer of 11 mishandled as clip 0) |
| 20 | Play_VO_Enforcer1_241_IdleAloneOnPatrol_Searching_ExitPhase_01 | VO_Shipping/… | Play | — | 1 | Handles |
| 21 | Play_Prop_Int_Switch_Generic_Button_OneOff_01 | Environment/Props_Interactive/Switches/… | Play | — | 3 | Handles first-media only |
| 22 | Play_VO_Hauntstable1_371_ThiefObserved_ChasingThiefLostTargetFound_01 | VO_Shipping/… | Play | — | 1 | Handles |
| 23 | Play_RevivePlayer_Start | Ability/RevivePlayer/… | Play×3 | rtpc×1 | 11 | Mishandles: 3 Play actions collapsed to 1 clip (`fire_event` first-clip rule); RTPC ignored |
| 24 | Play_VO_Hauntstable1_321_ThiefObserved_LostTargetToPatrol_07 | VO_Shipping/… | Play | — | 1 | Handles |
| 25 | Play_BlastWand_Active_Loop | Equipment/BlastWand/… | Play×2 | — | 6 | Mishandles multi-Play (start+loop layers → 1 clip `_bed_stream` duplicate-loop or one-shot) |
| 26 | Play_Prop_Int_Window_Close | Environment/Props_Interactive/… | Play | — | 2 | Handles first-media only (variation pick is clip 0 always — see C-06) |
| 27 | Play_Ability_Sleep_Cast | Ability/… | Play | — | 3 | Handles first-media only |
| 28 | Play_Prop_Int_Door_Secret_Bookcase_Latch | Environment/Props_Interactive/Doors/… | Play×2 | — | 8 | Mishandles multi-Play |
| 29 | Play_Prop_Static_Pipe_E | Environment/Props/Static/Pipes/… | Play | — | 1 | Handles |
| 30 | Play_VO_Enforcer1_35_CallForHelp_CallForGuards_02 | VO_Shipping/… | Play | — | 1 | Handles |
| 31 | Play_Ability_RetributionCloak_Loop | Ability/RetributionCloak/… | Play,Play,Stop | — | 2 | Mishandles: embedded Stop ignored; 2 Plays → 1 clip |
| 32 | Play_Amb_Weather_Ext | Weather/… | Stop×3,Play×3 | rtpc×2 | 29 | Mishandles: pre-Stops ignored, 3 Plays → 1 clip, weather RTPCs never driven (port has no wind/rain RTPC caller except rain intensity at mission start) |
| 33 | Play_Impact_Projectile | Weapon/Impacts/… | Stop,Play | switch×5 | 13 | Handles Play media; switch selection only via `select_media` ban if caller uses footstep path — `fire_event` bypasses `select_media` entirely (see §2.4) |
| 34 | Play_VO_Hauntstable1_386_ThiefObserved_ChasingThiefLostTargetEvaded_08 | VO_Shipping/… | Play | — | 1 | Handles |
| 35 | Play_Amb_BeautifulCorner_Interior_Main | Environment/BeautifulCorner/… | Play | — | 0 | Mishandles/invents: zero-media event; `_bed_stream` returns null → bed silently absent, while authored room volume posts it (see §3) |
| 36 | Play_Amb_AbbotsfordPark_Exterior_Rooftops | Environment/AbbotsfordPark/… | Play | — | 15 | Handles as legacy bed/emitter (first-media loop) — sequence mishandled |

Distinct-shape picks (bank-action evidence the stride sample misses; all 31 verified):

| Event | Actions | Reach | Verdict |
|---|---|---|---|
| Play_Jump_Launch_Character_Switch | Play | switch×2 | Switch media selection not applied by generic `fire_event` — mishandled |
| Play_Jump_Land_Character_Switch | Play×4 | rtpc×5, switch×10, state×2, 236 media | Heavily mishandled: 4 Plays→1 clip, switches/states/RTPCs ignored on generic path |
| Play_FS_Player_Walk | SetGameParameter,Play×5 | switch×13, state×12, rtpc×19, 319 media | The one event the port *does* handle properly (`_footstep_clip_control` + `select_media` ban + layers) — KEEP anchor |
| Play_Eqp_PoisonDart_HitPlayer | Play,SetGameParameter | rtpc,switch | SetGameParameter action dropped — mishandled |
| Play_Obj_PickableLock_Break_Jammed | Play,Stop,Play | rtpc,switch | Embedded Stop dropped |
| Play_Local_Character_isFalling | SetGameParameter only, 0 media | — | Dropped silently (no Play) — `parse_wwise` keeps `play:false`; runtime `has_event` false-negative risk |
| Play_Prop_Int_Door_Secret_Bookcase_CloseFinished | Play,Stop | switch | Stop dropped |
| Play_Env_Prop_Dyn_AirShip_01 | ResetGameParameter,Play | rtpc | Reset dropped |
| Play_Eqp_Firecracker_Sizzle | Play,PlayEvent | rtpc | PlayEvent (nested event) dropped — no recursive post |
| Play_Eqp_SlimeTool_Splatter_Impact_Land | Play,SetGameParameter | rtpc×3 | SetGameParameter dropped |
| Play_Mus_Stinger_EscapePoint_Complete | Play,Stop×4,Play,Play,Stop | rtpc | Multi-action music event collapsed; port instead routes via `MUSIC_EVENTS` kind table |
| Play_Ability_Hotwire_Travel_Local | Play,SetGameParameter | — | SetGameParameter dropped |
| UnMute_Music / Mute_Music | SetBusVolume+UnMute / SetBusVolume+Mute | — | **No runtime handler at all** — bus mute/volume actions unimplemented (grep: no Mute handling in `.gd`) |
| MuteVO_Enemy / UnMuteVO_Enemy | Mute / UnMute | — | No handler |
| Play_Eqp_SlimeTool_HitPlayer | SetGameParameter,Play | switch | SetGameParameter dropped |
| Play_Weapon_Scourge_Equip_Blend | Play,Play | state×1 | State override dropped (recorded only) |
| Play_Ability_Disguise_Removed | Play,Stop,Stop,ResetGameParameter,SetGameParameter,Play | rtpc,switch | 4 of 6 actions dropped |
| Stop_Player_Sprinting_MovementWind | Stop,SetGameParameter×2 | — | `stop_event` handles Stop half; SetGameParameters dropped |
| Play_Player_VO_Exertion_Long_Exhale | Play | switch×3,state×2 | Switch/state dropped on VO path |
| Play_Amb_ThievesDen_Exterior_Main | Play,PlayEvent | — | PlayEvent dropped |
| Play_VO_Player_PickupLoot_Major | PlayEvent,Play | switch | PlayEvent dropped |
| Stop_Obj_EscapePoint_Summoning | Stop,Stop,PlayEvent | — | Stop handled by name-join; PlayEvent sting dropped |
| Stop_Eqp_PoisonDart_Effect | Stop,Play,SetGameParameter | switch | Mixed — Stop half handled, Play sting + param dropped |
| Play_Ability_Hotwire_Electrocute_Cast | Play,Play,Stop,Stop | — | Stops dropped |

**Summary of sampled handling:** plain single-Play/single-media events (the VO bulk, ~90% of dumps) are handled correctly by clip resolution. Everything else is mishandled in three systematic ways: (i) multi-Play events play only the first resolvable clip (`audio_manager.gd:1835-1852 _first_event_stream`, `3496-3555 fire_event`, `_bed_stream 2904`); (ii) non-Play bank actions (Stop/SetGameParameter/Reset/PlayEvent/Seek/SetBusVolume/Mute/UnMute — 927 of 4313 live bank actions, `parse_wwise.py:565-567` comment A1-L5-16) are parsed into `audio_wwise.json events[].actions[]` but **never executed** by any `.gd` consumer (grep `actions` in scope `.gd` = only the VO/music locals, no `event.actions` dispatch); (iii) switch/state/RTPC selection is applied only on the footstep path and the detection→musicplayer binding — generic `fire_event`/`play_cue`/`play_vo_line` play media with no `select_media` filter.

### 2.3 Invented fallback behaviors — CUT candidates (1)

Each entry: behavior with **no dump evidence**, file:line, why invented, consumers at risk. Line counts are function-body spans (incl. doc comment) for the programmer’s cut sizing.

**C-01. Decay→`AudioEffectReverb` seed mapping (invented curves/constants).**
`audio_wwise.gd:51-70` constants + `:425-438 reverb_params_for_decay` (14 lines) + callers `:331-347 build_buses`, `:1636-1641 _base_wet_for`.
`t=clamp((decay-0.2)/9.8)`, `room_size=t`, `damping=clamp(1-0.7t,0.05,1)`, `wet=0.08+0.32t`, `predelay=clamp(decay*15,10,120)ms`, `REVERB_DEFAULT_DECAY_S=1.0` for buses with no assignment row. Authored data is only `FWwiseDecayAuxBusRow.Decay` + aux bus (`AkAudio.hpp:412`, table `extracted/json/WwiseAudio/DefaultReverbAssignmentTable.json` = 4 rows: 8.0→VERB_Cmn_Ext_World, 0.32→Room_Small, 0.45→Room_Medium, 1.0→Room_Large). No dump maps decay seconds to room_size/damping/wet/predelay. `dry=1.0` (`:343`) and `spread=1.0, hipass=0.0, predelay_feedback=0.0` (`:345-347`) are likewise Godot defaults presented as authored.
Disposition: CUT the mapping semantics. KEEP only the honest report (`convolution: unavailable:<ir>` `:368-369`) and bus creation. If a placeholder reverb is kept for audibility, it must be labelled Port-only with invented constants isolated — currently it reads as authored.
Consumers: `build_buses` report consumers in tests/QA (`bus_report`, `mix_state().authored_bus_report`); no gameplay caller depends on exact wet values (grep: `reverb_params_for_decay` only inside `audio_wwise.gd`).

**C-02. Generic Stop-by-name join + sting playback.**
`audio_manager.gd:2299-2350 _load_events` Stop registration (`_stop_targets[ev]="Play_"+suffix`, ~8 lines in span), `:1742-1815 stop_event` (74 lines), `:1816-1834 stop_state` (19 lines), `:477-486` state vars.
Bank truth: a Stop action’s `ReferencedId` names the *object* to stop (`EventAction 21676334` above), and Stop events are ordinary events whose actions list contains the Stop. The port instead synthesizes `Play_`+suffix by string surgery and halts tracked Godot players by meta/cue matching — semantics invented (a `Stop_X` need not target `Play_X` in Wwise; e.g. `Stop_Ability_Hotwire_Travel_Local` actions are `[Stop, Play, SetGameParameter]`). The “sting” (`_play_stream_2d(_first_event_stream(ev)…)` `:1807-1811`) invents playback of the Stop event’s own media. Note honest parts: misses are counted, `Mute_*` correctly refused.
Consumers: `ladder_truck.gd:263-266` (`stop_event`/`fire_event(Stop_…)`), `fire_event` Stop dispatch (`audio_manager.gd:3511`). Cutting `stop_event` breaks ladder_truck retract sound only — programmer must rewire that caller to bank-action Stop or silence.

**C-03. Fire-event bus-by-name-prefix + first-clip rule.**
`audio_manager.gd:3496-3555 fire_event` (60 lines): bus chosen by `begins_with("Play_UI_"/"Play_Amb_"/"Play_VO_"/"Play_Mus_")`, stream = first resolvable clip. Bank truth: bus comes from the Play action’s referenced node ancestry (`parse_wwise.py resolve_reference :441`, emitted as `events[].bus`). Prefix routing invents bus semantics (e.g. `Play_Amb_*` events whose Play target sits on an SFX bus would misroute) and silently drops layered/sequence/multi-Play structure (see sample rows 6,11,19,23,25,32).
Consumers: `guard_ai.gd:1117`, `vault_door.gd:506`, `ladder_truck.gd:227-229`, `clue_item.gd`, `ui_toast.gd`, `pickpocket_fairy.gd`. High breakage risk — align to `events[].bus` + `events[].actions[]` instead of cutting blind.

**C-04. Tag alias table + noise-volume formula + `_resolve_tag` synonyms.**
`audio_manager.gd:3556-3586 _resolve_tag` (31 lines), `:3596-3610 _on_noise_emitted` volume `clampf((loudness-6)*1.5,-10,4)` (`:3608`), `:3587-3595 play_sfx`.
No dump maps gameplay tags (`takedown→blackjack`, `moth/chime→fairy`, `gate→door`, `lock→lockpick`…) or loudness metres to dB with that formula. `tools/convert_wwise.py:60-68 FALLBACK_TAGS` + `:569 _resolve_tag_assignments` is the *proven* pin path (event+DebugName pairs, `:75-147`); the `.gd` synonym table re-invents it.
Consumers: `guard_ai`, `thief_character` via NoiseBus mirror; `play_sfx` callers in UI. CUT synonyms; keep only exact pinned tags.

**C-05. Footstep token pools + cross-gait/wood fallbacks + scene-surface rules.**
`audio_manager.gd:2447-2491 _build_footstep_pools` (substring surface keys `:399-407`), `:2492-2508 _scene_surface` (map rules: den→wood, guildhall stone/wet, manor wood/stone, default stone), `:2547-2567 _footstep_clip` (gait fallback `[gait,walk,jog,run,crouch]` then any-wood then any-pool), `:2612-2644 play_footstep` token fallback.
Bank truth: `Play_FS_Player_{Walk,Run,Jog,Crouch}` switch packages (`FS_Material`/`FS_Layers`/`Character_Movement_Mode`) select media by MediaId (`audio_control.gd select_media` ban logic, `parse_audio_control.py` docstring measured: Stone leaves 44/319). Substring matching on DebugName, invented map→surface defaults, and “any pool” fallback have no dump evidence and can play the wrong surface audibly (code comment `:2635` admits layer derivation “cannot recover Grass/Foliage from the collapsed earth token”).
Consumers: `thief_character.gd:3408-3412` only. CUT token path once control plane is mandatory; keep `_footstep_clip_control`/`_layer_clip_control` (authored).

**C-06. `_scene_surface` preferred-win + `_is_indoor` ceiling-ray env + `_sync_environment` reverb re-parent.**
`audio_manager.gd:2492-2546` (55 lines), `:1365-1416 _sync_environment/set_environment/_route_bus_reverb` (52 lines), `:1417-1426 authored_attenuation` wrapper.
Indoor test is a 10 m upward ray (`:2521-2546`) — invented proxy for authored `Weather_isExterior` state + room volumes. Effect is re-parenting Ambience/SFX bus outputs through one VERB bus (`set_environment` decay kinds) — invented send semantics (Godot one-output limitation is real, but choosing exterior/world bus for *all* gameplay buses has no dump basis; authored routing is per-emitter AuxSendLevel, `AkAudio.hpp:393 AuxSendLevel`, `UAkRoomComponent`).
Consumers: internal `_process` poll; `parity_governance.gd` calls `set_environment` (grep hit). CUT env re-parent; keep `Weather_isExterior` state set (authored group exists, `AudioControl.set_state`).

**C-07. Occlusion gain/cutoff formulas + wall dB (values NOT proposed here).**
`audio_wwise.gd:104-114` constants (`OCCLUSION_WALL_DB=-12.0`, floor, cutoff 400–22000), `:605-645 occlusion_gain_db/occlusion_cutoff_hz/apply_occlusion`; `audio_manager.gd:224-226` (`OCCLUSION_WALL_DB_FALLBACK=-12.0`, min-hit 0.4 m), `:1459-1541 _occlusion_cfg/occlusion_gain_db/occlusion_cutoff_hz/_occluded`, `:3840-3844` application in `_play_stream_3d`.
Authored evidence is only `TransmissionLoss=1.0` on all 31 surface rows (`extracted/json/WwiseAudio/DefaultGeometrySurfacePropertiesTable.json`, also `audio_mix.json` occlusion block) and `FWwiseGeometrySurfacePropertiesRow.TransmissionLoss` (`AkAudio.hpp:418`). `-20*log10(loss)`, `wall_db*loss`, `20000*loss²` clamped are invented models. Per brief: **no values proposed**; disposition is CUT-or-sentinel. Note `hearing_occlusion.gd` (read-only) correctly keeps its multiplier `STILL_UNVERIFIED` sentinel 0.0 (`hearing_occlusion.gd:84-90` approx, header `:29-44`) — the playback-occlusion path should match that honesty.
Consumers: `_play_stream_3d` only (internal). No external caller of `occlusion_gain_db` outside scope files (grep).

**C-08. Attenuation curve flattening: least-squares unit_size fit + radius-ratio fallback + cm→m rescale.**
`audio_wwise.gd:84-103` constants (`UNIT_SIZE_RADIUS_RATIO=0.1`, `DEFAULT_MAX_DISTANCE_M=60.0`, `AUDIBLE_FIT_FLOOR_DB=-24`), `:524-580 attenuation_for` (incl. curve-end rescale `:549-570` — “bank stores abscissa in cm space” inferred from 2 sharesets), `:1670-1694 _unit_size_for` (log-domain least squares).
Authored curves exist (23 Attenuation objects, dB GraphPoints) and `MaxAttenuationRadius` per event dump is authored — those are KEEP. Invented: (i) fitting one Godot `unit_size` to the whole curve, (ii) `max_distance*0.1` when no plateau, (iii) 60 m default, (iv) curve-end normalization. `audio_manager.gd:1427-1458 _apply_authored_attenuation` fallback to 60 m inverse when `found=false` likewise invented.
Consumers: `_play_stream_3d`, `_replace_loop_cue`, `start_map_emitters` (internal). CUT fit; if Godot cannot express curve, report `found:false`/curve verbatim and let caller decide — do not stamp fitted unit_size as authored.

**C-09. Mastering chain invention: flat EQ10 + limiter ceiling hunt + -0.3 dB default.**
`audio_wwise.gd:71-83` constants, `:1492-1548 _build_master_chain`, `:1549-1589 _authored_limiter_ceiling` (walks `AkPeakLimiterFX`/`MasteringSuiteFX` params, accepts any key matching `CEILING_KEYS`, range −60..+6, clamps −24..0).
Bank lists plugins `AkPeakLimiter`(7208963), `MasteringSuite`(12189699) in `AKPluginList` but authored ceiling params are absent in most banks (code `:79-80` admits). Flat EQ10 (“params not present”, `:83`) plus invented ceiling key-guessing manufactures a mastering chain.
Consumers: `build_buses` report only. CUT chain; keep plugin-name reporting from `fx[]`.

**C-10. Default exterior send graph (re-parent all gameplay buses).**
`audio_wwise.gd:1590-1618 _build_default_sends`, `:1619-1625 _default_exterior_bus`, `:404-410 apply_default_sends`, `:146-153 REVERB_DEFAULTS` (`interior→VERB_Cmn_Int_Room_Medium`, `exterior→VERB_Cmn_Ext_World`).
No dump authorizes sending SFX/Ambience/Music/UI/Dialogue through the exterior world reverb. Authored sends are per-node `AuxParams.AuxIds/SendLevel` in bank objects and per-room `AuxSendLevel` (`AkAudio.hpp:394`/`:948`). Amount is always `0.0` (`:1605`) — fake-success-shaped report (`status:"routed"`).
Consumers: `build_buses` + `audio_manager._ensure_buses` second call (`audio_wwise.gd:296-303`). CUT; route only where authored aux data exists.

**C-11. Bed trims calibrated to capture RMS + fallback trims + fade defaults.**
`audio_manager.gd:80-114 BED_CLIP_RMS_DB/BED_TARGET_DBFS/BED_TRIM_DB`, `:122 GRAMOPHONE_TRIM_DB=-5.2`, `:123-124 UI_DB/COUNTDOWN_DB`, `:129 VO_DB=-6.0`, `:378-385 MUSIC_TRIM_DB=-10.0/MUSIC_FADE_FALLBACK_S=0.6`, `:3484-3495 _ambience_trim_db` + `AMB_FALLBACK_DB/MUSIC_FALLBACK_DB=-10.0` (`:3478-3482`).
Targets cite KEYFRAME capture measurements (`docs/reference/clip_1795033698901`) and ffmpeg astats — capture calibration, not shipped-asset evidence. Bank bus volumes exist (`AudioBus.volume_db` via `parse_buses`, `_authored_bus_volume` reported-not-applied `:1393-1400`) but are deliberately unused (`:159` limitation) while capture trims drive levels. `trim_db-20.0` fade-start (`start_bed :3026`, `start_event_bed :3175`, `_start_music_event :1962`) is invented.
Consumers: every bed/music/UI/VO path. CUT capture trims as *authored* claims; if kept as mix overlay they must live solely in `game/data/expansion/audio_mix.json` (already the documented home, `:144` and overlay `note`) with code defaults removed/fail-closed.

**C-12. Emitter cap + nearest-N selection.**
`audio_manager.gd:221 EMITTER_CAP=24`, `:1606-1627 _nearest_emitters`, `:1560-1605 start_map_emitters` cap branch.
Authored emitters: 90 placed (code `:218-220`) / parse emits all `ambience.emitters[]`. No dump authorizes dropping all but nearest 24 or the 16-voice budget rationale (`:220`). Selection silently changes authored soundscape per map.
Consumers: `play_bed_scene` internal. CUT cap or make it explicit UNKNOWN truncation counted in `mix_state` (valid-loaders count currently only `active_emitters`).

**C-13. Voice stealing / dedupe / loop-handle invention.**
`audio_manager.gd:60 MAX_VOICES=16`, `:66 CUE_DEDUPE_MS=120`, `:411-418` steal bookkeeping, `:3662-3678 _cue_duplicate`, `:3909-3936 _steal_voice_if_full/_prune_dead_voices`, `:3699-3744 _replace_loop_cue`, `:70 LOOP_CUES`.
Wwise has its own voice/virtual-queue limits (`VirtualQueueBehavior`, `MaxNumInstance`, `BelowThresholdBehavior` in bank `BaseParams.AdvSettingsParams` — e.g. SwitchContainer example §2.1). 16/120ms/steal-oldest are Godot-plumbing choices presented without per-event authored limits. Partially legit as *plumbing* (see K-03) but the numbers/semantics are invented and affect audibility (drops fights).
Consumers: all one-shot paths. Keep mechanism, CUT invented constants as authored — re-label Port-only with reason, or source per-event `MaxNumInstance` from bank.

**C-14. Car-horn double-blast + gramophone spatialization guesses.**
`audio_manager.gd:3447-3483 play_car_horn/_horn_second_blast` (0.15 s replay — capture S13), `:3322-3354 start_gramophone` (`max_distance=30.0`, inverse model), `:3371-3386 _gramophone_anchor` scene-tree name search for `DenGramophoneArea`.
Bank: car horn is one event (`Play_Obj_Vehicle_Car_Horn_OneOff` pin `:233`); double-honk timing is capture-derived. Gramophone authored chain is `BP_Phonograph.StartMusicEvent` + `AkComponent on PhonographSpeaker` (code `:442-443` admits anchor is port-searched). 30 m radius invented (authored attenuation for phonograph event not consulted).
Consumers: `street_car.gd:156`, `den_gramophone_area.gd`. CUT replay/radius invention; play authored event once with authored attenuation.

**C-15. VO director cue→triple mapping, priorities, cooldowns, priority-hold.**
`vo_director.gd:44-704` tables (`GUARD_CUES`, `GUARD_BEAT_CUES`, `EVENT_CUES`), `:791-813 cooldown_remaining` logic usage, `:894-983 _pick`, `:690 PRIORITY_HOLD_S=2.0`.
Header `:16` honestly labels mapping `STILL_UNVERIFIED`. Invented specifics: every `priority` (5–60), `cooldown_s` (5–60 s), hold window, round-robin rotation (`:958-960`), per-triple cooldown keying. Shipped evidence instead is `DT_VoiceOverPriority.json` (PriorityTag→101–504), `DT_Audio_VoiceStateInfo.json` per-row `CooldownMin/Max, PriorityTag, Interrupting, TagsThatBlock, RequiredTags`, and VOLC conditionals (§4) — none consumed. 645 `Play_VO_*` lines themselves are authored; *which* line plays for a port transition is invented.
Consumers: `guard_ai.gd:1720,923,2837`, `loot_inventory`, `loot_stash`, `vault_door`, `thief_character` (via `play_vo_*`). CUT invented numbers; selector skeleton (refuse-don’t-invent) is KEEP (K-04).

**C-16. Detection→music-player RTPC binding + poll cadence.**
`audio_manager.gd:1216-1251 _sync_detection` (250 ms poll `DETECTION_POLL_MS :217`, max suspicion), `:1189-1215 set_detection_level` applying `MusicRandomSequenceContainer` node curve gain+pitch to the single music player, `:2132-2161 authored_rtpc_state` reporting-only for other RTPCs.
Bank: `Character_Enemy_Detection_Level_RTPC` has 24 node rows, 3 on music containers (code `:156-158`). Applying one music-node curve to *the* music player while the authored tension-blend event (`Play_DynamicDetectionTensionBlend`, sample #7) goes un-driven is an invented binding. Pitch-to-player (`_apply_music_rtpc :1228`) likewise.
Consumers: internal poll only. CUT binding; record RTPC value (authored) without applying.

**C-17. `select_media` fail-open + authored-default fallback.**
`audio_control.gd:948-1016 select_media`: identity when unloaded/no data; authored `DefaultSwitch` package when selected missing (`:981-996`); **returns input unchanged if ban would empty the event** (`:1011-1014`, comment “fail-open: a port must never go silence because a value is unset”).
Wwise semantics: unset switch uses container `DefaultSwitch` (authored, KEEP that leg); empty-result fail-open invents playback Wwise would not produce (silent fake-success inverse — fake *sound*). Degraded-identity on missing JSON is documented (`:46-50`) but still invents selection.
Consumers: footstep control path only. ALIGN: keep DefaultSwitch leg; CUT fail-open-empty leg (return [] and let caller refuse loudly).

**C-18. Curve evaluation approximations presented as values.**
`audio_control.gd:52-56` header + `:643-680 evaluate_curve`: Constant/Linear exact; Exp/Log/SCurve evaluated *linearly* (`:665-669` counted in `curve_report`). Gain/pitch/lowpass getters (`:601-628`) return approximated numbers indistinguishable to callers from exact ones. `_find_curve` most-nodes heuristic (`:1220-1240`, header `:22-24` “documented, deterministic”) picks a curve for a one-player port — binding invented, though disclosed.
Consumers: `gain_db/pitch_scale/low_pass_hz` via `audio_manager` RTPC paths. ALIGN: return sentinel/refusal for non-Linear segments or surface `approximated:true` to caller; CUT most-nodes pick when node unknown (return 0.0 + report).

**C-19. Loyalty-of-last-resort fallbacks in `audio_manager` degraded paths.**
Examples (each invents audible semantics when generated JSON absent):
- `play_bed_scene` legacy beds (`:3189-3231`): rain/den/guildhall keys by substring map match.
- `music_event_for` (`:1658-1675`): literal `MUSIC_FALLBACK_PINS` table (`:363-377`) duplicates `audio_wwise.MUSIC_EVENTS`.
- `_footstep_clip` cross-gait (C-05) and `play_footstep` → `_play_at("footstep")` (`:2633-2635`).
- `_resolve_pin` empty-media-sub = first clip (`:2351-2375`, also used by `vistara_equip`/`candelabra_*` pins `:270-292` with `""` sub — comment admits “plays first instead of inventing a variant” yet still invents the pick).
- `start_music_for_state` (`:1710-1741`): port-state→kind invention (mission_begin→mission MX etc.) with no bank trigger evidence; kinds themselves honest via `MUSIC_KIND_UNSTARTED :348-357`.
Disposition: CUT degraded-kinematics paths or make them fail-closed (return false + degraded_reason). Fresh-clone silence is honest; wrong-surface/wrong-bed playback is fake-success which AGENTS.md forbids (“Faked success is the one unforgivable shortcut”).

**C-20. UI aliasing + countdown fallback-to-click.**
`audio_manager.gd:2786-2849 play_ui` alias chains (`hover→ui_hover` etc. — partially pinned, keep pinned legs), `:2850-2864 play_countdown_tick` falls back to `play_ui("click")` when pin unresolved (`:2854`) — wrong clip presented as tick. `wire_hover_sfx :2768-2784` recursive button hookup is plumbing (KEEP mechanism) but hover cue itself is pin-only.
Consumers: 15 UI files (grep §5). CUT click-fallback; unknown cue already correctly refuses in `play_ui` post-A5-15 (`:2828-2837` comment).

**C-21. `_vo_label_from_name` subtitle synthesis.**
`audio_wwise.gd:1729-1769` parses `Play_VO_<speaker>_<line>_<verb>_<state>_<severity>_<variant>` by token position. Header (`audio_manager.gd:36-39`, `audio_wwise.gd:794-800`) admits no authored text exists; labels are “functional descriptors”. Risk: misparse (sample #16 name/media mismatch; speakers with underscores split wrongly — code takes only `speaker_parts[0] :1762`). CUT as subtitle *content*; keep only when `_vo_lines` record exists (`_vo_format`), else empty.
Consumers: `hud.gd:353` subtitle surface, `play_vo_line` emit. Low breakage.

**C-22. `room_bed_for` alphabetical-first-volume pick.**
`audio_wwise.gd:716-740`: among authored room beds for a map basename, picks lexicographically smallest `volume` name. No dump defines “first room” semantics; authored selection is spatial (listener inside volume, Priority). Invented deterministic pick presented as `room_bed_for(map_id)`.
Consumers: `audio_manager.play_bed_scene/_autostart_scene_bed` (single base bed). CUT pick; expose all beds + Priority, select by position when T09 geometry lands (§3).

### 2.4 KEEP but needs Steam-anchor re-citation (2)

These behaviors have shipped evidence; current `## Port-only:` labels undersell/miscite them. Programmer: re-anchor, do not cut.

**K-01. Switch/state/RTPC setters + media ban selection.** `audio_control.gd:389-399 set_switch`, `:460-474 set_state`, `:557-569 set_rtpc` already `Steam:`-cited to `AkAudio.hpp:679/680/683`. Extend anchors: `select_media` ban math (`:948-1016`) cites `AkAudio.hpp:717 PostEvent` — add bank evidence `SwitchContainer.SwitchPackages/DefaultSwitch` + `parse_audio_control.py` contract. `set_switch/set_state/set_rtpc` bridges in `audio_manager.gd:1137/1143/1170` already Steam-cited. Gap: `state_override_rows` (`audio_control.gd:520-555`) is Port-only but rows are authored `StateGroups` overrides — anchor to bank StateGroups + `AkAudio.hpp:680`.

**K-02. Attenuation/radius/media-count reporting (not stamping).** `audio_wwise.gd:524-580 attenuation_for` curve/radius legs, `:647-668 has_event/events_2d`, `:984-1002 event_radii_m`, `audio_manager.gd:1417 authored_attenuation`. Authored: event dump `MaxAttenuationRadius` (cm) + bank Attenuation GraphPoints. Re-cite to dump paths + `UAkGameplayStatics.PostEvent` (`AkAudio.hpp:717`). The *fit/stamp* legs are C-08 CUT; reporting legs KEEP.

**K-03. Godot playback plumbing with no shipped semantics (legit Port-only mechanism).** Bus creation (`audio_manager.gd:711 _ensure_buses`, `audio_wwise.gd:292 build_buses` bus scaffolding), player lifecycle (`_play_stream_2d/3d :3813/3869`, `_on_player_finished`, `_bed_stream` loop-duplicate `:2904-2946`), clip loading via `audio_events.json` join (`_load_events :2299`), pin resolution by (event, DebugName) (`_resolve_pin :2351` with non-empty sub), pause-duck *mechanism* (values C-11). These correctly stay `## Port-only:` — reason text should name Godot AudioServer has no UE counterpart (already uniform). Do not “fix” by adding fake Steam anchors.

**K-04. VO selector refusal discipline.** `vo_director.gd:894-983 _pick` refuse paths (`unknown_triple`, `zero_media`, `cooldown`, `priority` with `ok:false` and no invented event), `audio_wwise.gd:902-916 vo_media_count` zero-media refusal, `Den`-honest gaps (Hauntstable missing triples refused `:44-51` comment). Mechanism KEEP; numbers/tables are C-15 CUT. Anchor refusals to authored index absence, not to a shipped director (none in Script — header `:10-11` correct).

**K-05. Music kind ownership honesty.** `audio_manager.gd:341-357 MUSIC_KIND_OWNERS/UNSTARTED`, `:1874-1895 music_kind_owner/unstarted`, `:1710 start_music_for_state` closable-legs only. Title anchor `MainMenu_C.MusicEvent_Play` is real (overlay `game/data/expansion/audio_mix.json` music.title_music.evidence). Re-cite owners to `extracted/json/Maps/Menus/MainMenu/MainMenu.json` + bank `MusicSwitchContainer` bindings; CUT the invented state→kind legs (C-19) but KEEP unstarted honesty.

### 2.5 Port-only legit mechanism summary (3)

Distinct from CUT: (3a) AudioServer bus/player/tween plumbing; (3b) generated-JSON loading + degraded_reason reporting (`load_data` in both helpers) — mechanism legit, but *neutral-value getters that invent playback* are C-17/C-19; (3c) QB/test surfaces (`mix_state`, `bus_report`, `curve_report`, `stop_state`) — keep as reporting, ensure they never feed back into audible decisions.

## 3. (b) Convolution reverb — disposition: NOT implementable faithfully today

### Shipped evidence (complete routing, missing samples + missing send levels)

16 aux buses `extracted/json/Audio/Reverb/**` (also `extracted/audio-meta/Audio/Reverb/**`), each `AkAuxBus` with one Media entry:

| Aux bus | AuxBusId | MediaId | IR DebugName | PackagedFile.Hash |
|---|---|---|---|---|
| VERB_Cmn_Int_Room_Small | 1417429887 | 900146024 | BOOM Library IR - R&S\MusicRoom1_3m_Ambix_o1.wav | 760978757 |
| VERB_ThievesDen_Int_MainRoom | 1554268871 | 882905996 | BOOM Library IR - R&S\MusicRoom1_3m_Ambix_o1.wav | 2049539308 |
| VERB_Cmn_Int_Room_Large | -279748621 | 406876830 | BOOM Library IR - R&S\Kitchen1_8m_Ambix_o1.wav | 1327365878 |
| VERB_Cmn_Int_Room_Medium | -259385785 | 745231995 | BOOM Library IR - R&S\Caboose1_6m_Ambix_o1.wav | 15652814 |
| VERB_Cmn_Int_Space_Large | 726775580 | 63859585 | BOOM Library IR - R&S\Club1_6m_Ambix_o1.wav | 3444167169 |
| VERB_Cmn_Int_Space_Medium | 514753298 | 371044391 | BOOM Library IR - R&S\Church4_Gallery_Ambix_o1.wav | 3330497769 |
| VERB_Cmn_Int_Space_Small | -1174962972 | 176158324 | BOOM Library IR - R&S\ChangingRoom1_Nextdoor_Ambix_o1.wav | 2983721093 |
| VERB_Cmn_Int_StairWell_Medium | 305161137 | 371044391 (shares Space_Medium IR) | same Church4 | 3330497769 |
| VERB_Cmn_Int_Tunnel_Medium | -259675022 | 262815441 | BOOM Library IR - R&S\ElevatorShaft1_8m_Ambix_o1.wav | 1072286729 |
| VERB_Cmn_Int_Tunnel_Small | -1237655356 | 352989528 | BOOM Library IR - R&S\Toilet1_1m_Ambix_o1.wav | 3110682969 |
| VERB_Cmn_Ext_World | -519018140 | 969281234 | BOOM Library IR - F&S\Town 03 40m FOA.wav | 345398404 |
| VERB_Cmn_Ext_Alley_Large | 1262795215 | 677396981 | BOOM Library IR - F&S\Fortress 05 20m FOA.wav | 181431933 |
| VERB_Cmn_Ext_Alley_Medium | -2055201509 | 2887887 | BOOM Library IR - F&S\Alley 04 20m FOA.wav | 1227850106 |
| VERB_Cmn_Ext_Alley_Small | -1513689637 | 32294679 | BOOM Library IR - F&S\Alley 03 0m FOA.wav | 1408891442 |
| VERB_Cmn_Ext_Street_Large | 1991658285 | 970527592 | BOOM Library IR - F&S\Canyon 02 Echo 40m FOA.wav | 1754822957 |
| VERB_Cmn_Ext_Street_Medium | -892129715 | 331466410 | BOOM Library IR - F&S\Metropole 05 50m FOA.wav | 4091904700 |

All `MaxAttenuationRadius=2500.0`. `extracted/json/Audio/InitBank.json` Media list (26 entries) repeats these IRs plus 10 more unused-by-aux IRs (Hills Grass, Helmet, Corridor×3, Canyon×2, ConstructionSite…). Bank `AKPluginList` includes `AkConvolutionReverb` (8323075) and `AkRoomVerb`(7733251), `AkMatrixReverb`(7536643) — `WwiseSharedAssetLibrary.json` PackagedFiles[0].BulkData.AKPluginList. All 15 distinct IR PackagedFiles in bank are `{IsWemFile:true, IsPlugin:true}` (verified: hashes 760978757, 2049539308, 181431933, 1227850106, 1408891442, 1754822957, 4091904700, 345398404, 1327365878, 15652814, 3444167169, 3330497769, 2983721093, 1072286729, 3110682969).

Routing/decay evidence:
- `extracted/json/WwiseAudio/DefaultReverbAssignmentTable.json`: 4 rows only (Decay 8.0→Ext_World, 0.32→Room_Small, 0.45→Room_Medium, 1.0→Room_Large). Struct `AkAudio.hpp:412 FWwiseDecayAuxBusRow`.
- Per-room late reverb: `AkLateReverbComponent{AuxBus}` in map dumps (§4) — e.g. Guildhall vol_0→VERB_Cmn_Ext_World, vol_1/2→VERB_Cmn_Int_Room_Large; OldManor vols→Room_Large/Room_Medium. `UAkLateReverbComponent` fields `AkAudio.hpp:788` (SendLevel/FadeRate/Priority/AutoAssignAuxBus present in class, **not serialized per-instance** in dumps — only `AuxBus`+`AttachParent` appear).
- Outdoors params struct `AkAudio.hpp:242 FAkOutdoorsRoomParameters{ReverbAuxBus, ReverbLevel, TransmissionLoss, AuxSendLevel}` — no per-instance values found in dumps searched.

### Why NOT implementable

1. **IR samples missing.** None of the 15 MediaIds exists in `extracted/audio/wwise_raw/` (5018 files `wwise_<seq>_<offset>.wav`; suffix-id join found 0/15). `convert_wwise.py:384-385,480-481,835-858` classifies them `plugin_media`/`NOT_EXTRACTED` with plugin `AkConvolutionReverbFX`; PLUG chunks are counted (`:435-440`) but never decoded to WAV. `parse_wwise.py:35-36,1364` same. `audio_manager.gd:2324-2330` warns and drops. **No PCM IR exists in evidence → cannot convolve.**
2. **Send levels missing.** Per-room `SendLevel/FadeRate/Priority` and `AuxSendLevel` (present on some RoomComponents, e.g. BeautifulCorner_0 `AuxSendLevel:0.144` — linear? dB? undocumented in dump) have no consistent authored values; `AkAudio.hpp:788/930` gives field names only.
3. **Godot has no convolution effect** (code `audio_wwise.gd:21-25,157` — accepted as engine fact; no `AudioEffectConvolution` in Godot 4.7.2). Current fallback `AudioEffectReverb` seeded by C-01 invented mapping is *not* convolution and must not be labelled as such.

**Disposition: NOT implementable** from current evidence. Programmer: CUT C-01 seed semantics; KEEP honest `convolution:"unavailable:<ir_name>"` reporting (`audio_wwise.gd:368`) with `fallback` field removed or renamed `placeholder_reverb_invented:true`. Revisit only if PLUG IR decoding lands (new evidence) — then routing/decay tables above are sufficient for bus assignment, send levels still UNKNOWN.

## 4. (c) Per-room bed swap `blocked:T09` — verdict: PARTIALLY REFUTED (block justified for geometry, refutable for events)

### What T09 means

`docs/loop/cycle5/team09.md:1` “T09 — UI, HUD, Menus, Localization” — T09 is the Cycle-5 UI team, not an audio ticket. `audio_mix.json` scene_environment: `"blocked_on":"T09 GEOMETRY (room volume bounds)"`. `docs/PLUGIN_AUDIT.md:674-675` and `REAP_PLAN.md:51` repeat “per-room beds (T09 block verify)”. In `audio_manager.gd:51-52,1382-1383,2071` the string is `bed_step:"blocked:T09"` when interior.

### What the extraction actually carries

Map audio sublevels (`extracted/json/Maps/**`):

- `Guildhall/Guildhall_Audio.json`: 401 records — AkAmbientSound 34, AkComponent 58, TATSpatialAudioVolume **6**, TATAudioRoomComponent 6, AkLateReverbComponent 6, BrushComponent 6, Model 7, BP_TATAcousticPortal_C 1 (+128 in OldManor).
- `OldManor/OldManor_Audio.json`: TATSpatialAudioVolume **114**, TATAudioRoomComponent 114, AkLateReverbComponent 114, BrushComponent 114, Model 115, portals 128.
- `OldManor/OldManor_Audio_Ext.json`, `Menus/MainMenu/BeautifulCorner_Startscreen_P.json` (12 vols): same pattern.

Per volume (verified examples):
- Actor: `TATSpatialAudioVolume{Name, ActorLabel:"Wind"/"Street"/"OldManor_P_INT_Floor1_30"/"TopFloorInterior"…, Properties:{SurfaceReflectorSet, LateReverb, Room, BrushType:"EBrushType::Brush_Add", Brush:Model_*, BrushComponent:BrushComponent0, RootComponent:BrushComponent0}}`. **No bounds/extent fields on the actor record.**
- Room: `TATAudioRoomComponent{Outer:TATSpatialAudioVolume_*, Properties:{AutoPost:true, AkAudioEvent:{ObjectName:"AkAudioEvent'Play_Amb_*'"}, AttachParent:BrushComponent0, Priority?, AuxSendLevel?, WallOcclusion:0.0, UseForNoiseStimPropagation:false}}`.
  - Guildhall_0/1/2/4/5 → `Play_Amb_AbbotsfordPark_Exterior_Rooftops`; _3 ("Street") → `Play_Amb_AbbotsfordPark_Exterior_Dark_Alley`.
  - OldManor AkSpatialAudioVolume_1/TATSpatialAudioVolume_0 → `Play_Amb_Int_RoomTone_B`; _1 → `…RoomTone_D` (114 vols, mostly RoomTone variants).
  - BeautifulCorner_0 (Priority 0.5, AuxSendLevel 0.144) → `Play_Amb_BeautifulCorner_Exterior_Main`; _1 (1.0) → `…Interior_Main`; _4 (3.0) → `…Interior_Small_Room`; _10/_11 (2.0/1.0) → `…Exterior_Forest`; _6/_7/_8 have **no AkAudioEvent** (empty rooms); _2 `bEnable:false`.
- LateReverb: `{bEnable:false (Guildhall), AuxBus:VERB_*, AttachParent:BrushComponent0}` — aux assignment authored per room.
- BrushComponent: `{Brush:Model_*, BrushBodySetup:BodySetup_*, RelativeLocation:{X,Y,Z} (cm), RelativeRotation?, RelativeScale3D:{X:1,Y:1,Z:7.0…}}` — **transform present, Model vertices/bounds absent** (`Model` records are `{Type:"Model", Name:"Model_0", Properties:{}}` empty; 7 `Bounds/Extent/BoxExtent` hits in whole Guildhall file are on other component types, not the room brushes — verified by scan). Brush scale Z varies (7.0, 8.415, 4.6, 9.0, 1.9) implying authored height via scaled unit brush, but base brush dimensions are in the unexported Model.

Class shapes: `TAT.hpp:6111 ATATSpatialAudioVolume{_alternateAudioEvent, _playRoomSoundRequirement, _playIfNoRequirement}`; `AkAudio.hpp:464 AAkSpatialAudioVolume{SurfaceReflectorSet, LateReverb, Room}`; `AkAudio.hpp:930 UAkRoomComponent{Priority, WallOcclusion, AuxSendLevel, AutoPost, ParentRoom, TransitionRegionWidth…}`; `TAT.hpp:8516 UTATAudioRoomComponent{UseForNoiseStimPropagation}`.

`tools/parse_wwise.py:880 parse_ambience` already emits `ambience.room_beds[] {map, volume, event, aux_bus}` from these records (volume = `Outer` volume name — the code’s own C-22 pick uses it). `audio_wwise.gd:1227-1255 _parse_ambience` + `:716 room_bed_for` consume it.

### Verdict

- **Room→bed-event mapping + aux bus + Priority/AuxSendLevel (where present): REFUTABLE block.** Data exists today in map dumps and is (mostly) parsed. Programmer can list beds per map, pick by Priority/position-proxy, and route aux — all without T09.
- **Inside-volume test (true brush bounds): block JUSTIFIED.** Exact containment needs Model bounds which the extraction does not carry (empty Model records). `RelativeLocation`+`RelativeScale3D` alone cannot define the box (base extents unknown). Any AABB invented from these would be guessed geometry.
- Therefore `bed_step:"blocked:T09"` as a blanket interior flag is **over-broad**: correct label is `bed_step:"geometry_unknown"` for the swap trigger, while bed *catalog* is available. `audio_mix.json` `indoor_ambience_step:null` + “no Brush bounds” note is the honest half; “T09” naming conflates UI team with geometry lane — rename to `blocked:geometry` in code (one string, `audio_manager.gd:2071` + comment `:51-52,1382`) without inventing a dB step.

## 5. (d) VO conditional layer

### 5.1 The 8 VOLC_* assets (`extracted/json/AI/VO/Conditional/`)

All are `OSEConditionalVoiceLineDataAsset` with `Properties{_voiceLineTag, _defaultVoiceVerbTag, _linesWithConditions[]?}`. `_linesWithConditions[]` = `{_tagToPlayIfConditionsMet, _tagsToPlayIfConditionsMetWithWeights[], _tagConditionsToMeet{TagDictionary[], QueryTokenStream[], AutoDescription}, _totalWeight, _cachedQueryComplexity}` — exactly `OSEVoiceLineKnowledge.hpp:4-12`. **7 of 8 have empty `_tagsToPlayIfConditionsMetWithWeights` and `_totalWeight:0`** (deterministic single-tag rows); only IdleAloneOnPatrol is weighted.

| Asset | `_voiceLineTag` | `_defaultVoiceVerbTag` | Conditional rows (tag ← query) |
|---|---|---|---|
| VOLC_BrokenObject_Inspection_Initial | VoiceLine.Conditional.BrokenObject.Inspection.Initial | VoiceVerb.Enemy.BrokenObject.Investigation.Initial | **none** (no `_linesWithConditions` key — default-only asset) |
| VOLC_BrokenObject_Inspection_Remark | VoiceLine.Conditional.BrokenObject.Inspection.Remark | VoiceVerb.Enemy.BrokenObject.Investigation.Remark.General | Remark.Door ← ALL(AI.Object.Broken.Door); Remark.Window ← ALL(AI.Object.Broken.Window); Remark.Chest ← ALL(AI.Object.Broken.Chest) |
| VOLC_Fleeing_ObservedThief_CallForHelp | VoiceLine.Conditional.Flee.ReportThiefLocation | VoiceVerb.NPC.Flee.ReportThief.Outside | Inside ← ALL(Status.Indoors) AND NONE(Location.Downstairs, Location.Upstairs); Upstairs ← ALL(Location.Upstairs); Downstairs ← ALL(Location.Downstairs) |
| VOLC_FoundCombatTarget | VoiceLine.Conditional.CombatTargetFound | VoiceVerb.Enemy.Combat.ChasingTarget | ChasingTarget.AfterLosingSight ← ALL(Combat.PreviousInteraction, Character.LostTarget); PrivateZone.FoundAfterHiding ← ALL(Combat.PreviousInteraction) |
| VOLC_Greet | VoiceLine.Conditional.Greet | VoiceVerb.Enemy.Greet.FirstObserved | Greet.ObservedInPrivateArea ← ALL(Location.InPrivateZone) |
| VOLC_IdleAloneOnPatrol | VoiceLine.Conditional.IdleAloneOnPatrol | VoiceVerb.Enemy.IdlePatrol | 6 weighted rows (94/2/2/2, total 100): [IdlePatrol, Weather.Generic, Weather.{ClearNight,Foggy,Rainy}.{Inside,Outside}, …] gated by ALL(Status.Indoors [+NONE variant], Weather.Type.{MidnightClear,DenseFog,HeavyRain}). One row’s `_tagToPlayIfConditionsMet` is literally `"None"` (HeavyRain-Inside row) — weighted list still authoritative. |
| VOLC_ObservedDowned | VoiceLine.Conditional.Observed.DownedCharacter | VoiceVerb.Enemy.Observed.DownedCharacter.General | Civilian.{Upper,Middle,Lower}Class ← ALL(AI.Character.WealthClass.{UpperClass,MiddleClass,LowClass}) |
| VOLC_PrivateZone_Detected | VoiceLine.Conditional.PrivateZone.Detected | VoiceVerb.Enemy.PrivateZone.Detected | PrivateZone.PreviouslyDetected ← ALL(Location.InPrivateZone) |

Full condition-tag vocabulary (only tags in these assets — do not invent beyond): `AI.Object.Broken.{Door,Window,Chest}`, `AI.Character.WealthClass.{UpperClass,MiddleClass,LowClass}`, `Status.Indoors`, `Weather.Type.{MidnightClear,DenseFog,HeavyRain}`, `VoiceKnowledge.Character.Location.{Downstairs,Upstairs,InPrivateZone}`, `VoiceKnowledge.Character.Combat.PreviousInteraction`, `VoiceKnowledge.Character.LostTarget`. Query form is `FGameplayTagQuery` token stream (`QueryTokenStream` ints + `TagDictionary`); `AutoDescription` strings above are the human-readable ALL/NONE expansions — programmer should parse `AutoDescription` or implement token eval, not regex tag names.

Corroborating tables (context, not VOLC): `extracted/json/Audio/Audio_Data/DT_Audio_VoiceStateInfo.json` rows keyed by VoiceVerb tag with `VoiceOverLine, CooldownMin/Max=18/30, PriorityTag, Interrupting, TagsThatBlock:["Condition.Negative"], RequiredTags:[]`; `DT_VoiceOverPriority.json` 18 rows PriorityTag→101–504; `DT_Audio_VoiceGameplayTagInfo.json` 6 rows (Status.Staggered→EmoteStaggering pri 1, Unconscious pri 5, Bamboozled pri 2, InSmoke pri 3, Electrocuted pri 4…). These are the shipped priority/cooldown source the port’s C-15 numbers should be replaced by — but mapping VoiceVerb→`Play_VO_*` event names is via `DT_Audio_VoiceStateInfo.VoiceOverLine` (`VOL_*` assets), a *different* layer from the 645-event index. Seam must not conflate them.

### 5.2 Current selector (`vo_director.gd`, 1032 lines, 18 funcs)

Header `:1-43`: “pure selector… STILL_UNVERIFIED — mapping from port cue to authored triple” (`:16`). No `knowledge|trait|conditional` consumption (grep 0 hits — confirms PLUGIN_AUDIT `:486-488`).

Selector map:

| Lines | Function | Role |
|---|---|---|
| `:705-712` | `load_index(index)` | stores `speaker→verb→state→[records]` from `AudioWwise.vo_index()` |
| `:714-748` | `is_loaded/line_count/triple_count` | counts (645 lines / 76 triples expected) |
| `:750-763` | `vo_pick_transition(prev,next,speaker,now_s)` | `GUARD_CUES["PREV>NEXT"]` → `_pick` with speaker override |
| `:765-775` | `vo_pick_event(cue,now_s)` | `EVENT_CUES[cue]` → `_pick` (speaker from row) |
| `:777-789` | `vo_pick_guard_beat(cue,speaker,now_s)` | `GUARD_BEAT_CUES[cue]` → `_pick` |
| `:791-796` | `vo_pick(cue,rows,speaker,now_s)` | generic → `_pick` |
| `:798-813` | `cooldown_remaining(...)` | per-triple elapsed vs row `cooldown_s` |
| `:815-863` | `reset/reset_cooldowns/report` | state + QA counters |
| `:865-892` | `mapped_events()` | reachability audit over all tables |
| `:894-983` | `_pick(cue,rows,speaker_override,now_s)` | **core**: iterate rows → `_rows(speaker,verb,state)` → filter zero-media (`saw_zero`) → cooldown → priority-hold (`PRIORITY_HOLD_S=2.0 :690`) → highest priority wins → round-robin `_rotation` → record cooldown/last-priority; refusals `unknown_triple/cooldown/priority/zero_media/index_absent` |
| `:984-1032` | `_refuse/_key/_rows/_media_count` | helpers; `_key` = `speaker\x1fverb\x1fstate` |

Tables: `GUARD_CUES :44-~190` (21 transitions), `GUARD_BEAT_CUES` (9 beats), `EVENT_CUES :~300-688` (~37 cues). Every row: `{speaker?, verb, state, priority, cooldown_s}` — all invented numbers (C-15).

`audio_manager.gd` VO surface: `play_vo_line :862` (playback + subtitle), `play_vo_transition :901`, `play_vo_cue :930`, `play_vo_guard_beat :951`, `play_vo :3408` (legacy 4 pins), `play_vo_event :2041` alias, `play_vo_after_loading :2215` (deferred queue, `DEFERRED_VO_MAX_WAIT_MS=6000 :2205` — invented wait). Index built in `audio_wwise.gd:1283-1332 _build_vo_index` from `vo.lines[]` — authored triples only, KEEP.

### 5.3 Seam spec ONLY (REAP-AI owns the store; no tag values invented beyond VOLC)

Programmer implements this interface in `vo_director.gd` (new section) — signatures/data only, store implementation is REAP-AI’s:

```gdscript
# --- Knowledge seam (REAP-AI provides; REAP-AUDIO consumes) ---
# Mirrors OSEVoiceLineKnowledge.hpp:37-43 UOSEVoiceLineKnowledgeBlueprintFunctionLibrary
# and :45-50 UOSEVoiceLineKnowledgeComponent{_voiceLineDataMap, _individualKnowledgeComponent}.
# All tag strings below are FGameplayTag "TagName" values exactly as in VOLC assets §5.1.

## Returns the knowledge tag container for `actor_id` (speaker instance),
## or {} when REAP-AI has no store for it. Keys are TagName strings from the
## VOLC vocabulary (§5.1); values are bool (present) — store owns truth.
func knowledge_tags_for(actor_id: String) -> Dictionary  # {String: bool}

## Evaluates one FGameplayTagQuery (as emitted in VOLC _tagConditionsToMeet:
## {TagDictionary:[TagName...], QueryTokenStream:[int...], AutoDescription:String})
## against a tag container. Returns true iff query satisfied.
## ALL/NONE semantics per AutoDescription; token-stream eval is REAP-AI's.
func tag_query_matches(query: Dictionary, tags: Dictionary) -> bool

## VOLC resolution: given a VoiceLine tag (e.g. "VoiceLine.Conditional.Greet",
## VOLC _voiceLineTag :31) and a speaker's tags, returns the chosen VoiceVerb tag:
## first _linesWithConditions row whose _tagConditionsToMeet matches →
##   _tagToPlayIfConditionsMet (OSEVoiceLineKnowledge.hpp:6);
## weighted rows → weighted pick over _tagsToPlayIfConditionsMetWithWeights
##   (:7, FVoiceLineWithWeight{TagToPlay,Weight} :14-19) using _totalWeight (:9);
## no match → _defaultVoiceVerbTag (:32). Returns "" only when asset unknown.
func resolve_conditional_verb(voice_line_tag: String, tags: Dictionary, rng_seed: int = 0) -> String

## Bridge to the 645-line index: parses a resolved VoiceVerb tag into the
## (speaker, verb, state) triple vo_director already indexes, WITHOUT inventing
## a mapping. VoiceVerb tags in VOLC use dotted hierarchies
## (e.g. VoiceVerb.Enemy.BrokenObject.Investigation.Remark.Door) that do NOT
## tokenise 1:1 onto Play_VO_<Speaker>_<Line>_<Verb>_<State>_... event names.
## Returns {} (refusal, reason "verb_unmapped") when no authored line exists
## for the verb — NEVER borrow another verb/speaker (mirrors _pick refusal :894).
## Mapping table VoiceVerb→triple(s) must be sourced from DT_Audio_VoiceStateInfo
## VoiceOverLine rows or a new producer — flagged STILL_UNVERIFIED until then.
func triple_for_verb(voice_verb_tag: String, speaker: String) -> Dictionary  # {"verb":String,"state":String} | {}
```

Consumption point (programmer): in `vo_pick_*` entry points, *before* cue-table lookup, when caller supplies `voice_line_tag` + actor tags, resolve verb → triple → `_rows`. Existing cue tables stay as fallback ONLY if labelled STILL_UNVERIFIED; ideally deleted once seam + verb→triple producer land. `GetVoiceVerbFromKnowledge(Actor,Target,VoiceLine)` (`OSEVoiceLineKnowledge.hpp:40`) maps to `resolve_conditional_verb` with Target tags merged (store decides merge); `GetVoiceVerbFromConditionalLineWithTagContainer` (`:41`) is the explicit-container variant = `resolve_conditional_verb(tag, container)`.

**Unknowns:** token-stream integer opcode meanings (only AutoDescription expansions verified); weighted-pick RNG (shipped uses UE rand — port must accept seed, never `randi()` unseeded in selector); VoiceVerb→Play_VO triple mapping (no producer exists — `parse_wwise.py parse_vo :1048` emits speaker/line/verb/state from *event names*, not VoiceVerb tags).

## 6. (e) WwiseNiagara usage hunt — verdict: NO SHIPPED USAGE FOUND

- Class: `WwiseNiagara.hpp:4 UNiagaraDataInterfaceWwiseEvent{EventToPost, GameParameters[UAkRtpc*], bLimitPostsPerTick, MaxPostsPerTick, bStopWhenComponentIsDestroyed}` — single-class bridge.
- Scan: all `extracted/json/Art/Effects/**` NS_* systems + `extracted/json/VFX/**` = **422 JSON files scanned; 0 contain `Wwise`, `NiagaraDataInterfaceWwise`, or `AkAudio`** (full-text grep). `grep -rln "NiagaraDataInterfaceWwiseEvent|WwiseNiagara"` over all `extracted/json/` = 0 hits. `TAT.hpp` grep for `NiagaraDataInterfaceWwise|WwiseEvent` = 0 hits.
- Port side: `grep -rn "niagara-wwise|WwiseNiagara|NiagaraDataInterfaceWwise" game/src tools/` = 0 hits (confirms PLUGIN_AUDIT WwiseNiagara row). Niagara events ported separately (`vfx/niagara_event_bridge.gd` per PLUGIN_AUDIT) without Wwise posting.

**Disposition: DO NOT PORT.** No shipped system uses the DI; implementing it would invent behavior. Keep OPEN-RE-GAP label; revisit only if a future dump wave exposes NS systems with DI references (current dumps show none). Breakage risk of CUT (i.e. not implementing): zero — no consumer exists.

## 7. Consumers / breakage map (for every CUT candidate)

External consumers found by grep of `game/src/**` + `tools/*.py` excluding the four scope `.gd` files (method-name search; internal-only = “—”):

| CUT | External consumers | Risk |
|---|---|---|
| C-01 reverb seed | — (report/tests only) | Low: report field changes |
| C-02 stop_event | `ladder_truck.gd:263-266` | Med: retract sound |
| C-03 fire_event bus/first-clip | `guard_ai.gd:1117`, `vault_door.gd:506`, `ladder_truck.gd:227`, `clue_item.gd`, `ui_toast.gd`, `pickpocket_fairy.gd` | **High**: 6 callers; align to bank bus/actions, don’t blind-cut |
| C-04 tag synonyms | NoiseBus mirror internal; `play_sfx` UI callers | Med |
| C-05 footstep tokens | `thief_character.gd:3408` | Med (single caller, authored path exists) |
| C-06 env re-parent | `parity_governance.gd` (`set_environment`) | Low |
| C-07 occlusion formulas | — external (internal `_play_stream_3d`) | Low |
| C-08 attenuation fit | — external | Low |
| C-09 mastering chain | — (report) | Low |
| C-10 default sends | `audio_manager._ensure_buses` internal | Low |
| C-11 capture trims | all bed/music/UI/VO paths (15+ UI files via `play_ui`) | **High if blind-cut**: move values to overlay first |
| C-12 emitter cap | internal | Low |
| C-13 voice/dedupe numbers | all one-shot paths | Med: keep mechanism, relabel numbers |
| C-14 horn/gramophone | `street_car.gd:156`, `den_gramophone_area.gd` | Low |
| C-15 VO tables/numbers | `guard_ai.gd:1720,923,2837`, `loot_inventory/stash`, `vault_door.gd:559`, `mission_controller.gd:7962`, `thief_character.gd:3614` | **High**: rewire to seam + DT tables |
| C-16 detection binding | internal poll | Low |
| C-17 select_media fail-open | footstep path internal | Low |
| C-18 curve approx/most-nodes | RTPC paths internal | Low |
| C-19 degraded fallbacks | `mission_controller.gd:1526,3466` (beds), many UI (`play_ui`) | Med-High: fail-closed changes fresh-clone audibility |
| C-20 click fallback | UI callers | Low |
| C-21 subtitle synthesis | `hud.gd:353` | Low |
| C-22 room_bed_for pick | internal bed start | Low |

Tools consumers: `tools/manifest_audit.py:259-272,404-409` (producer registry for parse_wwise/convert_wwise/gen files), `tools/check_gate_ratchet.py:1192,1233` (test pins `test_convert_wwise_stamp`, `test_parse_wwise_actions_a1`), `tools/test_a5_vo_rows_pytest.py:17` (reads generated `audio_wwise.json`), `tools/extract_audio.py:6,333` (feeds convert). Cutting producers breaks manifest audit — keep producers, cut runtime semantics.

## 8. FINAL RECOMMENDATIONS

### RECOMMENDED CUT LIST (file:line ranges + counts)

Line counts = span incl. doc comment (approx, for sizing; programmer verifies with `sed -n`).

| ID | File:lines | ~lines | Action |
|---|---|---|---|
| C-01 | `audio_wwise.gd:51-70,425-438,331-347,1636-1641` | ~55 | Cut decay→reverb mapping; keep unavailable-IR report |
| C-02 | `audio_manager.gd:1742-1834,477-486` + Stop reg in `:2299-2350` | ~110 | Cut name-join Stop; rewiring ladder_truck to bank actions or silence |
| C-03 | `audio_manager.gd:3496-3555` (prefix bus + first-clip legs) | ~60 | Align to `events[].bus/actions`; do not blind-delete (6 callers) |
| C-04 | `audio_manager.gd:3556-3610` | ~55 | Cut synonym table + noise dB formula |
| C-05 | `audio_manager.gd:2447-2567,2612-2644` (token legs) | ~150 | Cut token pools/fallbacks; keep authored control legs |
| C-06 | `audio_manager.gd:1365-1416,2492-2546` | ~105 | Cut env ray + bus re-parent |
| C-07 | `audio_wwise.gd:104-114,605-645`; `audio_manager.gd:1459-1541,3840-3844` | ~140 | Cut/sentinelize occlusion gain+cutoff (no values proposed) |
| C-08 | `audio_wwise.gd:84-103,549-570,1670-1694`; `audio_manager.gd:1427-1458` fallback legs | ~90 | Cut fit/ratio/60m defaults; keep reporting |
| C-09 | `audio_wwise.gd:1492-1589` | ~98 | Cut EQ/limiter chain build |
| C-10 | `audio_wwise.gd:1590-1625,404-410` | ~45 | Cut default exterior sends |
| C-11 | `audio_manager.gd:80-129,378-385,3478-3495` defaults (values → overlay only) | ~70 | Move-or-delete capture trims |
| C-12 | `audio_manager.gd:221,1606-1627` | ~25 | Cut emitter cap selection |
| C-14 | `audio_manager.gd:3447-3483,3322-3354` radius/replay legs | ~50 | Cut double-blast + 30m guess |
| C-15 | `vo_director.gd:44-704` tables’ priority/cooldown numbers + `:690` hold (keep refusal skeleton `:894-983`) | ~660 of 1032 | Cut invented numbers; rewire to DT_VoiceOverPriority + DT_Audio_VoiceStateInfo + §5.3 seam |
| C-16 | `audio_manager.gd:1189-1251` binding legs | ~40 | Cut detection→musicplayer application; keep RTPC recording |
| C-17 | `audio_control.gd:1011-1014` fail-open-empty leg | ~5 | Cut (return [] loudly) |
| C-19 | `audio_manager.gd:1658-1675,1710-1741,3189-3231,2351-2375` degraded legs | ~120 | Fail-closed replacements |
| C-20 | `audio_manager.gd:2854` click fallback | ~3 | Cut |
| C-21 | `audio_wwise.gd:1729-1769` name-parse leg | ~40 | Cut; keep record-format leg |
| C-22 | `audio_wwise.gd:716-740` pick leg | ~15 | Expose all beds; no alpha pick |

**Total cut/align mass ≈ 1,750 lines** (of 8,066 in the four `.gd` files), concentrated in `vo_director` tables (~660) and `audio_manager` degraded/fallback paths. C-03/C-11/C-15 are align-not-blind-cut due to caller counts above.

### RECOMMENDED ALIGNMENTS

1. Execute bank `events[].actions[]` (already emitted by `parse_wwise.py:551-574`): Play (all, layered), Stop (by ReferencedId subtree, not name), SetGameParameter/ResetGameParameter (drive `AudioControl.set_rtpc`), PlayEvent (recursive post), Mute/UnMute/SetBusVolume (bus state — currently unimplemented, sample §2.2). Until then, multi-action events must refuse/count, not first-clip.
2. Route by `events[].bus` (bank ancestry) instead of name prefix; apply `select_media` ban on *every* switch-reached event, not only footsteps.
3. Replace VO invented priorities/cooldowns with `DT_VoiceOverPriority` (101–504) + `DT_Audio_VoiceStateInfo` CooldownMin/Max/PriorityTag once VoiceVerb→triple producer exists (§5.3); keep refusal discipline.
4. Move all capture-calibrated levels (C-11) into `game/data/expansion/audio_mix.json` overlay (documented home) and make code fail-closed when overlay+generated data absent.
5. Re-anchor K-01/K-02/K-05 functions with `## Steam:` citations (bank paths + AkAudio.hpp lines in §0/§2.4); leave true plumbing Port-only (K-03).

### VO SEAM SPEC

See §5.3: `knowledge_tags_for(actor_id) -> Dictionary`, `tag_query_matches(query,tags) -> bool`, `resolve_conditional_verb(voice_line_tag,tags,rng_seed) -> String`, `triple_for_verb(voice_verb_tag,speaker) -> Dictionary|{}`. Store owned by REAP-AI; tag vocabulary strictly §5.1 VOLC tags; refusal (`{}`/`""`) never borrows.

### CONVOLUTION DISPOSITION

**NOT implementable** (§3): routing/decay/aux tables complete; IR PCM missing (15 PLUG media, 0 decoded), send levels inconsistent/absent, Godot lacks convolution. Cut invented AudioEffectReverb seed (C-01); keep `unavailable:<ir>` reporting.

### T09 VERDICT

**Partially refuted** (§4): bed catalog (event+aux+Priority per volume, 6 Guildhall / 114 OldManor / 12 BeautifulCorner) is in dumps and parsed — block refutable there. Inside-volume geometry (Model bounds) genuinely absent — block justified for the *trigger*, misnamed “T09” (Cycle-5 UI team). Rename `blocked:T09`→`blocked:geometry`; do not invent dB step or AABB.

### NIAGARA VERDICT

**No shipped usage; do not port** (§6): 0/422 NS/VFX dumps reference the DI, 0 hits in all extracted JSON and TAT.hpp, 0 port consumers. Keep OPEN-RE-GAP.

---
*Evidence pins: bank census §2.1 (18,355 objects; 1296 named events); event census (Play 1215/Stop 131/SetGameParameter 23/PlayEvent 5/Reset 2/SetBusVolume 2/Mute 2/UnMute 2; switch-reach 83, state-reach 14, rtpc-reach 116); headers §0; VOLC §5.1 (8 assets); maps §4; IR table §3 (16 aux buses, 26 InitBank media). All line numbers verified by read/grep in worktree + main-repo CXX dump on 2026-12-11.*
