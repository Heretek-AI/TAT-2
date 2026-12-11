# ST_Subtree_ReviveNPC — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_ReviveNPC.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=16 transitions=15 nodes=16 (tasks=11 conditions=5) · Params=['Target', 'ShouldActuallyRevive']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Extract Target :: Extract Target From Targeting Group" as S1
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S2
    state "Set Focus :: Set Focus (Actor)" as S3
    state "VO Line :: Request Conditional Voice Line" as S4
    state "Clear Focus :: Clear Focus" as S5
    state "Move To Target :: (TAT) Move To" as S6
    state "Should Revive" as S7
    state "Interact :: Use Interactable Actor" as S8
    state "Find Location :: Run Env Query" as S9
    state "Search Area around incapacitate → ST_Subtree_GeneralInvestigateStim" as S10
    state "Shouldn't Revive" as S11
    state "Set Target Location in Blackboard :: TATState Tree Task Set Blackboard Value" as S12
    state "Find Location :: Run Env Query" as S13
    state "Search Area around incapacitate → ST_Subtree_GeneralInvestigateStim" as S14
    state "Finish :: Delay Task" as S15

    S1 --> S2 : "OnStateCompleted:None"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> S4 : "OnStateCompleted:None"
    S4 --> S5 : "OnStateCompleted:None"
    S5 --> S6 : "OnStateCompleted:None"
    S6 --> S7 : "OnStateSucceeded:None"
    S6 --> [*] fail : "OnStateFailed:None"
    S8 --> S9 : "OnStateCompleted:None"
    S9 --> S10 : "OnStateCompleted:None"
    S10 --> S15 : "OnStateCompleted:None"
    S11 --> S15 : "OnTick:None | N14 Check Target Has Gameplay Tag(Condition.Negative)"
    S12 --> S13 : "OnStateCompleted:None"
    S13 --> S14 : "OnStateCompleted:None"
    S14 --> S13 : "OnStateCompleted:None | N15 Check Target Has Gameplay Tag(Condition.Negative)"
    S15 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Extract Target | Raise Alertness | OnStateCompleted | None | — |
| T1 | Raise Alertness | Set Focus | OnStateCompleted | None | — |
| T2 | Set Focus | VO Line | OnStateCompleted | None | — |
| T3 | VO Line | Clear Focus | OnStateCompleted | None | — |
| T4 | Clear Focus | Move To Target | OnStateCompleted | None | — |
| T5 | Move To Target | Should Revive | OnStateSucceeded | None | — |
| T6 | Move To Target | FAIL(65533) | OnStateFailed | None | — |
| T7 | Interact | Find Location | OnStateCompleted | None | — |
| T8 | Find Location | Search Area around incapacitate | OnStateCompleted | None | — |
| T9 | Search Area around incapacitate | Finish | OnStateCompleted | None | — |
| T10 | Shouldn't Revive | Finish | OnTick | None | N14 Check Target Has Gameplay Tag[Condition.Negative] |
| T11 | Set Target Location in Blackboard | Find Location | OnStateCompleted | None | — |
| T12 | Find Location | Search Area around incapacitate | OnStateCompleted | None | — |
| T13 | Search Area around incapacitate | Find Location | OnStateCompleted | None | N15 Check Target Has Gameplay Tag[Condition.Negative] |
| T14 | Finish | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | Extract Target From Targeting Group | Extract Target | 2 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.UnconciousNPC"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N1 | TATState Tree Task Set Alertness | Raise Alertness | 4 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |
| N2 | Set Focus (Actor) | Set Focus | 6 | `{"InstanceObject": {"ObjectName": "STT_SetFocus_C'ST_Subtree_ReviveNPC:STT_SetFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_ReviveNPC.5"}}` |
| N3 | Request Conditional Voice Line | VO Line | 8 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Subtree_ReviveNPC:STT_RequestVOLine_Conditional_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_ReviveNPC.4"}}` |
| N4 | Clear Focus | Clear Focus | 10 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Subtree_ReviveNPC:STT_ClearFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_ReviveNPC.2"}}` |
| N5 | [TAT] Move To | Move To Target | 12 | `{"bContinuousGoalTracking": false, "bShouldDirectMove": false, "AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 5.0, "FilterCl` |
| N6 | Use Interactable Actor | Interact | 15 | `{"InstanceObject": {"ObjectName": "STT_InteractWithInteractable_C'ST_Subtree_ReviveNPC:STT_InteractWithInteractable_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_ReviveNPC.3"}}` |
| N7 | Run Env Query | Find Location | 17 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 1}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N8 | TATState Tree Task Set Blackboard Value | Set Target Location in Blackboard | 21 | `{"AIController": null, "Location": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "BlackboardKeyName": "TargetLocation"}` |
| N9 | Get Actor Location | global/cond | 0 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'Vector'", "ObjectPath": "/Script/CoreUObject"}, "ID": "4DCF978F-47943226-BF2BB294-00336A1F", "Name": "SearchLocation", "ValueType": "EPropertyBa` |
| N10 | Run Env Query | Find Location | 23 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 1}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N11 | Delay Task | Finish | 26 | `{"duration": 0.2, "RandomDeviation": 0.0, "bRunForever": false}` |
| N12 | Bool Compare | global/cond | 1 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N13 | Bool Compare | global/cond | 2 | `{"TargetingGroup": {"TagName": "AI.Targeting.Actor.UnconciousNPC"}, "AIController": null, "ResultActor": {"RefAccessIndex": {"Value": 0}}}` |
| N14 | Check Target Has Gameplay Tag | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N15 | Check Target Has Gameplay Tag | global/cond | 4 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |

## Linked subtrees

- S10 `Search Area around incapacitate` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
- S14 `Search Area around incapacitate` → `/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.0` present=True
