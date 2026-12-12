# REAP-AI — RE evidence dossier (cycle 6, depth-2 RE subagent)

Read-only evidence pass. No game code edited. All citations re-verified by
direct grep/`awk`/`sed` in this pass against:

- `tools/ue4ss/output/CXXHeaderDump/` (1050 headers) — main checkout, read-only.
- `extracted/json/**` — main checkout, read-only.
- `docs/loop/cycle5/r2wave/agent_*.md` — main checkout, read-only.
- `game/data/generated/gameplay/guard_behavior.json` — payload `/2`; present in
  the main checkout's generated output, **absent in this fresh worktree**
  (gitignored producer output; absence verified by `ls`).
- Worktree code `game/src/ai/**`, `game/src/stealth/**` (inventory only).
- Both checkouts at HEAD `98523f91` (`git rev-parse HEAD` equal in both).

Verdict shorthand: `AGREE` / `DISAGREE` = vs `docs/PLUGIN_AUDIT.md` claim in
the row cited. Anything not found is marked `NOT FOUND`/`STILL_UNVERIFIED`
with what was searched.

---

## (a) SmartObjects

### A.1 `UTATSmartObjectComponent` — TAT.hpp:12583 VERIFIED

`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:12583` (printed with `awk NR 12583..12595`):

```cpp
12583: class UTATSmartObjectComponent : public USmartObjectComponent
12584: {
12585:     class UUtilityAITokenOwnerSmartObject* _tokenOwner;   // 0x02B0 (size: 0x8)
12586:
12587:     void TryClaimWithSlotIndex(int32 slotIndex);
12588:     void TryClaim(const FSmartObjectRequestFilter& Filter);
12589: }; // Size: 0x2C0
```

Neighbours (same dump, verified):

- `TAT.hpp:12577` `UTATSmartObjectBehaviorDefinition : USmartObjectBehaviorDefinition`
  with single member `FStateTreeReference StateTreeReference; // 0x0028 (size: 0x28)`, size `0x50`.
- `TAT.hpp:12591` `UTATSmartObjectStateTreeSchema : UStateTreeSchema` —
  `_ContextControllerClass` (`TSubclassOf<AAIController>`, 0x0028),
  `_ContextPawnClass` (`TSubclassOf<APawn>`, 0x0030),
  `_SmartObjectActorClass` (`TSubclassOf<AActor>`, 0x0038),
  `_ContextDataDescs` (`TArray<FStateTreeExternalDataDesc>`, 0x0040); size `0x50`.
- `TAT.hpp:8256` `UTATActionNodeComponent : UTATSmartObjectComponent` — only
  added function `_HandleSlotEvent(const FSmartObjectEventData&)`; size `0x2C0`.
- `TAT.hpp:8262` `UTATActionNodeComponent_Ambient : UTATActionNodeComponent` —
  delegate `OnSlotChanged` (0x02C8), `HasMoreThanOneSlotBeenOccupied()`,
  `HasMoreThanOneSlot()`; size `0x2F0`.
- `TAT.hpp:8272` `UTATActionNodeComponent_IncorrectObjectState` —
  `bool IsEnabled // 0x02C0`, `bool ShouldBeVisibleWhenBroken // 0x02C1`.
- Owners located by grep in `TAT.hpp`:
  `ATATToolWorldActor_Caltrops._smartObjectComponent // 0x0398` at `TAT.hpp:6541`
  (class at `TAT.hpp:6539`), and
  `ATATToolWorldActor_PeriodicChirpEmitter._smartObjectComponent // 0x0330`
  at `TAT.hpp:6567` (class at `TAT.hpp:6562`). No other `_smartObjectComponent`
  member found by this grep.
- Token link: `_tokenOwner` is `UUtilityAITokenOwnerSmartObject*`
  (declared `tools/ue4ss/output/CXXHeaderDump/OSEAI.hpp:1162`, see §c).

PLUGIN_AUDIT SmartObjects row claims "99 `TAT.hpp` hits": **AGREE as occurrence
count** — `grep -o SmartObject TAT.hpp | wc -l` = **99** occurrences on **74**
lines. The audit does not state which measure; both numbers are recorded here.

### A.2 `USmartObjectComponent` surface — SmartObjectsModule.hpp:457 VERIFIED

File searched: `tools/ue4ss/output/CXXHeaderDump/SmartObjectsModule.hpp`
(613 lines, 27 `^class ` declarations). `USmartObjectComponent` at
`SmartObjectsModule.hpp:457`:

```cpp
457: class USmartObjectComponent : public USceneComponent
458: {
459:     FSmartObjectComponentOnSmartObjectEvent OnSmartObjectEvent; // 0x0230 (size: 0x10)
460:     void SmartObjectComponentEventSignature(const FSmartObjectEventData& EventData, const class AActor* Interactor);
461:     FSmartObjectDefinitionReference DefinitionRef;              // 0x0258 (size: 0x28)
462:     FSmartObjectHandle RegisteredHandle;                        // 0x0280 (size: 0x8)
463:     bool bCanBePartOfCollection;                                // 0x0298 (size: 0x1)
464:     class USmartObjectDefinition* CachedDefinitionAssetVariation; // 0x02A0 (size: 0x8)
465:
466:     void SetSmartObjectEnabledForReason(FGameplayTag ReasonTag, const bool bEnabled);
467:     void SetSmartObjectEnabled(const bool bEnable);
468:     void SetDefinition(class USmartObjectDefinition* DefinitionAsset);
469:     void ReceiveOnEvent(const FSmartObjectEventData& EventData, const class AActor* Interactor);
470:     void IsSmartObjectEnabledForReason(FGameplayTag ReasonTag);
471:     void IsSmartObjectEnabled();
472:     void IsBoundToSimulation();
473:     void GetDefinition();
474: }; // Size: 0x2B0
```

Definition asset (`SmartObjectsModule.hpp:484`, size `0x140`): `Parameters`
(`FInstancedPropertyBag`, 0x0040), `ParametersID`/`RootID` (`FGuid`),
`PropertyBindings`, `Slots` (`TArray<FSmartObjectSlotDefinition>`, 0x0080),
`DefaultBehaviorDefinitions` (0x0090), `UserTagFilter` (0x00A0),
`Preconditions` (`FWorldConditionQueryDefinition`, 0x00E8),
`ActivityTags` (0x0100), `DefinitionData`, `WorldConditionSchemaClass`,
`ActivityTagsMergingPolicy`, `UserTagsFilteringPolicy`
(`SmartObjectsModule.hpp:486-498`).

Other classes in the same header (line numbers verified by grep):
`ADEPRECATED_SmartObjectCollection:359`, `AGenericSmartObject:368`,
`ASmartObjectPersistentCollection:374`, `ASmartObjectSubsystemRenderingActor:380`,
`ASmartObjectTestingActor:386`, `UBlackboardKeyType_SOClaimHandle:397`,
`UEnvQueryGenerator_SmartObjects:403`, `UEnvQueryItemType_SmartObject:412`,
`USmartObjectBehaviorDefinition:416`, `USmartObjectBlueprintFunctionLibrary:420`,
`USmartObjectSubsystem:552` (members incl. `FSmartObjectContainer SmartObjectContainer // 0x0068`,
`TMap<FSmartObjectHandle, FSmartObjectRuntime> RuntimeSmartObjects // 0x0128`,
`TArray<USmartObjectComponent*> RegisteredSOComponents // 0x0178`).

Module dependency (audit method claim, not re-parsed here):
`SmartObjectsModule` listed as a `TAT` module `AdditionalDependencies` in
`extracted/raw/TAT/TAT.uproject` per PLUGIN_AUDIT method section — **not
re-verified in this pass** (audit claim carried, marked unverified).

### A.3 GameplayBehaviorSmartObjects + WorldConditions surfaces

`tools/ue4ss/output/CXXHeaderDump/GameplayBehaviorSmartObjectsModule.hpp` (whole file, 4 classes):

- `:4` `UAITask_UseGameplayBehaviorSmartObject : UAITask` — delegates
  `OnSucceeded/OnFailed/OnMoveToFailed`, `UAITask_MoveTo* MoveToTask // 0x00A0`,
  `UGameplayBehavior* GameplayBehavior // 0x00A8`; functions
  `UseSmartObjectWithGameplayBehavior(...)`, `UseGameplayBehaviorSmartObject(...)`,
  `MoveToAndUseSmartObjectWithGameplayBehavior(...)`; size `0xE0`.
- `:20` `UBTTask_FindAndUseGameplayBehaviorSmartObject : UBTTaskNode` —
  `ActivityRequirements`, `ClaimPriority`, `EQSRequest`, `Radius`; size `0x120`.
- `:29` `UGameplayBehaviorSmartObjectBehaviorDefinition : USmartObjectBehaviorDefinition`
  — single member `UGameplayBehaviorConfig* GameplayBehaviorConfig // 0x0028`; size `0x30`.
- `:35` `UGameplayBehaviorSmartObjectsBlueprintFunctionLibrary` —
  `UseGameplayBehaviorSmartObject(AActor* Avatar, AActor* SmartObject)`.

WorldConditions: `tools/ue4ss/output/CXXHeaderDump/WorldConditions.hpp` in
full is only engine query plumbing (`FWorldConditionBase`, `FWorldConditionQuery`,
`FWorldConditionQueryDefinition` with `SchemaClass`, `UWorldConditionSchema`
with `ContextDataDescs`); no TAT-specific condition in that header. The single
TAT-specific condition located:

```cpp
// TAT.hpp:4283
struct FTATWorldCondition_SmartObjectOwnerTagQuery : public FSmartObjectWorldConditionBase
{
    FGameplayTagQuery TagQuery; // 0x0020 (size: 0x48)
}; // Size: 0x68
// TAT.hpp:4289
struct FTATWorldCondition_SmartObjectOwnerTagQueryState { }; // Size: 0x8
```

