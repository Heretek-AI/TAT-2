# ST_Subtree_GeneralInvestigateStim — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=23 transitions=26 nodes=20 (tasks=19 conditions=1) · Params=['AlertnessToRaiseTo', 'InitialDelayDuration', 'DelayDuration', 'LoopCount', 'InitialInvestigationVOLine', 'InvestigationSearchingVOLine', 'InvestigationGiveUpVOLine', 'InitialSearchLocation', 'InnerSearchRadius', 'OuterSearchRadius']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "General Reaction" as S1
    state "Look At Location :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0})" as S2
    state "Raise Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Suspicious)" as S3
    state "Initial Investigation VO :: Request Voice Line" as S4
    state "Clear Focus :: Clear Focus" as S5
    state "Delay :: Delay Task" as S6
    state "Move To Stim Location :: (TAT) Move To" as S7
    state "Move To Nearby Stim Location if the actual location isn't reachable" as S8
    state "Set Target Location in Blackboard :: TATState Tree Task Set Blackboard Value" as S9
    state "Run EQS to Find Investigation Location :: Run Env Query" as S10
    state "Move to nearby location :: (TAT) Move To" as S11
    state "Searching Voice Line :: Request Voice Line" as S12
    state "Wait :: STT Trigger Search Animation" as S13
    state "Investigate Nearby Locations" as S14
    state "Run EQS to Find Investigation Location :: Run Env Query" as S15
    state "Move To Stim Location :: (TAT) Move To" as S16
    state "Searching Voice Line :: Request Voice Line" as S17
    state "Wait :: STT Trigger Search Animation" as S18
    state "Loop :: TATState Tree Task Loop" as S19
    state "Lower Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Neutral)" as S20
    state "Finish Investigation Voice Line :: Request Voice Line" as S21
    state "Delay :: Delay Task" as S22

    S1 --> S0 : "OnStateCompleted:None"
    S2 --> S3 : "OnStateCompleted:None"
    S3 --> S4 : "OnStateCompleted:None"
    S4 --> S5 : "OnStateCompleted:None"
    S5 --> S6 : "OnStateCompleted:None"
    S6 --> S7 : "OnStateCompleted:None"
    S7 --> S12 : "OnStateSucceeded:None"
    S7 --> S8 : "OnStateFailed:None"
    S9 --> S10 : "OnStateCompleted:None"
    S10 --> S11 : "OnStateSucceeded:None"
    S10 --> S12 : "OnStateFailed:None"
    S11 --> S12 : "OnStateSucceeded:None"
    S11 --> S12 : "OnStateFailed:None"
    S12 --> S13 : "OnStateCompleted:None"
    S13 --> S14 : "OnStateCompleted:None"
    S15 --> S16 : "OnStateSucceeded:None"
    S15 --> S19 : "OnStateFailed:None"
    S16 --> S17 : "OnStateCompleted:None"
    S17 --> S18 : "OnStateCompleted:None"
    S18 --> S19 : "OnStateSucceeded:None"
    S18 --> S7 : "OnStateFailed:None"
    S19 --> S14 : "OnStateSucceeded:None"
    S19 --> S21 : "OnStateFailed:None"
    S20 --> S21 : "OnStateCompleted:None"
    S21 --> S22 : "OnStateCompleted:None"
    S22 --> [*] exit : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | General Reaction | Root | OnStateCompleted | None | — |
