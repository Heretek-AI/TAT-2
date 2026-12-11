# ST_Patrol — human-readable behaviour graph (Lane D)

Source: `extracted/json/AI/StateTrees/SubTrees/ST_Patrol.json` (TatDump) · Generator: `tools/re/offline_dump/laneD/stguard_to_mermaid.py`
Counts: states=23 transitions=22 nodes=28 (tasks=19 conditions=9) · Params=['ResetAlertness']
Flags: none

## Mermaid stateDiagram (hierarchy flattened)

```mermaid
stateDiagram-v2
    state "Root" as S0
    state "Set Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Neutral)" as S1
    state "Distractable Window :: STT Distraction Smart Objects" as S2
    state "Patrol :: TATState Tree Task Persist Patrol Data; Repeatedly Trigger VO" as S3
    state "Set Next Patrol Path Point :: TATState Tree Task Setup Patrol" as S4
    state "Has Broken Location?" as S5
    state "Raise alertness (so we run back) :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Alerted)" as S6
    state "Move To Broken Point :: Move To" as S7
    state "Set Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Neutral)" as S8
    state "Complete :: Complete Broken Segment" as S9
    state "Reset Alertness :: TATState Tree Task Set Alertness(AlertnessLevel=EAlertnessLevel::Neutral)" as S10
    state "Is Patrol Point A Smart Object?" as S11
    state "Move to and Use Smart Object :: Use Smart Object" as S12
    state "Is Patrol Point A Patrol to Location" as S13
    state "Move To Point :: Move To" as S14
    state "Say a Voice Line :: Request Conditional Voice Line" as S15
    state "Rotate :: TATState Tree Task Rotate to Face(TargetLocation={'X': 0.0, 'Y': 0.0, 'Z': 0.0})" as S16
    state "Delay :: Delay Task" as S17
    state "Complete Segment :: Complete Patrol Segment" as S18
    state "Failed :: Delay Task" as S19
    state "Distractions" as S20
    state "Extract distraction Event :: Extract Distraction Data" as S21
    state "Move to and use SO :: STT Use Smart Object with Target Slot Handle" as S22

    S1 --> S2 : "OnStateCompleted:None"
    S3 --> [*] exit : "OnStateSucceeded:None"
    S3 --> S21 : "OnEvent:StateTreeEvent.DistractionEvent"
    S4 --> S5 : "OnStateSucceeded:None"
    S4 --> S19 : "OnStateFailed:None"
    S5 --> S10 : "OnStateCompleted:None"
    S6 --> S7 : "OnStateCompleted:None"
    S7 --> S8 : "OnStateCompleted:None"
    S8 --> S9 : "OnStateCompleted:None"
    S9 --> S4 : "OnStateCompleted:None"
    S10 --> S11 : "OnStateCompleted:None"
    S12 --> S18 : "OnStateCompleted:None"
    S14 --> S15 : "OnStateSucceeded:None"
    S14 --> S3 : "OnStateFailed:None"
    S15 --> S16 : "OnStateCompleted:None"
    S16 --> S17 : "OnStateCompleted:None"
    S17 --> S18 : "OnStateCompleted:None"
    S18 --> S4 : "OnStateCompleted:None"
    S19 --> S3 : "OnStateCompleted:None"
    S21 --> S22 : "OnStateSucceeded:None"
    S21 --> S3 : "OnStateFailed:None"
    S22 --> S3 : "OnStateCompleted:None"
```

## Transition table (owner → target · trigger · event · conditions)

| # | Owner | → Target | Trigger | Event | Conditions |
|---|---|---|---|---|---|
| T0 | Set Alertness | Distractable Window | OnStateCompleted | None | — |
| T1 | Patrol | EXIT(65534) | OnStateSucceeded | None | — |
| T2 | Patrol | Extract distraction Event | OnEvent | StateTreeEvent.DistractionEvent | — |
| T3 | Set Next Patrol Path Point | Has Broken Location? | OnStateSucceeded | None | — |
| T4 | Set Next Patrol Path Point | Failed | OnStateFailed | None | — |
| T5 | Has Broken Location? | Reset Alertness | OnStateCompleted | None | — |
| T6 | Raise alertness (so we run back) | Move To Broken Point | OnStateCompleted | None | — |
| T7 | Move To Broken Point | Set Alertness | OnStateCompleted | None | — |
| T8 | Set Alertness | Complete | OnStateCompleted | None | — |
| T9 | Complete | Set Next Patrol Path Point | OnStateCompleted | None | — |
| T10 | Reset Alertness | Is Patrol Point A Smart Object? | OnStateCompleted | None | — |
| T11 | Move to and Use Smart Object | Complete Segment | OnStateCompleted | None | — |
| T12 | Move To Point | Say a Voice Line | OnStateSucceeded | None | — |
| T13 | Move To Point | Patrol | OnStateFailed | None | — |
| T14 | Say a Voice Line | Rotate | OnStateCompleted | None | — |
| T15 | Rotate | Delay | OnStateCompleted | None | — |
| T16 | Delay | Complete Segment | OnStateCompleted | None | — |
| T17 | Complete Segment | Set Next Patrol Path Point | OnStateCompleted | None | — |
| T18 | Failed | Patrol | OnStateCompleted | None | — |
| T19 | Extract distraction Event | Move to and use SO | OnStateSucceeded | None | — |
| T20 | Extract distraction Event | Patrol | OnStateFailed | None | — |
| T21 | Move to and use SO | Patrol | OnStateCompleted | None | — |

## Node/constants table (task/condition · owning state · template constants)