PLUGIN_AUDIT WorldConditions row ("Only `TAT.hpp` use found is SmartObject-owner
tag queries"): **PARTIALLY VERIFIED** — the struct above is real, but a full
exhaustive grep for every `WorldCondition` identifier in `TAT.hpp` was run only
as `grep -n "class FTATWorldCondition\|WorldCondition" | head -20`, which
returned just these two hits in the visible head. Exhaustiveness is
`STILL_UNVERIFIED` (searched: that truncated grep; not searched: full
untruncated occurrence census of `WorldCondition` in `TAT.hpp`).

### A.4 `BP_SmartObject_*` assets in extracted/json — count and shape

File-name search (`find extracted/json -iname "*SmartObject*"`, files only):
**14 files**. Distinct `BP_SmartObject_*` actor blueprints: **exactly 1**
(`BP_SmartObject_GuardDefensiveLocation`), plus its parent
`BP_AmbientSmartObject`. Full inventory:

| # | extracted/json path | Kind |
|---|---|---|
| 1 | `AI/ActionNodes/BP_SmartObject_GuardDefensiveLocation.json` | actor BP (defensive post) |
| 2 | `AI/ActionNodes/BP_AmbientSmartObject.json` | actor BP (parent) |
| 3–7 | `AI/ActionNodes/Loiter/GA_AmbientSmartObjectInteraction_{Base,BrushOffDust,TalkHandsOnHips,TalkingWithHands,WatchSomewhere}.json` | gameplay abilities |
| 8 | `AI/StateTrees/SubTrees/ST_SmartObject_DefensiveSpot.json` | StateTree (defensive behaviour) |
| 9 | `AI/StateTrees/Tasks/Patrol/Distraction/STT_DistractionSmartObjects.json` | StateTree task BP |
| 10–14 | `AI/StateTrees/Tasks/SmartObjects/STT_UseSmartObject{Base,WithClaimedHandle,WithTargetActor,WithTargetComponent,WithTargetSlotHandle}.json` | StateTree task BPs |

Plus **12 definition files** under
`AI/ActionNodes/SmartObjectDefinitions/` (filenames contain no "SmartObject"):
`SOD_GuardLocation.json`,
`AmbientInteractions/SOD_AmbientInteraction{,_Brush_off_Dust,_TalkTwoGuards,_WatchSomewhere}.json`,
`Loot/SOD_MajorLoot.json` + `Loot/GB_MajorLootIntereraction.json` (sic),
`Tools/SOD_DestroyTool.json` + `Tools/GB_DestroyTool.json`,
`SOD_ResolveIncorrectObjectStateDefinition_{ForceInteract,DoubleSided_ForceInteract,DoubleSided_Vault_ForceInteract}.json`.
10 distinct `SmartObjectDefinition` assets (the two `GB_*` files are
`GameplayBehavior` configs, not definitions).

Shape samples (parsed with python `json`):

- `BP_SmartObject_GuardDefensiveLocation.json`: top-level **list of 8 objects**
  (UE object dump). Entry 0: `Type: BlueprintGeneratedClass`,
  `Name: BP_SmartObject_GuardDefensiveLocation_C`, `Super → BP_AmbientSmartObject_C`.
  Entry 1 (CDO): `Properties._ambientNode → TATActionNodeComponent_Ambient'...:ActionNode'`,
  `Properties.RootComponent → SceneComponent`. No slot/claim data authored in
  the BP itself — behaviour comes from the definition asset (below).
- `BP_AmbientSmartObject.json`: list of 8; entry 0 `SuperStruct →
  Class'TATAmbientSmartObject' (/Script/TAT)`, `ChildProperties[0]` =
  `Billboard` (`BillboardComponent`). Same `_ambientNode`/`RootComponent` on CDO.
- Map instances (see A.5): `Properties.Tags = ["WithSmartObject"]`,
  `Properties._ambientNode`, `Properties.RootComponent`, `Billboard: null`.

Definition shapes (python-parsed summary; behaviour classes and tags verbatim):

| Definition file | Slots | Definition `ActivityTags` | Slot `ActivityTags` | Slot behaviour class |
|---|---|---|---|---|
| `SmartObjectDefinitions/SOD_GuardLocation.json` | 1 | `SmartObjects.Activity.Guard.DefensiveLocation` | `[]` | `TATSmartObjectBehaviorDefinition → StateTreeReference: ST_SmartObject_DefensiveSpot` |
| `AmbientInteractions/SOD_AmbientInteraction.json` | 1 | `None` (absent) | `SmartObjects.Activity.Ambient` | `GameplayBehaviorSmartObjectBehaviorDefinition → GameplayBehaviorConfig_Ambient (AbilityToActivate: GA_AmbientSmartObjectInteraction_Base_C)` |
| `AmbientInteractions/SOD_AmbientInteraction_Brush_off_Dust.json` | 1 | absent | `SmartObjects.Activity.Ambient` | `GameplayBehaviorSmartObjectBehaviorDefinition` |
| `AmbientInteractions/SOD_AmbientInteraction_TalkTwoGuards.json` | 2 | absent | `[]`, `[]` | 2× `GameplayBehaviorSmartObjectBehaviorDefinition` |
| `AmbientInteractions/SOD_AmbientInteraction_WatchSomewhere.json` | 1 | absent | `[]` | `GameplayBehaviorSmartObjectBehaviorDefinition` |
| `Loot/SOD_MajorLoot.json` | 1 | `SmartObjects.Activity.Loot.Collect` | `[]` | `GameplayBehaviorSmartObjectBehaviorDefinition` (config `TATGameplayBehaviorConfig_Animation`) |
| `Tools/SOD_DestroyTool.json` | 1 | absent | `[]` | `GameplayBehaviorSmartObjectBehaviorDefinition` |
| `SOD_ResolveIncorrectObjectStateDefinition_*.json` (×3) | 1–2 | absent | `SmartObjects.Type.ResolveIncorrectState` | `TATIncorrectObjectStateSmartObjectBehaviorDefinition` |

Common slot fields (from `SOD_GuardLocation.json` entry 0, verbatim keys):
`Offset {X,Y,Z}` (0,0,0), `Rotation {Pitch,Yaw,Roll}` (0,0,0), `bEnabled: true`,
`UserTagFilter` (empty query: `TokenStreamVersion 0`, empty dictionary/stream),
`ActivityTags`, `RuntimeTags: []`,
`SelectionPreconditions.StaticStruct.SchemaClass → Class'SmartObjectWorldConditionSchema' (/Script/SmartObjectsModule)`,
`SharedDefinition: null`, `BehaviorDefinitions[]`, `DefinitionData: []`.
Definition-level `Preconditions` is the same empty SmartObjectWorldConditionSchema
query. `ParametersID`/`RootID` GUIDs are present (e.g. GuardLocation
`80285E7D-CEA732A4-9AC85376-E89281E7` / `083073C0-45AA3A5F-8A8CBE30-C3D59B24`).

`ST_SmartObject_DefensiveSpot.json`: list of 4 objects; entry 0
`Type: StateTree`, `Schema → TATSmartObjectStateTreeSchema_0`, states include
`Root` → `Request VO` (1 task) and `Trigger Anim`. Task bodies are node-index
references into the dump's `Nodes` array (not expanded in this pass);
behaviour semantics of the two tasks are `STILL_UNVERIFIED`.

### A.5 Guard defensive posts — the 1,707 claim VERIFIED exactly

Method: python `json.load` over every `extracted/json/Maps/**/*.json`,
counting entries with `Type == "BP_SmartObject_GuardDefensiveLocation_C"`
(whole-file text counts of the class name are useless — ~16–19k raw string
hits per file from cross-references; entry-type counting is the correct source).

| Map file | Placed actor entries |
|---|---|
| `extracted/json/Maps/Guildhall/Guildhall_Gameplay.json` (22,959 entries) | **800** |
| `extracted/json/Maps/OldManor/OldManor_Gameplay.json` (26,875 entries) | **907** |
| **Total across all of `Maps/**`** | **1,707** |

No other map file under `extracted/json/Maps/**` contains any such entry
(sweep printed only these two files). Sample entry shape (Guildhall #1):
`Type: BP_SmartObject_GuardDefensiveLocation_C`,
`Name: BP_SmartObject_GuardDefensiveLocation_C_1`,
`Class: BlueprintGeneratedClass'/Game/AI/ActionNodes/BP_SmartObject_GuardDefensiveLocation.BP_SmartObject_GuardDefensiveLocation_C'`,
`Properties: {Billboard: null, _ambientNode: TATActionNodeComponent_Ambient'…ActionNode', RootComponent: SceneComponent…, Tags: ["WithSmartObject"]}`,
`ActorLabel: "BP_SmartObject_GuardDefensiveLocation555"`. Each placed actor is
paired with one `RootComponent`/`SceneComponent` entry and one
`TATActionNodeComponent_Ambient` entry (800/907 of each — verified by Type census).

Port side (`game/src/core/level_loader.gd:5591-5604`, identical at this HEAD in
both checkouts; read-only inventory):

```gdscript
elif "SmartObject" in cls:
	# 1,707 BP_SmartObject_GuardDefensiveLocation_C markers are posts a
	# guard can occupy, not guard spawns. Keeping them in guard_spawns
	# spawned 1,707 extra guards and starved the real spawn budget.
	var so: Array = result["smart_objects"]
	so.append({
		"pos": p, "rotation": _marker_euler_deg(mk), "class": cls,
		"name": str(mk.get("name", "")), "source_file": json_path,
	})
```

Notes: (1) the branch matches **any** class containing `"SmartObject"`, not only
the defensive-location class, and it runs **before** the guard-spawn branch
(`"MissionSpawner_Character" in cls or "Guard" in cls`, next `elif`) — so the
exclusion order is load-bearing. (2) `result["smart_objects"]` is initialised
empty at `level_loader.gd:3788`. (3) Only consumer found in
`game/src/ai/**`+`game/src/stealth/**` grep: **none** — grep for `SmartObject`
in `ai/`+`stealth/` hits only comments/`eqs.gd` generator-name table
(`game/src/ai/graphs/eqs.gd:40,70`) and the StateTree UNKNOWN seams (§d).
The one real reader is diagnostic-only:
`game/src/missions/mission_controller.gd:5542-5553` (reads
`level_stats["smart_objects"]` solely to print a `GUARD_DIAG` count under
`TAT2_GUARD_DIAG=1`). (4) `game/src/missions/guard_placement.gd:68`:
"SmartObject defensive posts are deliberately excluded."

PLUGIN_AUDIT SmartObjects row ("`core/level_loader.gd:5591-5592` notes the 1,707
… markers are excluded"): **AGREE — count independently reproduced (800 + 907)**.
Caveat vs audit wording: the audit implies the 1,707 are excluded *from the
guard-placement pool*; in code they are diverted at load into `smart_objects`
(pos/rotation/class/name/source_file retained) and then simply never consumed
by any gameplay system. The data is carried, the behaviour is absent.

### A.6 r2wave shards mentioning SmartObject

Search: `grep -rn SmartObject docs/loop/cycle5/r2wave/agent_*.md`.
Result: **3 files, 15 matching lines** (`grep -l` count = 3):

| Shard | Hits | Key evidence (verbatim anchors) |
|---|---|---|
| `agent_063.md` | 5 lines (`:10,:31,:54,:63,:67`) | `0x1446ab950` 55-byte named lazy-getter for string `"ESmartObjectChangeReason"` (builder `0x1446a8360`, finalizer `0x1413572c0`); header note `:10`: TAT.hpp grep `ESmartObjectChangeReason` ×2 proves header existence only. Slice verdict `:67`: "No nameable TAT gameplay function found in this slice… SMT plugin machinery only." |
| `agent_065.md` | 6 lines (`:10,:12,:44,:58,:62,:73`) | `0x144930a90` 174-byte UClass registration stub: strings `GameplayBehaviorSmartObjectBehaviorDefinition`, `/Script/GameplayBehaviorSmartObjectsModule`, `Engine`; flags `0x10000000`/`8`/`0x30`; tail call `0x1412243b0`. Header `:10`: `GameplayBehaviorSmartObjectBehaviorDefinition` ×2 in TAT.hpp; `UtilityAITokenOwnerGameplayTagCount` ×0 in TAT.hpp. |
| `agent_070.md` | 4 lines (`:51,:53,:61,:67`) | Registration stubs: `0x144ee7080` `TATAlarmSmartObjectBehaviorDefinition`, `0x144ee9090` `TATIncorrectObjectStateSmartObjectBehaviorDefinition`, `0x144f1c040` `TATSmartObjectBehaviorDefinition` (all 174-byte, `/Script/TAT`). Slice map `:67` places them in the OSEIndividual* / SmartObject registration neighbourhood. |

All three shards evidence **reflection registration only** — no claim/travel/
slot-selection gameplay body for SmartObjects. Any runtime claim beyond
"class registered" is `STILL_UNVERIFIED` from r2wave (searched: all
`agent_*.md` for `SmartObject`; only these 3 files hit).

**§a verdict:** shipped SmartObject system is fully declared (component,
definition, subsystem, behaviour definitions, token-owner bridge, 10 authored
definitions, 1,707 placed defensive posts, defensive StateTree). Port side is
an explicit UNKNOWN seam (§d) plus load-time diversion of posts into dead
`smart_objects` data. PLUGIN_AUDIT's `DISPOSITIONED-STUB` status is accurate;
its 1,707 count and TAT.hpp:12583 anchor both reproduce exactly.

---

## (b) Attitudes / Knowledge

### B.1 Headers — full quote (both files are ≤37 lines)

`tools/ue4ss/output/CXXHeaderDump/OSEIndividualAttitudes.hpp` (37 lines):

```cpp
6:  struct FIndividualAttitude
7:  {
8:      TWeakObjectPtr<class AActor> _Target;               // 0x0000 (size: 0x8)
9:      float _WorldTimeToRemoveAttitude;                   // 0x0008 (size: 0x4)
10:     EOSEIndividualAttitude _Attitude;                   // 0x000C (size: 0x1)
11:
12: }; // Size: 0x10
14: class IOSEIndividualAttitudeInterface : public IInterface { }; // Size: 0x28
18: class IOSEIndividualAttitudeReceiverInterface : public IInterface { }; // Size: 0x28
22: class UOSEIndividualAttitudeComponent : public UActorComponent
23: {
24:     TArray<FIndividualAttitude> _individualAttitudes;   // 0x00C0 (size: 0x10)
25:
26: }; // Size: 0xD0
28: class UOSEIndividualAttitudesBlueprintFunctionLibrary : public UBlueprintFunctionLibrary
31:     void ShareAllIndividualAttitudesWithTarget(AActor* SourceActor, AActor* TargetActor, EOSEAttitudeCopyRules attitudeCopyRules, EOSEExpirationTimeCopyRules expirationTimeCopyRules);
32:     void SetIndividualAttitude(AActor* SourceActor, AActor* TargetActor, EOSEIndividualAttitude attitude, bool shouldExpire, float MaxAge);
33:     void GetIndividualAttitudeComponent(const AActor* Actor);
34:     void ClearIndividualAttitude(const AActor* SourceActor, AActor* TargetActor);
35: }; // Size: 0x28
```

Enums (`OSEIndividualAttitudes_enums.hpp`, whole file):
`EOSEIndividualAttitude { Unknown=0, Hostile=1, Neutral=2, Friendly=3 }`;
`EOSEAttitudeCopyRules { Ignore=0, PreferLeastHostile=1, Overwrite=2, PreferMostHostile=3 }`;
`EOSEExpirationTimeCopyRules { Ignore=0, PreferLower=1, Overwrite=2, PreferGreater=3 }`.

`tools/ue4ss/output/CXXHeaderDump/OSEIndividualKnowledge.hpp` (29 lines):

```cpp
4:  struct FIndividualKnowledge { }; // Size: 0x20     <-- opaque: NO fields in dump
8:  class IOSEIndividualKnowledgeInterface : public IInterface { }; // Size: 0x28
12: class UOSEIndividualKnowledgeBlueprintFunctionLibrary : public UBlueprintFunctionLibrary
15:     void UnSetIndividualKnowledgeForActor(AActor* Actor, AActor* Target, FGameplayTag Tag);
16:     void SetIndividualKnowledge(AActor* Actor, AActor* Target, FGameplayTag Tag);
17:     void HasIndividualKnowledge(AActor* Actor, AActor* Target, FGameplayTag Tag);
18:     void GetIndividualKnowledgeComponent(AActor* Actor);
19:     void ClearIndividualKnowledgeOfActor(AActor* Actor, const AActor* Target);
20: }; // Size: 0x28
22: class UOSEIndividualKnowledgeComponent : public UActorComponent
23: {
24:     TMap<TWeakObjectPtr<class AActor>, FIndividualKnowledge> _knowledgeMap; // 0x00A8 (size: 0x50)
25:
26:     void OnRemoveAfterTime(const class AActor* Actor, FGameplayTag GameplayTag);
27: }; // Size: 0xF8
```

Audit cross-check: `OSEIndividualAttitudes.hpp:22` ✓, `OSEIndividualKnowledge.hpp:22` ✓,
"`FIndividualKnowledge` is opaque (0x20, no fields)" ✓ **AGREE**. The timed-removal
callback `OnRemoveAfterTime(Actor, GameplayTag)` proves native per-tag expiry
exists, but the tag store inside the 0x20 value is **NOT FOUND** in the CXX dump
(searched: whole `OSEIndividualKnowledge.hpp` — no member fields at all).

### B.2 Owners in TAT.hpp — the two citing lines belong to two different actors

| Line | Owner class (verified `^class` line) | Member |
|---|---|---|
| `TAT.hpp:4398` | `ATATAIController : AOSEAIController` at `TAT.hpp:4391` (size 0x5E0) | `UOSEIndividualKnowledgeComponent* _individualKnowledgeComponent; // 0x0598 (size: 0x8)` |
| `TAT.hpp:4708` | `ATATCharacterAIBase : ATATCharacterBase` at `TAT.hpp:4661` | `UOSEIndividualAttitudeComponent* _individualAttitudeComponent; // 0x1108 (size: 0x8)` |

Context verified by `awk` around both lines: the controller also owns
`UTATKnowledgeComponent* TATKnowledgeComponent // 0x0578` (`TAT.hpp:4394`),
`UTATStateTreeTargetingComponent*` (`:4396`), `UOSEVoiceLineKnowledgeComponent*`
(`:4399`), `UOSEStimDatabase*` (`:4401`), `UTATStateTreeAIComponent*` ×2
(`:4403-4404`), and a weak `UAITask_UseSpecificGameplayBehaviorOnSmartObject*`
(`:4405`-area, seen in earlier dump read — treat offset as per that read).
The character owns `_motionWarpingComponent` at 0x10A8 (audit anchor
`TAT.hpp:4696`, consistent) and, in the subclass `ATATCharacterBase`
(`TAT.hpp:4741`), a **second, independent store**:
`TArray<FIndividualAttitude> _individualAttitudes; // 0x0C98 (size: 0x10)`
directly on the character class. So shipped shape = attitude array on the
pawn **plus** an attitude component pointer on the same pawn class, and a
knowledge component pointer on the **controller** (not the pawn). Any port
store must respect that split; audit rows do not state it (audit says only
"no attitude store" / "no knowledge map" — both true of the port).

### B.3 `STT_SetAttitudeToTarget.json` shape

`extracted/json/AI/StateTrees/Tasks/Knowledge/STT_SetAttitudeToTarget.json` —
list of **4 objects**: `BlueprintGeneratedClass STT_SetAttitudeToTarget_C`
(`SuperStruct → Class'StateTreeTaskBlueprintBase' (/Script/StateTreeModule)`),
`Function ExecuteUbergraph_STT_SetAttitudeToTarget`, `Function ReceiveLatentEnterState`,
CDO. Class `ChildProperties` (the authoritative task fields):

- `Attitude` — `EnumProperty`, `Enum → Class'EOSEIndividualAttitude' (/Script/OSEIndividualAttitudes)`,
  `Edit | BlueprintVisible`, element size 1.
- `TargetActor` — `ObjectProperty` (`Class'Actor'`), `Edit | BlueprintVisible | DisableEditOnTemplate`.
- `Controller` — `ObjectProperty` (`Class'AIController'`), `Edit | BlueprintVisible | DisableEditOnInstance`.
- `UberGraphFrame` — transient struct property.

CDO `Properties` = only `UberGraphFrame: {}` — **no default attitude/target
authored in the BP asset**; values come from StateTree node instances.
Payload instances (from `guard_behavior.json` trees, python census):
task name `Set Individual Attitude To Target`, **7 instances**, every one
`parameters.Attitude = "EOSEIndividualAttitude::Hostile"`, with
`TargetActor` bound from `StateParameterData[...].Target/AssumedCulprit/SharedTarget`
or `GlobalParameterData[...].ResultActor/Target`, all with
`"value": "UNKNOWN"` producer markers, `Controller` bound to `ContextData[1]`.

### B.4 `BP_TOWKnowledgeComponent.json` shape — NOT the OSE knowledge component

`extracted/json/AI/Components/BP_TOWKnowledgeComponent.json` — list of **2 objects**:

- Entry 0: `BlueprintGeneratedClass BP_TOWKnowledgeComponent_C`,
  `SuperStruct → Class'TATKnowledgeComponent' (/Script/TAT)` — i.e. a TAT-side
  knowledge component, **not** `UOSEIndividualKnowledgeComponent`.
- Entry 1 (CDO) `Properties` (complete):
  `DetectionSettingsAsset → TATDetectionSettingsAsset'DA_DetectionSettings' (/Game/AI/Data/DA_DetectionSettings.0)`,
  `ProblematicActorTagsToRemember = ["Status.Indoors"]`.

PLUGIN_AUDIT OSEIndividualKnowledge row cites this file as its "data" — the
file is real but it evidences the **TAT** knowledge component (the same class
as the controller's `TATKnowledgeComponent*` at `TAT.hpp:4394`), not the OSE
individual-knowledge store. Conflating them would be an error; the audit row
does not claim the BP's superclass, so this is a sharpening, not a contradiction.
The OSE store's authored data surface is the StateTree task set below.

### B.5 All other Knowledge/Attitude task/component JSONs

Directory `extracted/json/AI/StateTrees/Tasks/Knowledge/` holds **5 BP task
assets**, all the same 4-object shape as B.3 (BP base
`StateTreeTaskBlueprintBase`, `ReceiveLatentEnterState`, empty CDO except
where noted):

| File | Extra instance field (verified) | Payload usage (census) |
|---|---|---|
| `STT_SetAttitudeToTarget.json` | `Attitude: EOSEIndividualAttitude` enum, `TargetActor`, `Controller` | 7 instances (task name `Set Individual Attitude To Target`, all Hostile) |
| `STT_RememberTargetToShare.json` | no extra fields | 1 instance (`STT Remember Target to Share`, ST_TriggerFlee_Civilian) |
| `STT_RememberTargetToShare_Location.json` | `TargetLocation: {X:0,Y:0,Z:0}` struct | 1 instance (`STT Remember Target to Share Location`) |
| `STT_SetSharePartner.json` | `GetPartnerCharacter` function | 2 instances (`STT Set Share Partner`) |
| `STT_ShareTarget.json` | no extra fields | 1 instance (`STT Share Target`) |

Native (non-BP) sibling tasks in the payload trees, all with
`Target` bound `"value": "UNKNOWN"` from StateParameterData:

- `TATState Tree Task Set Individual Knowledge` ×5 — params
  `{ShouldAdd: true, Tag: {AI.Knowledge.Observed | IndividualKnowledge.IncorrectObjectRecentlySpotted | IndividualKnowledge.IncorrectObject.CantReach}, TagShouldExpireIn: 0.0 | 15.0}`.
- `TATState Tree Task Update Knowledge Of Actor` ×9 — output
  `ResultLastKnownLocation` as `RefAccessIndex` slot (values 1,3,5,9,23,26…).
- `Scoped Individual Knowledge` ×2 — param `KnowledgeTag: IndividualKnowledge.InteractingWithActor`.
- `STT Try Forget Share Partner` ×1; `TATState Tree Task Retrieve Share Target` ×1
  (outputs `OutShareTargetActor`/`OutShareTargetLocation` RefAccess slots).

Component-side files under `extracted/json/AI/Components/` are exactly 3:
`BP_TOWKnowledgeComponent.json` (above), `BP_AIStateDataComponent.json`,
`BP_NPCClueComponent.json`. Name search `*Knowledge*`/`*Attitude*` over all of
`extracted/json` returns only `BP_TOWKnowledgeComponent.json`,
`STT_SetAttitudeToTarget.json` and the `Tasks/Knowledge/` directory — no
dedicated `BP_OSEIndividualKnowledgeComponent` asset exists (**NOT FOUND**;
searched: full-tree filename find). Which BP (if any) attaches
`UOSEIndividualKnowledgeComponent` to `ATATAIController` instances is
`STILL_UNVERIFIED` (would need character/controller BP dumps; not in this pass).

**§b verdict:** attitude store shape is fully evidenced (0x10 struct, enum,
share/clear BFL, 7 authored Hostile writes); knowledge store *interface* is
evidenced (tag-keyed map value, Set/Has/UnSet/Clear, timed removal) but the
0x20 value layout is opaque in the dump. Port has neither store (audit
`OPEN-RE-GAP` ×2 — **AGREE**).

---

## (c) UtilityAI goal/token runtime evidence

### C.1 Authored data — `AI/Utility/**` is only 4 files; the rest lives elsewhere

`find extracted/json/AI/Utility -type f` = **4 files**:

| File | Type (verified) | Shape |
|---|---|---|
| `AI/Utility/Behaviors/UB_UtilityBehaviorBase.json` | `BlueprintGeneratedClass UB_UtilityBehaviorBase_C`, super `Class'UtilityAIBehavior' (/Script/OSEAI)`; **27 entries** | BP superclass for all utility behaviours. Functions incl. `BP_Enter/BP_Exit/BP_Init` (super `UtilityAIStateBase`), `Behavior_TryActivateAbilityByClass/ByEvent/ByInputId`, `ApplyAlertnessDecayBlockIfNeeded`, `GetAIStateData`, `Raise/Lower{My,Target}AlertLevelTo`, `UpdateTargetActor`, `UpdateTargetLocationFromTargetActor`, `TriggerVOLine`, **`Trigger Conditional VOLine For Current Target`** (ChildProps include `CallFunc_GetVoiceVerbFromKnowledge_ReturnValue: GameplayTag` and `CallFunc_GetUtilityAIComponent_ReturnValue: UtilityAIComponent`), `UnequipCurrentWeapon`, `CancelActivatedAbility`. Class fields incl. `TOWAIController: TATAIController`, `BehaviorShouldBlockAlertnessDecay`, `BehaviorWantsToSetTargetActor`. |
| `AI/Utility/Behaviors/Combat/DA_CombatCombos.json` | `TATAICombatCombosAsset` (1 entry) | `Combos`: 3 identical rows `{ComboName: "L L", AbilityTags: [Ability.Melee.Attack.Light ×2]}`. Melee combo data sitting in the Utility folder — **not** a goal/consideration asset. |
| `AI/Utility/ResponseCurves/RC_BoolIsTrue.json` | `ResponseCurve` (1 entry) | `FloatCurve.Keys`: linear `t=0 → 3.975034e-08`, `t=1 → 0.99999994`. |
| `AI/Utility/ResponseCurves/RC_BoolIsFalse.json` | `ResponseCurve` (1 entry) | inverse: `t=0 → 0.99999994`, `t=1 → 2.625325e-08`. |

The only other utility-evaluator chain found by content search
(`grep -rln "UtilityBehaviorSet|UtilityStateEvaluator|UtilityAIStateBase" extracted/json/AI`):
`AI/Escalation/Drowsy/UBS_Drowsy_Neutral.json`,
`AI/Escalation/Drowsy/UBE_Drowsy_Sleep.json`,
`AI/Escalation/Drowsy/DA_Escalation_Drowsy.json`, plus `UB_UtilityBehaviorBase.json` above.

- `UBS_Drowsy_Neutral.json` (`UtilityBehaviorSet`, 1 entry):
  `Behaviors = [{Name: "Sleep", Weight: 20.0, MomentumBonus: 0.2,
  Behavior → UB_Drowsy_Sleep_C, Evaluator → UtilityStateEvaluator'UBE_Drowsy_Sleep'}]`.
- `UBE_Drowsy_Sleep.json` (3 entries): `ConsiderationInput_HasGameplayTag`
  (`GameplayTag: Condition.Negative`), `ConsiderationInput_IsOnCooldown`
  (`cooldownTags: [AI.Escalation.Drowsy.Asleep.Cooldown]`),
  `UtilityStateEvaluator UBE_Drowsy_Sleep {TargetingFlags: 1, Considerations: [
  {"Am I not Dead/Unconcious?", Enabled: true, EvaluationCondition: EvaluateBoth,
   Input: HasGameplayTag_0, ResponseCurve: RC_BoolIsFalse},
  {"Is ability on cooldown?", Enabled: true, EvaluationCondition: EvaluateBoth,
   Input: IsOnCooldown_0, ResponseCurve: RC_BoolIsFalse}]}` — no `TargetTokens`,
  no `SharedConsiderations` authored (dumped properties list ends at Considerations).

`AI/Data/C_*` curves are **not** utility response curves: the three files are
`C_LightIntensityToRangeMultiplier` (0→0.15, 1→1.0), `C_MovementSpeedToMinimumLightDetectionValue`
(0→0, 600→0.1), `C_WaitingAIToNavLinkAcceptanceRadius` (constant steps 0/150/300/450)
— light/nav-link tuning (§f), consumed by sight/navlink code, never by
considerations. The utility system's own curves are exactly `RC_BoolIs{True,False}`.

### C.2 Declarations — `UBTService_RunUtilityBehaviors` at OSEAI.hpp:431 VERIFIED

`tools/ue4ss/output/CXXHeaderDump/OSEAI.hpp` (1238 lines, 125 `^class ` —
audit's "125 classes" **AGREE**):

```cpp
420: class UBTService_RunGoalTargetedUtilityBehaviors : public UBTService_RunUtilityBehaviors { }; // Size: 0xB8
424: class UBTService_RunUtilityBehavior : public UBTService_RunUtilityBehaviorsBase
426:     FRunUtilityBehaviorServiceItem Behavior;           // 0x00A8 (size: 0x10)
427:     class UUtilityStateEvaluator* _emptyEvalulator;    // 0x00B8 (size: 0x8)  [sic: dump spelling]
429: }; // Size: 0xC0
431: class UBTService_RunUtilityBehaviors : public UBTService_RunUtilityBehaviorsBase
432: {
433:     TArray<UUtilityBehaviorSet*> _behaviorSets;        // 0x00A8 (size: 0x10)
434:
435:     void RefreshWeights();
436: }; // Size: 0xB8
438: class UBTService_RunUtilityBehaviorsBase : public UBTService
440:     FBlackboardKeySelector _behaviorNameBlackboardKey; // 0x0070 (size: 0x28)
441:     TArray<FUtilityStateEvaluatorInstance> _behaviors; // 0x0098 (size: 0x10)
443: }; // Size: 0xA8
406: class UBTDecorator_UtilityGoal : public UBTDecorator
408:     TSubclassOf<UUtilityAIGoal> GoalClass;             // 0x0068
409:     UUtilityAIGoalComponent* _goalComponent;           // 0x0070
411:     void _OnGoalExited(const FUtilityStateEvaluatorInstance&, const FUtilityStateTarget&);
449: class UBlackboardKeyType_UtilityStateTarget : public UBlackboardKeyType { }; // Size: 0x30
```

Core runtime classes (all in `OSEAI.hpp`, line-verified):

- `:1055` `UUtilityAIComponent : UActorComponent` (size 0x278) — delegates
  `OnAIStateEnter/Exit`, `OnAboutToCheckForNewStates`, `OnCheckedForNewStates`;
  `_isEnabled`, `_shouldRegisterAsGoalUtilityBehavior`, `_aiController`,
  `_statesOwner`, `_states` (`TArray<FUtilityStateEvaluatorInstance>`),
  `_currentStateTarget` (`FUtilityStateTarget`, 0xE8), `_currentTokenOwnerObj`
  (`UUtilityAITokenOwner*`), `_forcedTargetingOwner`; getters `GetCurrentState`,
  `GetCurrentTarget`, `GetStates`, `IsRunning`…
- `:1048` `UUtilityAIBehaviorComponent : UUtilityAIComponent` — `_targetActor`, size 0x280.
- `:1091` `UUtilityAIGoal : UUtilityAIStateBase` — empty, size 0x58.
- `:1095` `UUtilityAIGoalComponent : UUtilityAIComponent` — three blackboard-key
  names (`_blackboardKeyGoalObjectName`, `...TargetActorName`, `...UtilityStateTarget`),
  `_goalSets`; size 0x2A0.
- `:1104` `UUtilityAIManagerWorldSubsystem : UTickableWorldSubsystem` —
  `_goalComponents`, `_behaviorComponents`, `_utilityAISettings`; size 0x78.
- `:1112` `UUtilityAISettings` — `MaxFrameBudgetForGoals`,
  `MaxFrameBudgetForBehaviors`, `MinTimeBetweenConsiderationEvaluations`; size 0x48.
- `:1120` `UUtilityAIStateBase : UObject` — `_utilityAIComponent`,
  `_stateTags`; BP hooks `BP_Init/BP_Enter/BP_Exit/BP_Tick/BP_Reset`,
  `TryGetSmartObjectClaimHandleFromStateTarget()`; size 0x58.
- `:1038` `UUtilityAIBehavior : UUtilityAIStateBase` — `BehaviorTree*`,
  `DefaultRuntimeState`; `Complete()`, `OnBehaviorTreeFinished()`; size 0x68.
- `:1176` `UUtilityBehaviorSet : UDataAsset` — `Behaviors` (`TArray<FBehaviorSetItem>`),
  `WeightInfo`, `RefreshWeights()`; `:1184` `UUtilityGoalSet` — `Goals`
  (`TArray<FUtilityGoalSetItem>`), `WeightInfo`, `RefreshWeights()`.
- `:1192` `UUtilityStateEvaluator : UDataAsset` —
  `Targeting` (`EUtilityStateTargeting`), `TargetingFlags`, `TargetingGroup`,
  `TargetTokens` (`TArray<FOSEAITokenInfo>`), `SharedConsiderations`,
  `Considerations` (`TArray<FBehaviorConsideration>`); `:1207`
  `UUtilityStateEvaluatorSharedConsiderations` — `SharedConsiderations[]`.
- Structs: `FUtilityGoalSetItem` `:198` (`TitlePropertyHidden`, `Name`, `Enabled`,
  `Weight`, `MomentumBonus`, `Goal`, `Evaluator`; 0x38);
  `FUtilityStateEvaluatorInstance` `:210` (`Name`, `Weight`, `MomentumBonus`,
  `Evaluator`, `Instance`; 0x20);
  `FUtilityStateTarget` `:220` (`FStimInfo Stim` 0xB0, `Actor`, `Component`,
  **`FSmartObjectRequestResult SmartObjectRequestTarget` // 0x00C0**,
  `TargetType`; 0xE8) — the SmartObject↔Utility bridge field;
  `FUtilityAIBehaviorRuntimeState` `:192` (`bool IsInterruptable`).
- Tokens: `UUtilityAITokenOwner` `:1138` — 13 authority functions
  (`AuthorityTakeAITokens`, `AuthorityTakeAITokenInfo`, `AuthorityGrantAITokens`,
  `AuthorityGrantAITokenInfo(s)`, `AuthorityHasAIToken(s)/Info`,
  `AuthorityGetTokenCount`, `AuthorityIsInTokenDebt(FromInfo)`,
  `AuthorityCanGoIntoTokenDebt(FromInfo)`, all `(Target, TokenTag/TokenInfo, count)`);
  `UUtilityAITokenOwnerGameplayTagCount` `:1156` (`BP_AuthorityCreateTokenOwnerGameplayTagCount(Owner, defaultTokens, maxTokenDebt)`, 0x118);
  `UUtilityAITokenOwnerSmartObject` `:1162`
  (`BP_AuthorityCreateTokenOwnerSmartObject(USmartObjectComponent*)`, `GetClaimHandle(Target)`, 0x80);
  `UUtilityAITokenRequester` `:1169` (`RequestAccessToAIToken`, `CancelAITokenRequest`);
  token structs at `:58` (`FFOSEAITokenRequestHandle`), `:103` (`FOSEAITokenInfo`
  with `TokenTag`), `:110` (`FOSEAITokenRequest`); consideration input
  `UConsiderationInput_HasAccessToAITokenForTarget` at `:553` (`FOSEAITokenInfo TokenInfo`).

### C.3 What is / is NOT evidenced

**Evidenced** (declarations + authored numbers only):

1. A goal/behaviour evaluator architecture exists natively: goals and
   behaviours are `UUtilityAIStateBase` instances evaluated through
   `UUtilityStateEvaluator` assets (targeting mode/flags/group, target tokens,
   considerations with response curves), run from BT service/decorator nodes
   (`OSEAI.hpp:406,420,424,431,438`) and coordinated by a world-subsystem
   manager with frame budgets (`OSEAI.hpp:1104,1112`).
2. Exactly **one** fully-numbered shipped chain survives in data:
   `UBS_Drowsy_Neutral` → `UBE_Drowsy_Sleep` (Weight 20.0, MomentumBonus 0.2,
   2 enabled `EvaluateBoth` considerations on `RC_BoolIsFalse`, `TargetingFlags 1`).
3. Token *ownership* is typed three ways (generic owner, gameplay-tag-count
   owner, SmartObject claim-handle owner) and SmartObject slots are a legal
   utility target (`FUtilityStateTarget.SmartObjectRequestTarget`,
   `OSEAI.hpp:225`; `UTATSmartObjectComponent._tokenOwner`, `TAT.hpp:12585`).

**NOT evidenced** (`STILL_UNVERIFIED` — searched: full `OSEAI.hpp` declarations
above; `extracted/json/AI/Utility/**`; r2wave via grep for token/utility
strings in agent_065 header note):

1. **Goal/behaviour selection law** — no function body for winner-picking,
   weight combination (product vs min vs sum), momentum/incumbent handling, or
   `RefreshWeights()` exists in the CXX dump (declarations only, `OSEAI.hpp:435,1176ff`).
   The port's one consumer, `game/src/ai/drowsy_evaluator.gd`, says so itself:
   product form + additive momentum are flagged `STILL_UNVERIFIED` for
   multi-behaviour sets, and the grantor that puts a *conscious* guard into
   Drowsy escalation is `STILL_UNVERIFIED` (file header, lines 44-52 in the
   dump read this pass). Its only shipping consumer is
   `guard_ai.gd:50,457` (`DrowsyEvaluator` preload + `_drowsy` instance).
2. **Token passing at runtime** — grant/debt/claim *semantics* (who may go into
   debt, when counts reset, SmartObject slot⇄token conversion) have no body
   in evidence; only the 13 `Authority*` signatures (`OSEAI.hpp:1138ff`).
   r2wave agent_065 additionally warns `UtilityAITokenOwnerGameplayTagCount`
   has **0 hits in TAT.hpp** — the class exists in `OSEAI.hpp:1156` but its
   instantiation by TAT code is unproven (header existence ≠ usage).
3. **Manager scheduling** — `MaxFrameBudgetForGoals/Behaviors` and
   `MinTimeBetweenConsiderationEvaluations` are bare floats (`OSEAI.hpp:1112ff`);
   no tick body, no default values in evidence.
4. No `UUtilityGoalSet`/`UUtilityAIGoal` *instance data* was found in
   `extracted/json/AI/Utility/**` (searched: filename find + content grep
   above) — goal assets, if shipped, are **NOT FOUND** under that tree.
   `NOT FOUND` scope note: this does not prove absence game-wide (other
   folders hold `UBS_/UBE_` under `AI/Escalation/`).

Distinct-system warning: `targeting_scoring.gd` (§d) consumes
**StateTree targeting considerations** (`TATStateTreeTargetingConsiderationsAsset`,
`extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_*.json` —
9 files verified: ClueGiveablePlayer, ForcedAgroActors, Guard, HostileActor,
IncorrectOrBrokenActor, PlayerTool, Projectiles, SuspiciousActor,
UnconciousNPC [sic]). Those DAs reuse the `RC_BoolIs*` curves but are a
**different** consideration system from `UUtilityStateEvaluator`. Do not cite
one as evidence for the other's runtime law.

**§c verdict vs audit:** OSEAI row "UtilityAI + cutover not [ported]" and
"`OSEAI.hpp … :431 UBTService_RunUtilityBehaviors` (125 classes)" — anchor and
class count **AGREE** (verified above); "UtilityAI not ported" is **AGREE with
one exception the audit does not name**: the single-behaviour Drowsy slice is
ported (`drowsy_evaluator.gd`, consumer `guard_ai.gd:50,457`) with its combine
law honestly flagged unverified inside the file. The general goal/token
runtime remains unported and largely unevidenced.

---

## (d) StateTree #442 event-bus gap — exactly which leaves are UNKNOWN and why

All line numbers below are worktree-current (`grep -n`/`sed` verified).
Payload census numbers are from the main checkout's
`game/data/generated/gameplay/guard_behavior.json` (`stats` block):
**21 trees, 459 states, 467 transitions, 77 distinct task names /
326 task instances, 36 distinct condition names / 233 condition instances,
566 nodes, 676 bound bindings** (sources: ContextData 422, StateParameterData 175,
GlobalParameterData 64, others ≤7). Distinct-name censuses were recomputed by
python over the payload in this pass (77 task names; 22 enter-condition names;
22 transition-condition names).

### D.1 Base binding — `game/src/ai/statetree/bindings.gd` (418 lines)

The base class is deliberately near-empty; everything below is verbatim:

- `:6` "every condition is UNKNOWN and every task is UNSET, except the generic
  `Delay Task` driver"; `:17` evidence class `UNSUPPORTED = no port counterpart`;
  `:24` `STATUS_UNSUPPORTED = "unsupported"`, `:32` `COND_UNKNOWN = -1`,
  `:37` `VALUE_UNKNOWN = "UNKNOWN"`, `:50` `SOURCE_BOUND_UNKNOWN = "bound-unknown"`.
- `:58-59` (in the `AUTHORED_RECORD_PATHS` comment): patrol fields are authored,
  "**`SmartObjectComponent` is not (no smart-object system), so it stays UNKNOWN**
  even though its path root is `PatrolPointData`."
- `:60-67` the only six authored-record paths the port can supply:
  `PatrolPointData.{WaitSeconds, WaitDeviation, HasFacing, Facing, PatrolPointType}`
  and `CurrentPatrolWorldLocation`. Every other bound path resolves UNKNOWN.
- `:82` "It needs no game state, so it belongs here; every other name is UNSUPPORTED"
  (base `TASK_DECL` contains only `Delay Task`, `:83-88`).
- `resolve()` UNKNOWN sites: `:160` default out-value; `:201-205` bag fallback +
  `resolve_unknown` counter; `bag_value()` returns `VALUE_UNKNOWN` at
  `:234` (no slot in bag), `:239` (path stops at non-struct), `:246` (bag has no
  segment), `:253` (owning state not active); `:243` comment "The port supplies
  this leaf as UNKNOWN (e.g. SmartObjectComponent)".
- `:177-180` `RefAccessIndex` params → `SOURCE_REF_ACCESS`, reason
  "RefAccessIndex is an output slot, not a value" (counted, never valued).
- `:338-339` base `condition_state()` returns `COND_UNKNOWN` for **every** condition.
- `:366-367` base `task_enter()` returns `{}` (cannot drive) for any name whose
  declaration is unsupported; `:410-411` base `event_matches()` always returns
  `COND_FALSE` ("no event bus", per its `:409` doc line).

### D.2 Guard binding — `game/src/ai/statetree/guard_bindings.gd` (685 lines)

Header honesty list (`:27-46`), paraphrased with exact reasons:

- `:28-29` every smart-object task + `PatrolPointData.SmartObjectComponent` UNKNOWN
  (no smart-object system).
- `:30-33` every targeting-group / individual-knowledge / attitude task vacuous:
  "`Extract Target From Targeting Group` cannot answer 'which target' —
  `targeting_scoring.gd` can score a DA against facts, but `observe()` feeds
  it none, so these stay vacuous at tree level". **This is the knowledge/
  attitude cutover blocker in one sentence.**
- `:34-35` every EQS (`Run Env Query` ×19 instances), gameplay-ability, lockdown,
  revive, combat-positioning task unsupported.
- `:36-38` every `Setup Patrol` output (`PatrolData`, `PatrolWorldLocation`,
  `PatrolWasInterrupted`, `PatrolBrokenLocation`) is a `RefAccessIndex` slot —
  port does not invent values.
- `:39-40` `GlobalParameterData` bags (named: `ResetAlertness`, `Target`,
  `ShouldReactToIncorrectObjects`, …) "schema only, always UNKNOWN".
- `:41-46` event tags — **STALE, see D.4** (claims 16 of 17 tags unemitted, one
  live emitter; superseded by `events.gd`'s 6-emitter census).

Declaration coverage (the whole handled surface):

- **Tasks:** `GUARD_TASK_DECL` `:63-136` declares **18** of the 77 payload task
  names (Setup/ Persist Patrol Data, Set Alertness, Move To, Rotate to Face,
  Delay Task, Complete Patrol/Broken Segment, Clear Focus, Set Focus (Actor),
  Set Focus (Location), STT Set Focus, Request Voice Line, Request Conditional
  Voice Line, Request Conditional Voice Line Copy, Repeatedly Trigger VO,
  Add/Track Targeting Groups). The other **59 distinct task names are
  UNSUPPORTED** (`declaration()` `:214`, `covers()` `:251` rejects) →
  `task_enter` returns `{}` → interpreter records `task_block "unsupported task '%s'"`
  (`interpreter.gd:661-668` area) and the instance is `UNSET`.
- **Conditions:** `GUARD_COND_DECL` `:137-162` declares **6** names
  (Is Carrying Major Loot, STC Blackboard Actor Is Set, Check Target Has
  Gameplay Tag, Bool Compare, Patrol Point Is Of Type, Object Is Valid).
  `condition_state()` `:491-542` handles exactly those 6; **every other of the
  36 distinct condition names falls through to `COND_UNKNOWN`**
  (`:540-542`, counted in `unknown_conditions`). Handled-but-degraded cases,
  verbatim-tier:
  - `:506-507` `Check Target Has Gameplay Tag` → TRUE iff FSM state ≠ Neutral
    and not knocked out (authored tag ignored; decl note `:148` admits
    "answered as 'the FSM is not NEUTRAL'… the port has no knowledge subsystem").
  - `:527-531` `Patrol Point Is Of Type` fallback: state name contains
    "Smart Object" → FALSE, "Patrol to Location" → TRUE (only when record UNKNOWN).
  - `:537-538` `Object Is Valid`: state name contains "Smart Object" → FALSE.
- **Vacuous fake-success tasks (12):** `VACUOUS_TASKS` `:164-177` =
  Complete Patrol Segment, Complete Broken Segment, Clear Focus,
  Set Focus (Actor), Set Focus (Location), STT Set Focus, Request Voice Line,
  Request Conditional Voice Line, Request Conditional Voice Line Copy,
  Repeatedly Trigger VO, Add Targeting Groups, Track Targeting Groups.
  `task_enter` `:572-573` immediately sets `status = SUCCEEDED` for each — no
  port effect, decl notes `:98-134` each admit the gap (no focus subsystem;
  VO tag-driven from FSM not tree; no targeting-group registry). Plus
  `task_tick` final fallthrough `return SUCCEEDED` (`:620`-area, after the
  named cases at `:588-619`): any other covered task that reaches tick
  completes successfully regardless of world state. Plus
  `TATState Tree Task Persist Patrol Data` → SUCCEEDED at enter (`:576-577`).
  These are the exact "faked success" leaves AGENTS.md forbids keeping
  silently — they are at least labelled `PORT GAP` in their decl notes.
- **Bag leaves (the literal UNKNOWN values):** `state_bags()` `:461`
  `"SmartObjectComponent": {value: VALUE_UNKNOWN, source: SOURCE_BOUND_UNKNOWN}`;
  `:467-470` the four Setup-Patrol outputs `VALUE_UNKNOWN / SOURCE_REF_ACCESS`;
  `:354` `point_type` defaults to string `"UNKNOWN"` when the guard record is
  unauthored (synthetic patrol) — note this one is only reached for non-authored
  guards (`authored_record` discriminator `:350`).
- **Honestly driven (non-vacuous) surface:** patrol-record leaves via
  `_bag_leaf` `:456-460` (authored vs 6×6 m fallback), `Move To` tick `:594-600`
  (FSM `wp_index` change or <1.0 m gate — same gate as FSM `_patrol_service_waypoint`),
  `Delay Task` bound `:611-619` (observes FSM `WaitSeconds` dwell), `Rotate to Face`
  `:601-610` (yaw error ≤0.10 rad or 3 s cap), `Set Alertness` `:627-641`
  (authored literal `EAlertnessLevel` vs FSM state; state-name inference only
  as fallback, comment claims 20/20 payload nodes carry the level),
  literal `Delay Task` via base handler `:558-559`.

### D.3 Interpreter stance — cutover claims checked

- `game/src/ai/statetree/interpreter.gd:52-54` **PORT DECISION 1**: "UNKNOWN is
  treated like FALSE for both selection and transition conditions. The
  interpreter never fires a transition on a condition the payload cannot
  evaluate; every UNKNOWN is recorded in the trace." (Labelled port decision
  in-file; under cycle-6 rules this is exactly a no-evidence semantics choice —
  inventory note, not an endorsement.)
- `interpreter.gd:613-628` `_condition()`: UNKNOWN increments
  `stats["conditions_unknown"]`, records `unknown_conditions[key]`, emits
  `condition_unknown` trace rows. `:960-973` transition evaluation treats
  TRUE-only as pass. `:661-668` unsupported task → `UNSET` + `task_block`.
- `game/src/ai/guard_ai.gd:5-16`: "hand FSM ships and the authored 21-tree
  StateTree runs shadow-only beside it (default off; writer spike deleted —
  zero writer activation)… STILL_UNVERIFIED permanent leg: the shipped
  StateTree tick body has no static body to decompile (85-slot / 35-distinct
  exhaustion, 0 tick bodies)… No parity claim is made… Issue #442 tracks the
  event-bus gap (16 of 17 trees cannot emit) that blocks any honest cutover."
  `:2065` "The hand FSM is the sole movement authority (#442 shadow-only…)".
  Shadow tick sites: `guard_ai.gd:1975` and `:2070` (two `_st_shadow.tick(delta)`
  calls — both read-only under `mutates() == false`); attach at `:619`;
  push at `:2307` (`_st_push` helper `:2304-2307`), `:2761` (STIM_CHANGE direct).
  **Cutover verdict: honestly not claimed anywhere in shipping code.** The
  stale "16 of 17" phrasing appears at `guard_ai.gd:15-16` and
  `guard_bindings.gd:41-46` — see D.4.

### D.4 Event census — measured this pass; "16 of 17" is STALE (DISAGREE with headers)

Recomputed from payload transitions + `required_event_to_enter` gates
(python, same algorithm as `events.gd:census()`): **17 distinct
`StateTreeEvent.*` tags, 92 gates (89 transition + 3 enter)**:
`TargetChange` 48, `StimChange` 14, `GameplayTagChange` 10,
`ReactionRoleChange` 4, `ConversationEvent` 2, `DistractionEvent` 2,
`LockdownNewAlarmGuard` 2, and 1 each: `AbandonLockdown`, `Civilian.Flee`,
`ClueChange`, `ConversationEvent.Response`, `LockdownEvent`,
`LockdownGuardLeaving`, `LockdownHoldPosition`, `SharePartnerLost`,
`ShareTarget`, `ReactionEventEnd`.

`game/src/ai/statetree/events.gd` (148 lines) registers **6 emitters**
(`EMITTERS` const), each with a verified live push site in `guard_ai.gd`:

| Tag | Gates | Emitter (events.gd) | Push site (verified) |
|---|---|---|---|
| `StateTreeEvent.StimChange` | 14 | `guard_ai._hear` (NoiseBus record passes filters) — **PORT INFERENCE** (events.gd header) | `guard_ai.gd:2761` |
| `StateTreeEvent.TargetChange` | 48 | `_service_combat` + `_set_alertness` combat-exit | `guard_ai.gd:1699, 2189` |
| `StateTreeEvent.GameplayTagChange` | 10 | `_set_alertness` real transition — **PORT INFERENCE** | `guard_ai.gd:1688` |
| `StateTreeEvent.ReactionRoleChange` | 4 (2 enter) | `_combat_role` on role change | `guard_ai.gd:2279` |
| `StateTreeEvent.ReactionEventEnd` | 1 | `_release_combat_role` | `guard_ai.gd:2295` |
| `StateTreeEvent.DistractionEvent` | 2 (1 enter) | `_hear` record tagged `bottle` | `guard_ai.gd:2771` |

So **6 of 17 tags emitted (79 of 92 gates reachable), 11 tags / 13 gates have
no emitter**: `AbandonLockdown`, `Civilian.Flee`, `ClueChange`,
`ConversationEvent`, `ConversationEvent.Response`, `LockdownEvent`,
`LockdownGuardLeaving`, `LockdownHoldPosition`, `LockdownNewAlarmGuard`,
`SharePartnerLost`, `ShareTarget`. All lockdown/conversation/share branches
are unreachable in shadow and would stay unreachable at cutover until those
emitters exist. Two of the six live emitters are explicitly **PORT INFERENCE**
(payload serialises tag names only — `events.gd` header admits the mapping is
inferred, not authored). `guard_bindings.event_matches()` `:675-680` matches
by exact tag string (TRUE/FALSE, never UNKNOWN) — honest shape.

PLUGIN_AUDIT StateTree/GameplayStateTree rows ("16 of 17 trees cannot emit",
"#442 blocks cutover") and the in-code headers at `guard_ai.gd:15` /
`guard_bindings.gd:41-46`: **DISAGREE on the number, AGREE on the conclusion.**
The "16 of 17" figure predates the #442 emitter wiring now in `events.gd`;
measured reality is 11 of 17 tags unemitted. Cutover is still blocked — by
the 11 dead tags **plus** the vacuous/UNKNOWN leaves in D.2, which no event
wiring fixes. `coverage.gd` (400 lines) already encodes this honestly:
`VACUOUS_TREES` names `ST_Subtree_IntruderNoLongerSuspicious` as structurally
covered but behaviourally vacuous (2 of 3 tasks PORT GAPs), and separates
`fully_covered` (structural) from `fully_parity_covered` (data parity).

### D.5 `targeting_scoring.gd` fact seams — how fed, defaults, fabricated branches

`game/src/ai/targeting_scoring.gd` (291 lines) header (`:15-50`) is accurate:
skeleton over the 9 shipped DAs; `matches` true only when every enabled
consideration resolved **and** passed (score ≥ 0.5); any unresolved input →
`matches=false` + listed in `unresolved`.

Fact seams (all optional keys; **missing = unresolved**, never a default
value — verified in `score()` `:244-246,268-270` and siblings):

| Fact key | Line(s) | Maps to input kind |
|---|---|---|
| `attitude_ok` | `:244-246` | `IsAttitude` |
| `knowledge_ok` | `:268-270` | `HasIndividualKnowledgeOfTarget` |
| `trait_ok` | `:241-242` | `HasTrait` |
| `alertness_ok` | `:247-248` | `AlertnessMatches` |
| `accessible_zone` | `:250-251` | `AccessibleZone` |
| `has_path` | `:253-254` | `HasPathToTarget` |
| `slot_available` | `:256-257` | `SmartObjectHasSlotAvailable` |
| `clue_interactable` | `:259-260` | `IsClueInteractableByTarget` |
| `line_of_sight` | `:262-263` | `LineTraceToTarget` |
| `detection_ok` | `:265-266` | `DetectionMatches` |
| `visible` | `:238-239` | `MatchesVisibility` |
| `distance_cm` | `:231-233` | `Distance` (≤ authored `MaxDistance`) |
| `is_current_target` | `:222-223` | `IgnoreIfCurrentTarget` gate |

How fed: **never, in shipping code.** The only caller chain is
`guard_bindings.targeting_score(da_name, facts)` (`guard_bindings.gd:235-236`,
delegates to `TargetingScoring.new().score(...)`), and a repo-wide grep for
`targeting_score(` in `game/src` finds **no call site** — only the definition
and two decl-note mentions (`guard_bindings.gd:130,134`). `observe()`
(`guard_bindings.gd:303ff`) snapshots position/alertness/patrol fields only;
it supplies zero facts (header `:30-33` admits this). Defaults therefore =
unresolved-list entry + `matches=false` — fail-closed and honest, except two
branches below.

Fabricated / no-data branches (quoted):

1. **MatchesTagQuery auto-resolves on missing data** (`:234-237`):
   `elif kind.find("MatchesTagQuery") >= 0: input_value = tag_query_matches(q, target_tags); resolved = true`
   — no `facts.has(...)` guard; `target_tags` defaults to `[]` (`:189`) and
   `tag_query_matches` returns false on empty/short streams (`:142-143`).
   Missing facts thus become a *resolved FALSE* (RC score ≈ 0) instead of
   unresolved. Contrast `CheckUtilityTargetingGroup` (`:271-274`), which
   correctly requires `facts.has("target_tags")`. This is the one place the
   skeleton invents a value from absence.
2. **IgnoreIfCurrentTarget skip** (`:222-228`): when the authored
   `evaluation_condition` string contains `IgnoreIfCurrentTarget` and
   `facts.is_current_target` is true → `resolved=true, score=1.0, skipped=true`.
   Semantics inferred from the enum name; no native body cited in-file.
3. **Combine law** (`:283` `score_min = minf(score_min, r)`, `:290`
   `matches = … score_min >= 0.5`): min-combine + 0.5 threshold are asserted
   without a `STILL_UNVERIFIED` flag (contrast `drowsy_evaluator.gd`, which
   flags its own product law). No decompiled body in evidence this pass.
4. **Tag-query opcodes** (`:55-57` consts ANY=1/ALL=2/NONE=3; `:148-164`
   match): documented in header (`:37-42`) as stream decoding; no source
   anchor cited in-file beyond the DA path. Treated here as
   `STILL_UNVERIFIED`, not disproven.
5. **Not fabricated:** `response()` `:122-127` hardcodes
   `RC_BoolIsTrue: 0→3.975034e-08, 1→0.99999994` and inverse for False —
   both match `extracted/json/AI/Utility/ResponseCurves/RC_BoolIs*.json`
   keys exactly (verified §C.1); unknown curve → `-1.0` → unresolved (`:277-278`).

---

## (e) CUT candidates inventory

Scope-grep method (read-only): `grep -rn <name> game/src/ai game/src/stealth --include="*.gd"`,
plus full-`game/src` greps where noted. All counts verified this pass.

### E.1 Inert patrol path in `shadow_runner.gd` (339 lines total)

Why refused, verbatim-tier: header `:11-18` — "`patrol` — REFUSED INERT,
unconditionally (Cycle-4 strip, #442…): the experimental writer spike
(`writer_spike.gd`) is DELETED and its env leg (`TAT2_STATETREE_WRITER`) is
inert… `attach()` returns null… because `guard_bindings.mutates()` is false.
Zero writer activation is the only stance."

Patrol-specific code (the cuttable mass):

| Lines | Content |
|---|---|
| `:42` | `MODE_PATROL = "patrol"` const |
| `:55` | `static var _patrol_refusal` |
| `:94-96` | `parse_mode()` patrol leg + warning text |
| `:104-105` | `enabled()` — shadow-only gate (`mode() == MODE_SHADOW`) |
| `:108-118` | `patrol_refusal()` record builder (11 lines) |
| `:149` | `_patrol_refusal = ""` in `cleanup_static_caches()` |
| `:161-166` | `attach()` patrol branch: push_error once with reason string at `:164` ("`guard_bindings.mutates()` is false and the experimental writer spike is deleted (Cycle-4, #442 shadow-only); use TAT2_STATETREE=shadow"), `return null` |

**≈ 25 lines** of patrol leg inside a 339-line file. The rest (shadow runner,
`trace_all_trees` structural harness `:290-329`, `coverage()` `:335-339`) is
**not** inert-dead: consumers verified — `guard_ai.gd` preloads
`shadow_runner.gd` (`:55`), calls `attach` (`:619`), `.tick` (`:1975,:2070`),
`.push_event` (`:2307,:2761`), `cleanup_static_caches` (`:3835`).
Scoped grep: string `shadow_runner` in `ai/`+`stealth/` = **3 hits**
(preload in guard_ai, two self-references in shadow_runner itself).
Cutting the patrol leg removes ~25 lines and one env mode; cutting the whole
file would break the shadow harness + event census consumers — **not**
recommended by this dossier; the patrol *mode* is the cut candidate, exactly
as REAP_PLAN names it ("`shadow_runner` inert patrol path").

### E.2 `targeting_scoring.gd` (291 lines) — dead-unless-fed skeleton

Consumers (verified): string `targeting_scoring` in `ai/`+`stealth/` =
**5 hits** (preload `guard_bindings.gd:58` + header/note mentions `:32,:130,:230`
+ its own header references). Runtime call graph: exactly **one** delegation,
`guard_bindings.targeting_score()` `:235-236`; **zero callers** of
`targeting_score(` anywhere in `game/src`. `TargetingScoring` name grep in
`game/src` returns only that preload + delegation line.

Dead/no-data mass inside `score()` (`:171-291`):

- The 10 boolean fact-seam branches (`:241-270`, ≈30 lines incl. `visible`)
  can never resolve in shipping play (no feeder exists — §D.5). They are
  honest fail-closed code, but they are also unreachable; keeping them means
  keeping a facts *contract* with no producer.
- `MatchesTagQuery` branch (`:234-237`, 4 lines) actively fabricates FALSE
  from missing data (see §D.5.1) — cut-or-fix candidate regardless.
- The registry loader (`ensure_loaded` `:65-85`, `names/size/has_da/consideration`
  `:91-115`, ≈35 lines) reads `res://data/generated/gameplay/guard_behavior.json`
  `targeting_considerations` (9 rows) — which is **absent on a fresh clone**
  (gitignored; verified absent in worktree). Without regeneration the module
  silently scores nothing (`_registry.has` false → unresolved `:180-182`).
- Combinator core that *is* data-backed: `response()` `:122-127` (RC curves
  verified), `Distance` `:231-233` (authored `MaxDistance`), tag-query decode
  `:132-164` (opcode semantics unverified).

Cut shape (for the programmer team to decide): the whole file is deletable
without breaking any shipping behaviour (zero callers), **or** keep
`response()`+Distance+tag-query as the evidenced core and delete the 10
fact-seam branches + `IgnoreIfCurrentTarget` skip + min/0.5 combine until a
facts producer (knowledge/perception) exists. Either way the
`MatchesTagQuery` auto-resolve must not survive as-is.

### E.3 Other no-data branches inventory (ai/ + stealth/)

- `guard_bindings.gd` vacuous SUCCEEDED tasks: 12 names (`:164-177`), fake
  success at `:572-573`, plus tick fallthrough `:620` and Persist-Patrol
  immediate SUCCEEDED `:576-577`. ≈15 lines of mechanism + 12 decl rows
  (`:96-135`). These are the largest labelled-fake-success mass in scope.
- `bindings.gd` base `Delay Task` literal driver (`:364-387,393-397`) is
  data-backed (authored Duration) — **not** a cut candidate.
- `graphs/behavior_tree.gd` ships exactly `BT_WaitInfinite` (Selector+Wait
  0.1 s, authored) with other node classes as counted STILL_UNVERIFIED stubs
  (header verified this pass) — honest stub, not fabricated success.
  Consumers: `ai_graphs.json`-driven; producer `tools/parse_ai_graphs.py`
  (audit OSEGenericGraph row). No cut recommended from RE evidence alone.
- `light_probe.gd` registry (see §f) is port-invented but functional
  (371 lines, real consumers in sight/light paths per PLUGIN_AUDIT
  OSELightDetection row) — not inert.

---

## (f) LightDetection registry gap (brief)

`OSELightDetection.hpp:40` `UOSELightDetectionComponent` (0xD8; `_CharacterOwner` 0x00A8,
`_LightDetectionInterface` 0x00B0), `:61` `UOSELightDetectionWorldSubsystem`
(0x180; `LightDetectionComponents[]` 0x0040, `MovableLightEmittingComponents[]` 0x0050,
`HandleToLightEmitterRuntimeDataMap` `TMap<FLightEmitterHandle,FLightEmitterRuntimeData>` 0x0060),
`:69` `UOSELightEmittingComponent` (0xC0; `_lightComponent`, `_lightFudgeValue`, `_registeredHandle`) —
all three audit line anchors **AGREE** (verified `awk` 36–76). Port side:
`game/src/stealth/light_probe.gd` (371 lines verified `wc -l`) samples scene
`Light3D`s directly via its own `registered_lights: Array[Light3D]` (`:64`) with
`register_light()` (`:86`, doc'd "Port-only: Godot Light3D registry add; shipped
UE has no light-probe registry…" — truncated in grep, substance verified) and
`clear_lights()` (`:92`); curve math is authored-faithful
(`light_intensity_range_multiplier` `:152`, `minimum_light_detection_for_speed`
`:168`, endpoints from `C_LightIntensityToRangeMultiplier` /
`C_MovementSpeedToMinimumLightDetectionValue`, §C.1). Gap = the UE
world-subsystem emitter registry/handle-map/octree (`FLightEmitterOctreeEntryData`
is opaque 0x10 in the dump) has no port counterpart; Godot-side probing
replaces registration. Consumer-seam only; no registry semantics claimed.

---

## (g) OSEVoiceLineKnowledge — consumer seam only (core/ out of scope, untouched)

Shipped data: **8 files** `extracted/json/AI/VO/Conditional/VOLC_*.json`
(Verified by `ls`/`find`): `VOLC_BrokenObject_Inspection_Initial` (0 conditional
lines — default only), `VOLC_BrokenObject_Inspection_Remark` (3 lines),
`VOLC_Fleeing_ObservedThief_CallForHelp` (3), `VOLC_FoundCombatTarget` (2),
`VOLC_Greet` (1), `VOLC_IdleAloneOnPatrol` (6), `VOLC_ObservedDowned` (3),
`VOLC_PrivateZone_Detected` (1). Shape per file (1 entry, `OSEConditionalVoiceLineDataAsset`):
`_voiceLineTag` (e.g. `VoiceLine.Conditional.Greet`),
`_defaultVoiceVerbTag` (e.g. `VoiceVerb.Enemy.Greet.FirstObserved`),
`_linesWithConditions[]` each `{_tagToPlayIfConditionsMet, _tagConditionsToMeet
(FGameplayTagQuery), _totalWeight, _cachedQueryComplexity}` — condition queries
reference `VoiceKnowledge.Character.*` / `AI.Object.Broken.*` tags, i.e. they
consume the §b knowledge store. Header anchors verified:
`OSEVoiceLineKnowledge.hpp:29` `UOSEConditionalVoiceLineDataAsset` (0x50),
`:45` `UOSEVoiceLineKnowledgeComponent` (0xC0:
`_voiceLineDataMap` 0x00A8 + `UOSEIndividualKnowledgeComponent*` 0x00B8),
BFL `:37-43` (`GetVoiceVerbFromKnowledge`, `GetVoiceVerbFromConditionalLineWithTagContainer`,
`GetVoiceLineKnowledgeComponent`); audit's `:45`/`:29` **AGREE**. Shipped
consumer seam exists in `UB_UtilityBehaviorBase` function
`Trigger Conditional VOLine For Current Target` (§C.1) — the BP that would
call `GetVoiceVerbFromKnowledge` with the utility current target.

Port side (read-only check, **no edits** — `core/` is REAP-AUDIO scope):
`game/src/core/vo_director.gd` (1032 lines) grep counts, verified this pass:
`knowledge` = **0**, `conditional` = **0**, `trait` = **0** (each `grep -c -i`
returned 0; combined audit claim "verified 0 `knowledge|trait|conditional` hits"
— **AGREE, reproduced**). Its header self-labels the cue→triple mapping
`STILL_UNVERIFIED` (`vo_director.gd:16`-area, lines 12–20 read this pass: the
literal `STILL_UNVERIFIED` bullet sits in that range). The 8 VOLC assets have
no consumer in the port; wiring them requires the §b knowledge store first.

---

## NOT FOUND / STILL_UNVERIFIED summary (what was searched)

| Item | Status | Searched |
|---|---|---|
| Exhaustive `WorldCondition` use in TAT.hpp beyond `FTATWorldCondition_SmartObjectOwnerTagQuery` | STILL_UNVERIFIED | `grep -n "class FTATWorldCondition\|WorldCondition" TAT.hpp \| head -20` (2 hits shown; untruncated census not run) |
| `TAT.uproject` `SmartObjectsModule` dependency | carried from audit, NOT re-verified | PLUGIN_AUDIT method section only (out of this pass's greps) |
| `FIndividualKnowledge` inner layout (0x20 opaque) | NOT FOUND in CXX dump | whole `OSEIndividualKnowledge.hpp` |
| BP asset attaching `UOSEIndividualKnowledgeComponent` to controllers | NOT FOUND / STILL_UNVERIFIED | filename find over `extracted/json` for *Knowledge*/*Attitude* (3 hits only, §B.5) |
| Utility goal-selection / combine / RefreshWeights bodies; token grant/debt bodies; manager tick budgeting | NOT FOUND (declarations only) | full `OSEAI.hpp` class/struct census; `AI/Utility/**` file find; agent_065 grep note |
| `UUtilityGoalSet` instance data under `extracted/json/AI/Utility/**` | NOT FOUND (scoped) | filename find + content grep for `UtilityBehaviorSet|UtilityStateEvaluator|UtilityAIStateBase` |
| Tag-query opcode semantics (1/2/3 ANY/ALL/NONE) in targeting_scoring | STILL_UNVERIFIED | in-file header only; no native body cited/found this pass |
| `ST_SmartObject_DefensiveSpot` task bodies (`Request VO`, `Trigger Anim`) | STILL_UNVERIFIED | node-index references in dump; bodies not expanded this pass |
| SmartObject runtime claim/travel semantics beyond registration | STILL_UNVERIFIED | all `agent_*.md` grep `SmartObject` (3 files, §A.6) |
| Event-bus completeness for the 11 unemitted tags | NOT FOUND (no emitter) | payload census vs `events.gd` EMITTERS + `guard_ai.gd` push-site grep (§D.4) |




...[truncated 22452 chars]