| T1 | Look At Location | Raise Alertness | OnStateCompleted | None | — |
| T2 | Raise Alertness | Initial Investigation VO | OnStateCompleted | None | — |
| T3 | Initial Investigation VO | Clear Focus | OnStateCompleted | None | — |
| T4 | Clear Focus | Delay | OnStateCompleted | None | — |
| T5 | Delay | Move To Stim Location | OnStateCompleted | None | — |
| T6 | Move To Stim Location | Searching Voice Line | OnStateSucceeded | None | — |
| T7 | Move To Stim Location | Move To Nearby Stim Location if the actual location isn't reachable | OnStateFailed | None | — |
| T8 | Set Target Location in Blackboard | Run EQS to Find Investigation Location | OnStateCompleted | None | — |
| T9 | Run EQS to Find Investigation Location | Move to nearby location | OnStateSucceeded | None | — |
| T10 | Run EQS to Find Investigation Location | Searching Voice Line | OnStateFailed | None | — |
| T11 | Move to nearby location | Searching Voice Line | OnStateSucceeded | None | — |
| T12 | Move to nearby location | Searching Voice Line | OnStateFailed | None | — |
| T13 | Searching Voice Line | Wait | OnStateCompleted | None | — |
| T14 | Wait | Investigate Nearby Locations | OnStateCompleted | None | — |
| T15 | Run EQS to Find Investigation Location | Move To Stim Location | OnStateSucceeded | None | — |
| T16 | Run EQS to Find Investigation Location | Loop | OnStateFailed | None | — |
| T17 | Move To Stim Location | Searching Voice Line | OnStateCompleted | None | — |
| T18 | Searching Voice Line | Wait | OnStateCompleted | None | — |
| T19 | Wait | Loop | OnStateSucceeded | None | — |
| T20 | Wait | Move To Stim Location | OnStateFailed | None | — |
| T21 | Loop | Investigate Nearby Locations | OnStateSucceeded | None | — |
| T22 | Loop | Finish Investigation Voice Line | OnStateFailed | None | — |
| T23 | Lower Alertness | Finish Investigation Voice Line | OnStateCompleted | None | — |
| T24 | Finish Investigation Voice Line | Delay | OnStateCompleted | None | — |
| T25 | Delay | EXIT(65534) | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | TATState Tree Task Rotate to Face | Look At Location | 3 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::FaceLocation", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "Precisi` |
| N1 | TATState Tree Task Set Alertness | Raise Alertness | 5 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Suspicious", "RunUntilAnimationFinished": true}` |
| N2 | Request Voice Line | Initial Investigation VO | 7 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_GeneralInvestigateStim:STT_RequestVOLine_C_4'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.3"}}` |
| N3 | Clear Focus | Clear Focus | 9 | `{"InstanceObject": {"ObjectName": "STT_ClearFocus_C'ST_Subtree_GeneralInvestigateStim:STT_ClearFocus_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.2"}}` |
| N4 | Delay Task | Delay | 11 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N5 | [TAT] Move To | Move To Stim Location | 13 | `{"bContinuousGoalTracking": true, "bShouldDirectMove": false, "AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 10.0, "FilterCl` |
| N6 | TATState Tree Task Set Blackboard Value | Set Target Location in Blackboard | 16 | `{"AIController": null, "Location": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "BlackboardKeyName": "TargetLocation"}` |
| N7 | Run Env Query | Run EQS to Find Investigation Location | 18 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 0}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N8 | [TAT] Move To | Move to nearby location | 20 | `{"bContinuousGoalTracking": true, "bShouldDirectMove": false, "AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterCla` |
| N9 | Request Voice Line | Searching Voice Line | 22 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_GeneralInvestigateStim:STT_RequestVOLine_C_5'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.4"}}` |
| N10 | STT Trigger Search Animation | Wait | 24 | `{"InstanceObject": {"ObjectName": "STT_TriggerAndWaitForAnimation_C'ST_Subtree_GeneralInvestigateStim:STT_TriggerAndWaitForAnimation_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.7"` |
| N11 | Run Env Query | Run EQS to Find Investigation Location | 27 | `{"ResultActor": {"RefAccessIndex": {"Value": 65535}}, "ResultVector": {"RefAccessIndex": {"Value": 2}}, "SmartObjectSlotHandle": {"RefAccessIndex": {"Value": 65535}}, "QueryOwner": null, "QueryTemplate": {"ObjectName": "` |
| N12 | [TAT] Move To | Move To Stim Location | 29 | `{"bContinuousGoalTracking": false, "bShouldDirectMove": false, "AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 0.0, "FilterCl` |
| N13 | Request Voice Line | Searching Voice Line | 31 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_GeneralInvestigateStim:STT_RequestVOLine_C_6'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.5"}}` |
| N14 | STT Trigger Search Animation | Wait | 33 | `{"InstanceObject": {"ObjectName": "STT_TriggerAndWaitForAnimation_C'ST_Subtree_GeneralInvestigateStim:STT_TriggerAndWaitForAnimation_C_2'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.8"` |
| N15 | TATState Tree Task Loop | Loop | 35 | `{"MaxLoopCount": 3, "LoopCount": {"RefAccessIndex": {"Value": 3}}}` |
| N16 | TATState Tree Task Set Alertness | Lower Alertness | 37 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Neutral", "RunUntilAnimationFinished": true}` |
| N17 | Request Voice Line | Finish Investigation Voice Line | 39 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_C'ST_Subtree_GeneralInvestigateStim:STT_RequestVOLine_C_7'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Subtree_GeneralInvestigateStim.6"}}` |
| N18 | Delay Task | Delay | 41 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N19 | Integer Compare | global/cond | 0 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |

## Linked subtrees

- (none)