| Node idx | Name | StateHandle | TemplateIdx | Constants (DefaultInstanceData) |
|---|---|---|---|---|
| N0 | TATState Tree Task Set Alertness | Set Alertness | 2 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Neutral", "RunUntilAnimationFinished": true}` |
| N1 | STT Distraction Smart Objects | Distractable Window | 4 | `{"InstanceObject": {"ObjectName": "STT_DistractionSmartObjects_C'ST_Patrol:STT_DistractionSmartObjects_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Patrol.4"}}` |
| N2 | TATState Tree Task Persist Patrol Data | Patrol | 6 | `{"AIController": null}` |
| N3 | Repeatedly Trigger VO | Patrol | 7 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Repeating_C'ST_Patrol:STT_RequestVOLine_Repeating_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Patrol.6"}}` |
| N4 | TATState Tree Task Setup Patrol | Set Next Patrol Path Point | 9 | `{"PatrolData": {"RefAccessIndex": {"Value": 0}}, "PatrolWorldLocation": {"RefAccessIndex": {"Value": 1}}, "PatrolWasInterrupted": {"RefAccessIndex": {"Value": 2}}, "PatrolBrokenLocation": {"RefAccessIndex": {"Value": 3}}` |
| N5 | TATState Tree Task Set Alertness | Raise alertness (so we run back) | 12 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Alerted", "RunUntilAnimationFinished": true}` |
| N6 | Move To | Move To Broken Point | 14 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 5.0, "DestinationMoveTolerance": 5.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true, ` |
| N7 | TATState Tree Task Set Alertness | Set Alertness | 16 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Neutral", "RunUntilAnimationFinished": true}` |
| N8 | Complete Broken Segment | Complete | 18 | `{"PatrolWasInterrupted": {"RefAccessIndex": {"Value": 2}}, "PatrolBrokenLocation": {"RefAccessIndex": {"Value": 3}}, "AIController": null}` |
| N9 | TATState Tree Task Set Alertness | Reset Alertness | 20 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Neutral", "RunUntilAnimationFinished": true}` |
| N10 | Use Smart Object | Move to and Use Smart Object | 23 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetComponent_C'ST_Patrol:STT_UseSmartObjectWithTargetComponent_C_0'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Patrol.7"}}` |
| N11 | Move To | Move To Point | 26 | `{"AIController": null, "Destination": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetActor": null, "AcceptableRadius": 25.0, "DestinationMoveTolerance": 4.0, "FilterClass": null, "bAllowStrafe": false, "bAllowPartialPath": true,` |
| N12 | Request Conditional Voice Line | Say a Voice Line | 28 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Conditional_C'ST_Patrol:STT_RequestVOLine_Conditional_C_0'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Patrol.5"}}` |
| N13 | TATState Tree Task Rotate to Face | Rotate | 30 | `{"AIController": null, "Type": "ETATStateTreeTaskRotateToFaceType::MatchRotator", "TargetActor": null, "TargetLocation": {"X": 0.0, "Y": 0.0, "Z": 0.0}, "TargetRotation": {"Pitch": 0.0, "Yaw": 0.0, "Roll": 0.0}, "Precisi` |
| N14 | Delay Task | Delay | 32 | `{"duration": 1.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N15 | Complete Patrol Segment | Complete Segment | 34 | `{"AIController": null}` |
| N16 | Delay Task | Failed | 36 | `{"duration": 100.0, "RandomDeviation": 0.0, "bRunForever": false}` |
| N17 | Extract Distraction Data | Extract distraction Event | 39 | `{"SmartObjectHandle": {"RefAccessIndex": {"Value": 4}}}` |
| N18 | STT Use Smart Object with Target Slot Handle | Move to and use SO | 41 | `{"InstanceObject": {"ObjectName": "STT_UseSmartObjectWithTargetSlotHandle_C'ST_Patrol:STT_UseSmartObjectWithTargetSlotHandle_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Patrol.8"}}` |
| N19 | Bool Compare | global/cond | 0 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N20 | Bool Compare | global/cond | 1 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N21 | Distance Compare | global/cond | 2 | `{"AIController": null, "AlertnessLevel": "EAlertnessLevel::Neutral", "RunUntilAnimationFinished": true}` |
| N22 | Get Actor Location | global/cond | 3 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 0}}` |
| N23 | Bool Compare | global/cond | 4 | `{"InstanceObject": {"ObjectName": "STT_DistractionSmartObjects_C'ST_Patrol:STT_DistractionSmartObjects_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Patrol.4"}}` |
| N24 | Patrol Point Is Of Type | global/cond | 5 | `{"Parameters": {"PropertyDescs": [{"ValueTypeObject": {"ObjectName": "Class'PatrolPoint'", "ObjectPath": "/Script/TAT"}, "ID": "4112E1A0-40D2B060-330B538B-8C813B1A", "Name": "PatrolPointData", "ValueType": "EPropertyBagP` |
| N25 | Object Is Valid | global/cond | 6 | `{"AIController": null}` |
| N26 | Patrol Point Is Of Type | global/cond | 7 | `{"InstanceObject": {"ObjectName": "STT_RequestVOLine_Repeating_C'ST_Patrol:STT_RequestVOLine_Repeating_C_1'", "ObjectPath": "/Game/AI/StateTrees/SubTrees/ST_Patrol.6"}}` |
| N27 | Bool Compare | global/cond | 8 | `{"Parameters": {"PropertyDescs": [], "SerialSize": 2}}` |

## Linked subtrees

- (none)
